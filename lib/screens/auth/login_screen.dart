import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_spacing.dart';
import '../../core/app_text.dart';
import '../../componants/parchment_background.dart';

class LoginScreen extends StatefulWidget {
  final Future<void> Function(String email, String passphrase)? onSignIn;
  final VoidCallback? onForgotPassphrase;
  final VoidCallback? onSignUpTap;

  const LoginScreen({
    super.key,
    this.onSignIn,
    this.onForgotPassphrase,
    this.onSignUpTap,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passphraseController = TextEditingController();

  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (widget.onSignIn == null) return;

    setState(() => _loading = true);

    try {
      await widget.onSignIn!(
        _emailController.text.trim(),
        _passphraseController.text,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_getErrorMessage(e)),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String _getErrorMessage(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your university email';
    }

    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your passphrase';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ParchmentBackground(
        child: SafeArea(
          child: Stack(
            children: [
              const Positioned(top: 18, right: 20, child: _FaintCompass()),

              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageHorizontal,
                  vertical: 22,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height - 90,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // SpotOn logo
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.maroon,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.sand,
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.explore_outlined,
                                color: AppColors.card,
                                size: 22,
                              ),
                            ),

                            const SizedBox(width: 12),

                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SPOTON',
                                  style: AppText.cardTitle.copyWith(
                                    fontSize: 16,
                                    letterSpacing: 1,
                                  ),
                                ),
                                Text(
                                  'University Attendance Atlas',
                                  style: AppText.subtitle.copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        Text(
                          'REVEAL YOUR MAP',
                          style: AppText.title.copyWith(fontSize: 22),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          'Enter your university credentials to unlock your campus attendance ledger.',
                          style: AppText.body.copyWith(height: 1.35),
                        ),

                        const Spacer(),

                        const SizedBox(height: 20),

                        // Login card
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppSpacing.cardRadius,
                            ),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'University Email',
                                  style: AppText.bodyBold.copyWith(
                                    fontSize: 14,
                                  ),
                                ),

                                const SizedBox(height: 6),

                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autocorrect: false,
                                  style: AppText.body.copyWith(
                                    color: AppColors.textDark,
                                  ),
                                  validator: _validateEmail,
                                  decoration: _fieldDecoration(
                                    hint: 'n.elmasry@univ.edu',
                                    prefixIcon: Icons.mail_outline,
                                  ),
                                ),

                                const SizedBox(height: 16),

                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Passphrase',
                                      style: AppText.bodyBold.copyWith(
                                        fontSize: 14,
                                      ),
                                    ),

                                    GestureDetector(
                                      onTap: widget.onForgotPassphrase,
                                      child: Text(
                                        'Forgot passphrase?',
                                        style: AppText.badge.copyWith(
                                          fontSize: 12,
                                          color: AppColors.maroon,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 6),

                                TextFormField(
                                  controller: _passphraseController,
                                  obscureText: _obscure,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submit(),
                                  style: AppText.body.copyWith(
                                    color: AppColors.textDark,
                                  ),
                                  validator: _validatePassword,
                                  decoration: _fieldDecoration(
                                    hint: '••••••••••••',
                                    prefixIcon: Icons.vpn_key_outlined,
                                    suffixIcon: IconButton(
                                      onPressed: () {
                                        setState(() {
                                          _obscure = !_obscure;
                                        });
                                      },
                                      icon: Icon(
                                        _obscure
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: AppColors.textMuted,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 20),

                                // Sign in button
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: _loading ? null : _submit,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.ink,
                                      foregroundColor: AppColors.card,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                    child: _loading
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.card,
                                            ),
                                          )
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                'Sign In',
                                                style: AppText.bodyBold
                                                    .copyWith(
                                                      color: AppColors.card,
                                                    ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Icon(
                                                Icons.arrow_forward,
                                                size: 18,
                                              ),
                                            ],
                                          ),
                                  ),
                                ),

                                const SizedBox(height: 14),

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline,
                                      size: 15,
                                      color: AppColors.syncedFg,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Cached credentials remain active offline',
                                      style: AppText.subtitle.copyWith(
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        const Spacer(),

                        const SizedBox(height: 24),

                        // Sign up navigation
                        Center(
                          child: GestureDetector(
                            onTap: widget.onSignUpTap,
                            child: RichText(
                              text: TextSpan(
                                style: AppText.body.copyWith(fontSize: 14),
                                children: [
                                  const TextSpan(text: 'New to the registry? '),
                                  TextSpan(
                                    text: 'Sign Up',
                                    style: AppText.bodyBold.copyWith(
                                      fontSize: 14,
                                      color: AppColors.maroon,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppText.body,
      filled: true,
      fillColor: AppColors.bgTop.withValues(alpha: 0.45),
      prefixIcon: Icon(prefixIcon, color: AppColors.textMuted, size: 19),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(2),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(2),
        borderSide: const BorderSide(color: AppColors.border, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(2),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(2),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
    );
  }
}

// Decorative compass
class _FaintCompass extends StatelessWidget {
  const _FaintCompass();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(64, 64),
      painter: _FaintCompassPainter(),
    );
  }
}

class _FaintCompassPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.divider
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final center = Offset(size.width / 2, size.height / 2);

    canvas.drawCircle(center, 26, paint);

    canvas.drawLine(
      Offset(center.dx, 0),
      Offset(center.dx, size.height),
      paint,
    );

    canvas.drawLine(Offset(0, center.dy), Offset(size.width, center.dy), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
