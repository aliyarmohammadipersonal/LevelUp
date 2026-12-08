import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/features/nutrition/nutrition_provider.dart';

void main() {
  test('meal update recalculates daily totals and rejects invalid values', () async {
    final database = AppDatabase(NativeDatabase.memory());
    final notifier = NutritionNotifier(database);
    addTearDown(() async {
      notifier.dispose();
      await database.close();
    });

    await notifier.stream.first;

    await notifier.addMeal(
      name: 'ماست و میوه',
      mealType: 'snack',
      calories: 180,
      proteinG: 8,
      carbsG: 22,
      fatG: 5,
    );
    final meal = notifier.state.meals.single;
    expect(notifier.state.totalCalories, 180);

    await notifier.updateMeal(
      id: meal.id,
      name: 'ماست یونانی',
      mealType: 'breakfast',
      calories: 210,
      proteinG: 16,
      carbsG: 18,
      fatG: 6,
    );
    expect(notifier.state.meals.single.name, 'ماست یونانی');
    expect(notifier.state.totalCalories, 210);
    expect(notifier.state.totalProtein, 16);

    await expectLater(
      notifier.addMeal(name: 'غذای نامعتبر', mealType: 'other', calories: -1),
      throwsA(isA<ArgumentError>()),
    );
  });
}
