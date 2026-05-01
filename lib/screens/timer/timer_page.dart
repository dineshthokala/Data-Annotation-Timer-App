// Timer page — extracted and enhanced with presets, interval progress, pomodoro support

// ignore_for_file: deprecated_member_use

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils.dart';
import '../../providers/timer_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/bouncy_button.dart';
import '../../widgets/glass_container.dart';

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Set up session complete callback
    final timerProvider = context.read<TimerProvider>();
    timerProvider.onSessionComplete = _onSessionComplete;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<TimerProvider>().handleAppResumed();
    }
  }

  void _onSessionComplete() {
    final settingsProvider = context.read<SettingsProvider>();
    final timerProvider = context.read<TimerProvider>();

    _pulseController.repeat(reverse: true);
    timerProvider
        .triggerCompletionSound(settingsProvider.settings.useCompletionSound);

    _showWaterReminder();

    Future.delayed(Duration(seconds: completionSoundDurationSeconds), () {
      if (mounted) {
        _pulseController.stop();
        _pulseController.reset();
      }
    });
  }

  void _showWaterReminder() {
    final String randomMessage =
        hydrationMessages[Random().nextInt(hydrationMessages.length)];

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: "Water Reminder",
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (ctx, anim1, anim2) => Container(),
      transitionBuilder: (ctx, anim1, anim2, child) {
        return ScaleTransition(
          scale: CurvedAnimation(
            parent: anim1,
            curve: Curves.elasticOut,
            reverseCurve: Curves.easeIn,
          ),
          child: AlertDialog(
            backgroundColor: AppTheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.water_drop, color: Colors.blueAccent, size: 32),
                SizedBox(width: 10),
                Text("Hydration Time!"),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.local_drink,
                      size: 50, color: Colors.blue),
                ),
                const SizedBox(height: 20),
                Text(
                  randomMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, height: 1.4),
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                ),
                onPressed: () {
                  context.read<TimerProvider>().stopCompletionSound();
                  Navigator.of(ctx).pop();
                },
                child: const Text("Okay", style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSettingsDialog() {
    final timerProvider = context.read<TimerProvider>();
    final settingsProvider = context.read<SettingsProvider>();

    int total = timerProvider.totalTimerSeconds;
    int h = total ~/ 3600;
    int m = (total % 3600) ~/ 60;
    int s = total % 60;

    final hController = TextEditingController(text: h.toString());
    final mController = TextEditingController(text: m.toString());
    final sController = TextEditingController(text: s.toString());

    bool dialogScreen = settingsProvider.settings.keepScreenOn;
    bool dialogCompletionSound = settingsProvider.settings.useCompletionSound;

    Widget buildTimeField(
        TextEditingController controller, String label, int max) {
      return Expanded(
        child: Column(
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                hintText: '00',
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              onChanged: (val) {
                int? v = int.tryParse(val);
                if (v != null && v > max) {
                  controller.text = max.toString();
                  controller.selection = TextSelection.fromPosition(
                      TextPosition(offset: controller.text.length));
                }
              },
            ),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(color: Colors.grey[500], fontSize: 10)),
          ],
        ),
      );
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text("Timer Settings"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Duration", style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      buildTimeField(hController, "HOURS", 99),
                      const Padding(
                        padding: EdgeInsets.only(left: 4, right: 4, bottom: 20),
                        child: Text(":",
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                      ),
                      buildTimeField(mController, "MINS", 59),
                      const Padding(
                        padding: EdgeInsets.only(left: 4, right: 4, bottom: 20),
                        child: Text(":",
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                      ),
                      buildTimeField(sController, "SECS", 59),
                    ],
                  ),
                  const Divider(height: 30),
                  const Text("Sound Preferences",
                      style: TextStyle(color: Colors.grey)),
                  SwitchListTile(
                    title: const Text("Completion Celebration Sound"),
                    subtitle:
                        const Text("Plays romance sound when session ends"),
                    value: dialogCompletionSound,
                    onChanged: (val) =>
                        setDialogState(() => dialogCompletionSound = val),
                  ),
                  const Divider(height: 20),
                  const Text("Other Preferences",
                      style: TextStyle(color: Colors.grey)),
                  SwitchListTile(
                    title: const Text("Keep Screen On"),
                    subtitle: const Text("Prevents phone from sleeping"),
                    value: dialogScreen,
                    onChanged: (val) =>
                        setDialogState(() => dialogScreen = val),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              FilledButton(
                onPressed: () {
                  final int hours = int.tryParse(hController.text) ?? 0;
                  final int mins = int.tryParse(mController.text) ?? 0;
                  final int secs = int.tryParse(sController.text) ?? 0;
                  final int newTotal = (hours * 3600) + (mins * 60) + secs;

                  if (newTotal > 0 &&
                      newTotal != timerProvider.totalTimerSeconds) {
                    timerProvider.setTotalSeconds(newTotal);
                    timerProvider.resetTimer();
                  }

                  settingsProvider.setKeepScreenOn(dialogScreen);
                  settingsProvider.setCompletionSound(dialogCompletionSound);

                  Navigator.pop(context);
                },
                child: const Text("Save"),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<TimerProvider, SettingsProvider>(
      builder: (context, timer, settings, child) {
        // Manage pulse animation based on timer state
        if (timer.isAlarming || timer.isSessionComplete) {
          if (!_pulseController.isAnimating) {
            _pulseController.repeat(reverse: true);
          }
        } else {
          if (_pulseController.isAnimating) {
            _pulseController.stop();
            _pulseController.reset();
          }
        }

        return Scaffold(
          backgroundColor: Colors.transparent, // Let Aurora show through
          appBar: AppBar(
            title: const Text("Timer"),
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
            automaticallyImplyLeading: false,
            actions: [
              if (!timer.isRunning && timer.elapsed.inSeconds == 0)
                IconButton(
                  icon: const Icon(Icons.settings),
                  onPressed: _showSettingsDialog,
                ),
            ],
          ),
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            color: timer.isSessionComplete
                ? Colors.green.withValues(alpha: 0.05)
                : (timer.isAlarming
                    ? Colors.red.withValues(alpha: 0.05)
                    : Colors.transparent),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Pomodoro phase indicator
                if (timer.isPomodoroMode && timer.isRunning)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: timer.pomodoroPhase == PomodoroPhase.work
                            ? AppTheme.primary.withOpacity(0.2)
                            : Colors.blue.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${timer.pomodoroPhaseLabel} • ${timer.completedPomodoros}/${timer.pomodoroCycles}',
                        style: TextStyle(
                          color: timer.pomodoroPhase == PomodoroPhase.work
                              ? AppTheme.primary
                              : Colors.blue[300],
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),

                // Status badge (Glassmorphic)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: GlassContainer(
                    key: ValueKey(timer.status),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    borderRadius: BorderRadius.circular(20),
                    color: timer.isSessionComplete
                        ? Colors.green.withValues(alpha: 0.3)
                        : (timer.isRunning
                            ? Colors.green.withValues(alpha: 0.1)
                            : Colors.white.withValues(alpha: 0.05)),
                    border: Border.all(
                      color: timer.isSessionComplete
                          ? Colors.greenAccent.withValues(alpha: 0.5)
                          : (timer.isRunning
                              ? Colors.greenAccent.withValues(alpha: 0.3)
                              : Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: Text(
                      timer.isSessionComplete
                          ? "SESSION COMPLETE! 🎉"
                          : (timer.isRunning
                              ? "RUNNING"
                              : (timer.status == TimerStatus.paused
                                  ? "PAUSED"
                                  : "READY")),
                      style: TextStyle(
                        color: timer.isSessionComplete
                            ? Colors.white
                            : (timer.isRunning
                                ? Colors.greenAccent
                                : Colors.grey[300]),
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // Timer ring
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 300,
                        height: 300,
                        child: CircularProgressIndicator(
                          value: timer.progress,
                          strokeWidth: 20,
                          backgroundColor: Colors.grey[900],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            timer.isSessionComplete
                                ? Colors.green
                                : (timer.isPomodoroMode &&
                                        timer.pomodoroPhase !=
                                            PomodoroPhase.work
                                    ? Colors.blue[300]!
                                    : AppTheme.primary),
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatDuration(timer.remainingDuration),
                            style: TextStyle(
                              fontSize: 60,
                              fontWeight: FontWeight.w200,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                              color:
                                  timer.isSessionComplete ? Colors.white : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Elapsed time (small)
                          if (timer.isRunning ||
                              timer.status == TimerStatus.paused)
                            Text(
                              "Elapsed: ${formatDuration(timer.elapsed)}",
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 60),

                // Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (timer.status != TimerStatus.ready && !timer.isRunning)
                      Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: BouncyButton(
                          onPressed: () {
                            timer.resetTimer();
                            HapticFeedback.lightImpact();
                          },
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1)),
                            ),
                            child:
                                const Icon(Icons.refresh, color: Colors.white),
                          ),
                        ),
                      ),
                    Column(
                      children: [
                        BouncyButton(
                          onPressed: () {
                            if (timer.isRunning) {
                              timer.pauseTimer();
                            } else {
                              timer.startTimer(settings.settings.keepScreenOn);
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: timer.isRunning
                                  ? Colors.amber[800]
                                  : (timer.status == TimerStatus.paused
                                      ? Colors.green
                                      : AppTheme.secondary),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                if (timer.isRunning)
                                  BoxShadow(
                                    color: Colors.amber.withOpacity(0.3),
                                    blurRadius: 15,
                                    spreadRadius: 2,
                                  ),
                              ],
                            ),
                            child: Icon(
                              timer.isRunning ? Icons.pause : Icons.play_arrow,
                              size: 40,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          timer.isRunning
                              ? "Pause"
                              : (timer.status == TimerStatus.paused
                                  ? "Resume"
                                  : "Start"),
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
