import 'package:flutter/material.dart';

import '../../../core/theme/musika_theme.dart';

/// The "Find your people" panel: sound + place, the explore button and the
/// genre pills, all inside one bordered card as the reference draws it.
class SoundSearchPanel extends StatefulWidget {
  final void Function(String query, String location) onSearch;
  final ValueChanged<String> onGenre;
  const SoundSearchPanel({super.key, required this.onSearch, required this.onGenre});

  @override
  State<SoundSearchPanel> createState() => _SoundSearchPanelState();
}

class _SoundSearchPanelState extends State<SoundSearchPanel> {
  final _sound = TextEditingController();
  final _stage = TextEditingController();

  /// The pills the reference shows under the fields.
  static const _genres = <(String, String)>[
    ('Vocalists', 'Vocalist'),
    ('Guitarists', 'Guitar'),
    ('Producers', 'Producer'),
    ('Session musicians', 'Session'),
    ('Pop & R&B', 'Pop'),
    ('Jazz & soul', 'Jazz'),
    ('Indie & alternative', 'Indie'),
    ('Electronic', 'Electronic'),
  ];

  @override
  void dispose() {
    _sound.dispose();
    _stage.dispose();
    super.dispose();
  }

  void _search() {
    widget.onSearch(_sound.text.trim(), _stage.text.trim());
  }

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
        decoration: BoxDecoration(
          color: MusikaColors.panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MusikaColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Eyebrow('Find your people'),
            const SizedBox(height: 12),
            const Text(
              "What's your sound? Where?",
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: MusikaColors.text,
              ),
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth > 760;
                final fields = Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _PanelField(
                        label: 'Sound',
                        hint: 'wedding band, jazz pianist...',
                        controller: _sound,
                        onSubmitted: (_) => _search(),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 38,
                      margin: const EdgeInsets.symmetric(horizontal: 18),
                      color: MusikaColors.border,
                    ),
                    Expanded(
                      flex: 4,
                      child: _PanelField(
                        label: 'Where',
                        hint: 'City or venue',
                        controller: _stage,
                        onSubmitted: (_) => _search(),
                      ),
                    ),
                  ],
                );
                final button = ElevatedButton.icon(
                  onPressed: _search,
                  icon: const Icon(Icons.arrow_outward, size: 15),
                  label: const Text('Explore musicians'),
                );

                if (wide) {
                  return Row(
                    children: [
                      Expanded(child: fields),
                      const SizedBox(width: 16),
                      button,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    fields,
                    const SizedBox(height: 16),
                    button,
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in _genres)
                  _GenrePill(label: g.$1, onTap: () => widget.onGenre(g.$2)),
              ],
            ),
          ],
        ),
      );
}

/// A bare field - label above, hint below, no box - inside the panel.
class _PanelField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;
  const _PanelField({
    required this.label,
    required this.hint,
    required this.controller,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              color: MusikaColors.muted2,
            ),
          ),
          const SizedBox(height: 5),
          TextField(
            controller: controller,
            onSubmitted: onSubmitted,
            style: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, color: MusikaColors.text),
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              hintText: hint,
              hintStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, color: MusikaColors.muted2),
            ),
          ),
        ],
      );
}

/// A quiet genre button that sits inside the search panel.
class _GenrePill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _GenrePill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: MusikaColors.border),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: MusikaColors.muted,
              ),
            ),
          ),
        ),
      );
}