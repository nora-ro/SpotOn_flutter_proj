enum UserRole { admin, ta, student }
enum UserStatus { active, suspended }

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
    required this.status,
    this.studentId,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'].toString(),
        name: json['name'],
        email: json['email'],
        role: UserRole.values.byName(json['role']),
        status: UserStatus.values.byName(json['status']),
        studentId: json['studentId']?.toString(),
      );
}
