import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/widgets/musika_widgets.dart';

class InvitesScreen extends ConsumerStatefulWidget {
  const InvitesScreen({super.key});
  @override
  ConsumerState<InvitesScreen> createState() => _InvitesScreenState();
}

class _InvitesScreenState extends ConsumerState<InvitesScreen> {
  Future<MusikaPage<Invite>>? _future;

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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(action == 'accept' ? 'Invite accepted.' : 'Invite declined.')));
      _reload();
    } on DioException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(authProvider).valueOrNull?.user?.role;
    final isMusician = role == 'musician';
    return pagePadding(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Invites', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 4),
        Text(isMusician ? 'Invites sent to you. Accept or decline.' : 'Invites you sent. See who said yes.', style: const TextStyle(color: Color(0xFF9BA5A0))),
        const SizedBox(height: 14),
        FutureBuilder<MusikaPage<Invite>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const LoadingView(label: 'Loading invites…');
            if (snap.hasError) return ErrorView(message: snap.error is DioException ? parseDioError(snap.error! as DioException).message : 'Couldn\'t load invites.', onRetry: _reload);
            final page = snap.data!;
            if (page.items.isEmpty) return const EmptyView(title: 'No invites', hint: 'Invites you receive or send will appear here.');
            return Column(children: page.items.map((inv) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(isMusician ? (inv.recruiterName ?? 'Recruiter') : (inv.musicianName ?? 'Musician'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    subtitle: Text(inv.message, style: const TextStyle(color: Color(0xFF9BA5A0))),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      StatusChip(status: inv.status),
                      if (isMusician && inv.status == 'sent') ...[
                        const SizedBox(width: 8),
                        ElevatedButton(onPressed: () => _respond(inv.id, 'accept'), child: const Text('Accept')),
                        const SizedBox(width: 6),
                        OutlinedButton(onPressed: () => _respond(inv.id, 'decline'), child: const Text('Decline')),
                      ],
                    ]),
                  ),
                )).toList());
          },
        ),
      ]),
    );
  }
}
