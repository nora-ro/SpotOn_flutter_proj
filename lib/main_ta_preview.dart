/*import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/ta/ta_reports_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SpotOnReportsPreviewApp());
}*/

import 'package:flutter/material.dart';
import 'package:spot_on/screens/ta/ta_reports_screen.dart';

void main() {
  runApp(const SpotOnReportsPreviewApp());
}

class SpotOnReportsPreviewApp extends StatelessWidget {
  const SpotOnReportsPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SpotOn - TA Reports',
      home: _ReportsPreviewHome(),
    );
  }
}

class _ReportsPreviewHome extends StatefulWidget {
  const _ReportsPreviewHome();

  @override
  State<_ReportsPreviewHome> createState() => _ReportsPreviewHomeState();
}

class _ReportsPreviewHomeState extends State<_ReportsPreviewHome> {
  int _navIndex = 1; // 1 = Reports

  @override
  Widget build(BuildContext context) {
    return TaReportsScreen(
      navIndex: _navIndex,
      onNavTap: (index) {
        setState(() => _navIndex = index);

        if (index != 1) {
          final tabName = index == 0 ? 'Dashboard' : 'Profile';
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 1),
              content: Text('Switched to $tabName tab (index: $index)'),
            ),
          );
        }
      },
    );
  }
}