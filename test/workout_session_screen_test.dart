import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/features/workout/workout_provider.dart';
import 'package:levelup_app/features/workout/workout_session_screen.dart';

void main() {
  testWidgets('session screen logs performed reps and weight independently', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    final notifier = WorkoutNotifier(database);
    addTearDown(() async {
      await database.close();
    });

    while (notifier.state.isLoading) {
      await notifier.stream.firstWhere((state) => !state.isLoading);
    }
    final planId = await notifier.createPlan('برنامه‌ی قدرتی', 'سینه');
    await notifier.addExercise(planId, 'پرس سینه', 2, 8, weightKg: 50);
    final exerciseId = notifier.state.plans.single.exercises.single.id;
    final sessionId = await notifier.startSession(planId);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [workoutProvider.overrideWith((ref) => notifier)],
        child: MaterialApp(
          home: WorkoutSessionScreen(sessionId: sessionId),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('پرس سینه'), findsOneWidget);
    expect(find.text('برنامه: ۲ ست × ۸ تکرار · ۵۰.۰ کیلوگرم'), findsOneWidget);

    final repsField = tester.widgetList<TextField>(find.byType(TextField)).first;
    repsField.controller!.text = '۷';
    final weightField =
        tester.widgetList<TextField>(find.byType(TextField)).elementAt(1);
    weightField.controller!.text = '۵۲٫۵';

    await tester.tap(find.byTooltip('ثبت ست').first);
    await tester.pumpAndSettle();

    expect(notifier.state.activeSession!.sets, hasLength(1));
    expect(notifier.state.activeSession!.sets.single.exerciseId, exerciseId);
    expect(notifier.state.activeSession!.sets.single.reps, 7);
    expect(notifier.state.activeSession!.sets.single.weightKg, 52.5);
    expect(notifier.state.plans.single.exercises.single.reps, 8);
    expect(notifier.state.plans.single.exercises.single.weightKg, 50);

    await tester.tap(find.text('استراحت ۹۰ ثانیه').first);
    await tester.pump();
    expect(find.text('استراحت بین ست‌ها'), findsOneWidget);
    expect(find.text('۰۱:۳۰'), findsOneWidget);
    await tester.tap(find.text('بستن'));
    await tester.pump();
  });
}
