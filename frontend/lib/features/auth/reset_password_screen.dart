import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import 'widgets/auth_split.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  final String? token;
  const ResetPasswordScreen({super.key, this.token});

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _done = false;
  String? _error;

  String? get _token {
    final fromQuery = Uri.base.queryParameters['token'];
    if (fromQuery != null && fromQuery.isNotEmpty) return fromQuery;
    return widget.token;
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_password.text != _confirm.text) {
      setState(() => _error = 'Passwords don\'t match.');
      return;
    }
    if (_password.text.length < 8) {
      setState(() => _error = 'Use at least 8 characters.');
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).resetPassword(_token ?? '', _password.text);
      setState(() => _done = true);
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } catch (_) {
      setState(() => _error = 'Couldn\'t reset your password. The link may have expired.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return AuthSplit(
        headline: 'You\'re all set.',
        description: 'Your new password is saved and you\'re logged in.\nAny other sessions were signed out for safety.',
        linkLabel: 'Find gigs and get booked.',
        linkTarget: '/gigs',
        card: AuthCard(
          title: 'Password updated',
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
                      'Your password has been changed and you are signed in. Other devices were signed out.',
                      style: TextStyle(fontFamily: 'Inter', fontSize: 12.5, height: 1.5, color: Color(0xFF5CF0BC)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AuthSubmit(
              label: 'Go to dashboard',
              onPressed: () => context.go('/dashboard'),
            ),
          ],
        ),
      );
    }

    return AuthSplit(
      headline: 'Almost there.',
      description: 'Pick a new password for your Musika account.\nReset links work once and expire after 60 minutes.',
      linkLabel: 'Back to log in',
      linkTarget: '/login',
      card: AuthCard(
        title: 'Choose a new password',
        subtitle: 'Use at least 8 characters.',
        footer: const AuthFooterLink(
          prompt: 'Changed your mind?',
          action: 'Log in',
          target: '/login',
        ),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthPasswordField(
                  label: 'New password',
                  fieldKey: const Key('resetPassword'),
                  controller: _password,
                  hint: 'Create a password',
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),
                AuthPasswordField(
                  label: 'Re-enter new password',
                  fieldKey: const Key('resetConfirm'),
                  controller: _confirm,
                  hint: 'Repeat your new password',
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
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
            buttonKey: const Key('resetSubmit'),
            label: 'Set new password',
            busy: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
