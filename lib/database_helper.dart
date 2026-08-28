import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:path_provider/path_provider.dart';

import 'models/attendance.dart';
import 'models/payment.dart';
import 'theme/app_brand.dart';
import 'utils/formatters.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  static const int _dbVersion = 3;

  static const String tableStudents = 'students';
  static const String tablePayments = 'payments';
  static const String tableAttendance = 'attendance';

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('students_database.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    sqfliteFfiInit();
    var databaseFactory = databaseFactoryFfi;

    // --- التعديل الاحترافي للبرامج المثبتة ---
    // الحصول على مسار مجلد "المستندات" (Documents) الخاص بالمستخدم
    Directory documentsDirectory = await getApplicationDocumentsDirectory();

    // إنشاء مجلد خاص للبرنامج داخل المستندات
    String appFolder = join(
      documentsDirectory.path,
      AppBrand.dataFolderName,
    );
    Directory(appFolder).createSync(recursive: true);

    String path = join(appFolder, filePath);
    // ------------------------------------------

    return await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: _onConfigure,
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  /// SQLite foreign keys are off unless enabled on every connection.
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _createDB(Database db, int version) async {
    await _createStudentsTable(db);
    await _createPaymentsTable(db);
    await _createAttendanceTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createPaymentsTable(db);
      await _createAttendanceTable(db);
    }
    if (oldVersion < 3) {
      await _upgradeStudentsToInstituteSchema(db);
    }
  }

  Future<void> _createStudentsTable(Database db) async {
    await db.execute('''
      CREATE TABLE $tableStudents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        grade TEXT NOT NULL,
        image_path TEXT,
        extra_info TEXT,
        phone TEXT,
        registration_date TEXT,
        course_fee REAL DEFAULT 0,
        notes TEXT
      )
    ''');
  }

  Future<void> _upgradeStudentsToInstituteSchema(Database db) async {
    final info = await db.rawQuery('PRAGMA table_info($tableStudents)');
    final columns = info.map((row) => row['name']?.toString()).toSet();

    if (!columns.contains('phone')) {
      await db.execute('ALTER TABLE $tableStudents ADD COLUMN phone TEXT');
    }
    if (!columns.contains('registration_date')) {
      await db.execute('ALTER TABLE $tableStudents ADD COLUMN registration_date TEXT');
    }
    if (!columns.contains('course_fee')) {
      await db.execute('ALTER TABLE $tableStudents ADD COLUMN course_fee REAL DEFAULT 0');
    }
    if (!columns.contains('notes')) {
      await db.execute('ALTER TABLE $tableStudents ADD COLUMN notes TEXT');
    }

    final rows = await db.query(tableStudents);
    for (final row in rows) {
      Map<String, dynamic> extra = {};
      final raw = row['extra_info'];
      if (raw != null && raw.toString().isNotEmpty) {
        try {
          extra = Map<String, dynamic>.from(jsonDecode(raw.toString()) as Map);
        } catch (_) {}
      }

      final phone = row['phone']?.toString().isNotEmpty == true
          ? row['phone']
          : (extra['parent_phone'] ?? extra['phone']);
      final imagePath = row['image_path']?.toString().isNotEmpty == true
          ? row['image_path']
          : extra['image_path'];

      await db.update(
        tableStudents,
        {
          'phone': phone,
          'image_path': imagePath,
          if (row['registration_date'] == null || row['registration_date'].toString().isEmpty)
            'registration_date': extra['registration_date'],
        },
        where: 'id = ?',
        whereArgs: [row['id']],
      );
    }
  }

  Future<void> _createPaymentsTable(Database db) async {
    await db.execute('''
      CREATE TABLE $tablePayments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        receipt_number TEXT,
        type TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (student_id) REFERENCES $tableStudents (id)
          ON DELETE CASCADE
          ON UPDATE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_payments_student_id ON $tablePayments (student_id)',
    );
  }

  Future<void> _createAttendanceTable(Database db) async {
    await db.execute('''
      CREATE TABLE $tableAttendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        status TEXT NOT NULL,
        FOREIGN KEY (student_id) REFERENCES $tableStudents (id)
          ON DELETE CASCADE
          ON UPDATE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_attendance_student_id ON $tableAttendance (student_id)',
    );
    await db.execute(
      'CREATE INDEX idx_attendance_date ON $tableAttendance (date)',
    );
  }

  // ---------------------------------------------------------------------------
  // Students
  // ---------------------------------------------------------------------------

  // إضافة طالب جديد
  Future<int> insertStudent(Map<String, dynamic> row) async {
    Database db = await instance.database;
    return await db.insert(tableStudents, row);
  }

  // البحث عن طالب بالاسم
  Future<List<Map<String, dynamic>>> searchStudent(String name) async {
    Database db = await instance.database;
    return await db.query(
      tableStudents,
      where: 'name LIKE ?',
      whereArgs: ['%$name%'],
    );
  }

  // حذف طالب (payments + attendance تُحذف تلقائياً بسبب CASCADE)
  Future<int> deleteStudent(int id) async {
    Database db = await instance.database;
    return await db.delete(
      tableStudents,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // جلب جميع الطلاب
  Future<List<Map<String, dynamic>>> getAllStudents() async {
    final db = await instance.database;
    final rows = await db.query(tableStudents, orderBy: 'name ASC');
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  // تحديث معلومات طالب
  Future<int> updateStudent(Map<String, dynamic> row) async {
    Database db = await instance.database;
    int id = row['id'];
    final values = Map<String, dynamic>.from(row)..remove('id');
    return await db.update(
      tableStudents,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // التحقق من وجود الطالب مسبقاً (لمنع التكرار)
  Future<bool> isStudentExists(String name, String grade, String phone) async {
    Database db = await instance.database;
    var result = await db.query(
      tableStudents,
      where: 'name = ? AND grade = ? AND phone = ?',
      whereArgs: [name, grade, phone],
    );
    return result.isNotEmpty;
  }

  // جلب إحصائيات الصفوف (اسم الصف وعدد الطلاب فيه)
  Future<List<Map<String, dynamic>>> getGradeStatistics() async {
    Database db = await instance.database;
    return await db.rawQuery(
      'SELECT grade, COUNT(*) as count FROM $tableStudents GROUP BY grade',
    );
  }

  // جلب طلاب صف معين فقط
  Future<List<Map<String, dynamic>>> getStudentsByGrade(String grade) async {
    Database db = await instance.database;
    return await db.query(
      tableStudents,
      where: 'grade = ?',
      whereArgs: [grade],
    );
  }

  Future<Map<String, dynamic>?> getStudentById(int id) async {
    final db = await instance.database;
    final rows = await db.query(
      tableStudents,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  // ---------------------------------------------------------------------------
  // Payments
  // ---------------------------------------------------------------------------

  Future<int> insertPayment(Payment payment) async {
    final db = await instance.database;
    return await db.insert(tablePayments, payment.toMap());
  }

  Future<Payment?> getPaymentById(int id) async {
    final db = await instance.database;
    final rows = await db.query(
      tablePayments,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Payment.fromMap(rows.first);
  }

  Future<List<Payment>> getAllPayments() async {
    final db = await instance.database;
    final rows = await db.query(tablePayments, orderBy: 'date DESC, id DESC');
    return rows.map(Payment.fromMap).toList();
  }

  Future<List<Payment>> getPaymentsByStudent(int studentId) async {
    final db = await instance.database;
    final rows = await db.query(
      tablePayments,
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Payment.fromMap).toList();
  }

  Future<int> updatePayment(Payment payment) async {
    if (payment.id == null) {
      throw ArgumentError('Payment.id is required for update');
    }
    final db = await instance.database;
    return await db.update(
      tablePayments,
      payment.toMap(),
      where: 'id = ?',
      whereArgs: [payment.id],
    );
  }

  Future<int> deletePayment(int id) async {
    final db = await instance.database;
    return await db.delete(
      tablePayments,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<double> getStudentPaymentsTotal(int studentId) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM $tablePayments WHERE student_id = ?',
      [studentId],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<List<PaymentListItem>> getPaymentListItems() async {
    final db = await instance.database;
    final rows = await db.rawQuery('''
      SELECT p.*, s.name AS student_name, s.grade AS student_grade
      FROM $tablePayments p
      LEFT JOIN $tableStudents s ON s.id = p.student_id
      ORDER BY p.date DESC, p.id DESC
    ''');
    return rows.map(PaymentListItem.fromJoinMap).toList();
  }

  Future<String> generateReceiptNumber() async {
    final db = await instance.database;
    final year = DateTime.now().year;
    final prefix = 'NZ-$year-';
    final rows = await db.query(
      tablePayments,
      columns: ['receipt_number'],
      where: 'receipt_number LIKE ?',
      whereArgs: ['$prefix%'],
    );

    var maxSeq = 0;
    for (final row in rows) {
      final value = row['receipt_number']?.toString() ?? '';
      final seq = int.tryParse(value.split('-').last) ?? 0;
      if (seq > maxSeq) maxSeq = seq;
    }
    return '$prefix${(maxSeq + 1).toString().padLeft(4, '0')}';
  }

  // ---------------------------------------------------------------------------
  // Attendance
  // ---------------------------------------------------------------------------

  Future<int> insertAttendance(Attendance attendance) async {
    final db = await instance.database;
    return await db.insert(tableAttendance, attendance.toMap());
  }

  Future<Attendance?> getAttendanceById(int id) async {
    final db = await instance.database;
    final rows = await db.query(
      tableAttendance,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Attendance.fromMap(rows.first);
  }

  Future<List<Attendance>> getAllAttendance() async {
    final db = await instance.database;
    final rows = await db.query(tableAttendance, orderBy: 'date DESC, id DESC');
    return rows.map(Attendance.fromMap).toList();
  }

  Future<List<Attendance>> getAttendanceByStudent(int studentId) async {
    final db = await instance.database;
    final rows = await db.query(
      tableAttendance,
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Attendance.fromMap).toList();
  }

  Future<List<Attendance>> getAttendanceByDate(String date) async {
    final db = await instance.database;
    final rows = await db.query(
      tableAttendance,
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'id ASC',
    );
    return rows.map(Attendance.fromMap).toList();
  }

  Future<Map<int, Attendance>> getAttendanceMapByDate(String date) async {
    final rows = await getAttendanceByDate(date);
    return {for (final row in rows) row.studentId: row};
  }

  /// Inserts today's (or any day's) status, or updates the existing row for that student + date.
  Future<Attendance> upsertAttendance({
    required int studentId,
    required String date,
    required String status,
  }) async {
    final db = await instance.database;
    final existing = await db.query(
      tableAttendance,
      where: 'student_id = ? AND date = ?',
      whereArgs: [studentId, date],
      orderBy: 'id ASC',
    );

    if (existing.isEmpty) {
      final attendance = Attendance(studentId: studentId, date: date, status: status);
      final id = await db.insert(tableAttendance, attendance.toMap());
      return attendance.copyWith(id: id);
    }

    final current = Attendance.fromMap(existing.first);
    final updated = current.copyWith(status: status);
    await db.update(
      tableAttendance,
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [current.id],
    );

    if (existing.length > 1) {
      final extraIds = existing.skip(1).map((row) => row['id']).toList();
      await db.delete(
        tableAttendance,
        where: 'id IN (${List.filled(extraIds.length, '?').join(',')})',
        whereArgs: extraIds,
      );
    }

    return updated;
  }

  Future<int> updateAttendance(Attendance attendance) async {
    if (attendance.id == null) {
      throw ArgumentError('Attendance.id is required for update');
    }
    final db = await instance.database;
    return await db.update(
      tableAttendance,
      attendance.toMap(),
      where: 'id = ?',
      whereArgs: [attendance.id],
    );
  }

  Future<int> deleteAttendance(int id) async {
    final db = await instance.database;
    return await db.delete(
      tableAttendance,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------------------------------------------------------------------------
  // Dummy / test data
  // ---------------------------------------------------------------------------

  /// Replaces (by default) current rows with 20 Arabic students, payments, and 7 days of attendance.
  Future<DummyDataSummary> generateDummyData({bool clearExisting = true}) async {
    final db = await database;
    final random = Random();
    final now = DateTime.now();

    const names = [
      'أحمد محمود',
      'فاطمة علي',
      'مصطفى كريم',
      'زينب حسن',
      'محمد جاسم',
      'نور الهدى',
      'علي حسين',
      'مريم عبد الله',
      'حسين كاظم',
      'سارة أحمد',
      'يوسف ماجد',
      'هدى سالم',
      'عمر فاضل',
      'رقية محمد',
      'كرار عباس',
      'آمنة جابر',
      'حسن علي',
      'لينا كريم',
      'باسم نوري',
      'إسراء طالب',
    ];

    const courses = [
      'كورس اللغة الإنجليزية',
      'English Course',
      'الرياضيات',
      'Mathematics',
      'البرمجة',
      'Programming',
      'الحاسوب',
      'الفيزياء',
      'المحاسبة',
      'تصميم الجرافيك',
    ];

    const iraqiPrefixes = [
      '0770',
      '0771',
      '0772',
      '0780',
      '0781',
      '0782',
      '0790',
      '0791',
      '0750',
      '0751',
    ];

    const notesPool = [
      '',
      'طالب منتظم',
      'يسدد على أقساط',
      'سجّل في الدورة الصباحية',
      'يفضّل الحصص المسائية',
    ];

    return db.transaction((txn) async {
      if (clearExisting) {
        await txn.delete(tableAttendance);
        await txn.delete(tablePayments);
        await txn.delete(tableStudents);
        try {
          await txn.execute(
            "DELETE FROM sqlite_sequence WHERE name IN ('$tableStudents', '$tablePayments', '$tableAttendance')",
          );
        } catch (_) {}
      }

      final year = now.year;
      final receiptPrefix = 'NZ-$year-';
      var receiptSeq = 0;
      final existingReceipts = await txn.query(
        tablePayments,
        columns: ['receipt_number'],
        where: 'receipt_number LIKE ?',
        whereArgs: ['$receiptPrefix%'],
      );
      for (final row in existingReceipts) {
        final seq = int.tryParse(row['receipt_number']?.toString().split('-').last ?? '') ?? 0;
        if (seq > receiptSeq) receiptSeq = seq;
      }

      String nextReceipt() {
        receiptSeq++;
        return '$receiptPrefix${receiptSeq.toString().padLeft(4, '0')}';
      }

      String iraqiPhone() {
        final prefix = iraqiPrefixes[random.nextInt(iraqiPrefixes.length)];
        final rest = random.nextInt(10000000).toString().padLeft(7, '0');
        return '$prefix$rest';
      }

      double pickIqd({int minThousands = 50, int maxThousands = 250, int step = 25}) {
        final steps = ((maxThousands - minThousands) ~/ step) + 1;
        return (minThousands + random.nextInt(steps) * step) * 1000.0;
      }

      var paymentCount = 0;
      var attendanceCount = 0;
      final studentIds = <int>[];

      for (final name in names) {
        final course = courses[random.nextInt(courses.length)];
        final fee = pickIqd(minThousands: 150, maxThousands: 250, step: 50);
        final registered = now.subtract(Duration(days: 8 + random.nextInt(70)));
        final note = notesPool[random.nextInt(notesPool.length)];

        final studentId = await txn.insert(tableStudents, {
          'name': name,
          'grade': course,
          'phone': iraqiPhone(),
          'image_path': '',
          'registration_date': Formatters.isoDate(registered),
          'course_fee': fee,
          'notes': note.isEmpty ? null : note,
          'extra_info': null,
        });
        studentIds.add(studentId);

        final payFull = random.nextBool();
        if (payFull) {
          final payDate = registered.add(Duration(days: random.nextInt(max(1, now.difference(registered).inDays))));
          await txn.insert(tablePayments, {
            'student_id': studentId,
            'amount': fee,
            'date': Formatters.isoDate(payDate.isAfter(now) ? now : payDate),
            'receipt_number': nextReceipt(),
            'type': Payment.typeFull,
            'notes': 'تسديد كامل للكورس',
          });
          paymentCount++;
        } else {
          final installments = 1 + random.nextInt(3);
          var remaining = fee;
          for (var i = 0; i < installments; i++) {
            final isLast = i == installments - 1;
            var amount = isLast ? remaining : pickIqd(minThousands: 50, maxThousands: 100, step: 25);
            if (amount > remaining) amount = remaining;
            if (amount < 50000) amount = remaining < 50000 ? remaining : 50000;
            remaining = (remaining - amount).clamp(0, fee).toDouble();
            final offsetDays = ((now.difference(registered).inDays) * (i + 1) / (installments + 1)).round();
            final payDate = registered.add(Duration(days: offsetDays));
            await txn.insert(tablePayments, {
              'student_id': studentId,
              'amount': amount,
              'date': Formatters.isoDate(payDate.isAfter(now) ? now : payDate),
              'receipt_number': nextReceipt(),
              'type': Payment.typeInstallment,
              'notes': 'القسط ${i + 1} من $installments',
            });
            paymentCount++;
            if (remaining <= 0) break;
          }
        }
      }

      const weightedStatus = [
        Attendance.statusPresent,
        Attendance.statusPresent,
        Attendance.statusPresent,
        Attendance.statusPresent,
        Attendance.statusPresent,
        Attendance.statusPresent,
        Attendance.statusPresent,
        Attendance.statusAbsent,
        Attendance.statusAbsent,
        Attendance.statusLeave,
      ];

      for (final studentId in studentIds) {
        for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
          final date = now.subtract(Duration(days: dayOffset));
          await txn.insert(tableAttendance, {
            'student_id': studentId,
            'date': Formatters.isoDate(date),
            'status': weightedStatus[random.nextInt(weightedStatus.length)],
          });
          attendanceCount++;
        }
      }

      return DummyDataSummary(
        students: names.length,
        payments: paymentCount,
        attendance: attendanceCount,
      );
    });
  }
}

class DummyDataSummary {
  final int students;
  final int payments;
  final int attendance;

  const DummyDataSummary({
    required this.students,
    required this.payments,
    required this.attendance,
  });
}
