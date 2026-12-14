import 'package:flutter/material.dart';
import 'package:spot_on/screens/admin/admin_dashboard_screen.dart';

/// Preview خاص بشاشة الأدمن (من غير ما نلمس main.dart بتاع الفريق):
///   flutter run -t lib/main_admin.dart
void main() => runApp(const AdminPreviewApp());

class AdminPreviewApp extends StatefulWidget {
  const AdminPreviewApp({super.key});

  @override
  State<AdminPreviewApp> createState() => _AdminPreviewAppState();
}

class _AdminPreviewAppState extends State<AdminPreviewApp> {
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SpotOn - Admin',
      home: Builder(
        builder: (context) => AdminDashboardScreen(
          navIndex: _navIndex,
          onNavTap: (i) {
            setState(() => _navIndex = i);
            if (i != 0) {
              const tabs = ['Dashboard', 'Calibration', 'Users', 'Profile'];
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(SnackBar(
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 1),
                  content: Text('Switched to ${tabs[i]} tab'),
                ));
            }
          },
        ),
      ),
    );
  }
}
