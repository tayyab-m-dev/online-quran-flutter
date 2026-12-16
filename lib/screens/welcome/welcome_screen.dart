import 'package:flutter/material.dart';

import '../../theme/app_brand.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';
import '../auth/auth_screen.dart';
import '../quran/surah_list_screen.dart';

/// Welcome screen with public Quran access and the existing authentication flow.
class WelcomeScreen extends StatelessWidget {
  final VoidCallback onEnterApp;
  const WelcomeScreen({super.key, required this.onEnterApp});

  Future<void> _openAuth(BuildContext context, {required bool register}) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AuthScreen(startOnRegister: register),
      ),
    );
    if (ok == true) onEnterApp();
  }

  void _openQuran(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SurahListScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          children: [
                            SizedBox(
                              height: 40,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () =>
                                      _openAuth(context, register: false),
                                  child: const Text('Sign In'),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const _BrandLockup(),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 22),
                          child: Column(
                            children: [
                              const _WelcomeArch(),
                              const SizedBox(height: 18),
                              Text(
                                'Welcome to ${AppBrand.appName}',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      color: AppColors.ink,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Your Quran Reading and Learning Companion',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.gold,
                                  foregroundColor: AppColors.ink,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: () => _openQuran(context),
                                child: const Text(
                                  'Read Quran',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.emerald,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: () =>
                                    _openAuth(context, register: true),
                                child: const Text(
                                  'Get Started',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            TextButton(
                              onPressed: () => _openQuran(context),
                              child: const Text(
                                'Continue as Guest',
                                style: TextStyle(
                                  color: AppColors.emerald,
                                  decoration: TextDecoration.underline,
                                  decorationColor: AppColors.emerald,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const TilawaMark(size: 62),
      const SizedBox(height: 2),
      Text(
        AppBrand.appName,
        style: const TextStyle(
          fontFamily: 'CormorantGaramond',
          color: AppColors.emerald,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
    ],
  );
}

class _WelcomeArch extends StatelessWidget {
  const _WelcomeArch();

  @override
  Widget build(BuildContext context) => Container(
    width: 280,
    height: 260,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: AppColors.gold.withValues(alpha: 0.26),
          blurRadius: 28,
          spreadRadius: 2,
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _ArchFramePainter(),
            child: ClipPath(
              clipper: _ArchClipper(),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, 0.1),
                    radius: 1.1,
                    colors: [AppColors.emeraldDark, AppColors.emeraldDeep],
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    width: 210,
                    height: 190,
                    child: CustomPaint(painter: OpenQuranPainter()),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Path _archPath(Size size, {double inset = 0}) {
  final w = size.width, h = size.height;
  return Path()
    ..moveTo(inset, h)
    ..lineTo(inset, h * 0.42)
    ..cubicTo(inset, h * 0.13, w * 0.32, 0, w * 0.5, 0)
    ..cubicTo(w * 0.68, 0, w - inset, h * 0.13, w - inset, h * 0.42)
    ..lineTo(w - inset, h)
    ..close();
}

class _ArchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _archPath(size);

  @override
  bool shouldReclip(covariant _ArchClipper oldClipper) => false;
}

class _ArchFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final shape = _archPath(size);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.goldSoft, AppColors.gold],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      _archPath(size, inset: size.width * 0.025),
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _ArchFramePainter oldDelegate) => false;
}
