import 'package:flutter/material.dart';
import '../data/repository.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

class JournalPage extends StatelessWidget {
  final AttendanceRepository repo;
  const JournalPage({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [C.bg1, C.bg1, C.bg2],
            stops: [0, 0.65, 1],
          ),
        ),
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
              child: Row(children: [
                IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, color: C.ink)),
                const Text('Journal',
                    style: TextStyle(
                        fontFamily: F.sc,
                        fontWeight: FontWeight.w700,
                        fontSize: 32,
                        color: C.ink)),
              ]),
            ),
            Expanded(
              child: FutureBuilder<List<CheckInRecord>>(
                future: repo.checkIns(limit: 300),
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final list = snap.data ?? const <CheckInRecord>[];
                  if (list.isEmpty) {
                    return const Center(
                        child: Text('No check-ins yet.',
                            style: TextStyle(
                                fontFamily: F.body, fontSize: 18, color: C.muted)));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: list.length,
                    itemBuilder: (_, i) => RecordTile(list[i]),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
