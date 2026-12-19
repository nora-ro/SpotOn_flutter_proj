import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/rtdb_lab_writer.dart';

// بصمة المغناطيسية: بنقيس 3 قيم ما بتتأثرش بزاوية مسك التلفون:
//   M = قوة المجال الكلية
//   V = المركبة الرأسية (على اتجاه الجاذبية)
//   H = المركبة الأفقية
// بنسجل "نقاط" لكل معمل، وبنقارن القراءة الحالية بأقرب النقاط (k-NN).
// مفيش إنترنت ولا GPS ولا واي فاي.

void main() => runApp(const MagApp());

class MagApp extends StatelessWidget {
  const MagApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Magnetic Fingerprint',
    theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
    home: const HomePage(),
  );
}

// ================= نماذج =================
class Feat {
  final double m, v, h; // µT
  final int n; // عدد العينات
  final double sd; // تذبذب M أثناء القياس
  Feat(this.m, this.v, this.h, this.n, this.sd);

  double dist(Feat o) =>
      sqrt(pow(m - o.m, 2) + pow(v - o.v, 2) + pow(h - o.h, 2));

  Map<String, dynamic> toJson() =>
      {'m': m, 'v': v, 'h': h, 'n': n, 'sd': sd};
  factory Feat.fromJson(Map<String, dynamic> j) => Feat(
    (j['m'] as num).toDouble(),
    (j['v'] as num).toDouble(),
    (j['h'] as num).toDouble(),
    (j['n'] as num?)?.toInt() ?? 0,
    (j['sd'] as num?)?.toDouble() ?? 0,
  );
}

class MRoom {
  final String name;
  final List<Feat> points;
  MRoom(this.name, this.points);
  Map<String, dynamic> toJson() =>
      {'name': name, 'points': points.map((p) => p.toJson()).toList()};
  factory MRoom.fromJson(Map<String, dynamic> j) => MRoom(
    j['name'] as String,
    (j['points'] as List)
        .map((e) => Feat.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

class Verdict {
  final String status; // sure | unsure | outside | noData
  final String? room;
  final double best;
  final double? second;
  final Map<String, double> scores;
  Verdict(this.status, this.room, this.best, this.second, this.scores);
}

// ================= الشاشة =================
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const kOutside = 'برا أي معمل';

  StreamSubscription? accSub, magSub;
  double gx = 0, gy = 0, gz = 0;
  bool hasG = false;
  double mx = 0, my = 0, mz = 0;
  double curM = 0, curV = 0, curH = 0;
  bool hasMag = false;
  DateTime lastUi = DateTime.fromMillisecondsSinceEpoch(0);

  // ضبط
  double captureSec = 5;
  double maxDist = 10; // أبعد مسافة (µT) مقبولة عن أقرب معمل
  double minMargin = 2; // أقل فرق (µT) بين أقرب معملين علشان نكون "متأكدين"
  bool autoThresh = true; // العتبات بتتحسب تلقائي من النقط المسجلة
  String calInfo = '';

  // التقاط
  final List<List<double>> buf = [];
  bool capturing = false;
  double progress = 0;

  List<MRoom> rooms = [];
  // اسم المعمل -> key بتاعه في الـ Realtime Database
  final Map<String, String> _keys = {};
  // اسم المعمل -> مكانه (الدور / الغرفة) زي ما هو متخزن في الـ RTDB
  final Map<String, String> _floors = {};
  final Map<String, String> _roomNums = {};
  // true لو الشاشة اتحملت من الـ Realtime Database (يعني التعديلات بتتحفظ فيه)
  bool _synced = false;
  final roomCtrl = TextEditingController();

  final spotCtrl = TextEditingController();
  String? trueRoom;
  String result = '';
  // آخر قراءة ونتيجتها، علشان التغذية الراجعة (صح / غلط)
  Feat? lastFeat;
  Verdict? lastVerdict;
  bool lastLogged = false;
  List<Map<String, dynamic>> tests = [];

  @override
  void initState() {
    super.initState();
    _load();
    _startSensors();
  }

  @override
  void dispose() {
    accSub?.cancel();
    magSub?.cancel();
    roomCtrl.dispose();
    spotCtrl.dispose();
    super.dispose();
  }

  // ---------- تخزين ----------
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString('mag_rooms');
    if (s != null) {
      rooms = (jsonDecode(s) as List)
          .map((e) => MRoom.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    final t = p.getString('mag_tests');
    if (t != null) {
      tests = (jsonDecode(t) as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    _autoCalibrate();
    if (mounted) setState(() {});
    // المصدر الأساسي هو الـ Realtime Database؛ اللي على التلفون مجرد نسخة أوفلاين.
    await _pullRemote();
    _autoCalibrate();
    if (mounted) setState(() {});
  }

  /// بيحمّل المعامل من الـ Realtime Database ويستبدل النسخة المحلية.
  Future<void> _pullRemote() async {
    try {
      final remote = await RtdbLabWriter.fetchAll();
      final list = <MRoom>[];
      final keys = <String, String>{};
      remote.forEach((key, j) {
        try {
          final r = MRoom.fromJson(j);
          list.add(r);
          keys[r.name] = key;
          final fl = j['floor']?.toString() ?? '';
          final rm = j['room']?.toString() ?? '';
          if (fl.isNotEmpty) {
            _floors[r.name] = fl;
          } else {
            _floors.remove(r.name);
          }
          if (rm.isNotEmpty) {
            _roomNums[r.name] = rm;
          } else {
            _roomNums.remove(r.name);
          }
        } catch (_) {}
      });
      rooms = list;
      _keys
        ..clear()
        ..addAll(keys);
      _synced = true;
      await _saveRooms();
    } catch (_) {
      _synced = false;
      _msg('مفيش اتصال بالـ Realtime Database، والتعديلات مش هتتحفظ دلوقتي.');
    }
  }

  /// بيرفع حالة المعمل [room] للـ Realtime Database (معمل جديد أو تحديث نقطه).
  /// بيرجّع true لو نجح؛ والمتغيرات المحلية بتتعدل بعد النجاح بس.
  Future<bool> _pushRoom(MRoom room) async {
    if (!_synced) {
      _msg('مش متصلة بالـ Realtime Database. اتأكدي من النت وأعيدي تحميل الشاشة (أيقونة السحابة).');
      return false;
    }
    try {
      final pts = room.points.map((p) => p.toJson()).toList();
      final key = _keys[room.name];
      if (key == null) {
        _keys[room.name] = await RtdbLabWriter.createLab(room.name, pts);
      } else {
        await RtdbLabWriter.putPoints(key, pts);
      }
      return true;
    } catch (e) {
      _msg('فشل الحفظ في الـ Realtime Database: $e');
      return false;
    }
  }

  /// بيضيف نقطة لمعمل (وبيعمله لو مش موجود) ويرفعها للـ Realtime Database.
  Future<MRoom?> _addPointTo(String name, Feat f) async {
    MRoom? room;
    for (final r in rooms) {
      if (r.name == name) room = r;
    }
    final candidate = MRoom(name, [...?room?.points, f]);
    if (!await _pushRoom(candidate)) return null;
    if (room == null) {
      room = candidate;
      rooms.add(room);
    } else {
      room.points.add(f);
    }
    await _saveRooms();
    return room;
  }

  Future<void> _deleteRoom(MRoom r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('مسح ${r.name}؟'),
        content: const Text(
            'هيتمسح المعمل وكل نقطه من الـ Realtime Database، وهيختفي من الـ Atlas ومن الـ check-in.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('مسح')),
        ],
      ),
    );
    if (ok != true) return;
    if (!_synced) {
      _msg('مش متصلة بالـ Realtime Database.');
      return;
    }
    try {
      final key = _keys[r.name];
      if (key != null) await RtdbLabWriter.deleteLab(key);
      _keys.remove(r.name);
      rooms.remove(r);
      _autoCalibrate();
      await _saveRooms();
      if (mounted) setState(() {});
    } catch (e) {
      _msg('فشل المسح من الـ Realtime Database: $e');
    }
  }

  /// بيحدّد الدور ورقم الغرفة للمعمل ويحفظهم في الـ Realtime Database.
  Future<void> _editLocation(MRoom r) async {
    final key = _keys[r.name];
    if (key == null || !_synced) {
      _msg('مش متصلة بالـ Realtime Database.');
      return;
    }
    final fc = TextEditingController(text: _floors[r.name] ?? '');
    final rc = TextEditingController(text: _roomNums[r.name] ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('مكان ${r.name}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: fc,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الدور (مثال: 3)')),
          TextField(
              controller: rc,
              decoration:
                  const InputDecoration(labelText: 'رقم الغرفة (مثال: 302)')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ')),
        ],
      ),
    );
    final floor = fc.text.trim();
    final room = rc.text.trim();
    fc.dispose();
    rc.dispose();
    if (ok != true) return;
    try {
      await RtdbLabWriter.setLocation(key, floor: floor, room: room);
      _floors[r.name] = floor;
      _roomNums[r.name] = room;
      if (mounted) setState(() {});
    } catch (e) {
      _msg('فشل حفظ المكان: $e');
    }
  }

  Future<void> _undoLastPoint(MRoom r) async {
    if (r.points.isEmpty) return;
    final candidate = MRoom(r.name, r.points.sublist(0, r.points.length - 1));
    if (!await _pushRoom(candidate)) return;
    r.points.removeLast();
    _autoCalibrate();
    await _saveRooms();
    if (mounted) setState(() {});
  }

  Future<void> _saveRooms() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'mag_rooms', jsonEncode(rooms.map((r) => r.toJson()).toList()));
  }

  Future<void> _saveTests() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('mag_tests', jsonEncode(tests));
  }

  void _msg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  // ---------- المستشعرات ----------
  void _startSensors() {
    accSub = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .listen((e) {
      if (!hasG) {
        gx = e.x;
        gy = e.y;
        gz = e.z;
        hasG = true;
      } else {
        gx = 0.8 * gx + 0.2 * e.x;
        gy = 0.8 * gy + 0.2 * e.y;
        gz = 0.8 * gz + 0.2 * e.z;
      }
    }, onError: (_) => _msg('مفيش مستشعر تسارع في الجهاز'));

    magSub = magnetometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .listen((e) {
      mx = e.x;
      my = e.y;
      mz = e.z;
      if (!hasG) return;
      final gl = sqrt(gx * gx + gy * gy + gz * gz);
      if (gl < 1) return;
      final mm = sqrt(mx * mx + my * my + mz * mz);
      final v = (mx * gx + my * gy + mz * gz) / gl;
      final h = sqrt(max(0.0, mm * mm - v * v));
      curM = mm;
      curV = v;
      curH = h;
      hasMag = true;
      if (capturing) buf.add([mm, v, h]);
      final now = DateTime.now();
      if (now.difference(lastUi).inMilliseconds > 150) {
        lastUi = now;
        if (mounted) setState(() {});
      }
    }, onError: (_) => _msg('مفيش مستشعر مغناطيسي (Magnetometer) في الجهاز ده'));
  }

  /// بيجمع عينات [captureSec] ثانية ويرجّع المتوسط
  Future<Feat?> _capture() async {
    if (capturing) return null;
    if (!hasMag) {
      _msg('لسه مفيش قراءات من المستشعر. حرّكي التلفون شوية.');
      return null;
    }
    buf.clear();
    setState(() {
      capturing = true;
      progress = 0;
    });
    final total = Duration(milliseconds: (captureSec * 1000).round());
    final start = DateTime.now();
    while (DateTime.now().difference(start) < total) {
      await Future.delayed(const Duration(milliseconds: 150));
      if (!mounted) return null;
      setState(() => progress =
          DateTime.now().difference(start).inMilliseconds / total.inMilliseconds);
    }
    final samples = List<List<double>>.from(buf);
    buf.clear();
    if (mounted) setState(() => capturing = false);
    if (samples.length < 10) {
      _msg('عينات قليلة (${samples.length}). جرّبي تاني.');
      return null;
    }
    double avg(int i) =>
        samples.map((s) => s[i]).reduce((a, b) => a + b) / samples.length;
    final am = avg(0), av = avg(1), ah = avg(2);
    final sd = sqrt(samples.map((s) => pow(s[0] - am, 2)).reduce((a, b) => a + b) /
        samples.length);
    return Feat(am, av, ah, samples.length, sd);
  }

  // ---------- التصنيف ----------
  Map<String, double> _scores(Feat q, {Feat? exclude}) {
    final res = <String, double>{};
    for (final r in rooms) {
      final ds = <double>[];
      for (final p in r.points) {
        if (identical(p, exclude)) continue;
        ds.add(q.dist(p));
      }
      if (ds.isEmpty) continue;
      ds.sort();
      final k = min((ds.length ~/ 8).clamp(3, 7), ds.length); // كل ما النقط تزيد، بنقارن بنقط أكتر
      res[r.name] = ds.take(k).reduce((a, b) => a + b) / k;
    }
    return res;
  }

  Verdict _decide(Map<String, double> sc) {
    if (sc.isEmpty) return Verdict('noData', null, 0, null, sc);
    final e = sc.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    final best = e.first.value;
    final double? second = e.length > 1 ? e[1].value : null;
    // لو سجلتي نقط باسم "برا أي معمل" وكانت دي الأقرب، يبقى برا
    if (e.first.key == kOutside) {
      return Verdict('outside', null, best, second, sc);
    }
    if (best > maxDist) return Verdict('outside', null, best, second, sc);
    if (second != null && second - best < minMargin) {
      return Verdict('unsure', e.first.key, best, second, sc);
    }
    return Verdict('sure', e.first.key, best, second, sc);
  }

  double _percentile(List<double> v, double p) {
    final s = [...v]..sort();
    return s[((s.length - 1) * p).round()];
  }

  /// بيحسب العتبتين من النقط المسجلة نفسها (شيل نقطة وصنّفها بالباقي):
  /// - أبعد فرق: 1.25 × أعلى 95% من فروق النقط عن باقي نقط معملها (فبتشمل نقط الحدود).
  /// - فرق التأكيد: أكبر فرق اتصنّف بيه غلط + 0.25، أو لو مفيش غلط، نص أضعف 10% من الفروق.
  void _autoCalibrate() {
    if (!autoThresh) return;
    final inD = <double>[];
    final outD = <double>[]; // أقرب مسافة لنقط "برا" عن أقرب معمل حقيقي
    final okMargins = <double>[];
    final wrongMargins = <double>[];
    for (final r in rooms) {
      for (final p in r.points) {
        final sc = _scores(p, exclude: p);
        final real = sc.entries.where((x) => x.key != kOutside).toList()
          ..sort((a, b) => a.value.compareTo(b.value));
        if (real.isEmpty) continue;
        if (r.name == kOutside) {
          outD.add(real.first.value);
          continue;
        }
        final own = sc[r.name];
        if (own == null) continue; // المعمل ده معندوش نقط تانية للمقارنة
        inD.add(own);
        if (real.length < 2) continue;
        final margin = real[1].value - real[0].value;
        if (real.first.key == r.name) {
          okMargins.add(margin);
        } else {
          wrongMargins.add(margin);
        }
      }
    }
    final sb = StringBuffer();
    if (inD.length >= 3) {
      final p95 = _percentile(inD, 1.0); // أكبر فرق (النقط على الحدود متسجلة)
      final p90 = _percentile(inD, 0.9);
      var m = max(2.0, p95);
      if (outD.length >= 3) {
        final o10 = _percentile(outD, 0.1);
        if (o10 > p95) m = min(m, (p95 + o10) / 2);
      }
      maxDist = m.clamp(2.0, 60.0).toDouble();
      sb.writeln(
          'أبعد فرق = ${maxDist.toStringAsFixed(1)} µT (أكبر فرق بين نقط نفس المعمل = ${p95.toStringAsFixed(1)}${outD.length >= 3 ? "، وبعد نقط برا = ${_percentile(outD, 0.1).toStringAsFixed(1)}" : ""})');
      if (inD.length >= 10 && p95 > 2 * p90 + 1) {
        sb.writeln(
            'ملاحظة: فيه نقطة شاذة (فرقها ${p95.toStringAsFixed(1)} µT والباقي أقل بكتير). غالبا اتسجلت غلط أو جنب حديد. امسحيها لو شاكة فيها.');
      }
    } else {
      sb.writeln('محتاج نقط أكتر (نقطتين على الأقل في معمل) علشان أضبط "أبعد فرق".');
    }
    final n = okMargins.length + wrongMargins.length;
    if (n >= 3) {
      if (wrongMargins.isNotEmpty) {
        final raw = wrongMargins.reduce(max) + 0.25;
        minMargin = raw.clamp(0.0, 20.0).toDouble();
        sb.writeln(
            'فرق التأكيد = ${minMargin.toStringAsFixed(1)} µT (فيه ${wrongMargins.length} من $n نقطة اتصنفت غلط، فبرفعه عشان ما أأكدش في الحالات دي).');
        if (raw > 20) {
          sb.writeln(
              'تحذير: المعملين متداخلين جدًا. سجّلي نقط أكتر أو احذفي النقط الغريبة.');
        }
      } else {
        minMargin =
            max(1.0, 0.5 * _percentile(okMargins, 0.1)).clamp(0.0, 20.0).toDouble();
        sb.writeln(
            'فرق التأكيد = ${minMargin.toStringAsFixed(1)} µT (كل النقط $n اتصنفت صح).');
      }
    } else {
      sb.writeln('محتاج معملين على الأقل بنقط كفاية علشان أضبط "فرق التأكيد".');
    }
    calInfo = sb.toString();
  }

  // ---------- تسجيل بصمة ----------
  Future<void> _recordPoint() async {
    final name = roomCtrl.text.trim();
    if (name.isEmpty) {
      _msg('اكتبي اسم المعمل الأول');
      return;
    }
    final f = await _capture();
    if (f == null) return;
    final room = await _addPointTo(name, f);
    if (room == null) return;
    _autoCalibrate();
    if (mounted) setState(() {});
    _msg('نقطة ${room.points.length} لـ $name: '
        'M=${f.m.toStringAsFixed(1)} V=${f.v.toStringAsFixed(1)} H=${f.h.toStringAsFixed(1)} µT');
  }

  // ---------- أنا فين؟ ----------
  Future<void> _identify() async {
    if (rooms.every((r) => r.points.isEmpty)) {
      _msg('سجلي نقط لمعمل واحد على الأقل');
      return;
    }
    final f = await _capture();
    if (f == null) return;
    final sc = _scores(f);
    final v = _decide(sc);

    String label;
    switch (v.status) {
      case 'sure':
        label = 'إنتِ في ${v.room} (مؤكد)';
        break;
      case 'unsure':
        label = 'مش متأكد: غالبا ${v.room} (الفرق عن اللي بعده صغير)';
        break;
      case 'outside':
        label = 'مش شبه أي معمل متسجل (أقرب فرق ${v.best.toStringAsFixed(1)} µT)';
        break;
      default:
        label = 'مفيش بيانات';
    }
    final sb = StringBuffer('$label\n');
    sb.writeln(
        'القراءة: M=${f.m.toStringAsFixed(1)} V=${f.v.toStringAsFixed(1)} H=${f.h.toStringAsFixed(1)} µT | عينات ${f.n} | تذبذب ${f.sd.toStringAsFixed(2)}');
    final sorted = sc.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    for (final e in sorted) {
      sb.writeln('${e.key}: فرق ${e.value.toStringAsFixed(1)} µT');
    }
    lastFeat = f;
    lastVerdict = v;
    lastLogged = false;
    setState(() => result = sb.toString());

    final spot = spotCtrl.text.trim();
    if (spot.isNotEmpty && trueRoom != null) {
      final String outcome;
      if (v.status == 'sure') {
        outcome = v.room == trueRoom ? 'correct' : 'wrong';
      } else if (v.status == 'outside') {
        outcome = trueRoom == kOutside ? 'correct' : 'wrong';
      } else {
        outcome = 'unknown';
      }
      tests.add({
        'spot': spot,
        'true': trueRoom,
        'status': v.status,
        'room': v.room,
        'outcome': outcome,
        'best': v.best,
        'second': v.second,
        'm': f.m,
        'v': f.v,
        'h': f.h,
        'ts': DateTime.now().toIso8601String(),
      });
      lastLogged = true;
      await _saveTests();
      if (mounted) setState(() {});
    }
  }

  // ---------- التعلّم من التغذية الراجعة ----------
  Future<String?> _pickRoom() {
    return showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('إنتِ كنتي فين فعلا؟'),
        children: [
          for (final r in rooms)
            if (r.name != kOutside)
              SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, r.name),
                  child: Text(r.name)),
          SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, kOutside),
              child: const Text(kOutside)),
        ],
      ),
    );
  }

  /// صح: بيضيف القراءة للمعمل اللي قاله. غلط: بتختاري المعمل الصح وبيضيفها له.
  Future<void> _feedback(bool correct) async {
    final f = lastFeat, v = lastVerdict;
    if (f == null || v == null) return;
    String? label;
    if (correct) {
      label = v.status == 'outside' ? kOutside : v.room;
      if (label == null) {
        _msg('النتيجة دي مفيهاش معمل محدد. اضغطي "غلط" واختاري المعمل الصح.');
        return;
      }
    } else {
      label = await _pickRoom();
      if (label == null) return;
    }


    // نسجلها في الاختبارات لو ما اتسجلتش
    if (!lastLogged) {
      final String outcome;
      if (v.status == 'sure') {
        outcome = v.room == label ? 'correct' : 'wrong';
      } else if (v.status == 'outside') {
        outcome = label == kOutside ? 'correct' : 'wrong';
      } else {
        outcome = 'unknown';
      }
      final spot = spotCtrl.text.trim();
      tests.add({
        'spot': spot.isEmpty ? 'تغذية راجعة' : spot,
        'true': label,
        'status': v.status,
        'room': v.room,
        'outcome': outcome,
        'best': v.best,
        'second': v.second,
        'm': f.m,
        'v': f.v,
        'h': f.h,
        'ts': DateTime.now().toIso8601String(),
      });
      await _saveTests();
    }

    // تعلّم: ضيف القراءة كنقطة للمعمل الصح (وارفعها للـ Realtime Database)
    final room = await _addPointTo(label, f);
    if (room == null) return;
    lastFeat = null;
    lastVerdict = null;
    _autoCalibrate();
    if (mounted) setState(() {});
    _msg('اتعلّم: اتضافت القراءة كنقطة لـ $label (دلوقتي ${room.points.length} نقطة)');
  }

  // ---------- تقييم ----------
  String _looText() {
    final withPts = rooms.where((r) => r.points.isNotEmpty).toList();
    if (withPts.length < 2) return 'محتاج نقط لمعملين على الأقل للتقييم الذاتي.';
    int total = 0, correct = 0, wrong = 0, unsure = 0, outside = 0;
    final conf = <String, Map<String, int>>{};
    for (final r in withPts) {
      for (final p in r.points) {
        final v = _decide(_scores(p, exclude: p));
        total++;
        final pred = v.status == 'sure'
            ? v.room!
            : (v.status == 'unsure' ? '(مش متأكد)' : '(برا)');
        conf.putIfAbsent(r.name, () => {});
        conf[r.name]![pred] = (conf[r.name]![pred] ?? 0) + 1;
        if (v.status == 'sure') {
          if (v.room == r.name) {
            correct++;
          } else {
            wrong++;
          }
        } else if (v.status == 'unsure') {
          unsure++;
        } else {
          outside++;
        }
      }
    }
    String pct(int x) => '$x (${(100 * x / total).toStringAsFixed(0)}%)';
    final sb = StringBuffer(
        'تقييم ذاتي (شيل نقطة وصنّفها بالباقي): $total نقطة\n'
            'صح ${pct(correct)} | غلط ${pct(wrong)} | مش متأكد ${pct(unsure)} | برا ${pct(outside)}\n'
            '(ملحوظة: النقط المسجلة قريبة من بعض في الوقت والمكان، فالرقم ده متفائل شوية.)\n');
    sb.writeln('الحقيقي ← المتوقع:');
    conf.forEach((k, m) => sb.writeln('  $k ← $m'));
    return sb.toString();
  }

  String _summaryText() {
    if (tests.isEmpty) return 'مفيش اختبارات ميدانية لسه.';
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final t in tests) {
      groups.putIfAbsent('${t['spot']} | الحقيقي: ${t['true']}', () => []).add(t);
    }
    final sb = StringBuffer('maxDist=${maxDist.toStringAsFixed(1)} minMargin=${minMargin.toStringAsFixed(1)} captureSec=${captureSec.round()}\n');
    sb.writeln('rooms: ' +
        rooms.map((r) => '${r.name}(${r.points.length} pts)').join(', '));
    sb.writeln('spot | n | correct | wrong | unknown');
    groups.forEach((k, l) {
      int c(String o) => l.where((t) => t['outcome'] == o).length;
      String pct(int x) => '$x (${(100 * x / l.length).toStringAsFixed(0)}%)';
      final wrongTo = <String, int>{};
      for (final t in l.where((t) => t['outcome'] == 'wrong')) {
        wrongTo['${t['room'] ?? 'برا'}'] = (wrongTo['${t['room'] ?? 'برا'}'] ?? 0) + 1;
      }
      sb.writeln('$k | ${l.length} | ${pct(c('correct'))} | ${pct(c('wrong'))} | ${pct(c('unknown'))}'
          '${wrongTo.isEmpty ? '' : ' | غلط=>$wrongTo'}');
    });
    return sb.toString();
  }

  // ---------- تصدير / استيراد ----------
  Future<void> _export() async {
    await Clipboard.setData(ClipboardData(
        text: jsonEncode(rooms.map((r) => r.toJson()).toList())));
    _msg('اتنسخت البصمات (JSON). ابعتيها لزميلك.');
  }

  Future<void> _importDialog() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استيراد بصمات'),
        content: TextField(
          controller: c,
          maxLines: 6,
          decoration: const InputDecoration(hintText: 'الصقي الـ JSON هنا'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('استيراد')),
        ],
      ),
    );
    final text = c.text;
    c.dispose();
    if (ok != true) return;
    try {
      final imported = (jsonDecode(text) as List)
          .map((e) => MRoom.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      var done = 0;
      for (final ir in imported) {
        MRoom? ex;
        for (final r in rooms) {
          if (r.name == ir.name) ex = r;
        }
        final candidate = MRoom(ir.name, [...?ex?.points, ...ir.points]);
        if (!await _pushRoom(candidate)) break;
        if (ex == null) {
          rooms.add(candidate);
        } else {
          ex.points.addAll(ir.points);
        }
        done++;
      }
      _autoCalibrate();
      await _saveRooms();
      if (mounted) setState(() {});
      _msg('اترفع $done من ${imported.length} معمل للـ Realtime Database');
    } catch (e) {
      _msg('الـ JSON غلط: $e');
    }
  }

  // ---------- الواجهة ----------
  Widget _liveCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!hasMag)
            const Text('مستني قراءات المستشعر المغناطيسي...')
          else ...[
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                'M ${curM.toStringAsFixed(1)}   V ${curV.toStringAsFixed(1)}   H ${curH.toStringAsFixed(1)}  µT',
                style:
                const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                  'x ${mx.toStringAsFixed(1)}  y ${my.toStringAsFixed(1)}  z ${mz.toStringAsFixed(1)}'),
            ),
          ],
          const SizedBox(height: 8),
          const Text(
              'M = القوة الكلية، V = رأسي، H = أفقي. الثلاثة ما بتتأثرش بزاوية التلفون. '
                  'ولو القراءة غريبة، حرّكي التلفون على شكل رقم 8 كام مرة لمعايرته.'),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('بصمة المغناطيسية للمعامل'),
        actions: [
          IconButton(
            icon: Icon(_synced ? Icons.cloud_done : Icons.cloud_off),
            tooltip: _synced
                ? 'متصل بالـ Realtime Database (اضغطي للتحديث)'
                : 'مش متصل (اضغطي لإعادة المحاولة)',
            onPressed: () async {
              await _pullRemote();
              _autoCalibrate();
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _liveCard(),
          const SizedBox(height: 8),
          Text('مدة القياس: ${captureSec.round()} ثانية'),
          Slider(
            value: captureSec,
            min: 3,
            max: 10,
            divisions: 7,
            onChanged: capturing ? null : (v) => setState(() => captureSec = v),
          ),
          if (capturing) LinearProgressIndicator(value: progress),
          const Divider(height: 32),
          const Text('١) تسجيل بصمة معمل',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const Text(
              'امسكي التلفون ثابت، وسجلي 8-10 نقط في أماكن مختلفة جوه المعمل: المنتصف، وعلى الحدود (الأركان وجنب الحيطان وعند الباب). '
                  'التطبيق بيحسب العتبات من انتشار النقط دي. '
                  'ولو عايزة تعرّفيه شكل "برا"، سجلي نقط (الممر مثلا) باسم: برا أي معمل. '
                  'والأحسن تعيدي في وقت تاني.'),
          TextField(
              controller: roomCtrl,
              decoration: const InputDecoration(labelText: 'اسم المعمل')),
          const SizedBox(height: 8),
          FilledButton(
              onPressed: capturing ? null : _recordPoint,
              child: Text(capturing ? 'بيقيس...' : 'سجّل نقطة بصمة')),
          for (final r in rooms)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(r.name +
                  ((_floors[r.name] ?? '').isEmpty &&
                          (_roomNums[r.name] ?? '').isEmpty
                      ? '  ⚠ المكان مش محدد'
                      : '  (دور ${_floors[r.name] ?? "-"} · غرفة ${_roomNums[r.name] ?? "-"})')),
              subtitle: Text(r.points.isEmpty
                  ? 'مفيش نقط'
                  : '${r.points.length} نقطة${r.points.length < 8 ? " (يفضل 8+، والمعمل الكبير 20+)" : ""} | M متوسط ${(r.points.map((p) => p.m).reduce((a, b) => a + b) / r.points.length).toStringAsFixed(1)} µT'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  icon: const Icon(Icons.place),
                  tooltip: 'حدّد المكان (الدور / الغرفة)',
                  onPressed: () => _editLocation(r),
                ),
                IconButton(
                  icon: const Icon(Icons.undo),
                  tooltip: 'امسح آخر نقطة',
                  onPressed: () => _undoLastPoint(r),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => _deleteRoom(r),
                ),
              ]),
            ),
          Wrap(spacing: 8, children: [
            OutlinedButton(onPressed: _export, child: const Text('نسخ البصمات')),
            OutlinedButton(
                onPressed: _importDialog, child: const Text('استيراد بصمات')),
          ]),
          const Divider(height: 32),
          const Text('٢) أنا في أنهي معمل؟ (واختبار)',
              style: TextStyle(fontWeight: FontWeight.bold)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('ضبط العتبات تلقائيا من النقط المسجلة'),
            subtitle: const Text('بيتحسب بعد كل نقطة بتسجليها أو تمسحيها'),
            value: autoThresh,
            onChanged: (v) {
              setState(() => autoThresh = v);
              _autoCalibrate();
              setState(() {});
            },
          ),
          if (autoThresh && calInfo.isNotEmpty) Text(calInfo),
          Text('أبعد فرق مقبول: ${maxDist.toStringAsFixed(1)} µT'),
          Slider(
              value: maxDist,
              min: 2,
              max: 60,
              divisions: 58,
              onChanged: autoThresh ? null : (v) => setState(() => maxDist = v)),
          Text('أقل فرق بين أقرب معملين للتأكيد: ${minMargin.toStringAsFixed(1)} µT'),
          Slider(
              value: minMargin,
              min: 0,
              max: 20,
              divisions: 40,
              onChanged:
              autoThresh ? null : (v) => setState(() => minMargin = v)),
          TextField(
              controller: spotCtrl,
              decoration: const InputDecoration(
                  labelText: 'اسم المكان (منتصف / الباب / جنب الحيطة...) - للتسجيل')),
          DropdownButtonFormField<String>(
            value: (trueRoom == kOutside || rooms.any((r) => r.name == trueRoom))
                ? trueRoom
                : null,
            decoration:
            const InputDecoration(labelText: 'إنتِ فعلا واقفة في أنهي معمل؟'),
            items: [
              for (final r in rooms)
                DropdownMenuItem(value: r.name, child: Text(r.name)),
              const DropdownMenuItem(value: kOutside, child: Text(kOutside)),
            ],
            onChanged: (v) => setState(() => trueRoom = v),
          ),
          const SizedBox(height: 8),
          FilledButton(
              onPressed: capturing ? null : _identify,
              child: const Text('أنا في أنهي معمل؟')),
          const SizedBox(height: 8),
          Text(result),
          if (lastFeat != null) ...[
            const SizedBox(height: 8),
            Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('النتيجة دي:'),
                  FilledButton.icon(
                      onPressed: () => _feedback(true),
                      icon: const Icon(Icons.check),
                      label: const Text('صح')),
                  OutlinedButton.icon(
                      onPressed: () => _feedback(false),
                      icon: const Icon(Icons.close),
                      label: const Text('غلط')),
                ]),
            const Text(
                'بعد ما تضغطي، التطبيق بيضيف القراءة دي كنقطة للمعمل الصح ويعيد ضبط العتبات.'),
          ],
          const Divider(height: 32),
          const Text('٣) النتايج', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(_looText()),
          const SizedBox(height: 8),
          Text(_summaryText()),
          Wrap(spacing: 8, children: [
            FilledButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(
                      text: '${_looText()}\n${_summaryText()}'));
                  _msg('اتنسخ الملخص');
                },
                child: const Text('انسخ النتائج')),
            OutlinedButton(
                onPressed: () async {
                  tests.clear();
                  await _saveTests();
                  setState(() {});
                },
                child: const Text('امسح الاختبارات')),
          ]),
        ]),
      ),
    );
  }
}
