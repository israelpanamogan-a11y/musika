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
        linkLabel: 'Find gigs and get booked.',
        linkTarget: '/gigs',
        card: AuthCard(
          title: 'Join Musika',
          footer: const AuthFooterLink(
            prompt: 'Already have an account?',
            action: 'Log in',
            target: '/login',
          ),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthField(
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
                  AuthField(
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
                  AuthField(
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
                  AuthPasswordField(
                    label: 'Password (at least 8 characters)',
                    fieldKey: const Key('signupPassword'),
                    controller: _password,
                    hint: 'Create a password',
                  ),
                  const SizedBox(height: 14),
                  AuthField(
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
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              AuthError(message: _error!),
            ],
            const SizedBox(height: 20),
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