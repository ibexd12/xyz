// main.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart'
    as provider_package; // Add provider import with prefix
// ignore: unused_import
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/navigation/app_router.dart';
// ignore: unused_import
import 'features/authentication/onboarding/onboarding_wrapper.dart'; // Add onboarding wrapper import
import 'services/auth_service.dart'; // Add auth service import
import 'core/auth/env.dart'; // Add env import

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize environment and detect local IP address
  await Env.initialize();
  
  runApp(
    ProviderScope(
      child: provider_package.MultiProvider(
        providers: [
          provider_package.ChangeNotifierProvider(create: (_) => AuthService()),
          provider_package.ChangeNotifierProvider(
            create: (_) => ThemeProvider(),
          ),
        ],
        child: const MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return provider_package.Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp.router(
          title: 'SwiftShare',
          theme: themeProvider.currentTheme,
          debugShowCheckedModeBanner: false,
          routerConfig: AppRouter.router,
        );
      },
    );
  }
}
