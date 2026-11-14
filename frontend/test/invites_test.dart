import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/invites/invites_screen.dart';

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
    {
      'id': 'i2',
      'recruiter_id': 'r2',
      'recruiter_name': 'OPM Records',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
      'message': 'Session work in December.',
      'status': 'accepted',
      'created_at': '2026-11-09T09:00:00Z',
    },
    {
      'id': 'i3',
      'recruiter_id': 'r3',
      'recruiter_name': 'Sunset Bar',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
      'message': 'Friday slot.',
      'status': 'declined',
      'created_at': '2026-11-08T09:00:00Z',
    },
  ],
  'total': 3,
  'limit': 50,
  'offset': 0,
};

class _LoggedInNotifier extends AuthNotifier {
  _LoggedInNotifier(this.role);
  final String role;
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: 'm1',
          role: role,
          name: role == 'musician' ? 'Luna Acoustic' : 'Star Label PH',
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

  Future<void> pumpInvites(
    WidgetTester tester, {
    String role = 'musician',
    List<String>? responded,
  }) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (options.method == 'POST' && options.path.contains('/invites/')) {
          responded?.add(options.path);
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: {}));
        } else if (options.path.contains('/invites/mine')) {
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: _invites));
        } else {
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: {}));
        }
      },
    ));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          authProvider.overrideWith(() => _LoggedInNotifier(role)),
        ],
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(body: InvitesScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('has the heading and the intro line', (tester) async {
    await pumpInvites(tester);
    expect(find.text('YOUR INVITES'), findsOneWidget);
    expect(find.text('Invites'), findsOneWidget);
    expect(find.text('Invites sent to you. Accept or decline.'), findsOneWidget);
  });

  testWidgets('shows a filter pill for each status with its count',
      (tester) async {
    await pumpInvites(tester);
    expect(find.byKey(const Key('filter-waiting')), findsOneWidget);
    expect(find.byKey(const Key('filter-accepted')), findsOneWidget);
    expect(find.byKey(const Key('filter-declined')), findsOneWidget);
    // Waiting 1, Accepted 1, Declined 1
    expect(find.text('1'), findsNWidgets(3));
  });

  testWidgets('shows only the invites that are waiting', (tester) async {
    await pumpInvites(tester);
    expect(find.text('Star Label PH'), findsOneWidget);
    expect(find.text('Invite for you'), findsOneWidget);
    expect(
      find.text('We want you for our label showcase in November.'),
      findsOneWidget,
    );
    expect(find.text('OPM Records'), findsNothing);
  });

  testWidgets('shows initials from the first two words', (tester) async {
    await pumpInvites(tester);
    // "Star Label PH" reads "SL"
    expect(find.text('SL'), findsOneWidget);
  });

  testWidgets('a waiting invite can be accepted or declined', (tester) async {
    final responded = <String>[];
    await pumpInvites(tester, responded: responded);

    expect(find.widgetWithText(ElevatedButton, 'Accept'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Decline'), findsOneWidget);

    await tester.tap(find.byKey(const Key('accept-i1')));
    await tester.pumpAndSettle();
    expect(responded.first, contains('accept'));
  });

  testWidgets('filtering by accepted shows the accepted invite',
      (tester) async {
    await pumpInvites(tester);

    await tester.tap(find.byKey(const Key('filter-accepted')));
    await tester.pump();

    expect(find.text('OPM Records'), findsOneWidget);
    expect(find.text('Star Label PH'), findsNothing);
  });

  testWidgets('a recruiter sees the invites they sent', (tester) async {
    await pumpInvites(tester, role: 'recruiter');
    expect(find.text('Invites you sent. See who said yes.'), findsOneWidget);
    expect(find.text('You sent this invite'), findsOneWidget);
    // A recruiter cannot accept on the musician's behalf.
    expect(find.widgetWithText(ElevatedButton, 'Accept'), findsNothing);
  });
}
