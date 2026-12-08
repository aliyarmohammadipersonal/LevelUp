import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/core/providers/database_provider.dart';
import 'package:levelup_app/main.dart';

void main() {
  testWidgets('LevelUp opens on the dashboard with all five destinations', (WidgetTester tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) {
            ref.onDispose(database.close);
            return database;
          }),
        ],
        child: const LevelUpApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('سلام، قهرمان!'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    final navigation = find.byType(NavigationBar);
    for (final label in ['خانه', 'فستینگ', 'عادت‌ها', 'تمرین', 'تغذیه']) {
      expect(find.descendant(of: navigation, matching: find.text(label)), findsOneWidget);
    }

    await tester.tap(find.text('تمرین'));
    await tester.pumpAndSettle();
    expect(find.text('تمرین‌ها'), findsOneWidget);
    expect(find.text('فعالیت هفتگی'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.grid_view_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مدیریت وزن'));
    await tester.pumpAndSettle();
    expect(find.text('روند وزن'), findsOneWidget);
    expect(find.text('ثبت وزن'), findsOneWidget);
  });
}
