import 'package:flutter/material.dart';

import '../database_helper.dart';
import '../theme/app_colors.dart';

class GenerateDummyDataButton extends StatefulWidget {
  final VoidCallback? onGenerated;
  final bool outlined;

  const GenerateDummyDataButton({
    super.key,
    this.onGenerated,
    this.outlined = false,
  });

  @override
  State<GenerateDummyDataButton> createState() => _GenerateDummyDataButtonState();
}

class _GenerateDummyDataButtonState extends State<GenerateDummyDataButton> {
  bool _busy = false;

  Future<void> _run() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('توليد بيانات وهمية'),
        content: const Text(
          'سيتم حذف البيانات الحالية واستبدالها بـ 20 طالباً مع مدفوعات وحضور لآخر 7 أيام. هل تريد المتابعة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('توليد البيانات'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final summary = await DatabaseHelper.instance.generateDummyData(clearExisting: true);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      widget.onGenerated?.call();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'تم إنشاء ${summary.students} طالباً، ${summary.payments} دفعة، و${summary.attendance} سجل حضور',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر توليد البيانات: $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = _busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
          )
        : const Text('توليد بيانات وهمية');

    final icon = _busy ? null : const Icon(Icons.auto_awesome_rounded, size: 18);

    if (widget.outlined) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return OutlinedButton.icon(
        onPressed: _busy ? null : _run,
        icon: icon ?? const SizedBox.shrink(),
        label: child,
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? Colors.white : AppColors.navy,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }

    return ElevatedButton.icon(
      onPressed: _busy ? null : _run,
      icon: icon ?? const SizedBox.shrink(),
      label: child,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
