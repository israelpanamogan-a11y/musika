/// Your own profile: the details venues see, and a live preview of the card
/// they will see on the Musicians page.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/api/photo_service.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';
import '../../core/widgets/pricing_widgets.dart';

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
    // The preview on the right updates as you type.
    for (final c in [_name, _location, _genres, _bio, _rate, _demo]) {
      c.addListener(_onFieldChanged);
    }
    _load();
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in [_name, _location, _genres, _bio, _rate, _demo]) {
      c.removeListener(_onFieldChanged);
    }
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
      _rate.text = _formatThousands(
        m.rateMin.toStringAsFixed(m.rateMin % 1 == 0 ? 0 : 2),
      );
      _demo.text = m.demoLink ?? '';
      setState(() {
        _available = m.available;
        _photoUrl = m.photoUrl;
        _loaded = true;
      });
    } on DioException catch (e) {
      setState(() {
        _error = parseDioError(e).message;
        _loaded = true;
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
      _ok = null;
    });
    try {
      final genres =
          _genres.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      final role = ref.read(authProvider).valueOrNull?.user?.role ?? 'musician';
      await ref.read(dioProvider).put('/profile/me', data: {
        'name': _name.text.trim(),
        'location': _location.text.trim(),
        'bio': _bio.text,
        // Artist-only fields are not sent by a venue or a label.
        if (role == 'musician') ...{
          'genres': genres,
          // The field shows "3,000"; the API wants a plain number.
          'rate_min': _rate.text.replaceAll(',', '').trim(),
          'available': _available,
          'demo_link': _demo.text.trim().isEmpty ? null : _demo.text.trim(),
        },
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
    setState(() {
      _photoBusy = true;
      _error = null;
      _ok = null;
    });
    final outcome = await ref.read(photoServiceProvider).pickAndUpload();
    if (!mounted) return;
    if (outcome.cancelled) {
      setState(() => _photoBusy = false);
      return;
    }
    if (outcome.error != null) {
      setState(() {
        _photoBusy = false;
        _error = outcome.error;
      });
      return;
    }
    setState(() {
      _photoUrl = outcome.photoUrl;
      _photoBusy = false;
      _ok = 'Photo updated.';
    });
    await ref.read(authProvider.notifier).refreshUser();
  }

  /// Remove the profile photo.
  Future<void> _removePhoto() async {
    setState(() {
      _photoBusy = true;
      _error = null;
      _ok = null;
    });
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
    final narrow = isPhone(context) || isTablet(context);
    final role = ref.watch(authProvider).valueOrNull?.user?.role ?? 'musician';
    final isArtist = role == 'musician';

    return pagePadding(
      maxWidth: 820,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHead(
            eyebrow: 'Your profile',
            title: 'My profile',
            subtitle: isArtist
                ? 'This is how venues see you. Keep it fresh!'
                : 'This is how musicians see you.',
            titleSize: 44,
            padding: const EdgeInsets.only(bottom: 26),
          ),
          if (isArtist) ...[
            const FreeForMusiciansBadge(),
            const SizedBox(height: 18),
          ],
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: Color(0xFFFF9296))),
            const SizedBox(height: 10),
          ],
          if (_ok != null) ...[
            Text(_ok!, style: const TextStyle(color: Color(0xFF5CF0BC), fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
          ],
          if (!isArtist)
            // A venue or a label is not an artist: the reference design gives
            // them name, location, role and about, with no preview card.
            _OrgFormCard(
              role: role,
              name: _name,
              location: _location,
              bio: _bio,
              busy: _busy,
              photoBusy: _photoBusy,
              photoUrl: _photoUrl,
              onPickPhoto: _pickPhoto,
              onRemovePhoto: _removePhoto,
              onSave: _save,
            )
          else if (narrow)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FormCard(
                  name: _name,
                  location: _location,
                  genres: _genres,
                  bio: _bio,
                  rate: _rate,
                  demo: _demo,
                  available: _available,
                  busy: _busy,
                  photoBusy: _photoBusy,
                  photoUrl: _photoUrl,
                  onAvailableChanged: (v) => setState(() => _available = v),
                  onPickPhoto: _pickPhoto,
                  onRemovePhoto: _removePhoto,
                  onSave: _save,
                ),
                const SizedBox(height: 22),
                _PreviewCard(
                  name: _name.text,
                  location: _location.text,
                  genres: _genres.text,
                  bio: _bio.text,
                  rate: _rate.text,
                  available: _available,
                  photoUrl: _photoUrl,
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 63,
                  child: _FormCard(
                    name: _name,
                    location: _location,
                    genres: _genres,
                    bio: _bio,
                    rate: _rate,
                    demo: _demo,
                    available: _available,
                    busy: _busy,
                    photoBusy: _photoBusy,
                    photoUrl: _photoUrl,
                    onAvailableChanged: (v) => setState(() => _available = v),
                    onPickPhoto: _pickPhoto,
                    onRemovePhoto: _removePhoto,
                    onSave: _save,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 37,
                  child: _PreviewCard(
                    name: _name.text,
                    location: _location.text,
                    genres: _genres.text,
                    bio: _bio.text,
                    rate: _rate.text,
                    available: _available,
                    photoUrl: _photoUrl,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// The form card: photo, the fields, the availability switch and save.
class _FormCard extends StatelessWidget {
  final TextEditingController name;
  final TextEditingController location;
  final TextEditingController genres;
  final TextEditingController bio;
  final TextEditingController rate;
  final TextEditingController demo;
  final bool available;
  final bool busy;
  final bool photoBusy;
  final String? photoUrl;
  final ValueChanged<bool> onAvailableChanged;
  final VoidCallback onPickPhoto;
  final VoidCallback onRemovePhoto;
  final VoidCallback onSave;

  const _FormCard({
    required this.name,
    required this.location,
    required this.genres,
    required this.bio,
    required this.rate,
    required this.demo,
    required this.available,
    required this.busy,
    required this.photoBusy,
    required this.photoUrl,
    required this.onAvailableChanged,
    required this.onPickPhoto,
    required this.onRemovePhoto,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final narrow = isPhone(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- the photo ------------------------------------------------
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UserAvatar(photoUrl: photoUrl, name: name.text, radius: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton(
                            key: const Key('photoUpload'),
                            onPressed: photoBusy ? null : onPickPhoto,
                            child: Text(
                              photoUrl == null ? 'Upload photo' : 'Change photo',
                            ),
                          ),
                          if (photoUrl != null)
                            TextButton(
                              key: const Key('photoRemove'),
                              onPressed: photoBusy ? null : onRemovePhoto,
                              child: const Text('Remove'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        photoUrl == null
                            ? 'Add a photo so people recognise you.'
                            : 'JPEG, PNG or WebP · up to 2 MB.',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          color: MusikaColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Divider(height: 1),
            const SizedBox(height: 18),

            // --- the fields -----------------------------------------------
            _Field(
              label: 'Name / stage name',
              controller: name,
              fieldKey: const Key('profileName'),
            ),
            const SizedBox(height: 16),

            if (narrow)
              Column(
                children: [
                  _Field(label: 'Location', controller: location),
                  const SizedBox(height: 16),
                  _Field(
                    label: 'Genres',
                    controller: genres,
                    helper: 'Comma separated, e.g. Acoustic, Pop',
                  ),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: _Field(label: 'Location', controller: location),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 3,
                    child: _Field(
                      label: 'Genres',
                      controller: genres,
                      helper: 'Comma separated, e.g. Acoustic, Pop',
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),

            _Field(
              label: 'Bio',
              controller: bio,
              maxLines: 4,
              minLines: 4,
            ),
            const SizedBox(height: 16),

            if (narrow)
              Column(
                children: [
                  _Field(
                    label: 'Rate from (₱ / hr)',
                    controller: rate,
                    prefix: '₱',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 16),
                  _Field(
                    label: 'Demo link',
                    controller: demo,
                    helper: 'YouTube, SoundCloud…',
                  ),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: _Field(
                      label: 'Rate from (₱ / hr)',
                      controller: rate,
                      prefix: '₱',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      formatters: [_ThousandsFormatter()],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 5,
                    child: _Field(
                      label: 'Demo link',
                      controller: demo,
                      helper: 'YouTube, SoundCloud…',
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 18),

            // --- availability ----------------------------------------------
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: MusikaColors.bgSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MusikaColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Available for gigs',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Venues can invite you while this is on.',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            color: MusikaColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Switch(value: available, onChanged: onAvailableChanged),
                ],
              ),
            ),
            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('profileSave'),
                onPressed: busy ? null : onSave,
                child: Text(busy ? 'Saving…' : 'Save profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Groups a number with thousands separators: 3000 becomes "3,000".
String _formatThousands(String raw) {
  final clean = raw.replaceAll(',', '').trim();
  if (clean.isEmpty) return '';
  final parts = clean.split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return parts.length > 1 ? '$whole.${parts[1]}' : whole;
}

/// Keeps the rate field grouped as you type ("3,000").
class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = _formatThousands(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// A labelled field: the label sits above the input, with optional help
/// text underneath.
/// The profile form a venue or a label gets: name, location, role and about.
/// There is no artist preview and no artist-only field.
class _OrgFormCard extends StatelessWidget {
  final String role;
  final TextEditingController name;
  final TextEditingController location;
  final TextEditingController bio;
  final bool busy;
  final bool photoBusy;
  final String? photoUrl;
  final VoidCallback onPickPhoto;
  final VoidCallback onRemovePhoto;
  final VoidCallback onSave;

  const _OrgFormCard({
    required this.role,
    required this.name,
    required this.location,
    required this.bio,
    required this.busy,
    required this.photoBusy,
    required this.photoUrl,
    required this.onPickPhoto,
    required this.onRemovePhoto,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final roleLabel = switch (role) {
      'client' => 'Client / Venue',
      'recruiter' => 'Recruiter / Label',
      _ => role,
    };
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UserAvatar(photoUrl: photoUrl, name: name.text, radius: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton(
                            key: const Key('photoUpload'),
                            onPressed: photoBusy ? null : onPickPhoto,
                            child: Text(
                              photoUrl == null ? 'Upload photo' : 'Change photo',
                            ),
                          ),
                          if (photoUrl != null)
                            TextButton(
                              key: const Key('photoRemove'),
                              onPressed: photoBusy ? null : onRemovePhoto,
                              child: const Text('Remove'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        photoUrl == null
                            ? 'Add a photo so people recognise you.'
                            : 'JPEG, PNG or WebP · up to 2 MB.',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          color: MusikaColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _Field(
              label: 'Name or venue',
              controller: name,
              fieldKey: const Key('profileName'),
            ),
            const SizedBox(height: 16),
            if (isPhone(context))
              Column(
                children: [
                  _Field(label: 'Location', controller: location),
                  const SizedBox(height: 16),
                  _RoleField(label: roleLabel),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: _Field(label: 'Location', controller: location),
                  ),
                  const SizedBox(width: 14),
                  Expanded(flex: 3, child: _RoleField(label: roleLabel)),
                ],
              ),
            const SizedBox(height: 16),
            _Field(
              label: 'About',
              controller: bio,
              maxLines: 5,
              minLines: 5,
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: busy ? null : onSave,
                child: Text(busy ? 'Saving...' : 'Save profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A read-only field that shows the account role, like the reference's
/// disabled select.
class _RoleField extends StatelessWidget {
  final String label;
  const _RoleField({required this.label});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Role',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: MusikaColors.bgSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MusikaColors.border),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: MusikaColors.text,
              ),
            ),
          ),
        ],
      );
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? helper;
  final int maxLines;
  final int minLines;
  final String? prefix;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final Key? fieldKey;

  const _Field({
    required this.label,
    required this.controller,
    this.helper,
    this.maxLines = 1,
    this.minLines = 1,
    this.prefix,
    this.keyboardType,
    this.formatters,
    this.fieldKey,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            color: MusikaColors.muted,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          key: fieldKey,
          controller: controller,
          maxLines: maxLines,
          minLines: minLines,
          keyboardType: keyboardType,
          inputFormatters: formatters,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 14.5,
            color: Colors.white,
          ),
          decoration: InputDecoration(
            prefixText: prefix,
            prefixStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14.5,
              color: MusikaColors.muted,
            ),
            hintText: hintFor(label),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 7),
          Text(
            helper!,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: MusikaColors.muted,
            ),
          ),
        ],
      ],
    );
  }

  static String hintFor(String label) => switch (label) {
        'Name / stage name' => 'Your stage name',
        'Location' => 'City',
        'Genres' => 'Acoustic, Pop',
        'Bio' => 'Tell venues what you play',
        'Rate from (₱ / hr)' => '3000',
        'Demo link' => 'https://…',
        _ => '',
      };
}

/// The live preview of the musician card.
class _PreviewCard extends StatelessWidget {
  final String name;
  final String location;
  final String genres;
  final String bio;
  final String rate;
  final bool available;
  final String? photoUrl;

  const _PreviewCard({
    required this.name,
    required this.location,
    required this.genres,
    required this.bio,
    required this.rate,
    required this.available,
    required this.photoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final genreList = genres
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final rateValue = double.tryParse(rate.replaceAll(',', '').trim()) ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('Preview'),
        const SizedBox(height: 14),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    UserAvatar(photoUrl: photoUrl, name: name, radius: 16),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name.isEmpty ? 'Your name' : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: MusikaColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  [
                    if (location.trim().isNotEmpty) location.trim(),
                    if (genreList.isNotEmpty) genreList.take(3).join(', '),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: MusikaColors.muted2,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  bio.trim().isEmpty ? 'Independent musician on Musika.' : bio.trim(),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  available ? 'Available for gigs' : 'Currently booked',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: available ? MusikaColors.accent : MusikaColors.muted2,
                  ),
                ),
                const SizedBox(height: 12),
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: formatPeso(rateValue),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: MusikaColors.text,
                        ),
                      ),
                      const TextSpan(
                        text: ' / hr',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          color: MusikaColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'This is how your card appears on the Musicians page.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            height: 1.5,
            color: MusikaColors.muted,
          ),
        ),
      ],
    );
  }
}
