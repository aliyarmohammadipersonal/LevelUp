import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';

class WaterTrackerState {
  final List<WaterLog> entries;
  final int goalMl;
  final bool isLoading;

  const WaterTrackerState({
    this.entries = const [],
    this.goalMl = 2000,
    this.isLoading = true,
  });

  int get totalMl => entries.fold(0, (total, entry) => total + entry.volumeMl);
  double get progress => goalMl <= 0 ? 0 : (totalMl / goalMl).clamp(0, 1).toDouble();
}

class WaterDaySummary {
  final DateTime date;
  final int totalMl;

  const WaterDaySummary({required this.date, required this.totalMl});
}

class WaterTrackerNotifier extends StateNotifier<WaterTrackerState> {
  final AppDatabase db;
  final DateTime Function() clock;

  WaterTrackerNotifier(this.db, {DateTime Function()? clock})
      : clock = clock ?? DateTime.now,
        super(const WaterTrackerState()) {
    load();
  }

  Future<void> load() async {
    final now = clock();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);
    final allEntries = await (db.select(db.waterLogs)
          ..orderBy([(row) => OrderingTerm.desc(row.consumedAt)]))
        .get();
    final entries = allEntries.where((entry) {
      final localTime = entry.consumedAt.toLocal();
      return !localTime.isBefore(start) && localTime.isBefore(end);
    }).toList();
    final profiles = await db.select(db.userProfiles).get();
    state = WaterTrackerState(
      entries: entries,
      goalMl: profiles.isEmpty ? 2000 : profiles.first.dailyWaterGoalMl,
      isLoading: false,
    );
  }

  Future<List<WaterDaySummary>> loadHistory({int days = 7}) async {
    if (days < 1 || days > 90) {
      throw ArgumentError.value(days, 'days', 'Must be between 1 and 90');
    }
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    final allEntries = await (db.select(db.waterLogs)
          ..orderBy([(row) => OrderingTerm.desc(row.consumedAt)]))
        .get();
    final totalsByDay = <String, int>{};
    for (final entry in allEntries) {
      final local = entry.consumedAt.toLocal();
      final key = _dateKey(DateTime(local.year, local.month, local.day));
      totalsByDay.update(key, (total) => total + entry.volumeMl,
          ifAbsent: () => entry.volumeMl);
    }
    return List.generate(days, (index) {
      final date = DateTime(today.year, today.month, today.day - (days - index - 1));
      return WaterDaySummary(
        date: date,
        totalMl: totalsByDay[_dateKey(date)] ?? 0,
      );
    });
  }

  Future<void> addWater(int volumeMl) async {
    if (volumeMl < 1 || volumeMl > 5000) return;
    await db.into(db.waterLogs).insert(
          WaterLogsCompanion.insert(volumeMl: volumeMl, consumedAt: Value(clock())),
        );
    await load();
  }

  Future<void> deleteEntry(int id) async {
    await (db.delete(db.waterLogs)..where((row) => row.id.equals(id))).go();
    await load();
  }

  Future<void> saveGoal(int goalMl) async {
    if (goalMl < 250 || goalMl > 10000) return;
    final profiles = await db.select(db.userProfiles).get();
    if (profiles.isEmpty) {
      await db.into(db.userProfiles).insert(
            UserProfilesCompanion.insert(
              name: 'کاربر',
              dailyWaterGoalMl: Value(goalMl),
            ),
          );
    } else {
      await (db.update(db.userProfiles)..where((row) => row.id.equals(profiles.first.id)))
          .write(UserProfilesCompanion(dailyWaterGoalMl: Value(goalMl)));
    }
    await load();
  }
}

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

final waterTrackerProvider =
    StateNotifierProvider<WaterTrackerNotifier, WaterTrackerState>((ref) {
  return WaterTrackerNotifier(ref.watch(databaseProvider));
});
