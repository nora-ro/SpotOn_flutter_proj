import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/user_model.dart';

class ParchmentCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double borderWidth;

  const ParchmentCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.ink, width: borderWidth),
      ),
      child: child,
    );
  }
}


class StatusBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final bool dashed;

  const StatusBadge({
    super.key,
    required this.text,
    required this.bg,
    required this.fg,
    this.dashed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(2),
        border: dashed
            ? Border.all(color: fg.withValues(alpha: 0.6))
            : null,
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}


/// Bottom nav that changes by role. The active tab is always the last one
/// (Profile) here; make [currentIndex] a parameter when other screens use it.
class RoleBottomNav extends StatelessWidget {
  final UserRole role;
  final ValueChanged<int> onTap;

  const RoleBottomNav({super.key, required this.role, required this.onTap});

  List<BottomNavigationBarItem> get _items {
    BottomNavigationBarItem item(IconData i, String l) =>
        BottomNavigationBarItem(icon: Icon(i), label: l);

    switch (role) {
      case UserRole.student:
        return [
          item(Icons.explore_outlined, 'Home'),
          item(Icons.menu_book_outlined, 'History'),
          item(Icons.badge_outlined, 'Profile'),
        ];
      case UserRole.ta:
        return [
          item(Icons.dashboard_outlined, 'Dashboard'),
          item(Icons.description_outlined, 'Reports'),
          item(Icons.badge_outlined, 'Profile'),
        ];
      case UserRole.admin:
        return [
          item(Icons.map_outlined, 'Dashboard'),
          item(Icons.sensors, 'Calibration'),
          item(Icons.people_outline, 'Users'),
          item(Icons.badge_outlined, 'Profile'),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.ink, width: 1.5)),
      ),
      child: BottomNavigationBar(
        backgroundColor: AppColors.card,
        type: BottomNavigationBarType.fixed,
        currentIndex: items.length - 1,
        selectedItemColor: AppColors.maroon,
        unselectedItemColor: AppColors.ink,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: items,
        onTap: onTap,
      ),
    );
  }
}
