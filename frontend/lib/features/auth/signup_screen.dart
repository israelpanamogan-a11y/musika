import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/widgets/musika_widgets.dart';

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
    setState(() { _busy = true; _error = null; });
    try {
      await ref.read(authProvider.notifier).signup(
            role: _role,
            name: _name.text,
            email: _email.text,
            password: _password.text,
            location: _location.text,
          );
      if (mounted) context.go('/dashboard');
    } catch (e) {
      String msg;
      if (e is ApiException) {
        msg = e.message;
      } else if (e is DioException) {
        msg = parseDioError(e).message;
      } else {
        msg = 'Couldn\'t sign up. Please try again.';
      }
      setState(() => _error = msg);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        maxWidth: 520,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Join Musika', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(height: 6),
                const Text('Good music. Great people. Find your mix.', style: TextStyle(color: Color(0xFF9BA5A0))),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0x22E5484D), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE5484D))),
                    child: Text(_error!, style: const TextStyle(color: Color(0xFFFF9296))),
                  ),
                ],
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: const Key('signupRole'),
                  initialValue: _role,
                  decoration: const InputDecoration(labelText: 'I am a…'),
                  items: const [
                    DropdownMenuItem(value: 'musician', child: Text('Musician')),
                    DropdownMenuItem(value: 'client', child: Text('Client / Venue')),
                    DropdownMenuItem(value: 'recruiter', child: Text('Recruiter / Label')),
                  ],
                  onChanged: (v) => setState(() => _role = v ?? 'musician'),
                ),
                const SizedBox(height: 6),
                Text(
                  _role == 'musician' ? 'Find gigs and get booked.' : (_role == 'client' ? 'Post gigs and hire musicians.' : 'Discover and invite talent.'),
                  style: const TextStyle(color: Color(0xFF6F7A75), fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signupName'),
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Name or stage name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signupEmail'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signupPassword'),
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password (at least 8 characters)'),
                  validator: (v) => (v == null || v.length < 8) ? 'Password must be at least 8 characters' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('signupLocation'),
                  controller: _location,
                  decoration: const InputDecoration(labelText: 'Location (e.g., Manila, Cebu)'),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  key: const Key('signupSubmit'),
                  onPressed: _busy ? null : _submit,
                  child: _busy ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Create account'),
                ),
                const SizedBox(height: 10),
                Wrap(alignment: WrapAlignment.center, children: [
                  const Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Text('Already have an account? ', style: TextStyle(color: Color(0xFF9BA5A0)))),
                  TextButton(onPressed: () => context.go('/login'), child: const Text('Log in')),
                ]),
              ]),
            ),
          ),
        ),
      );
}
