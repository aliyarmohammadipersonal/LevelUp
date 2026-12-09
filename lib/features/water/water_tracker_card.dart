import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import 'water_history_screen.dart';
import 'water_provider.dart';

class WaterTrackerCard extends ConsumerWidget {
  const WaterTrackerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final water = ref.watch(waterTrackerProvider);
    final notifier = ref.read(waterTrackerProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.water_drop_outlined, color: AppColors.primaryLight),
              const SizedBox(width: 9),
              const Expanded(
                child: Text('آب امروز', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              IconButton(
                tooltip: 'تنظیم هدف آب',
                onPressed: () => _editGoal(context, water.goalMl, notifier),
                icon: const Icon(Icons.tune_rounded, size: 20),
              ),
              Text(
                '${_faDigits(water.totalMl.toString())} / ${_faDigits(water.goalMl.toString())} میلی‌لیتر',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: water.progress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceRaised,
              color: AppColors.primaryLight,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: water.isLoading ? null : () => notifier.addWater(250),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('۲۵۰ میلی‌لیتر'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: water.isLoading ? null : () => notifier.addWater(500),
                  icon: const Icon(Icons.water_drop_outlined, size: 18),
                  label: const Text('۵۰۰ میلی‌لیتر'),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => const WaterHistoryScreen()),
              ),
              icon: const Icon(Icons.history_rounded, size: 18),
              label: const Text('تاریخچه‌ی ۷ و ۳۰ روزه'),
            ),
          ),
          if (water.entries.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children: water.entries.take(4).map((entry) => InputChip(
                    label: Text(
                      '${_faDigits(entry.volumeMl.toString())} میلی‌لیتر · ${_time(entry.consumedAt)}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    onDeleted: () => notifier.deleteEntry(entry.id),
                    deleteIconColor: AppColors.muted,
                    visualDensity: VisualDensity.compact,
                  )).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _editGoal(
    BuildContext context,
    int currentGoal,
    WaterTrackerNotifier notifier,
  ) async {
    final controller = TextEditingController(text: currentGoal.toString());
    final goal = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('هدف روزانه‌ی آب'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'مقدار هدف',
            suffixText: 'میلی‌لیتر',
            helperText: 'بین ۲۵۰ تا ۱۰٬۰۰۰ میلی‌لیتر',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(_latinDigits(controller.text));
              if (parsed == null || parsed < 250 || parsed > 10000) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('هدف آب باید بین ۲۵۰ تا ۱۰٬۰۰۰ باشد.')),
                );
                return;
              }
              Navigator.pop(dialogContext, parsed);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (goal != null) await notifier.saveGoal(goal);
  }
}

String _time(DateTime date) =>
    '${_faDigits(date.hour.toString().padLeft(2, '0'))}:${_faDigits(date.minute.toString().padLeft(2, '0'))}';

String _faDigits(String value) => value.replaceAllMapped(
      RegExp(r'[0-9]'),
      (match) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)],
    );

String _latinDigits(String value) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = persian.indexOf(character);
    return index < 0 ? character : index.toString();
  }).join();
}
