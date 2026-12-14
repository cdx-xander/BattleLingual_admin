import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Displays a topic's small custom image icon (`https://...` or base64/data URI),
/// falling back to a common default icon when no image is set yet.
class TopicIconAvatar extends StatelessWidget {
  final String iconImage;
  final double size;
  final double borderRadius;

  const TopicIconAvatar({
    super.key,
    required this.iconImage,
    this.size = 40,
    this.borderRadius = 9,
  });

  Uint8List? _tryDecodeBase64(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return null;
    }
    try {
      final payload = trimmed.startsWith('data:image/')
          ? trimmed.substring(trimmed.indexOf(',') + 1)
          : trimmed;
      return base64Decode(payload);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = iconImage.trim();
    final isUrl =
        trimmed.startsWith('http://') || trimmed.startsWith('https://');
    final bytes = isUrl ? null : _tryDecodeBase64(trimmed);

    Widget fallbackIcon() => Icon(
          Icons.translate_rounded,
          color: AppColors.accentGold,
          size: size * 0.52,
        );

    Widget content;
    if (isUrl) {
      content = Image.network(
        trimmed,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallbackIcon(),
      );
    } else if (bytes != null) {
      content = Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallbackIcon(),
      );
    } else {
      content = fallbackIcon();
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.adminSurfaceAlt,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.adminBorder, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(child: content),
    );
  }
}
