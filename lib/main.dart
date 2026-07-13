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

    return MaterialApp(
      title: 'Hotel Haye',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF166534),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Color(0xFFF8FAFC),
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            side: BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
      ),
      home: switch ((session.isRestoring, session.isAuthenticated)) {
        (true, _) => const _StartupScreen(),
        (false, true) => const HomeShell(),
        (false, false) =>
          showingAdminLogin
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
      },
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
