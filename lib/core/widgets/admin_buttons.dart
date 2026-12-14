import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

enum AdminButtonVariant {
  primary,
  secondary,
  outline,
  danger,
  success,
}

/// Clean rectangular action button with subtle hover states and clear hierarchy.
class AdminButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final AdminButtonVariant variant;
  final bool compact;
  final bool loading;
  final bool expanded;

  const AdminButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.variant = AdminButtonVariant.secondary,
    this.compact = false,
    this.loading = false,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final height = compact ? 34.0 : 40.0;
    final horizontalPad = compact ? 12.0 : 16.0;
    final fontSize = compact ? 12.5 : 13.5;
    final iconSize = compact ? 15.0 : 17.0;

    final Color bg;
    final Color fg;
    final Color border;

    switch (variant) {
      case AdminButtonVariant.primary:
        bg = AppColors.accentGold;
        fg = const Color(0xFF1B1406);
        border = AppColors.accentGold;
      case AdminButtonVariant.secondary:
        bg = AppColors.adminSurfaceHover;
        fg = AppColors.adminTextPrimary;
        border = AppColors.adminBorderStrong;
      case AdminButtonVariant.outline:
        bg = Colors.transparent;
        fg = AppColors.adminTextPrimary;
        border = AppColors.adminBorder;
      case AdminButtonVariant.danger:
        bg = AppColors.error.withValues(alpha: 0.14);
        fg = const Color(0xFFFF7B85);
        border = AppColors.error.withValues(alpha: 0.45);
      case AdminButtonVariant.success:
        bg = AppColors.success.withValues(alpha: 0.15);
        fg = const Color(0xFF6DD474);
        border = AppColors.success.withValues(alpha: 0.45);
    }

    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          SizedBox(
            width: iconSize - 1,
            height: iconSize - 1,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: fg,
            ),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: iconSize, color: fg),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1.0 : 0.48,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border, width: 1),
          ),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              child: Center(
                widthFactor: expanded ? null : 1.0,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact square icon button for table and list row actions.
class AdminIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final bool danger;

  const AdminIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.color,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = danger
        ? const Color(0xFFFF7B85)
        : (color ?? AppColors.adminTextSecondary);
    final border = danger
        ? AppColors.error.withValues(alpha: 0.4)
        : AppColors.adminBorder;
    final bg = danger
        ? AppColors.error.withValues(alpha: 0.12)
        : AppColors.adminSurfaceAlt;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: border, width: 1),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(7),
            child: Icon(icon, size: 17, color: fg),
          ),
        ),
      ),
    );
  }
}
