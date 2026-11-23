import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/app_strings.dart';
import 'core/router/home_shell.dart';
import 'features/auth/domain/auth_state.dart';
import 'features/auth/ui/signin_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}
  runApp(const ProviderScope(child: MentalZenApp()));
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
