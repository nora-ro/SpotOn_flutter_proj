enum LabCalibrationStatus { calibrated, driftAlert }

/// نموذج معمل في لوحة الأدمن (Campus Atlas):
/// متوسط قراءات المجال المغناطيسي + نسبة السماحية + حالة المعايرة.
class AdminLabModel {
  final String labId;
  final String name;
  final String roomCode; // مثال: 302
  final String floorLabel; // مثال: Floor 3
  final double toleranceMicroTesla; // µT
  final double avgM; // قوة المجال الكلية
  final double avgV; // المركبة الرأسية
  final double avgH; // المركبة الأفقية
  final LabCalibrationStatus status;

  const AdminLabModel({
    required this.labId,
    required this.name,
    required this.roomCode,
    required this.floorLabel,
    required this.toleranceMicroTesla,
    required this.avgM,
    required this.avgV,
    required this.avgH,
    required this.status,
  });

  bool get hasDrift => status == LabCalibrationStatus.driftAlert;

  String get locationLabel => '$floorLabel · Room $roomCode';
  String get toleranceLabel =>
      'Tolerance ±${toleranceMicroTesla.toStringAsFixed(1)} µT';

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
      };

  factory AdminLabModel.fromMap(Map<String, dynamic> map) {
    double numOf(String k) => (map[k] as num?)?.toDouble() ?? 0;
    return AdminLabModel(
      labId: (map['labId'] ?? '').toString(),
      name: (map['name'] ?? 'Unknown Lab').toString(),
      roomCode: (map['roomCode'] ?? '-').toString(),
      floorLabel: (map['floorLabel'] ?? '').toString(),
      toleranceMicroTesla: numOf('toleranceMicroTesla'),
      avgM: numOf('avgM'),
      avgV: numOf('avgV'),
      avgH: numOf('avgH'),
      status: map['status'] == 'driftAlert'
          ? LabCalibrationStatus.driftAlert
          : LabCalibrationStatus.calibrated,
    );
  }
}
