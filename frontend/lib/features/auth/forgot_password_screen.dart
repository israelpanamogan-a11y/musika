import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/theme/musika_theme.dart';
import 'widgets/auth_split.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).forgotPassword(_email.text);
      setState(() => _sent = true);
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } catch (_) {
      setState(() => _error = 'Couldn\'t send the reset email. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return AuthSplit(
        eyebrow: 'Link sent',
        card: AuthCard(
          title: 'Check your inbox.',
          subtitle: 'If that address is registered, the link is on its way.',
          children: [
            const AuthNotice(
              title: 'Link sent',
              detail: 'If the email is registered, a reset link is on its way. It expires in 60 minutes and can be used once.',
              icon: Icons.mail_outline,
            ),
            const SizedBox(height: 22),
            AuthSubmit(
              label: 'Back to log in',
              outlined: true,
              onPressed: () => context.go('/login'),
            ),
          ],
        ),
      );
    }

    return AuthSplit(
      eyebrow: 'Locked out?',
      card: AuthCard(
        title: 'Reset your password',
        subtitle: 'Locked out? We\'ll email you a link to choose a new one.',
        footer: const AuthFooterLink(
          prompt: 'Remembered it?',
          action: 'Log in',
          target: '/login',
        ),
        children: [
          Form(
            key: _formKey,
            child: AuthField(
              label: 'Email',
              child: TextFormField(
                key: const Key('forgotEmail'),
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
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            AuthError(message: _error!),
          ],
          const SizedBox(height: 20),
          AuthSubmit(
            buttonKey: const Key('forgotSubmit'),
            label: 'Send reset link',
            busy: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
