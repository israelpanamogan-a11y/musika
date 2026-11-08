import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/widgets/musika_widgets.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    if (user == null) return const LoadingView();
    return pagePadding(
      child: FutureBuilder<Dashboard>(
        future: ref.watch(dioProvider).get('/dashboard').then((r) => Dashboard.fromJson(r.data as Map<String, dynamic>)),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingView(label: 'Loading dashboard…');
          if (snap.hasError) return ErrorView(message: snap.error is DioException ? parseDioError(snap.error! as DioException).message : 'Couldn\'t load dashboard.', onRetry: () => (context as Element).markNeedsBuild());
          final d = snap.data!;
          final tiles = <Widget>[];
          if (user.role == 'musician') {
            tiles.addAll([
              _Stat(label: 'Pending applications', value: '${d.get("applications_pending") ?? 0}', icon: Icons.hourglass_empty, go: '/applications/mine'),
              _Stat(label: 'Accepted', value: '${d.get("applications_accepted") ?? 0}', icon: Icons.check_circle_outline, go: '/applications/mine'),
              _Stat(label: 'Rejected', value: '${d.get("applications_rejected") ?? 0}', icon: Icons.cancel_outlined, go: '/applications/mine'),
              _Stat(label: 'Upcoming booked gigs', value: '${d.get("upcoming_booked_gigs") ?? 0}', icon: Icons.event_available_outlined, go: '/applications/mine'),
              _Stat(label: 'Invites waiting', value: '${d.get("invites_waiting") ?? 0}', icon: Icons.mail_outline, go: '/invites/mine'),
              _Stat(label: 'Average rating', value: d.getD('average_rating') == null ? '—' : d.getD('average_rating')!.toStringAsFixed(1), icon: Icons.star_outline),
              _Stat(label: 'Reviews', value: '${d.get("review_count") ?? 0}', icon: Icons.rate_review_outlined, go: '/musicians/${user.id}'),
            ]);
          } else if (user.role == 'client') {
            tiles.addAll([
              _Stat(label: 'Open gigs', value: '${d.get("gigs_open") ?? 0}', icon: Icons.mic_outlined, go: '/gigs/new'),
              _Stat(label: 'Applicants awaiting decision', value: '${d.get("applicants_awaiting_decision") ?? 0}', icon: Icons.people_outline, go: '/gigs'),
              _Stat(label: 'Booked gigs', value: '${d.get("gigs_booked") ?? 0}', icon: Icons.check_circle_outline, go: '/gigs'),
              _Stat(label: 'Completed gigs', value: '${d.get("gigs_completed") ?? 0}', icon: Icons.flag_outlined, go: '/gigs'),
              _Stat(label: 'Total gigs', value: '${d.get("gigs_total") ?? 0}', icon: Icons.music_note_outlined, go: '/gigs'),
            ]);
          } else if (user.role == 'recruiter') {
            tiles.addAll([
              _Stat(label: 'Invites sent', value: '${d.get("invites_sent") ?? 0}', icon: Icons.send_outlined, go: '/invites/mine'),
              _Stat(label: 'Accepted', value: '${d.get("invites_accepted") ?? 0}', icon: Icons.check_circle_outline, go: '/invites/mine'),
              _Stat(label: 'Declined', value: '${d.get("invites_declined") ?? 0}', icon: Icons.cancel_outlined, go: '/invites/mine'),
              _Stat(label: 'Pending', value: '${d.get("invites_pending") ?? 0}', icon: Icons.hourglass_empty, go: '/invites/mine'),
              _Stat(label: 'My open gigs', value: '${d.get("gigs_open") ?? 0}', icon: Icons.mic_outlined, go: '/gigs/new'),
            ]);
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hello, ${user.name}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.02)),
            const SizedBox(height: 4),
            Text('Role: ${user.role} • ${user.location}', style: const TextStyle(color: Color(0xFF9BA5A0))),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tiles.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isPhone(context) ? 2 : 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 120,
              ),
              itemBuilder: (_, i) => tiles[i],
            ),
            const SizedBox(height: 20),
            const Text('Recent activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 10),
            if (d.recentActivity.isEmpty)
              const EmptyView(title: 'Nothing yet', hint: 'Your latest applications, gigs, and invites land here.')
            else
              ...d.recentActivity.map((a) => Card(child: ListTile(title: Text(a.toString(), style: const TextStyle(color: Color(0xFF9BA5A0), fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis)))),
            const SizedBox(height: 16),
            Wrap(spacing: 10, children: [
              ElevatedButton(onPressed: () => context.go('/gigs'), child: const Text('Browse gigs')),
              OutlinedButton(onPressed: () => context.go('/musicians'), child: const Text('Find musicians')),
            ]),
          ]);
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final String? go;
  const _Stat({required this.label, required this.value, required this.icon, this.go});
  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: go == null ? null : () => context.go(go!),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: const Color(0xFF35D97E)),
              const SizedBox(height: 8),
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
              Text(label, style: const TextStyle(color: Color(0xFF9BA5A0), fontSize: 12.5), maxLines: 2),
            ]),
          ),
        ),
      );
}
