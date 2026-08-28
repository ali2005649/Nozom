import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../database_helper.dart';
import '../models/payment.dart';
import '../theme/app_brand.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/student_fields.dart';

class StudentFormDialog extends StatefulWidget {
  final Map<String, dynamic>? student;

  const StudentFormDialog({super.key, this.student});

  @override
  State<StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends State<StudentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _db = DatabaseHelper.instance;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _courseController = TextEditingController();
  final _feeController = TextEditingController();
  final _initialPaymentController = TextEditingController();
  final _notesController = TextEditingController();

  String _imagePath = '';
  DateTime _registrationDate = DateTime.now();
  bool _saving = false;

  bool get _isEdit => widget.student != null;

  @override
  void initState() {
    super.initState();
    final student = widget.student;
    if (student == null) return;

    _nameController.text = student['name']?.toString() ?? '';
    _courseController.text = student['grade']?.toString() ?? '';
    _phoneController.text = StudentFields.phone(student);
    _notesController.text = StudentFields.notes(student);
    _imagePath = StudentFields.imagePath(student);

    final fee = StudentFields.courseFee(student);
    if (fee > 0) {
      _feeController.text = fee == fee.roundToDouble() ? fee.toStringAsFixed(0) : fee.toString();
    }

    final registered = StudentFields.registrationDate(student);
    if (registered.isNotEmpty) {
      _registrationDate = DateTime.tryParse(registered) ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _courseController.dispose();
    _feeController.dispose();
    _initialPaymentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.pickFiles(type: FileType.image);
    final path = result?.files.single.path;
    if (path != null) {
      setState(() => _imagePath = path);
    }
  }

  Future<void> _pickRegistrationDate() async {
    final picked = await showDatePicker(
      context: context,
      locale: const Locale('ar'),
      helpText: 'تاريخ التسجيل',
      cancelText: 'إلغاء',
      confirmText: 'اختيار',
      initialDate: _registrationDate,
      firstDate: DateTime(2018),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _registrationDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final fee = Formatters.parseAmount(_feeController.text) ?? 0;
      final row = <String, dynamic>{
        'name': _nameController.text.trim(),
        'grade': _courseController.text.trim(),
        'phone': _phoneController.text.trim(),
        'image_path': _imagePath,
        'registration_date': Formatters.isoDate(_registrationDate),
        'course_fee': fee,
        'notes': _notesController.text.trim(),
        'extra_info': null,
      };

      if (_isEdit) {
        row['id'] = widget.student!['id'];
        await _db.updateStudent(row);
        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context, true);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('تم تحديث بيانات الطالب بنجاح'),
            backgroundColor: AppColors.accent,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final studentId = await _db.insertStudent(row);
      final initial = Formatters.parseAmount(_initialPaymentController.text);
      if (initial != null && initial > 0) {
        final receipt = await _db.generateReceiptNumber();
        await _db.insertPayment(
          Payment(
            studentId: studentId,
            amount: initial,
            date: Formatters.isoDate(_registrationDate),
            receiptNumber: receipt,
            type: fee > 0 && initial >= fee ? Payment.typeFull : Payment.typeInstallment,
            notes: 'الدفعة الأولى عند التسجيل',
          ),
        );
      }

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, true);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('تم تسجيل الطالب بنجاح'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر حفظ البيانات: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 780, maxHeight: maxHeight),
        child: Material(
          color: isDark ? AppColors.cardDark : Colors.white,
          elevation: 18,
          shadowColor: AppColors.navy.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _DialogHeader(
                title: _isEdit ? 'تعديل بيانات الطالب' : 'تسجيل طالب جديد',
                subtitle: _isEdit
                    ? 'تحديث بيانات التسجيل في ${AppBrand.name}'
                    : 'إضافة طالب إلى نظام ${AppBrand.name}',
                onClose: _saving ? null : () => Navigator.pop(context),
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 22, 28, 8),
                    child: Column(
                      children: [
                        _AvatarPicker(path: _imagePath, onTap: _pickImage),
                        const SizedBox(height: 26),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 560;
                            return _FieldGrid(
                              wide: wide,
                              children: [
                                _LabeledField(
                                  child: TextFormField(
                                    controller: _nameController,
                                    textInputAction: TextInputAction.next,
                                    decoration: _deco('اسم الطالب', Icons.person_rounded),
                                    validator: (value) =>
                                        value == null || value.trim().isEmpty ? 'اسم الطالب مطلوب' : null,
                                  ),
                                ),
                                _LabeledField(
                                  child: TextFormField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]'))],
                                    decoration: _deco('رقم الهاتف', Icons.phone_rounded),
                                    validator: (value) =>
                                        value == null || value.trim().isEmpty ? 'رقم الهاتف مطلوب' : null,
                                  ),
                                ),
                                _LabeledField(
                                  child: TextFormField(
                                    controller: _courseController,
                                    textInputAction: TextInputAction.next,
                                    decoration: _deco('الكورس أو الصف', Icons.menu_book_rounded),
                                    validator: (value) =>
                                        value == null || value.trim().isEmpty ? 'الكورس أو الصف مطلوب' : null,
                                  ),
                                ),
                                _LabeledField(
                                  child: InkWell(
                                    onTap: _pickRegistrationDate,
                                    borderRadius: BorderRadius.circular(14),
                                    child: InputDecorator(
                                      decoration: _deco('تاريخ التسجيل', Icons.event_rounded),
                                      child: Text(
                                        Formatters.displayDate(Formatters.isoDate(_registrationDate)),
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ),
                                ),
                                _LabeledField(
                                  child: TextFormField(
                                    controller: _feeController,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    textInputAction: TextInputAction.next,
                                    decoration: _deco('المبلغ الكلي للكورس', Icons.payments_rounded),
                                    validator: (value) {
                                      final amount = Formatters.parseAmount(value ?? '');
                                      if (amount == null || amount < 0) return 'أدخل مبلغاً صحيحاً';
                                      return null;
                                    },
                                  ),
                                ),
                                if (!_isEdit)
                                  _LabeledField(
                                    child: TextFormField(
                                      controller: _initialPaymentController,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      textInputAction: TextInputAction.next,
                                      decoration: _deco('الدفعة الأولى (اختياري)', Icons.account_balance_wallet_rounded),
                                      validator: (value) {
                                        if (value == null || value.trim().isEmpty) return null;
                                        final initial = Formatters.parseAmount(value);
                                        if (initial == null || initial <= 0) return 'أدخل مبلغاً صحيحاً';
                                        final fee = Formatters.parseAmount(_feeController.text) ?? 0;
                                        if (fee > 0 && initial > fee) {
                                          return 'الدفعة الأولى أكبر من مبلغ الكورس';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _notesController,
                          maxLines: 3,
                          decoration: _deco('ملاحظات', Icons.notes_rounded).copyWith(
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _DialogActions(
                isEdit: _isEdit,
                saving: _saving,
                onCancel: () => Navigator.pop(context),
                onSave: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _deco(String label, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20, color: AppColors.navyLight),
      filled: true,
      fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF4F7FB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.6),
      ),
    );
  }
}

class _DialogHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onClose;

  const _DialogHeader({
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 20, 12, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [AppColors.navy, AppColors.navyLight],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.asset(
                  AppBrand.logoAsset,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.school_rounded, color: AppColors.navy, size: 22),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                tooltip: 'إغلاق',
                icon: const Icon(Icons.close_rounded, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarPicker extends StatelessWidget {
  final String path;
  final VoidCallback onTap;

  const _AvatarPicker({required this.path, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasImage = path.isNotEmpty && File(path).existsSync();

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Stack(
            children: [
              Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFF4F7FB),
                  border: Border.all(color: AppColors.gold, width: 2.5),
                  image: hasImage ? DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover) : null,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: hasImage
                    ? null
                    : const Icon(Icons.person_rounded, size: 48, color: AppColors.navyLight),
              ),
              PositionedDirectional(
                bottom: 2,
                start: 2,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.photo_camera_rounded, color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          hasImage ? 'تغيير الصورة' : 'إضافة صورة الطالب',
          style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ],
    );
  }
}

class _FieldGrid extends StatelessWidget {
  final bool wide;
  final List<Widget> children;

  const _FieldGrid({required this.wide, required this.children});

  @override
  Widget build(BuildContext context) {
    if (!wide) {
      return Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            children[i],
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 14));
      if (i + 1 < children.length) {
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: children[i]),
              const SizedBox(width: 14),
              Expanded(child: children[i + 1]),
            ],
          ),
        );
      } else {
        rows.add(children[i]);
      }
    }
    return Column(children: rows);
  }
}

class _LabeledField extends StatelessWidget {
  final Widget child;
  const _LabeledField({required this.child});

  @override
  Widget build(BuildContext context) => child;
}

class _DialogActions extends StatelessWidget {
  final bool isEdit;
  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _DialogActions({
    required this.isEdit,
    required this.saving,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: isDark ? Colors.white10 : const Color(0xFFE8EEF6))),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: saving ? null : onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Text(
                      isEdit ? 'حفظ التعديلات' : 'حفظ الطالب',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton(
              onPressed: saving ? null : onCancel,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.muted,
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Color(0xFFD0D7E2)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('إلغاء', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}
