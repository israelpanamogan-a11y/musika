import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/auth_state.dart';
import '../api/models.dart';
import '../theme/musika_theme.dart';
import 'musika_logo.dart';
import 'musika_widgets.dart';
import '../../features/notifications/notifications.dart';

/// Site chrome: sticky header + footer. Links change with the signed-in role.
class AppShell extends ConsumerWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authProvider);
    final user = authAsync.valueOrNull?.user;
    final loc = GoRouterState.of(context).uri.toString();

    bool isActive(String path) => loc == path || (path != '/' && loc.startsWith(path));

    Widget navLink(String label, String path) =>
        _NavLink(label: label, path: path, active: isActive(path));

    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 900;
    final tiny = width < 480;

    final links = <Widget>[
      navLink('Hire musicians', '/musicians'),
      navLink('Find gigs', '/gigs'),
      navLink('Discover music', '/songs'),
    ];

    final roleLinks = <Widget>[
      navLink('Find gigs', '/gigs'),
      navLink('Musicians', '/musicians'),
      navLink('Dashboard', '/dashboard'),
      if (user?.role == 'musician') navLink('My applications', '/applications/mine'),
      if (user?.role == 'client' || user?.role == 'recruiter') navLink('My gigs', '/gigs/mine'),
      navLink('My profile', '/profile/me'),
      if (user?.role == 'musician' || user?.role == 'recruiter') navLink('Invites', '/invites/mine'),
    ];
    final canPost = user?.role == 'client' || user?.role == 'recruiter';

    return Scaffold(
      backgroundColor: MusikaColors.bg,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Color(0xF20A0D0C),
              border: Border(bottom: BorderSide(color: MusikaColors.borderSoft)),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: tiny ? 14 : 28, vertical: 14),
                  child: Row(
                    children: [
                      GestureDetector(onTap: () => context.go('/'), child: const MusikaLogo(height: 21)),
                      SizedBox(width: tiny ? 12 : 34),
                      if (!compact)
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(children: user == null ? links : roleLinks),
                          ),
                        )
                      else
                        const Spacer(),
                      if (user == null) ...[
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            onTap: () => context.go('/login'),
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: tiny ? 8 : 14, vertical: 8),
                              child: const Text('Log in', style: TextStyle(fontFamily: 'Inter', fontSize: 13.5, color: MusikaColors.text, fontWeight: FontWeight.w500)),
                            ),
                          ),
                        ),
                        SizedBox(width: tiny ? 4 : 8),
                        ElevatedButton(
                          onPressed: () => context.go('/signup'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(horizontal: tiny ? 14 : 20, vertical: 12),
                            textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                          child: Text(tiny ? 'Join' : 'Join Musika'),
                        ),
                      ] else ...[
                        if (canPost) ...[
                          ElevatedButton(
                            onPressed: () => context.go('/gigs/new'),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  horizontal: tiny ? 16 : 22, vertical: 12),
                              textStyle: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600),
                            ),
                            child: Text(tiny ? 'Post' : 'Post gig'),
                          ),
                          SizedBox(width: tiny ? 8 : 14),
                        ],
                        const _AttentionBell(),
                        const SizedBox(width: 10),
                        _UserMenu(user: user, compact: compact, tiny: tiny),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  child,
                  const SiteFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A header link. Hovering tints it mint and fades in a soft pill behind it,
/// so the header responds before the click rather than after it.
class _NavLink extends StatefulWidget {
  final String label;
  final String path;
  final bool active;
  const _NavLink({required this.label, required this.path, required this.active});

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 160);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => context.go(widget.path),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _hover && !widget.active ? MusikaColors.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: AnimatedDefaultTextStyle(
            duration: duration,
            curve: Curves.easeOut,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              fontWeight: widget.active ? FontWeight.w600 : FontWeight.w400,
              color: widget.active || _hover ? MusikaColors.accent : MusikaColors.muted,
              height: 1.2,
            ),
            child: Text(widget.label),
          ),
        ),
      ),
    );
  }
}

/// The bell in the header. Shows how many things are waiting on the user, and
/// opens the notification panel when clicked.
class _AttentionBell extends ConsumerWidget {
  const _AttentionBell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(attentionProvider);
    final read = ref.watch(notificationsReadProvider);
    final count = read ? 0 : (a?.total ?? 0);
    final items = ref.watch(notificationsProvider);

    return MenuAnchor(
      alignmentOffset: const Offset(-230, 14),
      style: const MenuStyle(
        backgroundColor: WidgetStatePropertyAll(MusikaColors.panel),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
        elevation: WidgetStatePropertyAll(0),
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            side: BorderSide(color: MusikaColors.border),
          ),
        ),
      ),
      menuChildren: [
        NotificationPanel(
          items: items,
          waiting: count,
          emptyMessage: items.isEmpty
              ? 'Nothing is waiting on you right now.'
              : 'Nothing new right now.',
          onOpen: (n) => context.go(n.route),
          onMarkAllRead: () =>
              ref.read(notificationsReadProvider.notifier).state = true,
        ),
      ],
      builder: (context, controller, child) {
        return Tooltip(
          message: count == 0
              ? 'Nothing waiting on you'
              : '$count item${count == 1 ? '' : 's'} waiting on you',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () {
                // Refresh when the panel is opened, so it is never stale.
                if (!controller.isOpen) {
                  ref.invalidate(dashboardProvider);
                }
                controller.isOpen ? controller.close() : controller.open();
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: MusikaColors.border),
                      color: MusikaColors.panel,
                    ),
                    child: const Icon(Icons.notifications_none, size: 17, color: MusikaColors.muted),
                  ),
                  if (count > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: MusikaColors.accent,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: MusikaColors.bg, width: 1.5),
                        ),
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: MusikaColors.accentInk,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Avatar + name + chevron, opening a menu of account and role links.
class _UserMenu extends ConsumerWidget {
  final MusikaUser user;
  final bool compact;
  final bool tiny;
  const _UserMenu({required this.user, required this.compact, required this.tiny});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return PopupMenuButton<String>(
      color: MusikaColors.panel,
      tooltip: 'Account menu',
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: MusikaColors.border)),
      offset: const Offset(0, 44),
      onSelected: (v) async {
        if (v == '__logout') {
          await ref.read(authProvider.notifier).logout();
          if (context.mounted) context.go('/');
          return;
        }
        context.go(v);
      },
      itemBuilder: (_) => [
        if (compact) ...[
          const PopupMenuItem(value: '/gigs', child: Text('Find gigs')),
          const PopupMenuItem(value: '/musicians', child: Text('Musicians')),
          const PopupMenuItem(value: '/dashboard', child: Text('Dashboard')),
          if (user.role == 'musician') const PopupMenuItem(value: '/applications/mine', child: Text('My applications')),
          if (user.role == 'client' || user.role == 'recruiter') const PopupMenuItem(value: '/gigs/mine', child: Text('My gigs')),
          const PopupMenuItem(value: '/profile/me', child: Text('My profile')),
          if (user.role == 'musician' || user.role == 'recruiter') const PopupMenuItem(value: '/invites/mine', child: Text('Invites')),
          if (user.role == 'client' || user.role == 'recruiter') const PopupMenuItem(value: '/gigs/new', child: Text('Post gig')),
          const PopupMenuDivider(),
        ],
        const PopupMenuItem(value: '__logout', child: Text('Log out')),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          UserAvatar(
            photoUrl: user.photoUrl,
            name: user.name,
            radius: 15,
            background: MusikaColors.accentSoft,
            foreground: MusikaColors.accent,
          ),
          if (!tiny) ...[
            const SizedBox(width: 9),
            Text(
              user.name,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
          const SizedBox(width: 4),
          const Icon(Icons.expand_more, size: 17, color: MusikaColors.muted),
        ],
      ),
    );
  }
}

/// Dark footer with the wordmark, link columns, and a bottom bar.
class SiteFooter extends ConsumerWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A musician has no gigs to post; the router would bounce them off
    // /gigs/new, so offer their own applications instead.
    final role = ref.watch(authProvider).valueOrNull?.user?.role;
    final explore = <(String, String)>[
      ('Hire musicians', '/musicians'),
      ('Find gigs', '/gigs'),
      ('Discover music', '/songs'),
      if (role == 'musician')
        ('My applications', '/applications/mine')
      else
        ('Post a gig', '/gigs/new'),
    ];

    Widget col(String title, List<(String, String)> links) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: MusikaColors.muted2,
              ),
            ),
            const SizedBox(height: 14),
            ...links.map(
              (l) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: GestureDetector(
                  onTap: () => context.go(l.$2),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Text(
                      l.$1,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        color: MusikaColors.muted,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );

    return Container(
      width: double.infinity,
      color: const Color(0xFF060807),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 48, 28, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, c) {
                    final wide = c.maxWidth > 820;
                    final brand = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const MusikaLogo(height: 20),
                        const SizedBox(height: 14),
                        const SizedBox(
                          width: 240,
                          child: Text(
                            'A home for people who make music.\nAnd the people who hire them.',
                            style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: MusikaColors.muted, height: 1.6),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            _Social(icon: Icons.camera_alt_outlined, onTap: () {}),
                            const SizedBox(width: 9),
                            _Social(icon: Icons.alternate_email, onTap: () {}),
                            const SizedBox(width: 9),
                            _Social(icon: Icons.music_note_outlined, onTap: () {}),
                          ],
                        ),
                      ],
                    );
                    final columns = Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: col('Explore', explore)),
                        const SizedBox(width: 24),
                        Expanded(child: col('For musicians', [('Create your profile', '/signup'), ('Publish a song', '/songs'), ('Artist resources', '/musicians'), ('Community guidelines', '/')])),
                        const SizedBox(width: 24),
                        Expanded(child: col('Musika', [('Our story', '/'), ('How it works', '/'), ('Help & support', '/'), ('Get in touch', '/')])),
                      ],
                    );
                    if (wide) {
                      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(flex: 2, child: brand),
                        const SizedBox(width: 40),
                        Expanded(flex: 3, child: columns),
                      ]);
                    }
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [brand, const SizedBox(height: 28), columns]);
                  },
                ),
                const SizedBox(height: 34),
                const Divider(color: MusikaColors.borderSoft),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, c) {
                    final left = Text('© 2026 Musika. All sounds welcome.', style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: MusikaColors.muted2));
                    final right = Wrap(
                      spacing: 18,
                      runSpacing: 6,
                      children: [
                        _FootLink('Privacy policy', '/'),
                        _FootLink('Terms of service', '/'),
                        _FootLink('English / PHP', '/'),
                      ],
                    );
                    if (c.maxWidth > 720) {
                      return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [left, right]);
                    }
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [left, const SizedBox(height: 12), right]);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Social extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Social({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: MusikaColors.border)),
            child: Icon(icon, size: 15, color: MusikaColors.muted),
          ),
        ),
      );
}

class _FootLink extends StatelessWidget {
  final String label;
  final String path;
  const _FootLink(this.label, this.path);

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.go(path),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: MusikaColors.muted2)),
        ),
      );
}
