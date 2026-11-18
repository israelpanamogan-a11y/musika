import 'package:flutter/material.dart';

/// Musika design tokens.
///
/// Visual language: near-black canvas, one vivid mint accent, tight
/// large-scale Inter typography, hairline borders, generous negative space.
class MusikaColors {
  static const bg = Color(0xFF080A09);
  static const bgSoft = Color(0xFF0C100E);
  static const surface = Color(0xFF0E1211);
  static const panel = Color(0xFF111614);
  static const card = Color(0xFF0F1312);
  static const border = Color(0xFF1D2422);
  static const borderSoft = Color(0xFF151B19);

  /// Primary accent — vivid mint green.
  static const accent = Color(0xFF00E5A0);
  static const accentHover = Color(0xFF00C784);
  static const accentInk = Color(0xFF00281A);
  static const accentSoft = Color(0x1400E5A0);

  /// Light band (gigs section).
  static const mint = Color(0xFFE9F5EE);
  static const mintInk = Color(0xFF0C1512);
  static const mintBorder = Color(0xFFD8E9DE);

  static const amber = Color(0xFFE8A33D);
  static const blue = Color(0xFF3B72E8);

  static const text = Color(0xFFF6F9F8);
  static const muted = Color(0xFF8B9691);
  static const muted2 = Color(0xFF5D6A65);
  static const red = Color(0xFFE5484D);
}

/// Applies a variable-font weight to a style.
///
/// We ship Inter as a single variable font, so `fontWeight` alone does not
/// reliably select a weight — `fontVariations` does.
extension MusikaType on TextStyle {
  TextStyle withWeight([FontWeight? weight]) {
    final w = weight ?? fontWeight ?? FontWeight.w400;
    final value = switch (w) {
      FontWeight.w100 => 100.0,
      FontWeight.w200 => 200.0,
      FontWeight.w300 => 300.0,
      FontWeight.w400 => 400.0,
      FontWeight.w500 => 500.0,
      FontWeight.w600 => 600.0,
      FontWeight.w700 => 700.0,
      FontWeight.w800 => 800.0,
      _ => 900.0,
    };
    return copyWith(
      fontWeight: w,
      fontVariations: [FontVariation('wght', value), const FontVariation('opsz', 24)],
    );
  }
}

TextStyle _t(
  double size, {
  FontWeight weight = FontWeight.w400,
  double? height,
  double? spacing,
  Color color = MusikaColors.text,
}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      color: color,
      height: height,
      letterSpacing: spacing,
    ).withWeight(weight);

ThemeData musikaTheme() {
  final scheme = ColorScheme.dark(
    primary: MusikaColors.accent,
    secondary: MusikaColors.accentHover,
    surface: MusikaColors.card,
    error: MusikaColors.red,
    onPrimary: MusikaColors.accentInk,
    onSurface: MusikaColors.text,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: MusikaColors.bg,
    fontFamily: 'Inter',
    splashFactory: InkSparkle.splashFactory,
    textTheme: TextTheme(
      // Large display type — tight leading and slightly negative tracking.
      displayLarge: _t(64, weight: FontWeight.w600, height: 1.02, spacing: -2.2),
      displayMedium: _t(52, weight: FontWeight.w600, height: 1.04, spacing: -1.8),
      headlineLarge: _t(40, weight: FontWeight.w600, height: 1.08, spacing: -1.1),
      headlineMedium: _t(30, weight: FontWeight.w600, height: 1.12, spacing: -0.7),
      headlineSmall: _t(24, weight: FontWeight.w600, height: 1.18, spacing: -0.4),
      titleLarge: _t(20, weight: FontWeight.w600, height: 1.25, spacing: -0.3),
      titleMedium: _t(16, weight: FontWeight.w600, height: 1.3, spacing: -0.15),
      titleSmall: _t(14, weight: FontWeight.w600, height: 1.35),
      bodyLarge: _t(16, weight: FontWeight.w400, height: 1.55, color: MusikaColors.text),
      bodyMedium: _t(14.5, weight: FontWeight.w400, height: 1.5, color: MusikaColors.muted),
      bodySmall: _t(13, weight: FontWeight.w400, height: 1.45, color: MusikaColors.muted),
      labelLarge: _t(14, weight: FontWeight.w600, height: 1.2),
      labelMedium: _t(12, weight: FontWeight.w600, height: 1.2, color: MusikaColors.muted),
      labelSmall: _t(11, weight: FontWeight.w700, height: 1.2, spacing: 0.9, color: MusikaColors.muted),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: MusikaColors.bg,
      foregroundColor: MusikaColors.text,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: const CardThemeData(
      color: MusikaColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        side: BorderSide(color: MusikaColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MusikaColors.bgSoft,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: MusikaColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: MusikaColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: MusikaColors.accent)),
      labelStyle: const TextStyle(color: MusikaColors.muted),
      hintStyle: const TextStyle(color: MusikaColors.muted2),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: MusikaColors.accent,
        foregroundColor: MusikaColors.accentInk,
        elevation: 6,
        shadowColor: const Color(0x6600E5A0),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 15),
        textStyle: _t(14.5, weight: FontWeight.w600).withWeight(FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MusikaColors.text,
        backgroundColor: MusikaColors.panel,
        side: const BorderSide(color: MusikaColors.border),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        textStyle: _t(14.5, weight: FontWeight.w600).withWeight(FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: MusikaColors.accent,
        textStyle: _t(14, weight: FontWeight.w600).withWeight(FontWeight.w600),
      ),
    ),
    dividerTheme: const DividerThemeData(color: MusikaColors.borderSoft, thickness: 1, space: 1),
    chipTheme: ChipThemeData(
      backgroundColor: MusikaColors.panel,
      selectedColor: MusikaColors.accent,
      side: const BorderSide(color: MusikaColors.border),
      labelStyle: _t(13, weight: FontWeight.w500, color: MusikaColors.text),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: const StadiumBorder(),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: MusikaColors.panel,
      contentTextStyle: _t(14, color: MusikaColors.text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

/// Small uppercase eyebrow label used above section headlines.
class Eyebrow extends StatelessWidget {
  final String text;
  final Color color;
  final bool dot;
  const Eyebrow(this.text, {super.key, this.color = MusikaColors.accent, this.dot = true});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 9),
          ],
          // Flexible so a long eyebrow can wrap instead of overflowing a phone.
          Flexible(
            child: Text(
              text.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color).withWeight(FontWeight.w700),
            ),
          ),
        ],
      );
}

/// A green "arrow up-right" glyph, matching the reference link treatment.
class ArrowOut extends StatelessWidget {
  final Color color;
  final double size;
  const ArrowOut({super.key, this.color = MusikaColors.accent, this.size = 13});

  @override
  Widget build(BuildContext context) => Icon(Icons.arrow_outward, size: size, color: color);
}

/// Thin circular icon button (play buttons in the reference).
class CircleAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;
  final double size;
  const CircleAction({
    super.key,
    required this.icon,
    this.onTap,
    this.background = MusikaColors.accent,
    this.foreground = MusikaColors.accentInk,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: size * 0.44, color: foreground),
          ),
        ),
      );
}
