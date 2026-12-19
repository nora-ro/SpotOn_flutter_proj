import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import '../features/checkin/data/rtdb_fingerprints.dart';

/// قراءة/كتابة المعامل وبصماتها في Firebase Realtime Database عن طريق REST API.
///
/// الشكل: الجذر Array/Map، كل عنصر: { name, points: [ {m,v,h,n,sd}, ... ] }
class RtdbLabWriter {
  RtdbLabWriter._();

  static const _base = RtdbFingerprints.baseUrl;

  static Future<String> _auth() async {
    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (token != null) return '?auth=$token';
    } catch (_) {}
    return '';
  }

  static Future<dynamic> _request(String method, String path,
      {Object? body}) async {
    final query = await _auth();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client
          .openUrl(method, Uri.parse('$_base/$path.json$query'))
          .timeout(const Duration(seconds: 10));
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close().timeout(const Duration(seconds: 20));
      final text = await res
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        throw HttpException('RTDB ${res.statusCode}: $text');
      }
      return text.isEmpty ? null : jsonDecode(text);
    } finally {
      client.close(force: true);
    }
  }

  /// كل المعامل: { key : {name, points, ...} }
  static Future<Map<String, Map<String, dynamic>>> fetchAll() async {
    final data = await _request('GET', '');
    final out = <String, Map<String, dynamic>>{};
    if (data is List) {
      for (var i = 0; i < data.length; i++) {
        final v = data[i];
        if (v is Map && v['name'] != null && v['points'] is List) {
          out['$i'] = Map<String, dynamic>.from(v);
        }
      }
    } else if (data is Map) {
      data.forEach((k, v) {
        if (v is Map && v['name'] != null && v['points'] is List) {
          out['$k'] = Map<String, dynamic>.from(v);
        }
      });
    }
    return out;
  }

  /// بيعمل معمل جديد ويرجّع الـ key بتاعه.
  static Future<String> createLab(
      String name, List<Map<String, dynamic>> points) async {
    final all = await fetchAll();
    // أكبر مفتاح رقمي موجود +1 (عشان نحافظ على شكل الـ Array)
    var next = 0;
    for (final k in all.keys) {
      final n = int.tryParse(k);
      if (n != null && n >= next) next = n + 1;
    }
    await _request('PUT', '$next', body: {'name': name, 'points': points});
    return '$next';
  }

  /// بيستبدل نقاط معمل موجود.
  static Future<void> putPoints(
      String key, List<Map<String, dynamic>> points) async {
    await _request('PUT', '$key/points', body: points);
  }

  /// بيمسح معمل.
  static Future<void> deleteLab(String key) async {
    await _request('DELETE', key);
  }

  /// بيحدّد مكان المعمل (الدور ورقم الغرفة) من غير ما يلمس النقط.
  static Future<void> setLocation(String key,
      {required String floor, required String room}) async {
    await _request('PATCH', key, body: {'floor': floor, 'room': room});
  }
}
