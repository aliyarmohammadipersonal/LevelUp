import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/features/fasting/fasting_provider.dart';

void main() {
  test('fasting records ended sessions and prevents duplicate active sessions', () async {
    final database = AppDatabase(NativeDatabase.memory());
    final notifier = FastingNotifier(database);
    addTearDown(() async {
      notifier.dispose();
      await database.close();
    });

    await notifier.startFast('14:10');
    expect(notifier.state.isFasting, isTrue);
    expect(notifier.state.activeSession?.protocol, '14:10');

    await expectLater(notifier.startFast('16:8'), throwsA(isA<StateError>()));
    final activeSessions = await (database.select(database.fastingSessions)
          ..where((session) => session.isActive.equals(true)))
        .get();
    expect(activeSessions, hasLength(1));

    await notifier.endFast();
    expect(notifier.state.isFasting, isFalse);
    final savedSessions = await database.select(database.fastingSessions).get();
    expect(savedSessions, hasLength(1));
    expect(savedSessions.single.isActive, isFalse);
    expect(savedSessions.single.actualEndTime, isNotNull);

    await expectLater(notifier.startFast('invalid'), throwsA(isA<ArgumentError>()));
  });
}
