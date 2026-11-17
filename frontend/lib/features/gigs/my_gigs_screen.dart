/// "My gigs" — the gigs a venue (or a recruiter) posted, and the tools to
/// manage them: see the applicants, accept or reject, mark complete, cancel,
/// or edit.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class MyGigsScreen extends ConsumerStatefulWidget {
  const MyGigsScreen({super.key});

  @override
  ConsumerState<MyGigsScreen> createState() => _MyGigsScreenState();
}

class _MyGigsScreenState extends ConsumerState<MyGigsScreen> {
  Future<MusikaPage<Gig>>? _future;

  /// Which status to show. Null means all of them.
  String? _filter;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = ref.read(dioProvider).get(
        '/gigs',
        queryParameters: {
          'mine': true,
          'limit': 50,
          if (_filter != null) 'status': _filter,
        },
      ).then((r) => pageFrom(r.data as Map<String, dynamic>, Gig.fromJson));
    });
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        maxWidth: 820,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHead(
              eyebrow: 'Your gigs',
              title: 'My gigs',
              subtitle: 'Every gig you posted, and everything waiting on it.',
              titleSize: 44,
              padding: EdgeInsets.only(bottom: 26),
            ),
            FutureBuilder<MusikaPage<Gig>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const LoadingView(label: 'Loading your gigs…');
                }
                if (snap.hasError) {
                  final e = snap.error;
                  return ErrorView(
                    message: e is DioException
                        ? parseDioError(e).message
                        : 'Couldn\'t load your gigs.',
                    onRetry: _reload,
                  );
                }
                final gigs = snap.data!.items;
                if (gigs.isEmpty) {
                  return EmptyView(
                    title: 'No gigs yet',
                    hint: 'Post a gig and musicians can apply to it.',
                    action: ElevatedButton(
                      onPressed: () => context.go('/gigs/new'),
                      child: const Text('Post a gig'),
                    ),
                  );
                }

                final counts = <String, int>{
                  'open': 0,
                  'booked': 0,
                  'completed': 0,
                  'cancelled': 0,
                };
                for (final g in gigs) {
                  counts[g.status] = (counts[g.status] ?? 0) + 1;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- the filter pills ---------------------------------
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilterPill(
                          key: const Key('filter-all'),
                          label: 'All',
                          count: gigs.length,
                          selected: _filter == null,
                          onTap: () {
                            setState(() => _filter = null);
                            _reload();
                          },
                        ),
                        for (final status in const ['open', 'booked', 'completed'])
                          FilterPill(
                            key: Key('filter-$status'),
                            label: status[0].toUpperCase() + status.substring(1),
                            count: counts[status] ?? 0,
                            selected: _filter == status,
                            onTap: () {
                              setState(() => _filter = status);
                              _reload();
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // --- the gigs ------------------------------------------
                    for (final g in gigs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _MyGigCard(gig: g),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      );
}

/// One gig of yours, with the actions you can take on it.
class _MyGigCard extends StatelessWidget {
  final Gig gig;
  const _MyGigCard({required this.gig});

  @override
  Widget build(BuildContext context) {
    final g = gig;
    final applicants = g.applicantCount == 1 ? 'applicant' : 'applicants';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MusikaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      g.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      [
                        if (g.genreNeeded.isNotEmpty) g.genreNeeded,
                        if (g.location.isNotEmpty) g.location,
                        if (g.date != null) formatDateShort(g.date),
                      ].join(' · '),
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
              const SizedBox(width: 12),
              StatusChip(status: g.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.people_outline, size: 15, color: MusikaColors.muted2),
              const SizedBox(width: 6),
              Text(
                '${g.applicantCount} $applicants',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: MusikaColors.muted,
                ),
              ),
              const Spacer(),
              Text(
                formatPeso(g.budget),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton(
                onPressed: () => context.go('/gigs/${g.id}'),
                child: const Text('Manage gig'),
              ),
              if (g.status == 'open')
                OutlinedButton(
                  onPressed: () => context.go('/gigs/${g.id}/edit'),
                  child: const Text('Edit'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
