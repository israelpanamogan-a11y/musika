import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/api/photo_service.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/photo_row.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _name = TextEditingController();
  final _location = TextEditingController();
  final _genres = TextEditingController();
  final _bio = TextEditingController();
  final _rate = TextEditingController();
  final _demo = TextEditingController();
  bool _available = true;
  bool _busy = false;
  bool _photoBusy = false;
  String? _error;
  String? _ok;
  String? _photoUrl;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _genres.dispose();
    _bio.dispose();
    _rate.dispose();
    _demo.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final res = await ref.read(dioProvider).get('/profile/me');
      final m = Musician.fromJson(res.data as Map<String, dynamic>);
      _name.text = m.name;
      _location.text = m.location;
      _genres.text = m.genres.join(', ');
      _bio.text = m.bio;
      _rate.text = m.rateMin.toStringAsFixed(m.rateMin % 1 == 0 ? 0 : 2);
      _demo.text = m.demoLink ?? '';
      setState(() {
        _available = m.available;
        _photoUrl = m.photoUrl;
        _loaded = true;
      });
    } on DioException catch (e) {
      setState(() { _error = parseDioError(e).message; _loaded = true; });
    }
  }

  Future<void> _save() async {
    setState(() { _busy = true; _error = null; _ok = null; });
    try {
      final genres = _genres.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      await ref.read(dioProvider).put('/profile/me', data: {
        'name': _name.text.trim(),
        'location': _location.text.trim(),
        'genres': genres,
        'bio': _bio.text,
        'rate_min': _rate.text.trim(),
        'available': _available,
        'demo_link': _demo.text.trim().isEmpty ? null : _demo.text.trim(),
      });
      await ref.read(authProvider.notifier).refreshUser();
      setState(() => _ok = 'Profile saved.');
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Upload (or replace) the profile photo.
  Future<void> _pickPhoto() async {
    setState(() { _photoBusy = true; _error = null; _ok = null; });
    final outcome = await ref.read(photoServiceProvider).pickAndUpload();
    if (!mounted) return;
    if (outcome.cancelled) {
      setState(() => _photoBusy = false);
      return;
    }
    if (outcome.error != null) {
      setState(() { _photoBusy = false; _error = outcome.error; });
      return;
    }
    setState(() { _photoUrl = outcome.photoUrl; _photoBusy = false; _ok = 'Photo updated.'; });
    await ref.read(authProvider.notifier).refreshUser();
  }

  /// Remove the profile photo.
  Future<void> _removePhoto() async {
    setState(() { _photoBusy = true; _error = null; _ok = null; });
    final outcome = await ref.read(photoServiceProvider).remove();
    if (!mounted) return;
    setState(() {
      _photoBusy = false;
      if (outcome.error != null) {
        _error = outcome.error;
      } else {
        _photoUrl = null;
        _ok = 'Photo removed.';
      }
    });
    await ref.read(authProvider.notifier).refreshUser();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const LoadingView();
    return pagePadding(
      maxWidth: 620,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('My profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white, letterSpacing: -0.4)),
            const SizedBox(height: 4),
            const Text('This is how venues see you. Keep it fresh!', style: TextStyle(color: Color(0xFF8B9691))),
            if (_error != null) ...[const SizedBox(height: 12), Text(_error!, style: const TextStyle(color: Color(0xFFFF9296)))],
            if (_ok != null) ...[const SizedBox(height: 12), Text(_ok!, style: const TextStyle(color: Color(0xFF5CF0BC), fontWeight: FontWeight.w700))],
            const SizedBox(height: 18),
            PhotoRow(
              photoUrl: _photoUrl,
              name: _name.text.isEmpty ? '?' : _name.text,
              busy: _photoBusy,
              onUpload: _pickPhoto,
              onRemove: _photoUrl == null ? null : _removePhoto,
            ),
            const SizedBox(height: 20),
            TextField(key: const Key('profileName'), controller: _name, decoration: const InputDecoration(labelText: 'Name / stage name')),
            const SizedBox(height: 12),
            TextField(controller: _location, decoration: const InputDecoration(labelText: 'Location')),
            const SizedBox(height: 12),
            TextField(controller: _genres, decoration: const InputDecoration(labelText: 'Genres (comma separated, e.g., Acoustic, Pop)')),
            const SizedBox(height: 12),
            TextField(controller: _bio, maxLines: 4, decoration: const InputDecoration(labelText: 'Bio')),
            const SizedBox(height: 12),
            TextField(controller: _rate, keyboardType: TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Rate from (₱)', prefixText: '₱')),
            const SizedBox(height: 12),
            TextField(controller: _demo, decoration: const InputDecoration(labelText: 'Demo link (YouTube, SoundCloud…)')),
            SwitchListTile(value: _available, onChanged: (v) => setState(() => _available = v), title: const Text('Available for gigs', style: TextStyle(color: Colors.white)), activeThumbColor: const Color(0xFF00E5A0)),
            const SizedBox(height: 8),
            ElevatedButton(key: const Key('profileSave'), onPressed: _busy ? null : _save, child: Text(_busy ? 'Saving…' : 'Save profile')),
          ]),
        ),
      ),
    );
  }
}
