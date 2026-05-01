// Session provider — manages session list state with sync support

import 'package:flutter/foundation.dart';
import '../data/models/session.dart';
import '../data/repositories/session_repository.dart';

class SessionProvider extends ChangeNotifier {
  final SessionRepository _repo = SessionRepository();

  List<Session> _sessions = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  String? _lastSyncMessage;

  List<Session> get sessions => _sessions;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get lastSyncMessage => _lastSyncMessage;

  int get unsyncedCount => _sessions.where((s) => !s.synced).length;

  // ---- Load ----

  Future<void> loadSessions() async {
    _isLoading = true;
    notifyListeners();

    _sessions = await _repo.getAllSessions();

    _isLoading = false;
    notifyListeners();
  }

  // ---- CRUD ----

  Future<void> createSession(Session session) async {
    await _repo.createSession(session);
    await loadSessions();
  }

  Future<void> updateSession(Session session) async {
    await _repo.updateSession(session);
    await loadSessions();
  }

  Future<void> deleteSession(Session session) async {
    await _repo.deleteSession(session);
    await loadSessions();
  }

  Future<void> deleteAllSessions() async {
    await _repo.deleteAllSessions();
    _sessions = [];
    notifyListeners();
  }

  // ---- Sync ----

  Future<void> syncWithSupabase() async {
    _isSyncing = true;
    notifyListeners();

    try {
      final result = await _repo.fullSync();
      _lastSyncMessage =
          'Synced: ${result.pushed} pushed, ${result.pulled} pulled';
      await loadSessions();
    } catch (e) {
      _lastSyncMessage = 'Sync failed: $e';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  // ---- Computed Data ----

  List<Session> sessionsForPeriod(String period) {
    final now = DateTime.now();
    switch (period) {
      case 'today':
        return _sessions
            .where((s) =>
                s.startTime.year == now.year &&
                s.startTime.month == now.month &&
                s.startTime.day == now.day)
            .toList();
      case 'week':
        final weekAgo = now.subtract(const Duration(days: 7));
        return _sessions.where((s) => s.startTime.isAfter(weekAgo)).toList();
      case 'month':
        return _sessions
            .where((s) =>
                s.startTime.year == now.year && s.startTime.month == now.month)
            .toList();
      default:
        return _sessions;
    }
  }

  double hoursForToday() {
    final today = sessionsForPeriod('today');
    final totalSeconds = today.fold<int>(0, (sum, s) => sum + s.totalSeconds);
    return totalSeconds / 3600;
  }

  double hoursForMonth() {
    final month = sessionsForPeriod('month');
    final totalSeconds = month.fold<int>(0, (sum, s) => sum + s.totalSeconds);
    return totalSeconds / 3600;
  }

  double hoursForWeek() {
    final week = sessionsForPeriod('week');
    final totalSeconds = week.fold<int>(0, (sum, s) => sum + s.totalSeconds);
    return totalSeconds / 3600;
  }

  double avgSessionDurationMinutes() {
    final month = sessionsForPeriod('month');
    if (month.isEmpty) return 0.0;
    final totalSeconds = month.fold<int>(0, (sum, s) => sum + s.totalSeconds);
    return totalSeconds / month.length / 60;
  }

  int get currentStreak {
    if (_sessions.isEmpty) return 0;

    final uniqueDates = _sessions
        .map((s) =>
            DateTime(s.startTime.year, s.startTime.month, s.startTime.day))
        .toSet()
        .toList();
    uniqueDates.sort((a, b) => b.compareTo(a));

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    if (uniqueDates.isEmpty) return 0;

    final diff = todayDate.difference(uniqueDates[0]).inDays;
    if (diff > 1) return 0;

    int streak = 0;
    DateTime checkDate = uniqueDates[0];
    for (int i = 0; i < uniqueDates.length; i++) {
      if (uniqueDates[i].difference(checkDate).inDays == 0) {
        // same day
      } else if (checkDate.difference(uniqueDates[i]).inDays == 1) {
        streak++;
        checkDate = uniqueDates[i];
      } else {
        break;
      }
    }
    return streak + 1;
  }

  List<double> weeklyHours() {
    final now = DateTime.now();
    List<double> hours = List.filled(7, 0.0);

    for (int i = 0; i < 7; i++) {
      final dayToCheck = now.subtract(Duration(days: 6 - i));
      final start = DateTime(dayToCheck.year, dayToCheck.month, dayToCheck.day);
      final end = start.add(const Duration(days: 1));

      final daySessions = _sessions
          .where((s) => s.startTime.isAfter(start) && s.startTime.isBefore(end))
          .toList();

      final totalSeconds = daySessions.fold<int>(
        0,
        (sum, session) => sum + session.totalSeconds,
      );
      hours[i] = totalSeconds / 3600;
    }
    return hours;
  }

  /// Get sessions for a specific day
  List<Session> sessionsForDay(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    return _sessions
        .where((s) => s.startTime.isAfter(start) && s.startTime.isBefore(end))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  int getSessionNumberForDay(Session session) {
    final sameDaySessions = sessionsForDay(session.startTime);
    return sameDaySessions.indexOf(session) + 1;
  }
}
