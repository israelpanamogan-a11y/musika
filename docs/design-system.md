# Musika design system

The visual language lives in `frontend/lib/core/theme/musika_theme.dart` and
`frontend/lib/core/widgets/`. Everything else consumes the tokens.

## Tokens

| Token | Value | Use |
| --- | --- | --- |
| `bg` | `#080A09` | Page canvas (near-black, faintly green) |
| `surface` / `card` | `#0E1211` / `#0F1312` | Cards and panels |
| `panel` | `#111614` | Inputs, secondary panels |
| `border` / `borderSoft` | `#1D2422` / `#151B19` | Hairlines |
| `accent` | `#00E5A0` | The one brand colour — CTA, links, active states |
| `accentHover` | `#00C784` | Hover |
| `accentInk` | `#00281A` | Text on accent |
| `mint` | `#E9F5EE` | The inverted "gigs" band |
| `amber` | `#E8A33D` | Gig-card border on the light band |
| `blue` | `#3B72E8` | Circular arrow action on the light band |
| `text` / `muted` / `muted2` | `#F6F9F8` / `#8B9691` / `#5D6A65` | Text ramp |

Rule: **one accent colour.** If something is green, it is interactive.

## The mark

`frontend/lib/core/widgets/musika_logo.dart` paints the logo, so it stays
crisp at any size and picks up the accent colour.

- **The mark** is an "M" drawn as a waveform: one thick rounded stroke
  (the two legs, and the diagonal between them) flanked by six level bars
  that grow towards the letter. The two inside corners carry a dark green
  gradient, which is what gives the mark its depth.
- **The wordmark** is "musika" in Inter 700 with the dot in the accent
  colour. `MusikaLogo(showWordmark: false)` gives the mark on its own.

The mark is drawn in a fixed 890 × 395 space and scaled, so its proportions
never change with the size it is used at.

## Typography

Inter, bundled as a **variable font** (`frontend/assets/fonts/Inter-Regular.ttf`,
wght 100–900). Weights are applied with `fontVariations`, not `fontWeight`, so
one file covers the whole scale:

```dart
Text('Hello', style: TextStyle(fontSize: 16)).withWeight(FontWeight.w600)
```

`MusikaType.withWeight()` in `musika_theme.dart` is the helper. The theme's
`textTheme` already carries it, so plain `Text` widgets inherit Inter and the
right weight.

Scale: display 64/52 · headline 40/30/24 · title 20/16/14 · body 16/14.5/13 ·
label 14/12/11. Large headlines use tight tracking (`-1.1` to `-2.2`) and
leading ~1.02.

## Page anatomy

```
AppShell  (core/widgets/app_shell.dart)
├── header          sticky, "M" mark + wordmark + centre nav + Log in / Join Musika
├── page content    scrolls
└── SiteFooter      logo, 3 link columns, bottom bar (scrolls with content)
```

Inner pages use `PageHead` (eyebrow + headline + subtitle) so every screen
opens the same way.

## Homepage sections

`frontend/lib/features/home/sections/` — one file per band:

| File | Band |
| --- | --- |
| `hero_section.dart` | Oversized headline + featured-artist card |
| `search_section.dart` | "What's your sound?" strip + category rail |
| `talent_section.dart` | Section header + musician card |
| `gigs_band.dart` | Inverted light "gigs" band |
| `songs_band.dart` | Track wall + green CTA band |

## Placeholder artwork

We have no photo uploads yet (Phase 8). `ArtTile`
(`home/widgets/art_tile.dart`) draws gradient artwork with the artist's
initial. Swap it for real images by replacing `ArtTile` with `Image.network`.

## Visual regression

`frontend/tool/render_preview.dart` renders the homepage, header, footer, gig
board and login to PNG baselines so design changes can be reviewed and guarded.

```powershell
cd frontend
flutter test tool/render_preview.dart --update-goldens   # regenerate baselines
```

Output lands in `frontend/tool/preview/`. It is intentionally **outside**
`test/` so it does not run in the normal `flutter test` pass.
