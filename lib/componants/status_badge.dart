// lib/widgets/status_badge.dart
import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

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

  factory StatusBadge.success(String label) => StatusBadge(
      label: label,
      background: AppColors.successBg,
      borderColor: AppColors.successBorder);

  factory StatusBadge.danger(String label) => StatusBadge(
      label: label,
      background: AppColors.dangerBg,
      borderColor: AppColors.danger);

  @override
  Widget build(BuildContext context) => DottedBorder(
        options: RoundedRectDottedBorderOptions(
          color: borderColor,
          strokeWidth: 1,
          dashPattern: const [3, 2],
          radius: const Radius.circular(2),
          padding: EdgeInsets.zero,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          color: background,
          child: Text(label, style: AppText.badge.copyWith(color: borderColor)),
        ),
      );
}