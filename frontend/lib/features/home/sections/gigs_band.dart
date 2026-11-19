import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/models.dart';
import '../../../core/theme/musika_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/musika_widgets.dart';

/// The light "live opportunities" band: a full-bleed mint section that
/// inverts the page and lifts the open gigs off the dark canvas.
class GigsBand extends StatelessWidget {
  final List<Gig> gigs;
  final VoidCallback onBrowseAll;
  const GigsBand({super.key, required this.gigs, required this.onBrowseAll});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: MusikaColors.mint,
      padding: const EdgeInsets.fromLTRB(28, 56, 28, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Eyebrow('Live opportunities', color: Color(0xFF0F8A4D)),
                          SizedBox(height: 12),
                          Text(
                            'Your next stage is waiting.',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.2,
                              color: MusikaColors.mintInk,
                              height: 1.1,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Real opportunities. Clear budgets. No playing for "exposure".',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              color: Color(0xFF5C7A6B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    ElevatedButton(
                      onPressed: onBrowseAll,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MusikaColors.mintInk,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        textStyle: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Browse all gigs'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (gigs.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE1EDE6)),
                    ),
                    child: const Text(
                      'No gigs are open right now. Check back soon.',
                      style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: Color(0xFF5B6B62)),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, c) {
                      final columns = c.maxWidth > 900 ? 3 : (c.maxWidth > 600 ? 2 : 1);
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: gigs.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          mainAxisExtent: 172,
                        ),
                        itemBuilder: (_, i) => _GigCard(gig: gigs[i]),
                      );
                    },
                  ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Text(
                      'Looking for talent?',
                      style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: Color(0xFF5C7A6B)),
                    ),
                    const SizedBox(width: 6),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => context.go('/gigs/new'),
                        child: const Text(
                          'Post a gig →',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: MusikaColors.mintInk,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
  }
}

/// One open gig: title and budget on the same line, the venue underneath,
/// tags, and the blue arrow the reference uses on the mint band.
class _GigCard extends StatelessWidget {
  final Gig gig;
  const _GigCard({required this.gig});

  @override
  Widget build(BuildContext context) {
    final tags = <String>[
      if (gig.genreNeeded.isNotEmpty) gig.genreNeeded,
      'One night',
    ];

    final card = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.go('/gigs/${gig.id}'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE1EDE6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      gig.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        height: 1.22,
                        color: MusikaColors.mintInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    formatPeso(gig.budget),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: MusikaColors.mintInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                [gig.clientName ?? 'Venue', gig.location].where((s) => s.trim().isNotEmpty).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: Color(0xFF5B6B62)),
              ),
              const Spacer(),
              Row(
                children: [
                  for (final t in tags.take(3)) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFD8E9DE)),
                      ),
                      child: Text(
                        t,
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: Color(0xFF41564A)),
                      ),
                    ),
                    const SizedBox(width: 7),
                  ],
                  const Spacer(),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(color: Color(0xFF3B72E8), shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_outward, size: 15, color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return HoverLift(child: card);
  }
}