enum LabCalibrationStatus { calibrated, driftAlert, notCalibrated }

/// نموذج معمل في لوحة الأدمن (Campus Atlas):
/// بيانات المعمل من Firestore (collection `labs`) + إحصائيات البصمة المغناطيسية
/// (متوسط القراءات + السماحية + حالة المعايرة) لو المعمل ليه بصمات.
class AdminLabModel {
  final String labId;
  final String name;
  final String roomCode; // مثال: 302
  final String floorLabel; // مثال: Floor 3
  final double? toleranceMicroTesla; // µT (null لو مفيش بصمات)
  final double? avgM; // قوة المجال الكلية
  final double? avgV; // المركبة الرأسية
  final double? avgH; // المركبة الأفقية
  final LabCalibrationStatus status;
  final int enrolledCount;
  final bool isActive;

  const AdminLabModel({
    required this.labId,
    required this.name,
    required this.roomCode,
    required this.floorLabel,
    required this.status,
    this.toleranceMicroTesla,
    this.avgM,
    this.avgV,
    this.avgH,
    this.enrolledCount = 0,
    this.isActive = true,
  });

  bool get hasDrift => status == LabCalibrationStatus.driftAlert;
  bool get isNotCalibrated => status == LabCalibrationStatus.notCalibrated;
  bool get hasStats => avgM != null && avgV != null && avgH != null;

  bool get hasRoom => roomCode.isNotEmpty && roomCode != '-';

  /// "Floor 3 · Room 302" — بيعرض بس اللي موجود في الداتا بيز.
  String get locationLabel {
    final parts = <String>[
      if (floorLabel.isNotEmpty) floorLabel,
      if (hasRoom) 'Room $roomCode',
    ];
    return parts.isEmpty ? 'Location not set' : parts.join(' · ');
  }

  /// النص اللي بيظهر تحت الـ beacon في الخريطة.
  String get mapLabel => hasRoom ? 'LAB $roomCode' : name;

  String get toleranceLabel => toleranceMicroTesla == null
      ? 'No fingerprints'
      : 'Tolerance ±${toleranceMicroTesla!.toStringAsFixed(1)} µT';

  /// السطر اللي تحت اسم المعمل في الكارت.
  String get subtitle {
    final parts = <String>[
      locationLabel,
      toleranceLabel,
      '$enrolledCount enrolled',
      if (!isActive) 'Inactive',
    ];
    return parts.join(' · ');
  }

  static String formatMicroTesla(double v) => '${v.toStringAsFixed(1)} µT';

  Map<String, dynamic> toMap() => {
        'labId': labId,
        'name': name,
        'roomCode': roomCode,
        'floorLabel': floorLabel,
        'toleranceMicroTesla': toleranceMicroTesla,
        'avgM': avgM,
        'avgV': avgV,
        'avgH': avgH,
        'status': status.name,
        'enrolledCount': enrolledCount,
        'isActive': isActive,
      };

  factory AdminLabModel.fromMap(Map<String, dynamic> map) {
    double? numOf(String k) => (map[k] as num?)?.toDouble();
    return AdminLabModel(
      labId: (map['labId'] ?? '').toString(),
      name: (map['name'] ?? 'Unknown Lab').toString(),
      roomCode: (map['roomCode'] ?? '-').toString(),
      floorLabel: (map['floorLabel'] ?? '').toString(),
      toleranceMicroTesla: numOf('toleranceMicroTesla'),
      avgM: numOf('avgM'),
      avgV: numOf('avgV'),
      avgH: numOf('avgH'),
      status: switch (map['status']) {
        'driftAlert' => LabCalibrationStatus.driftAlert,
        'calibrated' => LabCalibrationStatus.calibrated,
        _ => LabCalibrationStatus.notCalibrated,
      },
      enrolledCount: (map['enrolledCount'] as num?)?.toInt() ?? 0,
      isActive: (map['isActive'] as bool?) ?? true,
    );
  }
}
