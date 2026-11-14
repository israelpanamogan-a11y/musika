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
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';

class InvitesScreen extends ConsumerStatefulWidget {
  const InvitesScreen({super.key});
  @override
  ConsumerState<InvitesScreen> createState() => _InvitesScreenState();
}

class _InvitesScreenState extends ConsumerState<InvitesScreen> {
  Future<MusikaPage<Invite>>? _future;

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
          FutureBuilder<MusikaPage<Invite>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const LoadingView(label: 'Loading invites…');
              }
              if (snap.hasError) {
                return ErrorView(
                  message: snap.error is DioException
                      ? parseDioError(snap.error! as DioException).message
                      : 'Couldn\'t load invites.',
                  onRetry: _reload,
                );
              }
              final page = snap.data!;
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

              final counts = <String, int>{
                'sent': 0,
                'accepted': 0,
                'declined': 0,
              };
              for (final i in page.items) {
                counts[i.status] = (counts[i.status] ?? 0) + 1;
              }
              final visible = _filter == null
                  ? page.items.where((i) => i.status == 'sent').toList()
                  : page.items.where((i) => i.status == _filter).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- the filter pills ------------------------------------
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _FilterPill(
                        key: const Key('filter-waiting'),
                        label: isMusician ? 'Waiting' : 'Sent',
                        count: counts['sent'] ?? 0,
                        selected: _filter == null,
                        onTap: () => setState(() => _filter = null),
                      ),
                      _FilterPill(
                        key: const Key('filter-accepted'),
                        label: 'Accepted',
                        count: counts['accepted'] ?? 0,
                        selected: _filter == 'accepted',
                        onTap: () => setState(() => _filter = 'accepted'),
                      ),
                      _FilterPill(
                        key: const Key('filter-declined'),
                        label: 'Declined',
                        count: counts['declined'] ?? 0,
                        selected: _filter == 'declined',
                        onTap: () => setState(() => _filter = 'declined'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // --- the list --------------------------------------------
                  if (visible.isEmpty)
                    const EmptyView(
                      title: 'Nothing here',
                      hint: 'No invites with that status yet.',
                    )
                  else
                    for (final invite in visible)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _InviteCard(
                          invite: invite,
                          isMusician: isMusician,
                          onAccept: () => _respond(invite.id, 'accept'),
                          onDecline: () => _respond(invite.id, 'decline'),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MusikaColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: waiting ? const Color(0x4D00E5A0) : MusikaColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UserAvatar(name: name, radius: 20, initials: initialsOf(name)),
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
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isMusician ? 'Invite for you' : 'You sent this invite',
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
