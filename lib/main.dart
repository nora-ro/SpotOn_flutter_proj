import 'package:flutter/material.dart';
import 'screens/shared/contact_support_screen.dart';

void main() {
  runApp(const SpotOnTestApp());
}

class SpotOnTestApp extends StatelessWidget {
  const SpotOnTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SpotOn - Contact Support Test',
      theme: ThemeData(
        useMaterial3: true,
      ),
      home: const ContactSupportScreen(),
    );
  }
}