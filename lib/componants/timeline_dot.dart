// lib/widgets/timeline_dot.dart
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../models/attendance_record.dart';

class TimelineDot extends StatelessWidget {
  final SyncStatus status;
  const TimelineDot({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final synced = status == SyncStatus.synced;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: synced ? AppColors.successBg : AppColors.pendingDot,
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Icon(Icons.directions_walk, size: 12, color: AppColors.border),
    );
  }
}