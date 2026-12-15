import '../models/admin_lab_model.dart';

class AdminLabService {
  AdminLabService._();
  static final AdminLabService instance = AdminLabService._();

  /// جلب معامل لوحة الأدمن (حاليًا بيانات محاكية مطابقة للتصميم،
  /// وجاهزة للاستبدال بـ Firestore زي ReportService).
  Future<List<AdminLabModel>> fetchLabs() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return const [
      AdminLabModel(
        labId: 'lab_302',
        name: 'Embedded Systems Lab',
        roomCode: '302',
        floorLabel: 'Floor 3',
        toleranceMicroTesla: 1.8,
        avgM: 48.2,
        avgV: -31.4,
        avgH: 22.8,
        status: LabCalibrationStatus.calibrated,
      ),
      AdminLabModel(
        labId: 'lab_204',
        name: 'Robotics & Vision Lab',
        roomCode: '204',
        floorLabel: 'Floor 2',
        toleranceMicroTesla: 2.0,
        avgM: 46.5,
        avgV: -30.1,
        avgH: 21.9,
        status: LabCalibrationStatus.calibrated,
      ),
      AdminLabModel(
        labId: 'lab_108',
        name: 'Digital Logic Lab',
        roomCode: '108',
        floorLabel: 'Floor 1',
        toleranceMicroTesla: 2.2,
        avgM: 44.9,
        avgV: -28.7,
        avgH: 26.3,
        status: LabCalibrationStatus.driftAlert,
      ),
    ];
  }
}
