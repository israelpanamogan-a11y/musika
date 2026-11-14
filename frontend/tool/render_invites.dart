// TEMPORARY: renders the "Invites" screen to a PNG so the design can be
// reviewed visually. Not part of the committed test suite.
//
//   flutter test tool/render_invites.dart --update-goldens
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
import 'package:musika/features/invites/invites_screen.dart';

/// The dark background the app paints behind every page.
const _bg = Color(0xFF080A09);

/// The invite the design mock shows.
const _invites = {
  'items': [
    {
      'id': 'i1',
      'recruiter_id': 'r1',
      'recruiter_name': 'Star Label PH',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
      'message': 'We want you for our label showcase in November.',
      'status': 'sent',
      'created_at': '2026-11-10T09:00:00Z',
    },
  ],
  'total': 1,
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
  testWidgets('render invites', (tester) async {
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
          if (options.path.contains('/invites/mine')) {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _invites));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AppShell(child: InvitesScreen())),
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
      matchesGoldenFile('preview/invites.png'),
    );
  });
}
