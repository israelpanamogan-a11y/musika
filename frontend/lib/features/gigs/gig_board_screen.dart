import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';

class GigBoardScreen extends ConsumerStatefulWidget {
  const GigBoardScreen({super.key});

  @override
  ConsumerState<GigBoardScreen> createState() => _GigBoardScreenState();
}

class _GigBoardScreenState extends ConsumerState<GigBoardScreen> {
  final _q = TextEditingController();
  final _location = TextEditingController();
  String _genre = '';
  bool _openOnly = false;
  String _sort = 'date';
  int _offset = 0;
  static const _limit = 12;
  Future<MusikaPage<Gig>>? _future;

  static const _genres = [
    '',
    'Acoustic',
    'Band',
    'DJ',
    'EDM',
    'Hip-hop',
    'Jazz',
    'Pop',
    'Producer',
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
    final params = <String, dynamic>{'limit': _limit, 'offset': _offset, 'sort': _sort};
    if (_q.text.trim().isNotEmpty) params['q'] = _q.text.trim();
    if (_genre.isNotEmpty) params['genre'] = _genre;
    if (_location.text.trim().isNotEmpty) params['location'] = _location.text.trim();
    if (_openOnly) params['status'] = 'open';
    setState(() {
      _future = dio.get('/gigs', queryParameters: params).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Gig.fromJson),
          );
    });
  }

  void _clearFilters() {
    _q.clear();
    _location.clear();
    setState(() {
      _genre = '';
      _openOnly = false;
    });
    _offset = 0;
    _reload();
  }

  /// Toggle between the full board and only gigs that can still be applied
  /// to. The filter is sent to the server, not applied to the current page.
  void _showOpenOnly() {
    _q.clear();
    _location.clear();
    _genre = '';
    _offset = 0;
    setState(() => _openOnly = !_openOnly);
    _reload();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_openOnly
            ? 'Showing gigs that are still open.'
            : 'Showing all gigs.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return pagePadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- Page head -----------------------------------------------------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow('Live opportunities'),
                    SizedBox(height: 12),
                    Text(
                      'Find your next stage.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 40,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -1.3,
                        color: MusikaColors.text,
                        height: 1.08,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Discover paid gigs, connect with venues, and make your next move.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14.5,
                        color: MusikaColors.muted,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton(
                onPressed: _showOpenOnly,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                  textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                child: Text(_openOnly ? 'All gigs' : 'All open gigs'),
              ),
            ],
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth > 780;
                    final search = _LabelledField(
                      label: 'Search opportunities',
                      child: TextField(
                        controller: _q,
                        onSubmitted: (_) {
                          _offset = 0;
                          _reload();
                        },
                        decoration: const InputDecoration(
                          hintText: 'Try "acoustic" or "vocalist"',
                          prefixIcon: Icon(Icons.search, size: 17, color: MusikaColors.muted2),
                        ),
                      ),
                    );
                    final location = _LabelledField(
                      label: 'Location',
                      child: TextField(
                        controller: _location,
                        onSubmitted: (_) {
                          _offset = 0;
                          _reload();
                        },
                        decoration: const InputDecoration(
                          hintText: 'City or area',
                          prefixIcon: Icon(Icons.place_outlined, size: 17, color: MusikaColors.muted2),
                        ),
                      ),
                    );
                    final genre = _LabelledField(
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
                const SizedBox(height: 16),
                Text(
                  'Search opportunities by any type. Find the right sound, in the right place.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: MusikaColors.muted.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // ---- Results --------------------------------------------------------
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Text(
                  'Explore opportunities',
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
                width: 200,
                child: FilterDropdown<String>(
                  value: _sort,
                  items: const [
                    DropdownMenuItem(value: 'date', child: Text('Upcoming gigs')),
                    DropdownMenuItem(value: 'budget', child: Text('Highest budget')),
                    DropdownMenuItem(value: 'newest', child: Text('Newest first')),
                  ],
                  onChanged: (v) {
                    setState(() => _sort = v ?? 'date');
                    _offset = 0;
                    _reload();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          FutureBuilder<MusikaPage<Gig>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const LoadingView(label: 'Loading gigs…');
              }
              if (snap.hasError) {
                final e = snap.error;
                return ErrorView(
                  message: e is DioException ? parseDioError(e).message : 'Couldn\'t load gigs. Please retry.',
                  onRetry: _reload,
                );
              }
              final page = snap.data!;
              if (page.items.isEmpty) {
                return EmptyView(
                  title: 'No gigs found',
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
                        itemBuilder: (_, i) => _OpportunityCard(gig: page.items[i]),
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
                      unit: 'gigs',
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.music_note_outlined, size: 15, color: MusikaColors.accent),
                        const SizedBox(width: 8),
                        Text(
                          'Your next pivot gig could be right here.',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            color: MusikaColors.muted.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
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
}

/// A field with its label sitting ABOVE the input.
class _LabelledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _LabelledField({required this.label, required this.child});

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

/// The opportunity card from the reference design.
class _OpportunityCard extends StatelessWidget {
  final Gig gig;
  const _OpportunityCard({required this.gig});

  @override
  Widget build(BuildContext context) {
    final g = gig;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.go('/gigs/${g.id}'),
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
                  UserAvatar(
                    photoUrl: g.clientPhotoUrl,
                    name: g.clientName ?? 'Venue',
                    radius: 17,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      g.clientName ?? 'Venue',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: MusikaColors.muted,
                      ),
                    ),
                  ),
                  StatusChip(status: g.status),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                g.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: MusikaColors.text,
                ),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _Meta(icon: Icons.place_outlined, text: g.location.isEmpty ? 'Metro Manila' : g.location),
                  _Meta(icon: Icons.calendar_today_outlined, text: formatDateShort(g.date)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                g.description.isEmpty ? 'No description provided.' : g.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.5,
                  color: MusikaColors.muted,
                ),
              ),
              const SizedBox(height: 12),
              if (g.genreNeeded.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: MusikaColors.bgSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: MusikaColors.border),
                  ),
                  child: Text(
                    g.genreNeeded,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: MusikaColors.muted,
                    ),
                  ),
                ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: formatPeso(g.budget),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: MusikaColors.text,
                          ),
                        ),
                        const TextSpan(
                          text: ' / gig',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            color: MusikaColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${g.applicantCount} applicant${g.applicantCount == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: MusikaColors.muted2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Meta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: MusikaColors.muted2),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.muted),
          ),
        ],
      );
}
