
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentFirebaseUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ==================== REGISTER ====================

  Future<AppUser> register({
    required UserRole role,
    required String fullName,
    required String email,
    required String? studentId,
    required String passphrase,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: passphrase,
      );

      final firebaseUser = credential.user;

      if (firebaseUser == null) {
        throw Exception('Account creation failed.');
      }

      final userData = <String, dynamic>{
        'uid': firebaseUser.uid,
        'name': fullName.trim(),
        'email': email.trim(),
        'role': role.name,
        'status': UserStatus.active.name,
        'studentId': studentId,
        'createdAt': FieldValue.serverTimestamp(),
      };

      try {
        await _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .set(userData);
      } catch (_) {
        await firebaseUser.delete();
        rethrow;
      }

      return AppUser(
        id: firebaseUser.uid,
        name: fullName.trim(),
        email: email.trim(),
        role: role,
        status: UserStatus.active,
        studentId: studentId,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_getAuthError(e.code));
    }
  }

  // ==================== LOGIN ====================

  Future<AppUser> signIn({
    required String email,
    required String passphrase,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: passphrase,
      );

      final firebaseUser = credential.user;

      if (firebaseUser == null) {
        throw Exception('Unable to sign in.');
      }

      final document = await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      if (!document.exists || document.data() == null) {
        throw Exception('User profile was not found.');
      }

      final data = document.data()!;

      final user = _userFromMap(data);

      if (user.status == UserStatus.suspended) {
        await _auth.signOut();
        throw Exception('Your account has been suspended.');
      }

      return user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_getAuthError(e.code));
    }
  }

  // ==================== GET CURRENT USER ====================

  Future<AppUser?> getCurrentUser() async {
    final firebaseUser = _auth.currentUser;

    if (firebaseUser == null) return null;

    final document = await _firestore
        .collection('users')
        .doc(firebaseUser.uid)
        .get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    return _userFromMap(document.data()!);
  }

  // ==================== PASSWORD RESET ====================

  Future<void> resetPassword(String email) async {
    try {
      final trimmedEmail = email.trim();

      if (trimmedEmail.isEmpty) {
        throw Exception('Please enter your email address.');
      }

      await _auth.sendPasswordResetEmail(
        email: trimmedEmail,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(
        'Firebase Error (${e.code}): ${_getAuthError(e.code)}',
      );
    }
  }

  // ==================== LOGOUT ====================

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ==================== USER MODEL ====================

  AppUser _userFromMap(Map<String, dynamic> data) {
    final roleName = data['role'] as String?;
    final statusName = data['status'] as String?;

    final role = UserRole.values.firstWhere(
          (value) => value.name == roleName,
      orElse: () => UserRole.student,
    );

    final status = UserStatus.values.firstWhere(
          (value) => value.name == statusName,
      orElse: () => UserStatus.active,
    );

    return AppUser(
      id: data['uid'] as String,
      name: data['name'] as String,
      email: data['email'] as String,
      role: role,
      status: status,
      studentId: data['studentId'] as String?,
    );
  }

  // ==================== ERROR MESSAGES ====================

  String _getAuthError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}
