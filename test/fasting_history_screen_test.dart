import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/core/providers/database_provider.dart';
import 'package:levelup_app/features/fasting/fasting_history_screen.dart';

void main() {
  testWidgets('fasting history lists completed protocol and actual duration', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(() async => database.close());
    final startedAt = DateTime(2026, 10, 3, 20);
    await database.into(database.fastingSessions).insert(
          FastingSessionsCompanion.insert(
            startTime: startedAt,
            plannedEndTime: startedAt.add(const Duration(hours: 16)),
            actualEndTime: Value(startedAt.add(const Duration(hours: 8))),
            protocol: const Value('16:8'),
            isActive: const Value(false),
          ),
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWith((ref) => database)],
        child: const MaterialApp(home: FastingHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('تاریخچه‌ی فستینگ'), findsOneWidget);
    expect(find.text('۱۶:۸'), findsOneWidget);
    expect(find.text('۸س ۰د'), findsOneWidget);
  });
}
