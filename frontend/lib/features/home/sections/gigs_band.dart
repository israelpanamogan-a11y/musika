import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/models.dart';
import '../../../core/theme/musika_theme.dart';
import '../../../core/utils/format.dart';

/// The light "gigs" band, mirroring the reference's inverted section.
class GigsBand extends StatelessWidget {
  final List<Gig> gigs;
  final VoidCallback onBrowseAll;
  const GigsBand({super.key, required this.gigs, required this.onBrowseAll});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: MusikaColors.mint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 60, 28, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Eyebrow('Less hustle. More playing.', color: Color(0xFF0F8A4D)),
                      SizedBox(height: 14),
                      Text(
                        'Your next stage is waiting.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 38,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -1.2,
                          color: MusikaColors.mintInk,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: onBrowseAll,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Browse all gigs', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: MusikaColors.mintInk, fontWeight: FontWeight.w600)),
                        SizedBox(width: 6),
                        ArrowOut(color: MusikaColors.mintInk, size: 13),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: LayoutBuilder(
              builder: (context, c) {
                final columns = c.maxWidth > 1000 ? 3 : (c.maxWidth > 640 ? 2 : 1);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: gigs.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 20,
                    mainAxisExtent: 296,
                  ),
                  itemBuilder: (_, i) => _GigCard(gig: gigs[i]),
                );
              },
            ),
          ),
          const SizedBox(height: 26),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 40),
            child: Row(
              children: [
                const Icon(Icons.verified_user_outlined, size: 15, color: Color(0xFF5C7A6B)),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Real opportunities. Clear budgets. No playing for "exposure".',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: Color(0xFF5C7A6B)),
                  ),
                ),
                const SizedBox(width: 16),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: onBrowseAll,
                    child: const Text(
                      'Looking for talent? Post a gig',
                      style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.mintInk, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GigCard extends StatelessWidget {
  final Gig gig;
  const _GigCard({required this.gig});

  @override
  Widget build(BuildContext context) {
    final tags = <String>[
      if (gig.genreNeeded.isNotEmpty) gig.genreNeeded,
      'One night',
      if (gig.description.isNotEmpty) gig.description.length > 20 ? 'Project' : 'Flexible start',
    ];

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.go('/gigs/${gig.id}'),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MusikaColors.amber.withValues(alpha: 0.75)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: MusikaColors.mintInk,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      (gig.clientName ?? 'V').substring(0, 1).toUpperCase(),
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      gig.clientName ?? 'Venue',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: Color(0xFF5B6B62)),
                    ),
                  ),
                  const Icon(Icons.bookmark_border, size: 17, color: Color(0xFF9DB0A5)),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                gig.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: MusikaColors.mintInk,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 12),
              _MetaLine(icon: Icons.calendar_today_outlined, text: formatDateShort(gig.date)),
              const SizedBox(height: 6),
              _MetaLine(icon: Icons.place_outlined, text: gig.location.isEmpty ? 'Metro Manila' : gig.location),
              const SizedBox(height: 14),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: tags
                    .take(3)
                    .map(
                      (t) => Container(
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
                    )
                    .toList(),
              ),
              const Spacer(),
              Divider(color: MusikaColors.mintBorder),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatPeso(gig.budget),
                          style: const TextStyle(fontFamily: 'Inter', fontSize: 19, fontWeight: FontWeight.w700, color: MusikaColors.mintInk),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Posted recently',
                          style: TextStyle(fontFamily: 'Inter', fontSize: 11.5, color: Color(0xFF8BA196)),
                        ),
                      ],
                    ),
                  ),
                  const CircleAction(icon: Icons.arrow_outward, size: 34, background: MusikaColors.blue, foreground: Colors.white),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 13, color: const Color(0xFF7C8F85)),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: Color(0xFF5B6B62)),
            ),
          ),
        ],
      );
}
