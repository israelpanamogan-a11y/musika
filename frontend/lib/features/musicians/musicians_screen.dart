import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';

class MusiciansScreen extends ConsumerStatefulWidget {
  const MusiciansScreen({super.key});

  @override
  ConsumerState<MusiciansScreen> createState() => _MusiciansScreenState();
}

class _MusiciansScreenState extends ConsumerState<MusiciansScreen> {
  final _q = TextEditingController();
  final _location = TextEditingController();
  String _genre = '';
  String _sort = 'name';
  int _offset = 0;
  static const _limit = 12;
  Future<MusikaPage<Musician>>? _future;

  static const _genres = [
    '',
    'Acoustic',
    'Band',
    'Beatbox',
    'Classical',
    'DJ',
    'EDM',
    'Hip-hop',
    'House',
    'Pop',
    'Producer',
    'R&B',
    'Vocalist',
  ];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _q.dispose();
    _location.dispose();
    super.dispose();
  }

  void _reload() {
    final dio = ref.read(dioProvider);
    final params = <String, dynamic>{'limit': _limit, 'offset': _offset};
    if (_q.text.trim().isNotEmpty) params['q'] = _q.text.trim();
    if (_genre.isNotEmpty) params['genre'] = _genre;
    if (_location.text.trim().isNotEmpty) params['location'] = _location.text.trim();
    setState(() {
      _future = dio.get('/musicians', queryParameters: params).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Musician.fromJson),
          );
    });
  }

  void _clearFilters() {
    _q.clear();
    _location.clear();
    setState(() => _genre = '');
    _offset = 0;
    _reload();
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---- Page head -----------------------------------------------------
            const Eyebrow('The people behind the sound'),
            const SizedBox(height: 12),
            const Text(
              'Find your kind of sound.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 40,
                fontWeight: FontWeight.w600,
                letterSpacing: -1.3,
                color: MusikaColors.text,
                height: 1.08,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Discover independent musicians across the Philippines. Meet someone great together.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14.5,
                height: 1.5,
                color: MusikaColors.muted,
              ),
            ),
            const SizedBox(height: 26),

            // ---- Filter panel ---------------------------------------------------
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: MusikaColors.panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MusikaColors.border),
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth > 780;
                  final search = _Field(
                    label: 'Musician',
                    child: TextField(
                      controller: _q,
                      onSubmitted: (_) {
                        _offset = 0;
                        _reload();
                      },
                      decoration: const InputDecoration(
                        hintText: 'Search by name or...',
                        prefixIcon: Icon(Icons.search, size: 17, color: MusikaColors.muted2),
                      ),
                    ),
                  );
                  final location = _Field(
                    label: 'Location',
                    child: TextField(
                      controller: _location,
                      onSubmitted: (_) {
                        _offset = 0;
                        _reload();
                      },
                      decoration: const InputDecoration(
                        hintText: 'Any city',
                        prefixIcon: Icon(Icons.place_outlined, size: 17, color: MusikaColors.muted2),
                      ),
                    ),
                  );
                  final genre = _Field(
                    label: 'Genre',
                    child: FilterDropdown<String>(
                      value: _genre,
                      items: _genres
                          .map((g) => DropdownMenuItem(value: g, child: Text(g.isEmpty ? 'Any genre' : g)))
                          .toList(),
                      onChanged: (v) {
                        setState(() => _genre = v ?? '');
                        _offset = 0;
                        _reload();
                      },
                    ),
                  );
                  final clear = Padding(
                    padding: const EdgeInsets.only(top: 26),
                    child: ElevatedButton(
                      onPressed: _clearFilters,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MusikaColors.accent,
                        foregroundColor: MusikaColors.accentInk,
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                        textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('Clear filters'),
                    ),
                  );

                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: search),
                        const SizedBox(width: 14),
                        Expanded(flex: 2, child: location),
                        const SizedBox(width: 14),
                        Expanded(flex: 2, child: genre),
                        const SizedBox(width: 14),
                        clear,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      search,
                      const SizedBox(height: 14),
                      location,
                      const SizedBox(height: 14),
                      genre,
                      const SizedBox(height: 14),
                      clear,
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 28),

            // ---- Results --------------------------------------------------------
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Text(
                    'Explore musicians',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: MusikaColors.text,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: FilterDropdown<String>(
                    value: _sort,
                    items: const [
                      DropdownMenuItem(value: 'name', child: Text('A–Z · Philippines')),
                      DropdownMenuItem(value: 'rate', child: Text('Lowest rate first')),
                      DropdownMenuItem(value: 'rating', child: Text('Top rated first')),
                    ],
                    onChanged: (v) {
                      setState(() => _sort = v ?? 'name');
                      _offset = 0;
                      _reload();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            FutureBuilder<MusikaPage<Musician>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const LoadingView(label: 'Loading musicians…');
                }
                if (snap.hasError) {
                  final e = snap.error;
                  return ErrorView(
                    message: e is DioException ? parseDioError(e).message : 'Couldn\'t load musicians. Please retry.',
                    onRetry: _reload,
                  );
                }
                final page = snap.data!;
                if (page.items.isEmpty) {
                  return EmptyView(
                    title: 'No musicians found',
                    hint: 'Try widening your search or clearing the filters.',
                    action: TextButton(onPressed: _clearFilters, child: const Text('Clear filters')),
                  );
                }
                return Column(
                  children: [
                    LayoutBuilder(
                      builder: (context, c) {
                        final columns = c.maxWidth > 820 ? 2 : 1;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: page.items.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            mainAxisExtent: 236,
                          ),
                          itemBuilder: (_, i) => _ArtistCard(musician: page.items[i]),
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.only(right: 28),
                      child: Pagination(
                        offset: _offset,
                        limit: _limit,
                        total: page.total,
                        unit: 'artists',
                        onPrevious: () {
                          setState(() => _offset = (_offset - _limit).clamp(0, page.total));
                          _reload();
                        },
                        onNext: () {
                          setState(() => _offset += _limit);
                          _reload();
                        },
                      ),
                    ),
                    const SizedBox(height: 26),
                    Center(
                      child: Text(
                        'You\'re all caught up. Your next collaboration starts here.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          color: MusikaColors.muted.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      );
}

/// A field with its label sitting ABOVE the input.
class _Field extends StatelessWidget {
  final String label;
  final Widget child;
  const _Field({required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 7),
          child,
        ],
      );
}

/// The artist card from the reference design.
class _ArtistCard extends StatelessWidget {
  final Musician musician;
  const _ArtistCard({required this.musician});

  @override
  Widget build(BuildContext context) {
    final m = musician;
    final initials = m.name.isEmpty
        ? '?'
        : m.name
            .trim()
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .take(2)
            .map((w) => w[0].toUpperCase())
            .join();

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.go('/musicians/${m.id}'),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: MusikaColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MusikaColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: MusikaColors.accentSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: MusikaColors.border),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: MusikaColors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            m.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.3,
                              color: MusikaColors.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified, size: 13, color: MusikaColors.accent),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                m.location.isEmpty && m.genres.isEmpty
                    ? 'Musician'
                    : [if (m.location.isNotEmpty) m.location, if (m.genres.isNotEmpty) m.genres.take(3).join(' · ')].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: MusikaColors.muted2),
              ),
              const SizedBox(height: 10),
              Text(
                m.bio.isEmpty ? 'Independent musician on Musika.' : m.bio,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.5,
                  color: MusikaColors.muted,
                ),
              ),
              const SizedBox(height: 10),
              // Always one status line, so the prices line up across the row.
              Text(
                m.available ? 'Available for gigs' : 'Currently booked',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: m.available ? MusikaColors.accent : MusikaColors.muted2,
                ),
              ),
              const Spacer(),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: formatPeso(m.rateMin),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: MusikaColors.text,
                      ),
                    ),
                    const TextSpan(
                      text: ' / hr',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: MusikaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
