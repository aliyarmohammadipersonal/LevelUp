import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/core/providers/database_provider.dart';
import 'package:levelup_app/features/nutrition/nutrition_history_screen.dart';
import 'package:levelup_app/features/nutrition/nutrition_provider.dart';

void main() {
  testWidgets('meal history shows the selected day and its nutrition totals', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    final notifier = NutritionNotifier(database);
    addTearDown(() async => database.close());
    await notifier.stream.first;
    await notifier.addMeal(
      name: 'املت',
      mealType: 'breakfast',
      calories: 320,
      proteinG: 18,
      carbsG: 20,
      fatG: 17,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) => database),
          nutritionProvider.overrideWith((ref) => notifier),
        ],
        child: const MaterialApp(home: NutritionHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تاریخچه‌ی وعده‌ها'), findsOneWidget);
    expect(find.text('املت'), findsOneWidget);
    expect(find.textContaining('صبحانه · ۳۲۰ کالری'), findsOneWidget);
    expect(find.text('۳۲۰'), findsOneWidget);
  });
}
