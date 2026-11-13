import 'package:flutter/material.dart';

import '../theme/musika_theme.dart';

/// Inner-page header: eyebrow + large headline, optional trailing action.
/// Mirrors the section headers on the homepage.
class PageHead extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? action;
  final EdgeInsets padding;

  /// Size of the headline. Null uses the theme's `headlineLarge`.
  final double? titleSize;

  const PageHead({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.action,
    this.padding = const EdgeInsets.only(bottom: 24),
    this.titleSize,
  });

  @override
  Widget build(BuildContext context) {
    final titleStyle = titleSize == null
        ? Theme.of(context).textTheme.headlineLarge
        : Theme.of(context).textTheme.headlineLarge?.copyWith(fontSize: titleSize);
    final sub = subtitle == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              subtitle!,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 14.5, height: 1.5, color: MusikaColors.muted),
            ),
          );

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          Eyebrow(eyebrow!),
          const SizedBox(height: 12),
        ],
        Text(title, style: titleStyle),
        ?sub,
      ],
    );

    if (action == null) {
      return Padding(padding: padding, child: left);
    }
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: left),
          const SizedBox(width: 20),
          action!,
        ],
      ),
    );
  }
}
