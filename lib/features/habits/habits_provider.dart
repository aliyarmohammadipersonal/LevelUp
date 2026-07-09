import 'package:drift/drift.dart' show Value, OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';

class HabitWithStatus {
  final Habit habit;
  final bool doneToday;
  final int streak;

  HabitWithStatus({required this.habit, required this.doneToday, required this.streak});
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class HabitsNotifier extends StateNotifier<List<HabitWithStatus>> {
  final AppDatabase db;

  HabitsNotifier(this.db) : super([]) {
    _load();
  }

  Future<void> _load() async {
    final habits = await db.select(db.habits).get();
    final today = _dateOnly(DateTime.now());
    final result = <HabitWithStatus>[];

    for (final habit in habits) {
      final completions = await (db.select(db.habitCompletions)
            ..where((t) => t.habitId.equals(habit.id))
            ..orderBy([(t) => OrderingTerm.desc(t.date)]))
          .get();

      final doneToday = completions.any((c) => _dateOnly(c.date) == today);

      // محاسبه استریک: تعداد روزهای پشت‌سرهم که انجام شده تا امروز
      int streak = 0;
      var cursor = today;
      final doneDates = completions.map((c) => _dateOnly(c.date)).toSet();
      while (doneDates.contains(cursor)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      }

      result.add(HabitWithStatus(habit: habit, doneToday: doneToday, streak: streak));
    }
    state = result;
  }

  Future<void> addHabit(String title, {String icon = 'star', int targetPerDay = 1}) async {
    await db.into(db.habits).insert(
          HabitsCompanion.insert(
            title: title,
            icon: Value(icon),
            targetPerDay: Value(targetPerDay),
          ),
        );
    await _load();
  }

  /// تیک زدن/برداشتن عادت برای امروز
  Future<void> toggleToday(int habitId) async {
    final today = _dateOnly(DateTime.now());
    final existing = await (db.select(db.habitCompletions)
          ..where((t) => t.habitId.equals(habitId)))
        .get();
    final todayEntry = existing.where((c) => _dateOnly(c.date) == today).toList();

    if (todayEntry.isEmpty) {
      await db.into(db.habitCompletions).insert(
            HabitCompletionsCompanion.insert(habitId: habitId, date: DateTime.now()),
          );
    } else {
      await (db.delete(db.habitCompletions)..where((t) => t.id.equals(todayEntry.first.id))).go();
    }
    await _load();
  }
}

final habitsProvider = StateNotifierProvider<HabitsNotifier, List<HabitWithStatus>>((ref) {
  final db = ref.watch(databaseProvider);
  return HabitsNotifier(db);
});
