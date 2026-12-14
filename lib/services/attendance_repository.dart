// lib/repositories/attendance_repository.dart
import '../models/attendance_record.dart';

abstract class AttendanceRepository {
  Future<List<AttendanceRecord>> getHistory();
  Future<int> getTotalCount();
}

class MockAttendanceRepository implements AttendanceRepository {
  @override
  Future<List<AttendanceRecord>> getHistory() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      AttendanceRecord(id: '1', labName: 'Embedded Systems Lab', floor: 3,
          checkedInAt: DateTime(2026, 12, 10, 9, 14, 22),
          verified: true, syncStatus: SyncStatus.synced),
      AttendanceRecord(id: '2', labName: 'Robotics & Vision Lab', floor: 2,
          checkedInAt: DateTime(2026, 12, 9, 14, 5, 11),
          verified: true, syncStatus: SyncStatus.synced),
      AttendanceRecord(id: '3', labName: 'Networks & Security Lab', floor: 4,
          checkedInAt: DateTime(2026, 12, 8, 10, 32, 47),
          verified: true, syncStatus: SyncStatus.pending),
      AttendanceRecord(id: '4', labName: 'Digital Logic Lab', floor: 1,
          checkedInAt: DateTime(2026, 12, 7, 11, 18, 4),
          verified: true, syncStatus: SyncStatus.synced),
    ];
  }

  @override
  Future<int> getTotalCount() async => 12;
}