export 'models.dart';
enum UserRole {
  student,
  ta,
  admin,
}

enum UserStatus {
  active,
  suspended,
}

class AppUser {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final UserStatus status;
  final String? studentId;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.status = UserStatus.active,
    this.studentId,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) {
      return '?';
    }

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  String get roleLabel => switch (role) {
    UserRole.student => 'Student',
    UserRole.ta => 'TA',
    UserRole.admin => 'Admin',
  };
}
