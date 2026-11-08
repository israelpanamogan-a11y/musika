import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_client.dart';
import 'models.dart';

class AuthState {
  final MusikaUser? user;
  final bool loading;
  final bool ready;
  AuthState({this.user, this.loading = true, this.ready = false});

  bool get isLoggedIn => user != null;
  AuthState copyWith({MusikaUser? user, bool? loading, bool? ready, bool clear = false}) => AuthState(
        user: clear ? null : (user ?? this.user),
        loading: loading ?? this.loading,
        ready: ready ?? this.ready,
      );
}

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final storage = ref.watch(tokenStorageProvider);
    final refresh = await storage.readRefresh();
    if (refresh == null || refresh.isEmpty) {
      return AuthState(user: null, loading: false, ready: true);
    }
    try {
      final dio = ref.watch(dioProvider);
      final res = await dio.get('/auth/me');
      return AuthState(user: MusikaUser.fromJson(res.data as Map<String, dynamic>), loading: false, ready: true);
    } on DioException {
      // Interceptor already tried a silent refresh; if /me still fails, stay ready but logged out.
      // Keep tokens so a later navigation can retry; only clear if the refresh token is rejected.
      return AuthState(user: null, loading: false, ready: true);
    } catch (_) {
      return AuthState(user: null, loading: false, ready: true);
    }
  }

  Future<void> login(String email, String password) async {
    final dio = ref.read(dioProvider);
    final storage = ref.read(tokenStorageProvider);
    final res = await dio.post('/auth/login', data: {'email': email.trim(), 'password': password});
    final data = res.data as Map<String, dynamic>;
    await storage.saveTokens(data['access_token'].toString(), data['refresh_token'].toString());
    final me = await dio.get('/auth/me');
    state = AsyncData(AuthState(user: MusikaUser.fromJson(me.data as Map<String, dynamic>), loading: false, ready: true));
  }

  Future<void> signup({required String role, required String name, required String email, required String password, required String location}) async {
    final dio = ref.read(dioProvider);
    final storage = ref.read(tokenStorageProvider);
    final res = await dio.post('/auth/signup', data: {
      'role': role,
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'location': location.trim(),
    });
    // Auto log the new account in (mirrors the old Flask app).
    final loginRes = await dio.post('/auth/login', data: {'email': email.trim(), 'password': password});
    final data = loginRes.data as Map<String, dynamic>;
    await storage.saveTokens(data['access_token'].toString(), data['refresh_token'].toString());
    final me = await dio.get('/auth/me');
    state = AsyncData(AuthState(user: MusikaUser.fromJson(me.data as Map<String, dynamic>), loading: false, ready: true));
    // Suppress unused-variable lint for signup response
    res.data;
  }

  Future<void> logout() async {
    final storage = ref.read(tokenStorageProvider);
    await storage.clear();
    state = AsyncData(AuthState(user: null, loading: false, ready: true));
  }

  Future<void> refreshUser() async {
    final dio = ref.read(dioProvider);
    final me = await dio.get('/auth/me');
    final current = state.valueOrNull;
    state = AsyncData(AuthState(user: MusikaUser.fromJson(me.data as Map<String, dynamic>), loading: false, ready: true));
    current?.user;
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
