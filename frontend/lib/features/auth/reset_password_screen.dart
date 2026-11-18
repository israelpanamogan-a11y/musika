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
        eyebrow: 'You\'re all set.',
        card: AuthCard(
          title: 'Password updated',
          subtitle:
              'Your password has been changed and you are signed in.\nOther devices were signed out.',
          children: [
            const AuthNotice(title: 'You\'re all set.'),
            const SizedBox(height: 22),
            AuthSubmit(
              label: 'Go to dashboard',
              onPressed: () => context.go('/dashboard'),
            ),
          ],
        ),
      );
    }

    return AuthSplit(
      eyebrow: 'Almost there.',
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
