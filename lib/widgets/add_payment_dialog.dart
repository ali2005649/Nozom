import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../database_helper.dart';
import '../models/payment.dart';
import '../theme/app_brand.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import '../utils/student_fields.dart';

class AddPaymentDialog extends StatefulWidget {
  const AddPaymentDialog({super.key});

  @override
  State<AddPaymentDialog> createState() => _AddPaymentDialogState();
}

class _AddPaymentDialogState extends State<AddPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _db = DatabaseHelper.instance;
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  final _studentSearchController = TextEditingController();

  List<Map<String, dynamic>> _students = [];
  int? _studentId;
  DateTime _date = DateTime.now();
  String _type = Payment.typeInstallment;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  Map<String, dynamic>? get _selectedStudent {
    if (_studentId == null) return null;
    for (final student in _students) {
      if ((student['id'] as num?)?.toInt() == _studentId) return student;
    }
    return null;
  }

  List<Map<String, dynamic>> get _filteredStudents {
    final query = _studentSearchController.text.trim().toLowerCase();
    if (query.isEmpty) return _students;
    return _students.where((student) {
      final name = student['name']?.toString().toLowerCase() ?? '';
      final grade = student['grade']?.toString().toLowerCase() ?? '';
      final phone = StudentFields.phone(student);
      return name.contains(query) || grade.contains(query) || phone.contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _prepare();
    });
  }

  Future<void> _prepare() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final rows = await _db.getAllStudents();
      final students = [
        for (final row in rows) Map<String, dynamic>.from(row),
      ]..sort(
          (a, b) => (a['name']?.toString() ?? '').compareTo(b['name']?.toString() ?? ''),
        );
      debugPrint('AddPaymentDialog: loaded ${students.length} students');
      if (!mounted) return;
      setState(() {
        _students = students;
        _loading = false;
        _loadError = null;
      });
    } catch (e, stack) {
      debugPrint('AddPaymentDialog: failed to load students: $e');
      debugPrint('$stack');
      if (!mounted) return;
      setState(() {
        _students = [];
        _loading = false;
        _loadError = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    _studentSearchController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      locale: const Locale('ar'),
      helpText: 'تاريخ الدفعة',
      cancelText: 'إلغاء',
      confirmText: 'اختيار',
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_studentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى اختيار الطالب'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final amount = Formatters.parseAmount(_amountController.text) ?? 0;
      final receipt = await _db.generateReceiptNumber();
      final payment = Payment(
        studentId: _studentId!,
        amount: amount,
        date: Formatters.isoDate(_date),
        receiptNumber: receipt,
        type: _type,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );
      final id = await _db.insertPayment(payment);
      if (!mounted) return;
      Navigator.pop(context, payment.copyWith(id: id));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر حفظ الدفعة: $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);
    final dialogWidth = (size.width - 56).clamp(360.0, 560.0);
    final maxHeight = size.height * 0.9;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: dialogWidth,
          maxWidth: dialogWidth,
          minHeight: 420,
          maxHeight: maxHeight,
        ),
        child: Material(
          color: isDark ? AppColors.cardDark : Colors.white,
          elevation: 18,
          shadowColor: AppColors.navy.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
              children: [
                _Header(onClose: _saving ? null : () => Navigator.pop(context)),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_loadError != null) ...[
                            _LoadErrorBanner(message: _loadError!, onRetry: _prepare),
                            const SizedBox(height: 16),
                          ],
                          if (_loading)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 16),
                              child: LinearProgressIndicator(minHeight: 3),
                            ),
                          if (!_loading && _students.isEmpty && _loadError == null)
                            const _EmptyStudents()
                          else ...[
                            _StudentSelector(
                              searchController: _studentSearchController,
                              students: _filteredStudents,
                              selectedId: _studentId,
                              selectedStudent: _selectedStudent,
                              loading: _loading,
                              decoration: _deco,
                              onQueryChanged: () => setState(() {}),
                              onSelect: (id) {
                                setState(() {
                                  _studentId = id;
                                  _studentSearchController.clear();
                                });
                              },
                              onClear: () => setState(() => _studentId = null),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _amountController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,٬]')),
                              ],
                              decoration: _deco('المبلغ', Icons.payments_rounded).copyWith(
                                hintText: 'مثال: 50000',
                                suffixText: 'د.ع',
                              ),
                              validator: (value) {
                                final amount = Formatters.parseAmount(value ?? '');
                                if (amount == null || amount <= 0) {
                                  return 'أدخل مبلغاً صحيحاً';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            InkWell(
                              onTap: _pickDate,
                              borderRadius: BorderRadius.circular(14),
                              child: InputDecorator(
                                decoration: _deco('تاريخ الدفعة', Icons.event_rounded),
                                child: Text(
                                  Formatters.displayDate(Formatters.isoDate(_date)),
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'نوع الدفعة',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white70 : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _TypeCard(
                                    label: 'قسط',
                                    icon: Icons.account_balance_wallet_outlined,
                                    selected: _type == Payment.typeInstallment,
                                    onTap: () => setState(() => _type = Payment.typeInstallment),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _TypeCard(
                                    label: 'دفعة كاملة',
                                    icon: Icons.paid_outlined,
                                    selected: _type == Payment.typeFull,
                                    onTap: () => setState(() => _type = Payment.typeFull),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            InputDecorator(
                              decoration: _deco('رقم الإيصال', Icons.receipt_long_rounded),
                              child: const Text(
                                'يُنشأ تلقائياً عند الحفظ',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _notesController,
                              maxLines: 3,
                              decoration: _deco('ملاحظات', Icons.notes_rounded).copyWith(
                                alignLabelWithHint: true,
                                hintText: 'اختياري',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                _Actions(
                  saving: _saving,
                  canSave: !_loading && _students.isNotEmpty,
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

class _Header extends StatelessWidget {
  final VoidCallback? onClose;

  const _Header({required this.onClose});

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
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Image.asset(
              AppBrand.logoAsset,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.payments_rounded, color: AppColors.navy, size: 22),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'إضافة دفعة',
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 2),
                Text(
                  'تسجيل قسط أو دفعة كاملة وإصدار إيصال',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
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
    );
  }
}

class _LoadErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'تعذر تحميل قائمة الطلاب',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.danger),
          ),
          const SizedBox(height: 6),
          Text(message, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة المحاولة'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyStudents extends StatelessWidget {
  const _EmptyStudents();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48, horizontal: 12),
      child: Column(
        children: [
          Icon(Icons.groups_outlined, size: 48, color: AppColors.muted),
          SizedBox(height: 14),
          Text(
            'لا يوجد طلاب مسجّلون. أضف طالباً أولاً من تبويب إدارة الطلاب.',
            textAlign: TextAlign.center,
            style: TextStyle(height: 1.6, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _StudentSelector extends StatelessWidget {
  final TextEditingController searchController;
  final List<Map<String, dynamic>> students;
  final int? selectedId;
  final Map<String, dynamic>? selectedStudent;
  final bool loading;
  final InputDecoration Function(String, IconData) decoration;
  final VoidCallback onQueryChanged;
  final ValueChanged<int> onSelect;
  final VoidCallback onClear;

  const _StudentSelector({
    required this.searchController,
    required this.students,
    required this.selectedId,
    required this.selectedStudent,
    required this.loading,
    required this.decoration,
    required this.onQueryChanged,
    required this.onSelect,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final dropdownStudents = [...students];
    if (selectedStudent != null &&
        !dropdownStudents.any((row) => (row['id'] as num?)?.toInt() == selectedId)) {
      dropdownStudents.insert(0, selectedStudent!);
    }

    final selectedValue = dropdownStudents.any((row) => (row['id'] as num?)?.toInt() == selectedId)
        ? selectedId
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: searchController,
          enabled: !loading,
          onChanged: (_) => onQueryChanged(),
          decoration: decoration('بحث عن طالب', Icons.search_rounded).copyWith(
            hintText: 'الاسم أو الكورس أو الهاتف',
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          key: ValueKey<int?>(selectedValue),
          isExpanded: true,
          initialValue: selectedValue,
          hint: Text(loading ? 'جاري تحميل الطلاب...' : 'اختر الطالب'),
          decoration: decoration('الطالب', Icons.person_rounded),
          items: dropdownStudents.map((student) {
            final id = (student['id'] as num).toInt();
            final name = student['name']?.toString() ?? '';
            final grade = student['grade']?.toString() ?? '';
            final phone = StudentFields.phone(student);
            final label = [
              name,
              if (grade.isNotEmpty) grade,
              if (phone.isNotEmpty) phone,
            ].join(' — ');
            return DropdownMenuItem<int>(
              value: id,
              child: Text(label, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: loading
              ? null
              : (id) {
                  if (id != null) onSelect(id);
                },
          validator: (value) => value == null ? 'اختر الطالب' : null,
        ),
        if (selectedStudent != null) ...[
          const SizedBox(height: 10),
          _SelectedStudentCard(student: selectedStudent!, onClear: onClear),
        ],
      ],
    );
  }
}

class _SelectedStudentCard extends StatelessWidget {
  final Map<String, dynamic> student;
  final VoidCallback onClear;

  const _SelectedStudentCard({required this.student, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student['name']?.toString() ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  student['grade']?.toString() ?? '',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onClear,
            child: const Text('تغيير'),
          ),
        ],
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.accent.withValues(alpha: 0.1) : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        mouseCursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.accent
                  : (Theme.of(context).brightness == Brightness.dark ? Colors.white24 : const Color(0xFFD6DEE8)),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? AppColors.accent : AppColors.muted),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.accent : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  final bool saving;
  final bool canSave;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _Actions({
    required this.saving,
    required this.canSave,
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
              onPressed: saving || !canSave ? null : onSave,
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
                  : const Text('حفظ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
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
