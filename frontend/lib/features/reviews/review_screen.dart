import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/widgets/musika_widgets.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  final String gigId;
  const ReviewScreen({super.key, required this.gigId});
  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  int _rating = 5;
  final _comment = TextEditingController();
  bool _busy = false;
  String? _error;
  bool? _done;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; });
    try {
      await ref.read(dioProvider).post('/gigs/${widget.gigId}/reviews', data: {'rating': _rating, 'comment': _comment.text.trim()});
      setState(() => _done = true);
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        maxWidth: 560,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextButton(onPressed: () => context.go('/gigs/${widget.gigId}'), child: const Text('← Back to gig')),
              const Text('Leave a review', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 6),
              const Text('Only participants can review, after the gig is completed.', style: TextStyle(color: Color(0xFF9BA5A0))),
              const SizedBox(height: 16),
              Row(children: [1, 2, 3, 4, 5].map((s) => IconButton(onPressed: () => setState(() => _rating = s), icon: Icon(s <= _rating ? Icons.star : Icons.star_border, color: const Color(0xFFF5A524), size: 32))).toList()),
              TextField(controller: _comment, key: const Key('reviewComment'), maxLines: 4, decoration: const InputDecoration(labelText: 'Comment')),
              if (_error != null) ...[const SizedBox(height: 10), Text(_error!, style: const TextStyle(color: Color(0xFFFF9296)))],
              if (_done == true) ...[
                const SizedBox(height: 12),
                const Text('Review posted — thanks!', style: TextStyle(color: Color(0xFF7CE8AB), fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 16),
              ElevatedButton(key: const Key('reviewSubmit'), onPressed: _busy ? null : _submit, child: Text(_busy ? 'Posting…' : 'Post review')),
            ]),
          ),
        ),
      );
}
