import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import 'habits_provider.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsProvider);
    final notifier = ref.read(habitsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('عادت‌ها')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add-habit-fab',
        backgroundColor: AppColors.primary,
        onPressed: () => _showAddHabitDialog(context, notifier),
        child: const Icon(Icons.add),
      ),
      body: habits.isEmpty
          ? const Center(child: Text('هنوز عادتی ثبت نشده. با دکمه + شروع کن!'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: habits.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final h = habits[i];
                return Card(
                  child: ListTile(
                    onTap: () => notifier.toggleToday(h.habit.id),
                    leading: CircleAvatar(
                      backgroundColor: h.doneToday ? AppColors.success : AppColors.primarySoft,
                      child: Icon(
                        h.doneToday ? Icons.check : Icons.circle_outlined,
                        color: h.doneToday ? Colors.white : AppColors.primary,
                      ),
                    ),
                    title: Text(h.habit.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('استریک: ${h.streak} روز'),
                    trailing: h.streak >= 7
                        ? const Icon(Icons.local_fire_department, color: AppColors.warning)
                        : null,
                  ),
                );
              },
            ),
    );
  }

  void _showAddHabitDialog(BuildContext context, HabitsNotifier notifier) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('عادت جدید'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'مثلاً: نوشیدن آب'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                notifier.addHabit(controller.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: const Text('افزودن'),
          ),
        ],
      ),
    );
  }
}
