import 'package:flutter/material.dart';

import '../database_helper.dart';
import '../models/payment.dart';
import '../services/receipt_pdf_service.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import '../widgets/add_payment_dialog.dart';
import '../widgets/app_page_header.dart';
import '../widgets/stat_card.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  final _db = DatabaseHelper.instance;
  final _searchController = TextEditingController();

  List<PaymentListItem> _items = [];
  bool _loading = true;
  String _query = '';
  String _typeFilter = 'all';
  int? _printingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await _db.getPaymentListItems();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  List<PaymentListItem> get _visible {
    return _items.where((item) {
      final matchesType = _typeFilter == 'all' || item.payment.type == _typeFilter;
      if (!matchesType) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return item.studentName.toLowerCase().contains(q) ||
          item.studentGrade.toLowerCase().contains(q) ||
          (item.payment.receiptNumber ?? '').toLowerCase().contains(q) ||
          (item.payment.notes ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _addPayment() async {
    final created = await showDialog<Payment>(
      context: context,
      builder: (context) => const AddPaymentDialog(),
    );
    if (created == null) return;
    await _load();
    if (!mounted) return;

    final saved = _items.firstWhere(
      (item) =>
          (created.id != null && item.payment.id == created.id) ||
          (item.payment.receiptNumber == created.receiptNumber && item.payment.studentId == created.studentId),
      orElse: () => PaymentListItem(payment: created, studentName: '', studentGrade: ''),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('تم حفظ الدفعة بنجاح'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'طباعة الإيصال',
          textColor: Colors.white,
          onPressed: () => _printReceipt(saved),
        ),
      ),
    );
  }

  Future<void> _printReceipt(PaymentListItem item) async {
    setState(() => _printingId = item.payment.id);
    try {
      await ReceiptPdfService.printReceipt(
        payment: item.payment,
        studentName: item.studentName,
        studentGrade: item.studentGrade,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر طباعة الإيصال: $e'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _printingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visible = _visible;
    final total = _items.fold<double>(0, (sum, item) => sum + item.payment.amount);
    final installments = _items.where((item) => item.payment.type == Payment.typeInstallment).length;
    final canvasWidth = MediaQuery.sizeOf(context).width;

    final cards = [
      StatCard(
        title: 'إجمالي المقبوضات',
        value: Formatters.amount(total),
        icon: Icons.payments_rounded,
        color: AppColors.success,
        footer: 'جميع الإيصالات',
      ),
      StatCard(
        title: 'عدد الإيصالات',
        value: '${_items.length}',
        icon: Icons.receipt_long_rounded,
        color: AppColors.accent,
        footer: 'سجل المدفوعات',
      ),
      StatCard(
        title: 'أقساط مسجّلة',
        value: '$installments',
        icon: Icons.account_balance_wallet_rounded,
        color: AppColors.warning,
        footer: 'من أصل ${_items.length}',
      ),
    ];

    final search = TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'بحث بالاسم أو رقم الإيصال أو الصف...',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        isDense: true,
      ),
      onChanged: (value) => setState(() => _query = value),
    );
    final filters = Wrap(
      spacing: 8,
      children: [
        _FilterChip(
          label: 'الكل',
          selected: _typeFilter == 'all',
          onTap: () => setState(() => _typeFilter = 'all'),
        ),
        _FilterChip(
          label: 'قسط',
          selected: _typeFilter == Payment.typeInstallment,
          onTap: () => setState(() => _typeFilter = Payment.typeInstallment),
        ),
        _FilterChip(
          label: 'دفعة كاملة',
          selected: _typeFilter == Payment.typeFull,
          onTap: () => setState(() => _typeFilter = Payment.typeFull),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(
          title: 'المالية والمدفوعات',
          subtitle: 'تسجيل الأقساط والدفعات الكاملة وطباعة الإيصالات',
          actions: [
            ElevatedButton.icon(
              onPressed: _addPayment,
              icon: const Icon(Icons.add_card_rounded, color: Colors.white),
              label: const Text('إضافة دفعة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 32, 0),
          child: canvasWidth < 900
              ? Column(
                  children: [
                    for (int i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      cards[i],
                    ],
                  ],
                )
              : Row(
                  children: [
                    for (int i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 16),
                      Expanded(child: cards[i]),
                    ],
                  ],
                ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 18, 32, 28),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE8EEF6)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: canvasWidth < 780
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text('المدفوعات الأخيرة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 10),
                              search,
                              const SizedBox(height: 10),
                              filters,
                            ],
                          )
                        : Row(
                            children: [
                              const Text('المدفوعات الأخيرة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                              const SizedBox(width: 16),
                              Expanded(child: search),
                              const SizedBox(width: 16),
                              filters,
                            ],
                          ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : visible.isEmpty
                            ? Center(
                                child: Text(
                                  _items.isEmpty ? 'لا توجد مدفوعات بعد. أضف أول دفعة للبدء.' : 'لا نتائج تطابق البحث.',
                                  style: TextStyle(color: isDark ? Colors.white54 : AppColors.muted, fontSize: 15),
                                ),
                              )
                            : Scrollbar(
                                thumbVisibility: true,
                                child: SingleChildScrollView(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: DataTable(
                                            headingRowColor: WidgetStateProperty.all(AppColors.navy),
                                            headingTextStyle: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                            dataRowMinHeight: 56,
                                            dataRowMaxHeight: 68,
                                            columnSpacing: 22,
                                            columns: const [
                                              DataColumn(label: Text('رقم الإيصال')),
                                              DataColumn(label: Text('الطالب')),
                                              DataColumn(label: Text('الصف')),
                                              DataColumn(label: Text('المبلغ'), numeric: true),
                                              DataColumn(label: Text('التاريخ')),
                                              DataColumn(label: Text('النوع')),
                                              DataColumn(label: Text('ملاحظات')),
                                              DataColumn(label: Text('إيصال')),
                                            ],
                                            rows: [
                                              for (final item in visible)
                                                DataRow(
                                                  cells: [
                                                    DataCell(Text(
                                                      item.payment.receiptNumber?.isNotEmpty == true
                                                          ? item.payment.receiptNumber!
                                                          : '—',
                                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                                    )),
                                                    DataCell(Text(item.studentName)),
                                                    DataCell(Text(item.studentGrade.isEmpty ? '—' : item.studentGrade)),
                                                    DataCell(Text(Formatters.amount(item.payment.amount))),
                                                    DataCell(Text(Formatters.displayDate(item.payment.date))),
                                                    DataCell(_TypeBadge(type: item.payment.type)),
                                                    DataCell(SizedBox(
                                                      width: 180,
                                                      child: Text(
                                                        item.payment.notes?.isNotEmpty == true ? item.payment.notes! : '—',
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    )),
                                                    DataCell(
                                                      _printingId != null && _printingId == item.payment.id
                                                          ? const SizedBox(
                                                              width: 22,
                                                              height: 22,
                                                              child: CircularProgressIndicator(strokeWidth: 2),
                                                            )
                                                          : Tooltip(
                                                              message: 'طباعة الإيصال',
                                                              child: IconButton(
                                                                onPressed: () => _printReceipt(item),
                                                                icon: const Icon(Icons.print_rounded),
                                                                color: AppColors.accent,
                                                              ),
                                                            ),
                                                    ),
                                                  ],
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.accent,
      labelStyle: TextStyle(
        color: selected ? Colors.white : null,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final String type;
  const _TypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    final isFull = type == Payment.typeFull;
    final color = isFull ? AppColors.success : AppColors.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isFull ? 'دفعة كاملة' : 'قسط',
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}
