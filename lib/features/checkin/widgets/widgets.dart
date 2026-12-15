import 'dart:math';
import 'package:flutter/material.dart';
import '../models.dart';
import '../theme.dart';

/// مربع بحدود متقطعة (زي التصميم).
class DashedBox extends StatelessWidget {
  final Widget? child;
  final Color border;
  final Color? fill;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double strokeWidth;

  const DashedBox({
    super.key,
    this.child,
    required this.border,
    this.fill,
    this.radius = 4,
    this.padding = EdgeInsets.zero,
    this.strokeWidth = 1.4,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashPainter(border, radius, strokeWidth),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: child,
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;
  _DashPainter(this.color, this.radius, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rr = RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(strokeWidth / 2), Radius.circular(radius));
    final path = Path()..addRRect(rr);
    const dash = 5.0, gap = 3.5;
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, min(d + dash, metric.length)), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter old) =>
      old.color != color || old.radius != radius || old.strokeWidth != strokeWidth;
}

enum ChipKind { good, warn, bad, neutral }

class StatusChip extends StatelessWidget {
  final String label;
  final ChipKind kind;
  final IconData? icon;
  const StatusChip(this.label, this.kind, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    late final Color fg, bg;
    switch (kind) {
      case ChipKind.good:
        fg = C.green;
        bg = C.greenBg;
        break;
      case ChipKind.warn:
        fg = C.amber;
        bg = C.amberBg;
        break;
      case ChipKind.bad:
        fg = C.maroon;
        bg = const Color(0xFFEBD3CC);
        break;
      case ChipKind.neutral:
        fg = C.brown;
        bg = C.tan;
        break;
    }
    return DashedBox(
      border: fg,
      fill: bg,
      radius: 3,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 6),
        ],
        Text(label,
            style: TextStyle(
                fontFamily: F.body,
                fontWeight: FontWeight.w600,
                fontSize: 17,
                color: fg)),
      ]),
    );
  }
}

enum MapState { idle, sure, unsure, outside }

/// رسمة بسيطة للمعمل وجيرانه، والنقطة = "أنت هنا".
class LabMap extends StatelessWidget {
  final MapState state;
  final String label;
  const LabMap({super.key, required this.state, required this.label});

  bool get _active => state == MapState.sure || state == MapState.unsure;
  Color get _dot => state == MapState.unsure ? C.amber : C.green;

  Widget _neighbor() => const DashedBox(
        border: Color(0xFF7A6150),
        radius: 3,
        child: SizedBox.expand(),
      );

  Widget _foot(Alignment a, double angle, Color c) => Align(
        alignment: a,
        child: Transform.rotate(
          angle: angle,
          child: Container(
            width: 15,
            height: 7,
            decoration: BoxDecoration(
                color: c, borderRadius: BorderRadius.circular(8)),
          ),
        ),
      );

  Widget _centerBox() {
    final text = Text(label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontFamily: F.body,
            fontWeight: FontWeight.w600,
            fontSize: 13,
            letterSpacing: 0.6,
            color: C.ink));
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_active) ...[
          Stack(alignment: Alignment.center, children: [
            SizedBox(
                width: 40,
                height: 40,
                child: DashedBox(border: _dot, radius: 20)),
            Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: _dot, shape: BoxShape.circle)),
          ]),
          const SizedBox(height: 8),
        ],
        Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: text),
      ],
    );
    if (state == MapState.idle || state == MapState.outside) {
      return DashedBox(
          border: C.brown, fill: const Color(0xFFEFDDB0), radius: 3, child: Center(child: content));
    }
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEFDDB0),
        border: Border.all(color: C.ink, width: 2),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Center(child: content),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.card,
        border: Border.all(color: C.tanLine),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Stack(children: [
        Row(children: [
          Expanded(
              flex: 3,
              child: Column(children: [
                Expanded(child: _neighbor()),
                const SizedBox(height: 10),
                Expanded(child: _neighbor()),
              ])),
          const SizedBox(width: 10),
          Expanded(flex: 4, child: _centerBox()),
          const SizedBox(width: 10),
          Expanded(
              flex: 3,
              child: Column(children: [
                Expanded(child: _neighbor()),
                const SizedBox(height: 10),
                Expanded(child: _neighbor()),
              ])),
        ]),
        if (_active) ...[
          _foot(const Alignment(-0.80, 0.62), 0.35, const Color(0xFFA89683)),
          _foot(const Alignment(-0.68, 0.68), 0.25, const Color(0xFFA89683)),
          _foot(const Alignment(-0.56, 0.72), 0.15, const Color(0xFFA89683)),
          _foot(const Alignment(-0.46, 0.30), -0.6, _dot),
          _foot(const Alignment(-0.36, 0.08), -0.7, _dot),
        ],
      ]),
    );
  }
}

class RecordTile extends StatelessWidget {
  final CheckInRecord record;
  const RecordTile(this.record, {super.key});

  @override
  Widget build(BuildContext context) {
    final ok = record.status == CheckInRecord.verified;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: C.card,
        border: Border.all(color: C.tanLine, width: 1.5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(record.labTitle,
                style: const TextStyle(
                    fontFamily: F.sc,
                    fontWeight: FontWeight.w700,
                    fontSize: 24,
                    height: 1.1,
                    color: C.ink)),
            const SizedBox(height: 6),
            Text('${fmtDate(record.time)} · ${fmtTime(record.time)}',
                style: const TextStyle(
                    fontFamily: F.body, fontSize: 17, color: C.muted)),
          ]),
        ),
        const SizedBox(width: 10),
        StatusChip(ok ? 'Verified' : 'Needs review',
            ok ? ChipKind.good : ChipKind.warn),
      ]),
    );
  }
}
