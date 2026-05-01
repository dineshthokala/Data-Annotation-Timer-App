// User settings model — persisted locally and synced to Supabase

import '../../core/constants.dart';

class UserSettings {
  final double hourlyRateUSD;
  final double dailyGoalHours;
  final double weeklyGoalHours;
  final bool keepScreenOn;
  final bool useCompletionSound;
  final String preferredCurrency; // 'USD' or 'INR'
  final DateTime updatedAt;

  UserSettings({
    this.hourlyRateUSD = defaultHourlyRateUSD,
    this.dailyGoalHours = defaultDailyGoalHours,
    this.weeklyGoalHours = defaultWeeklyGoalHours,
    this.keepScreenOn = true,
    this.useCompletionSound = true,
    this.preferredCurrency = 'USD',
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  UserSettings copyWith({
    double? hourlyRateUSD,
    double? dailyGoalHours,
    double? weeklyGoalHours,
    bool? keepScreenOn,
    bool? useCompletionSound,
    String? preferredCurrency,
    DateTime? updatedAt,
  }) {
    return UserSettings(
      hourlyRateUSD: hourlyRateUSD ?? this.hourlyRateUSD,
      dailyGoalHours: dailyGoalHours ?? this.dailyGoalHours,
      weeklyGoalHours: weeklyGoalHours ?? this.weeklyGoalHours,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      useCompletionSound: useCompletionSound ?? this.useCompletionSound,
      preferredCurrency: preferredCurrency ?? this.preferredCurrency,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // --- Supabase ---
  Map<String, dynamic> toSupabase(String userId) {
    return {
      'user_id': userId,
      'hourly_rate_usd': hourlyRateUSD,
      'daily_goal_hours': dailyGoalHours,
      'weekly_goal_hours': weeklyGoalHours,
      'keep_screen_on': keepScreenOn,
      'use_completion_sound': useCompletionSound,
      'preferred_currency': preferredCurrency,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory UserSettings.fromSupabase(Map<String, dynamic> map) {
    return UserSettings(
      hourlyRateUSD:
          (map['hourly_rate_usd'] as num?)?.toDouble() ?? defaultHourlyRateUSD,
      dailyGoalHours: (map['daily_goal_hours'] as num?)?.toDouble() ??
          defaultDailyGoalHours,
      weeklyGoalHours: (map['weekly_goal_hours'] as num?)?.toDouble() ??
          defaultWeeklyGoalHours,
      keepScreenOn: map['keep_screen_on'] ?? true,
      useCompletionSound: map['use_completion_sound'] ?? true,
      preferredCurrency: map['preferred_currency'] ?? 'USD',
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'])
          : DateTime(2000), // Default to old date if missing
    );
  }
}
