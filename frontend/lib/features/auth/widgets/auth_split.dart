import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/musika_theme.dart';
import '../../../core/widgets/decorations.dart';

/// Split-screen layout shared by every authentication page: the pitch on the
/// left over a mint glow and a waveform floor, the form card on the right.
class AuthSplit extends StatelessWidget {
  final Widget card;

  /// The small mint eyebrow above the headline ("Welcome back").
  final String eyebrow;

  /// The oversized headline. Defaults to the pitch the signed-out pages share.
  final String? headline;
  final String? description;

  const AuthSplit({
    super.key,
    required this.card,
    required this.eyebrow,
    this.headline,
    this.description,
  });

  static const _copy =
      'Real opportunities. Clear budgets. No playing for "exposure".';

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 980) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(eyebrow),
                    const SizedBox(height: 18),
                    Text(
                      headline ?? 'Find gigs and get booked.',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 38,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.4,
                        height: 1.05,
                        color: MusikaColors.text,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      description ?? _copy,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14.5,
                        height: 1.6,
                        color: MusikaColors.muted,
                      ),
                    ),
                    const SizedBox(height: 28),
                    card,
                  ],
                ),
              ),
            ),
          );
        }

        final height = math.max(760.0, math.min(980.0, size.height - 64));

        return SizedBox(
          height: height,
          child: Stack(
            children: [
              // ---- the mint wash on the left half ------------------------
              Positioned.fill(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Expanded(flex: 53, child: _Glow()),
                    Expanded(flex: 47, child: ColoredBox(color: MusikaColors.bg)),
                  ],
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 53,
                    child: Container(
                      decoration: const BoxDecoration(
                        border: Border(right: BorderSide(color: Color(0x0FFFFFFF))),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(56, 54, 56, 0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Eyebrow(eyebrow),
                                  const Spacer(flex: 5),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 640),
                                    child: Text(
                                      headline ?? 'Find gigs and get booked.',
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 56,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -2.1,
                                        height: 1.04,
                                        color: MusikaColors.text,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 420),
                                    child: Text(
                                      description ?? _copy,
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 15.5,
                                        height: 1.65,
                                        color: MusikaColors.muted,
                                      ),
                                    ),
                                  ),
                                  const Spacer(flex: 6),
                                ],
                              ),
                            ),
                          ),
                          // ---- the waveform floor --------------------------
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.fromLTRB(56, 0, 56, 14),
                                  child: Text(
                                    'Free to join · Built for independent artists',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12.5,
                                      color: MusikaColors.muted,
                                    ),
                                  ),
                                ),
                                SoundWave(
                                  width: c.maxWidth * 0.53,
                                  height: 74,
                                  bars: 62,
                                  color: MusikaColors.text.withValues(alpha: 0.42),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 47,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: card,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The radial mint wash that fills the left half.
class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.7, 1.1),
            radius: 1.45,
            colors: [
              Color(0x5200E5A0),
              Color(0x2A00E5A0),
              Color(0x0D00E5A0),
              Color(0x00000000),
            ],
            stops: [0.0, 0.38, 0.72, 1.0],
          ),
        ),
      );
}

/// The dark form card used by the auth pages.
class AuthCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? footer;

  /// An inline link that closes the subtitle line ("New to Musika? Join
  /// Musika"), as the reference draws it.
  final String? subtitleLink;
  final String? subtitleLinkTarget;

  const AuthCard({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.footer,
    this.subtitleLink,
    this.subtitleLinkTarget,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(28, 30, 28, 28),
        decoration: BoxDecoration(
          color: const Color(0xFF111614),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF1F2724)),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 40, offset: Offset(0, 18)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.1,
                height: 1.1,
                color: MusikaColors.text,
              ),
            ),
            if (subtitle != null || subtitleLink != null) ...[
              const SizedBox(height: 12),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        height: 1.5,
                        color: MusikaColors.muted,
                      ),
                    ),
                  if (subtitleLink != null && subtitleLinkTarget != null)
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => context.go(subtitleLinkTarget!),
                        child: Text(
                          subtitleLink!,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: MusikaColors.accent,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            ...children,
            if (footer != null) ...[
              const SizedBox(height: 18),
              footer!,
            ],
          ],
        ),
      );
}

/// A form field with its label sitting above the input.
class AuthField extends StatelessWidget {
  final String label;
  final Widget child;
  const AuthField({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      );
}

/// Inline error message shown inside the card.
class AuthError extends StatelessWidget {
  final String message;
  const AuthError({super.key, required this.message});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0x22E5484D),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x66E5484D)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, size: 16, color: Color(0xFFFF9296)),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.45,
                  color: Color(0xFFFF9296),
                ),
              ),
            ),
          ],
        ),
      );
}

/// The mint confirmation box used on the reset pages.
class AuthNotice extends StatelessWidget {
  final String title;
  final String? detail;
  final IconData icon;
  const AuthNotice({
    super.key,
    required this.title,
    this.detail,
    this.icon = Icons.check_circle_outline,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
        decoration: BoxDecoration(
          color: const Color(0x1400E5A0),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x4D00E5A0)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: MusikaColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: MusikaColors.accent,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      detail!,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        height: 1.45,
                        color: MusikaColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}

/// "New to Musika? Join Musika" style footer link.
class AuthFooterLink extends StatelessWidget {
  final String prompt;
  final String action;
  final String target;
  const AuthFooterLink({super.key, required this.prompt, required this.action, required this.target});

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(
            prompt,
            style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: MusikaColors.muted),
          ),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => context.go(target),
              child: Text(
                action,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: MusikaColors.accent,
                ),
              ),
            ),
          ),
        ],
      );
}

/// Full-width mint submit button used on the auth pages.
class AuthSubmit extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final Key? buttonKey;
  final bool outlined;
  const AuthSubmit({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.buttonKey,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: MusikaColors.accentInk),
          )
        : Text(label);

    if (outlined) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          key: buttonKey,
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
          ),
          child: child,
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: accentGlow(opacity: 0.30, blur: 30),
      ),
      child: ElevatedButton(
        key: buttonKey,
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
        ),
        child: child,
      ),
    );
  }
}

/// Password field with a show/hide toggle.
class AuthPasswordField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Key? fieldKey;
  final String? hint;

  const AuthPasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.textInputAction,
    this.onSubmitted,
    this.fieldKey,
    this.hint,
  });

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) => AuthField(
        label: widget.label,
        child: TextField(
          key: widget.fieldKey,
          controller: widget.controller,
          obscureText: _obscured,
          textInputAction: widget.textInputAction,
          onSubmitted: widget.onSubmitted,
          style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text),
          decoration: InputDecoration(
            hintText: widget.hint,
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscured = !_obscured),
              icon: Icon(
                _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 17,
                color: MusikaColors.muted2,
              ),
              tooltip: _obscured ? 'Show password' : 'Hide password',
            ),
          ),
        ),
      );
}