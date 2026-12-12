import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../core/app_theme.dart';

/// Flowing blue-and-white wave background matching Screens 1, 2, 4, 5, 7, 8.
class WaveBackground extends StatelessWidget {
  const WaveBackground({
    super.key,
    required this.child,
    this.strongBottomWave = false,
    this.splashMode = false,
    this.homeMode = false,
    this.cleanSurface = false,
  });

  final Widget child;
  final bool strongBottomWave;
  final bool splashMode;
  final bool homeMode;
  final bool cleanSurface;

  @override
  Widget build(BuildContext context) {
    if (cleanSurface) {
      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFFF6F9FF),
              Color(0xFFFFFFFF),
            ],
          ),
        ),
        child: child,
      );
    }
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: ColoredBox(
            color: CupertinoColors.white,
            child: CustomPaint(
              painter: _WaveBackgroundPainter(
                strongBottomWave: strongBottomWave,
                splashMode: splashMode,
                homeMode: homeMode,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _WaveBackgroundPainter extends CustomPainter {
  const _WaveBackgroundPainter({
    required this.strongBottomWave,
    required this.splashMode,
    required this.homeMode,
  });

  final bool strongBottomWave;
  final bool splashMode;
  final bool homeMode;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (homeMode) {
      // Soft ice-white canvas
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFFFFFFFF),
              Color(0xFFF3F8FF),
              Color(0xFFEAF2FF),
            ],
          ).createShader(Offset.zero & size),
      );

      // Top-right soft organic blue halo wave
      final topRightSoft = Path()
        ..moveTo(w * 0.36, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h * 0.16)
        ..cubicTo(w * 0.78, h * 0.16, w * 0.56, h * 0.11, w * 0.36, 0)
        ..close();
      canvas.drawPath(
        topRightSoft,
        Paint()..color = const Color(0xFFD6E7FF).withValues(alpha: 0.70),
      );

      // Top-right vivid blue smooth rounded crest
      final topRightDeep = Path()
        ..moveTo(w * 0.48, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h * 0.115)
        ..cubicTo(w * 0.78, h * 0.125, w * 0.60, h * 0.08, w * 0.48, 0)
        ..close();
      canvas.drawPath(
        topRightDeep,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF4BA3FF),
              Color(0xFF1668F3),
            ],
          ).createShader(Rect.fromLTWH(w * 0.48, 0, w * 0.52, h * 0.125)),
      );

      // Bottom light wave
      final homeBottomLight = Path()
        ..moveTo(0, h * 0.84)
        ..quadraticBezierTo(w * 0.25, h * 0.79, w * 0.54, h * 0.85)
        ..quadraticBezierTo(w * 0.80, h * 0.89, w, h * 0.82)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        homeBottomLight,
        Paint()..color = const Color(0xFF8EC0FF).withValues(alpha: 0.45),
      );

      // Bottom rich blue wave (taller center so "Smile More" sits cleanly inside)
      final homeBottomDeep = Path()
        ..moveTo(0, h * 0.89)
        ..cubicTo(
          w * 0.28,
          h * 0.90,
          w * 0.52,
          h * 0.83,
          w,
          h * 0.88,
        )
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        homeBottomDeep,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF338EFF),
              Color(0xFF0D55E6),
            ],
          ).createShader(Rect.fromLTWH(0, h * 0.83, w, h * 0.17)),
      );
      return;
    }

    if (splashMode) {
      // Subtle top-to-bottom soft white/ice gradient
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFFFFFFFF),
              Color(0xFFF6FAFF),
              Color(0xFFEEF5FF),
            ],
          ).createShader(Offset.zero & size),
      );

      // Layer 1: Soft pale-blue back wave
      final wave1 = Path()
        ..moveTo(0, h * 0.67)
        ..cubicTo(
          w * 0.25,
          h * 0.62,
          w * 0.52,
          h * 0.78,
          w * 0.80,
          h * 0.70,
        )
        ..quadraticBezierTo(w * 0.92, h * 0.67, w, h * 0.62)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        wave1,
        Paint()..color = const Color(0xFFD2E5FF),
      );

      // Layer 2: Mid-tone sky-blue wave
      final wave2 = Path()
        ..moveTo(0, h * 0.69)
        ..cubicTo(
          w * 0.28,
          h * 0.67,
          w * 0.56,
          h * 0.82,
          w,
          h * 0.69,
        )
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        wave2,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF60A5FA),
              Color(0xFF2563EB),
            ],
          ).createShader(Rect.fromLTWH(0, h * 0.65, w, h * 0.35)),
      );

      // Layer 3: Deep electric-blue foreground wave
      final wave3 = Path()
        ..moveTo(0, h * 0.75)
        ..cubicTo(
          w * 0.30,
          h * 0.72,
          w * 0.62,
          h * 0.87,
          w,
          h * 0.76,
        )
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        wave3,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFF1D74FF),
              Color(0xFF0B57E8),
            ],
          ).createShader(Rect.fromLTWH(0, h * 0.72, w, h * 0.28)),
      );
      return;
    }

    // Subtle top-left soft sky wave for Home / Gallery / Settings / Permission
    final topWave = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.85, 0)
      ..quadraticBezierTo(w * 0.62, h * 0.14, w * 0.25, h * 0.22)
      ..quadraticBezierTo(w * 0.08, h * 0.26, 0, h * 0.36)
      ..close();
    canvas.drawPath(
      topWave,
      Paint()..color = const Color(0xFFEDF4FF),
    );

    final bottomLight = Path()
      ..moveTo(0, h * (strongBottomWave ? 0.79 : 0.88))
      ..quadraticBezierTo(
        w * 0.35,
        h * (strongBottomWave ? 0.86 : 0.93),
        w * 0.68,
        h * (strongBottomWave ? 0.75 : 0.86),
      )
      ..quadraticBezierTo(
        w * 0.86,
        h * (strongBottomWave ? 0.70 : 0.82),
        w,
        h * (strongBottomWave ? 0.75 : 0.85),
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottomLight,
      Paint()
        ..color = AppTheme.electricBlueLight.withValues(
          alpha: strongBottomWave ? 0.26 : 0.14,
        ),
    );

    final bottomDeep = Path()
      ..moveTo(0, h * (strongBottomWave ? 0.86 : 0.92))
      ..quadraticBezierTo(
        w * 0.28,
        h * (strongBottomWave ? 0.95 : 0.98),
        w * 0.64,
        h * (strongBottomWave ? 0.84 : 0.91),
      )
      ..quadraticBezierTo(
        w * 0.86,
        h * (strongBottomWave ? 0.79 : 0.88),
        w,
        h * (strongBottomWave ? 0.83 : 0.90),
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottomDeep,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppTheme.electricBlueLight.withValues(
              alpha: strongBottomWave ? 0.70 : 0.28,
            ),
            AppTheme.electricBlue.withValues(
              alpha: strongBottomWave ? 0.88 : 0.38,
            ),
          ],
        ).createShader(Rect.fromLTWH(0, h * 0.75, w, h * 0.25)),
    );
  }

  @override
  bool shouldRepaint(covariant _WaveBackgroundPainter oldDelegate) {
    return oldDelegate.strongBottomWave != strongBottomWave ||
        oldDelegate.splashMode != splashMode ||
        oldDelegate.homeMode != homeMode;
  }
}

/// Smooth circular arc spinner matching Splash Screen.
class BlueArcSpinner extends StatefulWidget {
  const BlueArcSpinner({
    super.key,
    this.size = 40,
    this.color = AppTheme.electricBlue,
  });

  final double size;
  final Color color;

  @override
  State<BlueArcSpinner> createState() => _BlueArcSpinnerState();
}

class _BlueArcSpinnerState extends State<BlueArcSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: CustomPaint(
        size: Size(widget.size, widget.size),
        painter: _ArcSpinnerPainter(color: widget.color),
      ),
    );
  }
}

class _ArcSpinnerPainter extends CustomPainter {
  const _ArcSpinnerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: math.pi * 1.65,
        colors: <Color>[
          color.withValues(alpha: 0.12),
          color.withValues(alpha: 0.65),
          color,
        ],
      ).createShader(rect);

    canvas.drawArc(
      rect.deflate(3),
      0.0,
      math.pi * 1.48,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcSpinnerPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
