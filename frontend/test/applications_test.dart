import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/applications/my_applications_screen.dart';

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

  Future<void> pumpApplications(
    WidgetTester tester, {
    List<String>? withdrawn,
  }) async {
    tester.view.physicalSize = const Size(1200, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (options.path.contains('/withdraw')) {
          withdrawn?.add(options.path);
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: {}));
        } else if (options.path.contains('/applications/mine')) {
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: _applications));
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
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(body: MyApplicationsScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('has the heading and the intro line', (tester) async {
    await pumpApplications(tester);
    expect(find.text('YOUR APPLICATIONS'), findsOneWidget);
    expect(find.text('My applications'), findsOneWidget);
    expect(find.text('Follow each application until a decision.'), findsOneWidget);
  });

  testWidgets('shows a filter pill for each status with its count',
      (tester) async {
    await pumpApplications(tester);
    expect(find.byKey(const Key('filter-all')), findsOneWidget);
    expect(find.byKey(const Key('filter-pending')), findsOneWidget);
    expect(find.byKey(const Key('filter-accepted')), findsOneWidget);
    expect(find.byKey(const Key('filter-rejected')), findsOneWidget);
    expect(find.byKey(const Key('filter-completed')), findsOneWidget);
    // All 3, Pending 1, Accepted 2; empty filters print no count.
    expect(find.text('3'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('lists every application with its message and status',
      (tester) async {
    await pumpApplications(tester);
    expect(find.text('AUDIT loop gig'), findsOneWidget);
    expect(find.text('I can play'), findsOneWidget);
    expect(find.text('ACCEPTANCE Friday Acoustic'), findsOneWidget);
    expect(find.text('Available Friday'), findsOneWidget);
    expect(find.text('Friday Night Acoustic Set'), findsOneWidget);
    expect(
      find.text('Hi! I play acoustic sets weekly around Manila.'),
      findsOneWidget,
    );
  });

  testWidgets('shows initials from the first two words of the gig title',
      (tester) async {
    await pumpApplications(tester);
    expect(find.text('AL'), findsOneWidget);
    expect(find.text('AF'), findsOneWidget);
    expect(find.text('FN'), findsOneWidget);
  });

  testWidgets('a pending application can be withdrawn', (tester) async {
    final withdrawn = <String>[];
    await pumpApplications(tester, withdrawn: withdrawn);

    expect(find.widgetWithText(OutlinedButton, 'Withdraw'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'View gig'), findsNWidgets(2));

    final button = find.byKey(const Key('withdraw-a3'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(withdrawn, isNotEmpty);
    expect(withdrawn.first, contains('a3'));
  });

  testWidgets('filtering by pending shows only the pending one',
      (tester) async {
    await pumpApplications(tester);

    await tester.tap(find.byKey(const Key('filter-pending')));
    await tester.pump();

    expect(find.text('Friday Night Acoustic Set'), findsOneWidget);
    expect(find.text('AUDIT loop gig'), findsNothing);
    expect(find.text('ACCEPTANCE Friday Acoustic'), findsNothing);
  });

  testWidgets('the all filter shows everything again', (tester) async {
    await pumpApplications(tester);

    await tester.tap(find.byKey(const Key('filter-pending')));
    await tester.pump();
    expect(find.text('AUDIT loop gig'), findsNothing);

    await tester.tap(find.byKey(const Key('filter-all')));
    await tester.pump();
    expect(find.text('AUDIT loop gig'), findsOneWidget);
    expect(find.text('Friday Night Acoustic Set'), findsOneWidget);
  });

  testWidgets('offers a way to find more gigs', (tester) async {
    await pumpApplications(tester);
    expect(find.widgetWithText(ElevatedButton, 'Browse gigs'), findsOneWidget);
  });
}
