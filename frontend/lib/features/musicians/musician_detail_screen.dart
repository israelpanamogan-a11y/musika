import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/decorations.dart';
import '../../core/widgets/musika_widgets.dart';

/// A musician's public profile, as a venue or label sees it: the headline
/// card, then About and Reviews beside the invite form.
class MusicianDetailScreen extends ConsumerStatefulWidget {
  final String musicianId;
  const MusicianDetailScreen({super.key, required this.musicianId});
  @override
  ConsumerState<MusicianDetailScreen> createState() => _MusicianDetailScreenState();
}

class _MusicianDetailScreenState extends ConsumerState<MusicianDetailScreen> {
  final _msg = TextEditingController();
  bool _inviting = false;
  String? _inviteMsg;
  bool _inviteOk = false;
  Future<Musician>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  void _load() {
    setState(() {
      _future = ref.read(dioProvider).get('/musicians/${widget.musicianId}').then((r) => Musician.fromJson(r.data as Map<String, dynamic>));
    });
  }

  Future<void> _invite() async {
    setState(() {
      _inviting = true;
      _inviteMsg = null;
    });
    try {
      await ref.read(dioProvider).post('/invites', data: {'musician_id': widget.musicianId, 'message': _msg.text.trim()});
      setState(() {
        _inviteOk = true;
        _inviteMsg = 'Invite sent — see "Invites" for status.';
      });
    } on DioException catch (e) {
      setState(() {
        _inviteOk = false;
        _inviteMsg = parseDioError(e).message;
      });
    } finally {
      if (mounted) {
        setState(() => _inviting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull?.user;
    return pagePadding(
      child: FutureBuilder<Musician>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView(label: 'Loading musician...');
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(message: snap.error is DioException ? parseDioError(snap.error! as DioException).message : 'Musician not found.', onRetry: _load);
          }
          final m = snap.data!;
          final canInvite = user?.role == 'recruiter';

          final about = _AboutCard(musician: m);
          final reviews = _ReviewsCard(musician: m);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BackLink(label: 'Back to musicians', onTap: () => context.go('/musicians')),
              const SizedBox(height: 16),
              _HeaderCard(musician: m),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, c) {
                  if (!canInvite) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [about, const SizedBox(height: 20), reviews],
                    );
                  }
                  final invite = _InviteCard(
                    controller: _msg,
                    message: _inviteMsg,
                    ok: _inviteOk,
                    busy: _inviting,
                    onSend: _invite,
                  );
                  // The reference puts the form beside the two reading cards;
                  // on a narrow window it moves underneath them instead.
                  if (c.maxWidth < 700) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        about,
                        const SizedBox(height: 20),
                        invite,
                        const SizedBox(height: 20),
                        reviews,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: [about, const SizedBox(height: 20), reviews],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(flex: 4, child: invite),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The back link the reference opens the page with.
class _BackLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _BackLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          foregroundColor: MusikaColors.accent,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.arrow_back, size: 15, color: MusikaColors.accent),
            const SizedBox(width: 7),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: MusikaColors.accent,
              ),
            ),
          ],
        ),
      );
}

/// Rounded panel used by every card on the page.
BoxDecoration _panelDecoration() => BoxDecoration(
      color: MusikaColors.card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: MusikaColors.border),
    );

/// Avatar, name, trade and rate - the reference's profile headline.
class _HeaderCard extends StatelessWidget {
  final Musician musician;
  const _HeaderCard({required this.musician});

  @override
  Widget build(BuildContext context) {
    final m = musician;
    final identity = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        UserAvatar(photoUrl: m.photoUrl, name: m.name, radius: 40),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      m.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        height: 1.15,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (m.available) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: MusikaColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 7),
              Text(
                [m.location, if (m.genres.isNotEmpty) m.genres.take(3).join(', ')]
                    .where((s) => s.trim().isNotEmpty)
                    .join(' · '),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  color: MusikaColors.muted,
                ),
              ),
              if (m.available) ...[
                const SizedBox(height: 6),
                const Text(
                  'Available for gigs',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: MusikaColors.accent,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final rate = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: formatPeso(m.rateMin),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                  color: Colors.white,
                ),
              ),
              const TextSpan(
                text: ' /hr',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: MusikaColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (m.averageRating == null)
          const Text(
            'No reviews yet',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: MusikaColors.muted,
            ),
          )
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Stars(rating: m.averageRating!, size: 13),
              const SizedBox(width: 7),
              Text(
                '${m.averageRating!.toStringAsFixed(1)} · ${m.reviewCount} review${m.reviewCount == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: MusikaColors.muted,
                ),
              ),
            ],
          ),
      ],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
      decoration: _panelDecoration(),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                identity,
                const SizedBox(height: 18),
                Align(alignment: Alignment.centerLeft, child: rate),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: identity),
              const SizedBox(width: 16),
              rate,
            ],
          );
        },
      ),
    );
  }
}

/// Five stars, filled up to the rating.
class _Stars extends StatelessWidget {
  final double rating;
  final double size;
  const _Stars({required this.rating, this.size = 13});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= rating.round() ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: i <= rating.round()
                  ? const Color(0xFFF5A524)
                  : const Color(0xFF4A5550),
            ),
        ],
      );
}

/// "About" - the bio and the demo link.
class _AboutCard extends StatelessWidget {
  final Musician musician;
  const _AboutCard({required this.musician});

  @override
  Widget build(BuildContext context) {
    final m = musician;
    final demo = m.demoLink;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'About',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            m.bio.isEmpty ? 'No bio yet.' : m.bio,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              height: 1.7,
              color: MusikaColors.muted,
            ),
          ),
          if (demo != null && demo.isNotEmpty) ...[
            const SizedBox(height: 14),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Row(
                children: [
                  const Icon(Icons.play_arrow_rounded, size: 17, color: MusikaColors.accent),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      demo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: MusikaColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Reviews" - what past organizers said, initials only.
class _ReviewsCard extends StatelessWidget {
  final Musician musician;
  const _ReviewsCard({required this.musician});

  @override
  Widget build(BuildContext context) {
    final reviews = musician.reviews;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reviews',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          if (reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Reviews appear here after completed gigs.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.5,
                  color: MusikaColors.muted,
                ),
              ),
            )
          else
            for (final r in reviews)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UserAvatar(name: r.fromUserName ?? 'Organizer', radius: 15),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  r.fromUserName ?? 'Organizer',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _Stars(rating: r.rating.toDouble(), size: 12),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            r.comment,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              height: 1.5,
                              color: MusikaColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// The label-only invite form, lifted off the page with a mint border and
/// glow the way the reference draws it.
class _InviteCard extends StatelessWidget {
  final TextEditingController controller;
  final String? message;
  final bool ok;
  final bool busy;
  final VoidCallback onSend;

  const _InviteCard({
    required this.controller,
    required this.message,
    required this.ok,
    required this.busy,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0C201A), Color(0xFF0A1411)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MusikaColors.accent.withValues(alpha: 0.35)),
          boxShadow: accentGlow(opacity: 0.20, blur: 34),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Eyebrow('Invite this musician'),
            const SizedBox(height: 16),
            const Text(
              'Message (why now?)',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: MusikaColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('inviteMessage'),
              controller: controller,
              minLines: 4,
              maxLines: 6,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.5,
                color: Colors.white,
              ),
              decoration: InputDecoration(
                hintText: 'Tell them about the date, the venue and the fee.',
                filled: true,
                fillColor: const Color(0xFF0E1714),
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: MusikaColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: MusikaColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: MusikaColors.accent),
                ),
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
                decoration: BoxDecoration(
                  color: ok ? const Color(0x1F00E5A0) : const Color(0x22E5484D),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: ok ? const Color(0x4D00E5A0) : const Color(0x66E5484D),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      ok ? Icons.check_circle_outline : Icons.error_outline,
                      size: 16,
                      color: ok ? MusikaColors.accent : const Color(0xFFFF9296),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        message!,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          height: 1.45,
                          color: ok ? MusikaColors.accent : const Color(0xFFFF9296),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('inviteSubmit'),
                onPressed: busy ? null : onSend,
                child: Text(busy ? 'Sending...' : 'Send invite'),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'They will see it under Invites.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: MusikaColors.muted,
              ),
            ),
          ],
        ),
      );
}