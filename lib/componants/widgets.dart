import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/models.dart';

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
        border: dashed ? Border.all(color: fg.withValues(alpha: .6)) : null,
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

const Map<UserRole, List<String>> kTabRoutes = {
  UserRole.student: ['/student-home', '/student-history', '/profile'],
  UserRole.ta: ['/ta-dashboard', '/ta-reports', '/profile'],
  UserRole.admin: [
    '/admin-dashboard',
    '/admin-calibration',
    '/admin-users',
    '/profile',
  ],
};

const Map<UserRole, List<String>> kTabLabels = {
  UserRole.student: ['Home', 'History', 'Profile'],
  UserRole.ta: ['Dashboard', 'Reports', 'Profile'],
  UserRole.admin: ['Dashboard', 'Calibration', 'Users', 'Profile'],
};

int profileTabIndex(UserRole role) => kTabRoutes[role]!.length - 1;

int tabIndexOf(UserRole role, String route) {
  final i = kTabRoutes[role]!.indexOf(route);
  return i < 0 ? 0 : i;
}

void goToTab(BuildContext context, UserRole role, int index) {
  Navigator.of(context).pushReplacementNamed(
    kTabRoutes[role]![index],
    arguments: role,
  );
}

class RoleBottomNav extends StatelessWidget {
  final UserRole role;
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const RoleBottomNav({
    super.key,
    required this.role,
    required this.currentIndex,
    this.onTap,
  });

  static const Map<String, IconData> _icons = {
    'Home': Icons.explore_outlined,
    'History': Icons.menu_book_outlined,
    'Dashboard': Icons.dashboard_outlined,
    'Reports': Icons.description_outlined,
    'Calibration': Icons.sensors,
    'Users': Icons.people_outline,
    'Profile': Icons.badge_outlined,
  };

  List<BottomNavigationBarItem> get _items {
    return [
      for (final label in kTabLabels[role]!)
        BottomNavigationBarItem(
          icon: Icon(
            (role == UserRole.admin && label == 'Dashboard')
                ? Icons.map_outlined
                : _icons[label],
          ),
          label: label,
        ),
    ];
  }

  void _handleTap(BuildContext context, int index) {
    if (index == currentIndex) return;
    if (onTap != null) {
      onTap!(index);
    } else {
      goToTab(context, role, index);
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
        currentIndex: currentIndex.clamp(0, items.length - 1),
        selectedItemColor: AppColors.maroon,
        unselectedItemColor: AppColors.ink,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: items,
        onTap: (i) => _handleTap(context, i),
      ),
    );
  }
}

class IdentityCard extends StatelessWidget {
  final AppUser user;
  const IdentityCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return ParchmentCard(
      borderWidth: 1.5,
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.maroon,
            child: Text(
              user.initials,
              style: const TextStyle(
                color: AppColors.card,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      user.name.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.ink,
                      ),
                    ),
                    StatusBadge(
                      text: user.roleLabel,
                      bg: AppColors.ink,
                      fg: AppColors.card,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(user.email, style: const TextStyle(fontSize: 12)),
                if (user.id.isNotEmpty)
                  Text(
                    'ID ${user.id}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SyncStatusCard extends StatelessWidget {
  final SyncInfo sync;
  const SyncStatusCard({super.key, required this.sync});

  @override
  Widget build(BuildContext context) {
    final synced = sync.isSynced;
    final last = sync.lastSync == null
        ? ''
        : ' Last sync: ${formatSyncDate(sync.lastSync!)}.';

    final String body;
    if (sync.total == 0) {
      body = 'No attendance stamps inscribed yet.';
    } else if (synced) {
      body =
          'All ${sync.total} attendance stamps are inscribed in the campus ledger.$last';
    } else {
      body =
          '${sync.pending} of ${sync.total} stamps are waiting for a connection.$last';
    }

    return ParchmentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                synced ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                size: 20,
                color: AppColors.ink,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'OFFLINE SYNC STATUS',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.ink,
                  ),
                ),
              ),
              StatusBadge(
                text: synced ? 'Synced' : 'Pending',
                bg: synced ? AppColors.syncedBg : AppColors.pendingBg,
                fg: synced ? AppColors.syncedFg : AppColors.pendingFg,
                dashed: true,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(body, style: const TextStyle(fontSize: 12, height: 1.4)),
        ],
      ),
    );
  }
}

class ContactSupportTile extends StatelessWidget {
  final VoidCallback onTap;
  const ContactSupportTile({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: ParchmentCard(
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppColors.sand,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mark_email_unread_outlined, size: 20),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CONTACT SUPPORT',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Send a parchment note to lab operations',
                    style: TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class SignOutButton extends StatelessWidget {
  final VoidCallback onPressed;
  const SignOutButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.logout, size: 18),
        label: const Text('Sign Out'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.maroon,
          foregroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}

String formatSyncDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  String two(int n) => n.toString().padLeft(2, '0');
  final h12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final ampm = d.hour >= 12 ? 'PM' : 'AM';
  return '${months[d.month - 1]} ${d.day}, ${d.year} at '
      '${two(h12)}:${two(d.minute)}:${two(d.second)} $ampm';
}
