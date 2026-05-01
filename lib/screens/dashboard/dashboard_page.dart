// Dashboard page — enhanced with goals ring, interactive chart, configurable rate

// ignore_for_file: deprecated_member_use

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/session_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/glass_container.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _showInUSD = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sessionProvider = context.read<SessionProvider>();
      if (sessionProvider.sessions.isEmpty) {
        sessionProvider.loadSessions();
      }
      context.read<SettingsProvider>().fetchCurrencyRate();
    });
  }

  void _showEditRateDialog() {
    final settings = context.read<SettingsProvider>();
    final controller = TextEditingController(
      text: settings.settings.hourlyRateUSD.toStringAsFixed(2),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hourly Rate"),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
            labelText: "Rate (USD/hour)",
            prefixText: "\$ ",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () {
              final rate = double.tryParse(controller.text);
              if (rate != null && rate > 0) {
                settings.setHourlyRate(rate);
                HapticFeedback.mediumImpact();
              }
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showEditGoalDialog() {
    final settings = context.read<SettingsProvider>();
    final dailyController = TextEditingController(
      text: settings.settings.dailyGoalHours.toStringAsFixed(1),
    );
    final weeklyController = TextEditingController(
      text: settings.settings.weeklyGoalHours.toStringAsFixed(1),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.flag, color: Colors.orange),
            SizedBox(width: 8),
            Text("Set Goals"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dailyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Daily Goal (hours)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: weeklyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Weekly Goal (hours)",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () {
              final daily = double.tryParse(dailyController.text);
              final weekly = double.tryParse(weeklyController.text);
              if (daily != null && daily > 0) settings.setDailyGoal(daily);
              if (weekly != null && weekly > 0) settings.setWeeklyGoal(weekly);
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showDaySessions(DateTime day, SessionProvider provider) {
    final sessions = provider.sessionsForDay(day);
    if (sessions.isEmpty) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[700],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              DateFormat('EEEE, MMMM d').format(day),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "${sessions.length} session${sessions.length > 1 ? 's' : ''}",
              style: TextStyle(color: Colors.grey[400]),
            ),
            const SizedBox(height: 16),
            ...sessions.map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${DateFormat('h:mm a').format(s.startTime)} - ${DateFormat('h:mm a').format(s.endTime)}",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (s.category != null)
                          Text(s.category!,
                              style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                      ],
                    ),
                    Text(
                      "${(s.totalSeconds / 3600).toStringAsFixed(1)}h",
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<SessionProvider, SettingsProvider>(
      builder: (context, sessionProvider, settingsProvider, child) {
        if (sessionProvider.isLoading) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final streak = sessionProvider.currentStreak;
        final weeklyData = sessionProvider.weeklyHours();
        final monthHours = sessionProvider.hoursForMonth();
        final todayHours = sessionProvider.hoursForToday();
        final avgSessionDuration = sessionProvider.avgSessionDurationMinutes();
        final hourlyRate = settingsProvider.settings.hourlyRateUSD;
        final dailyGoal = settingsProvider.settings.dailyGoalHours;
        final totalEarningsUSD = monthHours * hourlyRate;

        // Empty state
        if (sessionProvider.sessions.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text("Dashboard"), centerTitle: true),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.insert_chart_outlined, size: 80, color: Colors.grey[800]),
                  const SizedBox(height: 20),
                  const Text("No data yet",
                      style: TextStyle(color: Colors.grey, fontSize: 18)),
                  const SizedBox(height: 8),
                  Text("Complete your first session to see stats here",
                      style: TextStyle(color: Colors.grey[600])),
                ],
              ),
            ),
          );
        }

        String formattedEarnings;
        if (_showInUSD) {
          formattedEarnings = "\$${totalEarningsUSD.toStringAsFixed(2)}";
        } else {
          formattedEarnings =
              "₹${(totalEarningsUSD * settingsProvider.usdToInr).toStringAsFixed(0)}";
        }

        return Scaffold(
          backgroundColor: Colors.transparent, // Let Aurora show through
          appBar: AppBar(
            title: const Text("Dashboard"),
            centerTitle: true,
            automaticallyImplyLeading: false,
            actions: [
              // Goal setting button
              IconButton(
                icon: const Icon(Icons.flag_rounded, color: Colors.orange),
                onPressed: _showEditGoalDialog,
                tooltip: "Set Goals",
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => sessionProvider.loadSessions(),
                tooltip: "Refresh Data",
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Daily goal progress ring
                _buildDailyGoalRing(todayHours, dailyGoal),
                const SizedBox(height: 20),

                Text(
                  DateFormat('MMMM y').format(DateTime.now()).toUpperCase(),
                  style: TextStyle(
                    color: Colors.grey[500],
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),

                // Hours + Earnings row
                Row(
                  children: [
                    Expanded(
                      child: GlassContainer(
                        height: 140,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.access_time,
                                color: AppTheme.primary, size: 30),
                            const Spacer(),
                            Text(
                              monthHours.toStringAsFixed(1),
                              style: const TextStyle(
                                  fontSize: 36, fontWeight: FontWeight.bold),
                            ),
                            const Text("Hours this Month",
                                style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _showInUSD = !_showInUSD);
                          HapticFeedback.selectionClick();
                        },
                        onLongPress: () {
                          settingsProvider.fetchCurrencyRate();
                          HapticFeedback.lightImpact();
                        },
                        child: GlassContainer(
                          height: 140,
                          padding: const EdgeInsets.all(16),
                          color: _showInUSD
                                ? AppTheme.earnings.withValues(alpha: 0.1)
                                : AppTheme.earningsInr.withValues(alpha: 0.1),
                          border: Border.all(
                                color: _showInUSD
                                    ? AppTheme.earnings.withValues(alpha: 0.5)
                                    : AppTheme.earningsInr.withValues(alpha: 0.5),
                                width: 2,
                              ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _showInUSD
                                        ? Icons.attach_money
                                        : Icons.currency_rupee,
                                    color: _showInUSD
                                        ? AppTheme.earnings
                                        : AppTheme.earningsInr,
                                    size: 28,
                                  ),
                                  // Edit rate button
                                  GestureDetector(
                                    onTap: _showEditRateDialog,
                                    child: Icon(
                                      Icons.edit,
                                      size: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: Text(
                                  formattedEarnings,
                                  key: ValueKey(_showInUSD),
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: _showInUSD
                                        ? AppTheme.earnings
                                        : AppTheme.earningsInr,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "@\$${hourlyRate.toStringAsFixed(2)}/hr • ${_showInUSD ? 'Tap for INR' : 'Tap for USD'}",
                                style: TextStyle(
                                    color: Colors.grey[600], fontSize: 9),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                    Expanded(
                       child: Container(
                         height: 120,
                         padding: const EdgeInsets.all(16),
                         decoration: BoxDecoration(
                           color: AppTheme.surface,
                           borderRadius: BorderRadius.circular(20),
                         ),
                         child: Column(
                           mainAxisAlignment: MainAxisAlignment.center,
                           children: [
                             const Icon(Icons.timer,
                                 color: Colors.blueAccent, size: 24),
                             const Spacer(),
                             Text("${avgSessionDuration.toStringAsFixed(0)}m",
                                 style: const TextStyle(
                                     fontSize: 28, fontWeight: FontWeight.bold)),
                             const Text("Avg Session",
                                 style: TextStyle(color: Colors.grey, fontSize: 10),
                                 textAlign: TextAlign.center),
                           ],
                         ),
                       ),
                     ),
                const SizedBox(height: 16),

                // Streak card
                GlassContainer(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          color: Colors.orange,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.local_fire_department,
                            color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("$streak Day Streak",
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.bold)),
                          const Text("Keep the fire burning!",
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // Weekly chart
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text("Last 7 Days Activity",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 20),
                GlassContainer(
                  height: 200,
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(7, (index) {
                      final hours = weeklyData[index];
                      double maxHours = weeklyData.reduce(max);
                      if (maxHours == 0) maxHours = 1;

                      final date = DateTime.now().subtract(Duration(days: 6 - index));
                      final label = DateFormat('E').format(date)[0];

                      return GestureDetector(
                        onTap: () => _showDaySessions(date, sessionProvider),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (hours > 0)
                              Text(
                                hours.toStringAsFixed(1),
                                style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white),
                              ),
                            const SizedBox(height: 8),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 500),
                              width: 22,
                              height: (hours / maxHours) * 100,
                              decoration: BoxDecoration(
                                color: hours > 0
                                    ? AppTheme.primary
                                    : Colors.grey[800],
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(label,
                                style: TextStyle(
                                    color: Colors.grey[600], fontSize: 12)),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 30),

                // Monthly summary
                GlassContainer(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Monthly Summary",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      _buildSummaryRow("Total Sessions",
                          "${sessionProvider.sessionsForPeriod('month').length}"),
                      const SizedBox(height: 12),
                      _buildSummaryRow("Total Hours",
                          "${monthHours.toStringAsFixed(1)} hours"),
                      const SizedBox(height: 12),
                      _buildSummaryRow("Average Session",
                          "${avgSessionDuration.toStringAsFixed(0)} minutes"),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDailyGoalRing(double todayHours, double dailyGoal) {
    final progress = (todayHours / dailyGoal).clamp(0.0, 1.0);
    final isComplete = todayHours >= dailyGoal;

    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            height: 80,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 8,
                  backgroundColor: Colors.grey[800],
                  valueColor: AlwaysStoppedAnimation(
                    isComplete ? Colors.green : AppTheme.primary,
                  ),
                ),
                Text(
                  "${(progress * 100).toInt()}%",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isComplete ? Colors.green : Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isComplete ? "Daily Goal Achieved! 🎉" : "Today's Progress",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isComplete ? Colors.green : Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${todayHours.toStringAsFixed(1)}h / ${dailyGoal.toStringAsFixed(1)}h",
                  style: TextStyle(color: Colors.grey[400], fontSize: 14),
                ),
                Text(
                  isComplete
                      ? "Great work today!"
                      : "${(dailyGoal - todayHours).toStringAsFixed(1)}h remaining",
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[400], fontSize: 14)),
        Text(value,
            style: const TextStyle(
                color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
