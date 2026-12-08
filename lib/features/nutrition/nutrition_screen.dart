import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../core/database/app_database.dart' show Meal;
import '../../core/theme/app_theme.dart';
import 'nutrition_provider.dart';
import 'nutrition_history_screen.dart';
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
      appBar: AppBar(
        title: const Text('تغذیه'),
        actions: [
          IconButton(
            tooltip: 'تاریخچه‌ی وعده‌ها',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const NutritionHistoryScreen(),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add-meal-fab',
        backgroundColor: AppColors.primary,
        onPressed: () => _showMealDialog(context, notifier),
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
                    subtitle: Text('${_mealTypeLabel(m.mealType)} • ${m.calories} کالری'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'ویرایش وعده',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _showMealDialog(context, notifier, meal: m),
                        ),
                        IconButton(
                          tooltip: 'حذف وعده',
                          icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                          onPressed: () => notifier.deleteMeal(m.id),
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  Future<void> _showMealDialog(
    BuildContext context,
    NutritionNotifier notifier, {
    Meal? meal,
  }) async {
    final nameCtrl = TextEditingController(text: meal?.name ?? '');
    final calCtrl = TextEditingController(text: meal?.calories.toString() ?? '');
    final proteinCtrl = TextEditingController(text: meal?.proteinG.toString() ?? '');
    final carbsCtrl = TextEditingController(text: meal?.carbsG.toString() ?? '');
    final fatCtrl = TextEditingController(text: meal?.fatG.toString() ?? '');
    var mealType = meal?.mealType ?? 'lunch';
    String? errorMessage;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(meal == null ? 'ثبت وعده غذایی' : 'ویرایش وعده'),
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
                  onChanged: (value) => setDialogState(() => mealType = value ?? 'lunch'),
                ),
                TextField(controller: calCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'کالری')),
                TextField(controller: proteinCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(hintText: 'پروتئین (گرم)')),
                TextField(controller: carbsCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(hintText: 'کربوهیدرات (گرم)')),
                TextField(controller: fatCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(hintText: 'چربی (گرم)')),
                if (errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(errorMessage!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
            FilledButton(
              onPressed: () async {
                final calories = _parseMealInt(calCtrl.text);
                final protein = _parseMealDouble(proteinCtrl.text);
                final carbs = _parseMealDouble(carbsCtrl.text);
                final fat = _parseMealDouble(fatCtrl.text);
                if (nameCtrl.text.trim().isEmpty || calories == null || calories < 0 ||
                    protein == null || carbs == null || fat == null ||
                    !protein.isFinite || !carbs.isFinite || !fat.isFinite ||
                    protein < 0 || carbs < 0 || fat < 0) {
                  setDialogState(() => errorMessage = 'نام و مقدارهای کالری و درشت‌مغذی‌ها را بررسی کن.');
                  return;
                }
                try {
                  if (meal == null) {
                    await notifier.addMeal(
                      name: nameCtrl.text,
                      mealType: mealType,
                      calories: calories,
                      proteinG: protein,
                      carbsG: carbs,
                      fatG: fat,
                    );
                  } else {
                    await notifier.updateMeal(
                      id: meal.id,
                      name: nameCtrl.text,
                      mealType: mealType,
                      calories: calories,
                      proteinG: protein,
                      carbsG: carbs,
                      fatG: fat,
                    );
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } on ArgumentError catch (error) {
                  setDialogState(() => errorMessage = error.message.toString());
                }
              },
              child: Text(meal == null ? 'ثبت' : 'ذخیره'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    calCtrl.dispose();
    proteinCtrl.dispose();
    carbsCtrl.dispose();
    fatCtrl.dispose();
  }
}

String _mealTypeLabel(String type) => switch (type) {
      'breakfast' => 'صبحانه',
      'lunch' => 'ناهار',
      'dinner' => 'شام',
      'snack' => 'میان‌وعده',
      _ => 'وعده',
    };

int? _parseMealInt(String raw) =>
    int.tryParse(_normalizeMealDigits(raw).replaceAll(',', '').trim());

double? _parseMealDouble(String raw) {
  final value = _normalizeMealDigits(raw)
      .replaceAll('٫', '.')
      .replaceAll(',', '.')
      .trim();
  if (value.isEmpty) return 0;
  return double.tryParse(value);
}

String _normalizeMealDigits(String value) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const latin = '0123456789';
  return value.split('').map((character) {
    final persianIndex = persian.indexOf(character);
    if (persianIndex >= 0) return latin[persianIndex];
    final arabicIndex = arabic.indexOf(character);
    if (arabicIndex >= 0) return latin[arabicIndex];
    return character;
  }).join();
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
