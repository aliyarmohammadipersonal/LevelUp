import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// اتصال محلی به دیتابیس SQLite (offline-first).
/// داده‌ها روی خود گوشی ذخیره می‌شن و بعداً (در فاز بعد) با Supabase سینک میشن.
LazyDatabase openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'levelup.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
