import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:spot_on/models/user_model.dart';
import 'package:spot_on/services/user_repository.dart';

class FirestoreUserRepository implements UserRepository {
  final FirebaseFirestore _db;
  List<AppUser>? _cache;

  FirestoreUserRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  Future<List<AppUser>> _fetchAll() async {
    final snap = await _db.collection('users').get();
    final users = snap.docs.map((d) => _fromMap(d.id, d.data())).toList();
    users.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _cache = users;
    return users;
  }

  @override
  Future<List<AppUser>> getUsers({String query = ''}) async {
    final q = query.trim().toLowerCase();
    // من غير بحث: نجيب أحدث داتا. مع البحث: نفلتر من اللي اتحمّل.
    final all = (q.isEmpty || _cache == null) ? await _fetchAll() : _cache!;
    if (q.isEmpty) return all;
    return all
        .where((u) =>
            u.name.toLowerCase().contains(q) ||
            u.email.toLowerCase().contains(q) ||
            (u.studentId?.toLowerCase().contains(q) ?? false) ||
            u.role.name.contains(q))
        .toList();
  }

  @override
  Future<int> getEnrolledCount() async =>
      _cache?.length ?? (await _fetchAll()).length;

  AppUser _fromMap(String docId, Map<String, dynamic> m) {
    final roleName = m['role'] as String?;
    final statusName = m['status'] as String?;
    return AppUser(
      id: (m['uid'] ?? docId).toString(),
      name: (m['name'] ?? '').toString(),
      email: (m['email'] ?? '').toString(),
      role: UserRole.values.firstWhere((r) => r.name == roleName,
          orElse: () => UserRole.student),
      status: UserStatus.values.firstWhere((s) => s.name == statusName,
          orElse: () => UserStatus.active),
      studentId: m['studentId']?.toString(),
    );
  }
}