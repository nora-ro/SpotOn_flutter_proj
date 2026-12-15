import 'package:flutter/material.dart';

class TaBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  // في حال لم يمرر المستدعي دالة onTap، يمكن تمرير مسارات الشاشات أو التعامل معها لاحقاً
  final VoidCallback? onDashboardTap;
  final VoidCallback? onReportsTap;
  final VoidCallback? onProfileTap;

  const TaBottomNav({
    super.key,
    required this.currentIndex,
    this.onTap,
    this.onDashboardTap,
    this.onReportsTap,
    this.onProfileTap,
  });

  // ألوان متناسقة مع طابع Parchment
  static const Color _barBg = Color(0xFFE6CE9C);
  static const Color _activeColor = Color(0xFF4A3021);
  static const Color _inactiveColor = Color(0xFF8C6D46);
  static const Color _borderColor = Color(0xFF9E7F56);

  void _handleTap(int index) {
    if (onTap != null) {
      onTap!(index);
      return;
    }

    switch (index) {
      case 0:
        onDashboardTap?.call();
        break;
      case 1:
        onReportsTap?.call();
        break;
      case 2:
        onProfileTap?.call();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _barBg,
        border: Border(
          top: BorderSide(color: _borderColor, width: 1.2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                label: 'Dashboard',
                icon: Icons.fact_check_outlined,
                activeIcon: Icons.fact_check,
                isSelected: currentIndex == 0,
                activeColor: _activeColor,
                inactiveColor: _inactiveColor,
                onTap: () => _handleTap(0),
              ),
              _NavItem(
                label: 'Reports',
                icon: Icons.description_outlined,
                activeIcon: Icons.description,
                isSelected: currentIndex == 1,
                activeColor: _activeColor,
                inactiveColor: _inactiveColor,
                onTap: () => _handleTap(1),
              ),
              _NavItem(
                label: 'Profile',
                icon: Icons.badge_outlined,
                activeIcon: Icons.badge,
                isSelected: currentIndex == 2,
                activeColor: _activeColor,
                inactiveColor: _inactiveColor,
                onTap: () => _handleTap(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? activeColor : inactiveColor;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: color,
              size: 22,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontFamily: 'Georgia',
                decoration: isSelected
                    ? TextDecoration.underline
                    : TextDecoration.none,
                decorationColor: activeColor,
                decorationThickness: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}