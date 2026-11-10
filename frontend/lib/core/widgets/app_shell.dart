import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/auth_state.dart';
import '../theme/musika_theme.dart';
import 'musika_logo.dart';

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

    Widget navLink(String label, String path) {
      final active = isActive(path);
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => context.go(path),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: active ? MusikaColors.text : MusikaColors.muted,
                height: 1.2,
              ),
            ),
          ),
        ),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 900;
    final tiny = width < 480;

    final links = <Widget>[
      navLink('Hire musicians', '/musicians'),
      navLink('Find gigs', '/gigs'),
      navLink('Discover music', '/songs'),
    ];

    final roleLinks = <Widget>[
      navLink('Gigs', '/gigs'),
      navLink('Musicians', '/musicians'),
      if (user != null) navLink('Dashboard', '/dashboard'),
      if (user?.role == 'musician') navLink('My applications', '/applications/mine'),
      if (user?.role == 'musician') navLink('My profile', '/profile/me'),
      if (user?.role == 'musician' || user?.role == 'recruiter') navLink('Invites', '/invites/mine'),
      if (user?.role == 'client' || user?.role == 'recruiter') navLink('Post gig', '/gigs/new'),
    ];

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
                  padding: EdgeInsets.symmetric(horizontal: tiny ? 14 : 28, vertical: 16),
                  child: Row(
                    children: [
                      GestureDetector(onTap: () => context.go('/'), child: const MusikaLogo(height: 21)),
                      SizedBox(width: tiny ? 10 : 40),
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
                              child: Text('Log in', style: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, color: MusikaColors.text, fontWeight: FontWeight.w500)),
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
                        // On a narrow phone the name chip would overflow the bar,
                        // so show an avatar instead; the full name lives in the menu.
                        if (!tiny)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: MusikaColors.panel,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: MusikaColors.border),
                            ),
                            child: Text(
                              user.name,
                              style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5, color: MusikaColors.text, fontWeight: FontWeight.w500),
                            ),
                          ),
                        if (!tiny) const SizedBox(width: 10),
                        if (tiny)
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: MusikaColors.accent,
                            child: Text(
                              user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                              style: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w700, color: MusikaColors.accentInk),
                            ),
                          )
                        else
                          OutlinedButton(
                            onPressed: () async {
                              await ref.read(authProvider.notifier).logout();
                              if (context.mounted) context.go('/');
                            },
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11)),
                            child: const Text('Log out'),
                          ),
                        if (compact)
                          PopupMenuButton<String>(
                            color: MusikaColors.panel,
                            onSelected: (v) async {
                              if (v == '__logout') {
                                await ref.read(authProvider.notifier).logout();
                                if (context.mounted) context.go('/');
                                return;
                              }
                              context.go(v);
                            },
                            itemBuilder: (_) => [
                              if (tiny)
                                PopupMenuItem(
                                  enabled: false,
                                  child: Text(user.name, style: const TextStyle(color: MusikaColors.muted)),
                                ),
                              const PopupMenuItem(value: '/', child: Text('Home')),
                              const PopupMenuItem(value: '/gigs', child: Text('Find gigs')),
                              const PopupMenuItem(value: '/musicians', child: Text('Hire musicians')),
                              const PopupMenuItem(value: '/dashboard', child: Text('Dashboard')),
                              if (user.role == 'musician') const PopupMenuItem(value: '/applications/mine', child: Text('My applications')),
                              if (user.role == 'musician') const PopupMenuItem(value: '/profile/me', child: Text('My profile')),
                              if (user.role == 'musician' || user.role == 'recruiter') const PopupMenuItem(value: '/invites/mine', child: Text('Invites')),
                              if (user.role == 'client' || user.role == 'recruiter') const PopupMenuItem(value: '/gigs/new', child: Text('Post gig')),
                              if (tiny) const PopupMenuItem(value: '__logout', child: Text('Log out')),
                            ],
                          ),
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

/// Dark footer with the wordmark, link columns, and a bottom bar.
class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context) {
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
                        Expanded(child: col('Explore', [('Hire musicians', '/musicians'), ('Find gigs', '/gigs'), ('Discover music', '/songs'), ('Post a gig', '/gigs/new')])),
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
                    // Wrap so the links reflow on a phone instead of overflowing.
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
