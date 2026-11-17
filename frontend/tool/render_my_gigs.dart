// TEMPORARY: renders the "My gigs" screen to a PNG so the design can be
// reviewed visually. Not part of the committed test suite.
//
//   flutter test tool/render_my_gigs.dart --update-goldens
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
import 'package:musika/features/gigs/my_gigs_screen.dart';

const _bg = Color(0xFF080A09);

const _gigs = {
  'items': [
    {
      'id': 'g1',
      'client_id': 'c1',
      'client_name': 'Sunset Bar',
      'title': 'Friday Night Acoustic Set',
      'genre_needed': 'Acoustic',
      'location': 'Makati',
      'date': '2026-11-20',
      'budget': '5000',
      'description': 'Two-hour set',
      'status': 'open',
      'applicant_count': 3,
      'created_at': '2026-11-08T00:00:00Z',
    },
    {
      'id': 'g2',
      'client_id': 'c1',
      'client_name': 'Sunset Bar',
      'title': 'Wedding Reception Band',
      'genre_needed': 'Band',
      'location': 'Alabang',
      'date': '2026-11-28',
      'budget': '9000',
      'description': 'Three hours',
      'status': 'booked',
      'applicant_count': 5,
      'created_at': '2026-11-07T00:00:00Z',
    },
    {
      'id': 'g3',
      'client_id': 'c1',
      'client_name': 'Sunset Bar',
      'title': 'Sunday Brunch Trio',
      'genre_needed': 'Jazz',
      'location': 'Makati',
      'date': '2026-11-30',
      'budget': '4000',
      'description': 'Two hours',
      'status': 'completed',
      'applicant_count': 2,
      'created_at': '2026-11-01T00:00:00Z',
    },
  ],
  'total': 3,
  'limit': 50,
  'offset': 0,
};

class _FakeAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: 'c1',
          role: 'client',
          name: 'Sunset Bar',
          email: 'sunset@bar.ph',
          location: 'Makati',
        ),
        loading: false,
        ready: true,
      );
}

void main() {
  testWidgets('render my gigs', (tester) async {
    tester.view.physicalSize = const Size(1280, 1150);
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
          if (options.path.contains('/gigs')) {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _gigs));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AppShell(child: MyGigsScreen())),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          authProvider.overrideWith(() => _FakeAuthNotifier()),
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

    await expectLater(
      find.byType(AppShell),
      matchesGoldenFile('preview/my-gigs.png'),
    );
  });
}
