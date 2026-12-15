import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:spot_on/services/support_service.dart';

class ContactSupportScreen extends StatefulWidget {
  final String? senderId;
  final String? senderName;
  final String? senderRole;

  const ContactSupportScreen({
    super.key,
    this.senderId,
    this.senderName,
    this.senderRole,
  });

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  bool _isSending = false;

  // الألوان من تصميم Figma
  static const Color _bgCenter = Color(0xFFF6E9CC);
  static const Color _bgMid = Color(0xFFD8BC8A);
  static const Color _cardBg = Color(0xFFE8D2A5);
  static const Color _darkBrown = Color(0xFF4A3021);
  static const Color _borderBrown = Color(0xFF8C6D46);

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  String _resolveSenderId() {
    if (widget.senderId != null && widget.senderId!.trim().isNotEmpty) {
      return widget.senderId!.trim();
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.uid.isNotEmpty) {
      return user.uid;
    }
    return 'guest_user';
  }

  String _resolveSenderName() {
    if (widget.senderName != null && widget.senderName!.trim().isNotEmpty) {
      return widget.senderName!.trim();
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user != null &&
        user.displayName != null &&
        user.displayName!.trim().isNotEmpty) {
      return user.displayName!.trim();
    }
    if (user != null && user.email != null && user.email!.trim().isNotEmpty) {
      return user.email!.trim();
    }
    return 'SpotOn User';
  }

  String _resolveSenderRole() {
    final role = widget.senderRole?.trim().toLowerCase();
    if (role == 'ta' || role == 'student') {
      return role!;
    }
    return 'student';
  }

  Future<void> _sendTicket() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSending = true);

    try {
      await SupportService.instance.submitTicket(
        senderId: _resolveSenderId(),
        senderName: _resolveSenderName(),
        senderRole: _resolveSenderRole(),
        subject: _subjectController.text,
        message: _messageController.text,
      );

      if (!mounted) return;
      _subjectController.clear();
      _messageController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dispatch sent to the Keepers of the Map.'),
          backgroundColor: _darkBrown,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send dispatch: $e'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        // (Parchment Radial Gradient)
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.0, -0.15),
            radius: 1.1,
            colors: [
              _bgCenter,
              _bgMid,
            ],
            stops: [0.35, 1.0],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 48,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. (Header + Back Button)
                      _buildHeader(context),

                      // 2. (Parchment Form Card)
                      _buildFormCard(),

                      // 3. (Footer Note)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Text(
                          'Replies arrive within one campus business day',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _darkBrown,
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                            fontFamily: 'Georgia',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.maybePop(context),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _bgCenter.withValues(alpha: 0.7),
              shape: BoxShape.circle,
              border: Border.all(color: _borderBrown, width: 1.2),
            ),
            child: const Icon(
              Icons.arrow_back,
              color: _darkBrown,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PARCHMENT DISPATCH',
                style: TextStyle(
                  color: _darkBrown,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  fontFamily: 'Georgia',
                ),
              ),
              SizedBox(height: 2),
              Text(
                'University IT & Lab Cartographers',
                style: TextStyle(
                  color: _darkBrown,
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                  fontFamily: 'Georgia',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardBg.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _darkBrown, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: _darkBrown.withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // the Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'To the Keepers of the Map,',
                  style: TextStyle(
                    color: _darkBrown,
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Georgia',
                  ),
                ),
                Icon(
                  Icons.history_edu,
                  color: _darkBrown.withValues(alpha: 0.85),
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Divider(color: _borderBrown.withValues(alpha: 0.6), thickness: 1),
            const SizedBox(height: 16),

            // field Subject
            const Text(
              'Subject',
              style: TextStyle(
                color: _darkBrown,
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                fontFamily: 'Georgia',
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _subjectController,
              style: const TextStyle(color: _darkBrown, fontSize: 14),
              decoration: _inputDecoration('e.g. Lab 108 magnetic match drift'),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Please enter a subject'
                  : null,
            ),
            const SizedBox(height: 18),

            // Message
            const Text(
              'Message',
              style: TextStyle(
                color: _darkBrown,
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                fontFamily: 'Georgia',
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _messageController,
              maxLines: 5,
              style: const TextStyle(color: _darkBrown, fontSize: 14),
              decoration: _inputDecoration(
                'Inscribe the laboratory room, time, and details...',
              ),
              validator: (val) => (val == null || val.trim().isEmpty)
                  ? 'Please describe your issue'
                  : null,
            ),
            const SizedBox(height: 22),

            // زر Send
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isSending ? null : _sendTicket,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _darkBrown,
                  foregroundColor: _bgCenter,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                icon: _isSending
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _bgCenter,
                  ),
                )
                    : const Icon(Icons.send_outlined, size: 18),
                label: Text(
                  _isSending ? 'Sending...' : 'Send',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Georgia',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: _darkBrown.withValues(alpha: 0.55),
        fontSize: 13.5,
        fontFamily: 'Georgia',
      ),
      filled: true,
      fillColor: _bgCenter.withValues(alpha: 0.65),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: _borderBrown.withValues(alpha: 0.7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: _darkBrown, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: Colors.red.shade800),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: Colors.red.shade800, width: 1.5),
      ),
    );
  }
}