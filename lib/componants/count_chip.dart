// lib/widgets/count_chip.dart  ("12 entries" / "148 enrolled")
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

class CountChip extends StatelessWidget {
  final String label;
  const CountChip(this.label, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(label, style: AppText.badge),
      );
}