// lib/widgets/parchment_background.dart
import 'package:flutter/material.dart';
import '../core/app_colors.dart';

class ParchmentBackground extends StatelessWidget {
  final Widget child;
  const ParchmentBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // الطبقة 1: اللون الأساسي صلب (غير شفاف)
        const Positioned.fill(
          child: ColoredBox(color: AppColors.parchment),
        ),
        // الطبقة 2: الإضاءة البيضاوية فوقه
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, c) {
              // بيضاوي: عرضه أكبر من ارتفاعه (155% x 68.64%)
              final w = c.maxWidth * 1.5559;
              final h = c.maxHeight * 0.6864;
              return OverflowBox(
                minWidth: 0,
                minHeight: 0,
                maxWidth: w,
                maxHeight: h,
                alignment: const Alignment(0, -0.3),
                child: Container(
                  width: w,
                  height: h,
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        AppColors.glowCenter,
                        AppColors.glowMid,
                        AppColors.glowEdge,
                      ],
                      stops: [0.0, 0.8, 1.0],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // المحتوى
        Positioned.fill(child: child),
      ],
    );
  }
}