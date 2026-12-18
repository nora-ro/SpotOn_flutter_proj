import 'package:flutter/material.dart';

import '../../componants/app_bottom_nav.dart';
import '../../componants/attendance_card.dart';
import '../../componants/page_header.dart';
import '../../componants/parchment_background.dart';
import '../../componants/timeline_dot.dart';
import '../../core/app_colors.dart';
import '../../core/app_spacing.dart';
import '../../core/app_text.dart';
import '../../models/attendance_record.dart';
import '../../services/attendance_repository.dart';
import '../../componants/widgets.dart' show RoleBottomNav;
import '../../core/app_routes.dart';
import '../../models/user_model.dart' show UserRole;
import '../shared/profile_screen.dart';

class StudentHistoryScreen extends StatefulWidget {
  final AttendanceRepository repository;
  const StudentHistoryScreen({super.key, required this.repository});

  @override
  State<StudentHistoryScreen> createState() => _StudentHistoryScreenState();
}

class _StudentHistoryScreenState extends State<StudentHistoryScreen> {
  late Future<(List<AttendanceRecord>, int)> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<(List<AttendanceRecord>, int)> _fetch() async {
    final records = await widget.repository.getHistory();
    final total = await widget.repository.getTotalCount();
    return (records, total);
  }

  void _reload() => setState(() => _future = _fetch());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ParchmentBackground(
        child: SafeArea(
          child: FutureBuilder<(List<AttendanceRecord>, int)>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(
                    child: CircularProgressIndicator(color: AppColors.border));
              }
              if (snap.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: _reload,
                    child: Text('Could not load history. Tap to retry.',
                        style: AppText.body),
                  ),
                );
              }
              final (records, total) = snap.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PageHeader(
                    title: 'Attendance Journal',
                    subtitle: 'Chronicle of verified lab appearances',
                    chipLabel: '$total entries',
                  ),
                  Expanded(
                    child: records.isEmpty
                        ? Center(
                            child: Text('No entries yet', style: AppText.body))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.pageHorizontal),
                            itemCount: records.length,
                            itemBuilder: (_, i) => _TimelineRow(
                              record: records[i],
                              isFirst: i == 0,
                              isLast: i == records.length - 1,
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: RoleBottomNav(
      role: UserRole.student,
      currentIndex: 1,
      onTap: (i) {
        if (i == 0) {
          Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.studentHome, (route) => false);
        } else if (i == 2) {
          Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
        }
      },
    ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final AttendanceRecord record;
  final bool isFirst;
  final bool isLast;

  const _TimelineRow({
    required this.record,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _DashedLine(
                        hideTop: isFirst, hideBottom: isLast),
                  ),
                ),
                Positioned(
                  top: 20,
                  child: TimelineDot(status: record.syncStatus),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: AttendanceCard(record: record),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLine extends CustomPainter {
  final bool hideTop;
  final bool hideBottom;

  _DashedLine({required this.hideTop, required this.hideBottom});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 2;
    final x = size.width / 2;
    final start = hideTop ? 31.0 : 0.0;
    final end = hideBottom ? 31.0 : size.height;
    for (double y = start; y < end; y += 8) {
      canvas.drawLine(
          Offset(x, y), Offset(x, (y + 5).clamp(0, end).toDouble()), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLine old) =>
      old.hideTop != hideTop || old.hideBottom != hideBottom;
}
