// lib/models/attendance_record.dart
enum SyncStatus { synced, pending }

class AttendanceRecord {
  final String id;
  final String labName;
  final int floor;
  final DateTime checkedInAt;
  final bool verified;
  final SyncStatus syncStatus;

  const AttendanceRecord({
    required this.id,
    required this.labName,
    required this.floor,
    required this.checkedInAt,
    required this.verified,
    required this.syncStatus,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) =>
      AttendanceRecord(
        id: json['id'].toString(),
        labName: json['labName'],
        floor: json['floor'],
        checkedInAt: DateTime.parse(json['checkedInAt']),
        verified: json['verified'] ?? false,
        syncStatus: SyncStatus.values.byName(json['syncStatus']),
      );
}
