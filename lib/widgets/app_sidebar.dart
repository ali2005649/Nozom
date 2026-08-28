import 'package:flutter/material.dart';
import '../theme/app_brand.dart';
import '../theme/app_colors.dart';
import '../theme/theme_provider.dart';

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String hint;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.hint,
  });
}

/// Sidebar / IndexedStack tab order used by [AppShell].
abstract final class AppNavIndex {
  static const int dashboard = 0;
  static const int students = 1;
  static const int payments = 2;
  static const int attendance = 3;
  static const int settings = 4;
}

const _navItems = [
  _NavItem(
    icon: Icons.space_dashboard_outlined,
    selectedIcon: Icons.space_dashboard_rounded,
    label: 'لوحة التحكم',
    hint: 'نظرة عامة وإحصائيات',
  ),
  _NavItem(
    icon: Icons.groups_outlined,
    selectedIcon: Icons.groups_rounded,
    label: 'إدارة الطلاب',
    hint: 'السجلات والبطاقات المدرسية',
  ),
  _NavItem(
    icon: Icons.account_balance_wallet_outlined,
    selectedIcon: Icons.account_balance_wallet_rounded,
    label: 'المالية والمدفوعات',
    hint: 'الأقساط والإيصالات',
  ),
  _NavItem(
    icon: Icons.fact_check_outlined,
    selectedIcon: Icons.fact_check_rounded,
    label: 'الحضور',
    hint: 'تسجيل الحضور والغياب',
  ),
  _NavItem(
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
    label: 'الإعدادات',
    hint: 'المظهر وتفضيلات النظام',
  ),
];

class AppSidebar extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const AppSidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  State<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends State<AppSidebar> with SingleTickerProviderStateMixin {
  static const double _collapsedWidth = 88;
  static const double _extendedWidth = 280;
  static const Duration _animDuration = Duration(milliseconds: 280);

  late final AnimationController _controller;
  late final Animation<double> _width;

  bool _userCollapsed = false;
  bool _autoCollapsed = false;
  bool _extended = true;
  bool _bound = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _animDuration);
    _width = Tween<double>(begin: _collapsedWidth, end: _extendedWidth).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final autoCollapsed = MediaQuery.sizeOf(context).width < 1180;
    final extended = !autoCollapsed && !_userCollapsed;
    _autoCollapsed = autoCollapsed;

    if (!_bound) {
      _bound = true;
      _extended = extended;
      _controller.value = extended ? 1.0 : 0.0;
      return;
    }

    if (extended != _extended) {
      _extended = extended;
      if (extended) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _userCollapsed = !_userCollapsed;
      _extended = !_autoCollapsed && !_userCollapsed;
    });
    if (_extended) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _width,
        builder: (context, child) {
          return SizedBox(
            width: _width.value,
            child: ClipRect(child: child),
          );
        },
        child: OverflowBox(
          alignment: AlignmentDirectional.centerStart,
          minWidth: _extendedWidth,
          maxWidth: _extendedWidth,
          child: SizedBox(
            width: _extendedWidth,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.navy, Color(0xFF071225)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 24,
                    offset: Offset(-6, 0),
                  ),
                ],
              ),
              child: _SidebarPanel(
                railCollapsed: !_extended,
                selectedIndex: widget.selectedIndex,
                onSelected: widget.onSelected,
                onToggle: _autoCollapsed ? null : _toggle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarPanel extends StatelessWidget {
  final bool railCollapsed;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback? onToggle;

  const _SidebarPanel({
    required this.railCollapsed,
    required this.selectedIndex,
    required this.onSelected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        const ColoredBox(color: AppColors.gold, child: SizedBox(height: 3, width: double.infinity)),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, 8),
          child: _BrandHeader(extended: true),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Divider(color: Colors.white.withValues(alpha: 0.12), height: 1),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            itemCount: _navItems.length,
            itemBuilder: (context, index) {
              final item = _navItems[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _SidebarTile(
                  item: item,
                  selected: selectedIndex == index,
                  extended: true,
                  onTap: () => onSelected(index),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
          child: Column(
            children: [
              const _ThemeToggle(extended: true),
              if (onToggle != null) ...[
                const SizedBox(height: 8),
                Tooltip(
                  message: railCollapsed ? 'توسيع القائمة' : 'طي القائمة',
                  child: InkWell(
                    onTap: onToggle,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Icon(
                        railCollapsed ? Icons.menu_rounded : Icons.menu_open_rounded,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'الإصدار 1.1.3',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BrandHeader extends StatelessWidget {
  final bool extended;
  const _BrandHeader({required this.extended});

  @override
  Widget build(BuildContext context) {
    final logo = Container(
      width: extended ? 56 : 48,
      height: extended ? 56 : 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.35),
            blurRadius: 16,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        AppBrand.logoAsset,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.school_rounded, color: AppColors.navy, size: 28),
      ),
    );

    if (!extended) {
      return Center(child: logo);
    }

    return Row(
      children: [
        logo,
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppBrand.name,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  height: 1.2,
                ),
              ),
              SizedBox(height: 2),
              Text(
                AppBrand.tagline,
                style: TextStyle(
                  color: AppColors.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SidebarTile extends StatefulWidget {
  final _NavItem item;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  const _SidebarTile({
    required this.item,
    required this.selected,
    required this.extended,
    required this.onTap,
  });

  @override
  State<_SidebarTile> createState() => _SidebarTileState();
}

class _SidebarTileState extends State<_SidebarTile> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final bg = selected
        ? Colors.white.withValues(alpha: 0.12)
        : (_hovering ? Colors.white.withValues(alpha: 0.06) : Colors.transparent);

    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.symmetric(horizontal: widget.extended ? 12 : 0, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: BorderDirectional(
          start: BorderSide(
            color: selected ? AppColors.gold : Colors.transparent,
            width: 3,
          ),
        ),
      ),
      child: widget.extended
          ? Row(
              children: [
                Icon(
                  selected ? widget.item.selectedIcon : widget.item.icon,
                  color: selected ? AppColors.gold : Colors.white70,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white70,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            )
          : Center(
              child: Icon(
                selected ? widget.item.selectedIcon : widget.item.icon,
                color: selected ? AppColors.gold : Colors.white70,
                size: 24,
              ),
            ),
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: Tooltip(
        message: widget.extended ? widget.item.hint : widget.item.label,
        waitDuration: const Duration(milliseconds: 400),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(14),
          child: tile,
        ),
      ),
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  final bool extended;
  const _ThemeToggle({required this.extended});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: themeProvider,
      builder: (context, _) {
        final isDark = themeProvider.isDarkMode;
        return InkWell(
          onTap: themeProvider.toggleTheme,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: extended ? 12 : 8, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: extended ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: AppColors.gold,
                  size: 20,
                ),
                if (extended) ...[
                  const SizedBox(width: 10),
                  Text(
                    isDark ? 'الوضع النهاري' : 'الوضع الليلي',
                    style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
