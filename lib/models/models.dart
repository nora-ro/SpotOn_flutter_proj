import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { student, ta, admin }

UserRole _parseRole(String? raw) {
  switch (raw?.toLowerCase().trim()) {
    case 'ta':
      return UserRole.ta;
    case 'admin':
      return UserRole.admin;
    case 'student':
    default:
      return UserRole.student;
  }
}

class AppUser {
  final String name;
  final String email;
  final String id;
  final UserRole role;

  const AppUser({
    required this.name,
    required this.email,
    required this.id,
    required this.role,
  });

  factory AppUser.fromFirestore(
    Map<String, dynamic> data, {
    required String fallbackId,
    String fallbackEmail = '',
  }) {
    final rawName = (data['name'] as String?)?.trim();
    final rawEmail = (data['email'] as String?)?.trim();
    final rawStudentId = (data['studentId'] as String?)?.trim();
    final rawUid = (data['uid'] as String?)?.trim();

    return AppUser(
      name: (rawName != null && rawName.isNotEmpty) ? rawName : 'User',
      email: (rawEmail != null && rawEmail.isNotEmpty)
          ? rawEmail
          : fallbackEmail,
      id: (rawStudentId != null && rawStudentId.isNotEmpty)
          ? rawStudentId
          : ((rawUid != null && rawUid.isNotEmpty) ? rawUid : fallbackId),
      role: _parseRole(data['role'] as String?),
    );
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  String get roleLabel => switch (role) {
        UserRole.student => 'Student',
        UserRole.ta => 'TA',
        UserRole.admin => 'Admin',
      };
}

class SyncInfo {
  final int total;
  final int pending;
  final DateTime? lastSync;

  const SyncInfo({
    required this.total,
    required this.pending,
    this.lastSync,
  });

  bool get isSynced => pending == 0;

  factory SyncInfo.fromAttendanceDocs(List<QueryDocumentSnapshot> docs) {
    var pending = 0;
    DateTime? latest;

    for (final doc in docs) {
      if (doc.metadata.hasPendingWrites) {
        pending++;
        continue;
      }
      final data = doc.data() as Map<String, dynamic>?;
      final checkIn = data?['check_in_time'];
      if (checkIn is Timestamp) {
        final dt = checkIn.toDate();
        if (latest == null || dt.isAfter(latest)) latest = dt;
      }
    }

    return SyncInfo(total: docs.length, pending: pending, lastSync: latest);
  }
}
