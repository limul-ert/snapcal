import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

    return MaterialApp(
      title: 'SnapCal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2ECC71)),
        useMaterial3: true,
      ),
      home: hasSession ? const MainShell() : const AuthScreen(),
    );
  }
}