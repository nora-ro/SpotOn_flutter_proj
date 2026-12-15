import 'dart:math';
import 'models.dart';

enum MatchStatus { sure, outside, noData }

class ScoreEntry {
  final String name;
  final double score;
  const ScoreEntry(this.name, this.score);
}

class MatchResult {
  final MatchStatus status;
  final Feat reading;
  final List<ScoreEntry> ranking; // الأقرب أولا
  /// true لو الفرق بين أول معمل وتاني كبير كفاية (بيتخزن مع الحضور بس، مش بيتعرض).
  final bool confident;
  const MatchResult(this.status, this.reading, this.ranking,
      {this.confident = false});

  ScoreEntry? get best => ranking.isEmpty ? null : ranking.first;
  ScoreEntry? get second => ranking.length > 1 ? ranking[1] : null;
}

/// المقارنة المغناطيسية (k-NN):
/// لكل معمل بناخد متوسط أقرب k نقطة. أقل متوسط = أقرب معمل.
/// - لو أقرب معمل بعيد أكتر من [maxDist] => برا المعامل.
/// - غير كده بنعرض أقرب معمل دايما. [minMargin] بس بيحدد قيمة confident المتخزنة.
/// فئة "برا أي معمل" بتتجاهل هنا (بصماتها متداخلة مع المعامل في الداتا الحالية).
class MagneticMatcher {
  final List<LabFingerprint> labs;
  double maxDist = 10;
  double minMargin = 2;
  double selfTestAccuracy = 0; // 0..1 (شيل نقطة وصنّفها)
  int pointCount = 0;

  MagneticMatcher(List<LabFingerprint> all)
      : labs = all.where((l) => !l.isOutside && l.points.isNotEmpty).toList() {
    _calibrate();
  }

  LabFingerprint? labByName(String name) {
    for (final l in labs) {
      if (l.name == name) return l;
    }
    return null;
  }

  Map<String, double> _scores(Feat q, {Feat? exclude}) {
    final res = <String, double>{};
    for (final lab in labs) {
      final ds = <double>[];
      for (final p in lab.points) {
        if (identical(p, exclude)) continue;
        ds.add(q.dist(p));
      }
      if (ds.isEmpty) continue;
      ds.sort();
      final int k = min((ds.length ~/ 8).clamp(3, 7).toInt(), ds.length);
      double sum = 0;
      for (var i = 0; i < k; i++) {
        sum += ds[i];
      }
      res[lab.name] = sum / k;
    }
    return res;
  }

  /// بيحسب العتبتين من البصمات نفسها (شيل نقطة وصنّفها بالباقي).
  void _calibrate() {
    final inD = <double>[];
    final okM = <double>[];
    final wrongM = <double>[];
    var ok = 0, total = 0;
    for (final lab in labs) {
      for (final p in lab.points) {
        pointCount++;
        final sc = _scores(p, exclude: p);
        final own = sc[lab.name];
        if (own == null) continue;
        inD.add(own);
        if (sc.length < 2) continue;
        final e = sc.entries.toList()
          ..sort((a, b) => a.value.compareTo(b.value));
        final margin = e[1].value - e[0].value;
        total++;
        if (e.first.key == lab.name) {
          ok++;
          okM.add(margin);
        } else {
          wrongM.add(margin);
        }
      }
    }
    selfTestAccuracy = total == 0 ? 0 : ok / total;
    if (inD.length >= 3) {
      maxDist = max(2.0, inD.reduce(max)).clamp(2.0, 80.0).toDouble();
    }
    if (wrongM.isNotEmpty) {
      minMargin = (wrongM.reduce(max) + 0.25).clamp(0.0, 30.0).toDouble();
    } else if (okM.isNotEmpty) {
      okM.sort();
      final p10 = okM[((okM.length - 1) * 0.1).round()];
      minMargin = max(1.0, 0.5 * p10).clamp(0.0, 30.0).toDouble();
    }
  }

  MatchResult decide(Feat q) {
    final sc = _scores(q);
    if (sc.isEmpty) return MatchResult(MatchStatus.noData, q, const []);
    final ranking = sc.entries.map((e) => ScoreEntry(e.key, e.value)).toList()
      ..sort((a, b) => a.score.compareTo(b.score));
    final best = ranking.first.score;
    final second = ranking.length > 1 ? ranking[1].score : null;
    if (best > maxDist) return MatchResult(MatchStatus.outside, q, ranking);
    final confident = second == null || second - best >= minMargin;
    return MatchResult(MatchStatus.sure, q, ranking, confident: confident);
  }
}
