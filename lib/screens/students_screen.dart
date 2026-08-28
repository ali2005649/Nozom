import 'dart:io';

import 'package:excel/excel.dart' as excel_lib;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../database_helper.dart';
import '../theme/app_brand.dart';
import '../theme/app_colors.dart';
import '../theme/theme_provider.dart';
import '../utils/formatters.dart';
import '../utils/student_fields.dart';
import '../widgets/student_card.dart';
import '../widgets/student_details_dialog.dart';
import '../widgets/student_form_dialog.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _filteredStudents = [];
  List<String> _dynamicClasses = ['الكل'];

  String _searchQuery = '';
  String _selectedClass = 'الكل';

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    final students = await _dbHelper.getAllStudents();

    Set<String> classSet = {'الكل'};
    for (var s in students) {
      String cName = s['grade']?.toString().trim() ?? '';
      if (cName.isNotEmpty) {
        classSet.add(cName);
      }
    }

    setState(() {
      _students = students;
      _dynamicClasses = classSet.toList();
      if (!_dynamicClasses.contains(_selectedClass)) {
        _selectedClass = 'الكل';
      }
      _filterStudents();
    });
  }

  void _filterStudents() {
    setState(() {
      _filteredStudents = _students.where((student) {
        final name = student['name']?.toString().toLowerCase() ?? '';
        final className = student['grade']?.toString() ?? 'غير محدد';
        final phone = StudentFields.phone(student);
        final query = _searchQuery.toLowerCase();

        final matchesSearch = name.contains(query) ||
            className.toLowerCase().contains(query) ||
            phone.contains(_searchQuery.trim());
        final matchesClass = _selectedClass == 'الكل' || className == _selectedClass;

        return matchesSearch && matchesClass;
      }).toList();
    });
  }

  Future<void> _deleteStudent(int id) async {
    bool confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 30),
                const SizedBox(width: 10),
                Text(
                  'تأكيد الحذف',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
                ),
              ],
            ),
            content: const Text('هل أنت متأكد من حذف هذا الطالب نهائياً؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('نعم، احذف'),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      await _dbHelper.deleteStudent(id);
      await _loadStudents();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('تم حذف الطالب بنجاح', style: TextStyle(fontFamily: 'Cairo')),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _exportToExcel() async {
    try {
      String? outputFile = await FilePicker.saveFile(
        dialogTitle: 'حفظ ملف الإكسل',
        fileName: 'سجل طلاب ${AppBrand.name}.xlsx',
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (outputFile == null) return;

      var excel = excel_lib.Excel.createExcel();
      excel_lib.Sheet sheetObject = excel['الطلاب'];
      excel.setDefaultSheet('الطلاب');

      excel_lib.CellStyle headerStyle = excel_lib.CellStyle(
        bold: true,
        horizontalAlign: excel_lib.HorizontalAlign.Center,
        verticalAlign: excel_lib.VerticalAlign.Center,
      );

      excel_lib.CellStyle dataStyle = excel_lib.CellStyle(
        horizontalAlign: excel_lib.HorizontalAlign.Center,
        verticalAlign: excel_lib.VerticalAlign.Center,
      );

      List<String> headers = ['الاسم', 'رقم الهاتف', 'الكورس / الصف', 'تاريخ التسجيل', 'المبلغ الكلي', 'ملاحظات'];

      for (int i = 0; i < headers.length; i++) {
        var cell = sheetObject.cell(excel_lib.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        cell.value = excel_lib.TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
      }

      sheetObject.setColumnWidth(0, 30.0);
      sheetObject.setColumnWidth(1, 18.0);
      sheetObject.setColumnWidth(2, 22.0);
      sheetObject.setColumnWidth(3, 16.0);
      sheetObject.setColumnWidth(4, 16.0);
      sheetObject.setColumnWidth(5, 36.0);

      for (int i = 0; i < _students.length; i++) {
        var student = _students[i];
        final fee = StudentFields.courseFee(student);
        final registered = StudentFields.registrationDate(student);

        List<String> rowData = [
          student['name']?.toString() ?? 'بدون اسم',
          StudentFields.phone(student),
          student['grade']?.toString() ?? 'غير محدد',
          registered.isEmpty ? '' : Formatters.displayDate(registered),
          fee > 0 ? Formatters.amount(fee) : '',
          StudentFields.notes(student),
        ];

        for (int j = 0; j < rowData.length; j++) {
          var cell = sheetObject.cell(excel_lib.CellIndex.indexByColumnRow(columnIndex: j, rowIndex: i + 1));
          cell.value = excel_lib.TextCellValue(rowData[j]);
          cell.cellStyle = dataStyle;
        }
      }

      var fileBytes = excel.save();
      File(outputFile)
        ..createSync(recursive: true)
        ..writeAsBytesSync(fileBytes!);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم التصدير بنجاح !   '), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('حدث خطأ أثناء التصدير!'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeProvider.isDarkMode;
    final colorScheme = Theme.of(context).colorScheme;

    final searchField = TextField(
      decoration: InputDecoration(
        hintText: 'ابحث عن طالب أو صف...',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: isDark ? const Color(0xFF0F172A) : Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      ),
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
          _filterStudents();
        });
      },
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ElevatedButton.icon(
          onPressed: () async {
            await showDialog(context: context, builder: (context) => const StudentFormDialog());
            _loadStudents();
          },
          icon: const Icon(Icons.person_add, color: Colors.white),
          label: const Text('إضافة طالب', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : Colors.green[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green.withValues(alpha: 0.5)),
          ),
          child: IconButton(
            icon: const Icon(Icons.file_download, color: Colors.green),
            tooltip: 'تصدير إلى إكسل',
            onPressed: _exportToExcel,
          ),
        ),
      ],
    );

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(28, 22, 28, 18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 5))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إدارة الطلاب',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_students.length} طالباً مسجّلاً',
                style: TextStyle(color: isDark ? Colors.white60 : AppColors.muted),
              ),
              const SizedBox(height: 18),
              if (MediaQuery.sizeOf(context).width < 760)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField,
                    const SizedBox(height: 12),
                    Align(alignment: AlignmentDirectional.centerStart, child: actions),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 16),
                    actions,
                  ],
                ),
            ],
          ),
        ),
        SizedBox(
          height: 70,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _dynamicClasses.length,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
            itemBuilder: (context, index) {
              final className = _dynamicClasses[index];
              final isSelected = _selectedClass == className;
              int count = (className == 'الكل')
                  ? _students.length
                  : _students.where((s) => s['grade']?.toString() == className).length;

              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: ChoiceChip(
                  label: Text('$className ($count)'),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _selectedClass = className;
                      _filterStudents();
                    });
                  },
                  backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  selectedColor: colorScheme.primary,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : (isDark ? Colors.grey[300] : Colors.grey[800]),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage(AppBrand.logoAsset),
                fit: BoxFit.contain,
                opacity: 0.12,
              ),
            ),
            child: _filteredStudents.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.person_off_outlined, size: 80, color: Colors.grey[400]),
                        const SizedBox(height: 15),
                        Text(
                          'لا يوجد طلاب',
                          style: TextStyle(fontSize: 22, color: Colors.grey[500], fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 300,
                      childAspectRatio: 0.85,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                    ),
                    itemCount: _filteredStudents.length,
                    itemBuilder: (context, index) {
                      final student = _filteredStudents[index];
                      return StudentCard(
                        student: student,
                        onDelete: () => _deleteStudent(student['id']),
                        onTap: () async {
                          await showDialog(
                            context: context,
                            builder: (context) => StudentDetailsDialog(student: student),
                          );
                          _loadStudents();
                        },
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
