import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../componants/widgets.dart';
import '../../core/app_colors.dart';
import '../../core/app_routes.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import 'contact_support_screen.dart';

import '../student/student_history_screen.dart';
import '../../services/firestore_attendance_repository.dart';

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

  StreamSubscription<DocumentSnapshot>? _userSub;
  StreamSubscription<QuerySnapshot>? _logsSub;

  AppUser? _user;
  SyncInfo? _sync;
  String? _error;
  bool _loading = true;
  String? _logsFor;

  @override
  void initState() {
    super.initState();

    final firebaseUser = _firebaseUser;
    if (firebaseUser == null) {
      _loading = false;
      return;
    }

    _userSub = FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid)
        .snapshots()
        .listen(
          (doc) {
        if (!mounted) return;
        final user =
        _userFromData(doc.data() ?? <String, dynamic>{}, firebaseUser);

        _listenToLogs(user);
        setState(() {
          _user = user;
          _loading = false;
          _error = null;
        });
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      },
    );
  }

  void _listenToLogs(AppUser user) {
    final studentId = user.role == UserRole.student ? user.studentId : null;

    if (studentId == null || studentId.isEmpty) {
      _logsSub?.cancel();
      _logsSub = null;
      _logsFor = null;
      _sync = null;
      return;
    }

    if (_logsFor == studentId) return;

    _logsSub?.cancel();
    _logsFor = studentId;
    _sync = null;

    _logsSub = FirebaseFirestore.instance
        .collection('attendance_logs')
        .where('student_id', isEqualTo: studentId)
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snap) {
        if (!mounted) return;
        setState(() => _sync = SyncInfo.fromAttendanceDocs(snap.docs));
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() => _error = e.toString());
      },
    );
  }

  void _handleNavTap(AppUser user, int index) {
    if (widget.onNavTap != null) {
      widget.onNavTap!(user.role, index);
      return;
    }

    final currentIdx = profileTabIndex(user.role);
    if (index == currentIdx) return;

    switch (user.role) {
      case UserRole.student:
        if (index == 0) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.studentHome,
                (route) => false,
          );
        }
        else if (index == 1) {
          Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
            builder: (_) => StudentHistoryScreen(
                repository: FirestoreAttendanceRepository()),
          ));
        }
        break;

      case UserRole.ta:
        if (index == 0) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.taHome,
                (route) => false,
          );
        } else if (index == 1) {
          // إذا أضفتِ مساراً للتقارير في AppRoutes يمكنكِ استخدام pushReplacementNamed هنا
          Navigator.of(context).pop();
        }
        break;

      case UserRole.admin:
        if (index == 0) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.adminHome,
                (route) => false,
          );
        }
        break;
    }
  }

  @override
  void dispose() {
    _userSub?.cancel();
    _logsSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_firebaseUser == null) {
      return const Scaffold(
        body: Center(child: Text('No signed-in user found.')),
      );
    }
    if (_error != null) {
      return Scaffold(
        body: Center(child: Text('Error loading profile: $_error')),
      );
    }

    final user = _user;
    if (_loading || user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final showSync =
        user.role == UserRole.student && (user.studentId ?? '').isNotEmpty;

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
              if (showSync) ...[
                if (_sync == null)
                  const ParchmentCard(
                    child: Center(
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else
                  SyncStatusCard(sync: _sync!),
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
        onTap: (index) => _handleNavTap(user, index),
      ),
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