import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';

class WeightTrackerState {
  final UserProfile? profile;
  final List<WeightLog> entries;
  final bool isLoading;

  const WeightTrackerState({this.profile, this.entries = const [], this.isLoading = true});

  WeightLog? get latest => entries.isEmpty ? null : entries.first;
}

class WeightTrackerNotifier extends StateNotifier<WeightTrackerState> {
  final AppDatabase db;

  WeightTrackerNotifier(this.db) : super(const WeightTrackerState()) {
    load();
  }

  Future<void> load() async {
    final profiles = await db.select(db.userProfiles).get();
    final entries = await (db.select(db.weightLogs)..orderBy([(row) => OrderingTerm.desc(row.date)])).get();
    state = WeightTrackerState(
      profile: profiles.isEmpty ? null : profiles.first,
      entries: entries,
      isLoading: false,
    );
  }

  Future<void> saveProfile({
    required String name,
    double? heightCm,
    double? goalWeightKg,
    int? dailyCalorieGoal,
  }) async {
    final current = state.profile;
    if (current == null) {
      await db.into(db.userProfiles).insert(
            UserProfilesCompanion.insert(
              name: name.trim().isEmpty ? 'کاربر' : name.trim(),
              heightCm: Value(heightCm),
              goalWeightKg: Value(goalWeightKg),
              dailyCalorieGoal: Value(dailyCalorieGoal ?? 2000),
            ),
          );
    } else {
      await (db.update(db.userProfiles)..where((row) => row.id.equals(current.id))).write(
        UserProfilesCompanion(
          name: Value(name.trim().isEmpty ? current.name : name.trim()),
          heightCm: Value(heightCm),
          goalWeightKg: Value(goalWeightKg),
          dailyCalorieGoal: Value(dailyCalorieGoal ?? current.dailyCalorieGoal),
        ),
      );
    }
    await load();
  }

  Future<void> addWeight(double weightKg) async {
    if (weightKg <= 0) return;
    await db.into(db.weightLogs).insert(
          WeightLogsCompanion.insert(date: DateTime.now(), weightKg: weightKg),
        );

    final current = state.profile;
    if (current == null) {
      await db.into(db.userProfiles).insert(
            UserProfilesCompanion.insert(
              name: 'کاربر',
              weightKg: Value(weightKg),
            ),
          );
    } else {
      await (db.update(db.userProfiles)..where((row) => row.id.equals(current.id))).write(
        UserProfilesCompanion(weightKg: Value(weightKg)),
      );
    }
    await load();
  }

  Future<void> deleteEntry(int id) async {
    await (db.delete(db.weightLogs)..where((row) => row.id.equals(id))).go();
    final remaining = await (db.select(db.weightLogs)..orderBy([(row) => OrderingTerm.desc(row.date)])).get();
    final profile = state.profile;
    if (profile != null) {
      await (db.update(db.userProfiles)..where((row) => row.id.equals(profile.id))).write(
        UserProfilesCompanion(weightKg: Value(remaining.isEmpty ? null : remaining.first.weightKg)),
      );
    }
    await load();
  }
}

final weightTrackerProvider = StateNotifierProvider<WeightTrackerNotifier, WeightTrackerState>((ref) {
  final db = ref.watch(databaseProvider);
  return WeightTrackerNotifier(db);
});
