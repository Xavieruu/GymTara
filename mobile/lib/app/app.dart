import 'appearance.dart';
import 'member_ui.dart';
import '../core/notifications/expiry.dart';
import '../features/auth/providers/auth_providers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';

class MyApp extends ConsumerWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(sessionProvider, (before, after) {
      if (after.hasValue &&
          (after.value == null ||
              (before?.value != null &&
                  before?.value?.id != after.value?.id))) {
        Expiry.clear();
      }
    });
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'GymTara',
      themeMode: ref.watch(darkMode) ? ThemeMode.dark : ThemeMode.light,
      theme: memberTheme(Brightness.light),
      darkTheme: memberTheme(Brightness.dark),
      routerConfig: ref.watch(routerProvider),
    );
  }
}

ThemeData memberTheme(Brightness brightness) {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: cobalt, brightness: brightness)
      .copyWith(
        primary: dark ? const Color(0xffabc2ff) : cobalt,
        onPrimary: dark ? ink : Colors.white,
        onSurface: dark ? const Color(0xffeef3ff) : ink,
        onSurfaceVariant: dark ? const Color(0xffb2c1dd) : muted,
        primaryContainer: dark ? const Color(0xff213458) : ice,
        surfaceContainerLow: dark
            ? const Color(0xff172440)
            : const Color(0xfff4f6fa),
        surface: dark ? const Color(0xff15223b) : Colors.white,
        outlineVariant: dark
            ? const Color(0xff324563)
            : const Color(0xffdce3f0),
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xff0b1325) : Colors.white,
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
        fontSize: 18,
        letterSpacing: -.4,
      ),
    ),
    dividerColor: scheme.outlineVariant,
    chipTheme: ChipThemeData(
      selectedColor: scheme.primaryContainer,
      showCheckmark: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 54),
        backgroundColor: cobalt,
        foregroundColor: Colors.white,
        shape: shape,
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 50),
        shape: shape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      errorMaxLines: 3,
      filled: true,
      fillColor: scheme.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outline),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
