import 'dart:math';

/// قراءة مغناطيسية واحدة (µT): M الكلية، V الرأسية، H الأفقية.
class Feat {
  final double m, v, h;
  final int n; // عدد العينات
  final double sd; // تذبذب M أثناء القياس
  const Feat(this.m, this.v, this.h, this.n, this.sd);

  double dist(Feat o) =>
      sqrt(pow(m - o.m, 2) + pow(v - o.v, 2) + pow(h - o.h, 2));

  Map<String, dynamic> toJson() => {'m': m, 'v': v, 'h': h, 'n': n, 'sd': sd};

  factory Feat.fromJson(Map<String, dynamic> j) => Feat(
        (j['m'] as num).toDouble(),
        (j['v'] as num).toDouble(),
        (j['h'] as num).toDouble(),
        (j['n'] as num?)?.toInt() ?? 0,
        (j['sd'] as num?)?.toDouble() ?? 0,
      );
}

/// معمل + بصماته. الحقول الاختيارية (nameEn/wing/floor/room) بتظهر في الشاشة
/// أول ما تتضاف في الداتا بيز.
class LabFingerprint {
  static const outsideName = 'برا أي معمل';

  final String id; // document id في Firestore (فاضي لو من الملف المحلي)
  final String name; // الاسم المخزّن (عربي حاليا)
  final String? nameEn;
  final String? wing;
  final String? floor;
  final String? room;
  final List<Feat> points;

  const LabFingerprint({
    this.id = '',
    required this.name,
    required this.points,
    this.nameEn,
    this.wing,
    this.floor,
    this.room,
  });

  bool get isOutside => name == outsideName;

  /// العنوان اللي بيظهر: الاسم الإنجليزي لو موجود، وإلا الاسم المخزّن.
  String get title => nameEn ?? name;

  /// "Engineering Wing · Floor 3 · Room 302" لو البيانات موجودة، وإلا null.
  String? get subtitle {
    final parts = <String>[
      if (wing != null && wing!.isNotEmpty) wing!,
      if (floor != null && floor!.isNotEmpty) 'Floor $floor',
      if (room != null && room!.isNotEmpty) 'Room $room',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  String get mapLabel =>
      (room != null && room!.isNotEmpty) ? 'ROOM $room' : title;

  factory LabFingerprint.fromJson(Map<String, dynamic> j) => LabFingerprint(
        id: (j['id'] as String?) ?? '',
        name: j['name'] as String,
        nameEn: j['nameEn'] as String?,
        wing: j['wing'] as String?,
        floor: j['floor']?.toString(),
        room: j['room']?.toString(),
        points: (j['points'] as List)
            .map((e) => Feat.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

/// سجل حضور (نفس الشكل هيتخزن كـ document في Firestore).
class CheckInRecord {
  static const verified = 'verified';
  static const review = 'review';

  final String id;
  final String labId; // document id للمعمل في Firestore
  final String labName; // الاسم المخزّن للمعمل
  final String labTitle; // اللي اتعرض للمستخدم
  final DateTime time;
  final String status; // verified | review
  final String studentId;
  final String studentName;
  final Feat reading;
  final double score; // متوسط الفرق عن أقرب نقط المعمل (µT)
  final bool confident; // الفرق عن تاني معمل كبير كفاية؟ (للمراجعة بعدين)

  const CheckInRecord({
    required this.id,
    this.labId = '',
    required this.labName,
    required this.labTitle,
    required this.time,
    required this.status,
    required this.studentId,
    required this.studentName,
    required this.reading,
    required this.score,
    this.confident = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'labId': labId,
        'labName': labName,
        'labTitle': labTitle,
        'time': time.toIso8601String(),
        'status': status,
        'studentId': studentId,
        'studentName': studentName,
        'reading': reading.toJson(),
        'score': score,
        'confident': confident,
      };

  factory CheckInRecord.fromJson(Map<String, dynamic> j) => CheckInRecord(
        id: j['id'] as String,
        labId: (j['labId'] as String?) ?? '',
        labName: j['labName'] as String,
        labTitle: (j['labTitle'] as String?) ?? (j['labName'] as String),
        time: DateTime.parse(j['time'] as String),
        status: j['status'] as String,
        studentId: (j['studentId'] as String?) ?? '',
        studentName: (j['studentName'] as String?) ?? '',
        reading:
            Feat.fromJson(Map<String, dynamic>.from(j['reading'] as Map)),
        score: (j['score'] as num).toDouble(),
        confident: (j['confident'] as bool?) ?? true,
      );
}

String _two(int n) => n.toString().padLeft(2, '0');

String fmtTime(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final ap = t.hour < 12 ? 'AM' : 'PM';
  return '${_two(h)}:${_two(t.minute)}:${_two(t.second)} $ap';
}

String fmtDate(DateTime t) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${months[t.month - 1]} ${_two(t.day)}, ${t.year}';
}
