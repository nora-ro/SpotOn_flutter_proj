import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';

/// بيقرأ البصمات المغناطيسية من Firebase Realtime Database.
///
/// الشكل اللي في الداتا بيز (الجذر Array):
///   [ { name: "المعالج الدقيق", points: [ {m,v,h,n,sd}, ... ] }, ... ]
/// (اختياري لكل معمل: lab_id, nameEn, wing, floor, room)
///
/// بنكلّم الـ Realtime Database عن طريق REST API (HTTP GET على <url>/.json)
/// فمش محتاجين مكتبة زيادة. وبنخزن آخر نسخة على التلفون عشان الأوفلاين.
class RtdbFingerprints {
  /// نفس databaseURL الموجود في firebase_options.dart
  static const baseUrl = 'https://prova-fa484-default-rtdb.firebaseio.com';
  static const _cacheKey = 'rtdb_fingerprints_cache';

  /// نسخة من النت (وبتتخزن)، ولو فشلت بنرجع آخر نسخة متخزنة. null لو مفيش ولا واحدة.
  static Future<List<LabFingerprint>?> load() async {
    try {
      final body = await _fetch();
      final labs = _parse(body);
      if (labs.isNotEmpty) {
        final p = await SharedPreferences.getInstance();
        await p.setString(_cacheKey, body);
        return labs;
      }
    } catch (_) {
      // ننتقل للنسخة المتخزنة
    }
    try {
      final p = await SharedPreferences.getInstance();
      final cached = p.getString(_cacheKey);
      if (cached != null) {
        final labs = _parse(cached);
        if (labs.isNotEmpty) return labs;
      }
    } catch (_) {}
    return null;
  }

  static Future<String> _fetch() async {
    // لو الـ Rules اتقفلت (auth != null) بنبعت توكن المستخدم المسجّل.
    String query = '';
    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (token != null) query = '?auth=$token';
    } catch (_) {}

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client
          .getUrl(Uri.parse('$baseUrl/.json$query'))
          .timeout(const Duration(seconds: 10));
      final res = await req.close().timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        throw HttpException('RTDB status ${res.statusCode}');
      }
      return await res
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 30));
    } finally {
      client.close(force: true);
    }
  }

  static List<LabFingerprint> _parse(String body) {
    final data = jsonDecode(body);
    // RTDB بيرجّع Array لو المفاتيح 0,1,2... وممكن يرجّع Map لو فيه فجوات.
    final Iterable<MapEntry<String, dynamic>> entries;
    if (data is List) {
      entries = data.asMap().entries.map((e) => MapEntry('${e.key}', e.value));
    } else if (data is Map) {
      entries = data.entries.map((e) => MapEntry('${e.key}', e.value));
    } else {
      return [];
    }
    final out = <LabFingerprint>[];
    for (final e in entries) {
      final v = e.value;
      if (v is! Map || v['points'] is! List || v['name'] == null) continue;
      final m = Map<String, dynamic>.from(v);
      // لو معمل Firestore id موجود في الداتا نستخدمه، وإلا بنعمل id من الترتيب.
      m['id'] = (m['lab_id'] ?? m['labId'] ?? m['id'] ?? 'rtdb_${e.key}').toString();
      out.add(LabFingerprint.fromJson(m));
    }
    return out;
  }
}
