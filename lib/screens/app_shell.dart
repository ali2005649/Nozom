import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_sidebar.dart';
import 'attendance_screen.dart';
import 'dashboard_screen.dart';
import 'payments_screen.dart';
import 'settings_screen.dart';
import 'students_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = AppNavIndex.dashboard;
  int _dashboardEpoch = 0;
  int _studentsEpoch = 0;
  int _paymentsEpoch = 0;
  int _attendanceEpoch = 0;

  void _selectTab(int index) {
    setState(() {
      if (index == AppNavIndex.dashboard && _selectedIndex != AppNavIndex.dashboard) {
        _dashboardEpoch++;
      }
      _selectedIndex = index;
    });
  }

  void _onStudentAdded() {
    setState(() {
      _studentsEpoch++;
      _paymentsEpoch++;
      _attendanceEpoch++;
    });
  }

  void _onDummyDataGenerated() {
    setState(() {
      _dashboardEpoch++;
      _studentsEpoch++;
      _paymentsEpoch++;
      _attendanceEpoch++;
      _selectedIndex = AppNavIndex.dashboard;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.canvasDark : AppColors.canvas,
      body: Row(
        textDirection: TextDirection.rtl,
        children: [
          AppSidebar(
            selectedIndex: _selectedIndex,
            onSelected: _selectTab,
          ),
          Expanded(
            child: RepaintBoundary(
              child: _AppShellBody(
                selectedIndex: _selectedIndex,
                dashboardEpoch: _dashboardEpoch,
                studentsEpoch: _studentsEpoch,
                paymentsEpoch: _paymentsEpoch,
                attendanceEpoch: _attendanceEpoch,
                isDark: isDark,
                onNavigate: _selectTab,
                onStudentAdded: _onStudentAdded,
                onDummyDataGenerated: _onDummyDataGenerated,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppShellBody extends StatelessWidget {
  final int selectedIndex;
  final int dashboardEpoch;
  final int studentsEpoch;
  final int paymentsEpoch;
  final int attendanceEpoch;
  final bool isDark;
  final ValueChanged<int> onNavigate;
  final VoidCallback onStudentAdded;
  final VoidCallback onDummyDataGenerated;

  const _AppShellBody({
    required this.selectedIndex,
    required this.dashboardEpoch,
    required this.studentsEpoch,
    required this.paymentsEpoch,
    required this.attendanceEpoch,
    required this.isDark,
    required this.onNavigate,
    required this.onStudentAdded,
    required this.onDummyDataGenerated,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: isDark ? AppColors.canvasDark : AppColors.canvas,
      child: IndexedStack(
        index: selectedIndex,
        children: [
          RepaintBoundary(
            child: DashboardScreen(
              key: ValueKey(dashboardEpoch),
              onNavigate: onNavigate,
              onStudentAdded: onStudentAdded,
            ),
          ),
          RepaintBoundary(
            child: StudentsScreen(key: ValueKey(studentsEpoch)),
          ),
          RepaintBoundary(
            child: PaymentsScreen(key: ValueKey(paymentsEpoch)),
          ),
          RepaintBoundary(
            child: AttendanceScreen(key: ValueKey(attendanceEpoch)),
          ),
          RepaintBoundary(
            child: SettingsScreen(onDummyDataGenerated: onDummyDataGenerated),
          ),
        ],
      ),
    );
  }
}
