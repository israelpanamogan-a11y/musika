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
import 'package:musika/features/auth/forgot_password_screen.dart';
import 'package:musika/features/auth/login_screen.dart';
import 'package:musika/features/auth/reset_password_screen.dart';
import 'package:musika/features/auth/signup_screen.dart';
import 'package:musika/features/musicians/musicians_screen.dart';

const _musicians = {
  'items': [
    {
      'id': 'm1', 'name': 'Aria Santos', 'email': 'aria@musika.ph', 'location': 'Manila',
      'genres': ['Vocalist', 'Pop', 'R&B'],
      'bio': 'Powerhouse session vocalist for recordings, gigs and events.',
      'rate_min': '5000', 'available': true, 'demo_link': null,
      'average_rating': 5.0, 'review_count': 8,
    },
    {
      'id': 'm2', 'name': 'Beatbox Ben', 'email': 'ben@musika.ph', 'location': 'Davao',
      'genres': ['Beatbox', 'Hip-hop'],
      'bio': 'Champion beatboxer. Live loops, percussion, hip-hop and performance.',
      'rate_min': '2000', 'available': true, 'demo_link': null,
      'average_rating': 4.6, 'review_count': 14,
    },
    {
      'id': 'm3', 'name': 'DJ Cebuana Cheche', 'email': 'cheche@musika.ph', 'location': 'Cagayan de Oro',
      'genres': ['EDM', 'House'],
      'bio': 'Open-format technician bringing house nights and big-room energy to life.',
      'rate_min': '3800', 'available': false, 'demo_link': null,
      'average_rating': 4.4, 'review_count': 21,
    },
    {
      'id': 'm4', 'name': 'DJ Kiko Beats', 'email': 'kiko@musika.ph', 'location': 'Cebu',
      'genres': ['DJ', 'Hip-hop'],
      'bio': 'Club DJ and promoter. Open-format hip-hop, mashups and event sets.',
      'rate_min': '4500', 'available': true, 'demo_link': null,
      'average_rating': 4.8, 'review_count': 29,
    },
    {
      'id': 'm5', 'name': 'Luna Acoustic', 'email': 'luna@musika.ph', 'location': 'Manila',
      'genres': ['Acoustic', 'Pop'],
      'bio': 'Acoustic covers and original OPM for coffee, weddings and events.',
      'rate_min': '3000', 'available': true, 'demo_link': null,
      'average_rating': 4.9, 'review_count': 12,
    },
    {
      'id': 'm6', 'name': 'Marco Mendoza', 'email': 'marco@musika.ph', 'location': 'Quezon City',
      'genres': ['Guitar', 'Classical'],
      'bio': 'Classical and fingerstyle guitarist for events and studio work.',
      'rate_min': '2800', 'available': true, 'demo_link': null,
      'average_rating': 4.7, 'review_count': 19,
    },
    {
      'id': 'm7', 'name': 'Remix Rey', 'email': 'rey@musika.ph', 'location': 'Davao',
      'genres': ['Producer', 'Hip-hop'],
      'bio': 'Producer and mixer for OPM, rap and electronic releases.',
      'rate_min': '5500', 'available': true, 'demo_link': null,
      'average_rating': 4.5, 'review_count': 11,
    },
    {
      'id': 'm8', 'name': 'The Manila Strings', 'email': 'strings@musika.ph', 'location': 'Manila',
      'genres': ['Band', 'Classical'],
      'bio': 'Four-piece string ensemble for weddings and corporate events.',
      'rate_min': '6000', 'available': false, 'demo_link': null,
      'average_rating': 4.8, 'review_count': 25,
    },
  ],
  'total': 8, 'limit': 20, 'offset': 0,
};

const _dashboard = {
  'role': 'musician', 'user_id': 'm1',
  'applications_pending': 2, 'applications_accepted': 1, 'applications_rejected': 0,
  'applications_withdrawn': 0, 'upcoming_booked_gigs': 1, 'invites_waiting': 1,
  'average_rating': 4.9, 'review_count': 12, 'recent_activity': <dynamic>[],
};

class _LoggedIn extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(id: 'm1', role: 'musician', name: 'Luna Acoustic', email: 'luna@musika.ph', location: 'Manila'),
        loading: false,
        ready: true,
      );
}

class _LoggedOut extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(user: null, loading: false, ready: true);
}

Future<void> pump(WidgetTester tester, Widget screen, {bool loggedIn = true, Size size = const Size(1440, 1000)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) {
      if (options.path.contains('/musicians')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _musicians));
      } else if (options.path.contains('/dashboard')) {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: _dashboard));
      } else {
        handler.resolve(Response(requestOptions: options, statusCode: 200, data: {'items': <dynamic>[], 'total': 0, 'limit': 20, 'offset': 0}));
      }
    },
  ));

  final router = GoRouter(
    initialLocation: '/',
    routes: [GoRoute(path: '/', builder: (_, _) => AppShell(child: screen))],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(dio),
        authProvider.overrideWith(() => loggedIn ? _LoggedIn() : _LoggedOut()),
      ],
      child: MaterialApp.router(theme: musikaTheme(), routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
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

  testWidgets('musician directory', (tester) async {
    await pump(tester, const MusiciansScreen(), size: const Size(1440, 1180));
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/musicians.png'));
  });

  testWidgets('login', (tester) async {
    await pump(tester, const LoginScreen(), loggedIn: false, size: const Size(1440, 900));
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/login.png'));
  });

  testWidgets('forgot password', (tester) async {
    await pump(tester, const ForgotPasswordScreen(), loggedIn: false, size: const Size(1440, 900));
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/forgot.png'));
  });

  testWidgets('reset password', (tester) async {
    await pump(tester, const ResetPasswordScreen(token: 'abc'), loggedIn: false, size: const Size(1440, 900));
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/reset.png'));
  });

  testWidgets('signup', (tester) async {
    await pump(tester, const SignupScreen(), loggedIn: false, size: const Size(1440, 1000));
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/signup.png'));
  });
}
