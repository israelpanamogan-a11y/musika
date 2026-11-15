import 'package:flutter/material.dart';

import '../../../core/api/models.dart';
import '../../../core/theme/musika_theme.dart';
import '../../songs/song_card.dart';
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
                    mainAxisExtent: 324,
                  ),
                  itemBuilder: (_, i) => SongCard(
                    artist: artists[i],
                    index: i,
                    showDuration: true,
                    artworkHeight: 208,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 30),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 28),
            child: ShareSoundBand(),
          ),
          const SizedBox(height: 64),
        ],
      );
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

