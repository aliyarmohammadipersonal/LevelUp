import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levelup_app/main.dart';

void main() {
  testWidgets('LevelUpApp builds and shows the bottom navigation', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: LevelUpApp()));
    await tester.pump();

    // The four main tabs should be present in the bottom navigation bar.
    expect(find.text('فستینگ'), findsOneWidget);
    expect(find.text('عادت‌ها'), findsOneWidget);
    expect(find.text('تمرین'), findsOneWidget);
    expect(find.text('تغذیه'), findsOneWidget);
  });
}
