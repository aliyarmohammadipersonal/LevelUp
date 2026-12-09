import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup_app/core/backup/data_backup_service.dart';
import 'package:levelup_app/core/database/app_database.dart';

void main() {
  test('version 1 backups without water logs remain restorable', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = DataBackupService(database);
    final legacy = jsonDecode(await service.createBackup()) as Map<String, dynamic>;
    legacy['formatVersion'] = 1;
    (legacy['data'] as Map<String, dynamic>).remove('waterLogs');

    final summary = await service.restoreBackup(jsonEncode(legacy));
    expect(summary.totalRows, 0);
    expect(summary.rowCounts['waterLogs'], 0);
    expect(await database.select(database.waterLogs).get(), isEmpty);
  });
}
