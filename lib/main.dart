import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/theme/app_theme.dart';
import 'package:avm_app/modules/settings/providers/settings_provider.dart';
import 'package:avm_app/modules/auth/providers/auth_provider.dart';
import 'package:avm_app/modules/auth/screens/lock_screen.dart';
import 'package:avm_app/main_shell.dart';
import 'package:avm_app/core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize offline notifications service
  await NotificationService.instance.init();

  runApp(
    const ProviderScope(
      child: AvmApp(),
    ),
  );
}

class AvmApp extends ConsumerWidget {
  const AvmApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final authState = ref.watch(authProvider);

    return MaterialApp(
      title: 'AVM APP',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.themeMode,
      home: _getHomeScreen(authState),
    );
  }

  Widget _getHomeScreen(AuthState authState) {
    if (!authState.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // If authenticated (or no PIN set yet), navigate to Main Navigation Shell
    if (authState.isAuthenticated) {
      return const MainShell();
    }

    // Show Lock Screen PIN pad otherwise
    return const LockScreen();
  }
}
