import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dio = ref.watch(dioProvider);
    return pagePadding(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Hero
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF272C29)),
            gradient: const LinearGradient(
              colors: [Color(0xFF123527), Color(0xFF0B1F16)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: ResponsiveFallback(
            narrow: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const _Eyebrow(text: 'Musika Marketplace'),
              const SizedBox(height: 12),
              const Text('Good music.\nGreat people.\nFind your mix.', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: Colors.white, height: 1.05, letterSpacing: -0.02)),
              const SizedBox(height: 14),
              const Text('Musicians find gigs, venues post them, and recruiters invite talent. Built for the Philippine music scene.', style: TextStyle(color: Color(0xFF9BA5A0), fontSize: 15, height: 1.6)),
              const SizedBox(height: 20),
              Wrap(spacing: 10, children: [
                ElevatedButton(onPressed: () => context.go('/signup'), child: const Text('Sign up free')),
                OutlinedButton(onPressed: () => context.go('/gigs'), child: const Text('Browse gigs')),
              ]),
              const SizedBox(height: 14),
              const Text('★★★★★  Loved by musicians, bars, and labels', style: TextStyle(color: Color(0xFF9BA5A0), fontSize: 13)),
            ]),
            wide: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const _Eyebrow(text: 'Musika Marketplace'),
                  const SizedBox(height: 12),
                  const Text('Good music.\nGreat people.\nFind your mix.', style: TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: Colors.white, height: 1.05, letterSpacing: -0.02)),
                  const SizedBox(height: 14),
                  const Text('Musicians find gigs, venues post them, and recruiters invite talent. Built for the Philippine music scene.', style: TextStyle(color: Color(0xFF9BA5A0), fontSize: 15, height: 1.6)),
                  const SizedBox(height: 20),
                  Wrap(spacing: 10, children: [
                    ElevatedButton(onPressed: () => context.go('/signup'), child: const Text('Sign up free')),
                    OutlinedButton(onPressed: () => context.go('/gigs'), child: const Text('Browse gigs')),
                  ]),
                ]),
              ),
              const SizedBox(width: 24),
              const Expanded(child: _HeroCard()),
            ]),
          ),
        ),
        const SizedBox(height: 28),
        // How it works
        const Text('How it works', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        ResponsiveFallback(
          narrow: const Column(children: [
            _Step(n: '1', title: 'Post or apply', body: 'Clients post gigs. Musicians apply with a message and demo link.'),
            _Step(n: '2', title: 'Accept = booked', body: 'When a client accepts, the gig books automatically and other applicants are declined.'),
            _Step(n: '3', title: 'Review & repeat', body: 'After the gig both sides review. Recruiters can invite musicians directly.'),
          ]),
          wide: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _Step(n: '1', title: 'Post or apply', body: 'Clients post gigs. Musicians apply with a message and demo link.')),
            SizedBox(width: 12),
            Expanded(child: _Step(n: '2', title: 'Accept = booked', body: 'When a client accepts, the gig books automatically and other applicants are declined.')),
            SizedBox(width: 12),
            Expanded(child: _Step(n: '3', title: 'Review & repeat', body: 'After the gig both sides review. Recruiters can invite musicians directly.')),
          ]),
        ),
        const SizedBox(height: 28),
        // Featured gigs
        Row(children: [
          const Text('Featured open gigs', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const Spacer(),
          TextButton(onPressed: () => context.go('/gigs'), child: const Text('See all ↗')),
        ]),
        const SizedBox(height: 12),
        FutureBuilder<Response>(
          future: dio.get('/gigs', queryParameters: {'status': 'open', 'limit': 6, 'sort': 'date'}),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const LoadingView(label: 'Loading gigs…');
            if (snap.hasError) return ErrorView(message: parseDioError(snap.error! as DioException).message, onRetry: () => (context as Element).markNeedsBuild());
            final page = pageFrom(snap.data!.data as Map<String, dynamic>, Gig.fromJson);
            if (page.items.isEmpty) {
              return EmptyView(title: 'No open gigs yet', hint: 'Be the first to post a gig.', action: ElevatedButton(onPressed: () => context.go('/gigs/new'), child: const Text('Post a gig')));
            }
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: page.items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isPhone(context) ? 1 : 3,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                mainAxisExtent: 190,
              ),
              itemBuilder: (_, i) {
                final g = page.items[i];
                return Card(
                  margin: EdgeInsets.zero,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.go('/gigs/${g.id}'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(g.clientName ?? 'Venue', style: const TextStyle(color: Color(0xFF5B6B62), fontSize: 12.5))),
                          StatusChip(status: g.status),
                        ]),
                        const SizedBox(height: 8),
                        Text(g.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Colors.white)),
                        const SizedBox(height: 6),
                        Text('${g.genreNeeded} • ${g.location}', style: const TextStyle(color: Color(0xFF9BA5A0), fontSize: 12.5)),
                        const Spacer(),
                        Row(children: [
                          Text(formatPeso(g.budget), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Colors.white)),
                          const Spacer(),
                          const Icon(Icons.arrow_outward, size: 16, color: Color(0xFF9BA5A0)),
                        ]),
                        Text(formatDateShort(g.date), style: const TextStyle(color: Color(0xFF6F7A75), fontSize: 12)),
                      ]),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ]),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  final String text;
  const _Eyebrow({required this.text});
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF35D97E), shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(text.toUpperCase(), style: const TextStyle(color: Color(0xFF35D97E), fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.14)),
      ]);
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();
  @override
  Widget build(BuildContext context) => Container(
        height: 280,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF272C29)),
          gradient: const LinearGradient(colors: [Color(0xFF123527), Color(0xFF0C0E0D)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: const Color(0xFF35D97E), borderRadius: BorderRadius.circular(999)), child: const Text('FEATURED', style: TextStyle(color: Color(0xFF06281A), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.1))),
          const SizedBox(height: 14),
          const Text('Luna Acoustic', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white)),
          const Text('Acoustic covers • Manila', style: TextStyle(color: Color(0xFFCFD6D2), fontSize: 13.5)),
          const SizedBox(height: 6),
          const Text('₱3,000 / gig • ★ 4.9', style: TextStyle(color: Color(0xFFCFd6D2), fontSize: 13)),
        ]),
      );
}

class _Step extends StatelessWidget {
  final String n;
  final String title;
  final String body;
  const _Step({required this.n, required this.title, required this.body});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 30, height: 30, decoration: const BoxDecoration(color: Color(0xFF35D97E), shape: BoxShape.circle), alignment: Alignment.center, child: Text(n, style: const TextStyle(color: Color(0xFF06281A), fontWeight: FontWeight.w800))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 4),
              Text(body, style: const TextStyle(color: Color(0xFF9BA5A0), fontSize: 13.5, height: 1.5)),
            ])),
          ]),
        ),
      );
}

class ResponsiveFallback extends StatelessWidget {
  final Widget narrow;
  final Widget wide;
  const ResponsiveFallback({super.key, required this.narrow, required this.wide});
  @override
  Widget build(BuildContext context) => isPhone(context) ? narrow : wide;
}
