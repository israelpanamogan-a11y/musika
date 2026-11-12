import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'token_storage.dart';

String apiBaseUrl() {
  const fromEnv = String.fromEnvironment('API_BASE_URL');
  if (fromEnv.isNotEmpty) return fromEnv;
  // Local dev port 8001 — port 8000 is used by the CabaGo backend on this
  // machine. Change with: --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1
  return 'http://127.0.0.1:8001/api/v1';
}

/// The API origin without the versioned path, e.g. "http://127.0.0.1:8001".
///
/// Profile photos are served as static files from "/uploads/..." on the API
/// origin — not from under "/api/v1" — so image URLs have to be resolved
/// against this, not against [apiBaseUrl].
String apiOrigin() {
  final base = Uri.parse(apiBaseUrl());
  final segs = base.pathSegments.where((s) => s.isNotEmpty).toList();
  // Drop the version segment ("v1") and the "api" segment in front of it,
  // so ".../api/v1" becomes the bare origin.
  if (segs.isNotEmpty && segs.last.toLowerCase() == 'v1') {
    segs.removeLast();
  }
  if (segs.isNotEmpty && segs.last.toLowerCase() == 'api') {
    segs.removeLast();
  }
  return Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
    pathSegments: segs,
  ).toString();
}

/// Turn a server-relative photo path into something an <img> can load.
///
/// Accepts an absolute URL too (so a future CDN or S3 URL just works), and
/// returns null when there is no photo.
String? resolvePhotoUrl(String? photoUrl) {
  if (photoUrl == null || photoUrl.trim().isEmpty) return null;
  final raw = photoUrl.trim();
  if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
  if (raw.startsWith('/')) return '${apiOrigin()}$raw';
  return '${apiOrigin()}/$raw';
}

class ApiException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;
  ApiException(this.message, {this.code, this.statusCode});
  @override
  String toString() => message;
}

ApiException parseDioError(DioException e) {
  final data = e.response?.data;
  if (data is Map && data['detail'] != null) {
    return ApiException(data['detail'].toString(), code: data['code']?.toString(), statusCode: e.response?.statusCode);
  }
  if (e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout) {
    return ApiException(
      'Can\'t reach the API. Is the backend running on ${apiBaseUrl()}?',
      statusCode: e.response?.statusCode,
    );
  }
  return ApiException('Something went wrong. Please try again.', statusCode: e.response?.statusCode);
}

final tokenStorageProvider = Provider<TokenStorage>((_) => TokenStorage());

/// Auth interceptor: attaches the access token, and on 401 silently refreshes
/// once then retries the original request.
class AuthInterceptor extends Interceptor {
  final Dio dio;
  final TokenStorage storage;
  bool _refreshing = false;

  AuthInterceptor(this.dio, this.storage);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await storage.readAccess();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    final isAuthCall = req.path.contains('/auth/login') ||
        req.path.contains('/auth/signup') ||
        req.path.contains('/auth/refresh');
    final alreadyRetried = req.extra['_retried'] == true;
    if (err.response?.statusCode != 401 || isAuthCall || alreadyRetried || _refreshing) {
      return handler.next(err);
    }
    final refresh = await storage.readRefresh();
    if (refresh == null || refresh.isEmpty) {
      return handler.next(err);
    }
    _refreshing = true;
    try {
      final res = await dio.post(
        '/auth/refresh',
        data: {'refresh_token': refresh},
        options: Options(sendTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 10)),
      );
      final access = res.data['access_token'] as String;
      final newRefresh = res.data['refresh_token'] as String;
      await storage.saveTokens(access, newRefresh);
      _refreshing = false;
      req.headers['Authorization'] = 'Bearer $access';
      req.extra['_retried'] = true;
      final retried = await dio.fetch(req);
      return handler.resolve(retried);
    } on DioException catch (e) {
      _refreshing = false;
      return handler.next(e);
    } catch (_) {
      _refreshing = false;
      return handler.next(err);
    }
  }
}

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl(),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );
  dio.interceptors.add(AuthInterceptor(dio, ref.watch(tokenStorageProvider)));
  return dio;
});
