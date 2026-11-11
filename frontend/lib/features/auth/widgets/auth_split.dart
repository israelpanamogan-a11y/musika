import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/musika_theme.dart';

/// Split-screen layout shared by every authentication page:
/// a marketing column on the left, the form card on the right.
class AuthSplit extends StatelessWidget {
  final Widget card;
  final String? headline;
  final String? description;
  final String? linkLabel;
  final String? linkTarget;

  const AuthSplit({
    super.key,
    required this.card,
    this.headline,
    this.description,
    this.linkLabel,
    this.linkTarget,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth > 880;

        if (!wide) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: card,
              ),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 56),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _Pitch(
                      headline: headline,
                      description: description,
                      linkLabel: linkLabel,
                      linkTarget: linkTarget,
                    ),
                  ),
                  const SizedBox(width: 48),
                  SizedBox(width: 400, child: card),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The marketing column beside the form.
class _Pitch extends StatelessWidget {
  final String? headline;
  final String? description;
  final String? linkLabel;
  final String? linkTarget;

  const _Pitch({this.headline, this.description, this.linkLabel, this.linkTarget});

  @override
  Widget build(BuildContext context) {
    final isDefault = headline == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isDefault)
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Good music.\n'),
                const TextSpan(text: 'Great people.\n'),
                const TextSpan(
                  text: 'Find your mix.',
                  style: TextStyle(color: MusikaColors.accent),
                ),
              ],
            ),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 36,
              fontWeight: FontWeight.w600,
              letterSpacing: -1.2,
              color: MusikaColors.text,
              height: 1.08,
            ),
          )
        else
          Text(
            headline!,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 36,
              fontWeight: FontWeight.w600,
              letterSpacing: -1.2,
              color: MusikaColors.text,
              height: 1.08,
            ),
          ),
        const SizedBox(height: 20),
        Text(
          description ??
              'A home for people who make music.\nAnd the people who hire them.',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.5,
            height: 1.6,
            color: MusikaColors.muted,
          ),
        ),
        if (linkLabel != null && linkTarget != null) ...[
          const SizedBox(height: 18),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => context.go(linkTarget!),
              child: Text(
                linkLabel!,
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
      ],
    );
  }
}

/// The dark form card used by the auth pages.
class AuthCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? footer;

  const AuthCard({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.footer,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: const Color(0xFF141816),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MusikaColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 21,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
                color: MusikaColors.text,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.5,
                  color: MusikaColors.muted,
                ),
              ),
            ],
            const SizedBox(height: 22),
            ...children,
            if (footer != null) ...[
              const SizedBox(height: 16),
              footer!,
            ],
          ],
        ),
      );
}

/// A form field with its label sitting ABOVE the input.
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
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 6),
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
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0x22E5484D),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5484D)),
        ),
        child: Text(
          message,
          style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: Color(0xFFFF9296)),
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
            style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.muted),
          ),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => context.go(target),
              child: Text(
                action,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: MusikaColors.accent,
                ),
              ),
            ),
          ),
        ],
      );
}

/// Full-width green submit button used on the auth pages.
class AuthSubmit extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final Key? buttonKey;
  const AuthSubmit({super.key, required this.label, required this.onPressed, this.busy = false, this.buttonKey});

  @override
  Widget build(BuildContext context) => ElevatedButton(
        key: buttonKey,
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: MusikaColors.accent,
          foregroundColor: MusikaColors.accentInk,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
        ),
        child: busy
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: MusikaColors.accentInk),
              )
            : Text(label),
      );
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
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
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
