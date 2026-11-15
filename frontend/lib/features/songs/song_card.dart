/// The song card and the "share your sound" band.
///
/// Both the homepage's music strip and the "Discover music" page use them, so
/// the two always look the same.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../home/widgets/art_tile.dart';

/// One track: the artwork, a play button, the genre, the title and the artist.
class SongCard extends StatelessWidget {
  final Musician artist;
  final int index;

  /// Show the track length next to the genre.
  final bool showDuration;

  /// Height of the artwork. Null makes it a square (the width it is given).
  final double? artworkHeight;

  const SongCard({
    super.key,
    required this.artist,
    required this.index,
    this.showDuration = false,
    this.artworkHeight,
  });

  static const _genres = ['INDIE / FOLK', 'POP', 'ELECTRONIC', 'PUNK / SOUL'];
  static const _durations = ['3:42', '4:08', '5:16', '3:56'];
  static const _titles = [
    'After the rain',
    'Soft focus',
    'Out of orbit',
    'Sunday kind of love',
  ];

  /// The artwork, with the play button over its bottom corner.
  Widget _artwork() {
    final stack = Stack(
      children: [
        Positioned.fill(
          child: ArtTile(
            variant: index + 1,
            radius: BorderRadius.circular(12),
          ),
        ),
        Positioned(
          right: 10,
          bottom: 10,
          child: Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: MusikaColors.accent,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              size: 20,
              color: MusikaColors.accentInk,
            ),
          ),
        ),
      ],
    );

    final height = artworkHeight;
    return height == null
        ? AspectRatio(aspectRatio: 1, child: stack)
        : SizedBox(height: height, child: stack);
  }

  @override
  Widget build(BuildContext context) {
    final genre = _genres[index % _genres.length];
    final title = _titles[index % _titles.length];
    final duration = _durations[index % _durations.length];

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.go('/musicians/${artist.id}'),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: MusikaColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MusikaColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- the artwork ---------------------------------------------
              _artwork(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      genre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: MusikaColors.accent,
                      ),
                    ),
                  ),
                  if (showDuration) ...[
                    const Spacer(),
                    Text(
                      duration,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        color: MusikaColors.muted2,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: MusikaColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: MusikaColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Share your sound" — the band that asks artists to publish.
class ShareSoundBand extends StatelessWidget {
  final VoidCallback? onPublish;
  final bool bordered;

  const ShareSoundBand({super.key, this.onPublish, this.bordered = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: bordered ? const Color(0x4D00E5A0) : MusikaColors.border,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: MusikaColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Text(
                    'SHARE YOUR SOUND',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: MusikaColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Made something worth hearing? Share your original music with a community that gets it.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                  color: MusikaColors.text,
                ),
              ),
            ],
          );

          final button = ElevatedButton(
            onPressed: onPublish ?? () => context.go('/signup'),
            child: const Text('Publish a song'),
          );

          if (c.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [copy, const SizedBox(height: 16), button],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: copy),
              const SizedBox(width: 18),
              button,
            ],
          );
        },
      ),
    );
  }
}
