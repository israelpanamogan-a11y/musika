/// Invites: the ones sent to you, and the ones you sent.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/animated_results.dart';
import '../../core/widgets/decorations.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class InvitesScreen extends ConsumerStatefulWidget {
  const InvitesScreen({super.key});
  @override
  ConsumerState<InvitesScreen> createState() => _InvitesScreenState();
}

class _InvitesScreenState extends ConsumerState<InvitesScreen> {
  Future<MusikaPage<Invite>>? _future;

  /// Last page, used to keep the filter counts stable while reloading.
  MusikaPage<Invite>? _lastPage;

  /// Which slice of the list to show. Null means "waiting" - the ones that
  /// still need an answer.
  String? _filter;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = ref.read(dioProvider).get('/invites/mine', queryParameters: {'limit': 50}).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Invite.fromJson),
          );
    });
  }

  Future<void> _respond(String id, String action) async {
    try {
      await ref.read(dioProvider).post('/invites/$id/$action');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(action == 'accept' ? 'Invite accepted.' : 'Invite declined.'),
          ),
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
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).valueOrNull?.user?.role;
    final isMusician = role == 'musician';

    return pagePadding(
      maxWidth: 820,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHead(
            eyebrow: 'Your invites',
            title: 'Invites',
            subtitle: isMusician
                ? 'Invites sent to you. Accept or decline.'
                : 'Invites you sent. See who said yes.',
            titleSize: 44,
            padding: const EdgeInsets.only(bottom: 26),
          ),
          Builder(
            builder: (context) {
              final items = _lastPage?.items ?? const <Invite>[];
              final counts = <String, int>{
                'sent': 0,
                'accepted': 0,
                'declined': 0,
              };
              for (final i in items) {
                counts[i.status] = (counts[i.status] ?? 0) + 1;
              }

              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilterPill(
                    key: const Key('filter-waiting'),
                    label: isMusician ? 'Waiting' : 'Sent',
                    count: counts['sent'] ?? 0,
                    selected: _filter == null,
                    onTap: () => setState(() => _filter = null),
                  ),
                  FilterPill(
                    key: const Key('filter-accepted'),
                    label: 'Accepted',
                    count: counts['accepted'] ?? 0,
                    selected: _filter == 'accepted',
                    onTap: () => setState(() => _filter = 'accepted'),
                  ),
                  FilterPill(
                    key: const Key('filter-declined'),
                    label: 'Declined',
                    count: counts['declined'] ?? 0,
                    selected: _filter == 'declined',
                    onTap: () => setState(() => _filter = 'declined'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          AnimatedResults<MusikaPage<Invite>>(
            future: _future,
            resultsKey: 'invites|${_filter ?? 'waiting'}|$isMusician',
            loadingLabel: 'Loading invites…',
            isEmpty: (page) => page.items.isEmpty,
            onData: (page) => setState(() => _lastPage = page),
            errorBuilder: (context, error) => ErrorView(
              message: error is DioException
                  ? parseDioError(error).message
                  : 'Couldn\'t load invites.',
              onRetry: _reload,
            ),
            builder: (context, page) {
              if (page.items.isEmpty) {
                return EmptyView(
                  title: 'No invites',
                  hint: isMusician
                      ? 'When a recruiter invites you, it will show up here.'
                      : 'Invites you send will appear here.',
                  action: ElevatedButton(
                    onPressed: () => context.go('/musicians'),
                    child: const Text('Find musicians'),
                  ),
                );
              }

              final visible = _filter == null
                  ? page.items.where((i) => i.status == 'sent').toList()
                  : page.items.where((i) => i.status == _filter).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (visible.isEmpty)
                    const EmptyView(
                      title: 'Nothing here',
                      hint: 'No invites with that status yet.',
                    )
                  else
                    for (var i = 0; i < visible.length; i++)
                      StaggeredReveal(
                        index: i,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _InviteCard(
                            invite: visible[i],
                            isMusician: isMusician,
                            onAccept: () => _respond(visible[i].id, 'accept'),
                            onDecline: () =>
                                _respond(visible[i].id, 'decline'),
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
}

/// One invite: who it is from, the message, its status, and the answer you
/// can still give.
class _InviteCard extends StatelessWidget {
  final Invite invite;
  final bool isMusician;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _InviteCard({
    required this.invite,
    required this.isMusician,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final waiting = invite.status == 'sent';
    final name = isMusician
        ? (invite.recruiterName ?? 'Recruiter')
        : (invite.musicianName ?? 'Musician');

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: waiting ? const Color(0x4D00E5A0) : MusikaColors.border,
        ),
        boxShadow: waiting ? accentGlow(opacity: 0.12, blur: 28) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UserAvatar(name: name, radius: 24, initials: initialsOf(name)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isMusician ? 'Recruiter / Label' : 'Musician',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: MusikaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              StatusChip(status: invite.status),
            ],
          ),
          const SizedBox(height: 16),

          // --- the message ---------------------------------------------
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: MusikaColors.bgSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MusikaColors.border),
            ),
            child: Text(
              invite.message,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                height: 1.5,
                color: MusikaColors.text,
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (isMusician && waiting)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton(
                  key: Key('accept-${invite.id}'),
                  onPressed: onAccept,
                  child: const Text('Accept'),
                ),
                OutlinedButton(
                  key: Key('decline-${invite.id}'),
                  onPressed: onDecline,
                  child: const Text('Decline'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
