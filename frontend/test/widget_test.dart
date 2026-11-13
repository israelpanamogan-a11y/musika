import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/app.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/utils/format.dart';
import 'package:musika/core/widgets/musika_widgets.dart';
import 'package:musika/features/auth/forgot_password_screen.dart';
import 'package:musika/features/auth/login_screen.dart';
import 'package:musika/features/auth/reset_password_screen.dart';
import 'package:musika/features/auth/signup_screen.dart';
import 'package:musika/features/gigs/gig_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Load the real bundled fonts so text metrics match the shipped app.
  // Without this, flutter_test substitutes a wider placeholder font and
  // layout checks report false overflows.
  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await inter.load();
    await icons.load();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('formatPeso uses ₱ everywhere', () {
    expect(formatPeso(3000), '₱3,000');
    expect(formatPeso(15000), '₱15,000');
    expect(formatPeso(0), '₱0');
  });

  testWidgets('login renders fields and friendly error', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(FakeInterceptor((options) {
      if (options.path.contains('/auth/login')) {
        throw DioException(
          requestOptions: options,
          response: Response(requestOptions: options, statusCode: 401, data: {'detail': 'Invalid email or password.', 'code': 'invalid_credentials'}),
        );
      }
      if (options.path.contains('/auth/me')) {
        throw DioException(
          requestOptions: options,
          response: Response(requestOptions: options, statusCode: 401, data: {'detail': 'Missing bearer token.', 'code': 'not_authenticated'}),
        );
      }
      return null;
    }));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp(theme: musikaTheme(), home: const Scaffold(body: SingleChildScrollView(child: LoginScreen()))),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('loginEmail')), findsOneWidget);
    expect(find.byKey(const Key('loginPassword')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('loginEmail')), 'luna@musika.ph');
    await tester.enterText(find.byKey(const Key('loginPassword')), 'wrongpassword');
    await tester.tap(find.byKey(const Key('loginSubmit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid email or password'), findsOneWidget);
  });

  testWidgets('signup has role picker', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: musikaTheme(), home: const Scaffold(body: SingleChildScrollView(child: SignupScreen()))),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('signupRole')), findsOneWidget);
    expect(find.byKey(const Key('signupSubmit')), findsOneWidget);
    // Open the dropdown and check the three roles appear.
    await tester.tap(find.byKey(const Key('signupRole')));
    await tester.pumpAndSettle();
    expect(find.text('Client / Venue'), findsOneWidget);
    expect(find.text('Recruiter / Label'), findsOneWidget);
  });

  testWidgets('gig detail loads with fake API', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(FakeInterceptor((options) {
      if (options.path.contains('/gigs/g1')) {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'id': 'g1',
            'client_id': 'client-1',
            'client_name': 'Sunset Bar',
            'title': 'Friday Acoustic',
            'genre_needed': 'Acoustic',
            'location': 'Makati',
            'date': '2026-11-20',
            'budget': '5000',
            'description': 'Two-hour set',
            'status': 'open',
            'created_at': '2026-11-08T00:00:00Z',
            'updated_at': '2026-11-08T00:00:00Z',
            'applicant_count': 1,
          },
        );
      }
      return null;
    }));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          authProvider.overrideWith(() => FakeLoggedInNotifier()),
        ],
        child: MaterialApp(theme: musikaTheme(), home: Scaffold(body: SingleChildScrollView(child: GigDetailScreen(gigId: 'g1')))),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Friday Acoustic'), findsOneWidget);
    expect(find.byKey(const Key('applyMessage')), findsOneWidget);
    expect(find.byKey(const Key('applySubmit')), findsOneWidget);
  });

  testWidgets('forgot password screen asks for an email and confirms', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(FakeInterceptor((options) {
      if (options.path.contains('/auth/forgot-password')) {
        return Response(
          requestOptions: options,
          statusCode: 202,
          data: {'detail': 'If that email exists, a reset link is on its way.'},
        );
      }
      return null;
    }));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp(theme: musikaTheme(), home: const Scaffold(body: SingleChildScrollView(child: ForgotPasswordScreen()))),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('forgotEmail')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('forgotEmail')), 'luna@musika.ph');
    await tester.tap(find.byKey(const Key('forgotSubmit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('reset link is on its way'), findsOneWidget);
  });

  testWidgets('reset password screen validates matching passwords', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: musikaTheme(), home: const Scaffold(body: SingleChildScrollView(child: ResetPasswordScreen(token: 'abc123')))),
      ),
    );
    await tester.pump();
    await tester.enterText(find.byKey(const Key('resetPassword')), 'newpassword123');
    await tester.enterText(find.byKey(const Key('resetConfirm')), 'different123');
    await tester.tap(find.byKey(const Key('resetSubmit')));
    await tester.pump();
    expect(find.textContaining("Passwords don't match"), findsOneWidget);
  });

  testWidgets('status chips render', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: musikaTheme(),
        home: const Scaffold(
          body: Column(
            children: [
              StatusChip(status: 'open'),
              StatusChip(status: 'booked'),
              StatusChip(status: 'completed'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Booked'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
  });

  testWidgets('MusikaApp boots to home', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final dio = Dio();
    dio.options.baseUrl = 'http://test/api/v1';
    dio.interceptors.add(FakeInterceptor((options) {
      if (options.path.contains('/gigs')) {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {'items': <dynamic>[], 'total': 0, 'limit': 20, 'offset': 0},
        );
      }
      return null;
    }));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          authProvider.overrideWith(() => FakeLoggedOutNotifier()),
        ],
        child: const MusikaApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('Find your mix'), findsWidgets);
  });
}

class FakeInterceptor extends Interceptor {
  final Response? Function(RequestOptions) handler;
  FakeInterceptor(this.handler);
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler h) {
    try {
      final res = handler(options);
      if (res != null) {
        h.resolve(res);
        return;
      }
      h.next(options);
    } on DioException catch (e) {
      h.reject(e);
    }
  }
}

class FakeLoggedInNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async {
    return AuthState(
      user: MusikaUser(id: 'mus-1', role: 'musician', name: 'Luna', email: 'luna@test.ph', location: 'Manila'),
      loading: false,
      ready: true,
    );
  }
}

class FakeLoggedOutNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async {
    return AuthState(user: null, loading: false, ready: true);
  }
}
