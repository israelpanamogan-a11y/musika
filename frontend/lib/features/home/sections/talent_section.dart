import 'package:flutter/material.dart';

import '../../../core/api/models.dart';
import '../../../core/theme/musika_theme.dart';
import '../../../core/utils/format.dart';
import '../widgets/art_tile.dart';

/// Section shell used by the dark bands: eyebrow + headline + optional link.
class SectionHead extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? linkLabel;
  final VoidCallback? onLink;
  final Color titleColor;
  final Color eyebrowColor;
  final EdgeInsets padding;

  const SectionHead({
    super.key,
    required this.eyebrow,
    required this.title,
    this.linkLabel,
    this.onLink,
    this.titleColor = MusikaColors.text,
    this.eyebrowColor = MusikaColors.accent,
    this.padding = const EdgeInsets.fromLTRB(28, 64, 28, 0),
  });

  @override
  Widget build(BuildContext context) {
    final link = linkLabel == null
        ? null
        : MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onLink,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    linkLabel!,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: eyebrowColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 6),
                  ArrowOut(color: eyebrowColor, size: 13),
                ],
              ),
            ),
          );

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(eyebrow, color: eyebrowColor),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 38,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1.2,
                    color: titleColor,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          if (link != null) ...[const SizedBox(width: 20), link],
        ],
      ),
    );
  }
}

/// A musician card, matching the reference: art, badge, name, role, rating, rate.
class MusicianCard extends StatelessWidget {
  final Musician musician;
  final String badge;
  final VoidCallback onTap;
  const MusicianCard({super.key, required this.musician, required this.badge, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final m = musician;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ArtTile(
                  variant: m.name.length,
                  height: 212,
                  width: double.infinity,
                  label: m.name.isNotEmpty ? m.name[0] : '?',
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: MusikaColors.text,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      badge.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        color: MusikaColors.bg,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: CircleAction(icon: Icons.play_arrow_rounded, size: 34),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Flexible(
                  child: Text(
                    m.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16.5,
                      fontWeight: FontWeight.w600,
                      color: MusikaColors.text,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.verified, size: 14, color: MusikaColors.accent),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              m.genres.isEmpty ? m.location : m.genres.take(2).join(' • '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.muted),
            ),
            Text(
              m.location,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.muted),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.star, size: 13, color: m.averageRating == null ? MusikaColors.muted2 : MusikaColors.accent),
                const SizedBox(width: 5),
                Text(
                  m.averageRating == null ? 'New' : '${m.averageRating!.toStringAsFixed(1)} (${m.reviewCount})',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: MusikaColors.muted),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'From ${formatPeso(m.rateMin)} / gig',
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.text, fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                const ArrowOut(size: 13),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
