import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_brand.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';

/// Emerald splash with a gold geometric border, Tilawa mark and mosque skyline.
class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _dots = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2200), widget.onDone);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.emerald,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.15),
                  radius: 1.0,
                  colors: [AppColors.emeraldDark, AppColors.emeraldDeep],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.55),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
          const CornerOrnaments(size: 100),
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.28,
              width: double.infinity,
              child: CustomPaint(
                painter: MosquePainter(
                  color: AppColors.emeraldDeep.withValues(alpha: 0.92),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 15,
                      color: AppColors.goldSoft.withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 14),
                    const SizedBox(
                      width: 38,
                      height: 38,
                      child: CustomPaint(
                        painter: CrescentPainter(color: AppColors.gold),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Icon(
                      Icons.auto_awesome,
                      size: 15,
                      color: AppColors.goldSoft.withValues(alpha: 0.85),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const TilawaMark(size: 160),
                const SizedBox(height: 8),
                Text(
                  AppBrand.name.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'CormorantGaramond',
                    color: AppColors.goldSoft,
                    fontSize: 44,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppBrand.tagline,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                AnimatedBuilder(
                  animation: _dots,
                  builder: (context, _) => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(3, (index) {
                      final phase =
                          _dots.value * math.pi * 2 + index * math.pi * 2 / 3;
                      final opacity = 0.3 + 0.7 * (math.sin(phase) + 1) / 2;
                      return Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: opacity),
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 22),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
