import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/theme/musika_theme.dart';
import 'widgets/auth_split.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _location = TextEditingController();
  String _role = 'musician';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).signup(
            role: _role,
            name: _name.text,
            email: _email.text,
            password: _password.text,
            location: _location.text,
          );
      if (mounted) context.go('/dashboard');
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } catch (_) {
      setState(() => _error = 'Couldn\'t create the account. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AuthSplit(
        eyebrow: 'Join Musika',
        card: AuthCard(
          title: 'Join Musika',
          subtitle: 'Already have an account?',
          subtitleLink: 'Log in',
          subtitleLinkTarget: '/login',
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthField(
                    label: 'I am a...',
                    child: _RolePicker(
                      value: _role,
                      onChanged: (v) => setState(() => _role = v),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthField(
                    label: 'Name or stage name',
                    child: TextFormField(
                      key: const Key('signupName'),
                      controller: _name,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text),
                      decoration: const InputDecoration(hintText: 'Your name'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthField(
                    label: 'Email',
                    child: TextFormField(
                      key: const Key('signupEmail'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text),
                      decoration: const InputDecoration(hintText: 'you@example.com'),
                      validator: (v) {
                        final value = v?.trim() ?? '';
                        if (value.isEmpty) return 'Enter your email';
                        if (!value.contains('@') || value.contains(' ')) return 'Enter a valid email';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthField(
                    label: 'City or region',
                    child: TextFormField(
                      key: const Key('signupLocation'),
                      controller: _location,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text),
                      decoration: const InputDecoration(hintText: 'Location (e.g., Manila, Cebu)'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthPasswordField(
                    label: 'Password',
                    fieldKey: const Key('signupPassword'),
                    controller: _password,
                    hint: 'Password (at least 8 characters)',
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              AuthError(message: _error!),
            ],
            const SizedBox(height: 22),
            AuthSubmit(
              buttonKey: const Key('signupSubmit'),
              label: 'Create account',
              busy: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      );
}

/// Three side-by-side role cards, as in the reference — the selected one
/// carries the mint border and tint.
class _RolePicker extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _RolePicker({required this.value, required this.onChanged});

  static const _roles = <(String, String, String)>[
    ('musician', 'Musician', 'Find gigs'),
    ('client', 'Client / Venue', 'Post gigs'),
    ('recruiter', 'Recruiter / Label', 'Send invites'),
  ];

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          key: const Key('signupRole'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < _roles.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _RoleCard(
                  value: _roles[i].$1,
                  label: _roles[i].$2,
                  hint: _roles[i].$3,
                  selected: value == _roles[i].$1,
                  onTap: () => onChanged(_roles[i].$1),
                ),
              ),
            ],
          ],
        ),
      );
}

class _RoleCard extends StatelessWidget {
  final String value;
  final String label;
  final String hint;
  final bool selected;
  final VoidCallback onTap;
  const _RoleCard({
    required this.value,
    required this.label,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF0D2A22) : MusikaColors.bgSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? MusikaColors.accent : MusikaColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: selected ? MusikaColors.accent : MusikaColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    height: 1.2,
                    color: MusikaColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}