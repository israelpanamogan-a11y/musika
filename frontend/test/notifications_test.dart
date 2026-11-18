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
import 'package:musika/features/notifications/notifications.dart';

const _dashboard = {
  'role': 'musician',
  'user_id': 'm1',
  'applications_pending': 1,
  'applications_accepted': 2,
  'applications_rejected': 0,
  'invites_waiting': 1,
  'average_rating': 5.0,
  'review_count': 2,
  'reply_needed_count': 1,
  'reply_needed_from': 'Star Label PH',
  'reply_needed_context': null,
  'recent_activity': [
    {
      'type': 'invite',
      'id': 'i1',
      'status': 'sent',
      'title': 'Star Label PH',
      'created_at': '2026-11-10T09:00:00Z',
    },
    {
      'type': 'application',
      'id': 'a1',
      'status': 'pending',
      'title': 'Friday Night Acoustic Set',
      'created_at': '2026-11-09T09:00:00Z',
    },
    {
      'type': 'application',
      'id': 'a2',
      'status': 'accepted',
      'title': 'AUDIT loop gig',
      'created_at': '2026-11-08T09:00:00Z',
    },
  ],
};

class _LoggedInNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: 'm1',
          role: 'musician',
          name: 'Luna Acoustic',
          email: 'luna@test.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}

Dashboard _dashboardFrom(Map<String, dynamic> data) =>
    Dashboard.fromJson(data);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await inter.load();
    await icons.load();
  });

  group('buildNotifications', () {
    test('turns recent activity into notifications', () {
      final items = buildNotifications(_dashboardFrom(_dashboard));
      expect(items, hasLength(3));

      expect(items[0].title, 'Invite from Star Label PH');
      expect(items[0].subtitle, 'Waiting for your answer');
      expect(items[0].route, '/invites/mine');
      expect(items[0].actionable, isTrue);

      expect(items[1].title, 'Application for Friday Night Acoustic Set');
      expect(items[1].subtitle, 'Waiting for the venue to decide');
      expect(items[1].route, '/applications/mine');
      expect(items[1].actionable, isTrue);

      expect(items[2].title, 'Application for AUDIT loop gig');
      expect(items[2].subtitle, 'You got the gig');
      expect(items[2].actionable, isFalse);
    });

    test('describes a gig for a client', () {
      final items = buildNotifications(_dashboardFrom({
        'role': 'client',
        'recent_activity': [
          {'type': 'gig', 'id': 'g1', 'status': 'open', 'title': 'Friday Night'},
        ],
      }));
      expect(items.single.title, 'Friday Night');
      expect(items.single.subtitle, 'Your gig is live and taking applications');
      expect(items.single.route, '/gigs/g1');
    });

    test('an empty dashboard gives no notifications', () {
      final items = buildNotifications(_dashboardFrom({'role': 'musician'}));
      expect(items, isEmpty);
    });
  });

  group('timeAgo', () {
    test('describes how long ago something was', () {
      final now = DateTime.now();
      expect(timeAgo(now.subtract(const Duration(seconds: 20))), 'just now');
      expect(timeAgo(now.subtract(const Duration(minutes: 5))), '5m ago');
      expect(timeAgo(now.subtract(const Duration(hours: 3))), '3h ago');
      expect(timeAgo(now.subtract(const Duration(days: 2))), '2d ago');
      expect(timeAgo(null), '');
    });
  });

  group('the header bell', () {
    Future<void> pumpShell(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final dio = Dio();
      dio.options.baseUrl = 'http://test/api/v1';
      dio.interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path.contains('/dashboard')) {
            handler.resolve(
              Response(requestOptions: options, statusCode: 200, data: _dashboard),
            );
          } else {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: {}));
          }
        },
      ));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioProvider.overrideWithValue(dio),
            authProvider.overrideWith(() => _LoggedInNotifier()),
          ],
          child: MaterialApp.router(
            theme: musikaTheme(),
            routerConfig: GoRouter(
              initialLocation: '/',
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const AppShell(child: SizedBox.shrink()),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('shows a badge with how many things are waiting',
        (tester) async {
      await pumpShell(tester);
      // One pending application plus one waiting invite.
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('clicking it opens the notification panel', (tester) async {
      await pumpShell(tester);

      expect(find.text('Notifications'), findsNothing);

      await tester.tap(find.byIcon(Icons.notifications_none));
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Invite from Star Label PH'), findsOneWidget);
      expect(find.text('Application for Friday Night Acoustic Set'), findsOneWidget);
    });

    testWidgets('mark all read clears the badge', (tester) async {
      await pumpShell(tester);
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.notifications_none));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();

      expect(find.text('2'), findsNothing);
    });

    testWidgets('the panel says when there is nothing', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final dio = Dio();
      dio.options.baseUrl = 'http://test/api/v1';
      dio.interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {'role': 'musician', 'recent_activity': []},
          ),
        ),
      ));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioProvider.overrideWithValue(dio),
            authProvider.overrideWith(() => _LoggedInNotifier()),
          ],
          child: MaterialApp.router(
            theme: musikaTheme(),
            routerConfig: GoRouter(
              initialLocation: '/',
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const AppShell(child: SizedBox.shrink()),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byIcon(Icons.notifications_none));
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(
        find.text('Nothing is waiting on you right now.'),
        findsOneWidget,
      );
    });
  });
}
