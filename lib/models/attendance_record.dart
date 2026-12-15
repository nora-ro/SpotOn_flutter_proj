enum SyncStatus {
  synced,
  pending,
}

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
}