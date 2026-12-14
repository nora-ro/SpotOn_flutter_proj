// lib/widgets/role_badge.dart
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../models/app_user.dart';

class RoleBadge extends StatelessWidget {
  final UserRole role;
  const RoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final Color bg;
    Color text = AppColors.textDark;
    Color? border;

    switch (role) {
      case UserRole.admin:
        label = 'Admin'; bg = AppColors.roleAdminBg; text = AppColors.card;
        break;
      case UserRole.ta:
        label = 'TA'; bg = AppColors.roleTaBg;
        break;
      case UserRole.student:
        label = 'Student'; bg = AppColors.roleStudentBg; border = AppColors.divider;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: border != null ? Border.all(color: border) : null,
      ),
      child: Text(label, style: AppText.badge.copyWith(color: text)),
    );
  }
}