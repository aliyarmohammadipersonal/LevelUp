import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/backup/data_backup_service.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_theme.dart';
import '../fasting/fasting_provider.dart';
import '../nutrition/nutrition_provider.dart';
import '../weight/weight_provider.dart';
import '../workout/workout_provider.dart';
import '../water/water_provider.dart';

class DataBackupScreen extends ConsumerStatefulWidget {
  const DataBackupScreen({super.key});

  @override
  ConsumerState<DataBackupScreen> createState() => _DataBackupScreenState();
}

class _DataBackupScreenState extends ConsumerState<DataBackupScreen> {
  bool _isBusy = false;

  Future<void> _createBackup() async {
    setState(() => _isBusy = true);
    try {
      final service = DataBackupService(ref.read(databaseProvider));
      final contents = await service.createBackup();
      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final file = File(path.join(directory.path, 'levelup-backup-$timestamp.json'));
      await file.writeAsString(contents, flush: true);
      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/json')],
        subject: 'پشتیبان LevelUp',
        text: 'فایل پشتیبان اطلاعات شخصی LevelUp. آن را در جای امن نگه دار.',
      );
    } catch (_) {
      _showMessage('ساخت یا اشتراک‌گذاری فایل پشتیبان انجام نشد.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _restoreBackup() async {
    setState(() => _isBusy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (picked == null || !mounted) return;
      final filePath = picked.files.single.path;
      if (filePath == null) throw const FormatException('مسیر فایل انتخاب‌شده در دسترس نیست.');
      final file = File(filePath);
      final length = await file.length();
      if (length > DataBackupService.maxBackupCharacters) {
        throw const FormatException('فایل انتخاب‌شده بیش از اندازه بزرگ است.');
      }
      final contents = await file.readAsString();
      final service = DataBackupService(ref.read(databaseProvider));
      final summary = service.inspectBackup(contents);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('جایگزینی اطلاعات فعلی؟'),
          content: Text(
            'این پشتیبان شامل ${_faDigits(summary.totalRows.toString())} رکورد است و در تاریخ ${_formatDate(summary.createdAt)} ساخته شده. '
            'با بازیابی، تمام اطلاعات فعلی این دستگاه با اطلاعات فایل جایگزین می‌شود. این کار بازگشت‌پذیر نیست.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('جایگزینی و بازیابی'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;

      await service.restoreBackup(contents);
      ref.invalidate(fastingProvider);
      ref.invalidate(nutritionProvider);
      ref.invalidate(weightTrackerProvider);
      ref.invalidate(workoutProvider);
      ref.invalidate(waterTrackerProvider);
      _showMessage('بازیابی انجام شد؛ اطلاعات برنامه به‌روز شد.');
    } on FormatException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('فایل پشتیبان قابل بازیابی نیست یا دسترسی به آن ممکن نشد.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('پشتیبان‌گیری و بازیابی')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: AppColors.line),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded, color: AppColors.primaryLight),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'اطلاعات سلامت به‌صورت محلی نگهداری می‌شوند. فایل پشتیبان فقط با انتخاب خودت از طریق برگه‌ی اشتراک‌گذاری دستگاه صادر می‌شود؛ آن را در فضای امن ذخیره کن.',
                    style: TextStyle(color: AppColors.muted, height: 1.7, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _BackupActionCard(
            icon: Icons.upload_file_rounded,
            title: 'ساخت فایل پشتیبان',
            description: 'خروجی JSON از پروفایل، وزن، آب، وعده‌ها، فست‌ها، تمرین‌ها و داده‌های قدیمی عادت‌ها.',
            buttonText: 'ساخت و اشتراک‌گذاری',
            onPressed: _isBusy ? null : _createBackup,
          ),
          const SizedBox(height: 12),
          _BackupActionCard(
            icon: Icons.settings_backup_restore_rounded,
            title: 'بازیابی از فایل',
            description: 'یک فایل پشتیبان LevelUp را انتخاب کن. فایل قبل از جایگزینی بررسی و بازیابی در یک تراکنش انجام می‌شود.',
            buttonText: 'انتخاب فایل و بازیابی',
            onPressed: _isBusy ? null : _restoreBackup,
          ),
          if (_isBusy) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}

class _BackupActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback? onPressed;

  const _BackupActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primaryLight),
                const SizedBox(width: 9),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 9),
            Text(description, style: const TextStyle(color: AppColors.muted, height: 1.6, fontSize: 12)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onPressed,
                child: Text(buttonText),
              ),
            ),
          ],
        ),
      );
}

String _formatDate(DateTime date) =>
    '${_faDigits(date.year.toString())}/${_faDigits(date.month.toString().padLeft(2, '0'))}/${_faDigits(date.day.toString().padLeft(2, '0'))}';

String _faDigits(String value) {
  const latin = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = latin.indexOf(character);
    return index < 0 ? character : persian[index];
  }).join();
}
