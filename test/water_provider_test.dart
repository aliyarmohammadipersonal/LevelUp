import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/features/water/water_provider.dart';

void main() {
  test('water totals are local-day scoped, goal persists, and entries can be removed', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    var now = DateTime(2026, 12, 8, 12);
    await database.into(database.waterLogs).insert(
          WaterLogsCompanion.insert(volumeMl: 400, consumedAt: Value(now)),
        );
    await database.into(database.waterLogs).insert(
          WaterLogsCompanion.insert(
            volumeMl: 900,
            consumedAt: Value(now.subtract(const Duration(days: 1))),
          ),
        );

    final notifier = WaterTrackerNotifier(database, clock: () => now);
    addTearDown(notifier.dispose);
    await notifier.load();
    expect(notifier.state.totalMl, 400);
    expect(notifier.state.goalMl, 2000);
    final history = await notifier.loadHistory(days: 7);
    expect(history, hasLength(7));
    expect(history[5].totalMl, 900);
    expect(history[6].totalMl, 400);
    expect(history.first.totalMl, 0);

    await notifier.saveGoal(2500);
    expect(notifier.state.goalMl, 2500);
    await notifier.addWater(250);
    expect(notifier.state.totalMl, 650);
    final newestId = notifier.state.entries.map((entry) => entry.id).reduce(
          (first, second) => first > second ? first : second,
        );
    await notifier.deleteEntry(newestId);
    expect(notifier.state.totalMl, 400);

    now = DateTime(2026, 12, 9, 8);
    await notifier.load();
    expect(notifier.state.totalMl, 0);
    expect(notifier.state.goalMl, 2500);
  });

  test('water goals and amounts outside accepted ranges are ignored', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final notifier = WaterTrackerNotifier(
      database,
      clock: () => DateTime(2026, 12, 8, 12),
    );
    addTearDown(notifier.dispose);
    await notifier.load();

    await notifier.saveGoal(0);
    await notifier.addWater(5001);
    expect(notifier.state.goalMl, 2000);
    expect(notifier.state.totalMl, 0);
  });
}
