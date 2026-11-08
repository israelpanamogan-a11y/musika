import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/widgets/musika_widgets.dart';

class MyApplicationsScreen extends ConsumerStatefulWidget {
  const MyApplicationsScreen({super.key});
  @override
  ConsumerState<MyApplicationsScreen> createState() => _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends ConsumerState<MyApplicationsScreen> {
  Future<MusikaPage<GigApplication>>? _future;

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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Application withdrawn.')));
      _reload();
    } on DioException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
    }
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('My applications', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 4),
          const Text('Follow each application until a decision.', style: TextStyle(color: Color(0xFF9BA5A0))),
          const SizedBox(height: 14),
          FutureBuilder<MusikaPage<GigApplication>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) return const LoadingView(label: 'Loading applications…');
              if (snap.hasError) return ErrorView(message: snap.error is DioException ? parseDioError(snap.error! as DioException).message : 'Couldn\'t load applications.', onRetry: _reload);
              final page = snap.data!;
              if (page.items.isEmpty) return EmptyView(title: 'No applications yet', hint: 'Browse the gig board and apply.', action: ElevatedButton(onPressed: () => context.go('/gigs'), child: const Text('Browse gigs')));
              return Column(children: page.items.map((a) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(a.gigTitle ?? 'Gig', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      subtitle: Text(a.message, style: const TextStyle(color: Color(0xFF9BA5A0))),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        StatusChip(status: a.status),
                        if (a.status == 'pending') ...[
                          const SizedBox(width: 8),
                          OutlinedButton(onPressed: () => _withdraw(a.id), child: const Text('Withdraw')),
                        ],
                      ]),
                    ),
                  )).toList());
            },
          ),
        ]),
      );
}
