import 'package:flutter/material.dart';

/// شريط التنقل السفلي للأدمن: Dashboard · Calibration · Users · Profile
/// بنفس طابع Parchment بتاع TaBottomNav.
class AdminBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const AdminBottomNav({super.key, required this.currentIndex, this.onTap});

  static const Color _barBg = Color(0xFFE6CE9C);
  static const Color _activeColor = Color(0xFF8C2D2D);
  static const Color _inactiveColor = Color(0xFF3A2416);
  static const Color _borderColor = Color(0xFF3A2416);

  static const _items = <_Item>[
    _Item('Dashboard', Icons.map_outlined, Icons.map),
    _Item('Calibration', Icons.wifi_tethering, Icons.wifi_tethering),
    _Item('Users', Icons.people_outline, Icons.people),
    _Item('Profile', Icons.badge_outlined, Icons.badge),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _barBg,
        border: Border(top: BorderSide(color: _borderColor, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (int i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap?.call(i),
                    child: _NavCell(
                      item: _items[i],
                      selected: i == currentIndex,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const _Item(this.label, this.icon, this.activeIcon);
}

class _NavCell extends StatelessWidget {
  final _Item item;
  final bool selected;
  const _NavCell({required this.item, required this.selected});

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AdminBottomNav._activeColor
        : AdminBottomNav._inactiveColor;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(selected ? item.activeIcon : item.icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          item.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontFamily: 'Georgia',
            fontWeight: selected ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
