import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/models.dart';
import '../../componants/widgets.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onContactSupport;
  final VoidCallback? onSignOut;
  final ValueChanged<int>? onNavTap;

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

  late final Stream<DocumentSnapshot<Map<String, dynamic>>>? _userStream =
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

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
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

        final user = AppUser.fromFirestore(
          snapshot.data!.data() ?? <String, dynamic>{},
          fallbackId: _firebaseUser!.uid,
          fallbackEmail: _firebaseUser.email ?? '',
        );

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

                  if (user.role == UserRole.student) ...[
                    StreamBuilder<QuerySnapshot>(
                      stream: _logsStreamFor(user.id),
                      builder: (context, logsSnapshot) {
                        final docs = logsSnapshot.data?.docs ?? const [];
                        return SyncStatusCard(
                          sync: SyncInfo.fromAttendanceDocs(docs),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  ContactSupportTile(onTap: widget.onContactSupport ?? () {}),
                  const SizedBox(height: 14),
                  SignOutButton(onPressed: _confirmSignOut),
                ],
              ),
            ),
          ),
          bottomNavigationBar: RoleBottomNav(
            role: user.role,
            currentIndex: profileTabIndex(user.role),
            onTap: widget.onNavTap,
          ),
        );
      },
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

    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    widget.onSignOut?.call();
  }
}
