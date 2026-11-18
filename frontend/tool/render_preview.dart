// TEMPORARY: renders the homepage to a PNG so the design can be reviewed visually.
// Not part of the committed test suite (golden files are brittle across platforms).
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/widgets/app_shell.dart';
import 'package:musika/features/auth/login_screen.dart';
import 'package:musika/features/gigs/gig_board_screen.dart';
import 'package:musika/features/home/home_screen.dart';

const _musicians = {
  'items': [
    {
      'id': '1',
      'name': 'Luna Acoustic',
      'email': 'luna@musika.ph',
      'location': 'Manila',
      'genres': ['Acoustic', 'Pop'],
      'bio': 'Acoustic covers and original OPM pop.',
      'rate_min': '3000',
      'available': true,
      'demo_link': null,
      'average_rating': 4.9,
      'review_count': 12,
    },
    {
      'id': '2',
      'name': 'DJ Kiko Beats',
      'email': 'kiko@musika.ph',
      'location': 'Cebu',
      'genres': ['EDM', 'Hip-hop'],
      'bio': 'Club DJ and promoter.',
      'rate_min': '4500',
      'available': true,
      'demo_link': null,
      'average_rating': 4.8,
      'review_count': 29,
    },
    {
      'id': '3',
      'name': 'Aria Santos',
      'email': 'aria@musika.ph',
      'location': 'Cebu',
      'genres': ['Vocalist', 'Pop'],
      'bio': 'Powerhouse session vocalist.',
      'rate_min': '5000',
      'available': true,
      'demo_link': null,
      'average_rating': 5.0,
      'review_count': 8,
    },
    {
      'id': '4',
      'name': 'The Manila Strings',
      'email': 'strings@musika.ph',
      'location': 'Manila',
      'genres': ['Band', 'Classical'],
      'bio': 'Four-piece string ensemble.',
      'rate_min': '6000',
      'available': false,
      'demo_link': null,
      'average_rating': 4.7,
      'review_count': 19,
    },
  ],
  'total': 4,
  'limit': 20,
  'offset': 0,
};

const _gigs = {
  'items': [
    {
      'id': 'g1',
      'client_id': 'c1',
      'client_name': 'Sunset Bar',
      'title': 'Jazz trio for a rooftop evening',
      'genre_needed': 'Jazz',
      'location': 'Makati',
      'date': '2026-12-05',
      'budget': '12000',
      'description': 'Two sets, own instruments.',
      'status': 'open',
    },
    {
      'id': 'g2',
      'client_id': 'c2',
      'client_name': 'Westside Recording',
      'title': 'Session guitarist for an indie EP',
      'genre_needed': 'Guitar',
      'location': 'Manila',
      'date': '2026-11-12',
      'budget': '8000',
      'description': 'Studio session, 3 days.',
      'status': 'open',
    },
    {
      'id': 'g3',
      'client_id': 'c3',
      'client_name': 'Studio Somewhere',
      'title': 'Producer for a new R&B project',
      'genre_needed': 'Producer',
      'location': 'Remote',
      'date': null,
      'budget': '25000',
      'description': 'Flexible start, remote friendly.',
      'status': 'open',
    },
  ],
  'total': 3,
  'limit': 20,
  'offset': 0,
};

void main() {
  testWidgets('render home preview', (tester) async {
    tester.view.physicalSize = const Size(1440, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Load the bundled variable font so text renders (not placeholder boxes).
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
          } else if (options.path.contains('/gigs')) {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _gigs));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AppShell(child: HomeScreen())),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp.router(
          theme: musikaTheme(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await expectLater(
      find.byType(AppShell),
      matchesGoldenFile('preview/home.png'),
    );
  });

  testWidgets('render header', (tester) async {
    tester.view.physicalSize = const Size(1440, 780);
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
          } else if (options.path.contains('/gigs')) {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _gigs));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AppShell(child: HomeScreen())),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp.router(theme: musikaTheme(), routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/header.png'));
  });

  testWidgets('render gig board', (tester) async {
    tester.view.physicalSize = const Size(1440, 1500);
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
          if (options.path.contains('/gigs')) {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _gigs));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(body: SingleChildScrollView(child: GigBoardScreen())),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(find.byType(GigBoardScreen), matchesGoldenFile('preview/gigs.png'));
  });

  testWidgets('render login', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final loader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await loader.load();
    await icons.load();

    await tester.pumpWidget(
      MaterialApp(theme: musikaTheme(), home: const Scaffold(body: LoginScreen())),
    );
    await tester.pump();

    await expectLater(find.byType(LoginScreen), matchesGoldenFile('preview/login.png'));
  });

  testWidgets('render home at phone width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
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
          } else if (options.path.contains('/gigs')) {
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _gigs));
          } else {
            handler.next(options);
          }
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AppShell(child: HomeScreen())),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp.router(theme: musikaTheme(), routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await expectLater(
      find.byType(AppShell),
      matchesGoldenFile('preview/home-phone.png'),
    );
  });

  testWidgets('render footer', (tester) async {
    tester.view.physicalSize = const Size(1440, 620);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final loader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await loader.load();
    await icons.load();

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(body: SiteFooter()),
        ),
      ),
    );
    await tester.pump();

    await expectLater(find.byType(SiteFooter), matchesGoldenFile('preview/footer.png'));
  });
}



