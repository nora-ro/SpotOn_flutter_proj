import '../features/checkin/data/rtdb_fingerprints.dart';
import '../features/checkin/models.dart';
import '../models/admin_lab_model.dart';

/// بيجيب معامل لوحة الأدمن (Campus Atlas) من Firebase Realtime Database
/// (نفس مصدر البصمات اللي بيستخدمه الـ check-in)، ومفيش أي داتا ثابتة.
///
/// الشكل في الداتا بيز:
///   [ { name, points: [ {m,v,h,n,sd}, ... ], nameEn?, floor?, room? }, ... ]
///
/// المحسوب من نقط كل معمل:
///  - avgM / avgV / avgH : متوسط القراءات (µT).
///  - tolerance          : 2 × متوسط التذبذب (sd) أثناء القياس.
///  - status             : Drift Alert لو أي نقطة تذبذبها أكبر من [maxAllowedSd]
///                         (يعني القياس مش ثابت ومحتاج معايرة تاني).
class AdminLabService {
  AdminLabService._();
  static final AdminLabService instance = AdminLabService._();

  /// أقصى تذبذب (µT) مقبول للنقطة الواحدة قبل ما المعمل يتعلّم Drift Alert.
  static const double maxAllowedSd = 2.0;

  /// معامل ضرب متوسط الـ sd للحصول على الـ tolerance (≈ 2σ).
  static const double toleranceSigma = 2.0;

  /// بيرمي Exception لو مفيش نت ومفيش نسخة متخزنة من الداتا بيز.
  Future<List<AdminLabModel>> fetchLabs() async {
    final fingerprints = await RtdbFingerprints.load();
    if (fingerprints == null) {
      throw Exception('Could not load labs from Realtime Database');
    }

    final labs = fingerprints
        .where((l) => !l.isOutside && l.points.isNotEmpty)
        .map(_toAdminLab)
        .toList();

    // المعامل اللي عليها Drift Alert الأول، وبعدها بالاسم.
    labs.sort((a, b) {
      if (a.hasDrift != b.hasDrift) return a.hasDrift ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return labs;
  }

  AdminLabModel _toAdminLab(LabFingerprint lab) {
    final pts = lab.points;
    final n = pts.length;
    final avgM = pts.fold<double>(0, (s, p) => s + p.m) / n;
    final avgV = pts.fold<double>(0, (s, p) => s + p.v) / n;
    final avgH = pts.fold<double>(0, (s, p) => s + p.h) / n;
    final avgSd = pts.fold<double>(0, (s, p) => s + p.sd) / n;
    final maxSd = pts.fold<double>(0, (s, p) => p.sd > s ? p.sd : s);

    final floor = lab.floor;
    return AdminLabModel(
      labId: lab.id,
      name: lab.title,
      roomCode: lab.room ?? '',
      floorLabel: (floor != null && floor.isNotEmpty) ? 'Floor $floor' : '',
      toleranceMicroTesla: avgSd * toleranceSigma,
      avgM: avgM,
      avgV: avgV,
      avgH: avgH,
      status: maxSd > maxAllowedSd
          ? LabCalibrationStatus.driftAlert
          : LabCalibrationStatus.calibrated,
    );
  }
}
