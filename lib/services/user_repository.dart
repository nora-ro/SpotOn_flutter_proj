// lib/repositories/user_repository.dart
import '../models/user_model.dart';

abstract class UserRepository {
  Future<List<AppUser>> getUsers({String query = ''});
  Future<int> getEnrolledCount();
}

class MockUserRepository implements UserRepository {
  static const _all = [
    AppUser(id: '1', name: 'Dr. Salma Hassan', email: 's.hassan@univ.edu',
        role: UserRole.admin, status: UserStatus.active),
    AppUser(id: '2', name: 'Karim Mansour', email: 'k.mansour@univ.edu',
        role: UserRole.ta, status: UserStatus.active),
    AppUser(id: '3', name: 'Nadia El-Masry', email: 'n.elmasry@univ.edu',
        role: UserRole.student, status: UserStatus.active, studentId: '20230418'),
    AppUser(id: '4', name: 'Tarek Nabil', email: 't.nabil@univ.edu',
        role: UserRole.student, status: UserStatus.suspended, studentId: '20220934'),
  ];

  @override
  Future<List<AppUser>> getUsers({String query = ''}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all.where((u) =>
        u.name.toLowerCase().contains(q) ||
        u.email.toLowerCase().contains(q) ||
        (u.studentId?.contains(q) ?? false) ||
        u.role.name.contains(q)).toList();
  }

  @override
  Future<int> getEnrolledCount() async => 148;
}