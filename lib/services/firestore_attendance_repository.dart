import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:spot_on/models/attendance_record.dart';
import 'package:spot_on/services/attendance_repository.dart';

class FirestoreAttendanceRepository implements AttendanceRepository {
  final FirebaseFirestore _db;
  final String? _uid;
  int? _total;

  FirestoreAttendanceRepository({FirebaseFirestore? db, String? uid})
      : _db = db ?? FirebaseFirestore.instance,
        _uid = uid;

  String? get _currentUid => _uid ?? FirebaseAuth.instance.currentUser?.uid;

  Future<String?> _universityId(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.data()?['studentId']?.toString();
  }

  Future<Map<String, int>> _floorsByLab() async {
    final snap = await _db.collection('labs').get();
    final map = <String, int>{};
    for (final d in snap.docs) {
      final m = d.data();
      final raw = m['floor'] ?? m['floor_number'] ?? m['floor_label'];
      final digits = RegExp(r'\d+').firstMatch(raw?.toString() ?? '');
      if (digits != null) map[d.id] = int.parse(digits.group(0)!);
    }
    return map;
  }

  @override
  Future<List<AttendanceRecord>> getHistory() async {
    final uid = _currentUid;
    if (uid == null) {
      _total = 0;
      return [];
    }

    // السجلات ممكن تكون متسجلة بالـ uid أو بالرقم الجامعي
    final universityId = await _universityId(uid);
    final ids = <String>[
      uid,
      if (universityId != null && universityId.isNotEmpty) universityId,
    ];

    final col = _db.collection('attendance_logs');
    final results = await Future.wait([
      col.where('student_uid', isEqualTo: uid).get(),
      col.where('student_id', whereIn: ids).get(),
    ]);

    // ندمج النتيجتين من غير تكرار
    final docs = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    for (final snap in results) {
      for (final d in snap.docs) {
        docs[d.id] = d;
      }
    }

    final floors = await _floorsByLab();

    final list = docs.values.map((d) {
      final m = d.data();
      final ts = m['check_in_time'];
      final status = m['status']?.toString().toLowerCase();
      return AttendanceRecord(
        id: d.id,
        labName: (m['lab_name'] ?? '').toString(),
        floor: floors[(m['lab_id'] ?? '').toString()] ?? 0,
        checkedInAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
        // لو مفيش status نعتبره verified
        verified: status == null || status == 'verified',
        syncStatus: d.metadata.hasPendingWrites
            ? SyncStatus.pending
            : SyncStatus.synced,
      );
    }).toList();

    list.sort((a, b) => b.checkedInAt.compareTo(a.checkedInAt));
    _total = list.length;
    return list;
  }

  @override
  Future<int> getTotalCount() async => _total ?? (await getHistory()).length;
}