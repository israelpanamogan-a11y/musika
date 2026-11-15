/// The Musika mark: an "M" drawn as a waveform, flanked by level bars.
///
/// The mark is painted rather than shipped as an image, so it stays crisp at
/// any size and picks up the accent colour.
library;

import 'package:flutter/material.dart';

import '../theme/musika_theme.dart';

/// The mark on its own, with no wordmark.
class MusikaMark extends StatelessWidget {
  final double height;
  const MusikaMark({super.key, this.height = 22});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: height * 890 / 395,
        child: CustomPaint(painter: _MarkPainter()),
      );
}

/// The Musika wordmark: the mark + "musika.".
///
/// Pass `showWordmark: false` for the mark on its own.
class MusikaLogo extends StatelessWidget {
  final double height;
  final Color color;
  final bool showDot;

  /// Show the "musika." wordmark next to the mark.
  final bool showWordmark;

  const MusikaLogo({
    super.key,
    this.height = 22,
    this.color = Colors.white,
    this.showDot = true,
    this.showWordmark = true,
  });

  @override
  Widget build(BuildContext context) {
    final mark = MusikaMark(height: height);
    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 9),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'musika',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: height * 0.86,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: color,
                  height: 1,
                ),
              ),
              if (showDot)
                TextSpan(
                  text: '.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: height * 0.86,
                    fontWeight: FontWeight.w700,
                    color: MusikaColors.accent,
                    height: 1,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MarkPainter extends CustomPainter {
  // The mark is drawn in a fixed 890 x 395 space and scaled to fit.
  static const double _designWidth = 890;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _designWidth;
    canvas.save();
    canvas.scale(scale);

    _paintBars(canvas);
    _paintNotches(canvas);
    _paintLetter(canvas);

    canvas.restore();
  }

  /// The level bars on either side of the letter.
  void _paintBars(Canvas canvas) {
    const bars = <Rect>[
      Rect.fromLTRB(10, 170, 55, 245),
      Rect.fromLTRB(75, 80, 115, 285),
      Rect.fromLTRB(145, 70, 185, 330),
      Rect.fromLTRB(710, 70, 750, 330),
      Rect.fromLTRB(785, 80, 825, 285),
      Rect.fromLTRB(845, 170, 890, 245),
    ];

    for (final bar in bars) {
      final paint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF00B87E), Color(0xFF00E5A0)],
        ).createShader(bar);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bar, Radius.circular(bar.width / 2)),
        paint,
      );
    }
  }

  /// The dark green shading inside the two elbows of the "M".
  void _paintNotches(Canvas canvas) {
    void notch(List<Offset> points) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();
      final rect = path.getBounds();
      final paint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x99001F14), Color(0x00001F14)],
        ).createShader(rect);
      canvas.drawPath(path, paint);
    }

    // Between the left leg's right edge and the descending diagonal.
    notch(const [Offset(320, 38), Offset(320, 300), Offset(489, 216)]);
    // Between the right leg's left edge and the ascending diagonal.
    notch(const [Offset(580, 39), Offset(580, 300), Offset(403, 216)]);
  }

  /// The "M" itself, as one thick rounded stroke.
  void _paintLetter(Canvas canvas) {
    final path = Path()
      ..moveTo(265, 340)
      ..lineTo(265, 60)
      ..lineTo(445, 250)
      ..lineTo(635, 60)
      ..lineTo(635, 340);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 110
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF00E5A0), Color(0xFF00A871)],
      ).createShader(path.getBounds());

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
