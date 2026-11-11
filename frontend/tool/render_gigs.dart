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
import 'package:musika/features/gigs/gig_board_screen.dart';

const _gigs = {
  'items': [
    {
      'id': 'g1', 'client_id': 'c1', 'client_name': 'Sunset Bar',
      'title': 'Friday Night Acoustic Set', 'genre_needed': 'Acoustic',
      'location': 'Makati', 'date': '2026-11-20', 'budget': '5000',
      'description': 'Two-hour acoustic set. Bring your guitar; PA system provided.',
      'status': 'open', 'applicant_count': 0,
    },
    {
      'id': 'g2', 'client_id': 'c2', 'client_name': 'Cebu Beats Club',
      'title': 'Friday Beats DJ Night', 'genre_needed': 'EDM',
      'location': 'Cebu', 'date': '2026-11-21', 'budget': '6000',
      'description': 'Headline DJ slot. Bring your best mix; guest list covered.',
      'status': 'open', 'applicant_count': 0,
    },
    {
      'id': 'g3', 'client_id': 'c3', 'client_name': 'Star Label PH',
      'title': 'Session Vocalist for Recording', 'genre_needed': 'Pop',
      'location': 'Quezon City', 'date': '2026-11-27', 'budget': '8000',
      'description': 'Vocalist for a new single demo. Studio time is paid.',
      'status': 'open', 'applicant_count': 0,
    },
    {
      'id': 'g4', 'client_id': 'c4', 'client_name': 'Sunset Bar',
      'title': 'Wedding Reception Band', 'genre_needed': 'Band',
      'location': 'Alabang', 'date': '2026-12-07', 'budget': '15000',
      'description': 'Four-piece band, three sets. Soundcheck at 3 PM.',
      'status': 'open', 'applicant_count': 0,
    },
  ],
  'total': 4, 'limit': 20, 'offset': 0,
};

const _dashboard = {
  'role': 'musician', 'user_id': 'm1',
  'applications_pending': 2, 'applications_accepted': 1, 'applications_rejected': 0,
  'applications_withdrawn': 0, 'upcoming_booked_gigs': 1, 'invites_waiting': 1,
  'average_rating': 4.9, 'review_count': 12,
  'recent_activity': <dynamic>[],
};

class _LoggedIn extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(id: 'm1', role: 'musician', name: 'Luna Acoustic', email: 'luna@musika.ph', location: 'Manila'),
        loading: false,
        ready: true,
      );
}

void main() {
  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await inter.load();
    await icons.load();
  });

  testWidgets('render find gigs', (tester) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (options.path.contains('/gigs')) {
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: _gigs));
        } else if (options.path.contains('/dashboard')) {
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: _dashboard));
        } else {
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: {'items': <dynamic>[], 'total': 0, 'limit': 20, 'offset': 0}));
        }
      },
    ));

    final router = GoRouter(
      initialLocation: '/gigs',
      routes: [
        GoRoute(path: '/gigs', builder: (_, _) => const AppShell(child: GigBoardScreen())),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          authProvider.overrideWith(() => _LoggedIn()),
        ],
        child: MaterialApp.router(theme: musikaTheme(), routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/gigs-board.png'));
  });
}
