class StudentAttendanceEntry {
  final String studentId;
  final String fullName;
  final String universityId;
  final DateTime checkInTime;
  final bool isLate;

  const StudentAttendanceEntry({
    required this.studentId,
    required this.fullName,
    required this.universityId,
    required this.checkInTime,
    this.isLate = false,
  });

  String get formattedTime {
    final hour24 = checkInTime.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final hh = hour12.toString().padLeft(2, '0');
    final mm = checkInTime.minute.toString().padLeft(2, '0');
    final ss = checkInTime.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss $period';
  }

  Map<String, dynamic> toMap() {
    return {
      'student_id': studentId,
      'full_name': fullName,
      'university_id': universityId,
      'check_in_time': checkInTime.toIso8601String(),
      'is_late': isLate,
    };
  }

  factory StudentAttendanceEntry.fromMap(Map<String, dynamic> map) {
    return StudentAttendanceEntry.fromFirestoreMap(map);
  }

  factory StudentAttendanceEntry.fromFirestoreMap(
      Map<String, dynamic> map, {
        String fallbackId = '',
      }) {
    final rawTime = map['check_in_time'] ?? map['checkInTime'];
    DateTime parsedTime;
    if (rawTime is DateTime) {
      parsedTime = rawTime;
    } else if (rawTime is String) {
      parsedTime = DateTime.tryParse(rawTime) ?? DateTime.now();
    } else if (rawTime != null && rawTime.toString().contains('Timestamp')) {
      parsedTime = (rawTime as dynamic).toDate() as DateTime;
    } else {
      parsedTime = DateTime.now();
    }

    return StudentAttendanceEntry(
      studentId:
      (map['student_id'] ?? map['studentId'] ?? fallbackId).toString(),
      fullName:
      (map['full_name'] ?? map['fullName'] ?? 'Unknown Student').toString(),
      universityId: (map['university_id'] ??
          map['universityId'] ??
          map['student_id'] ??
          '-')
          .toString(),
      checkInTime: parsedTime,
      isLate: (map['is_late'] ?? map['isLate']) == true,
    );
  }
}

class LabReportModel {
  final String reportId;
  final String labId;
  final String labName;
  final String floorLabel;
  final String dateLabel; // مثال: "Dec 10, 2026"
  final String dateKey; // مثال: "2026-12-10"
  final int enrolledCount;
  final int checkedInCount;
  final DateTime? firstArrival;
  final DateTime? latestArrival;
  final List<StudentAttendanceEntry> attendees;

  const LabReportModel({
    required this.reportId,
    required this.labId,
    required this.labName,
    required this.floorLabel,
    required this.dateLabel,
    required this.dateKey,
    required this.enrolledCount,
    required this.checkedInCount,
    this.firstArrival,
    this.latestArrival,
    this.attendees = const [],
  });

  int get absentCount {
    final diff = enrolledCount - checkedInCount;
    return diff < 0 ? 0 : diff;
  }

  int get attendancePercentage {
    if (enrolledCount <= 0) return 0;
    final pct = ((checkedInCount / enrolledCount) * 100).round();
    return pct.clamp(0, 100);
  }

  String get firstArrivalFormatted => _formatTime(firstArrival);
  String get latestArrivalFormatted => _formatTime(latestArrival);

  static String _formatTime(DateTime? dt) {
    if (dt == null) return '--:--:--';
    final hour24 = dt.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final hh = hour12.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss $period';
  }

  /// تحويل بيانات التقرير إلى نص CSV نظيف يدعم العربية والفتح في Excel
  String toCsvContent() {
    final buffer = StringBuffer();
    // BOM لدعم ترميز UTF-8 بشكل سليم في Excel
    buffer.write('\uFEFF');
    buffer.writeln(
      'Lab Name,Floor/Room,Date,Enrolled,Checked In,Absent,Attendance %',
    );
    buffer.writeln(
      '${_escapeCsv(labName)},${_escapeCsv(floorLabel)},${_escapeCsv(dateLabel)},'
          '$enrolledCount,$checkedInCount,$absentCount,$attendancePercentage%',
    );
    buffer.writeln();
    buffer.writeln('Student ID,Full Name,Check-In Time,Status');

    for (final student in attendees) {
      final status = student.isLate ? 'Late' : 'On Time';
      buffer.writeln(
        '${_escapeCsv(student.universityId)},${_escapeCsv(student.fullName)},'
            '${_escapeCsv(student.formattedTime)},$status',
      );
    }

    return buffer.toString();
  }

  static String _escapeCsv(String value) {
    final cleaned = value.replaceAll('"', '""');
    return '"$cleaned"';
  }

  Map<String, dynamic> toMap() {
    return {
      'report_id': reportId,
      'lab_id': labId,
      'lab_name': labName,
      'floor_label': floorLabel,
      'date_label': dateLabel,
      'date_key': dateKey,
      'enrolled_count': enrolledCount,
      'checked_in_count': checkedInCount,
      'first_arrival': firstArrival?.toIso8601String(),
      'latest_arrival': latestArrival?.toIso8601String(),
      'attendees': attendees.map((e) => e.toMap()).toList(),
    };
  }

  factory LabReportModel.fromMap(Map<String, dynamic> map) {
    DateTime? parseOptDate(dynamic v) {
      if (v is DateTime) return v;
      if (v is String) return DateTime.tryParse(v);
      return null;
    }

    final rawAttendees = (map['attendees'] as List?) ?? const [];
    final parsedAttendees = rawAttendees
        .whereType()
        .map(
          (m) => StudentAttendanceEntry.fromFirestoreMap(
        Map<String, dynamic>.from(m),
      ),
    )
        .toList();

    return LabReportModel(
      reportId: (map['report_id'] ?? map['reportId'] ?? '').toString(),
      labId: (map['lab_id'] ?? map['labId'] ?? '').toString(),
      labName:
      (map['lab_name'] ?? map['labName'] ?? 'Untitled Lab').toString(),
      floorLabel:
      (map['floor_label'] ?? map['floorLabel'] ?? 'Floor 1').toString(),
      dateLabel: (map['date_label'] ?? map['dateLabel'] ?? '').toString(),
      dateKey: (map['date_key'] ?? map['dateKey'] ?? '').toString(),
      enrolledCount:
      ((map['enrolled_count'] ?? map['enrolledCount']) as num?)?.toInt() ??
          0,
      checkedInCount:
      ((map['checked_in_count'] ?? map['checkedInCount']) as num?)?.toInt() ??
          0,
      firstArrival: parseOptDate(map['first_arrival'] ?? map['firstArrival']),
      latestArrival: parseOptDate(map['latest_arrival'] ?? map['latestArrival']),
      attendees: parsedAttendees,
    );
  }
}