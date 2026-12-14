import 'package:battlelingual_admin/core/components/app_painted_panel.dart';
import 'package:battlelingual_admin/core/constants/app_colors.dart';
import 'package:battlelingual_admin/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

/// Beveled octagonal medieval shield-button matching the BattleLingual mobile app,
/// enhanced with desktop web pointer cursor and subtle hover glow.
class AppPaintedButton extends StatefulWidget {
  final Widget? child;
  final VoidCallback? onPressed;

  final double? width;
  final double? height;

  final double borderWidth;
  final double cornerLength;

  final EdgeInsetsGeometry? padding;
  final List<Color>? backgroundColors;
  final List<Color>? borderColors;
  final Color? shadowColor;
  final String? sfxPath;

  const AppPaintedButton({
    super.key,
    this.child,
    this.onPressed,
    this.width,
    this.height,
    this.borderWidth = 2.4,
    this.cornerLength = 11.0,
    this.padding,
    this.backgroundColors,
    this.borderColors,
    this.shadowColor,
    this.sfxPath,
  });

  @override
  State<AppPaintedButton> createState() => _AppPaintedButtonState();
}

class _AppPaintedButtonState extends State<AppPaintedButton> {
  bool _isPressed = false;
  bool _isHovered = false;

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed == null) return;
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails details) {
    if (!_isPressed) return;
    setState(() => _isPressed = false);
    widget.onPressed?.call();
  }

  void _handleTapCancel() {
    if (!_isPressed) return;
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;

    return MouseRegion(
      cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (isEnabled && mounted) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (mounted && (_isHovered || _isPressed)) {
          setState(() {
            _isHovered = false;
            _isPressed = false;
          });
        }
      },
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        behavior: HitTestBehavior.opaque,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 110),
          opacity: isEnabled ? 1.0 : 0.58,
          child: AnimatedScale(
            scale: _isPressed ? 0.95 : (_isHovered && isEnabled ? 1.012 : 1.0),
            duration: const Duration(milliseconds: 95),
            curve: Curves.easeOut,
            child: SizedBox(
              width: widget.width,
              height: widget.height,
              child: CustomPaint(
                painter: ChamferedFramePainter(
                  borderWidth: widget.borderWidth,
                  cornerLength: widget.cornerLength,
                  backgroundColors: widget.backgroundColors ??
                      AppColors.paintedBackgroundColor,
                  borderColors:
                      widget.borderColors ?? AppColors.paintedBorderColor,
                  shadowColor: _isHovered && isEnabled
                      ? AppColors.borderGlow.withValues(alpha: 0.38)
                      : (widget.shadowColor ?? AppColors.buttonShadow),
                  shadowBlur: _isPressed ? 3.0 : (_isHovered ? 11.0 : 8.0),
                  shadowOffset:
                      _isPressed ? const Offset(0, 2) : const Offset(0, 4),
                  isHovered: _isHovered && isEnabled,
                ),
                child: Padding(
                  padding:
                      widget.padding ?? ResponsiveUtils.paddingAll(context, 8),
                  child: Center(
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
