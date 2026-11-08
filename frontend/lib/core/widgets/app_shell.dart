import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/auth_state.dart';
import '../theme/musika_theme.dart';

/// Top navigation bar (web). Links change by role. On small screens it collapses
/// into a menu so links stay reachable on phones.
class AppShell extends ConsumerWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authProvider);
    final user = authAsync.valueOrNull?.user;
    final loc = GoRouterState.of(context).uri.toString();

    bool isActive(String path) => loc == path || (path != '/' && loc.startsWith(path));

    Widget navBtn(String label, String path) => TextButton(
          onPressed: () => context.go(path),
          style: TextButton.styleFrom(
            foregroundColor: isActive(path) ? MusikaColors.green : MusikaColors.muted,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          child: Text(label, style: TextStyle(fontWeight: isActive(path) ? FontWeight.w700 : FontWeight.w500)),
        );

    final roleLinks = <Widget>[
      navBtn('Home', '/'),
      navBtn('Gigs', '/gigs'),
      navBtn('Musicians', '/musicians'),
      if (user != null) navBtn('Dashboard', '/dashboard'),
      if (user?.role == 'musician') navBtn('My applications', '/applications/mine'),
      if (user?.role == 'musician') navBtn('My profile', '/profile/me'),
      if (user?.role == 'musician' || user?.role == 'recruiter') navBtn('Invites', '/invites/mine'),
      if (user?.role == 'client' || user?.role == 'recruiter') navBtn('Post gig', '/gigs/new'),
    ];

    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Color(0xEC0C0E0D),
              border: Border(bottom: BorderSide(color: MusikaColors.borderSoft)),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => context.go('/'),
                        child: const Text.rich(
                          TextSpan(children: [
                            TextSpan(text: 'Musika', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.02)),
                            TextSpan(text: '.', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: MusikaColors.green)),
                          ]),
                        ),
                      ),
                      const SizedBox(width: 20),
                      if (MediaQuery.sizeOf(context).width >= 760)
                        Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: roleLinks)))
                      else
                        const Spacer(),
                      if (user == null)
                        Row(children: [
                          TextButton(onPressed: () => context.go('/login'), child: const Text('Log in')),
                          const SizedBox(width: 8),
                          ElevatedButton(onPressed: () => context.go('/signup'), child: const Text('Sign up')),
                        ])
                      else
                        Row(children: [
                          if (MediaQuery.sizeOf(context).width >= 760) ...[
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: MusikaColors.panel, borderRadius: BorderRadius.circular(999), border: Border.all(color: MusikaColors.border)),
                              child: Text(user.role, style: const TextStyle(color: MusikaColors.muted, fontSize: 11)),
                            ),
                            const SizedBox(width: 8),
                          ],
                          OutlinedButton(onPressed: () async { await ref.read(authProvider.notifier).logout(); if (context.mounted) context.go('/'); }, child: const Text('Log out')),
                          if (MediaQuery.sizeOf(context).width < 760)
                            PopupMenuButton<String>(
                              onSelected: (v) => context.go(v),
                              itemBuilder: (_) => [
                                const PopupMenuItem(value: '/', child: Text('Home')),
                                const PopupMenuItem(value: '/gigs', child: Text('Gigs')),
                                const PopupMenuItem(value: '/musicians', child: Text('Musicians')),
                                const PopupMenuItem(value: '/dashboard', child: Text('Dashboard')),
                                if (user.role == 'musician') const PopupMenuItem(value: '/applications/mine', child: Text('My applications')),
                                if (user.role == 'musician') const PopupMenuItem(value: '/profile/me', child: Text('My profile')),
                                if (user.role == 'musician' || user.role == 'recruiter') const PopupMenuItem(value: '/invites/mine', child: Text('Invites')),
                                if (user.role == 'client' || user.role == 'recruiter') const PopupMenuItem(value: '/gigs/new', child: Text('Post gig')),
                              ],
                            ),
                        ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: SingleChildScrollView(child: child)),
        ],
      ),
    );
  }
}
