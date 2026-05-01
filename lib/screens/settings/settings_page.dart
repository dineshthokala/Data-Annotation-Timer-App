// Settings page — full dedicated settings screen

// ignore_for_file: deprecated_member_use

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path_helper;
import 'package:sqflite/sqflite.dart';
import '../../core/utils.dart';
import '../../widgets/glass_container.dart';
import '../../providers/timer_provider.dart';
import '../../providers/session_provider.dart';
import '../../providers/settings_provider.dart';
import '../../data/remote/supabase_service.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer3<SettingsProvider, TimerProvider, SessionProvider>(
      builder: (context, settings, timer, sessions, child) {
        return Scaffold(
          backgroundColor: Colors.transparent, // Let Aurora show through
          appBar: AppBar(
            title: const Text("Settings"),
            centerTitle: true,
            automaticallyImplyLeading: false,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ---- Timer Defaults ----
              _buildSectionHeader("Timer Defaults"),
              _buildCard(
                children: [
                  _buildTile(
                    icon: Icons.timer,
                    title: "Default Duration",
                    subtitle:
                        formatMinutesToTime(timer.totalTimerSeconds ~/ 60),
                    onTap: () => _editTimerDefaults(context, timer),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ---- Earnings ----
              _buildSectionHeader("Earnings"),
              _buildCard(
                children: [
                  _buildTile(
                    icon: Icons.attach_money,
                    title: "Hourly Rate",
                    subtitle:
                        "\$${settings.settings.hourlyRateUSD.toStringAsFixed(2)} / hour",
                    onTap: () => _editHourlyRate(context, settings),
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _buildTile(
                    icon: Icons.currency_exchange,
                    title: "Exchange Rate",
                    subtitle:
                        "1 USD = ${settings.usdToInr.toStringAsFixed(2)} INR",
                    trailing: settings.isLoadingCurrency
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : IconButton(
                            icon: const Icon(Icons.refresh, size: 18),
                            onPressed: () => settings.fetchCurrencyRate(),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ---- Goals ----
              _buildSectionHeader("Goals"),
              _buildCard(
                children: [
                  _buildTile(
                    icon: Icons.today,
                    title: "Daily Goal",
                    subtitle:
                        "${settings.settings.dailyGoalHours.toStringAsFixed(1)} hours",
                    onTap: () => _editGoal(context, settings, 'daily'),
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _buildTile(
                    icon: Icons.date_range,
                    title: "Weekly Goal",
                    subtitle:
                        "${settings.settings.weeklyGoalHours.toStringAsFixed(1)} hours",
                    onTap: () => _editGoal(context, settings, 'weekly'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ---- Sound & Display ----
              _buildSectionHeader("Sound & Display"),
              _buildCard(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.music_note),
                    title: const Text("Completion Sound"),
                    subtitle: const Text("Plays celebration sound on finish"),
                    value: settings.settings.useCompletionSound,
                    onChanged: (val) => settings.setCompletionSound(val),
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  SwitchListTile(
                    secondary: const Icon(Icons.screen_lock_portrait),
                    title: const Text("Keep Screen On"),
                    subtitle: const Text("Prevents phone from sleeping"),
                    value: settings.settings.keepScreenOn,
                    onChanged: (val) => settings.setKeepScreenOn(val),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ---- Data ----
              _buildSectionHeader("Data"),
              _buildCard(
                children: [
                  _buildTile(
                    icon: Icons.cloud_sync,
                    title: "Sync Data",
                    subtitle: sessions.unsyncedCount > 0
                        ? "${sessions.unsyncedCount} sessions pending sync"
                        : "All data synced",
                    trailing: sessions.isSyncing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : null,
                    onTap: () async {
                      await sessions.syncWithSupabase();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                sessions.lastSyncMessage ?? 'Sync complete'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _buildTile(
                    icon: Icons.file_download,
                    title: "Export Data (CSV)",
                    subtitle: "${sessions.sessions.length} sessions",
                    onTap: () => _exportData(
                        context, sessions, settings.settings.hourlyRateUSD),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ---- Account ----
              _buildSectionHeader("Account"),
              _buildCard(
                children: [
                  _buildTile(
                    icon: Icons.email,
                    title: "Email",
                    subtitle: SupabaseService().isAuthenticated
                        ? (SupabaseService().currentUserId ?? 'Signed in')
                        : 'Not signed in',
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _buildTile(
                    icon: Icons.logout,
                    title: "Sign Out",
                    subtitle: "Your local data will remain",
                    onTap: () => _confirmSignOut(context),
                    titleColor: Colors.red[300],
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Colors.grey[500],
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildCard({required List<Widget> children}) {
    return GlassContainer(
      child: Column(children: children),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? titleColor,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey[400]),
      title: Text(title, style: TextStyle(color: titleColor)),
      subtitle: subtitle != null
          ? Text(subtitle,
              style: TextStyle(color: Colors.grey[600], fontSize: 12))
          : null,
      trailing: trailing ??
          (onTap != null
              ? Icon(Icons.chevron_right,
                  color: Colors.white.withValues(alpha: 0.3))
              : null),
      onTap: onTap,
    );
  }

  void _editTimerDefaults(BuildContext context, TimerProvider timer) {
    int total = timer.totalTimerSeconds;
    int h = total ~/ 3600;
    int m = (total % 3600) ~/ 60;
    int s = total % 60;

    final hController = TextEditingController(text: h.toString());
    final mController = TextEditingController(text: m.toString());
    final sController = TextEditingController(text: s.toString());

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
            Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          ],
        ),
      );
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Timer Defaults"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Default Duration",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                buildTimeField(hController, "HOURS", 99),
                const Padding(
                  padding: EdgeInsets.only(left: 8, right: 8, bottom: 20),
                  child: Text(":",
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                ),
                buildTimeField(mController, "MINS", 59),
                const Padding(
                  padding: EdgeInsets.only(left: 8, right: 8, bottom: 20),
                  child: Text(":",
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                ),
                buildTimeField(sController, "SECS", 59),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          FilledButton(
            onPressed: () {
              final int hours = int.tryParse(hController.text) ?? 0;
              final int mins = int.tryParse(mController.text) ?? 0;
              final int secs = int.tryParse(sController.text) ?? 0;
              final int newTotal = (hours * 3600) + (mins * 60) + secs;

              if (newTotal > 0) {
                timer.setTotalSeconds(newTotal);
                timer.resetTimer();
              }
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _editHourlyRate(BuildContext context, SettingsProvider settings) {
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
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          FilledButton(
            onPressed: () {
              final rate = double.tryParse(controller.text);
              if (rate != null && rate > 0) settings.setHourlyRate(rate);
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _editGoal(BuildContext context, SettingsProvider settings, String type) {
    final isDaily = type == 'daily';
    final controller = TextEditingController(
      text: (isDaily
              ? settings.settings.dailyGoalHours
              : settings.settings.weeklyGoalHours)
          .toStringAsFixed(1),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("${isDaily ? 'Daily' : 'Weekly'} Goal"),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
            labelText: "${isDaily ? 'Daily' : 'Weekly'} goal (hours)",
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(controller.text);
              if (value != null && value > 0) {
                if (isDaily) {
                  settings.setDailyGoal(value);
                } else {
                  settings.setWeeklyGoal(value);
                }
              }
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Future<void> _exportData(
      BuildContext context, SessionProvider sessions, double hourlyRate) async {
    if (sessions.sessions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No sessions to export")),
      );
      return;
    }

    final csv = StringBuffer();
    csv.writeln(
        'Date,Start Time,End Time,Duration (min),Category,Note,Earnings (USD)');

    for (final s in sessions.sessions) {
      csv.writeln(
        '${DateFormat('yyyy-MM-dd').format(s.startTime)},'
        '${DateFormat('HH:mm').format(s.startTime)},'
        '${DateFormat('HH:mm').format(s.endTime)},'
        '${s.totalSeconds ~/ 60},'
        '${s.category ?? ""},'
        '"${s.note?.replaceAll('"', '""') ?? ""}",'
        '${(s.totalSeconds / 3600 * hourlyRate).toStringAsFixed(2)}',
      );
    }

    // Write to temp file and share
    final dbPath = await getDatabasesPath();
    final exportPath = path_helper.join(dbPath, 'sessions_export.csv');
    final file = File(exportPath);
    await file.writeAsString(csv.toString());

    await Share.shareXFiles(
      [XFile(exportPath)],
      subject: 'Timer Sessions Export',
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Sign Out?"),
        content: const Text(
          "Your local data will remain on this device. You can sign back in to sync again.",
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              await SupabaseService().signOut();
              if (context.mounted) {
                Navigator.pop(ctx);
                // The app will react to auth state change
              }
            },
            child: const Text("Sign Out", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
