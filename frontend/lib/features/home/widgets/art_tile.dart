import 'package:flutter/material.dart';

import '../../../core/theme/musika_theme.dart';

/// Gradient "artwork" placeholders used where real photos are not yet
/// uploaded (profile photos and song art land in Phase 8).
class ArtTile extends StatelessWidget {
  final int variant;
  final double? height;
  final double? width;
  final String? label;
  final BorderRadius? radius;
  const ArtTile({
    super.key,
    required this.variant,
    this.height,
    this.width,
    this.label,
    this.radius,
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
      child: label == null
          ? null
          : Center(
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
    );
  }
}
