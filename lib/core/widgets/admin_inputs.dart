import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Clean search input for admin tables and directories.
class AdminSearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hintText;
  final VoidCallback? onClear;
  final bool hasText;

  const AdminSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.hintText,
    this.onClear,
    this.hasText = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(
          color: AppColors.adminTextPrimary,
          fontSize: 13.5,
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: AppColors.adminSurfaceAlt,
          hintText: hintText,
          hintStyle: const TextStyle(
            color: AppColors.adminTextMuted,
            fontSize: 13,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 18,
            color: AppColors.adminTextMuted,
          ),
          suffixIcon: hasText && onClear != null
              ? IconButton(
                  onPressed: onClear,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.adminTextSecondary,
                  ),
                )
              : null,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.adminBorder, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide:
                const BorderSide(color: AppColors.accentGold, width: 1.4),
          ),
        ),
      ),
    );
  }
}

/// Option descriptor for [AdminFilterChips].
class AdminFilterOption<T> {
  final T value;
  final String label;
  final int? count;

  const AdminFilterOption({
    required this.value,
    required this.label,
    this.count,
  });
}

/// Clean filter pill selector for list screens.
class AdminFilterChips<T> extends StatelessWidget {
  final List<AdminFilterOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  const AdminFilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final opt in options)
          _FilterChipItem(
            label: opt.count != null ? '${opt.label} (${opt.count})' : opt.label,
            selected: opt.value == selected,
            onTap: () => onSelected(opt.value),
          ),
      ],
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 34,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accentGold.withValues(alpha: 0.16)
              : AppColors.adminSurfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? AppColors.accentGold.withValues(alpha: 0.6)
                : AppColors.adminBorder,
            width: 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              widthFactor: 1.0,
              child: Text(
                label,
                style: TextStyle(
                  color: selected
                      ? AppColors.accentGold
                      : AppColors.adminTextSecondary,
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
