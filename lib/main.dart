import 'dart:async';

import 'package:flutter/material.dart';
import 'pages/login_page.dart';
import 'services/user_storage_service.dart';
import 'water_theme.dart';

const demoMode = String.fromEnvironment('WATER_DEMO') == 'true';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (demoMode) {
    await UserStorageService.seedDemoData();
  } else {
    unawaited(UserStorageService.migrateLegacyPasswords());
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: WaterColors.aqua,
      brightness: Brightness.light,
      surface: WaterColors.panel,
    );

    return MaterialApp(
      title: 'Water Field Evidence',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme.copyWith(
          primary: WaterColors.aqua,
          secondary: WaterColors.amber,
          surface: WaterColors.panel,
          error: WaterColors.coral,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: WaterColors.abyss,
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: WaterColors.ink,
          displayColor: WaterColors.ink,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: WaterColors.abyss,
          foregroundColor: WaterColors.ink,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: WaterColors.panel,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: WaterColors.line.withOpacity(0.55)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: WaterColors.inputFill,
          labelStyle: const TextStyle(color: WaterColors.muted),
          hintStyle: const TextStyle(color: WaterColors.dim),
          prefixIconColor: WaterColors.aqua,
          suffixIconColor: WaterColors.muted,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: WaterColors.line.withOpacity(0.65)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: WaterColors.line.withOpacity(0.65)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: WaterColors.aqua, width: 1.8),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: WaterColors.aqua,
            foregroundColor: WaterColors.onAccent,
            padding: const EdgeInsets.symmetric(vertical: 16),
            textStyle: const TextStyle(fontWeight: FontWeight.w900),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: WaterColors.aqua,
            side: BorderSide(color: WaterColors.aqua.withOpacity(0.55)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          contentTextStyle: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      home: const LoginPage(),
    );
  }
}
