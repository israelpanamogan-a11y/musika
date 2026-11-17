import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';

class GigDetailScreen extends ConsumerStatefulWidget {
  final String gigId;
  const GigDetailScreen({super.key, required this.gigId});
  @override
  ConsumerState<GigDetailScreen> createState() => _GigDetailScreenState();
}

class _GigDetailScreenState extends ConsumerState<GigDetailScreen> {
  final _msg = TextEditingController();
  final _demo = TextEditingController();
  bool _applying = false;
  String? _applyMsg;
  bool _applyOk = false;
  Future<Gig>? _gigFuture;
  Future<List<GigApplication>>? _appsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _msg.dispose();
    _demo.dispose();
    super.dispose();
  }

  void _load() {
    final dio = ref.read(dioProvider);
    setState(() {
      _gigFuture = dio.get('/gigs/${widget.gigId}').then((r) => Gig.fromJson(r.data as Map<String, dynamic>));
      _appsFuture = null;
    });
  }

  void _loadApps() {
    final dio = ref.read(dioProvider);
    setState(() {
      _appsFuture = dio.get('/gigs/${widget.gigId}/applications', queryParameters: {'limit': 50}).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, GigApplication.fromJson).items,
          );
    });
  }

  Future<void> _apply() async {
    setState(() {
      _applying = true;
      _applyMsg = null;
    });
    try {
      await ref.read(dioProvider).post('/gigs/${widget.gigId}/applications', data: {
        'message': _msg.text.trim(),
        'demo_link': _demo.text.trim().isEmpty ? null : _demo.text.trim(),
      });
      setState(() {
        _applyOk = true;
        _applyMsg = 'Application sent — see "My applications" for status.';
      });
      _load();
    } on DioException catch (e) {
      setState(() {
        _applyOk = false;
        _applyMsg = parseDioError(e).message;
      });
    } finally {
      if (mounted) {
        setState(() => _applying = false);
      }
    }
  }

  Future<void> _act(String action, String appId) async {
    final dio = ref.read(dioProvider);
    try {
      await dio.post('/applications/$appId/$action');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(action == 'accept' ? 'Accepted — gig is now booked.' : 'Rejected.')));
      }
      _load();
      _loadApps();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
      }
    }
  }

  Future<void> _complete() async {
    try {
      await ref.read(dioProvider).post('/gigs/${widget.gigId}/complete');
      _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
      }
    }
  }

  Future<void> _cancel() async {
    try {
      await ref.read(dioProvider).post('/gigs/${widget.gigId}/cancel');
      _load();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(parseDioError(e).message)));
      }
    }
  }

  Widget _applicantsSection(Gig g) {
    return FutureBuilder<List<GigApplication>>(
      future: _appsFuture,
      builder: (context, s) {
        if (s.connectionState == ConnectionState.waiting) {
          return const LoadingView(label: 'Loading applicants…');
        }
        if (s.hasError) {
          return ErrorView(message: s.error is DioException ? parseDioError(s.error! as DioException).message : 'Failed to load applicants.', onRetry: _loadApps);
        }
        final list = s.data ?? [];
        if (list.isEmpty) {
          return const EmptyView(title: 'No applicants yet', hint: 'Musicians will appear here once they apply.');
        }
        final cards = <Widget>[];
        for (final a in list) {
          final trailing = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusChip(status: a.status),
              if (a.status == 'pending' && g.status == 'open') ...[
                const SizedBox(width: 8),
                ElevatedButton(onPressed: () => _act('accept', a.id), child: const Text('Accept')),
                const SizedBox(width: 6),
                OutlinedButton(onPressed: () => _act('reject', a.id), child: const Text('Reject')),
              ],
            ],
          );
          cards.add(
            Card(
              child: ListTile(
                title: Text(a.musicianName ?? 'Musician', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Text('${a.message}\n${a.demoLink ?? ''}', style: const TextStyle(color: Color(0xFF8B9691))),
                trailing: trailing,
              ),
            ),
          );
        }
        return Column(children: cards);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    return pagePadding(
      child: FutureBuilder<Gig>(
        future: _gigFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView(label: 'Loading gig…');
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(message: snap.error is DioException ? parseDioError(snap.error! as DioException).message : 'Gig not found.', onRetry: _load);
          }
          final g = snap.data!;
          final isOwner = user != null && g.clientId == user.id;
          final applicantLabel = g.applicantCount == 1 ? 'applicant' : 'applicants';

          Widget? ownerBlock;
          if (isOwner) {
            ownerBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  children: [
                    if (g.status == 'booked') ElevatedButton(onPressed: _complete, child: const Text('Mark completed')),
                    if (g.status == 'open' || g.status == 'booked') OutlinedButton(onPressed: _cancel, child: const Text('Cancel gig')),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: () => _loadApps(), child: const Text('View applicants')),
                const SizedBox(height: 10),
                if (_appsFuture != null) _applicantsSection(g),
              ],
            );
          }

          Widget? applyBlock;
          if (!isOwner && g.status == 'open' && user?.role == 'musician') {
            applyBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Apply for this gig', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                        const SizedBox(height: 12),
                        TextField(controller: _msg, key: const Key('applyMessage'), maxLines: 3, decoration: const InputDecoration(labelText: 'Message (why you? availability?)')),
                        const SizedBox(height: 10),
                        TextField(controller: _demo, key: const Key('applyDemo'), decoration: const InputDecoration(labelText: 'Demo link (optional)')),
                        if (_applyMsg != null) ...[
                          const SizedBox(height: 10),
                          Text(_applyMsg!, style: TextStyle(color: _applyOk ? const Color(0xFF5CF0BC) : const Color(0xFFFF9296))),
                          if (_applyOk) TextButton(onPressed: () => context.go('/applications/mine'), child: const Text('Go to My applications →')),
                        ],
                        const SizedBox(height: 14),
                        ElevatedButton(key: const Key('applySubmit'), onPressed: _applying ? null : _apply, child: _applying ? const Text('Sending…') : const Text('Apply now')),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          Widget? signupBlock;
          if (!isOwner && g.status == 'open' && user == null) {
            signupBlock = Column(
              children: [
                const SizedBox(height: 16),
                Card(child: ListTile(title: const Text('Sign up as a musician to apply', style: TextStyle(color: Colors.white)), trailing: ElevatedButton(onPressed: () => context.go('/signup'), child: const Text('Sign up')))),
              ],
            );
          }

          Widget? reviewBlock;
          // The server decides who may review: the venue that posted the gig
          // and the musician they booked. Anyone else is never offered it.
          if (g.status == 'completed' && g.canReview) {
            reviewBlock = Column(
              children: [
                const SizedBox(height: 16),
                if (g.hasReviewed)
                  const Text(
                    'You have already reviewed this gig.',
                    style: TextStyle(color: Color(0xFF5CF0BC), fontWeight: FontWeight.w600),
                  )
                else
                  ElevatedButton(
                    onPressed: () => context.push('/gigs/${g.id}/review'),
                    child: const Text('Leave a review'),
                  ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton(onPressed: () => context.go('/gigs'), child: const Text('← Back to gigs')),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusChip(status: g.status),
                          const SizedBox(width: 8),
                          Text(g.genreNeeded, style: const TextStyle(color: Color(0xFF00E5A0), fontSize: 12.5, fontWeight: FontWeight.w600)),
                          const Spacer(),
                          if (isOwner && g.status == 'open') TextButton(onPressed: () => context.go('/gigs/${g.id}/edit'), child: const Text('Edit')),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(g.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.02)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 14,
                        children: [
                          Text('📍 ${g.location}', style: const TextStyle(color: Color(0xFF8B9691))),
                          Text('🗓 ${formatDateShort(g.date)}', style: const TextStyle(color: Color(0xFF8B9691))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          UserAvatar(
                            photoUrl: g.clientPhotoUrl,
                            name: g.clientName ?? 'Organizer',
                            radius: 15,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Posted by ${g.clientName ?? 'Organizer'} • '
                              '${g.applicantCount} $applicantLabel',
                              style: const TextStyle(color: Color(0xFF8B9691)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(g.description.isEmpty ? 'No description provided.' : g.description, style: const TextStyle(height: 1.65, fontSize: 15)),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Text('Budget', style: TextStyle(color: Color(0xFF8B9691))),
                          const Spacer(),
                          Text(formatPeso(g.budget), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              ?ownerBlock,
              ?applyBlock,
              ?signupBlock,
              ?reviewBlock,
            ],
          );
        },
      ),
    );
  }
}
