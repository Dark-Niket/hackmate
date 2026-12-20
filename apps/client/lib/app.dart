import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/router/app_router.dart';
import 'package:hackmate/core/theme/app_theme.dart';

/// Root HackMate Material application wired to Riverpod theme and GoRouter.
class HackMateApp extends ConsumerWidget {
  const HackMateApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'HackMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
