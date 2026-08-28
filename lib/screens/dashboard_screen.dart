import 'package:flutter/material.dart';

import '../database_helper.dart';
import '../theme/app_brand.dart';
import '../theme/app_colors.dart';
import '../widgets/app_page_header.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/generate_dummy_data_button.dart';
import '../widgets/stat_card.dart';
import '../widgets/student_form_dialog.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigate;
  final VoidCallback? onStudentAdded;

  const DashboardScreen({
    super.key,
    this.onNavigate,
    this.onStudentAdded,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  bool _loading = true;
  int _studentCount = 0;
  int _classCount = 0;
  double _paymentsTotal = 0;
  int _presentToday = 0;
  int _attendanceToday = 0;
  List<Map<String, dynamic>> _grades = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _openAddStudent() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => const StudentFormDialog(),
    );
    if (saved == true && mounted) {
      widget.onStudentAdded?.call();
      setState(() => _loading = true);
      await _load();
    }
  }

  Future<void> _load() async {
    final students = await _db.getAllStudents();
    final grades = await _db.getGradeStatistics();
    final payments = await _db.getAllPayments();
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final attendance = await _db.getAttendanceByDate(today);

    if (!mounted) return;
    setState(() {
      _studentCount = students.length;
      _classCount = grades.length;
      _paymentsTotal = payments.fold(0, (sum, p) => sum + p.amount);
      _attendanceToday = attendance.length;
      _presentToday = attendance.where((a) => a.status == 'present').length;
      _grades = grades;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayLabel = _arabicDate(DateTime.now());
    final canvasWidth = MediaQuery.sizeOf(context).width;
    final wide = canvasWidth >= 1180;
    final mid = canvasWidth >= 780;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(
          title: 'لوحة التحكم',
          subtitle: 'مرحباً بك في ${AppBrand.name}  ·  $todayLabel',
          actions: [
            GenerateDummyDataButton(
              outlined: true,
              onGenerated: () {
                widget.onStudentAdded?.call();
                setState(() => _loading = true);
                _load();
              },
            ),
            OutlinedButton.icon(
              onPressed: () {
                setState(() => _loading = true);
                _load();
              },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('تحديث'),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? Colors.white : AppColors.navy,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(32, 12, 32, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _HeroBanner(),
                      const SizedBox(height: 22),
                      _StatsGrid(
                        wide: wide,
                        mid: mid,
                        studentCount: _studentCount,
                        classCount: _classCount,
                        paymentsTotal: _paymentsTotal,
                        presentToday: _presentToday,
                        attendanceToday: _attendanceToday,
                      ),
                      const SizedBox(height: 22),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: _GradesPanel(grades: _grades)),
                            const SizedBox(width: 22),
                            Expanded(flex: 2, child: _quickShortcuts()),
                          ],
                        )
                      else ...[
                        _GradesPanel(grades: _grades),
                        const SizedBox(height: 22),
                        _quickShortcuts(),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _quickShortcuts() {
    return _QuickShortcutsPanel(
      onAddStudent: _openAddStudent,
      onOpenPayments: () => widget.onNavigate?.call(AppNavIndex.payments),
      onOpenAttendance: () => widget.onNavigate?.call(AppNavIndex.attendance),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [AppColors.navy, AppColors.navyLight, AppColors.royal],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
                      ),
                      child: const Text(
                        AppBrand.name,
                        style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700, fontSize: 12.5),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'نظرة شاملة على المؤسسة التعليمية',
                      style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'تابع أعداد الطلاب والصفوف والمدفوعات والحضور من مكان واحد.',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 15, height: 1.6),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Container(
                width: 88,
                height: 88,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Image.asset(
                  AppBrand.logoAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.school_rounded, size: 40, color: AppColors.navy),
                ),
              ),
            ],
          ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final bool wide;
  final bool mid;
  final int studentCount;
  final int classCount;
  final double paymentsTotal;
  final int presentToday;
  final int attendanceToday;

  const _StatsGrid({
    required this.wide,
    required this.mid,
    required this.studentCount,
    required this.classCount,
    required this.paymentsTotal,
    required this.presentToday,
    required this.attendanceToday,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      StatCard(
        title: 'إجمالي الطلاب',
        value: '$studentCount',
        icon: Icons.groups_rounded,
        color: AppColors.accent,
        footer: 'في جميع الصفوف',
      ),
      StatCard(
        title: 'الصفوف والشعب',
        value: '$classCount',
        icon: Icons.class_rounded,
        color: const Color(0xFF7C3AED),
        footer: 'شعب مسجّلة',
      ),
      StatCard(
        title: 'إجمالي المدفوعات',
        value: _formatMoney(paymentsTotal),
        icon: Icons.payments_rounded,
        color: AppColors.success,
        footer: 'جميع الإيصالات',
      ),
      StatCard(
        title: 'حضور اليوم',
        value: attendanceToday == 0 ? '—' : '$presentToday / $attendanceToday',
        icon: Icons.fact_check_rounded,
        color: AppColors.warning,
        footer: attendanceToday == 0 ? 'لم يُسجَّل حضور بعد' : 'حاضر من أصل المسجّلين',
      ),
    ];

    if (wide) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 16),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    if (mid) {
      return Column(
        children: [
          Row(children: [Expanded(child: cards[0]), const SizedBox(width: 16), Expanded(child: cards[1])]),
          const SizedBox(height: 16),
          Row(children: [Expanded(child: cards[2]), const SizedBox(width: 16), Expanded(child: cards[3])]),
        ],
      );
    }

    return Column(
      children: [
        for (int i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          cards[i],
        ],
      ],
    );
  }

  String _formatMoney(double value) {
    if (value == 0) return '0';
    return value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 2);
  }
}

String _arabicDate(DateTime date) {
  const weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  const months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]} ${date.year}';
}

class _GradesPanel extends StatelessWidget {
  final List<Map<String, dynamic>> grades;
  const _GradesPanel({required this.grades});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxCount = grades.fold<int>(0, (m, g) {
      final c = (g['count'] as num?)?.toInt() ?? 0;
      return c > m ? c : m;
    });

    return _Panel(
      title: 'توزيع الطلاب حسب الصف',
      child: grades.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'لا توجد صفوف بعد. ابدأ بإضافة الطلاب.',
                  style: TextStyle(color: isDark ? Colors.white54 : AppColors.muted),
                ),
              ),
            )
          : Column(
              children: grades.map((g) {
                final name = g['grade']?.toString() ?? 'غير محدد';
                final count = (g['count'] as num?)?.toInt() ?? 0;
                final ratio = maxCount == 0 ? 0.0 : count / maxCount;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          Text(
                            '$count طالب',
                            style: TextStyle(color: isDark ? Colors.white54 : AppColors.muted, fontSize: 13),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio.clamp(0.08, 1),
                          minHeight: 8,
                          backgroundColor: isDark ? Colors.white10 : const Color(0xFFE8EEF6),
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _QuickShortcutsPanel extends StatelessWidget {
  final VoidCallback onAddStudent;
  final VoidCallback onOpenPayments;
  final VoidCallback onOpenAttendance;

  const _QuickShortcutsPanel({
    required this.onAddStudent,
    required this.onOpenPayments,
    required this.onOpenAttendance,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        icon: Icons.person_add_alt_1_rounded,
        title: 'أضف طالباً جديداً',
        subtitle: 'فتح نموذج التسجيل مباشرة',
        onTap: onAddStudent,
      ),
      (
        icon: Icons.receipt_long_rounded,
        title: 'سجّل الأقساط',
        subtitle: 'الانتقال إلى المالية والمدفوعات',
        onTap: onOpenPayments,
      ),
      (
        icon: Icons.event_available_rounded,
        title: 'ثبّت حضور اليوم',
        subtitle: 'الانتقال إلى تبويب الحضور',
        onTap: onOpenAttendance,
      ),
    ];

    return _Panel(
      title: 'اختصارات سريعة',
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 8),
              child: _ShortcutTile(
                icon: items[i].icon,
                title: items[i].title,
                subtitle: items[i].subtitle,
                onTap: items[i].onTap,
              ),
            ),
        ],
      ),
    );
  }
}

class _ShortcutTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  State<_ShortcutTile> createState() => _ShortcutTileState();
}

class _ShortcutTileState extends State<_ShortcutTile> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hoverFill = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : AppColors.accent.withValues(alpha: 0.08);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Material(
        color: _hovering ? hoverFill : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(14),
          hoverColor: Colors.transparent,
          splashColor: AppColors.accent.withValues(alpha: 0.12),
          mouseCursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _hovering
                    ? AppColors.accent.withValues(alpha: isDark ? 0.35 : 0.22)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: _hovering ? 0.16 : 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(widget.icon, color: AppColors.accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: isDark ? Colors.white : AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        style: TextStyle(
                          height: 1.35,
                          fontSize: 12.5,
                          color: isDark ? Colors.white54 : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_left_rounded,
                  size: 22,
                  color: _hovering ? AppColors.accent : AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final String title;
  final Widget child;

  const _Panel({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE8EEF6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppColors.navy,
            ),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}
