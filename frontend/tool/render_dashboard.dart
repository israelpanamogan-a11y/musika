// TEMPORARY: renders the dashboard to PNGs so the design can be reviewed
// visually. Not part of the committed test suite (golden files are brittle
// across platforms).
//
//   flutter test tool/render_dashboard.dart --update-goldens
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
import 'package:musika/features/dashboard/dashboard_screen.dart';

/// The dark background the app paints behind every page.
const _bg = Color(0xFF080A09);

/// The musician data the design mock shows, so the render can be compared.
const _musician = {
  'role': 'musician',
  'user_id': '44566004-e24b-4275-aefb-52a79b037fce',
  'applications_pending': 1,
  'applications_accepted': 2,
  'applications_rejected': 0,
  'applications_withdrawn': 0,
  'upcoming_booked_gigs': 0,
  'invites_waiting': 1,
  'average_rating': 5.0,
  'review_count': 2,
  'profile': {
    'name': 'Luna Acoustic',
    'location': 'Manila',
    'photo_url': null,
    'role': 'musician',
    'genres': ['Acoustic', 'Pop'],
    'available': true,
    'strength': 60,
    'missing': ['a photo', 'a bio'],
  },
  'reply_needed_count': 1,
  'reply_needed_from': 'Star Label PH',
  'reply_needed_context': null,
  'recent_activity': [
    {'type': 'application', 'id': 'a1', 'status': 'accepted', 'title': 'AUDIT loop gig', 'created_at': '2026-11-18T06:00:00Z'},
    {'type': 'application', 'id': 'a2', 'status': 'accepted', 'title': 'ACCEPTANCE Friday Acoustic', 'created_at': '2026-11-18T05:00:00Z'},
    {'type': 'application', 'id': 'a3', 'status': 'pending', 'title': 'Friday Night Acoustic Set', 'created_at': '2026-11-17T10:00:00Z'},
    {'type': 'invite', 'id': 'i1', 'status': 'sent', 'title': 'Star Label PH', 'created_at': '2026-11-17T09:00:00Z'},
  ],
};

const _client = {
  'role': 'client',
  'user_id': 'c1',
  'gigs_open': 2,
  'gigs_booked': 1,
  'gigs_completed': 3,
  'gigs_cancelled': 0,
  'gigs_total': 6,
  'applicants_awaiting_decision': 2,
  'profile': {
    'name': 'Sunset Bar',
    'location': 'Makati',
    'photo_url': null,
    'role': 'client',
    'genres': [],
    'available': true,
    'strength': 50,
    'missing': ['a photo'],
  },
  'reply_needed_count': 2,
  'reply_needed_from': 'Aria Santos',
  'reply_needed_context': 'Friday Night Acoustic Set',
  'recent_activity': [
    {'type': 'gig', 'id': 'g1', 'status': 'open', 'title': 'Friday Night Acoustic Set'},
    {'type': 'gig', 'id': 'g2', 'status': 'booked', 'title': 'Wedding Reception Band'},
    {'type': 'gig', 'id': 'g3', 'status': 'completed', 'title': 'Cebu Beats DJ Night'},
  ],
};

const _recruiter = {
  'role': 'recruiter',
  'user_id': 'r1',
  'invites_sent': 6,
  'invites_accepted': 2,
  'invites_declined': 1,
  'invites_pending': 3,
  'gigs_open': 1,
  'gigs_booked': 0,
  'gigs_completed': 2,
  'gigs_cancelled': 0,
  'gigs_total': 3,
  'profile': {
    'name': 'Star Label PH',
    'location': 'Quezon City',
    'photo_url': null,
    'role': 'recruiter',
    'genres': [],
    'available': true,
    'strength': 50,
    'missing': ['a photo'],
  },
  'reply_needed_count': 3,
  'reply_needed_from': 'Luna Acoustic',
  'reply_needed_context': null,
  'recent_activity': [
    {'type': 'invite', 'id': 'i1', 'status': 'sent', 'title': 'Luna Acoustic'},
    {'type': 'invite', 'id': 'i2', 'status': 'accepted', 'title': 'Marco Mendoza'},
    {'type': 'invite', 'id': 'i3', 'status': 'declined', 'title': 'Aria Santos'},
  ],
};

class _FakeAuthNotifier extends AuthNotifier {
  final MusikaUser user;
  _FakeAuthNotifier(this.user);

  @override
  Future<AuthState> build() async => AuthState(
        user: user,
        loading: false,
        ready: true,
      );
}

Future<void> _render(
  WidgetTester tester, {
  required Map<String, dynamic> dashboard,
  required MusikaUser user,
  required String file,
  Future<void> Function(WidgetTester tester)? act,
  Finder? target,
}) async {
  tester.view.physicalSize = const Size(1440, 1750);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final loader = FontLoader('Inter')
    ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await loader.load();
  await icons.load();

  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        if (options.path.contains('/dashboard')) {
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: dashboard));
        } else {
          handler.next(options);
        }
      },
    ),
  );

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const AppShell(child: DashboardScreen())),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(dio),
        authProvider.overrideWith(() => _FakeAuthNotifier(user)),
      ],
      child: MaterialApp.router(
        theme: musikaTheme(),
        routerConfig: router,
        builder: (context, child) => Scaffold(
          backgroundColor: _bg,
          body: child,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  if (act != null) await act(tester);

  await expectLater(target ?? find.byType(AppShell), matchesGoldenFile(file));
}

void main() {
  testWidgets('render dashboard (musician)', (tester) async {
    await _render(
      tester,
      dashboard: _musician,
      user: MusikaUser(
        id: '44566004-e24b-4275-aefb-52a79b037fce',
        role: 'musician',
        name: 'Luna Acoustic',
        email: 'luna@musika.ph',
        location: 'Manila',
      ),
      file: 'preview/dashboard.png',
    );
  });

  testWidgets('render dashboard (client)', (tester) async {
    await _render(
      tester,
      dashboard: _client,
      user: MusikaUser(
        id: 'c1',
        role: 'client',
        name: 'Sunset Bar',
        email: 'sunset@bar.ph',
        location: 'Makati',
      ),
      file: 'preview/dashboard-client.png',
    );
  });

  testWidgets('render dashboard (recruiter)', (tester) async {
    await _render(
      tester,
      dashboard: _recruiter,
      user: MusikaUser(
        id: 'r1',
        role: 'recruiter',
        name: 'Star Label PH',
        email: 'star@label.ph',
        location: 'Quezon City',
      ),
      file: 'preview/dashboard-recruiter.png',
    );
  });

  testWidgets('render notifications', (tester) async {
    await _render(
      tester,
      dashboard: _musician,
      user: MusikaUser(
        id: '44566004-e24b-4275-aefb-52a79b037fce',
        role: 'musician',
        name: 'Luna Acoustic',
        email: 'luna@musika.ph',
        location: 'Manila',
      ),
      file: 'preview/notifications.png',
      target: find.byType(MaterialApp),
      act: (t) async {
        await t.tap(find.byIcon(Icons.notifications_none));
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
      },
    );
  });
}
