import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musika/core/api/auth_state.dart';
import 'package:musika/core/api/dio_client.dart';
import 'package:musika/core/api/models.dart';
import 'package:musika/core/api/photo_service.dart';
import 'package:musika/core/theme/musika_theme.dart';
import 'package:musika/core/widgets/musika_widgets.dart';
import 'package:musika/core/widgets/photo_row.dart';
import 'package:musika/features/profile/profile_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Load the real bundled fonts so text metrics match the shipped app.
  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await inter.load();
    await icons.load();
  });

  group('resolvePhotoUrl', () {
    test('the API origin drops the versioned path', () {
      // "http://host:8001/api/v1" -> "http://host:8001"
      expect(apiOrigin(), isNot(contains('/api')));
      expect(apiOrigin(), isNot(contains('/v1')));
      expect(apiOrigin(), endsWith(':8001'));
    });

    test('leaves an absolute URL alone', () {
      expect(resolvePhotoUrl('https://cdn.example/photo.png'), 'https://cdn.example/photo.png');
    });

    test('resolves a server-relative path against the API origin', () {
      expect(
        resolvePhotoUrl('/uploads/photos/u1/abc.png'),
        '${apiOrigin()}/uploads/photos/u1/abc.png',
      );
    });

    test('the resolved photo URL points at the uploads folder, not the API path', () {
      final url = resolvePhotoUrl('/uploads/photos/u1/abc.png')!;
      expect(url, contains('/uploads/photos/u1/abc.png'));
      expect(url, isNot(contains('/api/v1')));
    });

    test('returns null when there is no photo', () {
      expect(resolvePhotoUrl(null), isNull);
      expect(resolvePhotoUrl('   '), isNull);
    });
  });

  group('UserAvatar', () {
    testWidgets('shows initials when there is no photo', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(body: UserAvatar(name: 'Luna Moon')),
        ),
      );
      expect(find.text('LM'), findsOneWidget);
    });

    testWidgets('uses the photo when one is set', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(
            body: UserAvatar(name: 'Luna Moon', photoUrl: '/uploads/photos/u1/abc.png'),
          ),
        ),
      );
      // The image really points at the uploads folder on the API origin.
      final image = tester.widget<Image>(find.byType(Image));
      final provider = image.image as NetworkImage;
      expect(provider.url, '${apiOrigin()}/uploads/photos/u1/abc.png');
      expect(provider.url, isNot(contains('/api/v1')));
      // The initials stay underneath as the loading / fallback layer.
      expect(find.text('LM'), findsOneWidget);
    });

    testWidgets('falls back to a single letter', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: musikaTheme(),
          home: const Scaffold(body: UserAvatar(name: 'Cher')),
        ),
      );
      expect(find.text('C'), findsOneWidget);
    });
  });

  group('PhotoRow', () {
    testWidgets('offers upload when there is no photo', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: musikaTheme(),
          home: Scaffold(
            body: PhotoRow(photoUrl: null, name: 'Luna', busy: false, onUpload: () {}),
          ),
        ),
      );
      expect(find.byKey(const Key('photoUpload')), findsOneWidget);
      expect(find.text('Upload photo'), findsOneWidget);
      expect(find.byKey(const Key('photoRemove')), findsNothing);
    });

    testWidgets('offers change and remove once a photo exists', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: musikaTheme(),
          home: Scaffold(
            body: PhotoRow(
              photoUrl: '/uploads/photos/u1/abc.png',
              name: 'Luna',
              busy: false,
              onUpload: () {},
              onRemove: () {},
            ),
          ),
        ),
      );
      expect(find.text('Change photo'), findsOneWidget);
      expect(find.byKey(const Key('photoRemove')), findsOneWidget);
    });

    testWidgets('disables the controls while busy', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: musikaTheme(),
          home: Scaffold(
            body: PhotoRow(photoUrl: null, name: 'Luna', busy: true, onUpload: () => taps++),
          ),
        ),
      );
      final button = tester.widget<OutlinedButton>(find.byKey(const Key('photoUpload')));
      expect(button.onPressed, isNull);
      expect(taps, 0);
    });

    testWidgets('the upload button is tappable when idle', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: musikaTheme(),
          home: Scaffold(
            body: PhotoRow(photoUrl: null, name: 'Luna', busy: false, onUpload: () => taps++),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('photoUpload')));
      expect(taps, 1);
    });
  });

  group('profile screen photo flow', () {
    testWidgets('uploading a photo updates the preview', (tester) async {
      tester.view.physicalSize = const Size(1200, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final dio = _fakeDio(
        onUpload: () => Response(
          requestOptions: RequestOptions(path: '/profile/photo'),
          statusCode: 200,
          data: {'photo_url': '/uploads/photos/u1/new.png'},
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioProvider.overrideWithValue(dio),
            authProvider.overrideWith(() => FakeLoggedInNotifier()),
            photoPickerProvider.overrideWithValue(const FakePicker()),
          ],
          child: MaterialApp(
            theme: musikaTheme(),
            home: const Scaffold(body: SingleChildScrollView(child: ProfileScreen())),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Upload photo'), findsOneWidget);

      await tester.tap(find.byKey(const Key('photoUpload')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // The server's URL is now shown, and the button offers to change it.
      expect(find.text('Change photo'), findsOneWidget);
      expect(find.text('Photo updated.'), findsOneWidget);
    });

    testWidgets('a rejected upload shows the server message', (tester) async {
      tester.view.physicalSize = const Size(1200, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final dio = _fakeDio(
        onUpload: () => throw DioException(
          requestOptions: RequestOptions(path: '/profile/photo'),
          response: Response(
            requestOptions: RequestOptions(path: '/profile/photo'),
            statusCode: 415,
            data: {'detail': 'Only JPEG, PNG or WebP images are allowed.', 'code': 'unsupported_media_type'},
          ),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioProvider.overrideWithValue(dio),
            authProvider.overrideWith(() => FakeLoggedInNotifier()),
            photoPickerProvider.overrideWithValue(const FakePicker()),
          ],
          child: MaterialApp(
            theme: musikaTheme(),
            home: const Scaffold(body: SingleChildScrollView(child: ProfileScreen())),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const Key('photoUpload')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.textContaining('Only JPEG, PNG or WebP'), findsOneWidget);
      // The preview is unchanged — the upload did not happen.
      expect(find.text('Upload photo'), findsOneWidget);
    });

    testWidgets('cancelling the file dialog changes nothing', (tester) async {
      tester.view.physicalSize = const Size(1200, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var uploads = 0;
      final dio = _fakeDio(onUpload: () {
        uploads++;
        return Response(
          requestOptions: RequestOptions(path: '/profile/photo'),
          statusCode: 200,
          data: {'photo_url': '/uploads/photos/u1/new.png'},
        );
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioProvider.overrideWithValue(dio),
            authProvider.overrideWith(() => FakeLoggedInNotifier()),
            photoPickerProvider.overrideWithValue(const CancellingPicker()),
          ],
          child: MaterialApp(
            theme: musikaTheme(),
            home: const Scaffold(body: SingleChildScrollView(child: ProfileScreen())),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const Key('photoUpload')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(uploads, 0);
      expect(find.text('Upload photo'), findsOneWidget);
    });

    testWidgets('removing a photo clears the preview', (tester) async {
      tester.view.physicalSize = const Size(1200, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var deleted = false;
      final dio = _fakeDio(
        profilePhotoUrl: '/uploads/photos/u1/old.png',
        onDelete: () {
          deleted = true;
          return Response(
            requestOptions: RequestOptions(path: '/profile/photo'),
            statusCode: 200,
            data: {'photo_url': null},
          );
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dioProvider.overrideWithValue(dio),
            authProvider.overrideWith(() => FakeLoggedInNotifier()),
          ],
          child: MaterialApp(
            theme: musikaTheme(),
            home: const Scaffold(body: SingleChildScrollView(child: ProfileScreen())),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Change photo'), findsOneWidget);

      await tester.tap(find.byKey(const Key('photoRemove')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(deleted, isTrue);
      expect(find.text('Upload photo'), findsOneWidget);
      expect(find.text('Photo removed.'), findsOneWidget);
    });
  });
}

/// A dio that answers the handful of calls the profile screen makes.
Dio _fakeDio({
  String? profilePhotoUrl,
  Response? Function()? onUpload,
  Response? Function()? onDelete,
}) {
  final dio = Dio();
  dio.options.baseUrl = 'http://test/api/v1';
  dio.interceptors.add(
    FakeInterceptor((options) {
      final path = options.path;
      if (path.contains('/profile/me') && options.method == 'GET') {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'id': 'u1',
            'name': 'Luna Moon',
            'email': 'luna@test.ph',
            'location': 'Manila',
            'photo_url': profilePhotoUrl,
            'genres': ['Acoustic'],
            'bio': 'Singer.',
            'rate_min': '1500',
            'available': true,
            'demo_link': null,
            'average_rating': null,
            'review_count': 0,
            'created_at': '2026-11-08T00:00:00Z',
          },
        );
      }
      if (path.contains('/profile/photo') && options.method == 'POST') {
        return onUpload?.call();
      }
      if (path.contains('/profile/photo') && options.method == 'DELETE') {
        return onDelete?.call();
      }
      if (path.contains('/auth/me')) {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'id': 'u1',
            'role': 'musician',
            'name': 'Luna Moon',
            'email': 'luna@test.ph',
            'location': 'Manila',
            'photo_url': profilePhotoUrl,
            'created_at': '2026-11-08T00:00:00Z',
          },
        );
      }
      return null;
    }),
  );
  return dio;
}

/// A picker that always "chooses" a 1-byte PNG.
class FakePicker implements PhotoPicker {
  const FakePicker();

  @override
  Future<PickedPhoto?> pick() async =>
      const PickedPhoto(name: 'me.png', bytes: [0x89, 0x50, 0x4E, 0x47]);
}

/// A picker the user dismisses.
class CancellingPicker implements PhotoPicker {
  const CancellingPicker();

  @override
  Future<PickedPhoto?> pick() async => null;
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
      user: MusikaUser(id: 'u1', role: 'musician', name: 'Luna Moon', email: 'luna@test.ph', location: 'Manila'),
      loading: false,
      ready: true,
    );
  }
}
