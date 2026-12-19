import 'dart:async';
import '../features/checkin/data/rtdb_fingerprints.dart';
import '../features/checkin/models.dart';
import '../models/admin_lab_model.dart';

/// بيجيب معامل لوحة الأدمن (Campus Atlas) من Realtime Database بس.
///
/// كل معمل في الـ RTDB: { name, points: [ {m,v,h,n,sd} ], (اختياري) lab_id,
/// nameEn, floor, room }. الإحصائيات (avgM/avgV/avgH/tolerance/الحالة)
/// بتتحسب من النقاط. المعمل اللي نقطه فاضية مش بيظهر.
class AdminLabService {
  AdminLabService._();
  static final AdminLabService instance = AdminLabService._();

  /// أقصى تذبذب (µT) مقبول للنقطة الواحدة قبل ما المعمل يتعلّم Drift Alert.
  static const double maxAllowedSd = 2.0;

  /// معامل ضرب متوسط الـ sd للحصول على الـ tolerance (≈ 2σ).
  static const double toleranceSigma = 2.0;

  /// بتفضل true عشان الـ RTDB هي المصدر الوحيد (لو فشلت بنرمي Exception).
  bool lastStatsLoaded = true;

  Future<List<AdminLabModel>> fetchLabs() async {
    final rtdb = await RtdbFingerprints.load();
    if (rtdb == null) {
      throw Exception('Realtime Database unreachable (no data and no cache).');
    }
    lastStatsLoaded = true;

    final labs = <AdminLabModel>[];
    for (final f in rtdb) {
      if (f.isOutside || f.points.isEmpty) continue;
      labs.add(_toAdminLab(
        f.id.isNotEmpty ? f.id : 'rtdb_${_norm(f.name)}',
        {'floor_label': f.floor, 'room': f.room},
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
