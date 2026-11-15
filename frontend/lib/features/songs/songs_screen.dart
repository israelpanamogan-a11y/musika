/// "Discover music" — the community track wall.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';
import 'song_card.dart';

/// The genres the pills narrow the list by.
///
/// Audio hosting is a later phase, so this shows artist cards with
/// placeholder artwork today; the section is wired so real tracks drop
/// straight in.
const _filters = <String, Set<String>?>{
  'All': null,
  'Indie / Folk': {'acoustic', 'folk', 'indie', 'guitar', 'vocalist', 'band', 'classical'},
  'Pop': {'pop', 'r&b'},
  'Electronic': {'edm', 'house', 'electronic', 'producer'},
  'Punk / Soul': {'punk', 'soul', 'hip-hop', 'beatbox'},
};

class SongsScreen extends ConsumerStatefulWidget {
  const SongsScreen({super.key});

  @override
  ConsumerState<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends ConsumerState<SongsScreen> {
  Future<MusikaPage<Musician>>? _artists;

  /// Which genre pill is active.
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _artists = ref.read(dioProvider).get('/musicians', queryParameters: {'limit': 12}).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Musician.fromJson),
          );
    });
  }

  /// The artists whose genres fall inside the chosen pill.
  List<Musician> _visible(List<Musician> artists) {
    final wanted = _filters[_filter];
    if (wanted == null) return artists;
    return artists
        .where((a) => a.genres.any((g) => wanted.contains(g.toLowerCase())))
        .toList();
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        maxWidth: 820,
        child: FutureBuilder<MusikaPage<Musician>>(
          future: _artists,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const LoadingView(label: 'Loading music…');
            }
            if (snap.hasError) {
              final e = snap.error;
              return ErrorView(
                message: e is DioException ? parseDioError(e).message : 'Couldn\'t load music. Please retry.',
                onRetry: _load,
              );
            }
            final artists = snap.data!.items;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PageHead(
                  eyebrow: 'Fresh from the community',
                  title: 'Discover music',
                  subtitle: 'Original tracks from independent artists on Musika. Your next favorite starts here.',
                  titleSize: 44,
                  padding: EdgeInsets.only(bottom: 26),
                ),

                // --- the genre pills -------------------------------------
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final label in _filters.keys)
                      FilterPill(
                        key: Key('filter-${label.toLowerCase().replaceAll(RegExp(r'[^a-z]+'), '-')}'),
                        label: label,
                        selected: _filter == label,
                        onTap: () => setState(() => _filter = label),
                      ),
                  ],
                ),
                const SizedBox(height: 22),

                // --- the tracks -------------------------------------------
                if (artists.isEmpty)
                  const EmptyView(
                    title: 'No tracks yet',
                    hint: 'Be the first to publish a song.',
                  )
                else
                  _SongGrid(artists: _visible(artists)),

                const SizedBox(height: 26),
                const ShareSoundBand(bordered: true),
              ],
            );
          },
        ),
      );
}

/// The grid of track cards.
class _SongGrid extends StatelessWidget {
  final List<Musician> artists;
  const _SongGrid({required this.artists});

  @override
  Widget build(BuildContext context) {
    if (artists.isEmpty) {
      return const EmptyView(
        title: 'Nothing here',
        hint: 'No artists in that genre yet.',
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth > 720 ? 4 : (c.maxWidth > 480 ? 2 : 1);
        // The artwork is square when there is room for four across, and a
        // fixed height otherwise, so the card never grows past its slot.
        final square = columns == 4;
        final double? artworkHeight = square ? null : (columns == 2 ? 220.0 : 240.0);
        // Card height = the artwork plus the text block and the padding.
        final extent = square ? 276.0 : artworkHeight! + 116;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: artists.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: extent,
          ),
          itemBuilder: (_, i) => SongCard(
            artist: artists[i],
            index: i,
            artworkHeight: artworkHeight,
          ),
        );
      },
    );
  }
}
