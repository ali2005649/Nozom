import 'dart:io';

import 'package:flutter/material.dart';

import '../database_helper.dart';
import '../theme/app_brand.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/student_fields.dart';
import 'student_form_dialog.dart';

class StudentDetailsDialog extends StatelessWidget {
  final Map<String, dynamic> student;

  const StudentDetailsDialog({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imagePath = StudentFields.imagePath(student);
    final hasImage = StudentFields.hasImage(student);
    final fee = StudentFields.courseFee(student);
    final registered = StudentFields.registrationDate(student);
    final id = student['id'] as int?;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 480, maxHeight: MediaQuery.sizeOf(context).height * 0.88),
        child: Material(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [AppColors.navy, AppColors.navyLight],
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'بطاقة الطالب',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppBrand.name,
                      style: TextStyle(color: AppColors.gold.withValues(alpha: 0.95), fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
                  child: Column(
                    children: [
                      Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.gold, width: 2.5),
                          image: hasImage
                              ? DecorationImage(image: FileImage(File(imagePath)), fit: BoxFit.cover)
                              : null,
                          color: const Color(0xFFF4F7FB),
                        ),
                        child: hasImage
                            ? null
                            : const Icon(Icons.person_rounded, size: 52, color: AppColors.navyLight),
                      ),
                      const SizedBox(height: 22),
                      _InfoRow(icon: Icons.person_rounded, title: 'اسم الطالب', value: student['name']?.toString()),
                      _InfoRow(icon: Icons.phone_rounded, title: 'رقم الهاتف', value: StudentFields.phone(student)),
                      _InfoRow(icon: Icons.menu_book_rounded, title: 'الكورس أو الصف', value: student['grade']?.toString()),
                      _InfoRow(
                        icon: Icons.event_rounded,
                        title: 'تاريخ التسجيل',
                        value: registered.isEmpty ? null : Formatters.displayDate(registered),
                      ),
                      _InfoRow(
                        icon: Icons.payments_rounded,
                        title: 'المبلغ الكلي للكورس',
                        value: fee > 0 ? Formatters.amount(fee) : null,
                      ),
                      if (id != null)
                        FutureBuilder<double>(
                          future: DatabaseHelper.instance.getStudentPaymentsTotal(id),
                          builder: (context, snapshot) {
                            final paid = snapshot.data ?? 0;
                            return _InfoRow(
                              icon: Icons.account_balance_wallet_rounded,
                              title: 'المدفوع',
                              value: Formatters.amount(paid),
                            );
                          },
                        ),
                      _InfoRow(icon: Icons.notes_rounded, title: 'ملاحظات', value: StudentFields.notes(student)),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.navy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () async {
                          final saved = await showDialog<bool>(
                            context: context,
                            builder: (context) => StudentFormDialog(student: student),
                          );
                          if (saved == true && context.mounted) {
                            Navigator.pop(context, true);
                          }
                        },
                        child: const Text('تعديل البيانات', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('إغلاق'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;

  const _InfoRow({required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    final display = (value == null || value!.trim().isEmpty) ? 'غير متوفر' : value!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.accent, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                Text(display, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
