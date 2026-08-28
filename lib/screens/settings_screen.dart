import 'package:flutter/material.dart';

import '../theme/app_brand.dart';
import '../theme/app_colors.dart';
import '../theme/theme_provider.dart';
import '../widgets/app_page_header.dart';
import '../widgets/generate_dummy_data_button.dart';

class SettingsScreen extends StatelessWidget {
  final VoidCallback? onDummyDataGenerated;

  const SettingsScreen({super.key, this.onDummyDataGenerated});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppPageHeader(
          title: 'الإعدادات',
          subtitle: 'تخصيص مظهر النظام ومعلومات المؤسسة',
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(32, 12, 32, 32),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                  children: [
                    _SettingsCard(
                      title: 'المظهر',
                      child: AnimatedBuilder(
                        animation: themeProvider,
                        builder: (context, _) {
                          return Row(
                            children: [
                              Expanded(
                                child: _ThemeChoice(
                                  label: 'نهاري',
                                  icon: Icons.light_mode_rounded,
                                  selected: !themeProvider.isDarkMode,
                                  onTap: () => themeProvider.setTheme(ThemeMode.light),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _ThemeChoice(
                                  label: 'ليلي',
                                  icon: Icons.dark_mode_rounded,
                                  selected: themeProvider.isDarkMode,
                                  onTap: () => themeProvider.setTheme(ThemeMode.dark),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    _SettingsCard(
                      title: 'بيانات تجريبية (مؤقت)',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'يملأ قاعدة البيانات بـ 20 طالباً عربياً، ومدفوعات بالدينار العراقي، وسجلات حضور لآخر 7 أيام لتجربة لوحة التحكم.',
                            style: TextStyle(
                              height: 1.55,
                              color: isDark ? Colors.white70 : AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: GenerateDummyDataButton(onGenerated: onDummyDataGenerated),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _SettingsCard(
                      title: 'عن النظام',
                      child: Column(
                        children: [
                          _InfoRow(
                            icon: Icons.school_rounded,
                            label: 'المنتج',
                            value: AppBrand.name,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 12),
                          _InfoRow(
                            icon: Icons.apps_rounded,
                            label: 'اسم النظام',
                            value: AppBrand.tagline,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 12),
                          _InfoRow(
                            icon: Icons.verified_rounded,
                            label: 'الإصدار',
                            value: '1.1.3',
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SettingsCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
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
              fontSize: 18,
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

class _ThemeChoice extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppColors.accent
                : (Theme.of(context).brightness == Brightness.dark ? Colors.white24 : const Color(0xFFD6DEE8)),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? AppColors.accent : AppColors.muted, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.accent : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.accent, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 12.5, color: isDark ? Colors.white54 : AppColors.muted)),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: isDark ? Colors.white : AppColors.navy,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
