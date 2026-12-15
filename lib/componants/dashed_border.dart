import 'package:flutter/material.dart';

/// إطار منقّط/متقطع (بدون أي package خارجي) — بيُستخدم في الـ badges وخريطة المعامل.
class DashedBorder extends StatelessWidget {
  final Widget child;
  final Color color;
  final double strokeWidth;
  final List<double> dashPattern; // [dash, gap]
  final double radius;
  final Color? background;

  const DashedBorder({
    super.key,
    required this.child,
    required this.color,
    this.strokeWidth = 1,
    this.dashPattern = const [3, 2],
    this.radius = 2,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRectPainter(
        color: color,
        strokeWidth: strokeWidth,
        dash: dashPattern[0],
        gap: dashPattern[1],
        radius: radius,
        background: background,
      ),
      child: child,
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth, dash, gap, radius;
  final Color? background;

  _DashedRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.dash,
    required this.gap,
    required this.radius,
    this.background,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius),
    );

    if (background != null) {
      canvas.drawRRect(
        rrect,
        Paint()..color = background!,
      );
    }

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final path = Path()..addRRect(rrect);

    for (final metric in path.computeMetrics()) {
      double distance = 0;

      while (distance < metric.length) {
        final end = (distance + dash).clamp(0.0, metric.length);

        canvas.drawPath(
          metric.extractPath(distance, end),
          paint,
        );

        distance += dash + gap;
      }
    }
  }
  @override
  bool shouldRepaint(covariant _DashedRectPainter old) =>
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.dash != dash ||
      old.gap != gap ||
      old.radius != radius ||
      old.background != background;
}

/// خط رأسي متقطع (فاصل بين المعامل في الخريطة).
class DashedVerticalLine extends StatelessWidget {
  final Color color;
  final double width;
  final double dash;
  final double gap;

  const DashedVerticalLine({
    super.key,
    required this.color,
    this.width = 1,
    this.dash = 3,
    this.gap = 2,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: width,
          height: constraints.maxHeight,
          child: CustomPaint(
            painter: _DashedVLinePainter(
              color,
              width,
              dash,
              gap,
            ),
          ),
        );
      },
    );
  }
}

class _DashedVLinePainter extends CustomPainter {
  final Color color;
  final double width, dash, gap;
  _DashedVLinePainter(this.color, this.width, this.dash, this.gap);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width;
    double y = 0;
    while (y < size.height) {
      final end = y + dash > size.height ? size.height : y + dash;
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, end), paint);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedVLinePainter old) =>
      old.color != color || old.width != width;
}
