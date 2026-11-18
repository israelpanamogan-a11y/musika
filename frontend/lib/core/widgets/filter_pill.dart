/// A filter pill: the label, the count, and whether it is the active one.
///
/// Used by the screens that narrow a list by status - My applications,
/// Invites and Discover music.
library;

import 'package:flutter/material.dart';

import '../theme/musika_theme.dart';

class FilterPill extends StatelessWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const FilterPill({
    super.key,
    required this.label,
    this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final border = selected ? MusikaColors.accent : MusikaColors.border;
    final ink = selected ? MusikaColors.accent : MusikaColors.text;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? const Color(0x1400E5A0) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              // The reference only prints a count once there is something to
              // count, so an empty filter stays quiet.
              if (count != null && count! > 0) ...[
                const SizedBox(width: 7),
                Text(
                  '$count',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? MusikaColors.accent : MusikaColors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
