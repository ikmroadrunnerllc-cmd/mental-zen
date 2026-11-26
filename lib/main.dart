import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/app_strings.dart';
import 'core/router/demo_overrides.dart';
import 'core/router/home_shell.dart';
import 'features/auth/domain/auth_state.dart';
import 'features/auth/ui/signin_screen.dart';
import 'firebase_options.dart';

const bool _demoWalkthrough = bool.fromEnvironment('DEMO_WALKTHROUGH');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!_demoWalkthrough) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {}
  }
  runApp(
    ProviderScope(
      overrides: _demoWalkthrough ? buildDemoOverrides() : const [],
      child: const MentalZenApp(),
    ),
  );
}

class MentalZenApp extends ConsumerWidget {
  const MentalZenApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateChangesProvider);
    final authUser =
        authAsync.valueOrNull ?? ref.watch(authRepositoryProvider).currentUser;

    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.grey.shade800,
          brightness: Brightness.light,
        ),
      ),
      home: authUser == null ? const SignInScreen() : const HomeShell(),
    );
  }
}
