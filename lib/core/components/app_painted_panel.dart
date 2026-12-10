import 'package:battlelingual_admin/core/constants/app_colors.dart';
import 'package:battlelingual_admin/core/utils/responsive_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Builds an octagonal chamfered-corner path for custom painted frames.
Path buildChamferedPath(Size size, double cornerLength) {
  final cut = cornerLength.clamp(0.0, size.shortestSide / 2);

  return Path()
    ..moveTo(cut, 0)
    ..lineTo(size.width - cut, 0)
    ..lineTo(size.width, cut)
    ..lineTo(size.width, size.height - cut)
    ..lineTo(size.width - cut, size.height)
    ..lineTo(cut, size.height)
    ..lineTo(0, size.height - cut)
    ..lineTo(0, cut)
    ..close();
}

/// Clips child widgets to the same octagonal chamfered shape as [AppPaintedPanel].
class ChamferedClipper extends CustomClipper<Path> {
  final double cornerLength;

  const ChamferedClipper({required this.cornerLength});

  @override
  Path getClip(Size size) => buildChamferedPath(size, cornerLength);

  @override
  bool shouldReclip(covariant ChamferedClipper oldClipper) {
    return cornerLength != oldClipper.cornerLength;
  }
}

class AppPaintedPanel extends StatelessWidget {
  final Widget? child;

  final double? width;
  final double? height;

  final double borderWidth;
  final double cornerLength;

  final EdgeInsetsGeometry? padding;
  final List<Color>? backgroundColors;
  final List<Color>? borderColors;
  final Color? shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;
  final bool clipChild;

  const AppPaintedPanel({
    super.key,
    this.child,
    this.width,
    this.height,
    this.borderWidth = 3.0,
    this.cornerLength = 14.0,
    this.padding,
    this.backgroundColors,
    this.borderColors,
    this.shadowColor,
    this.shadowBlur = 8.0,
    this.shadowOffset = const Offset(0, 5),
    this.clipChild = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = Padding(
      padding: padding ?? ResponsiveUtils.paddingAll(context, 10),
      child: child,
    );

    if (clipChild) {
      content = ClipPath(
        clipper: ChamferedClipper(cornerLength: cornerLength),
        child: content,
      );
    }

    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: ChamferedFramePainter(
          borderWidth: borderWidth,
          cornerLength: cornerLength,
          backgroundColors: backgroundColors ?? AppColors.paintedBackgroundColor,
          borderColors: borderColors ?? AppColors.paintedBorderColor,
          shadowColor: shadowColor ?? AppColors.buttonShadow,
          shadowBlur: shadowBlur,
          shadowOffset: shadowOffset,
        ),
        child: content,
      ),
    );
  }
}

/// Shared custom painter for octagonal chamfered game panels and buttons.
class ChamferedFramePainter extends CustomPainter {
  final double borderWidth;
  final double cornerLength;
  final List<Color> backgroundColors;
  final List<Color> borderColors;
  final Color shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;

  const ChamferedFramePainter({
    required this.borderWidth,
    required this.cornerLength,
    this.backgroundColors = AppColors.paintedBackgroundColor,
    this.borderColors = AppColors.paintedBorderColor,
    this.shadowColor = AppColors.buttonShadow,
    this.shadowBlur = 8.0,
    this.shadowOffset = const Offset(0, 5),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = buildChamferedPath(size, cornerLength);

    // Shadow / optional outer glow
    final shadowPaint = Paint()
      ..color = shadowColor
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        shadowBlur,
      );

    canvas.drawPath(
      path.shift(shadowOffset),
      shadowPaint,
    );

    // Background gradient
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: backgroundColors,
      ).createShader(rect);

    canvas.drawPath(path, bgPaint);

    // Metallic border
    final borderPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: borderColors,
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant ChamferedFramePainter oldDelegate) {
    return borderWidth != oldDelegate.borderWidth ||
        cornerLength != oldDelegate.cornerLength ||
        shadowColor != oldDelegate.shadowColor ||
        shadowBlur != oldDelegate.shadowBlur ||
        shadowOffset != oldDelegate.shadowOffset ||
        !listEquals(backgroundColors, oldDelegate.backgroundColors) ||
        !listEquals(borderColors, oldDelegate.borderColors);
  }
}
