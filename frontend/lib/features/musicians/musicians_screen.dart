import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';

class MusiciansScreen extends ConsumerStatefulWidget {
  const MusiciansScreen({super.key});
  @override
  ConsumerState<MusiciansScreen> createState() => _MusiciansScreenState();
}

class _MusiciansScreenState extends ConsumerState<MusiciansScreen> {
  final _q = TextEditingController();
  final _genre = TextEditingController();
  final _location = TextEditingController();
  final _maxRate = TextEditingController();
  bool _availableOnly = false;
  int _offset = 0;
  static const _limit = 20;
  Future<MusikaPage<Musician>>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _q.dispose();
    _genre.dispose();
    _location.dispose();
    _maxRate.dispose();
    super.dispose();
  }

  void _reload() {
    final dio = ref.read(dioProvider);
    final params = <String, dynamic>{'limit': _limit, 'offset': _offset};
    if (_q.text.trim().isNotEmpty) params['q'] = _q.text.trim();
    if (_genre.text.trim().isNotEmpty) params['genre'] = _genre.text.trim();
    if (_location.text.trim().isNotEmpty) params['location'] = _location.text.trim();
    if (_maxRate.text.trim().isNotEmpty) params['max_rate'] = _maxRate.text.trim();
    if (_availableOnly) params['available'] = true;
    setState(() {
      _future = dio.get('/musicians', queryParameters: params).then((r) => pageFrom(r.data as Map<String, dynamic>, Musician.fromJson));
    });
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Musician directory', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.02)),
          const SizedBox(height: 4),
          const Text('Discover talent across the Philippines.', style: TextStyle(color: Color(0xFF9BA5A0))),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            SizedBox(width: 220, child: TextField(controller: _q, decoration: const InputDecoration(hintText: 'Search name or bio…', prefixIcon: Icon(Icons.search, size: 18)))),
            SizedBox(width: 150, child: TextField(controller: _genre, decoration: const InputDecoration(hintText: 'Genre'))),
            SizedBox(width: 150, child: TextField(controller: _location, decoration: const InputDecoration(hintText: 'Location'))),
            SizedBox(width: 150, child: TextField(controller: _maxRate, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'Max rate ₱'))),
            FilterChip(label: const Text('Available now'), selected: _availableOnly, onSelected: (v) => setState(() => _availableOnly = v)),
            ElevatedButton(onPressed: () { _offset = 0; _reload(); }, child: const Text('Filter')),
          ]),
          const SizedBox(height: 16),
          FutureBuilder<MusikaPage<Musician>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) return const LoadingView(label: 'Loading musicians…');
              if (snap.hasError) return ErrorView(message: snap.error is DioException ? parseDioError(snap.error! as DioException).message : 'Couldn\'t load musicians.', onRetry: _reload);
              final page = snap.data!;
              if (page.items.isEmpty) return const EmptyView(title: 'No musicians match', hint: 'Try a different search or clear filters.');
              return Column(children: [
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: page.items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isPhone(context) ? 1 : 3,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    mainAxisExtent: 220,
                  ),
                  itemBuilder: (_, i) {
                    final m = page.items[i];
                    return Card(
                      margin: EdgeInsets.zero,
                      child: InkWell(
                        onTap: () => context.go('/musicians/${m.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              CircleAvatar(backgroundColor: const Color(0xFF35D97E), child: Text(m.name.isNotEmpty ? m.name[0] : '?', style: const TextStyle(color: Color(0xFF06281A), fontWeight: FontWeight.w800))),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
                                Text(m.location, style: const TextStyle(color: Color(0xFF9BA5A0), fontSize: 12.5)),
                              ])),
                              if (m.available) StatusChip(status: 'open'),
                            ]),
                            const SizedBox(height: 10),
                            Wrap(spacing: 6, children: m.genres.take(3).map((g) => Chip(label: Text(g, style: const TextStyle(fontSize: 11)), visualDensity: VisualDensity.compact)).toList()),
                            const SizedBox(height: 8),
                            Text(m.bio, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF9BA5A0), fontSize: 13)),
                            const Spacer(),
                            Row(children: [
                              Text(formatPeso(m.rateMin), style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
                              const SizedBox(width: 8),
                              const Text('•', style: TextStyle(color: Color(0xFF6F7A75))),
                              const SizedBox(width: 8),
                              Icon(Icons.star, size: 14, color: m.averageRating == null ? const Color(0xFF6F7A75) : const Color(0xFFF5A524)),
                              Text(' ${m.averageRating == null ? 'No reviews yet' : m.averageRating!.toStringAsFixed(1)}', style: const TextStyle(color: Color(0xFF9BA5A0))),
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
                  Text('Page ${_offset ~/ _limit + 1} • ${page.total} musicians', style: const TextStyle(color: Color(0xFF9BA5A0))),
                  const SizedBox(width: 12),
                  OutlinedButton(onPressed: _offset + _limit >= page.total ? null : () { setState(() => _offset += _limit); _reload(); }, child: const Text('Next →')),
                ]),
              ]);
            },
          ),
        ]),
      );
}
