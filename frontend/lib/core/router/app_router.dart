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

/// The screen transition used by every route.
///
/// A "fade through": the screen underneath fades out, then the incoming
/// screen fades in and settles from a very slight zoom. Both are never at
/// full strength at the same time, so the eye reads one page replacing
/// another rather than two layouts mixed together.
///
/// The page is wrapped in a [CustomTransitionPage] rather than left to the
/// platform default, so the web build behaves the same on Windows, macOS,
/// Linux, Android and iOS browsers.
Page<void> musikaTransitionPage(LocalKey key, Widget child) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // Honour the OS "reduce motion" setting: no movement, no fade.
      if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return child;

      // Material's "fade through": the screen underneath fades away first,
      // then the incoming screen fades in and settles from a slight zoom.
      // Fading them at the same time would leave both visible at once.
      final outgoing = CurvedAnimation(
        parent: secondaryAnimation,
        curve: const Interval(0, 0.45, curve: Curves.easeInCubic),
        reverseCurve: const Interval(0.55, 1, curve: Curves.easeOutCubic),
      );
      final incoming = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.30, 1, curve: Curves.easeOutCubic),
        reverseCurve: const Interval(0, 0.70, curve: Curves.easeInCubic),
      );

      return FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0).animate(outgoing),
        child: FadeTransition(
          opacity: incoming,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1).animate(incoming),
            child: child,
          ),
        ),
      );
    },
  );
}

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

bool _requiresMusician(String loc) => loc.startsWith('/applications/mine');

bool _requiresPoster(String loc) =>
    loc.startsWith('/gigs/new') || loc.startsWith('/gigs/mine') || loc.contains('/edit');

bool _requiresMusicianOrRecruiter(String loc) => loc.startsWith('/invites/mine');

/// A fixed screen route that plays the app's shared transition.
GoRoute _screenRoute(String path, Widget screen) => GoRoute(
      path: path,
      pageBuilder: (_, state) => musikaTransitionPage(state.pageKey, _shell(screen)),
    );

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
      _screenRoute('/', const HomeScreen()),
      _screenRoute('/login', const LoginScreen()),
      _screenRoute('/signup', const SignupScreen()),
      _screenRoute('/forgot-password', const ForgotPasswordScreen()),
      GoRoute(
        path: '/reset-password',
        pageBuilder: (_, state) => musikaTransitionPage(
          state.pageKey,
          _shell(ResetPasswordScreen(token: state.uri.queryParameters['token'])),
        ),
      ),
      _screenRoute('/dashboard', const DashboardScreen()),
      _screenRoute('/gigs', const GigBoardScreen()),
      _screenRoute('/gigs/new', const GigFormScreen()),
      _screenRoute('/gigs/mine', const MyGigsScreen()),
      GoRoute(
        path: '/gigs/:id',
        pageBuilder: (_, state) => musikaTransitionPage(
          state.pageKey,
          _shell(GigDetailScreen(gigId: state.pathParameters['id']!)),
        ),
      ),
      GoRoute(
        path: '/gigs/:id/edit',
        pageBuilder: (_, state) => musikaTransitionPage(
          state.pageKey,
          _shell(GigFormScreen(gigId: state.pathParameters['id'])),
        ),
      ),
      _screenRoute('/musicians', const MusiciansScreen()),
      _screenRoute('/songs', const SongsScreen()),
      GoRoute(
        path: '/musicians/:id',
        pageBuilder: (_, state) => musikaTransitionPage(
          state.pageKey,
          _shell(MusicianDetailScreen(musicianId: state.pathParameters['id']!)),
        ),
      ),
      _screenRoute('/profile/me', const ProfileScreen()),
      _screenRoute('/applications/mine', const MyApplicationsScreen()),
      _screenRoute('/invites/mine', const InvitesScreen()),
      GoRoute(
        path: '/gigs/:id/review',
        pageBuilder: (_, state) => musikaTransitionPage(
          state.pageKey,
          _shell(ReviewScreen(gigId: state.pathParameters['id']!)),
        ),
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

