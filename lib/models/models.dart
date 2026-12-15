class SyncInfo {
  final int total;
  final int pending;
  final DateTime lastSync;

  const SyncInfo({
    required this.total,
    required this.pending,
    required this.lastSync,
  });

  bool get isSynced => pending == 0;
}