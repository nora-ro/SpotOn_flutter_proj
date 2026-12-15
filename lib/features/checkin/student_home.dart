import 'package:flutter/material.dart';
import '../../core/app_routes.dart';
import '../../services/auth_service.dart';
import 'data/firestore_repository.dart';
import 'data/repository.dart';
import 'screens/home_page.dart';

/// هوم الطالب: بيجيب بيانات الطالب المسجّل دخوله من Firebase
/// وبيفتح صفحة الـ Check In مربوطة بـ Firestore.
class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  late final Future<StudentProfile?> _future = _load();

  Future<StudentProfile?> _load() async {
    final user = await AuthService.instance.getCurrentUser();
    if (user == null) return null;
    return StudentProfile(
        uid: user.id, name: user.name, id: user.studentId ?? '');
  }

  Future<void> _signOut() async {
    await AuthService.instance.signOut();
    if (!mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StudentProfile?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final p = snap.data;
        if (p == null) {
          // مفيش مستخدم مسجّل => رجّعه لصفحة الدخول
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.of(context)
                  .pushNamedAndRemoveUntil(AppRoutes.login, (r) => false);
            }
          });
          return const Scaffold(body: SizedBox.shrink());
        }
        return HomePage(
          repo: FirestoreRepository(p),
          profile: p,
          onSignOut: _signOut,
        );
      },
    );
  }
}
