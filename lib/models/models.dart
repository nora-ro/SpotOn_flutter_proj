import 'package:cloud_firestore/cloud_firestore.dart';

class SyncInfo {
  final int total;
  final int pending;
  final DateTime? lastSync;

  const SyncInfo({
    required this.total,
    required this.pending,
    this.lastSync,
  });

  bool get isSynced => pending == 0;

  factory SyncInfo.fromAttendanceDocs(List<QueryDocumentSnapshot> docs) {
    var pending = 0;
    DateTime? latest;

    for (final doc in docs) {
      if (doc.metadata.hasPendingWrites) {
        pending++;
        continue;
      }
      final data = doc.data() as Map<String, dynamic>?;
      final checkIn = data?['check_in_time'];
      if (checkIn is Timestamp) {
        final dt = checkIn.toDate();
        if (latest == null || dt.isAfter(latest)) latest = dt;
      }
    }

    return SyncInfo(total: docs.length, pending: pending, lastSync: latest);
  }
}
