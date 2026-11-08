import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Ensure shared_preferences (web localStorage) is ready so a refresh keeps the session.
  try {
    await SharedPreferences.getInstance();
  } catch (_) {
    // In-memory fallback in TokenStorage covers tests / restricted contexts.
  }
  runApp(const ProviderScope(child: MusikaApp()));
}
