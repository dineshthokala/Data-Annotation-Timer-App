// App root — MaterialApp with theme and auth routing

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/auth_page.dart';
import 'widgets/main_screen.dart';

class IntervalTimerApp extends StatefulWidget {
  const IntervalTimerApp({super.key});

  @override
  State<IntervalTimerApp> createState() => _IntervalTimerAppState();
}

class _IntervalTimerAppState extends State<IntervalTimerApp> {
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();

    // Listen for auth state changes
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (mounted) {
        setState(() {
          _isAuthenticated = data.session != null;
        });
      }
    });
  }

  void _checkAuth() {
    final session = Supabase.instance.client.auth.currentSession;
    _isAuthenticated = session != null;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Interval Timer',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: _isAuthenticated
          ? const MainScreen()
          : AuthPage(
              onAuthenticated: () {
                setState(() => _isAuthenticated = true);
              },
            ),
    );
  }
}
