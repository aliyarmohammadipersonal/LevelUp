import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/features/workout/workout_history_screen.dart';
import 'package:levelup_app/features/workout/workout_provider.dart';

void main() {
  testWidgets('history opens a completed session and shows its actual sets', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    final notifier = WorkoutNotifier(database);
    addTearDown(() async => database.close());

    while (notifier.state.isLoading) {
      await notifier.stream.firstWhere((state) => !state.isLoading);
    }
    final planId = await notifier.createPlan('قدرتی', 'سینه');
    await notifier.addExercise(planId, 'پرس سینه', 2, 8, weightKg: 40);
    final exerciseId = notifier.state.plans.single.exercises.single.id;
    final sessionId = await notifier.startSession(planId);
    await notifier.recordSet(
      sessionId: sessionId,
      exerciseId: exerciseId,
      setNumber: 1,
      reps: 6,
      weightKg: 42.5,
    );
    await notifier.finishSession(sessionId);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [workoutProvider.overrideWith((ref) => notifier)],
        child: const MaterialApp(home: WorkoutHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('قدرتی'), findsOneWidget);
    expect(find.text('بهترین رکوردها'), findsOneWidget);
    expect(find.text('۴۲.۵ کیلوگرم'), findsOneWidget);
    expect(find.textContaining('۱ حرکت · ۱ ست'), findsOneWidget);

    await tester.tap(find.text('قدرتی'));
    await tester.pumpAndSettle();
    expect(find.text('جزئیات جلسه'), findsOneWidget);
    expect(find.text('پرس سینه'), findsOneWidget);
    expect(find.text('۶ تکرار'), findsOneWidget);
    expect(find.text('۴۲.۵ کیلوگرم'), findsOneWidget);
  });
}
