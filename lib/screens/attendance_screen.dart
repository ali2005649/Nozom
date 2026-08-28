import 'package:flutter/material.dart';

import '../database_helper.dart';
import '../models/attendance.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import '../widgets/app_page_header.dart';
import '../widgets/stat_card.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _db = DatabaseHelper.instance;
  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _students = [];
  final Map<int, Attendance> _records = {};
  DateTime _date = DateTime.now();
  String _query = '';
  String _courseFilter = 'الكل';
  bool _loading = true;
  final Set<int> _savingIds = {};

  String get _isoDate => Formatters.isoDate(_date);

  bool get _isToday {
    final now = DateTime.now();
    return _date.year == now.year && _date.month == now.month && _date.day == now.day;
  }

  List<String> get _courses {
    final set = <String>{};
    for (final student in _students) {
      final course = student['grade']?.toString().trim() ?? '';
      if (course.isNotEmpty) set.add(course);
    }
    final list = set.toList()..sort();
    return ['الكل', ...list];
  }

  List<Map<String, dynamic>> get _visible {
    return _students.where((student) {
      final name = student['name']?.toString().toLowerCase() ?? '';
      final course = student['grade']?.toString() ?? '';
      final matchesCourse = _courseFilter == 'الكل' || course == _courseFilter;
      if (!matchesCourse) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return name.contains(q) || course.toLowerCase().contains(q);
    }).toList();
  }

  int _count(String status) => _records.values.where((row) => row.status == status).length;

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
    setState(() => _loading = true);
    final students = await _db.getAllStudents();
    students.sort(
      (a, b) => (a['name']?.toString() ?? '').compareTo(b['name']?.toString() ?? ''),
    );
    final records = await _db.getAttendanceMapByDate(_isoDate);
    if (!mounted) return;
    setState(() {
      _students = students;
      _records
        ..clear()
        ..addAll(records);
      if (!_courses.contains(_courseFilter)) {
        _courseFilter = 'الكل';
      }
      _loading = false;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      locale: const Locale('ar'),
      helpText: 'تاريخ الحضور',
      cancelText: 'إلغاء',
      confirmText: 'اختيار',
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() => _date = picked);
    await _load();
  }

  Future<void> _setStatus(Map<String, dynamic> student, String status) async {
    final id = (student['id'] as num).toInt();
    if (_savingIds.contains(id)) return;

    final previous = _records[id];
    setState(() {
      _savingIds.add(id);
      _records[id] = Attendance(
        id: previous?.id,
        studentId: id,
        date: _isoDate,
        status: status,
      );
    });

    try {
      final saved = await _db.upsertAttendance(studentId: id, date: _isoDate, status: status);
      if (!mounted) return;
      setState(() {
        _records[id] = saved;
        _savingIds.remove(id);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (previous == null) {
          _records.remove(id);
        } else {
          _records[id] = previous;
        }
        _savingIds.remove(id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر حفظ الحضور: $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasWidth = MediaQuery.sizeOf(context).width;
    final compact = canvasWidth < 900;
    final present = _count(Attendance.statusPresent);
    final absent = _count(Attendance.statusAbsent);
    final leave = _count(Attendance.statusLeave);
    final marked = _records.length;
    final total = _students.length;
    final unmarked = (total - marked).clamp(0, total);

    final cards = [
      StatCard(
        title: 'حاضر',
        value: '$present',
        icon: Icons.check_circle_rounded,
        color: AppColors.success,
        footer: total == 0 ? 'لا طلاب بعد' : 'من أصل $total طالب',
      ),
      StatCard(
        title: 'غائب',
        value: '$absent',
        icon: Icons.cancel_rounded,
        color: AppColors.danger,
        footer: total == 0 ? 'لا طلاب بعد' : 'من أصل $total طالب',
      ),
      StatCard(
        title: 'إجازة',
        value: '$leave',
        icon: Icons.beach_access_rounded,
        color: AppColors.warning,
        footer: unmarked == 0 ? 'اكتمل تسجيل اليوم' : '$unmarked بدون تسجيل',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(
          title: 'الحضور',
          subtitle: _isToday
              ? 'تسجيل حضور وغياب وإجازات الطلاب لليوم'
              : 'عرض وتعديل سجل ${Formatters.displayDate(_isoDate)}',
          actions: [
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event_rounded, size: 18),
              label: Text(_isToday ? 'اليوم  ·  ${Formatters.displayDate(_isoDate)}' : Formatters.displayDate(_isoDate)),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? Colors.white : AppColors.navy,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _loading ? null : _load,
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
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 32, 0),
          child: compact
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
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: compact
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                '${_isToday ? 'سجل اليوم' : 'سجل ${Formatters.displayDate(_isoDate)}'} ($marked / $total)',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 10),
                              _searchField(isDark),
                            ],
                          )
                        : Row(
                            children: [
                              Text(
                                '${_isToday ? 'سجل اليوم' : 'سجل ${Formatters.displayDate(_isoDate)}'} ($marked / $total)',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 16),
                              Expanded(child: _searchField(isDark)),
                            ],
                          ),
                  ),
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      itemCount: _courses.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final course = _courses[index];
                        final selected = course == _courseFilter;
                        return ChoiceChip(
                          label: Text(course),
                          selected: selected,
                          onSelected: (_) => setState(() => _courseFilter = course),
                          selectedColor: AppColors.accent,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : null,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _students.isEmpty
                            ? Center(
                                child: Text(
                                  'لا يوجد طلاب مسجّلون. أضف طالباً أولاً من تبويب إدارة الطلاب.',
                                  style: TextStyle(color: isDark ? Colors.white54 : AppColors.muted, fontSize: 15),
                                ),
                              )
                            : _visible.isEmpty
                                ? Center(
                                    child: Text(
                                      'لا نتائج تطابق البحث.',
                                      style: TextStyle(color: isDark ? Colors.white54 : AppColors.muted, fontSize: 15),
                                    ),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    itemCount: _visible.length,
                                    separatorBuilder: (context, index) => Divider(
                                      height: 1,
                                      color: isDark ? Colors.white10 : const Color(0xFFE8EEF6),
                                    ),
                                    itemBuilder: (context, index) {
                                      final student = _visible[index];
                                      final id = (student['id'] as num).toInt();
                                      return _AttendanceRow(
                                        name: student['name']?.toString() ?? 'بدون اسم',
                                        course: student['grade']?.toString() ?? 'غير محدد',
                                        status: _records[id]?.status,
                                        busy: _savingIds.contains(id),
                                        compact: compact,
                                        onChanged: (status) => _setStatus(student, status),
                                      );
                                    },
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

  Widget _searchField(bool isDark) {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'ابحث بالاسم أو الكورس...',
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
  }
}

class _AttendanceRow extends StatelessWidget {
  final String name;
  final String course;
  final String? status;
  final bool busy;
  final bool compact;
  final ValueChanged<String> onChanged;

  const _AttendanceRow({
    required this.name,
    required this.course,
    required this.status,
    required this.busy,
    required this.compact,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final info = Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.person_rounded, color: AppColors.accent, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  course,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final toggles = _StatusToggles(
      status: status,
      busy: busy,
      onChanged: onChanged,
    );

    if (compact) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            info,
            const SizedBox(height: 12),
            toggles,
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(child: info),
          const SizedBox(width: 16),
          SizedBox(width: 360, child: toggles),
        ],
      ),
    );
  }
}

class _StatusToggles extends StatelessWidget {
  final String? status;
  final bool busy;
  final ValueChanged<String> onChanged;

  const _StatusToggles({
    required this.status,
    required this.busy,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatusChip(
            label: 'حاضر',
            icon: Icons.check_circle_rounded,
            color: AppColors.success,
            selected: status == Attendance.statusPresent,
            enabled: !busy,
            onTap: () => onChanged(Attendance.statusPresent),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatusChip(
            label: 'غائب',
            icon: Icons.cancel_rounded,
            color: AppColors.danger,
            selected: status == Attendance.statusAbsent,
            enabled: !busy,
            onTap: () => onChanged(Attendance.statusAbsent),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatusChip(
            label: 'إجازة',
            icon: Icons.beach_access_rounded,
            color: AppColors.warning,
            selected: status == Attendance.statusLeave,
            enabled: !busy,
            onTap: () => onChanged(Attendance.statusLeave),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color : color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        mouseCursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : color.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: selected ? Colors.white : color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: selected ? Colors.white : color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
