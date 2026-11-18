// TEMPORARY: renders the "My profile" screen to a PNG so the design can be
// reviewed visually. Not part of the committed test suite.
//
//   flutter test tool/render_profile.dart --update-goldens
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
import 'package:musika/features/profile/profile_screen.dart';

/// The dark background the app paints behind every page.
const _bg = Color(0xFF080A09);

/// The profile the design mock shows.
const _profile = {
  'id': 'm1',
  'name': 'Luna Acoustic',
  'email': 'luna@musika.ph',
  'location': 'Manila',
  'photo_url': null,
  'genres': ['Acoustic', 'Pop'],
  'bio': 'Acoustic covers and original OPM pop. Cafes, weddings and events.',
  'rate_min': '3000',
  'available': true,
  'demo_link': 'https://youtube.com/@musika-demo',
  'average_rating': 5.0,
  'review_count': 12,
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
  testWidgets('render my profile', (tester) async {
    tester.view.physicalSize = const Size(1280, 1330);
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
          if (options.path.contains('/profile/me')) {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _profile));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AppShell(child: ProfileScreen())),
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
      matchesGoldenFile('preview/profile.png'),
    );
  });

  testWidgets('render venue profile', (tester) async {
    tester.view.physicalSize = const Size(1280, 1180);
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
          if (options.path.contains('/profile/me')) {
            handler.resolve(Response(
              requestOptions: options,
              statusCode: 200,
              data: const {
                'id': 'c1',
                'name': 'Cafe Lumen',
                'email': 'sunset@bar.ph',
                'location': 'Manila',
                'photo_url': null,
                'genres': <String>[],
                'bio': 'Neighborhood cafe with live music every Friday. Small stage, house sound system.',
                'rate_min': '0',
                'available': true,
                'demo_link': null,
              },
            ));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AppShell(child: ProfileScreen())),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          authProvider.overrideWith(() => _VenueAuthNotifier()),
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
      matchesGoldenFile('preview/profile-venue.png'),
    );
  });
}

class _VenueAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: 'c1',
          role: 'client',
          name: 'Cafe Lumen',
          email: 'sunset@bar.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}
