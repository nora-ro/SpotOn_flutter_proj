import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_text.dart';


class StatusBadge extends StatelessWidget {
  final String label;
  final Color background;
  final Color borderColor;

  const StatusBadge({
    super.key,
    required this.label,
    required this.background,
    required this.borderColor,
  });

  factory StatusBadge.success(String label) {
    return StatusBadge(
      label: label,
      background: AppColors.successBg,
      borderColor: AppColors.successBorder,
    );
  }

  factory StatusBadge.danger(String label) {
    return StatusBadge(
      label: label,
      background: AppColors.dangerBg,
      borderColor: AppColors.danger,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(
          color: borderColor,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        label,
        style: AppText.badge.copyWith(color: borderColor),
      ),
    );
  }
}