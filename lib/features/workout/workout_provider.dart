import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';

class WorkoutPlanWithExercises {
  final WorkoutPlan plan;
  final List<Exercise> exercises;
  final bool completedToday;

  const WorkoutPlanWithExercises({required this.plan, required this.exercises, required this.completedToday});
}

class WorkoutOverview {
  final List<WorkoutPlanWithExercises> plans;
  final Set<DateTime> completedDays;
  final int sessionsLast7Days;
  final bool isLoading;

  const WorkoutOverview({
    this.plans = const [],
    this.completedDays = const {},
    this.sessionsLast7Days = 0,
    this.isLoading = true,
  });

  bool completedOn(DateTime date) => completedDays.contains(DateTime(date.year, date.month, date.day));
}

class WorkoutNotifier extends StateNotifier<WorkoutOverview> {
  final AppDatabase db;

  WorkoutNotifier(this.db) : super(const WorkoutOverview()) {
    _load();
  }

  Future<void> _load() async {
    final plans = await db.select(db.workoutPlans).get();
    final logs = await (db.select(db.workoutLogs)..orderBy([(row) => OrderingTerm.desc(row.date)])).get();
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final sevenDaysAgo = todayDate.subtract(const Duration(days: 6));
    final completedDays = <DateTime>{};
    var sessionsLast7Days = 0;

    for (final log in logs.where((item) => item.completed)) {
      final logDate = DateTime(log.date.year, log.date.month, log.date.day);
      if (!logDate.isBefore(sevenDaysAgo) && !logDate.isAfter(todayDate)) {
        completedDays.add(logDate);
        sessionsLast7Days++;
      }
    }

    final result = <WorkoutPlanWithExercises>[];
    for (final plan in plans) {
      final exercises = await (db.select(db.exercises)
            ..where((row) => row.workoutPlanId.equals(plan.id))
            ..orderBy([(row) => OrderingTerm.asc(row.orderIndex)]))
          .get();

      final completedToday = logs.any((log) {
        final logDate = DateTime(log.date.year, log.date.month, log.date.day);
        return log.workoutPlanId == plan.id && log.completed && logDate == todayDate;
      });

      result.add(WorkoutPlanWithExercises(plan: plan, exercises: exercises, completedToday: completedToday));
    }

    state = WorkoutOverview(
      plans: result,
      completedDays: completedDays,
      sessionsLast7Days: sessionsLast7Days,
      isLoading: false,
    );
  }

  Future<int> createPlan(String title, String muscleGroups, {String? dayOfWeek}) async {
    final id = await db.into(db.workoutPlans).insert(
          WorkoutPlansCompanion.insert(
            title: title,
            muscleGroups: muscleGroups,
            dayOfWeek: Value(dayOfWeek),
          ),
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

final workoutProvider = StateNotifierProvider<WorkoutNotifier, WorkoutOverview>((ref) {
  final db = ref.watch(databaseProvider);
  return WorkoutNotifier(db);
});
