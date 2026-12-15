import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/user_model.dart';
import '../../componants/widgets.dart';


class ProfileScreen extends StatelessWidget {
  final AppUser user;
  final SyncInfo sync;
  final VoidCallback onContactSupport;
  final VoidCallback onSignOut;
  final ValueChanged<int> onNavTap;

  const ProfileScreen({
    super.key,
    required this.user,
    required this.sync,
    required this.onContactSupport,
    required this.onSignOut,
    required this.onNavTap,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.bgTop, AppColors.bgBottom],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              const Text(
                'PERSONAL REGISTRY',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Identity card & offline ledger status',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 16),
              IdentityCard(user: user),
              const SizedBox(height: 12),
              SyncStatusCard(sync: sync),
              const SizedBox(height: 12),
              ContactSupportTile(onTap: onContactSupport),
              const SizedBox(height: 14),
              SignOutButton(onPressed: () => _confirmSignOut(context)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: RoleBottomNav(role: user.role, onTap: onNavTap),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Sign out?'),
        content: const Text(
          'Cached credentials will be cleared from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (ok == true) onSignOut();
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
    final last = formatSyncDate(sync.lastSync);
    final body = synced
        ? 'All ${sync.total} attendance stamps are inscribed in the campus ledger. Last sync: $last.'
        : '${sync.pending} of ${sync.total} stamps are waiting for a connection. Last sync: $last.';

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

/// "Dec 10, 2026 at 09:14:25 AM"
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
