import 'package:flutter/material.dart';

import '../../../core/theme/musika_theme.dart';
import '../widgets/art_tile.dart';

/// The hero: oversized headline on the left, featured-artist card on the right.
class HomeHero extends StatelessWidget {
  final String headlineName;
  final String headlineRole;
  final String headlineLocation;
  final VoidCallback onExplore;
  final VoidCallback onJoin;
  const HomeHero({
    super.key,
    required this.headlineName,
    required this.headlineRole,
    required this.headlineLocation,
    required this.onExplore,
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth > 900;
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Eyebrow('Independent spirit. Endless possibilities.'),
            const SizedBox(height: 22),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Good music.\nGreat people.\n'),
                  TextSpan(
                    text: 'Find your mix.',
                    style: TextStyle(
                      color: MusikaColors.accent,
                      fontSize: wide ? 64 : 42,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -2.2,
                      height: 1.02,
                    ),
                  ),
                ],
              ),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: wide ? 64 : 42,
                fontWeight: FontWeight.w600,
                letterSpacing: -2.2,
                color: MusikaColors.text,
                height: 1.02,
              ),
            ),
            const SizedBox(height: 22),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Text(
                'Book the talent. Land the gig. Drop your next track.\nThe world sounds better when we make it together.',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15.5,
                  height: 1.6,
                  color: MusikaColors.muted,
                ),
              ),
            ),
            const SizedBox(height: 28),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ElevatedButton.icon(
                  onPressed: onExplore,
                  icon: const Icon(Icons.arrow_outward, size: 15),
                  label: const Text('Find a musician'),
                ),
                OutlinedButton.icon(
                  onPressed: onJoin,
                  icon: const Icon(Icons.arrow_outward, size: 15, color: MusikaColors.text),
                  label: const Text("I'm a musician"),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                const Text('★★★★★', style: TextStyle(fontSize: 13, color: MusikaColors.accent, letterSpacing: 2)),
                Text(
                  '12,000+ artists. One shared rhythm.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: MusikaColors.muted.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ],
        );

        final card = _FeaturedCard(
          name: headlineName,
          role: headlineRole,
          location: headlineLocation,
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 11, child: copy),
              const SizedBox(width: 56),
              Expanded(flex: 9, child: card),
            ],
          );
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [copy, const SizedBox(height: 34), card]);
      },
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final String name;
  final String role;
  final String location;
  const _FeaturedCard({required this.name, required this.role, required this.location});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            const AspectRatio(aspectRatio: 1.18, child: ArtTile(variant: 0)),
            Positioned(
              top: 18,
              left: 18,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: MusikaColors.accent, borderRadius: BorderRadius.circular(999)),
                child: const Text(
                  'MEET YOUR NEXT HEADLINER',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.9, color: MusikaColors.accentInk),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 44, 20, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0x00000000), Color(0xCC000000)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.8,
                              color: Colors.white,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$role • $location',
                            style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: Color(0xFFD5DCD8)),
                          ),
                        ],
                      ),
                    ),
                    const CircleAction(icon: Icons.play_arrow_rounded, size: 42),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
