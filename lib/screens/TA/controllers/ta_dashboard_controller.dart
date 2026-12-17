
import 'package:get/get.dart';

import '../../../models/ta_report_model.dart';
import '../../../services/report_service.dart';

class TaDashboardController extends GetxController {
  final reports = <LabReportModel>[].obs;

  final isLoading = true.obs;
  final errorMessage = ''.obs;

  final selectedLab = ''.obs;
  final selectedDate = DateTime.now().obs;
  final searchQuery = ''.obs;

  final labs = <String>[].obs;

  LabReportModel? get selectedReport {
    final dateKey = _formatDateKey(selectedDate.value);

    for (final report in reports) {
      if (report.labName == selectedLab.value &&
          report.dateKey == dateKey) {
        return report;
      }
    }

    return null;
  }

  List<StudentAttendanceEntry> get filteredStudents {
    final report = selectedReport;
    if (report == null) return [];

    final query = searchQuery.value.trim().toLowerCase();

    return report.attendees.where((student) {
      return query.isEmpty ||
          student.fullName.toLowerCase().contains(query) ||
          student.universityId.toLowerCase().contains(query);
    }).toList();
  }

  int get totalEnrolled => selectedReport?.enrolledCount ?? 0;

  int get checkedIn => selectedReport?.checkedInCount ?? 0;

  int get absent => selectedReport?.absentCount ?? 0;

  @override
  void onInit() {
    super.onInit();
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

     final labNames = await ReportService.instance.fetchLabs();
     labs.assignAll(labNames);

     final data = await ReportService.instance.fetchReports();
     reports.assignAll(data);

      if (labs.isNotEmpty) {
  selectedLab.value = labs.first;
}

if (data.isNotEmpty) {
  final latestReport = data.reduce(
    (current, next) {
      return next.dateKey.compareTo(current.dateKey) > 0
          ? next
          : current;
    },
  );

  selectedDate.value =
      DateTime.tryParse(latestReport.dateKey) ?? DateTime.now();
}
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void changeLab(String lab) {
    selectedLab.value = lab;
  }

  void changeDate(DateTime date) {
    selectedDate.value = date;
  }

  void changeSearchQuery(String query) {
    searchQuery.value = query;
  }

  String _formatDateKey(DateTime date) {
    final year = date.year;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }
}
