import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../fasting/fasting_screen.dart';
import '../habits/habits_screen.dart';
import '../workout/workout_screen.dart';
import '../nutrition/nutrition_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  final _screens = const [
    FastingScreen(),
    HabitsScreen(),
    WorkoutScreen(),
    NutritionScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.timer_outlined), label: 'فستینگ'),
          BottomNavigationBarItem(icon: Icon(Icons.check_circle_outline), label: 'عادت‌ها'),
          BottomNavigationBarItem(icon: Icon(Icons.fitness_center), label: 'تمرین'),
          BottomNavigationBarItem(icon: Icon(Icons.restaurant_menu), label: 'تغذیه'),
        ],
      ),
    );
  }
}
