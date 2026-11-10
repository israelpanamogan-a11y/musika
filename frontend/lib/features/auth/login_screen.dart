import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/widgets/musika_widgets.dart';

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
    setState(() { _busy = true; _error = null; });
    try {
      await ref.read(authProvider.notifier).login(_email.text, _password.text);
      if (mounted) context.go('/dashboard');
    } catch (e) {
      String msg;
      if (e is ApiException) {
        msg = e.message;
      } else if (e is DioException) {
        msg = parseDioError(e).message;
      } else {
        msg = 'Couldn\'t log in. Please try again.';
      }
      setState(() => _error = msg);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        maxWidth: 440,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Welcome back', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(height: 6),
                const Text('Log in to find your mix.', style: TextStyle(color: Color(0xFF9BA5A0))),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0x22E5484D), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE5484D))),
                    child: Text(_error!, style: const TextStyle(color: Color(0xFFFF9296))),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('loginEmail'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('loginPassword'),
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  key: const Key('loginSubmit'),
                  onPressed: _busy ? null : _submit,
                  child: _busy ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Log in'),
                ),
                const SizedBox(height: 10),
                Wrap(alignment: WrapAlignment.center, children: [
                  const Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Text('New here? ', style: TextStyle(color: Color(0xFF9BA5A0)))),
                  TextButton(onPressed: () => context.go('/signup'), child: const Text('Create an account')),
                ]),
                Center(child: TextButton(onPressed: () => context.go('/forgot-password'), child: const Text('Forgot your password?'))),
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0x1435D97E), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0x5535D97E))),
                  child: const Text('Demo accounts (password: password123): luna@musika.ph (musician) • sunset@bar.ph (client) • star@label.ph (recruiter)', style: TextStyle(color: Color(0xFF9BA5A0), fontSize: 12.5)),
                ),
              ]),
            ),
          ),
        ),
      );
}
