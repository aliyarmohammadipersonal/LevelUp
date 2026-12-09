import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'shared/widgets/app_shell.dart';
import 'shared/widgets/copyright_attribution.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: LevelUpApp()));
}

class LevelUpApp extends StatelessWidget {
  const LevelUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LevelUp',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      // اپ به‌صورت راست‌به‌چپ (فارسی) نمایش داده می‌شود
      locale: const Locale('fa', 'IR'),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            Expanded(child: child!),
            const CopyrightFooter(),
          ],
        ),
      ),
      home: const AppShell(),
    );
  }
}
