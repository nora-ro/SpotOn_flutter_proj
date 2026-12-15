import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';
import 'repository.dart';

/// الربط مع Firebase Firestore.
///
/// الـ collections:
///  - labs/{labId}              : lab_name, fingerprints:[{m,v,h,n,sd}], (+ حقول التيم floor_label, enrolled_count)
///  - config/outside_fingerprint: points:[{m,v,h,n,sd}]  (قراءات "برا أي معمل")
///  - attendance_logs/{autoId}  : سجل حضور لكل Check In (نفس شكل ReportService + قراءة المغناطيس)
///
/// لو Firestore فاضي أو مفيش نت أول مرة، بنرجع للملف المحلي assets/rooms_seed.json.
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
      if (labs.isEmpty) return _fallback.loadLabs();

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
      return _fallback.loadLabs();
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
      'student_id': student.uid.isNotEmpty ? student.uid : student.id,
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

  // ---------- رفع البصمات (مرة واحدة، للمطوّر/الأدمن) ----------
  /// بيرفع assets/rooms_seed.json على Firestore.
  /// بيحدّث labs اللي ليها نفس lab_name، ولو مش موجودة بيعمل lab_XX جديد.
  /// مش بيمسح أي حقل تاني (merge).
  static Future<int> uploadSeed() async {
    final db = FirebaseFirestore.instance;
    final seed = await LocalRepository().loadLabs();
    final existing = await db.collection(_labsCol).get();
    final byName = <String, String>{};
    for (final d in existing.docs) {
      final n = (d.data()['lab_name'] ?? d.data()['labName'])?.toString();
      if (n != null) byName[n] = d.id;
    }
    var next = existing.docs.length + 1;
    var count = 0;
    for (final lab in seed) {
      final pts = lab.points.map((p) => p.toJson()).toList();
      if (lab.isOutside) {
        await db.doc(_outsideDoc).set({'points': pts});
        continue;
      }
      final id = byName[lab.name] ?? 'lab_${(next++).toString().padLeft(2, '0')}';
      await db.collection(_labsCol).doc(id).set({
        'lab_name': lab.name,
        'fingerprints': pts,
        'fingerprints_updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      count++;
    }
    return count;
  }
}
