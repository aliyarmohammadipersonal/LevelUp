import 'package:flutter/material.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: [
        // فستینگ
        _buildPlaceholder('فستینگ'),
        // عادت‌ها
        _buildPlaceholder('عادت‌ها'),
        // تمرین
        _buildPlaceholder('تمرین'),
        // تغذیه
        _buildPlaceholder('تغذیه'),
      ]),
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

  Widget _buildPlaceholder(String label) {
    return Center(
      child: Text(
        label,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
  }
}
