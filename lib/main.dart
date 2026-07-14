import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers.dart';
import 'features/auth/login_screen.dart';
import 'features/dashboard/home_shell.dart';
import 'features/public_booking/public_home_screen.dart';

void main() {
  runApp(const ProviderScope(child: HotelManagerApp()));
}

class HotelManagerApp extends ConsumerWidget {
  const HotelManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final showingAdminLogin = ref.watch(adminLoginVisibleProvider);
    final api = ref.watch(apiClientProvider);
    final publicTheme = _theme(const Color(0xFF2563B9));

    return MaterialApp(
      title: 'Hotel Haye',
      debugShowCheckedModeBanner: false,
      theme: _theme(const Color(0xFF166534)),
      home: switch ((session.isRestoring, session.isAuthenticated)) {
        (true, _) => const _StartupScreen(),
        (false, true) => const HomeShell(),
        (false, false) => Theme(
          data: publicTheme,
          child: showingAdminLogin
              ? LoginScreen(
                  onBack: () =>
                      ref.read(adminLoginVisibleProvider.notifier).state =
                          false,
                )
              : PublicHomeScreen(
                  api: api,
                  onAdminLogin: () =>
                      ref.read(adminLoginVisibleProvider.notifier).state = true,
                ),
        ),
      },
    );
  }

  ThemeData _theme(Color seed) {
    return ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 1,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          filled: true,
          fillColor: Color(0xFFF8FAFC),
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            side: BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      );
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
