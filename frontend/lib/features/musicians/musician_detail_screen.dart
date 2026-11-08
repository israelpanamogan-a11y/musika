import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';

class MusicianDetailScreen extends ConsumerStatefulWidget {
  final String musicianId;
  const MusicianDetailScreen({super.key, required this.musicianId});
  @override
  ConsumerState<MusicianDetailScreen> createState() => _MusicianDetailScreenState();
}

class _MusicianDetailScreenState extends ConsumerState<MusicianDetailScreen> {
  final _msg = TextEditingController();
  bool _inviting = false;
  String? _inviteMsg;
  bool _inviteOk = false;
  Future<Musician>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  void _load() {
    setState(() {
      _future = ref.read(dioProvider).get('/musicians/${widget.musicianId}').then((r) => Musician.fromJson(r.data as Map<String, dynamic>));
    });
  }

  Future<void> _invite() async {
    setState(() {
      _inviting = true;
      _inviteMsg = null;
    });
    try {
      await ref.read(dioProvider).post('/invites', data: {'musician_id': widget.musicianId, 'message': _msg.text.trim()});
      setState(() {
        _inviteOk = true;
        _inviteMsg = 'Invite sent — see "Invites" for status.';
      });
    } on DioException catch (e) {
      setState(() {
        _inviteOk = false;
        _inviteMsg = parseDioError(e).message;
      });
    } finally {
      if (mounted) {
        setState(() => _inviting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    return pagePadding(
      child: FutureBuilder<Musician>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView(label: 'Loading musician…');
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(message: snap.error is DioException ? parseDioError(snap.error! as DioException).message : 'Musician not found.', onRetry: _load);
          }
          final m = snap.data!;

          Widget reviewsBlock;
          if (m.reviews.isEmpty) {
            reviewsBlock = const EmptyView(title: 'No reviews yet', hint: 'Reviews appear here after completed gigs.');
          } else {
            final cards = <Widget>[];
            for (final r in m.reviews) {
              cards.add(
                Card(
                  child: ListTile(
                    title: Row(
                      children: [
                        Icon(Icons.star, size: 16, color: r.rating >= 4 ? const Color(0xFFF5A524) : const Color(0xFF9BA5A0)),
                        Text(' ${r.rating}/5  •  ${r.fromUserName ?? 'Organizer'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    subtitle: Text(r.comment, style: const TextStyle(color: Color(0xFF9BA5A0))),
                  ),
                ),
              );
            }
            reviewsBlock = Column(children: cards);
          }

          Widget? inviteBlock;
          if (user?.role == 'recruiter') {
            inviteBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Invite this musician', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                        const SizedBox(height: 10),
                        TextField(controller: _msg, maxLines: 3, decoration: const InputDecoration(labelText: 'Message (why now?)')),
                        if (_inviteMsg != null) ...[
                          const SizedBox(height: 8),
                          Text(_inviteMsg!, style: TextStyle(color: _inviteOk ? const Color(0xFF7CE8AB) : const Color(0xFFFF9296))),
                        ],
                        const SizedBox(height: 12),
                        ElevatedButton(key: const Key('inviteSubmit'), onPressed: _inviting ? null : _invite, child: Text(_inviting ? 'Sending…' : 'Send invite')),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton(onPressed: () => context.go('/musicians'), child: const Text('← Back to musicians')),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(radius: 28, backgroundColor: const Color(0xFF35D97E), child: Text(m.name.isNotEmpty ? m.name[0] : '?', style: const TextStyle(color: Color(0xFF06281A), fontWeight: FontWeight.w800, fontSize: 22))),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(child: Text(m.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white))),
                                    if (m.available) ...[
                                      const SizedBox(width: 8),
                                      const StatusChip(status: 'open'),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text('📍 ${m.location} • ${formatPeso(m.rateMin)}', style: const TextStyle(color: Color(0xFF9BA5A0))),
                                Text(m.averageRating == null ? 'No reviews yet' : '★ ${m.averageRating!.toStringAsFixed(1)} (${m.reviewCount} reviews)', style: const TextStyle(color: Color(0xFF9BA5A0))),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(spacing: 6, children: m.genres.map((g) => Chip(label: Text(g))).toList()),
                      const SizedBox(height: 10),
                      Text(m.bio.isEmpty ? 'No bio yet.' : m.bio, style: const TextStyle(height: 1.65)),
                      if (m.demoLink != null && m.demoLink!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(m.demoLink!, style: const TextStyle(color: Color(0xFF35D97E), fontSize: 13)),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Reviews', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              reviewsBlock,
              ?inviteBlock,
            ],
          );
        },
      ),
    );
  }
}
