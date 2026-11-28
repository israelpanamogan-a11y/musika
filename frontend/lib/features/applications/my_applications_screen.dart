/// Your applications: every gig you applied for, with its status and what
/// you can still do about it.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/animated_results.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class MyApplicationsScreen extends ConsumerStatefulWidget {
  const MyApplicationsScreen({super.key});
  @override
  ConsumerState<MyApplicationsScreen> createState() => _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends ConsumerState<MyApplicationsScreen> {
  Future<MusikaPage<GigApplication>>? _future;

  /// Last page, used to keep the filter counts stable while reloading.
  MusikaPage<GigApplication>? _lastPage;

  /// Which slice of the list to show. Null means "all".
  String? _filter;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = ref.read(dioProvider).get('/applications/mine', queryParameters: {'limit': 50}).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, GigApplication.fromJson),
          );
    });
  }

  Future<void> _withdraw(String id) async {
    try {
      await ref.read(dioProvider).post('/applications/$id/withdraw');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Application withdrawn.')),
        );
      }
      _reload();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(parseDioError(e).message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        maxWidth: 820,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHead(
              eyebrow: 'Your applications',
              title: 'My applications',
              subtitle: 'Follow each application until a decision.',
              titleSize: 44,
              padding: EdgeInsets.only(bottom: 26),
            ),
            Builder(
              builder: (context) {
                final items = _lastPage?.items ?? const <GigApplication>[];
                String bucket(GigApplication a) =>
                    a.gigStatus == 'completed' ? 'completed' : a.status;
                final counts = <String, int>{
                  'pending': 0,
                  'accepted': 0,
                  'rejected': 0,
                  'completed': 0,
                  'withdrawn': 0,
                };
                for (final a in items) {
                  counts[bucket(a)] = (counts[bucket(a)] ?? 0) + 1;
                }

                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilterPill(
                      key: const Key('filter-all'),
                      label: 'All',
                      count: items.length,
                      selected: _filter == null,
                      onTap: () => setState(() => _filter = null),
                    ),
                    for (final status in const [
                      'pending',
                      'accepted',
                      'rejected',
                      'completed',
                    ])
                      FilterPill(
                        key: Key('filter-$status'),
                        label: _label(status),
                        count: counts[status] ?? 0,
                        selected: _filter == status,
                        onTap: () => setState(() => _filter = status),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),
            AnimatedResults<MusikaPage<GigApplication>>(
              future: _future,
              resultsKey: 'applications|${_filter ?? 'all'}',
              loadingLabel: 'Loading applications…',
              isEmpty: (page) => page.items.isEmpty,
              onData: (page) => setState(() => _lastPage = page),
              errorBuilder: (context, error) => ErrorView(
                message: error is DioException
                    ? parseDioError(error).message
                    : 'Couldn\'t load applications.',
                onRetry: _reload,
              ),
              builder: (context, page) {
                if (page.items.isEmpty) {
                  return EmptyView(
                    title: 'No applications yet',
                    hint: 'Browse the gig board and apply.',
                    action: ElevatedButton(
                      onPressed: () => context.go('/gigs'),
                      child: const Text('Browse gigs'),
                    ),
                  );
                }

                // A finished gig is a different stage from an accepted
                // application: group it under "Completed" so the musician
                // can find the gigs they can now review.
                String bucket(GigApplication a) =>
                    a.gigStatus == 'completed' ? 'completed' : a.status;
                final visible = _filter == null
                    ? page.items
                    : page.items.where((a) => bucket(a) == _filter).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (visible.isEmpty)
                      const EmptyView(
                        title: 'Nothing here',
                        hint: 'No applications with that status yet.',
                      )
                    else
                      for (var i = 0; i < visible.length; i++)
                        StaggeredReveal(
                          index: i,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ApplicationCard(
                              application: visible[i],
                              onWithdraw: () => _withdraw(visible[i].id),
                            ),
                          ),
                        ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () => context.go('/gigs'),
                      child: const Text('Browse gigs'),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      );

  static String _label(String status) => switch (status) {
        'pending' => 'Pending',
        'accepted' => 'Accepted',
        'rejected' => 'Rejected',
        'completed' => 'Completed',
        'withdrawn' => 'Withdrawn',
        _ => status,
      };
}

/// One application: the gig, what you wrote, its status, and the action
/// you can still take.
class _ApplicationCard extends StatelessWidget {
  final GigApplication application;
  final VoidCallback onWithdraw;

  const _ApplicationCard({required this.application, required this.onWithdraw});

  @override
  Widget build(BuildContext context) {
    final a = application;
    final title = a.gigTitle ?? 'Gig';

    final avatar = UserAvatar(
      name: title,
      radius: 24,
      initials: initialsOf(title),
    );
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          a.message,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.5,
            color: MusikaColors.muted,
          ),
        ),
      ],
    );
    final chip = StatusChip(status: a.status);
    final action = a.status == 'pending'
        ? DangerButton(
            buttonKey: Key('withdraw-${a.id}'),
            onPressed: onWithdraw,
            label: 'Withdraw',
          )
        : Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // A finished gig is the one moment the musician can review the
              // client. Offer it here instead of making them hunt through
              // the gig detail page.
              if (a.gigStatus == 'completed')
                ElevatedButton(
                  key: Key('review-${a.id}'),
                  onPressed: () => context.go('/gigs/${a.gigId}/review'),
                  child: const Text('Review'),
                ),
              OutlinedButton(
                onPressed: () => context.go('/gigs/${a.gigId}'),
                child: const Text('View gig'),
              ),
            ],
          );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
        child: LayoutBuilder(
          builder: (context, c) {
            // On a phone the status and the action do not fit beside the
            // title, so they move onto their own line.
            if (c.maxWidth < 420) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      avatar,
                      const SizedBox(width: 16),
                      Expanded(child: heading),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [chip, action],
                  ),
                ],
              );
            }
            return Row(
              children: [
                avatar,
                const SizedBox(width: 16),
                Expanded(child: heading),
                const SizedBox(width: 12),
                chip,
                const SizedBox(width: 14),
                action,
              ],
            );
          },
        ),
      ),
    );
  }
}
