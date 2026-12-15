/*
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'core/app_colors.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/app_routes.dart';
import 'models/user_model.dart';

import 'screens/auth/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';

import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SpotOnApp());
}

class SpotOnApp extends StatefulWidget {
  const SpotOnApp({super.key});

  @override
  State<SpotOnApp> createState() => _SpotOnAppState();
}

class _SpotOnAppState extends State<SpotOnApp> {
  final GlobalKey<NavigatorState> _navigatorKey =
  GlobalKey<NavigatorState>();

  Future<void> _checkSession() async {
    try {
      final user = await AuthService.instance.getCurrentUser();

      if (user == null) {
        _goTo(AppRoutes.login);
        return;
      }

      if (user.status == UserStatus.suspended) {
        await AuthService.instance.signOut();
        _goTo(AppRoutes.login);
        return;
      }

      _goTo(_getHomeRoute(user.role));
    } catch (e) {
      _goTo(AppRoutes.login);
    }
  }

  String _getHomeRoute(UserRole role) {
    switch (role) {
      case UserRole.student:
        return AppRoutes.studentHome;
      case UserRole.ta:
        return AppRoutes.taHome;
      case UserRole.admin:
        return AppRoutes.adminHome;
    }
  }

  void _goTo(String route) {
    _navigatorKey.currentState?.pushNamedAndRemoveUntil(
      route,
          (route) => false,
    );
  }

  Future<void> _signIn(String email, String passphrase) async {
    final user = await AuthService.instance.signIn(
      email: email,
      passphrase: passphrase,
    );

    _goTo(_getHomeRoute(user.role));
  }

  Future<void> _signUp({
    required UserRole role,
    required String fullName,
    required String email,
    required String? studentId,
    required String passphrase,
  }) async {
    final user = await AuthService.instance.register(
      role: role,
      fullName: fullName,
      email: email,
      studentId: studentId,
      passphrase: passphrase,
    );

    _goTo(_getHomeRoute(user.role));
  }


  Future<void> _forgotPassword() async {
    final context = _navigatorKey.currentContext;
    if (context == null) return;

    final controller = TextEditingController();

    final email = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        String? errorMessage;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                width: 420,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  border: Border.all(
                    color: AppColors.ink,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.18),
                      blurRadius: 18,
                      offset: const Offset(5, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Icon
                    Center(
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: AppColors.bgTop,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.ink,
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.lock_reset_rounded,
                          color: AppColors.ink,
                          size: 27,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Title
                    Text(
                      'Reset Password',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cinzel(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Description
                    Text(
                      'Forgot your password? No worries. '
                          'Enter your email address and we will '
                          'send you a link to reset it.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.crimsonText(
                        fontSize: 15,
                        color: AppColors.textMuted,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Email label
                    Text(
                      'EMAIL ADDRESS',
                      style: GoogleFonts.crimsonText(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        letterSpacing: 1,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Email input
                    TextField(
                      controller: controller,
                      autofocus: true,
                      keyboardType: TextInputType.emailAddress,
                      style: GoogleFonts.crimsonText(
                        fontSize: 15,
                        color: AppColors.ink,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter your email',
                        hintStyle: GoogleFonts.crimsonText(
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                        prefixIcon: const Icon(
                          Icons.email_outlined,
                          color: AppColors.textMuted,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: AppColors.bgTop.withValues(alpha: 0.45),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(2),
                          borderSide: const BorderSide(
                            color: AppColors.divider,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(2),
                          borderSide: const BorderSide(
                            color: AppColors.ink,
                            width: 1.5,
                          ),
                        ),
                        errorText: errorMessage,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.ink,
                              side: const BorderSide(
                                color: AppColors.ink,
                              ),
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            child: Text(
                              'CANCEL',
                              style: GoogleFonts.crimsonText(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              final value = controller.text.trim();

                              if (value.isEmpty) {
                                setDialogState(() {
                                  errorMessage = 'Email is required.';
                                });
                                return;
                              }

                              if (!value.contains('@') ||
                                  !value.contains('.')) {
                                setDialogState(() {
                                  errorMessage = 'Enter a valid email.';
                                });
                                return;
                              }

                              Navigator.pop(dialogContext, value);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.ink,
                              foregroundColor: AppColors.card,
                              elevation: 0,
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            child: Text(
                              'SEND LINK',
                              style: GoogleFonts.crimsonText(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    controller.dispose();

    if (email == null || email.isEmpty) return;

    try {
      await AuthService.instance.resetPassword(email);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password reset email sent successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Route<dynamic> _generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute(
          builder: (_) => LoginScreen(
            onSignIn: _signIn,
            onForgotPassphrase: _forgotPassword,
            onSignUpTap: () => _goTo(AppRoutes.register),
          ),
        );

      case AppRoutes.register:
        return MaterialPageRoute(
          builder: (_) => RegisterScreen(
            onSignUp: _signUp,
            onSignInTap: () => _goTo(AppRoutes.login),
          ),
        );

      case AppRoutes.studentHome:
        return MaterialPageRoute(
          builder: (_) => const HomePlaceholder(
            title: 'Student Dashboard',
          ),
        );

      case AppRoutes.taHome:
        return MaterialPageRoute(
          builder: (_) => const HomePlaceholder(
            title: 'TA Dashboard',
          ),
        );

      case AppRoutes.adminHome:
        return MaterialPageRoute(
          builder: (_) => const HomePlaceholder(
            title: 'Admin Dashboard',
          ),
        );

      default:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Text('Page not found'),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'SpotOn',
      onGenerateRoute: _generateRoute,
      home: SplashScreen(
        onFinished: _checkSession,
      ),
    );
  }
}

class HomePlaceholder extends StatelessWidget {
  final String title;

  const HomePlaceholder({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            onPressed: () async {
              await AuthService.instance.signOut();

              if (!context.mounted) return;

              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.login,
                    (route) => false,
              );
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Text(
          '$title - Coming Soon',
          style: const TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
*/
/*
import 'package:flutter/material.dart';
import 'package:spot_on/screens/ta/ta_reports_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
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
 */
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:spot_on/screens/shared/contact_support_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const ContactTestApp());
}

class ContactTestApp extends StatelessWidget {
  const ContactTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const ContactSupportScreen(
        senderId: 'test_student_01',
        senderName: 'Test Student',
        senderRole: 'student',
      ),
    );
  }
}