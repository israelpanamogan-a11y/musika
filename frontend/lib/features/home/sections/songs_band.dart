import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/models.dart';
import '../../../core/theme/musika_theme.dart';
import '../widgets/art_tile.dart';
import 'talent_section.dart';

/// "Fresh from the community" — song/track cards.
///
/// Audio hosting is a later phase, so these tiles use placeholder artwork
/// while keeping the real artist names and genres.
class SongsBand extends StatelessWidget {
  final List<Musician> artists;
  final VoidCallback onDiscoverAll;
  const SongsBand({super.key, required this.artists, required this.onDiscoverAll});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHead(
            eyebrow: 'Fresh from the community',
            title: 'Your next favorite starts here.',
            linkLabel: 'Discover all music',
            onLink: onDiscoverAll,
          ),
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: LayoutBuilder(
              builder: (context, c) {
                final columns = c.maxWidth > 1000 ? 4 : (c.maxWidth > 640 ? 2 : 1);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: artists.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 22,
                    crossAxisSpacing: 22,
                    mainAxisExtent: 294,
                  ),
                  itemBuilder: (_, i) => _SongCard(artist: artists[i], index: i),
                );
              },
            ),
          ),
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              decoration: BoxDecoration(
                color: MusikaColors.panel,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MusikaColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: MusikaColors.accentSoft, shape: BoxShape.circle),
                    child: const Icon(Icons.graphic_eq, size: 15, color: MusikaColors.accent),
                  ),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Text(
                      'Made something worth hearing? Share your original music with a community that gets it.',
                      style: TextStyle(fontFamily: 'Inter', fontSize: 13.5, color: MusikaColors.muted),
                    ),
                  ),
                  const SizedBox(width: 14),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => context.go('/signup'),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Publish a song', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: MusikaColors.accent, fontWeight: FontWeight.w600)),
                          SizedBox(width: 6),
                          ArrowOut(size: 13),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 64),
        ],
      );
}

class _SongCard extends StatelessWidget {
  final Musician artist;
  final int index;
  const _SongCard({required this.artist, required this.index});

  static const _genres = ['INDIE / FOLK', 'POP', 'ELECTRONIC', 'PUNK / SOUL'];
  static const _durations = ['3:42', '4:08', '5:16', '3:56'];
  static const _titles = ['After the rain', 'Soft focus', 'Out of orbit', 'Sunday kind of love'];

  @override
  Widget build(BuildContext context) {
    final genre = _genres[index % _genres.length];
    final title = _titles[index % _titles.length];
    final duration = _durations[index % _durations.length];

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.go('/musicians/${artist.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ArtTile(variant: index + 1, height: 208, width: double.infinity),
                Positioned(right: 12, bottom: 12, child: CircleAction(icon: Icons.play_arrow_rounded, size: 34)),
              ],
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Text(
                  genre,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.9, color: MusikaColors.accent),
                ),
                const Spacer(),
                Text(duration, style: const TextStyle(fontFamily: 'Inter', fontSize: 10.5, color: MusikaColors.muted2)),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: MusikaColors.text),
            ),
            Text(
              artist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bright green call-to-action band.
class JoinCtaBand extends StatelessWidget {
  final VoidCallback onJoin;
  const JoinCtaBand({super.key, required this.onJoin});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: MusikaColors.accent,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 60),
              child: LayoutBuilder(
                builder: (context, c) {
                  final copy = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FOR THE LOVE OF MAKING MUSIC',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.3,
                          color: Color(0xFF0B4A2C),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Find your people.\nMake some noise.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 46,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -1.6,
                          color: Color(0xFF00281A),
                          height: 1.08,
                        ),
                      ),
                    ],
                  );
                  final side = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(
                        width: 380,
                        child: Text(
                          'From your first collaboration to your next big break.\nThere\'s a place for you on Musika.',
                          style: TextStyle(fontFamily: 'Inter', fontSize: 15, height: 1.6, color: Color(0xFF0B3A24)),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: onJoin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MusikaColors.mintInk,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                        ),
                        icon: const Icon(Icons.arrow_outward, size: 15),
                        label: const Text('Join the community'),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Free to join. Built for independent artists.',
                        style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: Color(0xFF125C3A)),
                      ),
                    ],
                  );

                  if (c.maxWidth > 860) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 5, child: copy),
                        const SizedBox(width: 40),
                        Expanded(flex: 4, child: side),
                      ],
                    );
                  }
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [copy, const SizedBox(height: 26), side]);
                },
              ),
            ),
          ),
        ),
      );
}

