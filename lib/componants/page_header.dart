// lib/widgets/page_header.dart
import 'package:flutter/material.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text.dart';
import 'count_chip.dart';

class PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? chipLabel;

  const PageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.chipLabel,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal, AppSpacing.headerTop,
            AppSpacing.pageHorizontal, AppSpacing.headerBottom),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title.toUpperCase(), style: AppText.title),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.subtitle),
                ],
              ),
            ),
            if (chipLabel != null) CountChip(chipLabel!),
          ],
        ),
      );
}