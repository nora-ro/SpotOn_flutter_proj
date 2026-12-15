import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'models.dart';

class LiveReading {
  final double m, v, h;
  const LiveReading(this.m, this.v, this.h);
}

/// بيقرا المغناطيسية والتسارع. القيم الـ3 (M,V,H) ما بتتأثرش بزاوية مسك التلفون.
class MagneticReader {
  final ValueNotifier<LiveReading?> live = ValueNotifier<LiveReading?>(null);
  final ValueNotifier<String?> error = ValueNotifier<String?>(null);

  StreamSubscription<dynamic>? _accSub;
  StreamSubscription<dynamic>? _magSub;
  double _gx = 0, _gy = 0, _gz = 0;
  bool _hasG = false;
  final List<List<double>> _buf = [];
  bool _capturing = false;
  DateTime _lastUi = DateTime.fromMillisecondsSinceEpoch(0);

  void start() {
    _accSub = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .listen((e) {
      if (!_hasG) {
        _gx = e.x;
        _gy = e.y;
        _gz = e.z;
        _hasG = true;
      } else {
        _gx = 0.8 * _gx + 0.2 * e.x;
        _gy = 0.8 * _gy + 0.2 * e.y;
        _gz = 0.8 * _gz + 0.2 * e.z;
      }
    }, onError: (_) => error.value = 'No accelerometer found on this device.');

    _magSub = magnetometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .listen((e) {
      if (!_hasG) return;
      final gl = sqrt(_gx * _gx + _gy * _gy + _gz * _gz);
      if (gl < 1) return;
      final mm = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      final v = (e.x * _gx + e.y * _gy + e.z * _gz) / gl;
      final h = sqrt(max(0.0, mm * mm - v * v));
      if (_capturing) _buf.add([mm, v, h]);
      final now = DateTime.now();
      if (now.difference(_lastUi).inMilliseconds > 150) {
        _lastUi = now;
        live.value = LiveReading(mm, v, h);
      }
    }, onError: (_) => error.value = 'No magnetometer found on this device.');
  }

  bool get hasData => live.value != null;

  /// بيجمع عينات المدة دي ويرجّع المتوسط (أو null لو العينات قليلة).
  Future<Feat?> capture({
    Duration duration = const Duration(seconds: 5),
    void Function(double progress)? onProgress,
  }) async {
    if (_capturing || !hasData) return null;
    _buf.clear();
    _capturing = true;
    final start = DateTime.now();
    while (true) {
      final el = DateTime.now().difference(start);
      if (el >= duration) break;
      onProgress?.call(el.inMilliseconds / duration.inMilliseconds);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    onProgress?.call(1);
    _capturing = false;
    final samples = List<List<double>>.from(_buf);
    _buf.clear();
    if (samples.length < 10) return null;
    double avg(int i) =>
        samples.map((s) => s[i]).reduce((a, b) => a + b) / samples.length;
    final am = avg(0), av = avg(1), ah = avg(2);
    final sd = sqrt(samples
            .map((s) => pow(s[0] - am, 2).toDouble())
            .reduce((a, b) => a + b) /
        samples.length);
    return Feat(am, av, ah, samples.length, sd);
  }

  void dispose() {
    _accSub?.cancel();
    _magSub?.cancel();
    live.dispose();
    error.dispose();
  }
}
