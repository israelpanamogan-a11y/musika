import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';

class GigBoardScreen extends ConsumerStatefulWidget {
  const GigBoardScreen({super.key});
  @override
  ConsumerState<GigBoardScreen> createState() => _GigBoardScreenState();
}

class _GigBoardScreenState extends ConsumerState<GigBoardScreen> {
  final _q = TextEditingController();
  final _location = TextEditingController();
  final _genre = TextEditingController();
  String _status = 'open';
  String _sort = 'date';
  int _offset = 0;
  static const _limit = 20;
  Future<MusikaPage<Gig>>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _q.dispose();
    _location.dispose();
    _genre.dispose();
    super.dispose();
  }

  void _reload() {
    final dio = ref.read(dioProvider);
    final params = <String, dynamic>{'limit': _limit, 'offset': _offset, 'sort': _sort};
    if (_q.text.trim().isNotEmpty) params['q'] = _q.text.trim();
    if (_genre.text.trim().isNotEmpty) params['genre'] = _genre.text.trim();
    if (_location.text.trim().isNotEmpty) params['location'] = _location.text.trim();
    if (_status.isNotEmpty) params['status'] = _status;
    setState(() {
      _future = dio.get('/gigs', queryParameters: params).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Gig.fromJson),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    return pagePadding(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Gig board', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.02)),
              SizedBox(height: 4),
              Text('Open gigs near you. Apply as a musician in one tap.', style: TextStyle(color: Color(0xFF9BA5A0))),
            ]),
          ),
          if (user?.role == 'client' || user?.role == 'recruiter')
            ElevatedButton.icon(onPressed: () => context.go('/gigs/new'), icon: const Icon(Icons.add, size: 18), label: const Text('Post gig')),
        ]),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(width: 220, child: TextField(controller: _q, decoration: const InputDecoration(hintText: 'Search title or genre…', prefixIcon: Icon(Icons.search, size: 18)))),
          SizedBox(width: 160, child: TextField(controller: _genre, decoration: const InputDecoration(hintText: 'Genre'))),
          SizedBox(width: 160, child: TextField(controller: _location, decoration: const InputDecoration(hintText: 'Location'))),
          DropdownButton<String>(
            value: _status,
            dropdownColor: const Color(0xFF161A18),
            items: const [
              DropdownMenuItem(value: '', child: Text('All statuses')),
              DropdownMenuItem(value: 'open', child: Text('Open')),
              DropdownMenuItem(value: 'booked', child: Text('Booked')),
              DropdownMenuItem(value: 'completed', child: Text('Completed')),
              DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
            ],
            onChanged: (v) {
              setState(() => _status = v ?? '');
              _offset = 0;
              _reload();
            },
          ),
          DropdownButton<String>(
            value: _sort,
            dropdownColor: const Color(0xFF161A18),
            items: const [
              DropdownMenuItem(value: 'date', child: Text('Soonest')),
              DropdownMenuItem(value: 'budget', child: Text('Budget ↓')),
              DropdownMenuItem(value: 'newest', child: Text('Newest')),
            ],
            onChanged: (v) {
              setState(() => _sort = v ?? 'date');
              _offset = 0;
              _reload();
            },
          ),
          ElevatedButton(onPressed: () { _offset = 0; _reload(); }, child: const Text('Filter')),
        ]),
        const SizedBox(height: 16),
        FutureBuilder<MusikaPage<Gig>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const LoadingView(label: 'Loading gigs…');
            if (snap.hasError) {
              final e = snap.error;
              return ErrorView(message: e is DioException ? parseDioError(e).message : 'Couldn\'t load gigs. Please retry.', onRetry: _reload);
            }
            final page = snap.data!;
            if (page.items.isEmpty) {
              return EmptyView(title: 'No gigs found', hint: 'Try widening your filters.', action: TextButton(onPressed: () { _q.clear(); _genre.clear(); _location.clear(); setState(() => _status = 'open'); _offset = 0; _reload(); }, child: const Text('Clear filters')));
            }
            return Column(children: [
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: page.items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isPhone(context) ? 1 : 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  mainAxisExtent: 196,
                ),
                itemBuilder: (_, i) {
                  final g = page.items[i];
                  return Card(
                    margin: EdgeInsets.zero,
                    child: InkWell(
                      onTap: () => context.go('/gigs/${g.id}'),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(child: Text(g.clientName ?? 'Organizer', style: const TextStyle(color: Color(0xFF5B6B62), fontSize: 12.5))),
                            StatusChip(status: g.status),
                          ]),
                          const SizedBox(height: 8),
                          Text(g.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Colors.white)),
                          const SizedBox(height: 6),
                          Text('${g.genreNeeded} • ${g.location}${g.date != null ? ' • ${formatDateShort(g.date)}' : ''}', style: const TextStyle(color: Color(0xFF9BA5A0), fontSize: 12.5)),
                          const SizedBox(height: 8),
                          Text(g.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF9BA5A0), fontSize: 13)),
                          const Spacer(),
                          Row(children: [
                            Text(formatPeso(g.budget), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: Colors.white)),
                            const SizedBox(width: 8),
                            Text('${g.applicantCount} applicant${g.applicantCount == 1 ? '' : 's'}', style: const TextStyle(color: Color(0xFF6F7A75), fontSize: 12)),
                            const Spacer(),
                            const Icon(Icons.arrow_outward, size: 16, color: Color(0xFF9BA5A0)),
                          ]),
                        ]),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                OutlinedButton(onPressed: _offset == 0 ? null : () { setState(() => _offset = (_offset - _limit).clamp(0, page.total)); _reload(); }, child: const Text('← Previous')),
                const SizedBox(width: 12),
                Text('Page ${_offset ~/ _limit + 1} of ${((page.total + _limit - 1) ~/ _limit).clamp(1, 999)} • ${page.total} gigs', style: const TextStyle(color: Color(0xFF9BA5A0))),
                const SizedBox(width: 12),
                OutlinedButton(onPressed: _offset + _limit >= page.total ? null : () { setState(() => _offset += _limit); _reload(); }, child: const Text('Next →')),
              ]),
            ]);
          },
        ),
      ]),
    );
  }
}
