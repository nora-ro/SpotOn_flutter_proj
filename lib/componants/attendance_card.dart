// lib/widgets/attendance_card.dart
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../models/attendance_record.dart';
import 'status_badge.dart';

class AttendanceCard extends StatelessWidget {
  final AttendanceRecord record;
  const AttendanceCard({super.key, required this.record});

  static const _months = ['Jan','Feb','Mar','Apr','May','Jun',
                          'Jul','Aug','Sep','Oct','Nov','Dec'];

  String get _date {
    final d = record.checkedInAt;
    return '${_months[d.month - 1]} ${d.day.toString().padLeft(2, '0')}, ${d.year}'
        ' · Floor ${record.floor}';
  }

  String get _time {
    final d = record.checkedInAt;
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final s = d.second.toString().padLeft(2, '0');
    final ap = d.hour >= 12 ? 'PM' : 'AM';
    return '${h.toString().padLeft(2, '0')}:$m:$s $ap';
  }

  @override
  Widget build(BuildContext context) {
    final pending = record.syncStatus == SyncStatus.pending;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.labName.toUpperCase(), style: AppText.cardTitle),
                    const SizedBox(height: 2),
                    Text(_date, style: AppText.body),
                  ],
                ),
              ),
              if (record.verified) StatusBadge.success('Verified'),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: AppColors.divider),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_time, style: AppText.bodyBold),
              Text(
                pending ? 'Pending Sync (Offline)' : 'Synced to Ledger',
                style: AppText.bodyBold.copyWith(
                  fontSize: 14,
                  color: pending ? AppColors.danger : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}