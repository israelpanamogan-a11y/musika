import 'package:flutter/material.dart';

import '../../../core/theme/musika_theme.dart';

/// The search strip under the hero: "What's your sound?" + "Where's the stage?".
class SoundSearchBar extends StatefulWidget {
  final VoidCallback onSearch;
  const SoundSearchBar({super.key, required this.onSearch});

  @override
  State<SoundSearchBar> createState() => _SoundSearchBarState();
}

class _SoundSearchBarState extends State<SoundSearchBar> {
  final _sound = TextEditingController();
  final _stage = TextEditingController(text: 'Metro Manila');

  @override
  void dispose() {
    _sound.dispose();
    _stage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: MusikaColors.panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: MusikaColors.border),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth > 820;

            final soundField = _Field(
              icon: Icons.search,
              label: "What's your sound?",
              hint: "Try 'jazz pianist' or 'wedding band'",
              controller: _sound,
            );
            final stageField = _Field(
              icon: Icons.place_outlined,
              label: "Where's the stage?",
              hint: 'City or venue',
              controller: _stage,
            );

            Widget button = ElevatedButton.icon(
              onPressed: widget.onSearch,
              icon: const Icon(Icons.arrow_outward, size: 15),
              label: const Text('Explore musicians'),
            );

            if (wide) {
              return Row(
                children: [
                  Expanded(child: soundField),
                  Container(width: 1, height: 44, color: MusikaColors.border),
                  Expanded(child: stageField),
                  const SizedBox(width: 10),
                  button,
                ],
              );
            }
            return Column(
              children: [
                soundField,
                const SizedBox(height: 4),
                stageField,
                const SizedBox(height: 8),
                SizedBox(width: double.infinity, child: button),
              ],
            );
          },
        ),
      );
}

class _Field extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final TextEditingController controller;
  const _Field({required this.icon, required this.label, required this.hint, required this.controller});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 17, color: MusikaColors.muted2),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: MusikaColors.muted2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  TextField(
                    controller: controller,
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: hint,
                      hintStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.muted2),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Horizontal category strip: "Find your people" + genre links.
class CategoryStrip extends StatelessWidget {
  final List<(String, String)> categories;
  final ValueChanged<String> onTap;
  const CategoryStrip({super.key, required this.categories, required this.onTap});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: MusikaColors.borderSoft), bottom: BorderSide(color: MusikaColors.borderSoft)),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: Row(
            children: [
              const Text(
                'FIND YOUR PEOPLE',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: MusikaColors.muted2,
                ),
              ),
              const SizedBox(width: 26),
              ...categories.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(right: 30),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => onTap(c.$2),
                      child: Row(
                        children: [
                          Text(
                            c.$1,
                            style: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, color: MusikaColors.muted),
                          ),
                          const SizedBox(width: 6),
                          const ArrowOut(color: MusikaColors.muted2, size: 12),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
