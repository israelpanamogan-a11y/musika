// TEMPORARY: renders the new logo mark and the "Discover music" screen to
// PNGs so the design can be reviewed visually. Not part of the committed
// test suite.
//
//   flutter test tool/render_brand.dart --update-goldens
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/widgets/app_shell.dart';
import 'package:musika/core/widgets/musika_logo.dart';
import 'package:musika/features/songs/songs_screen.dart';

/// The dark background the app paints behind every page.
const _bg = Color(0xFF080A09);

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
      'name': 'Beatbox Ben',
      'email': 'ben@musika.ph',
      'location': 'Davao',
      'genres': ['Beatbox', 'Hip-hop'],
      'bio': 'Two-time Davao beatbox champ.',
      'rate_min': '2000',
      'available': false,
      'average_rating': 4.8,
      'review_count': 29,
    },
    {
      'id': '3',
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
      'id': '4',
      'name': 'DJ Kiko Beats',
      'email': 'kiko@musika.ph',
      'location': 'Cebu',
      'genres': ['EDM', 'Hip-hop'],
      'bio': 'Club DJ and promoter.',
      'rate_min': '4500',
      'available': true,
      'average_rating': 4.8,
      'review_count': 29,
    },
    {
      'id': '5',
      'name': 'Luna Acoustic',
      'email': 'luna@musika.ph',
      'location': 'Manila',
      'genres': ['Acoustic', 'Pop'],
      'bio': 'Acoustic covers.',
      'rate_min': '3000',
      'available': true,
      'average_rating': 4.9,
      'review_count': 12,
    },
    {
      'id': '6',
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
    {
      'id': '7',
      'name': 'Remix Rey',
      'email': 'rey@musika.ph',
      'location': 'Davao',
      'genres': ['Producer', 'Hip-hop'],
      'bio': 'Producer.',
      'rate_min': '5500',
      'available': true,
      'average_rating': 4.9,
      'review_count': 22,
    },
    {
      'id': '8',
      'name': 'The Manila Strings',
      'email': 'strings@musika.ph',
      'location': 'Manila',
      'genres': ['Band', 'Classical'],
      'bio': 'String ensemble.',
      'rate_min': '6000',
      'available': true,
      'average_rating': 4.9,
      'review_count': 31,
    },
  ],
  'total': 8,
  'limit': 12,
  'offset': 0,
};

void main() {
  testWidgets('render the logo mark', (tester) async {
    tester.view.physicalSize = const Size(900, 260);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final loader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await loader.load();
    await icons.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: musikaTheme(),
        home: Scaffold(
          backgroundColor: _bg,
          body: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MusikaMark(height: 120),
                const SizedBox(width: 30),
                const MusikaLogo(height: 34),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('preview/logo.png'),
    );
  });

  testWidgets('render discover music', (tester) async {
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
          if (options.path.contains('/musicians')) {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _musicians));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AppShell(child: SongsScreen())),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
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
      matchesGoldenFile('preview/songs.png'),
    );
  });
}
