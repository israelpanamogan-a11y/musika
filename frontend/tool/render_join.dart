import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/widgets/app_shell.dart';
import 'package:musika/features/auth/signup_screen.dart';

class _LoggedOut extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(user: null, loading: false, ready: true);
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

  testWidgets('render join musika', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) => handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: {'items': <dynamic>[], 'total': 0, 'limit': 20, 'offset': 0})),
    ));

    final router = GoRouter(
      initialLocation: '/signup',
      routes: [
        GoRoute(path: '/signup', builder: (_, _) => const AppShell(child: SignupScreen())),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          authProvider.overrideWith(() => _LoggedOut()),
        ],
        child: MaterialApp.router(theme: musikaTheme(), routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/join.png'));
  });
}
