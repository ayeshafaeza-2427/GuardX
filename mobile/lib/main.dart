import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: GuardXApp()));
}

class GuardXApp extends ConsumerWidget {
  const GuardXApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'GuardX',
      debugShowCheckedModeBanner: false,
      theme: GuardXTheme.lightTheme,
      darkTheme: GuardXTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
