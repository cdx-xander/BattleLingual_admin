import 'package:flutter/material.dart';

class ResponsiveUtils {
  ResponsiveUtils._();

  static const double designWidth = 1280;
  static const double designHeight = 760;

  static double width(BuildContext context, double value) => value;

  static double height(BuildContext context, double value) => value;

  static double fontSize(BuildContext context, double value) => value;

  static double scale(BuildContext context, double value) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final factor = (screenWidth / designWidth).clamp(0.85, 1.15);
    return value * factor;
  }

  static EdgeInsets paddingAll(BuildContext context, double value) {
    return EdgeInsets.all(scale(context, value));
  }

  static EdgeInsets paddingSymmetric(
    BuildContext context, {
    double horizontal = 0,
    double vertical = 0,
  }) {
    return EdgeInsets.symmetric(
      horizontal: horizontal,
      vertical: vertical,
    );
  }

  static EdgeInsets paddingOnly(
    BuildContext context, {
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) {
    return EdgeInsets.only(left: left, top: top, right: right, bottom: bottom);
  }
}
