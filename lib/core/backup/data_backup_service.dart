import 'dart:convert';
import 'package:drift/drift.dart';
import '../database/app_database.dart';

class BackupSummary {
  final DateTime createdAt;
  final Map<String, int> rowCounts;

  const BackupSummary({required this.createdAt, required this.rowCounts});

  int get totalRows => rowCounts.values.fold(0, (sum, count) => sum + count);
}

/// Versioned JSON backup for every local table, including legacy habit data.
class DataBackupService {
  static const formatName = 'levelup-local-backup';
  static const formatVersion = 2;
  static const maxBackupCharacters = 25 * 1024 * 1024;

  final AppDatabase database;

  const DataBackupService(this.database);

  Future<String> createBackup() async {
    return database.transaction(() async {
      final data = <String, Object?>{
      'fastingSessions': (await database.select(database.fastingSessions).get())
          .map((row) => {
                'id': row.id,
                'startTime': row.startTime.toIso8601String(),
                'plannedEndTime': row.plannedEndTime.toIso8601String(),
                'actualEndTime': row.actualEndTime?.toIso8601String(),
                'protocol': row.protocol,
                'isActive': row.isActive,
              })
          .toList(),
      'habits': (await database.select(database.habits).get())
          .map((row) => {
                'id': row.id,
                'title': row.title,
                'icon': row.icon,
                'frequency': row.frequency,
                'targetPerDay': row.targetPerDay,
                'createdAt': row.createdAt.toIso8601String(),
                'archived': row.archived,
              })
          .toList(),
      'habitCompletions': (await database.select(database.habitCompletions).get())
          .map((row) => {
                'id': row.id,
                'habitId': row.habitId,
                'date': row.date.toIso8601String(),
                'count': row.count,
              })
          .toList(),
      'workoutPlans': (await database.select(database.workoutPlans).get())
          .map((row) => {
                'id': row.id,
                'title': row.title,
                'muscleGroups': row.muscleGroups,
                'dayOfWeek': row.dayOfWeek,
              })
          .toList(),
      'exercises': (await database.select(database.exercises).get())
          .map((row) => {
                'id': row.id,
                'workoutPlanId': row.workoutPlanId,
                'name': row.name,
                'sets': row.sets,
                'reps': row.reps,
                'weightKg': row.weightKg,
                'orderIndex': row.orderIndex,
              })
          .toList(),
      'workoutLogs': (await database.select(database.workoutLogs).get())
          .map((row) => {
                'id': row.id,
                'workoutPlanId': row.workoutPlanId,
                'date': row.date.toIso8601String(),
                'completed': row.completed,
                'durationMinutes': row.durationMinutes,
              })
          .toList(),
      'workoutSetLogs': (await database.select(database.workoutSetLogs).get())
          .map((row) => {
                'id': row.id,
                'workoutLogId': row.workoutLogId,
                'exerciseId': row.exerciseId,
                'setNumber': row.setNumber,
                'reps': row.reps,
                'weightKg': row.weightKg,
                'completedAt': row.completedAt.toIso8601String(),
              })
          .toList(),
      'meals': (await database.select(database.meals).get())
          .map((row) => {
                'id': row.id,
                'name': row.name,
                'mealType': row.mealType,
                'date': row.date.toIso8601String(),
                'calories': row.calories,
                'proteinG': row.proteinG,
                'carbsG': row.carbsG,
                'fatG': row.fatG,
              })
          .toList(),
      'userProfiles': (await database.select(database.userProfiles).get())
          .map((row) => {
                'id': row.id,
                'name': row.name,
                'weightKg': row.weightKg,
                'goalWeightKg': row.goalWeightKg,
                'heightCm': row.heightCm,
                'dailyCalorieGoal': row.dailyCalorieGoal,
                'dailyWaterGoalMl': row.dailyWaterGoalMl,
              })
          .toList(),
      'weightLogs': (await database.select(database.weightLogs).get())
          .map((row) => {
                'id': row.id,
                'date': row.date.toIso8601String(),
                'weightKg': row.weightKg,
              })
          .toList(),
      'waterLogs': (await database.select(database.waterLogs).get())
          .map((row) => {
                'id': row.id,
                'volumeMl': row.volumeMl,
                'consumedAt': row.consumedAt.toIso8601String(),
              })
          .toList(),
    };

    return jsonEncode({
      'format': formatName,
      'formatVersion': formatVersion,
      'databaseSchemaVersion': database.schemaVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'data': data,
      });
    });
  }

  BackupSummary inspectBackup(String contents) {
    final parsed = _parseBackup(contents);
    final data = parsed.data;
    _validateReferences(data);
    return BackupSummary(
      createdAt: parsed.createdAt,
      rowCounts: {
        for (final entry in data.entries) entry.key: (entry.value as List).length,
      },
    );
  }

  Future<BackupSummary> restoreBackup(String contents) async {
    final backup = _parseBackup(contents);
    final data = backup.data;
    final fasting = _rows(data, 'fastingSessions').map((row) => FastingSessionsCompanion.insert(
          id: Value(_int(row, 'id')),
          startTime: _date(row, 'startTime'),
          plannedEndTime: _date(row, 'plannedEndTime'),
          actualEndTime: Value(_nullableDate(row, 'actualEndTime')),
          protocol: Value(_string(row, 'protocol')),
          isActive: Value(_bool(row, 'isActive')),
        )).toList();
    final habits = _rows(data, 'habits').map((row) => HabitsCompanion.insert(
          id: Value(_int(row, 'id')),
          title: _string(row, 'title'),
          icon: Value(_string(row, 'icon')),
          frequency: Value(_string(row, 'frequency')),
          targetPerDay: Value(_int(row, 'targetPerDay')),
          createdAt: Value(_date(row, 'createdAt')),
          archived: Value(_bool(row, 'archived')),
        )).toList();
    final habitCompletions = _rows(data, 'habitCompletions')
        .map((row) => HabitCompletionsCompanion.insert(
              id: Value(_int(row, 'id')),
              habitId: _int(row, 'habitId'),
              date: _date(row, 'date'),
              count: Value(_int(row, 'count')),
            ))
        .toList();
    final workoutPlans = _rows(data, 'workoutPlans').map((row) => WorkoutPlansCompanion.insert(
          id: Value(_int(row, 'id')),
          title: _string(row, 'title'),
          muscleGroups: _string(row, 'muscleGroups'),
          dayOfWeek: Value(_nullableString(row, 'dayOfWeek')),
        )).toList();
    final exercises = _rows(data, 'exercises').map((row) => ExercisesCompanion.insert(
          id: Value(_int(row, 'id')),
          workoutPlanId: _int(row, 'workoutPlanId'),
          name: _string(row, 'name'),
          sets: _int(row, 'sets'),
          reps: _int(row, 'reps'),
          weightKg: Value(_double(row, 'weightKg')),
          orderIndex: Value(_int(row, 'orderIndex')),
        )).toList();
    final workoutLogs = _rows(data, 'workoutLogs').map((row) => WorkoutLogsCompanion.insert(
          id: Value(_int(row, 'id')),
          workoutPlanId: _int(row, 'workoutPlanId'),
          date: _date(row, 'date'),
          completed: Value(_bool(row, 'completed')),
          durationMinutes: Value(_nullableInt(row, 'durationMinutes')),
        )).toList();
    final workoutSetLogs = _rows(data, 'workoutSetLogs').map((row) => WorkoutSetLogsCompanion.insert(
          id: Value(_int(row, 'id')),
          workoutLogId: _int(row, 'workoutLogId'),
          exerciseId: _int(row, 'exerciseId'),
          setNumber: _int(row, 'setNumber'),
          reps: _int(row, 'reps'),
          weightKg: _double(row, 'weightKg'),
          completedAt: Value(_date(row, 'completedAt')),
        )).toList();
    final meals = _rows(data, 'meals').map((row) => MealsCompanion.insert(
          id: Value(_int(row, 'id')),
          name: _string(row, 'name'),
          mealType: _string(row, 'mealType'),
          date: _date(row, 'date'),
          calories: _int(row, 'calories'),
          proteinG: Value(_double(row, 'proteinG')),
          carbsG: Value(_double(row, 'carbsG')),
          fatG: Value(_double(row, 'fatG')),
        )).toList();
    final userProfiles = _rows(data, 'userProfiles').map((row) => UserProfilesCompanion.insert(
          id: Value(_int(row, 'id')),
          name: _string(row, 'name'),
          weightKg: Value(_nullableDouble(row, 'weightKg')),
          goalWeightKg: Value(_nullableDouble(row, 'goalWeightKg')),
          heightCm: Value(_nullableDouble(row, 'heightCm')),
          dailyCalorieGoal: Value(_int(row, 'dailyCalorieGoal')),
          dailyWaterGoalMl: Value(_int(row, 'dailyWaterGoalMl')),
        )).toList();
    final weightLogs = _rows(data, 'weightLogs').map((row) => WeightLogsCompanion.insert(
          id: Value(_int(row, 'id')),
          date: _date(row, 'date'),
          weightKg: _double(row, 'weightKg'),
        )).toList();
    final waterLogs = _rows(data, 'waterLogs').map((row) => WaterLogsCompanion.insert(
          id: Value(_int(row, 'id')),
          volumeMl: _int(row, 'volumeMl'),
          consumedAt: Value(_date(row, 'consumedAt')),
        )).toList();

    _validateReferences(data);
    await database.transaction(() async {
      await database.delete(database.workoutSetLogs).go();
      await database.delete(database.habitCompletions).go();
      await database.delete(database.workoutLogs).go();
      await database.delete(database.exercises).go();
      await database.delete(database.workoutPlans).go();
      await database.delete(database.habits).go();
      await database.delete(database.fastingSessions).go();
      await database.delete(database.meals).go();
      await database.delete(database.userProfiles).go();
      await database.delete(database.weightLogs).go();
      await database.delete(database.waterLogs).go();

      for (final row in fasting) {
        await database.into(database.fastingSessions).insert(row);
      }
      for (final row in habits) {
        await database.into(database.habits).insert(row);
      }
      for (final row in workoutPlans) {
        await database.into(database.workoutPlans).insert(row);
      }
      for (final row in userProfiles) {
        await database.into(database.userProfiles).insert(row);
      }
      for (final row in weightLogs) {
        await database.into(database.weightLogs).insert(row);
      }
      for (final row in waterLogs) {
        await database.into(database.waterLogs).insert(row);
      }
      for (final row in meals) {
        await database.into(database.meals).insert(row);
      }
      for (final row in exercises) {
        await database.into(database.exercises).insert(row);
      }
      for (final row in habitCompletions) {
        await database.into(database.habitCompletions).insert(row);
      }
      for (final row in workoutLogs) {
        await database.into(database.workoutLogs).insert(row);
      }
      for (final row in workoutSetLogs) {
        await database.into(database.workoutSetLogs).insert(row);
      }
    });
    return inspectBackup(contents);
  }

  _ParsedBackup _parseBackup(String contents) {
    if (contents.length > maxBackupCharacters) {
      throw const FormatException('فایل پشتیبان بیش از اندازه بزرگ است.');
    }
    final decoded = jsonDecode(contents);
    if (decoded is! Map<String, dynamic> || decoded['format'] != formatName) {
      throw const FormatException('قالب یا نسخه‌ی فایل پشتیبان پشتیبانی نمی‌شود.');
    }
    final version = decoded['formatVersion'];
    if (version != 1 && version != formatVersion) {
      throw const FormatException('قالب یا نسخه‌ی فایل پشتیبان پشتیبانی نمی‌شود.');
    }
    final createdAt = DateTime.tryParse(decoded['createdAt']?.toString() ?? '');
    final rawData = decoded['data'];
    if (createdAt == null || rawData is! Map<String, dynamic>) {
      throw const FormatException('ساختار فایل پشتیبان معتبر نیست.');
    }
    const tableNames = [
      'fastingSessions',
      'habits',
      'habitCompletions',
      'workoutPlans',
      'exercises',
      'workoutLogs',
      'workoutSetLogs',
      'meals',
      'userProfiles',
      'weightLogs',
      'waterLogs',
    ];
    final data = <String, List<Map<String, dynamic>>>{};
    var totalRows = 0;
    for (final tableName in tableNames) {
      final rows = rawData[tableName] ??
          (tableName == 'waterLogs' && version == 1 ? <dynamic>[] : null);
      if (rows is! List || rows.length > 100000) {
        throw FormatException('بخش $tableName در فایل پشتیبان معتبر نیست.');
      }
      final parsedRows = <Map<String, dynamic>>[];
      for (final row in rows) {
        if (row is! Map<String, dynamic>) {
          throw FormatException('یک ردیف در $tableName معتبر نیست.');
        }
        parsedRows.add(row);
      }
      data[tableName] = parsedRows;
      totalRows += rows.length;
    }
    if (totalRows > 200000) {
      throw const FormatException('تعداد رکوردهای فایل پشتیبان بیش از حد مجاز است.');
    }
    _validateRows(data);
    return _ParsedBackup(createdAt: createdAt, data: data);
  }

  void _validateRows(Map<String, List<Map<String, dynamic>>> data) {
    for (final row in _rows(data, 'fastingSessions')) {
      _int(row, 'id');
      _date(row, 'startTime');
      _date(row, 'plannedEndTime');
      _nullableDate(row, 'actualEndTime');
      _string(row, 'protocol');
      _bool(row, 'isActive');
    }
    for (final row in _rows(data, 'habits')) {
      _int(row, 'id');
      _string(row, 'title');
      _string(row, 'icon');
      _string(row, 'frequency');
      _int(row, 'targetPerDay');
      _date(row, 'createdAt');
      _bool(row, 'archived');
    }
    for (final row in _rows(data, 'habitCompletions')) {
      _int(row, 'id');
      _int(row, 'habitId');
      _date(row, 'date');
      _int(row, 'count');
    }
    for (final row in _rows(data, 'workoutPlans')) {
      _int(row, 'id');
      _string(row, 'title');
      _string(row, 'muscleGroups');
      _nullableString(row, 'dayOfWeek');
    }
    for (final row in _rows(data, 'exercises')) {
      _int(row, 'id');
      _int(row, 'workoutPlanId');
      _string(row, 'name');
      _int(row, 'sets');
      _int(row, 'reps');
      _double(row, 'weightKg');
      _int(row, 'orderIndex');
    }
    for (final row in _rows(data, 'workoutLogs')) {
      _int(row, 'id');
      _int(row, 'workoutPlanId');
      _date(row, 'date');
      _bool(row, 'completed');
      _nullableInt(row, 'durationMinutes');
    }
    for (final row in _rows(data, 'workoutSetLogs')) {
      _int(row, 'id');
      _int(row, 'workoutLogId');
      _int(row, 'exerciseId');
      _int(row, 'setNumber');
      _int(row, 'reps');
      _double(row, 'weightKg');
      _date(row, 'completedAt');
    }
    for (final row in _rows(data, 'meals')) {
      _int(row, 'id');
      _string(row, 'name');
      _string(row, 'mealType');
      _date(row, 'date');
      _int(row, 'calories');
      _double(row, 'proteinG');
      _double(row, 'carbsG');
      _double(row, 'fatG');
    }
    for (final row in _rows(data, 'userProfiles')) {
      _int(row, 'id');
      _string(row, 'name');
      _nullableDouble(row, 'weightKg');
      _nullableDouble(row, 'goalWeightKg');
      _nullableDouble(row, 'heightCm');
      _int(row, 'dailyCalorieGoal');
      _int(row, 'dailyWaterGoalMl');
    }
    for (final row in _rows(data, 'weightLogs')) {
      _int(row, 'id');
      _date(row, 'date');
      _double(row, 'weightKg');
    }
    for (final row in _rows(data, 'waterLogs')) {
      _int(row, 'id');
      final volume = _int(row, 'volumeMl');
      if (volume < 1 || volume > 5000) {
        throw const FormatException('حجم ثبت آب در فایل پشتیبان معتبر نیست.');
      }
      _date(row, 'consumedAt');
    }
    for (final tableName in data.keys) {
      _ids(data, tableName);
    }
  }

  void _validateReferences(Map<String, List<Map<String, dynamic>>> data) {
    final habitIds = _ids(data, 'habits');
    final planIds = _ids(data, 'workoutPlans');
    final exerciseIds = _ids(data, 'exercises');
    final workoutLogIds = _ids(data, 'workoutLogs');
    for (final row in _rows(data, 'habitCompletions')) {
      if (!habitIds.contains(_int(row, 'habitId'))) {
        throw const FormatException('در فایل پشتیبان ارجاع عادت نامعتبر است.');
      }
    }
    for (final row in _rows(data, 'exercises')) {
      if (!planIds.contains(_int(row, 'workoutPlanId'))) {
        throw const FormatException('در فایل پشتیبان ارجاع برنامه‌ی تمرین نامعتبر است.');
      }
    }
    for (final row in _rows(data, 'workoutLogs')) {
      if (!planIds.contains(_int(row, 'workoutPlanId'))) {
        throw const FormatException('در فایل پشتیبان ارجاع جلسه‌ی تمرین نامعتبر است.');
      }
    }
    for (final row in _rows(data, 'workoutSetLogs')) {
      if (!workoutLogIds.contains(_int(row, 'workoutLogId')) ||
          !exerciseIds.contains(_int(row, 'exerciseId'))) {
        throw const FormatException('در فایل پشتیبان ارجاع ست نامعتبر است.');
      }
    }
  }

  Set<int> _ids(Map<String, List<Map<String, dynamic>>> data, String key) {
    final ids = _rows(data, key).map((row) => _int(row, 'id')).toList();
    if (ids.toSet().length != ids.length || ids.any((id) => id <= 0)) {
      throw FormatException('شناسه‌های $key تکراری یا نامعتبرند.');
    }
    return ids.toSet();
  }

  List<Map<String, dynamic>> _rows(Map<String, List<Map<String, dynamic>>> data, String key) =>
      data[key] ?? (throw FormatException('بخش $key در فایل پشتیبان وجود ندارد.'));

  int _int(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! num || value.toInt() != value || value.toInt() < 0) {
      throw FormatException('مقدار $key معتبر نیست.');
    }
    return value.toInt();
  }

  int? _nullableInt(Map<String, dynamic> row, String key) =>
      row[key] == null ? null : _int(row, key);

  double _double(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! num || !value.toDouble().isFinite || value.toDouble() < 0) {
      throw FormatException('مقدار $key معتبر نیست.');
    }
    return value.toDouble();
  }

  double? _nullableDouble(Map<String, dynamic> row, String key) =>
      row[key] == null ? null : _double(row, key);

  String _string(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! String) throw FormatException('مقدار $key معتبر نیست.');
    return value;
  }

  String? _nullableString(Map<String, dynamic> row, String key) =>
      row[key] == null ? null : _string(row, key);

  bool _bool(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! bool) throw FormatException('مقدار $key معتبر نیست.');
    return value;
  }

  DateTime _date(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! String) throw FormatException('تاریخ $key معتبر نیست.');
    final date = DateTime.tryParse(value);
    if (date == null) throw FormatException('تاریخ $key معتبر نیست.');
    return date;
  }

  DateTime? _nullableDate(Map<String, dynamic> row, String key) =>
      row[key] == null ? null : _date(row, key);
}

class _ParsedBackup {
  final DateTime createdAt;
  final Map<String, List<Map<String, dynamic>>> data;

  const _ParsedBackup({required this.createdAt, required this.data});
}
