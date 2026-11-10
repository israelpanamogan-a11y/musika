import 'package:flutter/material.dart';

import '../theme/musika_theme.dart';

/// The Musika wordmark: a small vertical "soundwave" mark + wordmark.
/// The mark is painted so it stays crisp at any size.
class MusikaLogo extends StatelessWidget {
  final double height;
  final Color color;
  final bool showDot;
  const MusikaLogo({super.key, this.height = 22, this.color = Colors.white, this.showDot = true});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: height,
            width: height * 1.15,
            child: CustomPaint(painter: _WaveformPainter(color)),
          ),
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

class _WaveformPainter extends CustomPainter {
  final Color color;
  _WaveformPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Bar heights mirror a short audio waveform.
    const heights = [0.35, 0.75, 1.0, 0.6, 0.85, 0.4];
    final barWidth = size.width / (heights.length * 2 - 1);
    final paint = Paint()..color = color;

    for (var i = 0; i < heights.length; i++) {
      final h = size.height * heights[i];
      final left = i * barWidth * 2;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, (size.height - h) / 2, barWidth, h),
        Radius.circular(barWidth / 2),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) => old.color != color;
}
