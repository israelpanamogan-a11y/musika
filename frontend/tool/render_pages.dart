// TEMPORARY: renders the remaining inner pages to PNGs so the design can be
// reviewed visually against the reference. Not part of the committed suite.
//
//   flutter test tool/render_pages.dart --update-goldens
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
import 'package:musika/features/applications/my_applications_screen.dart';
import 'package:musika/features/gigs/gig_detail_screen.dart';
import 'package:musika/features/gigs/gig_form_screen.dart';
import 'package:musika/features/invites/invites_screen.dart';
import 'package:musika/features/musicians/musician_detail_screen.dart';
import 'package:musika/features/musicians/musicians_screen.dart';
import 'package:musika/features/reviews/review_screen.dart';
import 'package:musika/features/songs/songs_screen.dart';

/// The dark background the app paints behind every page.
const _bg = Color(0xFF080A09);

const _gig = {
  'id': 'g1',
  'client_id': 'c1',
  'client_name': 'Cafe Lumen',
  'title': 'Friday Night Acoustic Set',
  'genre_needed': 'Acoustic, Pop',
  'location': 'Manila',
  'date': '2026-11-20',
  'budget': '3500',
  'description':
      'Cozy acoustic night for 60 guests. Two 45-minute sets, original songs welcome. Sound system and a small stage provided.',
  'status': 'open',
  'applicant_count': 2,
  'created_at': '2026-11-08T00:00:00Z',
};

const _applicants = {
  'items': [
    {
      'id': 'a1',
      'gig_id': 'g1',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
      'gig_title': 'Friday Night Acoustic Set',
      'gig_status': 'open',
      'message': 'Hi! I play acoustic sets weekly around Manila.',
      'status': 'pending',
      'created_at': '2026-11-08T00:00:00Z',
    },
    {
      'id': 'a2',
      'gig_id': 'g1',
      'musician_id': 'm2',
      'musician_name': 'Marco Mendoza',
      'gig_title': 'Friday Night Acoustic Set',
      'gig_status': 'open',
      'message': 'Available all November. Fingerstyle and classical sets.',
      'status': 'pending',
      'created_at': '2026-11-09T00:00:00Z',
    },
  ],
  'total': 2,
  'limit': 50,
  'offset': 0,
};

const _applicantsBooked = {
  'items': [
    {
      'id': 'a1',
      'gig_id': 'g2',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
      'gig_title': 'AUDIT loop gig',
      'gig_status': 'booked',
      'message': 'I can play',
      'status': 'accepted',
      'created_at': '2026-11-08T00:00:00Z',
    },
    {
      'id': 'a2',
      'gig_id': 'g2',
      'musician_id': 'm2',
      'musician_name': 'Beatbox Ben',
      'gig_title': 'AUDIT loop gig',
      'gig_status': 'booked',
      'message': 'Loops and live percussion.',
      'status': 'rejected',
      'created_at': '2026-11-09T00:00:00Z',
    },
  ],
  'total': 2,
  'limit': 50,
  'offset': 0,
};

const _musicians = {
  'items': [
    {
      'id': 'm1',
      'name': 'Aria Santos',
      'location': 'Cebu',
      'genres': ['Vocalist', 'Pop', 'R&B'],
      'bio': 'Powerhouse session vocalist. Recording, jingles and live bands.',
      'rate_min': '5000',
      'available': true,
      'photo_url': null,
      'average_rating': 4.9,
      'review_count': 12,
    },
    {
      'id': 'm2',
      'name': 'Beatbox Ben',
      'location': 'Davao',
      'genres': ['Beatbox', 'Hip-hop'],
      'bio': 'Two-time Davao beatbox champ. Loops and live percussion.',
      'rate_min': '2000',
      'available': false,
      'photo_url': null,
      'average_rating': 4.7,
      'review_count': 8,
    },
    {
      'id': 'm3',
      'name': 'DJ Cebuana Cheche',
      'location': 'Cagayan de Oro',
      'genres': ['EDM', 'House'],
      'bio': 'Open-format DJ. House nights and bar gigs.',
      'rate_min': '3800',
      'available': true,
      'photo_url': null,
      'average_rating': 4.6,
      'review_count': 5,
    },
    {
      'id': 'm4',
      'name': 'DJ Kiko Beats',
      'location': 'Cebu',
      'genres': ['EDM', 'Hip-hop'],
      'bio': 'Club DJ and promoter. Open format: hip-hop, house, mashups.',
      'rate_min': '4500',
      'available': true,
      'photo_url': null,
      'average_rating': 4.8,
      'review_count': 21,
    },
    {
      'id': 'm5',
      'name': 'Luna Acoustic',
      'location': 'Manila',
      'genres': ['Acoustic', 'Pop'],
      'bio': 'Acoustic covers and original OPM pop. Cafes, weddings and events.',
      'rate_min': '3200',
      'available': true,
      'photo_url': null,
      'average_rating': 5.0,
      'review_count': 2,
    },
    {
      'id': 'm6',
      'name': 'Marco Mendoza',
      'location': 'Quezon City',
      'genres': ['Guitar', 'Acoustic'],
      'bio': 'Session guitarist, classical and fingerstyle. Studio and live.',
      'rate_min': '2800',
      'available': false,
      'photo_url': null,
      'average_rating': 4.8,
      'review_count': 9,
    },
  ],
  'total': 6,
  'limit': 12,
  'offset': 0,
};

const _applications = {
  'items': [
    {
      'id': 'a1',
      'gig_id': 'g1',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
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
      'musician_name': 'Luna Acoustic',
      'gig_title': 'ACCEPTANCE Friday Acoustic',
      'gig_status': 'booked',
      'message': 'Available Friday',
      'status': 'accepted',
      'created_at': '2026-11-09T00:00:00Z',
    },
    {
      'id': 'a3',
      'gig_id': 'g3',
      'musician_id': 'm1',
      'musician_name': 'Luna Acoustic',
      'gig_title': 'Friday Night Acoustic Set',
      'gig_status': 'open',
      'message': 'Hi! I play acoustic sets weekly around Manila.',
      'status': 'pending',
      'created_at': '2026-11-10T00:00:00Z',
    },
  ],
  'total': 3,
  'limit': 50,
  'offset': 0,
};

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
  ],
  'total': 1,
  'limit': 50,
  'offset': 0,
};

class _MusicianAuth extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: 'm1',
          role: 'musician',
          name: 'Luna Acoustic',
          email: 'luna@musika.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}

class _ClientAuth extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: 'c1',
          role: 'client',
          name: 'Cafe Lumen',
          email: 'sunset@bar.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}

class _RecruiterAuth extends AuthNotifier {
  @override
  Future<AuthState> build() async => AuthState(
        user: MusikaUser(
          id: 'r1',
          role: 'recruiter',
          name: 'Star Label PH',
          email: 'star@label.ph',
          location: 'Manila',
        ),
        loading: false,
        ready: true,
      );
}

const _musicianDetail = {
  'id': 'm5',
  'name': 'Luna Acoustic',
  'email': 'luna@musika.ph',
  'location': 'Manila',
  'genres': ['Acoustic', 'Pop'],
  'bio': 'Acoustic covers and original OPM pop. Cafes, weddings and events.',
  'rate_min': '3000',
  'available': true,
  'photo_url': null,
  'demo_link': 'https://youtube.com/@musika-demo',
  'average_rating': 5.0,
  'review_count': 2,
  'reviews': [
    {
      'id': 'r1',
      'from_user_id': 'c1',
      'from_user_name': 'Cafe Lumen',
      'to_user_id': 'm5',
      'gig_id': 'g1',
      'rating': 5,
      'comment': 'Great crowd, easy to work with, paid on time.',
      'created_at': '2026-11-02T00:00:00Z',
    },
    {
      'id': 'r2',
      'from_user_id': 'c2',
      'from_user_name': 'Skyline Events',
      'to_user_id': 'm5',
      'gig_id': 'g2',
      'rating': 5,
      'comment': 'Professional and on time.',
      'created_at': '2026-10-20T00:00:00Z',
    },
  ],
};

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    required String role,
    required Size size,
    required Map<String, dynamic> Function(String path) data,
  }) async {
    tester.view.physicalSize = size;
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
          handler.resolve(Response(
            requestOptions: options,
            statusCode: 200,
            data: data(options.path),
          ));
        },
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => AppShell(child: screen)),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          authProvider.overrideWith(
            () => role == 'client'
                ? _ClientAuth()
                : role == 'recruiter'
                    ? _RecruiterAuth()
                    : _MusicianAuth(),
          ),
        ],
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
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  testWidgets('render gig detail apply', (tester) async {
    await pump(
      tester,
      const GigDetailScreen(gigId: 'g1'),
      role: 'musician',
      size: const Size(1280, 1180),
      data: (path) => _gig,
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/gig-detail-apply.png'));
  });

  testWidgets('render gig detail applicants', (tester) async {
    await pump(
      tester,
      const GigDetailScreen(gigId: 'g1'),
      role: 'client',
      size: const Size(1280, 1280),
      data: (path) => path.contains('/applications') ? _applicants : _gig,
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/gig-detail-applicants.png'));
  });

  testWidgets('render gig detail booked', (tester) async {
    await pump(
      tester,
      const GigDetailScreen(gigId: 'g2'),
      role: 'client',
      size: const Size(1280, 1220),
      data: (path) => path.contains('/applications')
          ? _applicantsBooked
          : {
              ..._gig,
              'id': 'g2',
              'title': 'AUDIT loop gig',
              'genre_needed': 'Acoustic',
              'location': 'Quezon City',
              'date': '2026-11-14',
              'budget': '2500',
              'status': 'booked',
              'description': '',
              'applicant_count': 2,
            },
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/gig-detail-booked.png'));
  });

  testWidgets('render post gig', (tester) async {
    await pump(
      tester,
      const GigFormScreen(),
      role: 'client',
      size: const Size(1280, 1000),
      data: (path) => _gig,
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/post-gig.png'));
  });

  testWidgets('render leave review', (tester) async {
    await pump(
      tester,
      const ReviewScreen(gigId: 'g2'),
      role: 'musician',
      size: const Size(1280, 1000),
      data: (path) => {
        ..._gig,
        'id': 'g2',
        'title': 'AUDIT loop gig',
        'status': 'completed',
        'applicant_count': 2,
      },
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/review.png'));
  });

  testWidgets('render musicians', (tester) async {
    await pump(
      tester,
      const MusiciansScreen(),
      role: 'musician',
      size: const Size(1280, 1220),
      data: (path) => _musicians,
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/musicians.png'));
  });

  testWidgets('render musician detail', (tester) async {
    await pump(
      tester,
      const MusicianDetailScreen(musicianId: 'm5'),
      role: 'recruiter',
      size: const Size(1280, 1000),
      data: (path) => _musicianDetail,
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/musician-detail.png'));
  });

  testWidgets('render songs', (tester) async {
    await pump(
      tester,
      const SongsScreen(),
      role: 'musician',
      size: const Size(1440, 1400),
      data: (path) => _musicians,
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/songs.png'));
  });

  testWidgets('render applications', (tester) async {
    await pump(
      tester,
      const MyApplicationsScreen(),
      role: 'musician',
      size: const Size(1280, 1050),
      data: (path) => _applications,
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/applications.png'));
  });

  testWidgets('render invites', (tester) async {
    await pump(
      tester,
      const InvitesScreen(),
      role: 'musician',
      size: const Size(1280, 1000),
      data: (path) => _invites,
    );
    await expectLater(find.byType(AppShell), matchesGoldenFile('preview/invites.png'));
  });
}