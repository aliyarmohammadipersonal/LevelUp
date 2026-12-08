import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../core/theme/app_theme.dart';
import 'fasting_provider.dart';
import 'fasting_history_screen.dart';

class FastingScreen extends ConsumerWidget {
  const FastingScreen({super.key});

  String _formatDuration(Duration d) {
    final h = d.inHours.abs().toString().padLeft(2, '0');
    final m = (d.inMinutes.abs() % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds.abs() % 60).toString().padLeft(2, '0');
    return _faDigits('$h:$m:$s');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fastingState = ref.watch(fastingProvider);
    final notifier = ref.read(fastingProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('فستینگ'),
        actions: [
          IconButton(
            tooltip: 'تاریخچه‌ی فستینگ',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const FastingHistoryScreen(),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (fastingState.isFasting) ...[
              Text(
                _faDigits(fastingState.activeSession!.protocol),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              CircularPercentIndicator(
                radius: 110,
                lineWidth: 14,
                percent: fastingState.progressPercent,
                animation: true,
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      fastingState.remaining.isNegative
                          ? 'فست به پایان رسیده'
                          : _formatDuration(fastingState.remaining),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      fastingState.remaining.isNegative
                          ? 'برای ثبت در تاریخچه، فست را پایان بده.'
                          : 'زمان باقی‌مانده',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
                progressColor: AppColors.primary,
                backgroundColor: AppColors.primarySoft,
                circularStrokeCap: CircularStrokeCap.round,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                  onPressed: notifier.endFast,
                  child: const Text('پایان فست (End Fast)'),
                ),
              ),
            ] else ...[
              const SizedBox(height: 40),
              const Icon(Icons.timer_outlined, size: 90, color: AppColors.primary),
              const SizedBox(height: 16),
              const Text('فست فعالی وجود ندارد', style: TextStyle(fontSize: 16, color: AppColors.muted)),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                children: fastingProtocols.keys
                    .map((p) => ActionChip(
                          label: Text(_faDigits(p)),
                          onPressed: () async {
                            try {
                              await notifier.startFast(p);
                            } on StateError catch (error) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(error.message.toString())),
                                );
                              }
                            } on ArgumentError catch (error) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(error.message.toString())),
                                );
                              }
                            }
                          },
                          backgroundColor: AppColors.primarySoft,
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _faDigits(String value) {
  const latin = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = latin.indexOf(character);
    return index < 0 ? character : persian[index];
  }).join();
}
