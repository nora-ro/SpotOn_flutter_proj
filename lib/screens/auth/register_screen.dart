import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_spacing.dart';
import '../../core/app_text.dart';
import '../../models/user_model.dart';
import '../../componants/parchment_background.dart';

class RegisterScreen extends StatefulWidget {
  final Future<void> Function({
    required UserRole role,
    required String fullName,
    required String email,
    required String? studentId,
    required String passphrase,
  })?
  onSignUp;

  final VoidCallback? onSignInTap;

  const RegisterScreen({super.key, this.onSignUp, this.onSignInTap});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _passphraseController = TextEditingController();

  UserRole _role = UserRole.student;

  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _studentIdController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (widget.onSignUp == null) return;

    setState(() => _loading = true);

    try {
      await widget.onSignUp!(
        role: _role,
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        studentId: _role == UserRole.student
            ? _studentIdController.text.trim()
            : null,
        passphrase: _passphraseController.text,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter your full name';
    }

    if (value.trim().length < 3) {
      return 'Name must be at least 3 characters';
    }

    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter your university email';
    }

    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }

    return null;
  }

  String? _validateStudentId(String? value) {
    if (_role != UserRole.student) return null;

    if (value == null || value.trim().isEmpty) {
      return 'Enter your student ID';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Enter your passphrase';
    }

    if (value.length < 6) {
      return 'Passphrase must be at least 6 characters';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ParchmentBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageHorizontal,
              vertical: 18,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top navigation
                Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.maybePop(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          size: 18,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Text(
                      'SPOTON REGISTRY',
                      style: AppText.cardTitle.copyWith(
                        fontSize: 15,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                Text(
                  'INSCRIBE YOUR NAME',
                  style: AppText.title.copyWith(fontSize: 22),
                ),

                const SizedBox(height: 4),

                Text(
                  'Enroll with your university email to access lab check-ins.',
                  style: AppText.body,
                ),

                const SizedBox(height: 18),

                // Registration card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    border: Border.all(color: AppColors.border, width: 1.5),
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Role',
                          style: AppText.bodyBold.copyWith(fontSize: 14),
                        ),

                        const SizedBox(height: 8),

                        // Role selection
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.sand,
                            border: Border.all(color: AppColors.divider),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _RoleOption(
                                  label: 'Student',
                                  icon: Icons.school_outlined,
                                  selected: _role == UserRole.student,
                                  onTap: () {
                                    setState(() {
                                      _role = UserRole.student;
                                    });
                                  },
                                ),
                              ),

                              Expanded(
                                child: _RoleOption(
                                  label: 'TA',
                                  icon: Icons.assignment_ind_outlined,
                                  selected: _role == UserRole.ta,
                                  onTap: () {
                                    setState(() {
                                      _role = UserRole.ta;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        _label('Full Name'),

                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          style: AppText.body.copyWith(
                            color: AppColors.textDark,
                          ),
                          validator: _validateName,
                          decoration: _fieldDecoration(hint: 'Nadia El-Masry'),
                        ),

                        const SizedBox(height: 14),

                        _label('University Email'),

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

                        // Student ID appears only for students
                        if (_role == UserRole.student) ...[
                          const SizedBox(height: 14),

                          _label('Student ID'),

                          TextFormField(
                            controller: _studentIdController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            style: AppText.body.copyWith(
                              color: AppColors.textDark,
                            ),
                            validator: _validateStudentId,
                            decoration: _fieldDecoration(hint: '20230418'),
                          ),
                        ],

                        const SizedBox(height: 14),

                        _label('Passphrase'),

                        TextFormField(
                          controller: _passphraseController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          style: AppText.body.copyWith(
                            color: AppColors.textDark,
                          ),
                          validator: _validatePassword,
                          decoration: _fieldDecoration(
                            hint: 'Create a passphrase',
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Sign up button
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
                                : Text(
                                    'Sign Up',
                                    style: AppText.bodyBold.copyWith(
                                      color: AppColors.card,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // Sign in navigation
                Center(
                  child: GestureDetector(
                    onTap:
                        widget.onSignInTap ?? () => Navigator.maybePop(context),
                    child: RichText(
                      text: TextSpan(
                        style: AppText.body.copyWith(fontSize: 14),
                        children: [
                          const TextSpan(text: 'Already inscribed? '),
                          TextSpan(
                            text: 'Sign In',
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
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: AppText.bodyBold.copyWith(fontSize: 14)),
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppText.body,
      filled: true,
      fillColor: AppColors.bgTop.withValues(alpha: 0.45),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: AppColors.textMuted, size: 19)
          : null,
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

// Role selection option
class _RoleOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foregroundColor = selected ? AppColors.card : AppColors.textDark;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: foregroundColor),

            const SizedBox(width: 6),

            Text(label, style: AppText.badge.copyWith(color: foregroundColor)),
          ],
        ),
      ),
    );
  }
}
