import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/theme/musika_theme.dart';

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
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth > 880;

        final card = _formCard();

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
                  const Expanded(child: _JoinPitch()),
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

  Widget _formCard() => Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: const Color(0xFF141816),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MusikaColors.border),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Join Musika',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                  color: MusikaColors.text,
                ),
              ),
              const SizedBox(height: 22),

              _Field(
                label: 'I am a…',
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: MusikaColors.bgSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: MusikaColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      key: const Key('signupRole'),
                      value: _role,
                      isExpanded: true,
                      isDense: true,
                      dropdownColor: MusikaColors.panel,
                      borderRadius: BorderRadius.circular(10),
                      icon: const Icon(Icons.expand_more, size: 17, color: MusikaColors.muted),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        color: MusikaColors.text,
                        overflow: TextOverflow.ellipsis,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'musician', child: Text('Musician')),
                        DropdownMenuItem(value: 'client', child: Text('Client / Venue')),
                        DropdownMenuItem(value: 'recruiter', child: Text('Recruiter / Label')),
                      ],
                      onChanged: (v) => setState(() => _role = v ?? 'musician'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              _Field(
                label: 'Name or stage name',
                child: TextFormField(
                  key: const Key('signupName'),
                  controller: _name,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text),
                  decoration: const InputDecoration(
                    hintText: 'Your name',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                ),
              ),
              const SizedBox(height: 14),

              _Field(
                label: 'Email',
                child: TextFormField(
                  key: const Key('signupEmail'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text),
                  decoration: const InputDecoration(
                    hintText: 'you@example.com',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                  ),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty) return 'Enter your email';
                    if (!value.contains('@') || value.contains(' ')) return 'Enter a valid email';
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 14),

              _Field(
                label: 'Password (at least 8 characters)',
                child: TextFormField(
                  key: const Key('signupPassword'),
                  controller: _password,
                  obscureText: true,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text),
                  decoration: const InputDecoration(
                    hintText: 'Create a password',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                  ),
                  validator: (v) => (v == null || v.length < 8) ? 'Use at least 8 characters' : null,
                ),
              ),
              const SizedBox(height: 14),

              _Field(
                label: 'Location (e.g., Manila, Cebu)',
                child: TextFormField(
                  key: const Key('signupLocation'),
                  controller: _location,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: MusikaColors.text),
                  decoration: const InputDecoration(
                    hintText: 'City or region',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                  ),
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0x22E5484D),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE5484D)),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: Color(0xFFFF9296)),
                  ),
                ),
              ],

              const SizedBox(height: 20),
              ElevatedButton(
                key: const Key('signupSubmit'),
                onPressed: _busy ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: MusikaColors.accent,
                  foregroundColor: MusikaColors.accentInk,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
                ),
                child: _busy
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: MusikaColors.accentInk))
                    : const Text('Create account'),
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  const Text(
                    'Already have an account?',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.muted),
                  ),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => context.go('/login'),
                      child: const Text(
                        'Log in',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: MusikaColors.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

/// A form field with its label sitting ABOVE the input.
class _Field extends StatelessWidget {
  final String label;
  final Widget child;
  const _Field({required this.label, required this.child});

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

/// The marketing column beside the join form.
class _JoinPitch extends StatelessWidget {
  const _JoinPitch();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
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
          ),
          const SizedBox(height: 20),
          const Text(
            'A home for people who make music.\nAnd the people who hire them.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              height: 1.6,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 18),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => context.go('/gigs'),
              child: const Text(
                'Find gigs and get booked.',
                style: TextStyle(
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
