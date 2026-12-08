import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/features/workout/workout_provider.dart';

Future<void> _waitForLoad(WorkoutNotifier notifier) async {
  if (!notifier.state.isLoading) return;
  await notifier.stream.firstWhere((state) => !state.isLoading);
}

void main() {
  test('workout session saves real sets and finishing updates history', () async {
    final database = AppDatabase(NativeDatabase.memory());
    final notifier = WorkoutNotifier(database);
    addTearDown(() async {
      notifier.dispose();
      await database.close();
    });

    await _waitForLoad(notifier);
    final planId = await notifier.createPlan('بالاتنه', 'سینه و پشت');
    await notifier.addExercise(planId, 'پرس سینه', 3, 10, weightKg: 40);
    final exercise = notifier.state.plans.single.exercises.single;

    final sessionId = await notifier.startSession(planId);
    expect(notifier.state.activeSession?.log.id, sessionId);
    // Resuming the same plan restores the existing open session, not a duplicate.
    expect(await notifier.startSession(planId), sessionId);
    expect(notifier.state.activeSession?.log.id, sessionId);
    await expectLater(
      notifier.recordSet(
        sessionId: sessionId,
        exerciseId: exercise.id,
        setNumber: 4,
        reps: 10,
        weightKg: 40,
      ),
      throwsA(isA<ArgumentError>()),
    );

    await notifier.recordSet(
      sessionId: sessionId,
      exerciseId: exercise.id,
      setNumber: 1,
      reps: 9,
      weightKg: 42.5,
    );
    expect(notifier.state.activeSession!.sets, hasLength(1));
    expect(notifier.state.activeSession!.sets.single.reps, 9);

    // Saving the same planned set again edits it rather than double-counting.
    await notifier.recordSet(
      sessionId: sessionId,
      exerciseId: exercise.id,
      setNumber: 1,
      reps: 10,
      weightKg: 45,
    );
    expect(notifier.state.activeSession!.sets, hasLength(1));
    expect(notifier.state.activeSession!.sets.single.weightKg, 45);

    await notifier.finishSession(sessionId);
    expect(notifier.state.activeSession, isNull);
    expect(notifier.state.sessionsLast7Days, 1);
    expect(notifier.state.completedOn(DateTime.now()), isTrue);
    expect(notifier.state.history, hasLength(1));
    expect(notifier.state.history.single.sets, hasLength(1));
    expect(notifier.state.history.single.sets.single.reps, 10);
    expect(notifier.state.personalRecords, hasLength(1));
    expect(notifier.state.personalRecords.single.weightKg, 45);
  });

  test('only one unfinished workout session can exist at a time', () async {
    final database = AppDatabase(NativeDatabase.memory());
    final notifier = WorkoutNotifier(database);
    addTearDown(() async {
      notifier.dispose();
      await database.close();
    });

    await _waitForLoad(notifier);
    final firstPlan = await notifier.createPlan('روز اول', 'پایین‌تنه');
    final secondPlan = await notifier.createPlan('روز دوم', 'بالاتنه');
    final sessionId = await notifier.startSession(firstPlan);

    await expectLater(
      notifier.startSession(secondPlan),
      throwsA(isA<StateError>()),
    );

    await notifier.discardSession(sessionId);
    expect(notifier.state.activeSession, isNull);
    expect(notifier.state.sessionsLast7Days, 0);
  });
}
