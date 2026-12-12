import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/auth_service.dart';
import 'package:pos_flutter_app/pages/login_page.dart';
import 'package:pos_flutter_app/pages/dashboard_page.dart';
import 'theme/business_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'POSPLUS',
      themeMode: ThemeMode.light,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: const Color(0xff7c3aed),
        scaffoldBackgroundColor: const Color(0xfff8fafc),
      ),
      debugShowCheckedModeBanner: false,
      
      // 👈 ListenableBuilder listens to AuthService changes
      home: ListenableBuilder(
        listenable: _authService,
        builder: (context, _) {
          if (_authService.isLoggedIn) {
            final user = _authService.currentUser;
            
            // 👈 THE MAGIC FIX: Force a new DashboardPage when permissions change
            // This clears the Flutter cache and rebuilds the drawer with fresh permissions
            final permKey = user?.permissions.length.toString() ?? '0';
            
            return DashboardPage(
              key: ValueKey('dashboard_$permKey'),
            );
          }
          return const LoginPage();
        },
      ),
    );
  }
}