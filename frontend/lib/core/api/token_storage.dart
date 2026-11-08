import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Token storage: `flutter_secure_storage` on native, `shared_preferences`
/// (localStorage) on web so a browser refresh keeps the session.
class TokenStorage {
  static const _accessKey = 'musika_access_token';
  static const _refreshKey = 'musika_refresh_token';
  final FlutterSecureStorage _secure = const FlutterSecureStorage();

  // In-memory fallback for widget tests where platform channels are stubbed.
  static final Map<String, String> _mem = {};

  Future<void> saveTokens(String access, String refresh) async {
    _mem[_accessKey] = access;
    _mem[_refreshKey] = refresh;
    try {
      await _secure.write(key: _accessKey, value: access);
      await _secure.write(key: _refreshKey, value: refresh);
    } catch (_) {/* web/test fallback below */}
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_accessKey, access);
      await p.setString(_refreshKey, refresh);
    } catch (_) {/* in-memory fallback already set */}
  }

  Future<void> saveAccessToken(String access) async {
    _mem[_accessKey] = access;
    try {
      await _secure.write(key: _accessKey, value: access);
    } catch (_) {}
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_accessKey, access);
    } catch (_) {}
  }

  Future<String?> readAccess() async {
    try {
      final v = await _secure.read(key: _accessKey);
      if (v != null && v.isNotEmpty) return v;
    } catch (_) {}
    try {
      final p = await SharedPreferences.getInstance();
      final v = p.getString(_accessKey);
      if (v != null && v.isNotEmpty) return v;
    } catch (_) {}
    return _mem[_accessKey];
  }

  Future<String?> readRefresh() async {
    try {
      final v = await _secure.read(key: _refreshKey);
      if (v != null && v.isNotEmpty) return v;
    } catch (_) {}
    try {
      final p = await SharedPreferences.getInstance();
      final v = p.getString(_refreshKey);
      if (v != null && v.isNotEmpty) return v;
    } catch (_) {}
    return _mem[_refreshKey];
  }

  Future<void> clear() async {
    _mem.remove(_accessKey);
    _mem.remove(_refreshKey);
    try {
      await _secure.delete(key: _accessKey);
      await _secure.delete(key: _refreshKey);
    } catch (_) {}
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_accessKey);
      await p.remove(_refreshKey);
    } catch (_) {}
  }
}
