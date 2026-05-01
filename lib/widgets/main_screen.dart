// Main screen — navigation shell with IndexedStack + active timer badge

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/timer_provider.dart';
import '../providers/session_provider.dart';
import '../screens/timer/timer_page.dart';
import '../screens/logs/logs_page.dart';
import '../screens/dashboard/dashboard_page.dart';
import '../screens/settings/settings_page.dart';

import '../widgets/aurora_background.dart';
import '../widgets/glass_container.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    TimerPage(),
    LogsPage(),
    DashboardPage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<TimerProvider>(
      builder: (context, timer, child) {
        return Scaffold(
          extendBody: true, // Allows background to flow behind nav
          backgroundColor: Colors.transparent,
          body: AuroraBackground(
            child: Stack(
              children: [
                // Main content with padding at the bottom so it doesn't get hidden by the dock
                Padding(
                  padding: const EdgeInsets.only(bottom: 90.0),
                  child: IndexedStack(
                    index: _currentIndex,
                    children: _pages,
                  ),
                ),
                
                // Floating Glass Dock
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: GlassContainer(
                    height: 65,
                    borderRadius: BorderRadius.circular(35),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildNavItem(0, Icons.timer, "Timer", timer.isRunning),
                        _buildNavItem(1, Icons.history, "Logs", false),
                        _buildNavItem(2, Icons.dashboard, "Dash", false),
                        _buildNavItem(3, Icons.settings, "Settings", false),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, bool isTimerRunning) {
    final isSelected = _currentIndex == index;
    
    return GestureDetector(
      onTap: () {
        setState(() => _currentIndex = index);
        if (index == 1 || index == 2) {
          context.read<SessionProvider>().loadSessions();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? AppTheme.primary : Colors.grey[400],
              size: 26,
            ),
            if (index == 0 && isTimerRunning)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.greenAccent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.greenAccent, blurRadius: 6),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
