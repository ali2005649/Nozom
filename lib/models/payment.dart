class Payment {
  static const String typeInstallment = 'installment';
  static const String typeFull = 'full';

  final int? id;
  final int studentId;
  final double amount;
  final String date;
  final String? receiptNumber;
  final String type;
  final String? notes;

  const Payment({
    this.id,
    required this.studentId,
    required this.amount,
    required this.date,
    this.receiptNumber,
    required this.type,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'student_id': studentId,
      'amount': amount,
      'date': date,
      'receipt_number': receiptNumber,
      'type': type,
      'notes': notes,
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'] as int?,
      studentId: map['student_id'] as int,
      amount: (map['amount'] as num).toDouble(),
      date: map['date'] as String,
      receiptNumber: map['receipt_number'] as String?,
      type: map['type'] as String,
      notes: map['notes'] as String?,
    );
  }

  Payment copyWith({
    int? id,
    int? studentId,
    double? amount,
    String? date,
    String? receiptNumber,
    String? type,
    String? notes,
  }) {
    return Payment(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      type: type ?? this.type,
      notes: notes ?? this.notes,
    );
  }

  String get typeLabel => type == typeFull ? 'دفعة كاملة' : 'قسط';

  @override
  String toString() {
    return 'Payment(id: $id, studentId: $studentId, amount: $amount, '
        'date: $date, type: $type)';
  }
}

class PaymentListItem {
  final Payment payment;
  final String studentName;
  final String studentGrade;

  const PaymentListItem({
    required this.payment,
    required this.studentName,
    required this.studentGrade,
  });

  factory PaymentListItem.fromJoinMap(Map<String, dynamic> map) {
    return PaymentListItem(
      payment: Payment.fromMap(map),
      studentName: map['student_name']?.toString() ?? 'غير معروف',
      studentGrade: map['student_grade']?.toString() ?? '',
    );
  }
}
