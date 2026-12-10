import 'package:battlelingual_admin/core/components/app_painted_panel.dart';
import 'package:battlelingual_admin/core/constants/app_colors.dart';
import 'package:battlelingual_admin/core/utils/responsive_utils.dart';
import 'package:flutter/material.dart';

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
    this.borderWidth = 3.0,
    this.cornerLength = 14.0,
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
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _isPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: CustomPaint(
            painter: ChamferedFramePainter(
              borderWidth: widget.borderWidth,
              cornerLength: widget.cornerLength,
              backgroundColors:
                  widget.backgroundColors ?? AppColors.paintedBackgroundColor,
              borderColors:
                  widget.borderColors ?? AppColors.paintedBorderColor,
              shadowColor: widget.shadowColor ?? AppColors.buttonShadow,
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
    );
  }
}
