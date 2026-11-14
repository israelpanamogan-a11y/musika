/// The notification centre behind the header bell.
///
/// Musika has no notification table: the "notifications" are the things the
/// dashboard already knows about - an invite waiting for an answer, an
/// application waiting on a decision, a gig that just changed. They are
/// derived from one call to GET /dashboard, so the bell and the panel can
/// never disagree with the numbers on the dashboard.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';

/// One thing that happened, and where it leads.
class MusikaNotification {
  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  /// True when the user still has to do something about it.
  final bool actionable;

  final DateTime? createdAt;

  const MusikaNotification({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
    this.actionable = false,
    this.createdAt,
  });
}

/// The signed-in user's dashboard, shared by the header bell and the panel.
///
/// One request serves both, so the badge count and the list always agree.
final dashboardProvider = FutureProvider<Dashboard?>((ref) async {
  final auth = ref.watch(authProvider).valueOrNull?.user;
  if (auth == null) return null;
  try {
    final res = await ref.watch(dioProvider).get('/dashboard');
    return Dashboard.fromJson(res.data as Map<String, dynamic>);
  } on DioException {
    return null;
  }
});

/// How many things are waiting on the signed-in user.
class Attention {
  final int pendingApplications;
  final int waitingInvites;
  final int applicantsWaiting;

  const Attention({
    this.pendingApplications = 0,
    this.waitingInvites = 0,
    this.applicantsWaiting = 0,
  });

  int get total => pendingApplications + waitingInvites + applicantsWaiting;
  bool get isEmpty => total == 0;
}

final attentionProvider = Provider<Attention?>((ref) {
  final d = ref.watch(dashboardProvider).valueOrNull;
  if (d == null) return null;
  return Attention(
    pendingApplications: d.get('applications_pending') ?? 0,
    waitingInvites: d.get('invites_waiting') ?? 0,
    applicantsWaiting: d.get('applicants_awaiting_decision') ?? 0,
  );
});

/// The list the panel shows.
final notificationsProvider = Provider<List<MusikaNotification>>((ref) {
  final d = ref.watch(dashboardProvider).valueOrNull;
  if (d == null) return const [];
  return buildNotifications(d);
});

/// Turn the dashboard's recent activity into a list of notifications.
///
/// Pure, so it can be tested without a server.
List<MusikaNotification> buildNotifications(Dashboard dashboard) {
  final out = <MusikaNotification>[];

  for (final raw in dashboard.recentActivity) {
    if (raw is! Map<String, dynamic>) continue;
    final type = (raw['type'] ?? '').toString();
    final status = (raw['status'] ?? '').toString();
    final title = (raw['title'] ?? '').toString();
    final id = (raw['id'] ?? '').toString();
    final created = DateTime.tryParse((raw['created_at'] ?? '').toString());

    switch (type) {
      case 'invite':
        out.add(MusikaNotification(
          icon: Icons.mail_outline_rounded,
          title: 'Invite from $title',
          subtitle: switch (status) {
            'sent' => 'Waiting for your answer',
            'accepted' => 'You accepted this invite',
            'declined' => 'You declined this invite',
            _ => 'Status: $status',
          },
          route: '/invites/mine',
          actionable: status == 'sent',
          createdAt: created,
        ));
      case 'application':
        out.add(MusikaNotification(
          icon: Icons.music_note_outlined,
          title: 'Application for $title',
          subtitle: switch (status) {
            'pending' => 'Waiting for the venue to decide',
            'accepted' => 'You got the gig',
            'rejected' => 'Another musician was chosen',
            'withdrawn' => 'You withdrew this application',
            _ => 'Status: $status',
          },
          route: '/applications/mine',
          actionable: status == 'pending',
          createdAt: created,
        ));
      case 'gig':
        out.add(MusikaNotification(
          icon: Icons.event_available_outlined,
          title: title,
          subtitle: switch (status) {
            'open' => 'Your gig is live and taking applications',
            'booked' => 'A musician was booked for this gig',
            'completed' => 'This gig is completed - leave a review',
            'cancelled' => 'This gig was cancelled',
            _ => 'Status: $status',
          },
          route: id.isEmpty ? '/gigs' : '/gigs/$id',
          actionable: status == 'completed',
          createdAt: created,
        ));
    }
  }

  return out;
}

/// "2h ago" - how long ago something happened.
String timeAgo(DateTime? when) {
  if (when == null) return '';
  final diff = DateTime.now().difference(when);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return formatDateShort(when.toIso8601String());
}

/// The panel that drops down when the bell is clicked.
class NotificationPanel extends StatelessWidget {
  final List<MusikaNotification> items;
  final int waiting;
  final String emptyMessage;
  final ValueChanged<MusikaNotification> onOpen;

  const NotificationPanel({
    super.key,
    required this.items,
    required this.waiting,
    required this.emptyMessage,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final actionable = items.where((n) => n.actionable).length;
    // The dashboard returns at most ten recent items, so the list is bounded
    // and needs no scrolling - which also keeps it out of the menu's
    // unbounded layout.
    final shown = items.take(8).toList();

    return SizedBox(
      width: 340,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                const Text(
                  'Notifications',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                if (items.isNotEmpty)
                  Text(
                    actionable > 0 ? '$actionable need you' : '${items.length} recent',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: MusikaColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
              child: Text(
                emptyMessage,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.5,
                  color: MusikaColors.muted,
                ),
              ),
            )
          else
            for (final n in shown)
              InkWell(
                onTap: () => onOpen(n),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: n.actionable
                              ? MusikaColors.accentSoft
                              : MusikaColors.panel,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          n.icon,
                          size: 15,
                          color: n.actionable ? MusikaColors.accent : MusikaColors.muted,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              n.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: n.actionable
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              timeAgo(n.createdAt).isEmpty
                                  ? n.subtitle
                                  : '${n.subtitle} · ${timeAgo(n.createdAt)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                height: 1.4,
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
        ],
      ),
    );
  }
}
