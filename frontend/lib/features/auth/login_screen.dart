import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/theme/musika_theme.dart';
import 'widgets/auth_split.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).login(_email.text, _password.text);
      if (mounted) context.go('/dashboard');
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } catch (_) {
      setState(() => _error = 'Couldn\'t log in. Please try again.');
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
          title: 'Welcome back',
          subtitle: 'Log in to find your mix.',
          footer: const AuthFooterLink(
            prompt: 'New to Musika?',
            action: 'Join Musika',
            target: '/signup',
          ),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthField(
                    label: 'Email',
                    child: TextFormField(
                      key: const Key('loginEmail'),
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
                    label: 'Password',
                    fieldKey: const Key('loginPassword'),
                    controller: _password,
                    hint: 'Your password',
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => context.go('/forgot-password'),
                  child: const Text(
                    'Forgot your password?',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      color: MusikaColors.accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              AuthError(message: _error!),
            ],
            const SizedBox(height: 20),
            AuthSubmit(
              buttonKey: const Key('loginSubmit'),
              label: 'Log in',
              busy: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      );
}
