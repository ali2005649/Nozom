import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/app_shell.dart';
import 'theme/app_brand.dart';
import 'theme/app_colors.dart';
import 'theme/theme_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: themeProvider,
      builder: (context, child) {
        return MaterialApp(
          title: AppBrand.name,
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localeResolutionCallback: (locale, supportedLocales) => const Locale('ar'),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.accent,
              brightness: Brightness.light,
              surface: AppColors.canvas,
            ),
            scaffoldBackgroundColor: AppColors.canvas,
            textTheme: GoogleFonts.cairoTextTheme(ThemeData.light().textTheme),
            cardTheme: CardThemeData(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: Colors.white,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.accentSoft,
              brightness: Brightness.dark,
              surface: AppColors.canvasDark,
              primary: AppColors.accentSoft,
            ),
            textTheme: GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme),
            scaffoldBackgroundColor: AppColors.canvasDark,
            cardTheme: CardThemeData(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: AppColors.cardDark,
            ),
          ),
          home: const AppShell(),
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
            );
          },
        );
      },
    );
  }
}
