import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/router/app_router.dart';
import 'package:hackmate/core/theme/app_theme.dart';

/// Root HackMate Material application wired to Riverpod theme, Material You
/// dynamic colors (toggleable), curated palettes, and GoRouter.
class HackMateApp extends ConsumerWidget {
  const HackMateApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final useDynamicColor = ref.watch(useDynamicColorProvider);
    final palette = ref.watch(themePaletteProvider);
    final router = ref.watch(appRouterProvider);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return MaterialApp.router(
          title: 'HackMate',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(
            dynamicScheme: useDynamicColor ? lightDynamic : null,
            palette: palette,
          ),
          darkTheme: AppTheme.dark(
            dynamicScheme: useDynamicColor ? darkDynamic : null,
            palette: palette,
          ),
          themeMode: themeMode,
          routerConfig: router,
        );
      },
    );
  }
}
