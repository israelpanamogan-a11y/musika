import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/musika_theme.dart';

class MusikaApp extends ConsumerWidget {
  const MusikaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);
    return MaterialApp.router(
      title: 'Musika — Find your mix',
      debugShowCheckedModeBanner: false,
      theme: musikaTheme(),
      routerConfig: router,
    );
  }
}

final _routerProvider = Provider((ref) => appRouter(ref));
