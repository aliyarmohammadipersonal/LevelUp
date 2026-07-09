import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import 'workout_provider.dart';

class WorkoutScreen extends ConsumerWidget {
  const WorkoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(workoutProvider);
    final notifier = ref.read(workoutProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('برنامه تمرینی')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => _showAddPlanDialog(context, notifier),
        child: const Icon(Icons.add),
      ),
      body: plans.isEmpty
          ? const Center(child: Text('هنوز برنامه‌ای ثبت نشده. با دکمه + شروع کن!'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: plans.length,
              itemBuilder: (context, i) {
                final p = plans[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    leading: Icon(
                      Icons.fitness_center,
                      color: p.completedToday ? AppColors.success : AppColors.primary,
                    ),
                    title: Text(p.plan.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${p.plan.muscleGroups} • ${p.exercises.length} حرکت'),
                    children: [
                      ...p.exercises.map((e) => ListTile(
                            dense: true,
                            title: Text(e.name),
                            trailing: Text('${e.sets} ست × ${e.reps} تکرار'),
                          )),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: p.completedToday
                                ? null
                                : () => notifier.markCompletedToday(p.plan.id),
                            child: Text(p.completedToday ? 'امروز انجام شد ✓' : 'شروع تمرین'),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _showAddPlanDialog(BuildContext context, WorkoutNotifier notifier) {
    final titleCtrl = TextEditingController();
    final muscleCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('برنامه تمرینی جدید'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(hintText: 'مثلاً: Push Day')),
            TextField(controller: muscleCtrl, decoration: const InputDecoration(hintText: 'عضلات هدف: Chest, Shoulders')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) {
                notifier.createPlan(titleCtrl.text.trim(), muscleCtrl.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: const Text('ایجاد'),
          ),
        ],
      ),
    );
  }
}
