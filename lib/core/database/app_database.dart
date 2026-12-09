import 'package:drift/drift.dart';
import 'connection.dart';

part 'app_database.g.dart'; // با build_runner ساخته می‌شود

// ---------------------------------------------------------------------------
// فستینگ
// ---------------------------------------------------------------------------
class FastingSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get plannedEndTime => dateTime()();
  DateTimeColumn get actualEndTime => dateTime().nullable()();
  TextColumn get protocol => text().withDefault(const Constant('16:8'))(); // 16:8, 18:6, 20:4, ...
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
}

// ---------------------------------------------------------------------------
// عادت‌ها
// ---------------------------------------------------------------------------
class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get icon => text().withDefault(const Constant('star'))();
  TextColumn get frequency => text().withDefault(const Constant('daily'))(); // daily, weekly, custom
  IntColumn get targetPerDay => integer().withDefault(const Constant(1))(); // مثلا ۸ لیوان آب
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

class HabitCompletions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId => integer().references(Habits, #id)();
  DateTimeColumn get date => dateTime()(); // روزی که انجام شده
  IntColumn get count => integer().withDefault(const Constant(1))(); // برای عادت‌های چندباره مثل آب
}

// ---------------------------------------------------------------------------
// تمرین ورزشی
// ---------------------------------------------------------------------------
class WorkoutPlans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()(); // Push Day, Pull Day, Leg Day, Full Body
  TextColumn get muscleGroups => text()(); // "Chest,Shoulders,Triceps"
  TextColumn get dayOfWeek => text().nullable()(); // اختیاری: تخصیص به روز هفته
}

class Exercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutPlanId => integer().references(WorkoutPlans, #id)();
  TextColumn get name => text()();
  IntColumn get sets => integer()();
  IntColumn get reps => integer()();
  RealColumn get weightKg => real().withDefault(const Constant(0))();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
}

class WorkoutLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutPlanId => integer().references(WorkoutPlans, #id)();
  DateTimeColumn get date => dateTime()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  IntColumn get durationMinutes => integer().nullable()();
}

/// Actual sets performed during a workout session (separate from plan targets).
class WorkoutSetLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutLogId => integer().references(WorkoutLogs, #id)();
  IntColumn get exerciseId => integer().references(Exercises, #id)();
  IntColumn get setNumber => integer()();
  IntColumn get reps => integer()();
  RealColumn get weightKg => real()();
  DateTimeColumn get completedAt => dateTime().withDefault(currentDateAndTime)();
}

// ---------------------------------------------------------------------------
// تغذیه
// ---------------------------------------------------------------------------
class Meals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()(); // مثلا "Grilled Chicken Bowl"
  TextColumn get mealType => text()(); // breakfast, lunch, dinner, snack
  DateTimeColumn get date => dateTime()();
  IntColumn get calories => integer()();
  RealColumn get proteinG => real().withDefault(const Constant(0))();
  RealColumn get carbsG => real().withDefault(const Constant(0))();
  RealColumn get fatG => real().withDefault(const Constant(0))();
}

// ---------------------------------------------------------------------------
// پروفایل کاربر و اهداف
// ---------------------------------------------------------------------------
class UserProfiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  RealColumn get weightKg => real().nullable()();
  RealColumn get goalWeightKg => real().nullable()();
  RealColumn get heightCm => real().nullable()();
  IntColumn get dailyCalorieGoal => integer().withDefault(const Constant(2000))();
  IntColumn get dailyWaterGoalMl => integer().withDefault(const Constant(2000))();
}

class WeightLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  RealColumn get weightKg => real()();
}

class WaterLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get volumeMl => integer()();
  DateTimeColumn get consumedAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [
  FastingSessions,
  Habits,
  HabitCompletions,
  WorkoutPlans,
  Exercises,
  WorkoutLogs,
  WorkoutSetLogs,
  Meals,
  UserProfiles,
  WeightLogs,
  WaterLogs,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) await m.createTable(workoutSetLogs);
          if (from < 3) await m.createTable(waterLogs);
        },
      );
}
