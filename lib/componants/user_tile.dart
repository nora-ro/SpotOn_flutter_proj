// lib/widgets/user_tile.dart
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text.dart';
import '../models/app_user.dart';
import 'role_badge.dart';
import 'status_badge.dart';

class UserTile extends StatelessWidget {
  final AppUser user;
  final bool showDivider;
  final VoidCallback? onTap;

  const UserTile({
    super.key,
    required this.user,
    this.showDivider = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sub = user.studentId != null
        ? '${user.email} · ID ${user.studentId}'
        : user.email;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.tilePadding),
        decoration: BoxDecoration(
          border: showDivider
              ? const Border(
                  top: BorderSide(
                      color: AppColors.divider,
                      width: AppSpacing.dividerWidth))
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(user.name.toUpperCase(), style: AppText.cardTitle),
                      RoleBadge(role: user.role),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(sub, style: AppText.body),
                ],
              ),
            ),
            const SizedBox(width: 8),
            user.status == UserStatus.active
                ? StatusBadge.success('Active')
                : StatusBadge.danger('Suspended'),
          ],
        ),
      ),
    );
  }
}