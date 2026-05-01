// Logs page — enhanced with swipe-to-delete, notes, categories, sync indicators

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:interval_timer_app/providers/settings_provider.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils.dart';
import '../../data/models/session.dart';
import '../../providers/session_provider.dart';
import '../../widgets/glass_container.dart';

class LogsPage extends StatefulWidget {
  const LogsPage({super.key});

  @override
  State<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends State<LogsPage> {
  String _filterPeriod = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SessionProvider>().loadSessions();
    });
  }

  List<Session> _filteredSessions(SessionProvider provider) {
    final sessions = provider.sessionsForPeriod(_filterPeriod);
    sessions.sort((a, b) => b.startTime.compareTo(a.startTime));
    return sessions;
  }

  Future<void> _addManualSession() async {
    // Step 1: Select Date
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: "Select Session Date",
      cancelText: "Cancel",
      confirmText: "Next",
    );

    if (pickedDate == null || !mounted) return;

    // Step 2: Select Start Time
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: "Select Start Time",
      cancelText: "Back",
      confirmText: "Next",
    );

    if (pickedTime == null || !mounted) return;

    final DateTime startDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    await _showDurationDialog(startDateTime);
  }

  Future<void> _showDurationDialog(DateTime startTime) async {
    final hController = TextEditingController(text: '1');
    final mController = TextEditingController(text: '0');
    final sController = TextEditingController(text: '0');
    final noteController = TextEditingController();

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

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.timer, color: Colors.purpleAccent),
                SizedBox(width: 12),
                Text("Session Details"),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Session info summary
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[900]!.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_today,
                                size: 16, color: Colors.grey[400]),
                            const SizedBox(width: 8),
                            Text(
                              DateFormat('EEE, MMM d, y').format(startTime),
                              style: TextStyle(color: Colors.grey[300]),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.access_time,
                                size: 16, color: Colors.grey[400]),
                            const SizedBox(width: 8),
                            Text(
                              DateFormat('h:mm a').format(startTime),
                              style: TextStyle(color: Colors.grey[300]),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Duration picker (HH:MM:SS)
                  const Text("Total Duration",
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      buildTimeField(hController, "HOURS", 99),
                      const Padding(
                        padding: EdgeInsets.only(left: 8, right: 8, bottom: 20),
                        child: Text(":",
                            style: TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold)),
                      ),
                      buildTimeField(mController, "MINS", 59),
                      const Padding(
                        padding: EdgeInsets.only(left: 8, right: 8, bottom: 20),
                        child: Text(":",
                            style: TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold)),
                      ),
                      buildTimeField(sController, "SECS", 59),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Note
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: "Note (optional)",
                      hintText: "What did you work on?",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child:
                    const Text("Cancel", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purpleAccent,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  final int hours = int.tryParse(hController.text) ?? 0;
                  final int mins = int.tryParse(mController.text) ?? 0;
                  final int secs = int.tryParse(sController.text) ?? 0;
                  final int totalSeconds = (hours * 3600) + (mins * 60) + secs;

                  if (totalSeconds <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text("Please enter a valid duration")),
                    );
                    return;
                  }
                  final session = Session(
                    startTime: startTime,
                    totalSeconds: totalSeconds,
                    intervalSeconds: 0,
                    category: null,
                    note: noteController.text.isNotEmpty
                        ? noteController.text
                        : null,
                  );

                  await context.read<SessionProvider>().createSession(session);

                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            const Text("Manual session added successfully!"),
                        backgroundColor: Colors.green,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
                child: const Text("Add Session",
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showSessionDetails(Session session, int sessionNumber) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.timer, color: AppTheme.primary),
            const SizedBox(width: 12),
            const Text("Session Details"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow("Session Number", "Session #$sessionNumber"),
            const SizedBox(height: 12),
            _buildDetailRow(
                "Date", DateFormat('MMMM d, y').format(session.startTime)),
            const SizedBox(height: 12),
            _buildDetailRow("Work Timeline",
                "${DateFormat('h:mm a').format(session.startTime)} - ${DateFormat('h:mm a').format(session.endTime)}"),
            const SizedBox(height: 12),
            _buildDetailRow(
                "Duration", formatDurationFromSeconds(session.totalSeconds)),
            if (session.category != null) ...[
              const SizedBox(height: 12),
              _buildDetailRow("Category", session.category!),
            ],
            if (session.note != null && session.note!.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildDetailRow("Note", session.note!),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                color: Colors.grey[400], fontWeight: FontWeight.w500)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(value,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
              textAlign: TextAlign.right),
        ),
      ],
    );
  }

  Widget _buildSessionCard(
      Session session, int index, int sessionNum, double hourlyRate) {
    final int delay = (index > 10 ? 10 : index) * 50;

    // Category color
    final catColor = session.category != null
        ? (AppTheme.categoryColors[session.category!] ?? Colors.grey)
        : null;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + delay),
      curve: Curves.easeOutQuart,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Dismissible(
        key: Key('session_${session.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.red.shade900,
            borderRadius: BorderRadius.circular(16),
          ),
          child:
              const Icon(Icons.delete_outline, color: Colors.white, size: 28),
        ),
        confirmDismiss: (_) async {
          return await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text("Delete Session"),
                  content: const Text(
                      "Are you sure you want to delete this session?"),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text("Cancel")),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text("Delete",
                          style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ) ??
              false;
        },
        onDismissed: (_) {
          context.read<SessionProvider>().deleteSession(session);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Session deleted"),
              duration: Duration(seconds: 2),
            ),
          );
        },
        child: GlassContainer(
          margin: const EdgeInsets.only(bottom: 12),
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withValues(alpha: 0.05),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showSessionDetails(session, sessionNum),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  // Date column
                  Column(
                    children: [
                      Text(
                        DateFormat('MMM')
                            .format(session.startTime)
                            .toUpperCase(),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[500]),
                      ),
                      Text(
                        DateFormat('dd').format(session.startTime),
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  // Session info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              "Session #$sessionNum",
                              style: TextStyle(
                                color: AppTheme.secondary,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            // Sync indicator
                            const SizedBox(width: 6),
                            Icon(
                              session.synced
                                  ? Icons.cloud_done
                                  : Icons.cloud_upload,
                              size: 14,
                              color: session.synced
                                  ? Colors.green.withOpacity(0.6)
                                  : Colors.grey.withOpacity(0.4),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${DateFormat('EEEE').format(session.startTime)} • ${DateFormat('h:mm a').format(session.startTime)}",
                          style:
                              TextStyle(color: Colors.grey[400], fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.timer,
                                size: 12, color: Colors.grey[500]),
                            const SizedBox(width: 4),
                            Text(
                              formatDurationFromSeconds(session.totalSeconds),
                              style: TextStyle(
                                  color: Colors.grey[500], fontSize: 12),
                            ),
                            if (session.category != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (catColor ?? Colors.grey)
                                      .withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  session.category!,
                                  style: TextStyle(
                                    color: catColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (session.note != null && session.note!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              session.note!,
                              style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Earnings badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.withOpacity(0.3)),
                    ),
                    child: Text(
                      "+\$${(session.totalSeconds / 3600 * hourlyRate).toStringAsFixed(2)}",
                      style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('All', 'all'),
            const SizedBox(width: 8),
            _buildFilterChip('Today', 'today'),
            const SizedBox(width: 8),
            _buildFilterChip('This Week', 'week'),
            const SizedBox(width: 8),
            _buildFilterChip('This Month', 'month'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return FilterChip(
      label: Text(label),
      selected: _filterPeriod == value,
      onSelected: (_) => setState(() => _filterPeriod = value),
      backgroundColor: Colors.white.withValues(alpha: 0.05),
      selectedColor: AppTheme.primary.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: _filterPeriod == value
              ? AppTheme.primary.withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.1),
        ),
      ),
      labelStyle: TextStyle(
        color: _filterPeriod == value ? Colors.white : Colors.grey[300],
        fontWeight:
            _filterPeriod == value ? FontWeight.bold : FontWeight.normal,
      ),
      showCheckmark: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<SessionProvider, SettingsProvider>(
      builder: (context, provider, settings, child) {
        final filtered = _filteredSessions(provider);
        final hourlyRate = settings.settings.hourlyRateUSD;

        return Scaffold(
          backgroundColor: Colors.transparent, // Let Aurora show through
          appBar: AppBar(
            title: const Text("Session History"),
            centerTitle: true,
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: _addManualSession,
                tooltip: "Add Past Session",
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => provider.loadSessions(),
                tooltip: "Refresh",
              ),
              if (provider.sessions.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.delete_sweep),
                  tooltip: "Clear All History",
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text("Clear History?"),
                        content: const Text(
                          "This will permanently delete ALL your session logs.",
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text("Cancel"),
                          ),
                          TextButton(
                            onPressed: () {
                              provider.deleteAllSessions();
                              Navigator.pop(ctx);
                            },
                            child: const Text("Clear All",
                                style: TextStyle(color: Colors.redAccent)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => provider.loadSessions(),
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : provider.sessions.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history_toggle_off,
                                size: 80, color: Colors.grey[800]),
                            const SizedBox(height: 20),
                            const Text("No sessions completed yet.",
                                style: TextStyle(color: Colors.grey)),
                            const SizedBox(height: 10),
                            ElevatedButton.icon(
                              onPressed: _addManualSession,
                              icon: const Icon(Icons.add),
                              label: const Text("Add Your First Session"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.purpleAccent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 12),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          _buildFilterChips(),
                          Expanded(
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final session = filtered[index];
                                final sessionNum =
                                    provider.getSessionNumberForDay(session);
                                return _buildSessionCard(
                                    session, index, sessionNum, hourlyRate);
                              },
                            ),
                          ),
                        ],
                      ),
          ),
        );
      },
    );
  }
}
