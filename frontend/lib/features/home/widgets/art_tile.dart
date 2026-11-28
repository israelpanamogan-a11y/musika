import 'package:flutter/material.dart';

import '../../../core/theme/musika_theme.dart';

/// Vertical centre of the vinyl grooves, as a fraction of the tile height.
///
/// Shared so the painted rings and any button placed on top of them use the
/// exact same centre.
const double kArtRingCenterY = 0.46;

/// Gradient "artwork" placeholders used where real photos are not yet
/// uploaded (profile photos and song art land in Phase 8).
class ArtTile extends StatelessWidget {
  final int variant;
  final double? height;
  final double? width;
  final String? label;
  final BorderRadius? radius;

  /// Draws the faint vinyl grooves the reference puts on artist and song art.
  final bool rings;

  const ArtTile({
    super.key,
    required this.variant,
    this.height,
    this.width,
    this.label,
    this.radius,
    this.rings = false,
  });

  static const _gradients = <List<Color>>[
    [Color(0xFF14372A), Color(0xFF0A1A14)],
    [Color(0xFF1B2A44), Color(0xFF0C1420)],
    [Color(0xFF3A2718), Color(0xFF1A1208)],
    [Color(0xFF3A1B2C), Color(0xFF1A0C14)],
    [Color(0xFF2A1B45), Color(0xFF130D22)],
    [Color(0xFF123A32), Color(0xFF081C18)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _gradients[variant % _gradients.length];
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        borderRadius: radius ?? BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: MusikaColors.borderSoft),
      ),
      child: ClipRRect(
        borderRadius: radius ?? BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (rings) const CustomPaint(painter: _GroovesPainter()),
            if (label != null)
              Center(
                child: Text(
                  label!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 46,
                    fontWeight: FontWeight.w700,
                    color: Color(0x66FFFFFF),
                    height: 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Concentric vinyl grooves, painted rather than shipped as an image.
class _GroovesPainter extends CustomPainter {
  const _GroovesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * kArtRingCenterY);
    final maxR = size.longestSide * 0.62;

    canvas.drawCircle(
      center,
      maxR,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: 0.08), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: maxR)),
    );

    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.055);
    for (double r = 14; r < maxR; r += 14) {
      canvas.drawCircle(center, r, groove);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
