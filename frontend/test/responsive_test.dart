// Responsive QA: every screen must lay out cleanly at phone and desktop widths.
//
// Flutter's test framework fails a test when a RenderFlex overflows, so this
// gives a hard guarantee that the "mobile-friendly" claim in the README holds.
//
// Add a screen to the `screens` map below and it is checked automatically.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/widgets/app_shell.dart';
import 'package:musika/features/applications/my_applications_screen.dart';
import 'package:musika/features/auth/forgot_password_screen.dart';
import 'package:musika/features/auth/login_screen.dart';
import 'package:musika/features/auth/reset_password_screen.dart';
import 'package:musika/features/auth/signup_screen.dart';
import 'package:musika/features/dashboard/dashboard_screen.dart';
import 'package:musika/features/gigs/gig_board_screen.dart';
import 'package:musika/features/gigs/gig_detail_screen.dart';
import 'package:musika/features/gigs/gig_form_screen.dart';
import 'package:musika/features/home/home_screen.dart';
import 'package:musika/features/invites/invites_screen.dart';
import 'package:musika/features/musicians/musician_detail_screen.dart';
import 'package:musika/features/musicians/musicians_screen.dart';
import 'package:musika/features/profile/profile_screen.dart';
import 'package:musika/features/reviews/review_screen.dart';

const _musicians = {
  'items': [
    {
      'id': 'm1', 'name': 'Luna Acoustic', 'email': 'luna@musika.ph', 'location': 'Manila',
      'genres': ['Acoustic', 'Pop'], 'bio': 'Acoustic covers and original OPM pop.',
      'rate_min': '3000', 'available': true, 'demo_link': 'https://youtu.be/x',
      'average_rating': 4.9, 'review_count': 12,
    },
    {
      'id': 'm2', 'name': 'DJ Kiko Beats', 'email': 'kiko@musika.ph', 'location': 'Cebu',
      'genres': ['EDM', 'Hip-hop'], 'bio': 'Club DJ and promoter. Open format.',
      'rate_min': '4500', 'available': true, 'demo_link': null,
      'average_rating': 4.8, 'review_count': 29,
    },
  ],
  'total': 2, 'limit': 20, 'offset': 0,
};

const _gigs = {
  'items': [
    {
      'id': 'g1', 'client_id': 'c1', 'client_name': 'Sunset Bar',
      'title': 'Friday night acoustic set', 'genre_needed': 'Acoustic',
      'location': 'Makati', 'date': '2026-12-05', 'budget': '5000',
      'description': 'Two-hour set, own guitar, PA provided.', 'status': 'open',
      'applicant_count': 2, 'created_at': '2026-11-01T00:00:00Z',
    },
    {
      'id': 'g2', 'client_id': 'c2', 'client_name': 'Cebu Beats Club',
      'title': 'Headline DJ slot for the Friday night event', 'genre_needed': 'EDM',
      'location': 'Cebu', 'date': null, 'budget': '9000',
      'description': 'Guest list covered.', 'status': 'open',
      'applicant_count': 0, 'created_at': '2026-11-02T00:00:00Z',
    },
  ],
  'total': 2, 'limit': 20, 'offset': 0,
};

const _applications = {
  'items': [
    {
      'id': 'a1', 'gig_id': 'g1', 'musician_id': 'm1', 'musician_name': 'Luna Acoustic',
      'gig_title': 'Friday night acoustic set', 'gig_status': 'open',
      'message': 'I play acoustic sets every Friday evening and can bring my own gear.',
      'demo_link': 'https://youtu.be/x', 'status': 'pending', 'created_at': '2026-11-03T00:00:00Z',
    },
  ],
  'total': 1, 'limit': 20, 'offset': 0,
};

const _invites = {
  'items': [
    {
      'id': 'i1', 'recruiter_id': 'r1', 'recruiter_name': 'Star Label PH',
      'musician_id': 'm1', 'musician_name': 'Luna Acoustic',
      'message': 'We want you for our label showcase in November — two original tracks.',
      'status': 'sent', 'created_at': '2026-11-04T00:00:00Z',
    },
  ],
  'total': 1, 'limit': 20, 'offset': 0,
};

const _dashboard = {
  'role': 'musician', 'user_id': 'm1',
  'applications_pending': 2, 'applications_accepted': 1, 'applications_rejected': 0,
  'applications_withdrawn': 0, 'upcoming_booked_gigs': 1, 'invites_waiting': 1,
  'average_rating': 4.9, 'review_count': 12,
  'profile': {
    'name': 'Luna Acoustic', 'location': 'Manila', 'photo_url': null,
    'role': 'musician', 'genres': ['Acoustic', 'Pop'], 'available': true,
    'strength': 80, 'missing': ['a photo'],
  },
  'reply_needed_count': 1, 'reply_needed_from': 'Star Label PH',
  'reply_needed_context': null,
  'recent_activity': [
    {'type': 'application', 'id': 'a1', 'status': 'pending', 'title': 'Friday night acoustic set'},
    {'type': 'invite', 'id': 'i1', 'status': 'sent', 'title': 'Star Label PH'},
  ],
};

class _LoggedInNotifier extends AuthNotifier {
  _LoggedInNotifier(this.role);
  final String role;
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(id: 'm1', role: role, name: 'Luna Acoustic', email: 'luna@musika.ph', location: 'Manila'),
        loading: false,
        ready: true,
      );
}

class _LoggedOutNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(user: null, loading: false, ready: true);
}

Dio _fakeDio() {
  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      final p = options.path;
      if (p.contains('/applications')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _applications));
      } else if (p.contains('/invites')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _invites));
      } else if (p.contains('/dashboard')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _dashboard));
      } else if (p.contains('/gigs')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _gigs));
      } else if (p.contains('/musicians') || p.contains('/profile/me')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _musicians));
      } else {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: {'items': <dynamic>[], 'total': 0, 'limit': 20, 'offset': 0}));
      }
    },
  ));
  return dio;
}

/// Each entry: name -> widget builder.
final Map<String, Widget Function()> screens = {
  'home': () => const HomeScreen(),
  'login': () => const LoginScreen(),
  'signup': () => const SignupScreen(),
  'forgot password': () => const ForgotPasswordScreen(),
  'reset password': () => const ResetPasswordScreen(token: 'abc'),
  'gig board': () => const GigBoardScreen(),
  'gig detail': () => const GigDetailScreen(gigId: 'g1'),
  'gig form': () => const GigFormScreen(),
  'musicians': () => const MusiciansScreen(),
  'musician detail': () => const MusicianDetailScreen(musicianId: 'm1'),
  'dashboard': () => const DashboardScreen(),
  'my applications': () => const MyApplicationsScreen(),
  'invites': () => const InvitesScreen(),
  'profile': () => const ProfileScreen(),
  'review': () => const ReviewScreen(gigId: 'g1'),
};

/// Widths to check: a small phone, a large phone, a tablet and a desktop.
const List<(String, Size)> viewports = [
  ('phone 360x800', Size(360, 800)),
  ('phone 390x844', Size(390, 844)),
  ('tablet 768x1024', Size(768, 1024)),
  ('desktop 1440x900', Size(1440, 900)),
];

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  required bool loggedIn,
  required String role,
}) async {
  final dio = _fakeDio();
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => AppShell(child: PageBody(child: screen)),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(dio),
        authProvider.overrideWith(() => loggedIn ? _LoggedInNotifier(role) : _LoggedOutNotifier()),
      ],
      child: MaterialApp.router(theme: musikaTheme(), routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  // Load the real bundled fonts so text metrics match the shipped app.
  // Without this, flutter_test substitutes a wide placeholder font and every
  // measurement is wrong.
  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await inter.load();
    await icons.load();
  });

  for (final role in ['musician', 'client', 'recruiter']) {
    for (final entry in screens.entries) {
      final needsAuth = {
        'dashboard', 'my applications', 'invites', 'profile', 'review', 'gig form',
      }.contains(entry.key);

      testWidgets('${entry.key} lays out cleanly at every width ($role)', (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        for (final (label, size) in viewports) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          await pumpScreen(
            tester,
            entry.value(),
            loggedIn: needsAuth,
            role: role,
          );
          // A RenderFlex overflow raises during layout and fails the test.
          final err = tester.takeException();
          if (err != null) {
            fail('${entry.key} overflowed at $label: ${err.toString().split('\n').first}');
          }
        }
      });
    }
  }
}
