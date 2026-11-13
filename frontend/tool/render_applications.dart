// TEMPORARY: renders the "My applications" screen to a PNG so the design can
// be reviewed visually. Not part of the committed test suite.
//
//   flutter test tool/render_applications.dart --update-goldens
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

/// The dark background the app paints behind every page.
const _bg = Color(0xFF080A09);

/// The applications the design mock shows.
const _applications = {
  'items': [
    {
      'id': 'a1',
      'gig_id': 'g1',
      'musician_id': 'm1',
      'gig_title': 'AUDIT loop gig',
      'gig_status': 'booked',
      'message': 'I can play',
      'status': 'accepted',
      'created_at': '2026-11-08T00:00:00Z',
    },
    {
      'id': 'a2',
      'gig_id': 'g2',
      'musician_id': 'm1',
      'gig_title': 'ACCEPTANCE Friday Acoustic',
      'gig_status': 'booked',
      'message': 'Available Friday',
      'status': 'accepted',
      'created_at': '2026-11-08T00:00:00Z',
    },
    {
      'id': 'a3',
      'gig_id': 'g3',
      'musician_id': 'm1',
      'gig_title': 'Friday Night Acoustic Set',
      'gig_status': 'open',
      'message': 'Hi! I play acoustic sets weekly around Manila.',
      'status': 'pending',
      'created_at': '2026-11-08T00:00:00Z',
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
          id: 'm1',
          role: 'musician',
          name: 'Luna Acoustic',
          email: 'luna@musika.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}

void main() {
  testWidgets('render my applications', (tester) async {
    tester.view.physicalSize = const Size(1440, 1350);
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
          if (options.path.contains('/applications/mine')) {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _applications));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AppShell(child: MyApplicationsScreen())),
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
      matchesGoldenFile('preview/applications.png'),
    );
  });
}
