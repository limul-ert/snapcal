import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/env.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Env.isSupabaseConfigured) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
  }

  runApp(const ProviderScope(child: SnapCalApp()));
}

class SnapCalApp extends StatelessWidget {
  const SnapCalApp({super.key});

  @override
  Widget build(BuildContext context) {
    final hasSession = Env.isSupabaseConfigured &&
        Supabase.instance.client.auth.currentSession != null;

    const navy = Color(0xFF0F1C38);
    const deepTeal = Color(0xFF0B4352);
    const teal = Color(0xFF157A7A);
    const orange = Color(0xFFFA932C);
    const iceBg = Color(0xFFF4F7FA);
    const muted = Color(0xFF8FA3B3);

    final baseText = GoogleFonts.plusJakartaSansTextTheme();

    return MaterialApp(
      title: 'SnapCal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: iceBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          primary: orange,
          secondary: teal,
          tertiary: deepTeal,
          surface: Colors.white,
        ),
        textTheme: baseText.copyWith(
          headlineMedium: baseText.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: navy,
          ),
          titleLarge: baseText.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: navy,
          ),
          bodyMedium: baseText.bodyMedium?.copyWith(
            color: const Color(0xFF2A3B4C),
          ),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: navy,
          elevation: 0,
          centerTitle: false,
          foregroundColor: Colors.white,
          titleTextStyle: GoogleFonts.plusJakartaSans(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD9E4EC)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD9E4EC)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: orange, width: 1.6),
          ),
          labelStyle: const TextStyle(color: muted),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFD9E4EC)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: orange,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: navy,
          indicatorColor: orange.withValues(alpha: 0.18),
          labelTextStyle: WidgetStateProperty.all(
            GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      home: hasSession ? const MainShell() : const AuthScreen(),
    );
  }
}