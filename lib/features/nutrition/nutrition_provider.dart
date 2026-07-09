import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';

class NutritionDay {
  final List<Meal> meals;
  final int totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;

  NutritionDay({
    required this.meals,
    required this.totalCalories,
    required this.totalProtein,
    required this.totalCarbs,
    required this.totalFat,
  });

  factory NutritionDay.fromMeals(List<Meal> meals) {
    return NutritionDay(
      meals: meals,
      totalCalories: meals.fold(0, (sum, m) => sum + m.calories),
      totalProtein: meals.fold(0.0, (sum, m) => sum + m.proteinG),
      totalCarbs: meals.fold(0.0, (sum, m) => sum + m.carbsG),
      totalFat: meals.fold(0.0, (sum, m) => sum + m.fatG),
    );
  }
}

class NutritionNotifier extends StateNotifier<NutritionDay> {
  final AppDatabase db;

  NutritionNotifier(this.db) : super(NutritionDay.fromMeals([])) {
    _load();
  }

  Future<void> _load() async {
    final today = DateTime.now();
    final all = await db.select(db.meals).get();
    final todayMeals = all
        .where((m) => m.date.year == today.year && m.date.month == today.month && m.date.day == today.day)
        .toList();
    state = NutritionDay.fromMeals(todayMeals);
  }

  Future<void> addMeal({
    required String name,
    required String mealType,
    required int calories,
    double proteinG = 0,
    double carbsG = 0,
    double fatG = 0,
  }) async {
    await db.into(db.meals).insert(
          MealsCompanion.insert(
            name: name,
            mealType: mealType,
            date: DateTime.now(),
            calories: calories,
            proteinG: Value(proteinG),
            carbsG: Value(carbsG),
            fatG: Value(fatG),
          ),
        );
    await _load();
  }

  Future<void> deleteMeal(int id) async {
    await (db.delete(db.meals)..where((t) => t.id.equals(id))).go();
    await _load();
  }
}

final nutritionProvider = StateNotifierProvider<NutritionNotifier, NutritionDay>((ref) {
  final db = ref.watch(databaseProvider);
  return NutritionNotifier(db);
});
