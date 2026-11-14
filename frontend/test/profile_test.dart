import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/features/profile/profile_screen.dart';

const _profile = {
  'id': 'm1',
  'name': 'Luna Acoustic',
  'email': 'luna@test.ph',
  'location': 'Manila',
  'photo_url': null,
  'genres': ['Acoustic', 'Pop'],
  'bio': 'Acoustic covers and original OPM pop.',
  'rate_min': '3000',
  'available': true,
  'demo_link': 'https://youtube.com/@musika-demo',
  'average_rating': 5.0,
  'review_count': 12,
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

  Future<void> pumpProfile(
    WidgetTester tester, {
    List<Map<String, dynamic>>? saved,
  }) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (options.method == 'PUT' && options.path.contains('/profile/me')) {
          saved?.add(Map<String, dynamic>.from(options.data as Map));
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: _profile));
        } else if (options.path.contains('/auth/me')) {
          handler.resolve(Response(
            requestOptions: options,
            statusCode: 200,
            data: {
              'id': 'm1',
              'role': 'musician',
              'name': 'Luna Acoustic',
              'email': 'luna@test.ph',
              'location': 'Manila',
              'photo_url': null,
              'created_at': '2026-11-08T00:00:00Z',
            },
          ));
        } else if (options.path.contains('/profile/me')) {
          handler.resolve(Response(requestOptions: options, statusCode: 200, data: _profile));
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
          home: const Scaffold(body: ProfileScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('has the heading and the intro line', (tester) async {
    await pumpProfile(tester);
    expect(find.text('YOUR PROFILE'), findsOneWidget);
    expect(find.text('My profile'), findsOneWidget);
    expect(find.text('This is how venues see you. Keep it fresh!'), findsOneWidget);
  });

  testWidgets('labels sit above the fields, with help text', (tester) async {
    await pumpProfile(tester);
    expect(find.text('Name / stage name'), findsOneWidget);
    expect(find.text('Location'), findsOneWidget);
    expect(find.text('Genres'), findsOneWidget);
    expect(find.text('Comma separated, e.g. Acoustic, Pop'), findsOneWidget);
    expect(find.text('Bio'), findsOneWidget);
    expect(find.text('Rate from (₱ / hr)'), findsOneWidget);
    expect(find.text('Demo link'), findsOneWidget);
    expect(find.text('YouTube, SoundCloud…'), findsOneWidget);
  });

  testWidgets('the rate is grouped with thousands separators', (tester) async {
    await pumpProfile(tester);
    expect(find.text('3,000'), findsWidgets);
  });

  testWidgets('shows a preview of the musician card', (tester) async {
    await pumpProfile(tester);
    expect(find.text('PREVIEW'), findsOneWidget);
    expect(find.text('Luna Acoustic'), findsWidgets);
    expect(find.text('Manila · Acoustic, Pop'), findsOneWidget);
    // The bio is in the field and in the preview.
    expect(find.text('Acoustic covers and original OPM pop.'), findsNWidgets(2));
    // Once in the availability box, once in the preview.
    expect(find.text('Available for gigs'), findsNWidgets(2));
    expect(find.textContaining('This is how your card appears'), findsOneWidget);
  });

  testWidgets('the preview follows what you type', (tester) async {
    await pumpProfile(tester);
    expect(find.text('Manila · Acoustic, Pop'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Manila'),
      'Cebu',
    );
    await tester.pump();

    expect(find.text('Cebu · Acoustic, Pop'), findsOneWidget);
  });

  testWidgets('saving sends the rate as a plain number', (tester) async {
    final saved = <Map<String, dynamic>>[];
    await pumpProfile(tester, saved: saved);

    await tester.tap(find.byKey(const Key('profileSave')));
    await tester.pumpAndSettle();

    expect(saved, hasLength(1));
    expect(saved.first['rate_min'], '3000');
    expect(saved.first['name'], 'Luna Acoustic');
    expect(saved.first['genres'], ['Acoustic', 'Pop']);
  });

  testWidgets('offers the photo controls and the availability switch',
      (tester) async {
    await pumpProfile(tester);
    expect(find.byKey(const Key('photoUpload')), findsOneWidget);
    expect(find.text('Add a photo so people recognise you.'), findsOneWidget);
    expect(find.text('Venues can invite you while this is on.'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('turning the switch off marks the musician unavailable',
      (tester) async {
    final saved = <Map<String, dynamic>>[];
    await pumpProfile(tester, saved: saved);

    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(find.text('Currently booked'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profileSave')));
    await tester.pumpAndSettle();
    expect(saved.first['available'], false);
  });
}
