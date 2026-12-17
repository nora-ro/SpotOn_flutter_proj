import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../componants/widgets.dart';
import '../../core/app_colors.dart';
import '../../core/app_routes.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import 'contact_support_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onContactSupport;
  final VoidCallback? onSignOut;
  final void Function(UserRole role, int index)? onNavTap;

  const ProfileScreen({
    super.key,
    this.onContactSupport,
    this.onSignOut,
    this.onNavTap,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final User? _firebaseUser = FirebaseAuth.instance.currentUser;

  late final Stream<DocumentSnapshot>>? _userStream =
      _firebaseUser == null
          ? null
          : FirebaseFirestore.instance
              .collection('users')
              .doc(_firebaseUser.uid)
              .snapshots();

  String? _logsFor;
  Stream<QuerySnapshot>? _logsStream;

  Stream<QuerySnapshot> _logsStreamFor(String studentId) {
    if (_logsFor != studentId) {
      _logsFor = studentId;
      _logsStream = FirebaseFirestore.instance
          .collection('attendance_logs')
          .where('student_id', isEqualTo: studentId)
          .snapshots(includeMetadataChanges: true);
    }
    return _logsStream!;
  }

  @override
  Widget build(BuildContext context) {
    final stream = _userStream;
    if (stream == null) {
      return const Scaffold(
        body: Center(child: Text('No signed-in user found.')),
      );
    }

    return StreamBuilder<DocumentSnapshot>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text('Error loading profile: ${snapshot.error}'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = _userFromData(
          snapshot.data!.data() ?? <String, dynamic>{},
          _firebaseUser!,
        );
        final studentId = user.studentId;

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.bgTop, AppColors.bgBottom],
              ),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                children: [
                  const Text(
                    'PERSONAL REGISTRY',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Identity card & offline ledger status',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                  IdentityCard(user: user),
                  const SizedBox(height: 12),

                  if (user.role == UserRole.student &&
                      studentId != null &&
                      studentId.isNotEmpty) ...[
                    StreamBuilder<QuerySnapshot>(
                      stream: _logsStreamFor(studentId),
                      builder: (context, logsSnapshot) {
                        final docs = logsSnapshot.data?.docs ?? const [];
                        return SyncStatusCard(
                          sync: SyncInfo.fromAttendanceDocs(docs),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  ContactSupportTile(onTap: () => _openContactSupport(user)),
                  const SizedBox(height: 14),
                  SignOutButton(onPressed: _confirmSignOut),
                ],
              ),
            ),
          ),
          bottomNavigationBar: RoleBottomNav(
            role: user.role,
            currentIndex: profileTabIndex(user.role),
            onTap: (index) => widget.onNavTap?.call(user.role, index),
          ),
        );
      },
    );
  }

  AppUser _userFromData(Map<String, dynamic> data, User firebaseUser) {
    final roleName = (data['role'] as String?)?.toLowerCase().trim();
    final statusName = (data['status'] as String?)?.toLowerCase().trim();
    final name = (data['name'] as String?)?.trim();
    final email = (data['email'] as String?)?.trim();
    final studentId = (data['studentId'] as String?)?.trim();

    return AppUser(
      id: firebaseUser.uid,
      name: (name != null && name.isNotEmpty) ? name : 'User',
      email: (email != null && email.isNotEmpty)
          ? email
          : (firebaseUser.email ?? ''),
      role: UserRole.values.firstWhere(
        (r) => r.name == roleName,
        orElse: () => UserRole.student,
      ),
      status: UserStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => UserStatus.active,
      ),
      studentId: (studentId != null && studentId.isNotEmpty) ? studentId : null,
    );
  }

  void _openContactSupport(AppUser user) {
    final custom = widget.onContactSupport;
    if (custom != null) {
      custom();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ContactSupportScreen(
          senderId: user.id,
          senderName: user.name,
          senderRole: user.role.name,
        ),
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Sign out?'),
        content: const Text(
          'Cached credentials will be cleared from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    await AuthService.instance.signOut();
    if (!mounted) return;

    final custom = widget.onSignOut;
    if (custom != null) {
      custom();
      return;
    }
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }
}
