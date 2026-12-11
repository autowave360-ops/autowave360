import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import 'intro_screen.dart';

/// What a signed-out user sees on launch: the AutoWave mark on black for a
/// moment, then the intro screens.
class SignedOutFlow extends StatefulWidget {
  const SignedOutFlow({super.key});

  @override
  State<SignedOutFlow> createState() => _SignedOutFlowState();
}

class _SignedOutFlowState extends State<SignedOutFlow> {
  static const _splashTime = Duration(milliseconds: 1900);

  Timer? _timer;
  bool _showIntro = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_splashTime, () {
      if (mounted) setState(() => _showIntro = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: _showIntro ? const IntroScreen(key: ValueKey('intro')) : const SplashScreen(key: ValueKey('splash')),
    );
  }
}

/// Black screen with the AutoWave logo in the middle.
///
/// To use the real logo file, save it as assets/images/brand/logo.png. Until
/// it exists, the name is drawn in code.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ink,
        body: Center(child: _Logo()),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/brand/logo.png',
      width: 220,
      errorBuilder: (context, error, stack) => const _Wordmark(),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'AutoWave',
          style: TextStyle(
            fontFamily: AppText.display,
            fontWeight: FontWeight.w800,
            fontStyle: FontStyle.italic,
            fontSize: 38,
            color: Colors.white,
            letterSpacing: -0.5,
          ),
        ),
        SizedBox(height: 4),
        SizedBox(width: 64, height: 12, child: CustomPaint(painter: _WavePainter())),
      ],
    );
  }
}

/// The small wavy line under the name.
class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, size.height / 2);
    for (double x = 0; x <= size.width; x++) {
      path.lineTo(x, size.height / 2 + math.sin(x / size.width * 3 * 2 * math.pi) * size.height * 0.32);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
