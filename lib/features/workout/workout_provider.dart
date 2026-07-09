import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';

class WorkoutPlanWithExercises {
  final WorkoutPlan plan;
  final List<Exercise> exercises;
  final bool completedToday;

  WorkoutPlanWithExercises({required this.plan, required this.exercises, required this.completedToday});
}

class WorkoutNotifier extends StateNotifier<List<WorkoutPlanWithExercises>> {
  final AppDatabase db;

  WorkoutNotifier(this.db) : super([]) {
    _load();
  }

  Future<void> _load() async {
    final plans = await db.select(db.workoutPlans).get();
    final today = DateTime.now();
    final result = <WorkoutPlanWithExercises>[];

    for (final plan in plans) {
      final exercises = await (db.select(db.exercises)
            ..where((t) => t.workoutPlanId.equals(plan.id))
            ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
          .get();

      final logs = await (db.select(db.workoutLogs)..where((t) => t.workoutPlanId.equals(plan.id))).get();
      final completedToday = logs.any((l) =>
          l.completed &&
          l.date.year == today.year &&
          l.date.month == today.month &&
          l.date.day == today.day);

      result.add(WorkoutPlanWithExercises(plan: plan, exercises: exercises, completedToday: completedToday));
    }
    state = result;
  }

  Future<int> createPlan(String title, String muscleGroups) async {
    final id = await db.into(db.workoutPlans).insert(
          WorkoutPlansCompanion.insert(title: title, muscleGroups: muscleGroups),
        );
    await _load();
    return id;
  }

  Future<void> addExercise(int planId, String name, int sets, int reps, {double weightKg = 0}) async {
    await db.into(db.exercises).insert(
          ExercisesCompanion.insert(
            workoutPlanId: planId,
            name: name,
            sets: sets,
            reps: reps,
            weightKg: Value(weightKg),
          ),
        );
    await _load();
  }

  /// ثبت انجام تمرین امروز برای یک برنامه
  Future<void> markCompletedToday(int planId, {int? durationMinutes}) async {
    await db.into(db.workoutLogs).insert(
          WorkoutLogsCompanion.insert(
            workoutPlanId: planId,
            date: DateTime.now(),
            completed: const Value(true),
            durationMinutes: Value(durationMinutes),
          ),
        );
    await _load();
  }
}

final workoutProvider = StateNotifierProvider<WorkoutNotifier, List<WorkoutPlanWithExercises>>((ref) {
  final db = ref.watch(databaseProvider);
  return WorkoutNotifier(db);
});
