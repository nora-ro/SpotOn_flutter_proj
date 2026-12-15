import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';

/// ده "باب الداتا بيز". الشاشات بتكلم الواجهة دي بس.
/// دلوقتي بنستخدم LocalRepository (ملف جوه التطبيق + تخزين على التلفون).
/// لما الداتا بيز تجهز، بنكتب FirestoreRepository بنفس الدوال
/// (فيه نموذج جاهز في docs/firestore_repository.dart.example)
/// ونغيّر سطر واحد في main.dart.
abstract class AttendanceRepository {
  /// true لو متوصّل بسيرفر (بيظهر "Synced" في الشاشة).
  bool get isRemote;

  Future<List<LabFingerprint>> loadLabs();
  Future<void> saveCheckIn(CheckInRecord record);
  Future<List<CheckInRecord>> checkIns({int limit = 100});
}

class LocalRepository implements AttendanceRepository {
  static const _key = 'spoton_checkins';

  @override
  bool get isRemote => false;

  @override
  Future<List<LabFingerprint>> loadLabs() async {
    final raw = await rootBundle.loadString('assets/rooms_seed.json');
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => LabFingerprint.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<CheckInRecord>> _readAll() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) =>
              CheckInRecord.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> saveCheckIn(CheckInRecord record) async {
    final all = await _readAll();
    all.insert(0, record);
    if (all.length > 300) all.removeRange(300, all.length);
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(all.map((r) => r.toJson()).toList()));
  }

  @override
  Future<List<CheckInRecord>> checkIns({int limit = 100}) async {
    final all = await _readAll();
    return all.take(limit).toList();
  }
}

/// اسم ورقم الطالب (محليا لحد ما يبقى فيه تسجيل دخول).
class StudentProfile {
  final String name;
  final String id;
  const StudentProfile(this.name, this.id);

  static Future<StudentProfile> load() async {
    final p = await SharedPreferences.getInstance();
    return StudentProfile(
        p.getString('student_name') ?? '', p.getString('student_id') ?? '');
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('student_name', name);
    await p.setString('student_id', id);
  }
}
