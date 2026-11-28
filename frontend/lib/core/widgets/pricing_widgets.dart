/// Small shared pricing widgets used across the prototype.
library;

import 'package:flutter/material.dart';

import '../config/pricing_config.dart';
import '../theme/musika_theme.dart';

/// The required notice wherever a proposed price appears.
class AcademicPriceNotice extends StatelessWidget {
  final bool compact;
  const AcademicPriceNotice({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: PricingConfig.academicNotice,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: compact ? 14 : 16,
            color: MusikaColors.muted2,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              PricingConfig.academicNotice,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: compact ? 11 : 12,
                height: 1.45,
                color: MusikaColors.muted2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// “Always free for musicians” badge for the musician profile/dashboard.
class FreeForMusiciansBadge extends StatelessWidget {
  const FreeForMusiciansBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: PricingConfig.freeForMusicians,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: MusikaColors.accentSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: MusikaColors.accent.withValues(alpha: 0.35),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.music_note_outlined, size: 14, color: MusikaColors.accent),
            SizedBox(width: 7),
            Text(
              PricingConfig.freeForMusicians,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: MusikaColors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
