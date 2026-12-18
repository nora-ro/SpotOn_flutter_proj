import 'package:flutter/material.dart';

import '../../core/app_routes.dart';
import '../../services/firestore_user_repository.dart';
import '../shared/profile_screen.dart';
import 'lab_calibration_screen.dart' as calibration;
import 'manage_users_screen.dart';

/// تنقل موحّد لتابات الأدمن: 0 Dashboard · 1 Calibration · 2 Users · 3 Profile.
/// أي شاشة أدمن تناديه بسطر واحد: adminNavigate(context, currentIndex, tappedIndex)
void adminNavigate(BuildContext context, int current, int target) {
  if (target == current) return;
  final nav = Navigator.of(context);

  // دايمًا نبدأ من الـ Dashboard عشان زر الرجوع يرجع له
  nav.pushNamedAndRemoveUntil(AppRoutes.adminHome, (route) => false);

  switch (target) {
    case 1:
      nav.push(MaterialPageRoute(builder: (_) => const calibration.HomePage()));
      break;
    case 2:
      nav.push(MaterialPageRoute(
        builder: (_) =>
            ManageUsersScreen(repository: FirestoreUserRepository()),
      ));
      break;
    case 3:
      nav.push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
      break;
  }
}
