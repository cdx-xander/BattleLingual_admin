import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Subtle dimmed artwork backdrop used only on the sign-in screen.
class BrandBackdrop extends StatelessWidget {
  final String imagePath;
  final double topAlpha;
  final double midAlpha;
  final double bottomAlpha;

  const BrandBackdrop({
    super.key,
    this.imagePath = 'assets/splash.png',
    this.topAlpha = 0.90,
    this.midAlpha = 0.86,
    this.bottomAlpha = 0.95,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: AppColors.adminBg,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.backgroundDark.withValues(alpha: topAlpha),
                  AppColors.backgroundMid.withValues(alpha: midAlpha),
                  AppColors.backgroundDark.withValues(alpha: bottomAlpha),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Crisp multi-color Google 'G' mark rendered without external SVG dependencies.
class GoogleBrandMark extends StatelessWidget {
  final double size;

  const GoogleBrandMark({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleMarkPainter(),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.44;
    final stroke = size.shortestSide * 0.2;
    final arcRect = Rect.fromCircle(center: center, radius: radius);

    void arc(double startDeg, double sweepDeg, Color color) {
      const toRad = 3.1415926535 / 180.0;
      canvas.drawArc(
        arcRect,
        startDeg * toRad,
        sweepDeg * toRad,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
    }

    arc(-42, -92, const Color(0xFFEA4335));
    arc(-134, -88, const Color(0xFFFBBC05));
    arc(-222, -96, const Color(0xFF34A853));
    arc(42, -55, const Color(0xFF4285F4));
    canvas.drawLine(
      Offset(center.dx, center.dy + stroke * 0.05),
      Offset(center.dx + radius + stroke * 0.45, center.dy + stroke * 0.05),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
