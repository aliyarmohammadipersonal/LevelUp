import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/fasting/fasting_screen.dart';
import '../../features/habits/habits_screen.dart';
import '../../features/nutrition/nutrition_screen.dart';
import '../../features/workout/workout_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _screens = [
    DashboardScreen(),
    FastingScreen(),
    HabitsScreen(),
    WorkoutScreen(),
    NutritionScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDarkTab = _index == 0 || _index == 3;
    const darkAccent = Color(0xFFF4F1E8);
    const darkAccentSoft = Color(0xFF292B30);
    const darkMuted = Color(0xFF858991);
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: isDarkTab ? const Color(0xFF08090B) : Colors.white,
          indicatorColor: isDarkTab ? darkAccentSoft : AppColors.primarySoft,
          iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
                color: isDarkTab
                    ? (states.contains(WidgetState.selected) ? darkAccent : darkMuted)
                    : (states.contains(WidgetState.selected) ? AppColors.primary : const Color(0xFF94A3B8)),
              )),
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
                color: isDarkTab
                    ? (states.contains(WidgetState.selected) ? darkAccent : darkMuted)
                    : (states.contains(WidgetState.selected) ? AppColors.primary : const Color(0xFF94A3B8)),
                fontSize: 10,
                fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.normal,
              )),
        ),
        child: NavigationBar(
          height: 72,
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view_rounded), label: 'خانه'),
            NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer_rounded), label: 'فستینگ'),
            NavigationDestination(icon: Icon(Icons.check_circle_outline_rounded), selectedIcon: Icon(Icons.check_circle_rounded), label: 'عادت‌ها'),
            NavigationDestination(icon: Icon(Icons.fitness_center), selectedIcon: Icon(Icons.fitness_center), label: 'تمرین'),
            NavigationDestination(icon: Icon(Icons.restaurant_outlined), selectedIcon: Icon(Icons.restaurant_rounded), label: 'تغذیه'),
          ],
        ),
      ),
    );
  }
}
