// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants.dart';
import 'providers/timer_provider.dart';
import 'providers/session_provider.dart';
import 'providers/settings_provider.dart';
import 'core/notification_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Notifications
  final notificationService = NotificationService();
  await notificationService.init();
  await notificationService.requestPermissions();

  // Initialize Supabase
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  // Create providers
  final timerProvider = TimerProvider();
  final sessionProvider = SessionProvider();
  final settingsProvider = SettingsProvider();

  // Initialize providers
  await timerProvider.init();
  await sessionProvider.loadSessions();
  await settingsProvider.loadSettings();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: timerProvider),
        ChangeNotifierProvider.value(value: sessionProvider),
        ChangeNotifierProvider.value(value: settingsProvider),
      ],
      child: const IntervalTimerApp(),
    ),
  );
}
