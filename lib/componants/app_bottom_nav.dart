// lib/widgets/app_bottom_nav.dart
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text.dart';

class NavItem {
  final IconData icon;
  final String label;
  const NavItem({required this.icon, required this.label});
}

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavItem> items;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // الارتفاع بيتحدد من المحتوى + الحدّ، فمفيش overflow
      constraints: const BoxConstraints(minHeight: AppSpacing.navHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.navBar,
        border: Border(
          top: BorderSide(
            color: AppColors.navBorder,
            width: AppSpacing.navBorderWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(items.length, (i) {
            final selected = i == currentIndex;
            final color =
                selected ? AppColors.danger : AppColors.navUnselected;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(items[i].icon, color: color, size: 22),
                  const SizedBox(height: 2),
                  Text(items[i].label,
                      style: AppText.nav.copyWith(color: color)),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}