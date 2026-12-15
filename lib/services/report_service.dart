import 'dart:convert';
import 'dart:io';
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

  /// جلب تقارير المعامل (حاليًا بيانات محاكية مطابقة للتصميم، وجاهزة للاستبدال بـ Firestore)
  Future<List<LabReportModel>> fetchReports() async {
    await Future.delayed(const Duration(milliseconds: 250));

    final currentReport = LabReportModel(
      reportId: 'rep_2026_12_10_emb',
      labId: 'lab_302',
      labName: 'EMBEDDED SYSTEMS LAB',
      floorLabel: 'Floor 3 · Room 302',
      dateLabel: 'Dec 10, 2026',
      dateKey: '2026-12-10',
      enrolledCount: 30,
      checkedInCount: 24,
      firstArrival: DateTime(2026, 12, 10, 8, 58, 12),
      latestArrival: DateTime(2026, 12, 10, 9, 14, 22),
      attendees: _sampleAttendees(
        count: 24,
        baseDate: DateTime(2026, 12, 10, 8, 58, 12),
        lateAfter: DateTime(2026, 12, 10, 9, 10, 0),
      ),
    );

    final previousReport = LabReportModel(
      reportId: 'rep_2026_12_09_rob',
      labId: 'lab_204',
      labName: 'ROBOTICS & VISION LAB',
      floorLabel: 'Floor 2 · Room 204',
      dateLabel: 'Dec 09, 2026',
      dateKey: '2026-12-09',
      enrolledCount: 30,
      checkedInCount: 27,
      firstArrival: DateTime(2026, 12, 9, 9, 0, 5),
      latestArrival: DateTime(2026, 12, 9, 9, 9, 40),
      attendees: _sampleAttendees(
        count: 27,
        baseDate: DateTime(2026, 12, 9, 9, 0, 5),
        lateAfter: DateTime(2026, 12, 9, 9, 15, 0),
      ),
    );

    return [currentReport, previousReport];
  }

  /// تصدير التقرير إلى CSV بهدوء ودون تعطيل أو نوافذ مزعجة
  Future<ExportResult> exportReportAsCsv(LabReportModel report) async {
    final csv = report.toCsvContent();
    final safeLab = report.labName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName = 'spoton_${safeLab}_${report.dateKey}.csv';

    // نسخ المحتوى للحافظة كخيار فوري ومريح على كل المنصات (بما فيها الويب)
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

  static List<StudentAttendanceEntry> _sampleAttendees({
    required int count,
    required DateTime baseDate,
    required DateTime lateAfter,
  }) {
    const names = [
      'Nora Hassan',
      'Omar Khaled',
      'Salma Mahmoud',
      'Youssef Adel',
      'Mariam Tarek',
      'Karim Mostafa',
      'Hana Samir',
      'Ziad Ashraf',
      'Farida Sherif',
      'Mahmoud Ehab',
      'Nada Waleed',
      'Amr Hossam',
      'Laila Magdy',
      'Tamer Nabil',
      'Jana Hesham',
      'Basel Rami',
      'Dina Karam',
      'Kareem Fathy',
      'Menna Ayman',
      'Hassan Osama',
      'Rana Yasser',
      'Seif Mohamed',
      'Yasmin Hazem',
      'Ali Reda',
      'Salma Wael',
      'Mona Gamal',
      'Adham Tamer',
    ];

    return List.generate(count, (index) {
      final time = baseDate.add(Duration(seconds: index * 42));
      final code = (20230101 + index).toString();
      return StudentAttendanceEntry(
        studentId: 'stu_${index + 1}',
        fullName: names[index % names.length],
        universityId: code,
        checkInTime: time,
        isLate: time.isAfter(lateAfter),
      );
    });
  }
}