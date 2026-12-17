import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';
import 'repository.dart';
import 'rtdb_fingerprints.dart';

/// الربط مع Firebase.
///
/// - البصمات: من Realtime Database (rtdb_fingerprints.dart)، وبعدها آخر نسخة متخزنة،
///   وبعدها `labs` في Firestore (لو فيها fingerprints)، وبعدها الملف المحلي.
/// - سجلات الحضور: Firestore collection `attendance_logs`.
class FirestoreRepository implements CheckInRepository {
  final StudentProfile student;
  final LocalRepository _fallback = LocalRepository();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  FirestoreRepository(this.student);

  /// بتتحول true لو الفينجربرنت جت فعلا من Firestore.
  bool _usedRemote = false;

  @override
  bool get isRemote => _usedRemote;

  static const _labsCol = 'labs';
  static const _logsCol = 'attendance_logs';
  static const _outsideDoc = 'config/outside_fingerprint';

  // ---------- البصمات ----------
  @override
  Future<List<LabFingerprint>> loadLabs() async {
    final rt = await RtdbFingerprints.load();
    if (rt != null) {
      _usedRemote = true;
      return rt;
    }
    try {
      final snap = await _db
          .collection(_labsCol)
          .get()
          .timeout(const Duration(seconds: 12));
      final labs = <LabFingerprint>[];
      for (final d in snap.docs) {
        final m = d.data();
        final raw = m['fingerprints'];
        if (raw is! List || raw.isEmpty) continue; // معمل من غير بصمات (بتاع التقارير بس)
        final name = (m['lab_name'] ?? m['labName'] ?? d.id).toString();
        labs.add(LabFingerprint(
          id: d.id,
          name: name,
          nameEn: (m['lab_name_en'] ?? m['nameEn']) as String?,
          wing: m['wing'] as String?,
          floor: (m['floor'] ?? m['floor_number'])?.toString(),
          room: (m['room'] ?? m['room_number'])?.toString(),
          points: _points(raw),
        ));
      }
      if (labs.isEmpty) return await _fallback.loadLabs();

      // بصمات "برا أي معمل"
      try {
        final o = await _db
            .doc(_outsideDoc)
            .get()
            .timeout(const Duration(seconds: 8));
        final pts = o.data()?['points'];
        if (pts is List && pts.isNotEmpty) {
          labs.add(LabFingerprint(
              name: LabFingerprint.outsideName, points: _points(pts)));
        }
      } catch (_) {}
      _usedRemote = true;
      return labs;
    } catch (_) {
      return await _fallback.loadLabs();
    }
  }

  List<Feat> _points(List raw) => raw
      .map((e) => Feat.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();

  // ---------- تسجيل الحضور ----------
  @override
  Future<void> saveCheckIn(CheckInRecord r) async {
    final t = r.time;
    final dateKey =
        '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
    final data = <String, dynamic>{
      // الحقول اللي ReportService (تقارير الـ TA) بيقراها
      'lab_id': r.labId,
      'lab_name': r.labName,
      'date_key': dateKey,
      'check_in_time': Timestamp.fromDate(t),
      'student_id': student.id.isNotEmpty ? student.id : student.uid,
      'full_name': student.name,
      'university_id': student.id,
      'is_late': false,
      // قراءات المغناطيس (للاستخدام بعدين: مراجعة / تحسين البصمات)
      'student_uid': student.uid,
      'reading': {...r.reading.toJson()},
      'score': r.score,
      'confident': r.confident,
      'status': r.status,
      'created_at': FieldValue.serverTimestamp(),
    };
    final ref = _db.collection(_logsCol).doc(); // id متولد محليا
    // لو مفيش نت الـ set مش بيخلص إلا لما السيرفر يرد، لكن الكتابة بتتحفظ
    // على الموبايل وبتترفع لوحدها بعدين. فمنستناش أكتر من 5 ثواني.
    try {
      await ref.set(data).timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // اتحفظت في الكاش وهتترفع لما النت يرجع
    }
    await _fallback.saveCheckIn(r); // نسخة محلية احتياطية للعرض
  }

  @override
  Future<List<CheckInRecord>> checkIns({int limit = 100}) async {
    if (student.uid.isEmpty) return _fallback.checkIns(limit: limit);
    try {
      final snap = await _db
          .collection(_logsCol)
          .where('student_uid', isEqualTo: student.uid)
          .get()
          .timeout(const Duration(seconds: 8));
      final list = <CheckInRecord>[];
      for (final d in snap.docs) {
        final m = d.data();
        final ts = m['check_in_time'];
        final time = ts is Timestamp ? ts.toDate() : DateTime.now();
        final rd = m['reading'];
        list.add(CheckInRecord(
          id: d.id,
          labId: (m['lab_id'] ?? '').toString(),
          labName: (m['lab_name'] ?? '').toString(),
          labTitle: (m['lab_name'] ?? '').toString(),
          time: time,
          status: (m['status'] ?? CheckInRecord.verified).toString(),
          studentId: (m['university_id'] ?? '').toString(),
          studentName: (m['full_name'] ?? '').toString(),
          reading: rd is Map
              ? Feat.fromJson(Map<String, dynamic>.from(rd))
              : const Feat(0, 0, 0, 0, 0),
          score: (m['score'] as num?)?.toDouble() ?? 0,
          confident: (m['confident'] as bool?) ?? true,
        ));
      }
      list.sort((a, b) => b.time.compareTo(a.time));
      return list.take(limit).toList();
    } catch (_) {
      return _fallback.checkIns(limit: limit);
    }
  }
}
