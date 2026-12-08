import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../core/theme/app_theme.dart';
import 'nutrition_provider.dart';
import '../weight/weight_provider.dart';

class NutritionScreen extends ConsumerWidget {
  const NutritionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(nutritionProvider);
    final notifier = ref.read(nutritionProvider.notifier);
    final dailyCalorieGoal = ref.watch(weightTrackerProvider.select((state) => state.profile?.dailyCalorieGoal ?? 2000));
    final calPercent = (day.totalCalories / dailyCalorieGoal).clamp(0, 1).toDouble();

    return Scaffold(
      appBar: AppBar(title: const Text('تغذیه')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add-meal-fab',
        backgroundColor: AppColors.primary,
        onPressed: () => _showAddMealDialog(context, notifier),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircularPercentIndicator(
              radius: 100,
              lineWidth: 14,
              percent: calPercent,
              animation: true,
              progressColor: AppColors.primary,
              backgroundColor: AppColors.primarySoft,
              circularStrokeCap: CircularStrokeCap.round,
              center: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${day.totalCalories}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  Text('از $dailyCalorieGoal کالری', style: const TextStyle(color: AppColors.muted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _MacroChip(label: 'پروتئین', value: day.totalProtein, color: AppColors.protein),
              _MacroChip(label: 'کربوهیدرات', value: day.totalCarbs, color: AppColors.carbs),
              _MacroChip(label: 'چربی', value: day.totalFat, color: AppColors.fat),
            ],
          ),
          const SizedBox(height: 24),
          const Text('وعده‌های امروز', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (day.meals.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('هنوز وعده‌ای ثبت نشده.', style: TextStyle(color: AppColors.muted)),
            )
          else
            ...day.meals.map((m) => Card(
                  child: ListTile(
                    title: Text(m.name),
                    subtitle: Text('${m.mealType} • ${m.calories} کالری'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                      onPressed: () => notifier.deleteMeal(m.id),
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  void _showAddMealDialog(BuildContext context, NutritionNotifier notifier) {
    final nameCtrl = TextEditingController();
    final calCtrl = TextEditingController();
    final proteinCtrl = TextEditingController();
    final carbsCtrl = TextEditingController();
    final fatCtrl = TextEditingController();
    String mealType = 'lunch';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ثبت وعده غذایی'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: 'نام غذا')),
              DropdownButtonFormField<String>(
                initialValue: mealType,
                items: const [
                  DropdownMenuItem(value: 'breakfast', child: Text('صبحانه')),
                  DropdownMenuItem(value: 'lunch', child: Text('ناهار')),
                  DropdownMenuItem(value: 'dinner', child: Text('شام')),
                  DropdownMenuItem(value: 'snack', child: Text('میان‌وعده')),
                ],
                onChanged: (v) => mealType = v ?? 'lunch',
              ),
              TextField(controller: calCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'کالری')),
              TextField(controller: proteinCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'پروتئین (گرم)')),
              TextField(controller: carbsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'کربوهیدرات (گرم)')),
              TextField(controller: fatCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'چربی (گرم)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                notifier.addMeal(
                  name: nameCtrl.text.trim(),
                  mealType: mealType,
                  calories: int.tryParse(calCtrl.text) ?? 0,
                  proteinG: double.tryParse(proteinCtrl.text) ?? 0,
                  carbsG: double.tryParse(carbsCtrl.text) ?? 0,
                  fatG: double.tryParse(fatCtrl.text) ?? 0,
                );
              }
              Navigator.pop(ctx);
            },
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _MacroChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(radius: 6, backgroundColor: color),
        const SizedBox(height: 6),
        Text('${value.toStringAsFixed(0)}g', style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ],
    );
  }
}
