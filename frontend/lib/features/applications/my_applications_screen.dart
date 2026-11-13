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
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class MyApplicationsScreen extends ConsumerStatefulWidget {
  const MyApplicationsScreen({super.key});
  @override
  ConsumerState<MyApplicationsScreen> createState() => _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends ConsumerState<MyApplicationsScreen> {
  Future<MusikaPage<GigApplication>>? _future;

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
        maxWidth: 1060,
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
            FutureBuilder<MusikaPage<GigApplication>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const LoadingView(label: 'Loading applications…');
                }
                if (snap.hasError) {
                  return ErrorView(
                    message: snap.error is DioException
                        ? parseDioError(snap.error! as DioException).message
                        : 'Couldn\'t load applications.',
                    onRetry: _reload,
                  );
                }
                final page = snap.data!;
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

                final counts = <String, int>{
                  'pending': 0,
                  'accepted': 0,
                  'rejected': 0,
                  'withdrawn': 0,
                };
                for (final a in page.items) {
                  counts[a.status] = (counts[a.status] ?? 0) + 1;
                }
                final visible = _filter == null
                    ? page.items
                    : page.items.where((a) => a.status == _filter).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- the filter pills ---------------------------------
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _FilterPill(
                          key: const Key('filter-all'),
                          label: 'All',
                          count: page.items.length,
                          selected: _filter == null,
                          onTap: () => setState(() => _filter = null),
                        ),
                        for (final status in const ['pending', 'accepted', 'rejected'])
                          _FilterPill(
                            key: Key('filter-$status'),
                            label: _label(status),
                            count: counts[status] ?? 0,
                            selected: _filter == status,
                            onTap: () => setState(() => _filter = status),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // --- the list ------------------------------------------
                    if (visible.isEmpty)
                      const EmptyView(
                        title: 'Nothing here',
                        hint: 'No applications with that status yet.',
                      )
                    else
                      for (final a in visible)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ApplicationCard(
                            application: a,
                            onWithdraw: () => _withdraw(a.id),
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
        'withdrawn' => 'Withdrawn',
        _ => status,
      };
}

/// A filter pill: the label, the count, and whether it is the active one.
class _FilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final border = selected ? MusikaColors.accent : MusikaColors.border;
    final ink = selected ? MusikaColors.accent : MusikaColors.text;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? const Color(0x1400E5A0) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                '$count',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? MusikaColors.accent : MusikaColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
      radius: 22,
      initials: titleInitials(title),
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
            fontSize: 15.5,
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
        ? OutlinedButton(
            key: Key('withdraw-${a.id}'),
            onPressed: onWithdraw,
            child: const Text('Withdraw'),
          )
        : OutlinedButton(
            onPressed: () => context.go('/gigs/${a.gigId}'),
            child: const Text('View gig'),
          );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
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
                  Row(
                    children: [
                      chip,
                      const SizedBox(width: 12),
                      action,
                    ],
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
