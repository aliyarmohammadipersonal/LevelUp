import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';

class WorkoutPlanWithExercises {
  final WorkoutPlan plan;
  final List<Exercise> exercises;
  final bool completedToday;

  const WorkoutPlanWithExercises({
    required this.plan,
    required this.exercises,
    required this.completedToday,
  });
}

class WorkoutSessionSnapshot {
  final WorkoutLog log;
  final WorkoutPlan plan;
  final List<Exercise> exercises;
  final List<WorkoutSetLog> sets;

  const WorkoutSessionSnapshot({
    required this.log,
    required this.plan,
    required this.exercises,
    required this.sets,
  });
}

class WorkoutHistoryEntry {
  final WorkoutLog log;
  final String planTitle;
  final List<Exercise> exercises;
  final List<WorkoutSetLog> sets;

  const WorkoutHistoryEntry({
    required this.log,
    required this.planTitle,
    required this.exercises,
    required this.sets,
  });
}

class WorkoutPersonalRecord {
  final int exerciseId;
  final String exerciseName;
  final double weightKg;
  final int reps;
  final DateTime achievedAt;

  const WorkoutPersonalRecord({
    required this.exerciseId,
    required this.exerciseName,
    required this.weightKg,
    required this.reps,
    required this.achievedAt,
  });
}

class WorkoutOverview {
  final List<WorkoutPlanWithExercises> plans;
  final List<WorkoutHistoryEntry> history;
  final List<WorkoutPersonalRecord> personalRecords;
  final Set<DateTime> completedDays;
  final int sessionsLast7Days;
  final WorkoutSessionSnapshot? activeSession;
  final bool isLoading;

  const WorkoutOverview({
    this.plans = const [],
    this.history = const [],
    this.personalRecords = const [],
    this.completedDays = const {},
    this.sessionsLast7Days = 0,
    this.activeSession,
    this.isLoading = true,
  });

  bool completedOn(DateTime date) =>
      completedDays.contains(DateTime(date.year, date.month, date.day));
}

class WorkoutNotifier extends StateNotifier<WorkoutOverview> {
  final AppDatabase db;

  WorkoutNotifier(this.db) : super(const WorkoutOverview()) {
    _load();
  }

  Future<void> _load() async {
    final plans = await db.select(db.workoutPlans).get();
    final logs = await (db.select(db.workoutLogs)
          ..orderBy([(row) => OrderingTerm.desc(row.date)]))
        .get();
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
      result.add(WorkoutPlanWithExercises(
        plan: plan,
        exercises: exercises,
        completedToday: completedToday,
      ));
    }

    final plansById = {for (final plan in plans) plan.id: plan};
    final completedLogs = logs.where((item) => item.completed).take(100).toList();
    final historyPlanIds = completedLogs.map((log) => log.workoutPlanId).toSet().toList();
    final historyLogIds = completedLogs.map((log) => log.id).toList();
    final historyExercises = historyPlanIds.isEmpty
        ? <Exercise>[]
        : await (db.select(db.exercises)
              ..where((row) => row.workoutPlanId.isIn(historyPlanIds))
              ..orderBy([(row) => OrderingTerm.asc(row.orderIndex)]))
            .get();
    final historySets = historyLogIds.isEmpty
        ? <WorkoutSetLog>[]
        : await (db.select(db.workoutSetLogs)
              ..where((row) => row.workoutLogId.isIn(historyLogIds))
              ..orderBy([
                (row) => OrderingTerm.asc(row.workoutLogId),
                (row) => OrderingTerm.asc(row.exerciseId),
                (row) => OrderingTerm.asc(row.setNumber),
              ]))
            .get();
    final exercisesByPlan = <int, List<Exercise>>{};
    for (final exercise in historyExercises) {
      exercisesByPlan.putIfAbsent(exercise.workoutPlanId, () => []).add(exercise);
    }
    final setsByLog = <int, List<WorkoutSetLog>>{};
    for (final set in historySets) {
      setsByLog.putIfAbsent(set.workoutLogId, () => []).add(set);
    }
    final history = completedLogs
        .map((log) => WorkoutHistoryEntry(
              log: log,
              planTitle: plansById[log.workoutPlanId]?.title ?? 'برنامه‌ی تمرینی',
              exercises: exercisesByPlan[log.workoutPlanId] ?? const <Exercise>[],
              sets: setsByLog[log.id] ?? const <WorkoutSetLog>[],
            ))
        .toList();

    WorkoutSessionSnapshot? activeSession;
    final activeLogs = logs.where((log) => !log.completed).toList();
    if (activeLogs.isNotEmpty) {
      final activeLog = activeLogs.first;
      final planMatches = plans.where((plan) => plan.id == activeLog.workoutPlanId);
      if (planMatches.isNotEmpty) {
        final sessionExercises = await (db.select(db.exercises)
              ..where((row) => row.workoutPlanId.equals(activeLog.workoutPlanId))
              ..orderBy([(row) => OrderingTerm.asc(row.orderIndex)]))
            .get();
        final sessionSets = await (db.select(db.workoutSetLogs)
              ..where((row) => row.workoutLogId.equals(activeLog.id))
              ..orderBy([
                (row) => OrderingTerm.asc(row.exerciseId),
                (row) => OrderingTerm.asc(row.setNumber),
              ]))
            .get();
        activeSession = WorkoutSessionSnapshot(
          log: activeLog,
          plan: planMatches.first,
          exercises: sessionExercises,
          sets: sessionSets,
        );
      }
    }

    final allSetLogs = await db.select(db.workoutSetLogs).get();
    final exercisesById = {
      for (final workout in result)
        for (final exercise in workout.exercises) exercise.id: exercise,
    };
    final completedSessionIds =
        logs.where((log) => log.completed).map((log) => log.id).toSet();
    final bestSetByExercise = <int, WorkoutSetLog>{};
    for (final set in allSetLogs.where(
      (set) => completedSessionIds.contains(set.workoutLogId),
    )) {
      final best = bestSetByExercise[set.exerciseId];
      if (best == null ||
          set.weightKg > best.weightKg ||
          (set.weightKg == best.weightKg && set.reps > best.reps)) {
        bestSetByExercise[set.exerciseId] = set;
      }
    }
    final personalRecords = bestSetByExercise.entries
        .where((entry) => exercisesById.containsKey(entry.key))
        .map((entry) => WorkoutPersonalRecord(
              exerciseId: entry.key,
              exerciseName: exercisesById[entry.key]!.name,
              weightKg: entry.value.weightKg,
              reps: entry.value.reps,
              achievedAt: entry.value.completedAt,
            ))
        .toList()
      ..sort((a, b) => a.exerciseName.compareTo(b.exerciseName));

    state = WorkoutOverview(
      plans: result,
      history: history,
      personalRecords: personalRecords,
      completedDays: completedDays,
      sessionsLast7Days: sessionsLast7Days,
      activeSession: activeSession,
      isLoading: false,
    );
  }

  Future<int> createPlan(String title, String muscleGroups,
      {String? dayOfWeek}) async {
    if (title.trim().isEmpty) throw ArgumentError('نام برنامه الزامی است.');
    final id = await db.into(db.workoutPlans).insert(
          WorkoutPlansCompanion.insert(
            title: title.trim(),
            muscleGroups: muscleGroups.trim(),
            dayOfWeek: Value(dayOfWeek),
          ),
        );
    await _load();
    return id;
  }

  Future<void> addExercise(int planId, String name, int sets, int reps,
      {double weightKg = 0}) async {
    if (name.trim().isEmpty || sets < 1 || sets > 100 || reps < 1 ||
        reps > 1000 || !weightKg.isFinite || weightKg < 0 || weightKg > 1500) {
      throw ArgumentError('اطلاعات حرکت معتبر نیست.');
    }
    await db.into(db.exercises).insert(
          ExercisesCompanion.insert(
            workoutPlanId: planId,
            name: name.trim(),
            sets: sets,
            reps: reps,
            weightKg: Value(weightKg),
          ),
        );
    await _load();
  }

  /// Creates one resumable session; an unfinished session is never duplicated.
  Future<int> startSession(int planId) async {
    final existing = await (db.select(db.workoutLogs)
          ..where((row) => row.completed.equals(false))
          ..orderBy([(row) => OrderingTerm.desc(row.date)]))
        .get();
    if (existing.isNotEmpty) {
      if (existing.first.workoutPlanId == planId) {
        await _load();
        return existing.first.id;
      }
      throw StateError('ابتدا جلسه‌ی تمرینی باز را ادامه بده یا لغو کن.');
    }

    final plan = await (db.select(db.workoutPlans)
          ..where((row) => row.id.equals(planId)))
        .getSingleOrNull();
    if (plan == null) throw StateError('برنامه‌ی تمرینی پیدا نشد.');

    final sessionId = await db.into(db.workoutLogs).insert(
          WorkoutLogsCompanion.insert(
            workoutPlanId: planId,
            date: DateTime.now(),
          ),
        );
    await _load();
    return sessionId;
  }

  /// Saves or updates one performed set without changing the planned target.
  Future<void> recordSet({
    required int sessionId,
    required int exerciseId,
    required int setNumber,
    required int reps,
    required double weightKg,
  }) async {
    if (setNumber < 1 || reps < 1 || reps > 1000 ||
        !weightKg.isFinite || weightKg < 0 || weightKg > 1500) {
      throw ArgumentError('تکرار یا وزنه معتبر نیست.');
    }

    final session = await (db.select(db.workoutLogs)
          ..where((row) => row.id.equals(sessionId)))
        .getSingleOrNull();
    if (session == null || session.completed) {
      throw StateError('این جلسه دیگر فعال نیست.');
    }

    final exercise = await (db.select(db.exercises)
          ..where((row) => row.id.equals(exerciseId)))
        .getSingleOrNull();
    if (exercise == null || exercise.workoutPlanId != session.workoutPlanId) {
      throw ArgumentError('این حرکت متعلق به جلسه‌ی انتخاب‌شده نیست.');
    }
    if (setNumber > exercise.sets) {
      throw ArgumentError('شماره‌ی ست از تعداد ست‌های برنامه بیشتر است.');
    }

    final matches = await (db.select(db.workoutSetLogs)
          ..where((row) => row.workoutLogId.equals(sessionId) &
              row.exerciseId.equals(exerciseId) &
              row.setNumber.equals(setNumber)))
        .get();
    if (matches.isEmpty) {
      await db.into(db.workoutSetLogs).insert(
            WorkoutSetLogsCompanion.insert(
              workoutLogId: sessionId,
              exerciseId: exerciseId,
              setNumber: setNumber,
              reps: reps,
              weightKg: weightKg,
            ),
          );
    } else {
      await (db.update(db.workoutSetLogs)
            ..where((row) => row.id.equals(matches.first.id)))
          .write(WorkoutSetLogsCompanion(
        reps: Value(reps),
        weightKg: Value(weightKg),
        completedAt: Value(DateTime.now()),
      ));
    }
    await _load();
  }

  Future<void> finishSession(int sessionId) async {
    final session = await (db.select(db.workoutLogs)
          ..where((row) => row.id.equals(sessionId)))
        .getSingleOrNull();
    if (session == null || session.completed) {
      throw StateError('این جلسه دیگر فعال نیست.');
    }
    final elapsedMinutes = DateTime.now().difference(session.date).inMinutes;
    await (db.update(db.workoutLogs)
          ..where((row) => row.id.equals(sessionId)))
        .write(WorkoutLogsCompanion(
      completed: const Value(true),
      durationMinutes: Value(elapsedMinutes < 1 ? 1 : elapsedMinutes),
    ));
    await _load();
  }

  Future<void> discardSession(int sessionId) async {
    final session = await (db.select(db.workoutLogs)
          ..where((row) => row.id.equals(sessionId)))
        .getSingleOrNull();
    if (session == null || session.completed) {
      throw StateError('این جلسه دیگر فعال نیست.');
    }
    await (db.delete(db.workoutSetLogs)
          ..where((row) => row.workoutLogId.equals(sessionId)))
        .go();
    await (db.delete(db.workoutLogs)
          ..where((row) => row.id.equals(sessionId)))
        .go();
    await _load();
  }
}

final workoutProvider =
    StateNotifierProvider<WorkoutNotifier, WorkoutOverview>((ref) {
  final db = ref.watch(databaseProvider);
  return WorkoutNotifier(db);
});
