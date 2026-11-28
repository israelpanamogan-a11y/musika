/// Small painted decorations used by the reference designs: the mint
/// waveform beside a page title, and the tiny sparkline on a stat card.
///
/// They are painted rather than shipped as images so they stay crisp at any
/// size and cost nothing to load.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/musika_theme.dart';

/// The row of mint bars that sits to the right of a page headline.
///
/// The bars drift like a quiet audio waveform. The motion is decorative, so it
/// stops when the OS asks for reduced motion.
class SoundWave extends StatefulWidget {
  final double width;
  final double height;
  final Color color;

  /// Number of bars. More bars means a finer wave.
  final int bars;

  /// Tests turn this off so an endless ticker cannot block pumpAndSettle().
  static bool animationsEnabled = true;

  const SoundWave({
    super.key,
    this.width = 230,
    this.height = 64,
    this.color = MusikaColors.accent,
    this.bars = 44,
  });

  @override
  State<SoundWave> createState() => _SoundWaveState();
}

class _SoundWaveState extends State<SoundWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!SoundWave.animationsEnabled || reduceMotion) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.width,
        height: widget.height,
        child: CustomPaint(
          painter: _SoundWavePainter(
            color: widget.color,
            bars: widget.bars,
            animation: _controller,
          ),
        ),
      );
}

class _SoundWavePainter extends CustomPainter {
  final Color color;
  final int bars;
  final Animation<double> animation;

  _SoundWavePainter({
    required this.color,
    required this.bars,
    required this.animation,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / bars;
    final barWidth = math.max(1.4, step * 0.42);
    final paint = Paint()..style = PaintingStyle.fill;
    final phase = animation.value * math.pi * 2;

    for (var i = 0; i < bars; i++) {
      final t = i / (bars - 1);
      // Two overlapping waves give the irregular, hand-tuned look of the
      // reference, with a soft fade towards both ends. The phase shift makes
      // the same shape drift sideways instead of changing its outline.
      final envelope = math.sin(t * math.pi);
      final wave = 0.55 +
          0.30 * math.sin(t * math.pi * 5.2 + phase) +
          0.15 * math.sin(t * math.pi * 11.7 + 1.1 - phase * 1.35);
      final pulse = 0.94 + 0.06 * math.sin(phase * 1.6 + t * math.pi);
      final h =
          (size.height * 0.16 + size.height * 0.84 * wave.abs() * envelope * pulse)
              .clamp(3.0, size.height);
      final x = i * step + (step - barWidth) / 2;
      final y = (size.height - h) / 2;
      paint.color = color.withValues(
        alpha: (0.18 + 0.42 * envelope).clamp(0.0, 1.0),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, barWidth, h),
          Radius.circular(barWidth / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SoundWavePainter old) =>
      old.color != color || old.bars != bars || old.animation != animation;
}

/// The little squiggle in the corner of an "At a glance" tile.
class SparkLine extends StatelessWidget {
  final double width;
  final double height;
  final Color color;
  const SparkLine({
    super.key,
    this.width = 66,
    this.height = 18,
    this.color = MusikaColors.accent,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _SparkPainter(color)),
      );
}

class _SparkPainter extends CustomPainter {
  final Color color;
  _SparkPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    const points = <double>[0.55, 0.30, 0.62, 0.22, 0.48, 0.68, 0.38, 0.20];
    for (var i = 0; i < points.length; i++) {
      final x = size.width * i / (points.length - 1);
      final y = size.height * points[i];
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final prevX = size.width * (i - 1) / (points.length - 1);
        final prevY = size.height * points[i - 1];
        final midX = (prevX + x) / 2;
        path.cubicTo(midX, prevY, midX, y, x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.color != color;
}

/// The soft mint glow under a primary button, as in the reference.
List<BoxShadow> accentGlow({double opacity = 0.28, double blur = 22}) => [
      BoxShadow(
        color: MusikaColors.accent.withValues(alpha: opacity),
        blurRadius: blur,
        spreadRadius: -2,
        offset: const Offset(0, 6),
      ),
    ];