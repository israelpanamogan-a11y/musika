import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/widgets/musika_logo.dart';
import 'package:musika/features/songs/songs_screen.dart';

const _musicians = {
  'items': [
    {
      'id': '1',
      'name': 'Aria Santos',
      'email': 'aria@musika.ph',
      'location': 'Cebu',
      'genres': ['Vocalist', 'Pop'],
      'bio': 'Powerhouse session vocalist.',
      'rate_min': '5000',
      'available': true,
      'average_rating': 5.0,
      'review_count': 8,
    },
    {
      'id': '2',
      'name': 'DJ Cebuana Cheche',
      'email': 'cheche@musika.ph',
      'location': 'Cagayan de Oro',
      'genres': ['EDM', 'House'],
      'bio': 'Open format.',
      'rate_min': '3800',
      'available': true,
      'average_rating': 4.9,
      'review_count': 12,
    },
    {
      'id': '3',
      'name': 'Marco Mendoza',
      'email': 'marco@musika.ph',
      'location': 'Quezon City',
      'genres': ['Guitar', 'Acoustic'],
      'bio': 'Session guitarist.',
      'rate_min': '2800',
      'available': false,
      'average_rating': 4.7,
      'review_count': 18,
    },
  ],
  'total': 3,
  'limit': 12,
  'offset': 0,
};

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

  Future<void> pumpSongs(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) => handler.resolve(
        Response(requestOptions: options, statusCode: 200, data: _musicians),
      ),
    ));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(body: SongsScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('has the heading and the intro line', (tester) async {
    await pumpSongs(tester);
    expect(find.text('FRESH FROM THE COMMUNITY'), findsOneWidget);
    expect(find.text('Discover music'), findsOneWidget);
    expect(
      find.text('Original tracks from independent artists on Musika. Your next favorite starts here.'),
      findsOneWidget,
    );
  });

  testWidgets('shows a pill for each genre, with All active', (tester) async {
    await pumpSongs(tester);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Indie / Folk'), findsOneWidget);
    expect(find.text('Pop'), findsOneWidget);
    expect(find.text('Electronic'), findsOneWidget);
    expect(find.text('Punk / Soul'), findsOneWidget);
  });

  testWidgets('lists every track with its artist', (tester) async {
    await pumpSongs(tester);
    expect(find.text('Aria Santos'), findsOneWidget);
    expect(find.text('DJ Cebuana Cheche'), findsOneWidget);
    expect(find.text('Marco Mendoza'), findsOneWidget);
    // The track titles are placeholders, cycling like the reference design.
    expect(find.text('After the rain'), findsOneWidget);
  });

  testWidgets('a genre pill narrows the list', (tester) async {
    await pumpSongs(tester);
    expect(find.text('Aria Santos'), findsOneWidget);

    // "Electronic" matches the EDM / House artist.
    await tester.tap(find.text('Electronic'));
    await tester.pump();

    expect(find.text('DJ Cebuana Cheche'), findsOneWidget);
    expect(find.text('Aria Santos'), findsNothing);
    expect(find.text('Marco Mendoza'), findsNothing);
  });

  testWidgets('the share band invites artists to publish', (tester) async {
    await pumpSongs(tester);
    expect(find.text('SHARE YOUR SOUND'), findsOneWidget);
    expect(
      find.textContaining('Made something worth hearing?'),
      findsOneWidget,
    );
    expect(find.widgetWithText(ElevatedButton, 'Publish a song'), findsOneWidget);
  });

  group('the logo', () {
    testWidgets('the mark is wider than it is tall', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: MusikaMark(height: 40))),
        ),
      );
      final size = tester.getSize(find.byType(MusikaMark));
      expect(size.height, 40);
      expect(size.width, greaterThan(size.height));
    });

    testWidgets('the wordmark can be turned off', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: MusikaLogo(height: 40))),
        ),
      );
      expect(find.textContaining('musika'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: MusikaLogo(height: 40, showWordmark: false)),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('musika'), findsNothing);
      expect(find.byType(MusikaMark), findsOneWidget);
    });
  });
}
