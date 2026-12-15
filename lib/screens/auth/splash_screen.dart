
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_text.dart';
import '../../componants/parchment_background.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback? onFinished;
  final Duration duration;

  const SplashScreen({
    super.key,
    this.onFinished,
    this.duration = const Duration(seconds: 3),
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    if (widget.onFinished != null) {
      _timer = Timer(widget.duration, () {
        if (!mounted) return;
        widget.onFinished?.call();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ParchmentBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final screenWidth = constraints.maxWidth;

              return Stack(
                children: [
                  // Background map
                  const Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: CustomPaint(
                        painter: _MapBlueprintPainter(),
                      ),
                    ),
                  ),

                  // Splash content
                  // Splash content
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: screenWidth < 400 ? 18 : 24,
                      vertical: 12,
                    ),
                    child: Column(
                      children: [
                        // Header
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Messrs. Campus Cartographers',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.subtitle.copyWith(
                                  fontSize: screenWidth < 400 ? 12 : 15,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                border: Border.all(color: AppColors.divider),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Text(
                                'Offline-First',
                                style: AppText.badge.copyWith(fontSize: 11),
                              ),
                            ),
                          ],
                        ),

                        const Spacer(),

                        // Center image - limited height to prevent overflow
                        Expanded(
                          flex: 5,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: Image.asset(
                                'assets/images/splash_photo.png',
                                fit: BoxFit.contain,
                                width: double.infinity,
                                height: double.infinity,
                              ),
                            ),
                          ),
                        ),

                        const Spacer(),

                        // Loading footprints
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _FootprintPair(angle: -0.2, outlined: true),
                            SizedBox(width: 12),
                            _FootprintPair(angle: 0.1, outlined: true),
                            SizedBox(width: 12),
                            _FootprintPair(angle: -0.1, outlined: true),
                            SizedBox(width: 12),
                            _FootprintPair(angle: 0.2, outlined: true),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Unfolding map & verifying role...',
                          textAlign: TextAlign.center,
                          style: AppText.bodyBold.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// Footprint pair
class _FootprintPair extends StatelessWidget {
  final double angle;
  final bool outlined;

  const _FootprintPair({
    this.angle = 0,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = outlined
        ? AppColors.maroon
        : AppColors.textMuted;

    return Transform.rotate(
      angle: angle,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FootOval(
            color: color,
            outlined: outlined,
          ),
          const SizedBox(width: 4),
          Transform.translate(
            offset: const Offset(0, 4),
            child: _FootOval(
              color: color,
              outlined: outlined,
            ),
          ),
        ],
      ),
    );
  }
}

// Single footprint
class _FootOval extends StatelessWidget {
  final Color color;
  final bool outlined;

  const _FootOval({
    required this.color,
    required this.outlined,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 9,
      decoration: BoxDecoration(
        color: outlined ? Colors.transparent : color,
        border: outlined
            ? Border.all(color: color, width: 1)
            : null,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

// Background map painter
class _MapBlueprintPainter extends CustomPainter {
  const _MapBlueprintPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = AppColors.divider.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    Rect rect(double x, double y, double w, double h) {
      return Rect.fromLTWH(
        size.width * x,
        size.height * y,
        size.width * w,
        size.height * h,
      );
    }

    Offset point(double x, double y) {
      return Offset(
        size.width * x,
        size.height * y,
      );
    }

    // Dashed outer border
    final outerPath = Path()
      ..addRect(
        Rect.fromLTWH(
          10,
          10,
          size.width - 20,
          size.height - 20,
        ),
      );

    for (final metric in outerPath.computeMetrics()) {
      double distance = 0;

      while (distance < metric.length) {
        final end = math.min(
          distance + 5,
          metric.length,
        );

        canvas.drawPath(
          metric.extractPath(distance, end),
          linePaint,
        );

        distance += 9;
      }
    }

    // Background rooms
    canvas.drawRect(
      rect(0.02, 0.13, 0.32, 0.12),
      linePaint,
    );

    canvas.drawRect(
      rect(0.67, 0.11, 0.29, 0.17),
      linePaint,
    );

    canvas.drawRect(
      rect(0.02, 0.70, 0.35, 0.16),
      linePaint,
    );

    canvas.drawRect(
      rect(0.62, 0.73, 0.34, 0.14),
      linePaint,
    );

    // Map curve
    final mapPath = Path()
      ..moveTo(
        size.width * 0.23,
        size.height * 0.08,
      )
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.04,
        size.width * 0.78,
        size.height * 0.08,
      )
      ..lineTo(
        size.width * 0.75,
        size.height * 0.11,
      )
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.09,
        size.width * 0.27,
        size.height * 0.11,
      );

    canvas.drawPath(mapPath, linePaint);

    // Dashed paths
    _drawDashedLine(
      canvas,
      point(0.50, 0.10),
      point(0.50, 0.23),
      linePaint,
    );

    _drawDashedLine(
      canvas,
      point(0.32, 0.25),
      point(0.68, 0.25),
      linePaint,
    );

    _drawDashedLine(
      canvas,
      point(0.50, 0.87),
      point(0.50, 0.98),
      linePaint,
    );

    // Compass
    final center = point(0.87, 0.10);
    final radius = size.width * 0.065;

    canvas.drawCircle(
      center,
      radius,
      linePaint,
    );

    canvas.drawLine(
      Offset(center.dx - radius * 1.3, center.dy),
      Offset(center.dx + radius * 1.3, center.dy),
      linePaint,
    );

    canvas.drawLine(
      Offset(center.dx, center.dy - radius * 1.3),
      Offset(center.dx, center.dy + radius * 1.3),
      linePaint,
    );
  }

  void _drawDashedLine(
      Canvas canvas,
      Offset start,
      Offset end,
      Paint paint,
      ) {
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(end.dx, end.dy);

    for (final metric in path.computeMetrics()) {
      double distance = 0;

      while (distance < metric.length) {
        final finish = math.min(
          distance + 5,
          metric.length,
        );

        canvas.drawPath(
          metric.extractPath(distance, finish),
          paint,
        );

        distance += 9;
      }
    }
  }

  @override
  bool shouldRepaint(
      covariant _MapBlueprintPainter oldDelegate,
      ) => false;
}
