import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../models/ta_report_model.dart';

class ExportResult {
  final String fileName;
  final String? savedPath;
  final String csvContent;

  const ExportResult({
    required this.fileName,
    this.savedPath,
    required this.csvContent,
  });
}

class ReportService {
  ReportService._();
  static final ReportService instance = ReportService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

    /// جلب  المعامل من Firestore
  Future<List<String>> fetchLabs() async {
  final snapshot = await _firestore.collection('labs').get();

  final labNames = snapshot.docs.map((doc) {
    final data = doc.data();

    final name = (data['lab_name'] ?? data['labName'] ?? '')
        .toString()
        .trim();

    return name.isNotEmpty ? name : doc.id;
  }).toSet().toList();

  labNames.sort();

  return labNames;
}

  /// جلب تقارير المعامل من Firestore (labs + attendance_logs)
  Future<List<LabReportModel>> fetchReports({String? labId}) async {
    Query labsQuery = _firestore.collection('labs');
    if (labId != null && labId.trim().isNotEmpty) {
      labsQuery = labsQuery.where(FieldPath.documentId, isEqualTo: labId.trim());
    }

    final labsSnapshot = await labsQuery.get();
    final List<LabReportModel> reports = [];

    for (final labDoc in labsSnapshot.docs) {
      final labData = labDoc.data();
      final currentLabId = labDoc.id;

      final logsSnapshot = await _firestore
          .collection('attendance_logs')
          .where('lab_id', isEqualTo: currentLabId)
          .get();

      if (logsSnapshot.docs.isEmpty) continue;

      final Map<String, List<StudentAttendanceEntry>> logsByDate = {};

      for (final logDoc in logsSnapshot.docs) {
        final data = logDoc.data();
        final dateKey = (data['date_key'] ?? data['dateKey'] ?? '')
            .toString()
            .trim();
        if (dateKey.isEmpty) continue;

        final rawTime = data['check_in_time'] ?? data['checkInTime'];
        final normalizedMap = Map<String, dynamic>.from(data);
        if (rawTime is Timestamp) {
          normalizedMap['check_in_time'] = rawTime.toDate();
        }

        final entry = StudentAttendanceEntry.fromFirestoreMap(
          normalizedMap,
          fallbackId: logDoc.id,
        );

        logsByDate.putIfAbsent(dateKey, () => []).add(entry);
      }

      final sortedDates = logsByDate.keys.toList()
        ..sort((a, b) => b.compareTo(a));

      for (final dateKey in sortedDates) {
        final attendees = logsByDate[dateKey]!
          ..sort((a, b) => a.checkInTime.compareTo(b.checkInTime));

        final firstArrival = attendees.first.checkInTime;
        final latestArrival = attendees.last.checkInTime;
        final parsedDate = DateTime.tryParse(dateKey) ?? firstArrival;

        final labMap = labData is Map ? Map<String, dynamic>.from(labData) : <String, dynamic>{};

        final labName =
        (labMap['lab_name'] ?? labMap['labName'] ?? currentLabId).toString();

        final floorLabel =
        (labMap['floor_label'] ?? labMap['floorLabel'] ?? 'Floor 1').toString();

        final enrolledCount =
            ((labMap['enrolled_count'] ?? labMap['enrolledCount']) as num?)?.toInt() ??
                attendees.length;

        reports.add(
          LabReportModel(
            reportId: 'rep_${dateKey}_$currentLabId',
            labId: currentLabId,
            labName: labName,
            floorLabel: floorLabel,
            dateLabel: _formatDateLabel(parsedDate),
            dateKey: dateKey,
            enrolledCount: enrolledCount,
            checkedInCount: attendees.length,
            firstArrival: firstArrival,
            latestArrival: latestArrival,
            attendees: attendees,
          ),
        );
      }
    }

    reports.sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return reports;
  }

  static String _formatDateLabel(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final monthName = months[(dt.month - 1).clamp(0, 11)];
    final day = dt.day.toString().padLeft(2, '0');
    return '$monthName $day, ${dt.year}';
  }

  /// تصدير التقرير إلى CSV بهدوء ودون تعطيل أو نوافذ مزعجة
  Future<ExportResult> exportReportAsCsv(LabReportModel report) async {
    final csv = report.toCsvContent();
    final safeLab = report.labName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName = 'spoton_${safeLab}_${report.dateKey}.csv';

    await Clipboard.setData(ClipboardData(text: csv));

    String? filePath;
    if (!kIsWeb) {
      try {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$fileName');
        await file.writeAsString(csv, encoding: utf8);
        filePath = file.path;
      } catch (e) {
        debugPrint('CSV file write note: $e');
      }
    }

    return ExportResult(
      fileName: fileName,
      savedPath: filePath,
      csvContent: csv,
    );
  }
}