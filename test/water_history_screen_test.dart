import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/core/providers/database_provider.dart';
import 'package:levelup_app/features/water/water_history_screen.dart';

void main() {
  testWidgets('water history shows daily summaries and supports 30-day view', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await database.into(database.waterLogs).insert(
          WaterLogsCompanion.insert(volumeMl: 500, consumedAt: Value(DateTime.now())),
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWith((ref) => database)],
        child: const MaterialApp(home: WaterHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تاریخچه‌ی آب'), findsOneWidget);
    expect(find.text('جمع‌بندی این بازه'), findsOneWidget);
    expect(find.text('میانگین روزانه'), findsOneWidget);
    expect(find.text('روزهای رسیدن به هدف'), findsOneWidget);

    await tester.tap(find.text('۳۰ روز'));
    await tester.pumpAndSettle();
    expect(find.text('جمع‌بندی این بازه'), findsOneWidget);
    expect(find.text('۰ از ۳۰'), findsOneWidget);
  });
}
