enum UserRole { student, ta, admin }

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

  /// "Nadia El-Masry" -> "NE"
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
  final DateTime lastSync;

  const SyncInfo({
    required this.total,
    required this.pending,
    required this.lastSync,
  });

  bool get isSynced => pending == 0;
}
