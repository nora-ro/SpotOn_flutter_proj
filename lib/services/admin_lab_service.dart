import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/checkin/data/rtdb_fingerprints.dart';
import '../features/checkin/models.dart';
import '../models/admin_lab_model.dart';

/// بيجيب معامل لوحة الأدمن (Campus Atlas):
///
///  - **قايمة المعامل** من Firestore: collection `labs`
///    (lab_name / floor_label / enrolled_count / is_active ...) — نفس اللي
///    بيقراه ReportService، ومفيش أي داتا ثابتة.
///  - **إحصائيات البصمة المغناطيسية** (avgM/avgV/avgH/tolerance/الحالة) من
///    Realtime Database، أو من حقل `fingerprints` جوه document المعمل لو موجود.
///
/// ربط المعمل ببصماته في الـ Realtime Database بيتم بـ:
///   1) `lab_id` في عنصر الـ RTDB = id بتاع document المعمل في Firestore
///      (مثال: lab_embedded_01)، أو
///   2) تطابق الاسم (lab_name / lab_name_en مع name / nameEn في الـ RTDB).
/// المعمل اللي ملوش بصمات بيظهر "Not Calibrated".
class AdminLabService {
  AdminLabService._();
  static final AdminLabService instance = AdminLabService._();

  /// أقصى تذبذب (µT) مقبول للنقطة الواحدة قبل ما المعمل يتعلّم Drift Alert.
  static const double maxAllowedSd = 2.0;

  /// معامل ضرب متوسط الـ sd للحصول على الـ tolerance (≈ 2σ).
  static const double toleranceSigma = 2.0;

  /// false لو إحصائيات البصمات (Realtime Database) ماتحمّلتش في آخر تحميل.
  bool lastStatsLoaded = true;

  /// بيرمي Exception بالسبب الحقيقي لو Firestore فشل.
  Future<List<AdminLabModel>> fetchLabs() async {
    final snap = await FirebaseFirestore.instance
        .collection('labs')
        .get()
        .timeout(const Duration(seconds: 12));

    List<LabFingerprint>? rtdb;
    try {
      rtdb = await RtdbFingerprints.load();
    } catch (_) {}
    lastStatsLoaded = rtdb != null;

    final byId = <String, LabFingerprint>{};
    final byName = <String, LabFingerprint>{};
    for (final f in rtdb ?? const <LabFingerprint>[]) {
      if (f.isOutside) continue;
      if (f.id.isNotEmpty) byId[f.id] = f;
      byName[_norm(f.name)] = f;
      if (f.nameEn != null) byName[_norm(f.nameEn!)] = f;
    }

    final labs = <AdminLabModel>[];
    final usedFp = <LabFingerprint>{};
    for (final d in snap.docs) {
      final m = d.data();
      final name = (m['lab_name'] ?? m['labName'] ?? d.id).toString();
      final nameEn = (m['lab_name_en'] ?? m['nameEn'])?.toString();

      // البصمات: من document المعمل نفسه، وإلا من الـ Realtime Database.
      var points = <Feat>[];
      final raw = m['fingerprints'];
      if (raw is List && raw.isNotEmpty) {
        for (final e in raw) {
          try {
            points.add(Feat.fromJson(Map<String, dynamic>.from(e as Map)));
          } catch (_) {}
        }
      }
      if (points.isEmpty) {
        final fp = byId[d.id] ??
            byName[_norm(name)] ??
            (nameEn != null ? byName[_norm(nameEn)] : null);
        if (fp != null) {
          points = fp.points;
          usedFp.add(fp);
        }
      }

      labs.add(_toAdminLab(d.id, m, name, points));
    }

    // المعامل المسجّلة في الـ Realtime Database بس (مالهاش document في Firestore).
    for (final f in rtdb ?? const <LabFingerprint>[]) {
      if (f.isOutside || usedFp.contains(f) || f.points.isEmpty) continue;
      labs.add(_toAdminLab(
        f.id.isNotEmpty ? f.id : 'rtdb_${_norm(f.name)}',
        {
          'floor_label': f.floor,
          'room': f.room,
        },
        f.nameEn ?? f.name,
        f.points,
      ));
    }

    // Drift Alert الأول، وبعدها اللي مش معايَر، وبعدها بالاسم.
    int rank(AdminLabModel l) => l.hasDrift ? 0 : (l.isNotCalibrated ? 1 : 2);
    labs.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return labs;
  }

  AdminLabModel _toAdminLab(
      String id, Map<String, dynamic> m, String name, List<Feat> pts) {
    final floorRaw = (m['floor_label'] ?? m['floorLabel'] ?? m['floor'] ??
            m['floor_number'])
        ?.toString();
    final room = (m['room'] ?? m['room_number'])?.toString() ?? '';
    final enrolled =
        ((m['enrolled_count'] ?? m['enrolledCount']) as num?)?.toInt() ?? 0;
    final isActive = m['is_active'] is bool ? m['is_active'] as bool : true;

    if (pts.isEmpty) {
      return AdminLabModel(
        labId: id,
        name: name,
        roomCode: room,
        floorLabel: _prettyFloor(floorRaw),
        status: LabCalibrationStatus.notCalibrated,
        enrolledCount: enrolled,
        isActive: isActive,
      );
    }

    final n = pts.length;
    final avgM = pts.fold<double>(0, (s, p) => s + p.m) / n;
    final avgV = pts.fold<double>(0, (s, p) => s + p.v) / n;
    final avgH = pts.fold<double>(0, (s, p) => s + p.h) / n;
    final avgSd = pts.fold<double>(0, (s, p) => s + p.sd) / n;
    final maxSd = pts.fold<double>(0, (s, p) => p.sd > s ? p.sd : s);

    return AdminLabModel(
      labId: id,
      name: name,
      roomCode: room,
      floorLabel: _prettyFloor(floorRaw),
      toleranceMicroTesla: avgSd * toleranceSigma,
      avgM: avgM,
      avgV: avgV,
      avgH: avgH,
      status: maxSd > maxAllowedSd
          ? LabCalibrationStatus.driftAlert
          : LabCalibrationStatus.calibrated,
      enrolledCount: enrolled,
      isActive: isActive,
    );
  }

  static String _norm(String s) => s.trim().toLowerCase();

  /// "floor3" / "Floor 3" / "3" → "Floor 3". أي نص تاني بيتعرض زي ما هو.
  static String _prettyFloor(String? raw) {
    final s = raw?.trim() ?? '';
    if (s.isEmpty) return '';
    final m = RegExp(r'^(?:floor)?\s*(\d+)$', caseSensitive: false).firstMatch(s);
    return m != null ? 'Floor ${m.group(1)}' : s;
  }
}
