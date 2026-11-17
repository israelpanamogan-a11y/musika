import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/auth_state.dart';
import '../widgets/app_shell.dart';
import '../../features/applications/my_applications_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/reset_password_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/gigs/gig_board_screen.dart';
import '../../features/gigs/gig_detail_screen.dart';
import '../../features/gigs/gig_form_screen.dart';
import '../../features/gigs/my_gigs_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/invites/invites_screen.dart';
import '../../features/musicians/musicians_screen.dart';
import '../../features/musicians/musician_detail_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/reviews/review_screen.dart';
import '../../features/songs/songs_screen.dart';

Widget _shell(Widget screen) => AppShell(child: screen);

bool _requiresAuth(String loc) =>
    loc.startsWith('/dashboard') ||
    loc.startsWith('/applications/mine') ||
    loc.startsWith('/profile/me') ||
    loc.startsWith('/invites/mine') ||
    loc.startsWith('/gigs/mine') ||
    loc.startsWith('/gigs/new') ||
    loc.contains('/edit') ||
    // Only the venue and the booked musician may post a review; the server
    // checks that, but the form itself should not be open to anonymous users.
    loc.contains('/review');

bool _requiresMusician(String loc) => loc.startsWith('/profile/me') || loc.startsWith('/applications/mine');

bool _requiresPoster(String loc) =>
    loc.startsWith('/gigs/new') || loc.startsWith('/gigs/mine') || loc.contains('/edit');

bool _requiresMusicianOrRecruiter(String loc) => loc.startsWith('/invites/mine');

/// The application router, as a provider so it can be built from a
/// ProviderContainer (which is how the access tests drive it).
final routerProvider = Provider<GoRouter>((ref) => appRouter(ref));

/// Root router. Stays logged in across a browser refresh (session restored from
/// token storage), redirects to login when logged out, and to the dashboard
/// after login.
GoRouter appRouter(Ref ref) {
  return GoRouter(
    // On the web the initial location comes from the browser's pathname
    // (see usePathUrlStrategy in main.dart), so a link to /gigs opens the
    // gig board rather than the home page.
    initialLocation: '/',
    refreshListenable: _AuthListenable(ref),
    redirect: (context, state) {
      final authAsync = ref.read(authProvider);
      // While the session is still restoring, stay put on public routes.
      if (!authAsync.hasValue) return null;
      final auth = authAsync.requireValue;
      if (!auth.ready) return null;
      final loc = state.uri.toString();
      final user = auth.user;
      final role = user?.role;
      final isLogin = loc == '/login' || loc == '/signup';

      if (isLogin && user != null) return '/dashboard';
      if (_requiresAuth(loc) && user == null) return '/login';
      if (_requiresMusician(loc) && user != null && role != 'musician') return '/dashboard';
      if (_requiresPoster(loc) && user != null && role != 'client' && role != 'recruiter') return '/dashboard';
      if (_requiresMusicianOrRecruiter(loc) && user != null && role != 'musician' && role != 'recruiter') return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => _shell(const HomeScreen())),
      GoRoute(path: '/login', builder: (_, _) => _shell(const LoginScreen())),
      GoRoute(path: '/signup', builder: (_, _) => _shell(const SignupScreen())),
      GoRoute(path: '/forgot-password', builder: (_, _) => _shell(const ForgotPasswordScreen())),
      GoRoute(
        path: '/reset-password',
        builder: (_, state) => _shell(
          ResetPasswordScreen(token: state.uri.queryParameters['token']),
        ),
      ),
      GoRoute(path: '/dashboard', builder: (_, _) => _shell(const DashboardScreen())),
      GoRoute(path: '/gigs', builder: (_, _) => _shell(const GigBoardScreen())),
      GoRoute(path: '/gigs/new', builder: (_, _) => _shell(const GigFormScreen())),
      GoRoute(path: '/gigs/mine', builder: (_, _) => _shell(const MyGigsScreen())),
      GoRoute(
        path: '/gigs/:id',
        builder: (_, state) => _shell(GigDetailScreen(gigId: state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/gigs/:id/edit',
        builder: (_, state) => _shell(GigFormScreen(gigId: state.pathParameters['id'])),
      ),
      GoRoute(path: '/musicians', builder: (_, _) => _shell(const MusiciansScreen())),
      GoRoute(path: '/songs', builder: (_, _) => _shell(const SongsScreen())),
      GoRoute(
        path: '/musicians/:id',
        builder: (_, state) => _shell(MusicianDetailScreen(musicianId: state.pathParameters['id']!)),
      ),
      GoRoute(path: '/profile/me', builder: (_, _) => _shell(const ProfileScreen())),
      GoRoute(path: '/applications/mine', builder: (_, _) => _shell(const MyApplicationsScreen())),
      GoRoute(path: '/invites/mine', builder: (_, _) => _shell(const InvitesScreen())),
      GoRoute(
        path: '/gigs/:id/review',
        builder: (_, state) => _shell(ReviewScreen(gigId: state.pathParameters['id']!)),
      ),
    ],
    errorBuilder: (_, state) => _shell(Scaffold(body: Center(child: Text('Not found: ${state.uri}')))),
  );
}

class _AuthListenable extends ChangeNotifier {
  final Ref ref;
  _AuthListenable(this.ref) {
    ref.listen(authProvider, (_, _) => notifyListeners());
  }
}

