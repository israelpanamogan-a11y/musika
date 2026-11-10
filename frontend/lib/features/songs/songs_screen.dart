import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';
import '../home/sections/songs_band.dart';

/// "Discover music" — the community track wall.
///
/// Audio hosting is a later phase, so this shows artist cards with placeholder
/// artwork today; the section is wired so real tracks drop straight in.
class SongsScreen extends ConsumerStatefulWidget {
  const SongsScreen({super.key});

  @override
  ConsumerState<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends ConsumerState<SongsScreen> {
  Future<MusikaPage<Musician>>? _artists;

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

  @override
  Widget build(BuildContext context) => pagePadding(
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
            if (artists.isEmpty) {
              return const EmptyView(title: 'No tracks yet', hint: 'Be the first to publish a song.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PageHead(
                  eyebrow: 'Fresh from the community',
                  title: 'Discover music',
                  subtitle: 'Original tracks from independent artists on Musika.',
                ),
                SongsBand(artists: artists, onDiscoverAll: () {}),
              ],
            );
          },
        ),
      );
}
