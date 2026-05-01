// Timer provider — manages timer state and alarm logic

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import '../core/constants.dart';
import '../core/notification_service.dart';
import '../data/models/session.dart';
import '../data/repositories/session_repository.dart';

enum TimerStatus { ready, running, paused, alarming, sessionComplete }

enum PomodoroPhase { work, shortBreak, longBreak }

class TimerProvider extends ChangeNotifier {
  final SessionRepository _repo = SessionRepository();
  final AudioPlayer _audioPlayer = AudioPlayer();

  // Timer state
  Timer? _ticker;
  Timer? _alarmStopTimer;
  DateTime? _startTime;
  Duration _elapsed = Duration.zero;
  TimerStatus _status = TimerStatus.ready;

  // Settings
  int _totalTimerSeconds = defaultTotalTimerSeconds;

  // Pomodoro
  bool _isPomodoroMode = false;
  PomodoroPhase _pomodoroPhase = PomodoroPhase.work;
  int _completedPomodoros = 0;
  int _breakSeconds = defaultPomodoroBreakSeconds;
  int _longBreakSeconds = defaultPomodoroLongBreakSeconds;
  int _pomodoroCycles = defaultPomodoroCycles;

  // Callbacks (set by the timer page for UI-specific actions like showing dialogs)
  VoidCallback? onSessionComplete;

  // Getters
  Duration get elapsed => _elapsed;
  TimerStatus get status => _status;
  bool get isRunning => _status == TimerStatus.running;
  bool get isAlarming => _status == TimerStatus.alarming;
  bool get isSessionComplete => _status == TimerStatus.sessionComplete;
  int get totalTimerSeconds => _totalTimerSeconds;
  bool get isPomodoroMode => _isPomodoroMode;
  PomodoroPhase get pomodoroPhase => _pomodoroPhase;
  int get completedPomodoros => _completedPomodoros;
  int get pomodoroCycles => _pomodoroCycles;

  Duration get remainingDuration {
    final remaining = Duration(seconds: _totalTimerSeconds) - _elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  double get progress {
    return (remainingDuration.inSeconds / _totalTimerSeconds).clamp(0.0, 1.0);
  }

  String get pomodoroPhaseLabel {
    switch (_pomodoroPhase) {
      case PomodoroPhase.work:
        return 'WORK';
      case PomodoroPhase.shortBreak:
        return 'SHORT BREAK';
      case PomodoroPhase.longBreak:
        return 'LONG BREAK';
    }
  }

  // ---- Initialization ----

  Future<void> init() async {
    _audioPlayer.setReleaseMode(ReleaseMode.stop);
    _audioPlayer.setVolume(1.0);
    await _loadState();
  }

  // ---- Timer Controls ----

  Future<void> startTimer(bool keepScreenOn) async {
    if (_status == TimerStatus.running) return;

    if (_status == TimerStatus.sessionComplete ||
        _elapsed.inSeconds >= _totalTimerSeconds) {
      _elapsed = Duration.zero;
    }

    _status = TimerStatus.running;
    _startTime = DateTime.now().subtract(_elapsed);
    _startTicker();
    notifyListeners();

    try {
      if (keepScreenOn) await WakelockPlus.enable();

      // Background reliability: Schedule future alerts at the OS level
      final notificationService = NotificationService();
      await notificationService.cancelAll(); // Clear old ones

      final totalRemaining = _totalTimerSeconds - _elapsed.inSeconds;
      if (totalRemaining > 0) {
        await notificationService.scheduleNotification(
          id: 999999,
          title: "Session Complete! 🎉",
          body: "Great job! Your session has finished.",
          scheduledTime: DateTime.now().add(Duration(seconds: totalRemaining)),
        );
      }
      await _saveState();
    } catch (e) {
      debugPrint("Error in startTimer: $e");
    }
  }

  Future<void> pauseTimer() async {
    if (_status != TimerStatus.running) return;

    _ticker?.cancel();
    _status = TimerStatus.paused;
    notifyListeners();

    try {
      _alarmStopTimer?.cancel();
      FlutterRingtonePlayer().stop();
      await _audioPlayer.stop();

      // Cancel all background alerts
      await NotificationService().cancelAll();
      await WakelockPlus.disable();
      await _saveState();
    } catch (e) {
      debugPrint("Error in pauseTimer: $e");
    }
  }

  Future<void> resetTimer() async {
    _ticker?.cancel();
    _alarmStopTimer?.cancel();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('start_timestamp');
    await prefs.remove('paused_elapsed');

    FlutterRingtonePlayer().stop();
    await _audioPlayer.stop();
    await WakelockPlus.disable();

    // Cancel all background alerts
    await NotificationService().cancelAll();

    _status = TimerStatus.ready;
    _startTime = null;
    _elapsed = Duration.zero;
    _completedPomodoros = 0;
    _pomodoroPhase = PomodoroPhase.work;

    notifyListeners();
  }

  // ---- Timer Logic ----

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (_status != TimerStatus.running || _startTime == null) return;

      final newElapsed = DateTime.now().difference(_startTime!);

      if (newElapsed.inSeconds >= _totalTimerSeconds) {
        _elapsed = Duration(seconds: _totalTimerSeconds);
        _onSessionComplete();
        return;
      }

      _elapsed = newElapsed;
      notifyListeners();
    });
  }

  Future<void> _onSessionComplete() async {
    _ticker?.cancel();

    if (_isPomodoroMode) {
      await _handlePomodoroTransition();
      return;
    }

    _status = TimerStatus.sessionComplete;
    notifyListeners();

    // Log the session
    await _logSession();

    // Clear saved state
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('start_timestamp');
    await prefs.remove('paused_elapsed');
    await WakelockPlus.disable();

    onSessionComplete?.call();
  }

  Future<void> _handlePomodoroTransition() async {
    if (_pomodoroPhase == PomodoroPhase.work) {
      _completedPomodoros++;

      if (_completedPomodoros >= _pomodoroCycles) {
        // All cycles done — long break
        _pomodoroPhase = PomodoroPhase.longBreak;
        _totalTimerSeconds = _longBreakSeconds;
      } else {
        // Short break
        _pomodoroPhase = PomodoroPhase.shortBreak;
        _totalTimerSeconds = _breakSeconds;
      }
    } else {
      // Break is over — back to work
      if (_completedPomodoros >= _pomodoroCycles) {
        // All done! Log and stop
        _status = TimerStatus.sessionComplete;
        await _logSession();
        onSessionComplete?.call();
        notifyListeners();
        return;
      }
      _pomodoroPhase = PomodoroPhase.work;
      _totalTimerSeconds = defaultPomodoroWorkSeconds;
    }

    _elapsed = Duration.zero;
    _startTime = DateTime.now();
    _status = TimerStatus.running;
    _startTicker();

    HapticFeedback.mediumImpact();
    notifyListeners();
  }

  Future<void> triggerCompletionSound(bool useSound) async {
    if (!useSound) return;

    _audioPlayer
        .play(AssetSource("romanceeeeeeeeeeeeee.mp3"))
        .catchError((error) {});

    HapticFeedback.heavyImpact();

    _alarmStopTimer?.cancel();
    _alarmStopTimer = Timer(
      Duration(seconds: completionSoundDurationSeconds),
      () {
        _audioPlayer.stop();
        if (_status == TimerStatus.sessionComplete) {
          _status = TimerStatus.ready;
          notifyListeners();
        }
      },
    );
  }

  Future<void> stopCompletionSound() async {
    await _audioPlayer.stop();
  }

  Future<void> _logSession() async {
    await _repo.createSession(
      Session(
        startTime: _startTime ??
            DateTime.now().subtract(Duration(seconds: _totalTimerSeconds)),
        totalSeconds: _isPomodoroMode
            ? defaultPomodoroWorkSeconds * _completedPomodoros
            : _totalTimerSeconds,
        intervalSeconds: 0,
      ),
    );
  }

  // ---- State Persistence ----

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();

    _totalTimerSeconds =
        prefs.getInt('setting_total_seconds') ?? defaultTotalTimerSeconds;

    final int? startTimestamp = prefs.getInt('start_timestamp');
    final int? pausedElapsed = prefs.getInt('paused_elapsed');

    if (startTimestamp != null) {
      _startTime = DateTime.fromMillisecondsSinceEpoch(startTimestamp);
      _status = TimerStatus.running;
      _elapsed = DateTime.now().difference(_startTime!);
      _startTicker();
    } else if (pausedElapsed != null) {
      _elapsed = Duration(milliseconds: pausedElapsed);
      _status = TimerStatus.paused;
    }

    notifyListeners();
  }

  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    if (_status == TimerStatus.running && _startTime != null) {
      await prefs.setInt('start_timestamp', _startTime!.millisecondsSinceEpoch);
      await prefs.remove('paused_elapsed');
    } else {
      await prefs.setInt('paused_elapsed', _elapsed.inMilliseconds);
      await prefs.remove('start_timestamp');
    }
  }

  void handleAppResumed() {
    if (_status == TimerStatus.running && _startTime != null) {
      final newElapsed = DateTime.now().difference(_startTime!);

      if (newElapsed.inSeconds >= _totalTimerSeconds) {
        _elapsed = Duration(seconds: _totalTimerSeconds);
        _onSessionComplete();
      } else {
        _elapsed = newElapsed;
        notifyListeners();
      }
    }
  }

  // ---- Manual Configuration ----

  void setTotalSeconds(int seconds) {
    _totalTimerSeconds = seconds;
    notifyListeners();
  }

  // ---- Cleanup ----

  @override
  void dispose() {
    _ticker?.cancel();
    _alarmStopTimer?.cancel();
    FlutterRingtonePlayer().stop();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    WakelockPlus.disable();
    super.dispose();
  }
}
