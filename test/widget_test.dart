import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:levelup_app/core/database/app_database.dart';
import 'package:levelup_app/core/providers/database_provider.dart';
import 'package:levelup_app/main.dart';

Future<void> _pumpApp(WidgetTester tester) async {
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
}

void main() {
  testWidgets('LevelUp opens on the dashboard with four destinations and weight tracking', (WidgetTester tester) async {
    await _pumpApp(tester);

    expect(find.text('سلام، قهرمان!'), findsOneWidget);
    expect(find.textContaining('علی یارمحمدی'), findsNWidgets(2));
    expect(find.text('برنامه‌های تمرینی'), findsOneWidget);
    expect(find.text('تحرکت در هفته'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(NavigationBar))).brightness,
      Brightness.dark,
    );

    await tester.scrollUntilVisible(
      find.text('نمای کلی امروز'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('نمای کلی امروز'), findsOneWidget);

    final navigation = find.byType(NavigationBar);
    for (final label in ['خانه', 'فستینگ', 'تمرین', 'تغذیه']) {
      expect(find.descendant(of: navigation, matching: find.text(label)), findsOneWidget);
    }
    expect(find.descendant(of: navigation, matching: find.text('عادت‌ها')), findsNothing);
    expect(find.text('عادت‌ها'), findsNothing);

    final weightShortcut = find.text('مدیریت وزن');
    await tester.scrollUntilVisible(
      weightShortcut,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(weightShortcut);
    await tester.pumpAndSettle();
    await tester.tap(weightShortcut);
    await tester.pumpAndSettle();
    expect(find.text('روند وزن'), findsOneWidget);
    expect(find.text('ثبت وزن'), findsOneWidget);
  });

  testWidgets('Workout tab uses the dark workout dashboard', (WidgetTester tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('تمرین'));
    await tester.pumpAndSettle();

    expect(find.text('تمرین‌ها'), findsOneWidget);
    expect(find.text('فعالیت هفتگی'), findsOneWidget);
    expect(find.text('برنامه‌های من'), findsOneWidget);
    expect(find.textContaining('علی یارمحمدی'), findsOneWidget);
  });

  testWidgets('copyright attribution remains visible on pushed pages', (WidgetTester tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('پشتیبان‌گیری و بازیابی'));
    await tester.pumpAndSettle();

    expect(find.text('پشتیبان‌گیری و بازیابی'), findsOneWidget);
    expect(find.textContaining('علی یارمحمدی'), findsOneWidget);
  });
}
