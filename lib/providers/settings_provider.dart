// Settings provider — manages user preferences with local + remote persistence

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/constants.dart';
import '../data/models/user_settings.dart';
import '../data/remote/supabase_service.dart';

class SettingsProvider extends ChangeNotifier {
  UserSettings _settings = UserSettings();
  double _usdToInr = defaultUsdToInr;
  bool _isLoadingCurrency = false;

  UserSettings get settings => _settings;
  double get usdToInr => _usdToInr;
  bool get isLoadingCurrency => _isLoadingCurrency;

  final SupabaseService _remote = SupabaseService();

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    _settings = UserSettings(
      hourlyRateUSD:
          prefs.getDouble('setting_hourly_rate') ?? defaultHourlyRateUSD,
      dailyGoalHours:
          prefs.getDouble('setting_daily_goal') ?? defaultDailyGoalHours,
      weeklyGoalHours:
          prefs.getDouble('setting_weekly_goal') ?? defaultWeeklyGoalHours,
      keepScreenOn: prefs.getBool('setting_keep_screen_on') ?? true,
      useCompletionSound: prefs.getBool('setting_completion_sound') ?? true,
      preferredCurrency: prefs.getString('setting_currency') ?? 'USD',
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        prefs.getInt('setting_updated_at') ?? 0,
      ),
    );

    final cachedRate = prefs.getDouble('usd_to_inr_rate');
    if (cachedRate != null) _usdToInr = cachedRate;

    notifyListeners();

    // Try loading from Supabase
    if (_remote.isAuthenticated) {
      final remoteSettings = await _remote.fetchSettings();
      if (remoteSettings != null) {
        // Only overwrite if remote settings are actually newer
        if (remoteSettings.updatedAt.isAfter(_settings.updatedAt)) {
          _settings = remoteSettings;
          await _saveLocal();
          notifyListeners();
        } else if (remoteSettings.updatedAt.isBefore(_settings.updatedAt)) {
          // Local settings are newer, sync them TO remote
          await _remote.saveSettings(_settings);
        }
      } else {
        // No remote settings yet, but user is authenticated, so push local settings
        await _remote.saveSettings(_settings);
      }
    }
  }

  Future<void> updateSettings(UserSettings newSettings) async {
    _settings = newSettings.copyWith(updatedAt: DateTime.now());
    await _saveLocal();
    notifyListeners();

    // Sync to remote
    if (_remote.isAuthenticated) {
      await _remote.saveSettings(newSettings);
    }
  }

  Future<void> setHourlyRate(double rate) async {
    await updateSettings(_settings.copyWith(hourlyRateUSD: rate));
  }

  Future<void> setDailyGoal(double hours) async {
    await updateSettings(_settings.copyWith(dailyGoalHours: hours));
  }

  Future<void> setWeeklyGoal(double hours) async {
    await updateSettings(_settings.copyWith(weeklyGoalHours: hours));
  }

  Future<void> setKeepScreenOn(bool value) async {
    await updateSettings(_settings.copyWith(keepScreenOn: value));
  }

  Future<void> setCompletionSound(bool value) async {
    await updateSettings(_settings.copyWith(useCompletionSound: value));
  }

  Future<void> setPreferredCurrency(String currency) async {
    await updateSettings(_settings.copyWith(preferredCurrency: currency));
  }

  Future<void> fetchCurrencyRate() async {
    _isLoadingCurrency = true;
    notifyListeners();

    try {
      final response = await http.get(
        Uri.parse('https://api.exchangerate-api.com/v4/latest/USD'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final double newRate =
            (data['rates']['INR'] as num?)?.toDouble() ?? _usdToInr;
        _usdToInr = newRate;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble('usd_to_inr_rate', _usdToInr);
        await prefs.setInt(
            'last_currency_update', DateTime.now().millisecondsSinceEpoch);
      }
    } catch (e) {
      // Keep existing rate
    } finally {
      _isLoadingCurrency = false;
      notifyListeners();
    }
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('setting_hourly_rate', _settings.hourlyRateUSD);
    await prefs.setDouble('setting_daily_goal', _settings.dailyGoalHours);
    await prefs.setDouble('setting_weekly_goal', _settings.weeklyGoalHours);
    await prefs.setBool('setting_keep_screen_on', _settings.keepScreenOn);
    await prefs.setBool(
        'setting_completion_sound', _settings.useCompletionSound);
    await prefs.setString('setting_currency', _settings.preferredCurrency);
    await prefs.setInt(
        'setting_updated_at', _settings.updatedAt.millisecondsSinceEpoch);
  }
}
