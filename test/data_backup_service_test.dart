import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/backup/data_backup_service.dart';
import 'package:levelup_app/core/database/app_database.dart';

void main() {
  test('JSON backup restores every local data domain and preserves IDs', () async {
    final source = AppDatabase(NativeDatabase.memory());
    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await source.close();
      await target.close();
    });

    final now = DateTime(2026, 12, 8, 12);
    final fastingId = await source.into(source.fastingSessions).insert(
          FastingSessionsCompanion.insert(
            startTime: now.subtract(const Duration(hours: 8)),
            plannedEndTime: now.add(const Duration(hours: 8)),
            actualEndTime: Value(now),
            protocol: const Value('16:8'),
            isActive: const Value(false),
          ),
        );
    final habitId = await source.into(source.habits).insert(
          HabitsCompanion.insert(title: 'legacy habit', archived: const Value(true)),
        );
    await source.into(source.habitCompletions).insert(
          HabitCompletionsCompanion.insert(habitId: habitId, date: now, count: const Value(2)),
        );
    final planId = await source.into(source.workoutPlans).insert(
          WorkoutPlansCompanion.insert(title: 'قدرتی', muscleGroups: 'سینه'),
        );
    final exerciseId = await source.into(source.exercises).insert(
          ExercisesCompanion.insert(workoutPlanId: planId, name: 'پرس', sets: 2, reps: 8),
        );
    final workoutLogId = await source.into(source.workoutLogs).insert(
          WorkoutLogsCompanion.insert(
            workoutPlanId: planId,
            date: now,
            completed: const Value(true),
            durationMinutes: const Value(45),
          ),
        );
    await source.into(source.workoutSetLogs).insert(
          WorkoutSetLogsCompanion.insert(
            workoutLogId: workoutLogId,
            exerciseId: exerciseId,
            setNumber: 1,
            reps: 8,
            weightKg: 42.5,
            completedAt: Value(now),
          ),
        );
    await source.into(source.meals).insert(
          MealsCompanion.insert(name: 'ناهار', mealType: 'lunch', date: now, calories: 500),
        );
    await source.into(source.userProfiles).insert(
          UserProfilesCompanion.insert(name: 'کاربر', weightKg: const Value(70)),
        );
    await source.into(source.weightLogs).insert(WeightLogsCompanion.insert(date: now, weightKg: 70));
    await source.into(source.waterLogs).insert(
          WaterLogsCompanion.insert(volumeMl: 500, consumedAt: Value(now)),
        );

    await target.into(target.meals).insert(
          MealsCompanion.insert(name: 'داده‌ی قبلی', mealType: 'snack', date: now, calories: 1),
        );
    final service = DataBackupService(source);
    final contents = await service.createBackup();
    final summary = service.inspectBackup(contents);
    expect(summary.totalRows, 11);
    expect(summary.rowCounts['habitCompletions'], 1);

    final restored = await DataBackupService(target).restoreBackup(contents);
    expect(restored.totalRows, 11);
    expect((await target.select(target.fastingSessions).get()).single.id, fastingId);
    expect((await target.select(target.habits).get()).single.title, 'legacy habit');
    expect((await target.select(target.workoutPlans).get()).single.id, planId);
    expect((await target.select(target.exercises).get()).single.id, exerciseId);
    expect((await target.select(target.workoutLogs).get()).single.id, workoutLogId);
    expect((await target.select(target.workoutSetLogs).get()).single.weightKg, 42.5);
    expect((await target.select(target.meals).get()).single.name, 'ناهار');
    expect((await target.select(target.userProfiles).get()).single.weightKg, 70);
    expect((await target.select(target.weightLogs).get()).single.weightKg, 70);
    expect((await target.select(target.waterLogs).get()).single.volumeMl, 500);
  });

  test('invalid references are rejected before replacing existing data', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final now = DateTime.now();
    final habitId = await database.into(database.habits).insert(
          HabitsCompanion.insert(title: 'keep me'),
        );
    await database.into(database.habitCompletions).insert(
          HabitCompletionsCompanion.insert(habitId: habitId, date: now),
        );

    final broken = <String, dynamic>{
      'format': DataBackupService.formatName,
      'formatVersion': DataBackupService.formatVersion,
      'createdAt': now.toIso8601String(),
      'data': {
        'fastingSessions': [],
        'habits': [],
        'habitCompletions': [
          {'id': 1, 'habitId': 999, 'date': now.toIso8601String(), 'count': 1}
        ],
        'workoutPlans': [],
        'exercises': [],
        'workoutLogs': [],
        'workoutSetLogs': [],
        'meals': [],
        'userProfiles': [],
        'weightLogs': [],
        'waterLogs': [],
      },
    };

    await expectLater(
      DataBackupService(database).restoreBackup(jsonEncode(broken)),
      throwsA(isA<FormatException>()),
    );
    expect((await database.select(database.habits).get()).single.title, 'keep me');
  });
}
