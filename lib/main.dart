import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'core/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/avatar_provider.dart';
import 'providers/entry_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()..init()),
        ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
        ChangeNotifierProxyProvider<AuthProvider, AvatarProvider>(
          create: (_) => AvatarProvider(),
          update: (_, auth, avatar) => avatar!..setUser(auth.currentUser),
        ),
        ChangeNotifierProxyProvider<AuthProvider, EntryProvider>(
          create: (_) => EntryProvider(),
          update: (_, auth, entries) => entries!..setUser(auth.currentUser),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, child) => MaterialApp(
          title: 'SpendWise',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(theme.accent),
          darkTheme: AppTheme.dark(theme.accent),
          themeMode: theme.mode,
          home: const AuthGate(),
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.isLoggedIn ? const DashboardScreen() : const LoginScreen();
  }
}