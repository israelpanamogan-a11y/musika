import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/widgets/musika_widgets.dart';
import 'sections/gigs_band.dart';
import 'sections/hero_section.dart';
import 'sections/search_section.dart';
import 'sections/songs_band.dart';
import 'sections/talent_section.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _categories = <(String, String)>[
    ('Vocalists', 'Vocalist'),
    ('Guitarists', 'Guitar'),
    ('DJs', 'DJ'),
    ('Bands', 'Band'),
    ('Producers', 'Producer'),
    ('Session musicians', 'Session'),
  ];

  static const _pills = <String>['For you', 'Jazz & soul', 'Indie & alternative', 'Electronic', 'Pop & R&B'];

  int _pill = 0;

  Future<MusikaPage<Musician>>? _musicians;
  Future<MusikaPage<Gig>>? _gigs;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final dio = ref.read(dioProvider);
    setState(() {
      _musicians = dio.get('/musicians', queryParameters: {'limit': 8}).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Musician.fromJson),
          );
      _gigs = dio.get('/gigs', queryParameters: {'status': 'open', 'limit': 3, 'sort': 'date'}).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Gig.fromJson),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---------------- Hero ----------------
        Container(
          width: double.infinity,
          color: MusikaColors.bg,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Padding(
                padding: EdgeInsets.fromLTRB(28, width > 900 ? 64 : 40, 28, width > 900 ? 54 : 34),
                child: HomeHero(
                  headlineName: 'Luna Acoustic',
                  headlineRole: 'Vocalist & songwriter',
                  headlineLocation: 'Manila',
                  onExplore: () => context.go('/musicians'),
                  onJoin: () => context.go('/signup'),
                ),
              ),
            ),
          ),
        ),

        // ---------------- Search + categories ----------------
        Container(
          color: MusikaColors.bg,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: SoundSearchBar(onSearch: () => context.go('/musicians')),
              ),
            ),
          ),
        ),
        const SizedBox(height: 40),
        CategoryStrip(categories: _categories, onTap: (genre) => context.go('/musicians?genre=$genre')),

        // ---------------- Talent grid ----------------
        FutureBuilder<MusikaPage<Musician>>(
          future: _musicians,
          builder: (context, snap) {
            final artists = snap.data?.items ?? const <Musician>[];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHead(
                  eyebrow: 'The people behind the sound',
                  title: 'Serious talent. Real connection.',
                  linkLabel: 'Explore all musicians',
                  onLink: () => context.go('/musicians'),
                ),
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _pills.map((p) {
                      final active = _pill == _pills.indexOf(p);
                      return MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => setState(() => _pill = _pills.indexOf(p)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                            decoration: BoxDecoration(
                              color: active ? MusikaColors.accent : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: active ? MusikaColors.accent : MusikaColors.border),
                            ),
                            child: Text(
                              p,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                                color: active ? MusikaColors.accentInk : MusikaColors.muted,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 28),
                  child: Row(
                    children: [
                      const Spacer(),
                      Text(
                        'Available for your next gig thing',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          color: MusikaColors.muted.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                if (snap.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 28),
                    child: LoadingView(label: 'Loading musicians…'),
                  )
                else if (artists.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 28),
                    child: EmptyView(title: 'No musicians yet', hint: 'Be the first to join Musika.'),
                  )
                else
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
                            mainAxisSpacing: 30,
                            crossAxisSpacing: 22,
                            mainAxisExtent: 364,
                          ),
                          itemBuilder: (_, i) => MusicianCard(
                            musician: artists[i],
                            badge: artists[i].averageRating != null && artists[i].averageRating! >= 4.5
                                ? 'Top rated'
                                : (artists[i].available ? 'In demand' : 'New'),
                            onTap: () => context.go('/musicians/${artists[i].id}'),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 66),
              ],
            );
          },
        ),

        // ---------------- Gigs (light band) ----------------
        FutureBuilder<MusikaPage<Gig>>(
          future: _gigs,
          builder: (context, snap) {
            final gigs = snap.data?.items ?? const <Gig>[];
            return GigsBand(
              gigs: gigs,
              onBrowseAll: () => context.go('/gigs'),
            );
          },
        ),

        // ---------------- Songs ----------------
        FutureBuilder<MusikaPage<Musician>>(
          future: _musicians,
          builder: (context, snap) {
            final artists = snap.data?.items ?? const <Musician>[];
            if (artists.isEmpty) return const SizedBox.shrink();
            return SongsBand(
              artists: artists.take(4).toList(),
              onDiscoverAll: () => context.go('/musicians'),
            );
          },
        ),

        // ---------------- CTA ----------------
        JoinCtaBand(onJoin: () => context.go('/signup')),
      ],
    );
  }
}


