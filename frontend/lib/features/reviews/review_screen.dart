/// Leave a review: only the two sides of a completed gig can rate it.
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

  /// The gig being reviewed, for the card header. Null while it loads, or if
  /// it cannot be loaded — the form still works either way.
  Gig? _gig;

  @override
  void initState() {
    super.initState();
    _loadGig();
  }

  Future<void> _loadGig() async {
    try {
      final res = await ref.read(dioProvider).get('/gigs/${widget.gigId}');
      final raw = res.data;
      if (raw is Map<String, dynamic>) {
        final gig = Gig.fromJson(raw);
        if (mounted) setState(() => _gig = gig);
      }
    } catch (_) {
      // The header is a nicety; the review itself does not depend on it.
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(dioProvider).post('/gigs/${widget.gigId}/reviews', data: {
        'rating': _rating,
        'comment': _comment.text.trim(),
      });
      setState(() => _done = true);
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gig = _gig;
    return pagePadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHead(
            eyebrow: 'After the gig',
            title: 'Leave a review',
            subtitle: 'Only participants can review, after the gig is completed.',
            padding: EdgeInsets.only(bottom: 24),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---- which gig this is -------------------------------
                  if (gig != null) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UserAvatar(
                          name: gig.title,
                          radius: 22,
                          initials: initialsOf(gig.title),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                gig.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: MusikaColors.text,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                [
                                  gig.status == 'completed' ? 'Completed' : gig.status,
                                  if ((gig.clientName ?? '').isNotEmpty) gig.clientName!,
                                ].join(' · '),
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
                        StatusChip(status: gig.status),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],

                  // ---- rating ------------------------------------------
                  const Text(
                    'Rating',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: MusikaColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      for (var s = 1; s <= 5; s++)
                        IconButton(
                          onPressed: () => setState(() => _rating = s),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          visualDensity: VisualDensity.compact,
                          tooltip: '$s star${s == 1 ? '' : 's'}',
                          icon: Icon(
                            s <= _rating ? Icons.star : Icons.star_border,
                            color: s <= _rating
                                ? const Color(0xFFF5A524)
                                : MusikaColors.muted2,
                            size: 30,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ---- comment ----------------------------------------
                  const Text(
                    'Comment',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: MusikaColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _comment,
                    key: const Key('reviewComment'),
                    maxLines: 4,
                    minLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'How was the gig?',
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        color: Color(0xFFFF9296),
                      ),
                    ),
                  ],
                  if (_done == true) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Review posted — thanks!',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        color: Color(0xFF5CF0BC),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ElevatedButton(
                        key: const Key('reviewSubmit'),
                        onPressed: _busy ? null : _submit,
                        child: Text(_busy ? 'Posting...' : 'Post review'),
                      ),
                      OutlinedButton(
                        onPressed: () => context.go('/gigs/${widget.gigId}'),
                        child: const Text('Cancel'),
                      ),
                    ],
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