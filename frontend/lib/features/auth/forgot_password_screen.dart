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
        headline: 'Check your inbox.',
        description: 'We sent a password reset link to your inbox.\nIt expires in 60 minutes and can be used once.',
        linkLabel: 'Back to log in',
        linkTarget: '/login',
        card: AuthCard(
          title: 'Link sent',
          subtitle: 'We sent a password reset link to the address you entered.',
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0x1F00E5A0),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0x5535D97E)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_outline, size: 17, color: Color(0xFF5CF0BC)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'If the email is registered, a reset link is on its way. It expires in 60 minutes and can be used once.',
                      style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, height: 1.5, color: Color(0xFF5CF0BC)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AuthSubmit(
              label: 'Back to log in',
              onPressed: () => context.go('/login'),
            ),
          ],
        ),
      );
    }

    return AuthSplit(
      headline: 'Locked out?',
      description: 'It happens. Enter your email and we\'ll send you a link\nto set a new password.',
      linkLabel: 'Back to log in',
      linkTarget: '/login',
      card: AuthCard(
        title: 'Reset your password',
        subtitle: 'We\'ll email you a link to choose a new one.',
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
