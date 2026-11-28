// The top navigation uses one shared green underline that slides between
// tabs. These tests cover the parts that are easy to regress: it follows the
// route, matches the active text's width, ignores hover, and hides away from
// the tab routes.
import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/widgets/app_shell.dart';

class _As extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(
    user: MusikaUser(
      id: 'c1',
      role: 'client',
      name: 'Tester',
      email: 't@test.ph',
      location: 'Manila',
    ),
    loading: false,
    ready: true,
  );
}

Dio _dio() {
  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: <String, dynamic>{},
          ),
        );
      },
    ),
  );
  return dio;
}

Future<GoRouter> _pump(
  WidgetTester tester, {
  String location = '/dashboard',
}) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: location,
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          for (final path in [
            '/',
            '/dashboard',
            '/gigs',
            '/musicians',
            '/gigs/mine',
            '/profile/me',
            '/pricing',
            '/gigs/g1',
          ])
            GoRoute(
              path: path,
              pageBuilder: (_, state) => NoTransitionPage(
                key: state.pageKey,
                child: const PageBody(child: SizedBox()),
              ),
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(_As.new),
        dioProvider.overrideWithValue(_dio()),
      ],
      child: MaterialApp.router(theme: musikaTheme(), routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  return router;
}

Finder get _indicator => find.byType(AnimatedPositioned);

void main() {
  testWidgets('the soft box wraps the tab of the current route', (
    tester,
  ) async {
    await _pump(tester, location: '/dashboard');

    final indicator = tester.getRect(_indicator);
    final tab = tester.getRect(find.text('Dashboard'));
    expect(indicator.left, closeTo(tab.left - 14, 1));
    expect(indicator.width, closeTo(tab.width + 28, 1));
    expect(indicator.top, closeTo(tab.top - 8, 1));
    expect(indicator.height, closeTo(tab.height + 16, 1));
  });

  testWidgets('clicking another tab slides the box to that tab', (
    tester,
  ) async {
    final router = await _pump(tester, location: '/dashboard');

    await tester.tap(find.text('Musicians'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/musicians');
    final indicator = tester.getRect(_indicator);
    final tab = tester.getRect(find.text('Musicians'));
    expect(indicator.left, closeTo(tab.left - 14, 1));
    expect(indicator.width, closeTo(tab.width + 28, 1));
  });

  testWidgets('the box is in flight halfway through the move', (tester) async {
    await _pump(tester, location: '/dashboard');
    final from = tester.getRect(_indicator).left;
    final to = tester.getRect(find.text('Musicians')).left - 14;

    await tester.tap(find.text('Musicians'));
    await tester.pump();
    // One more frame lets the post-layout measurement set the new target;
    // then advance half the 300 ms animation.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final mid = tester.getRect(_indicator).left;
    // Musicians sits to the left of Dashboard, so the box is moving from
    // `from` down to `to`.
    expect(mid, lessThan(from));
    expect(mid, greaterThan(to));
  });

  testWidgets('hovering another tab does not move the box', (tester) async {
    await _pump(tester, location: '/dashboard');
    final before = tester.getRect(_indicator);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Musicians')));
    await tester.pumpAndSettle();

    expect(tester.getRect(_indicator), before);
  });

  testWidgets('the box is hidden away from the tab routes', (tester) async {
    await _pump(tester, location: '/gigs/g1');
    expect(_indicator, findsNothing);
  });
}
