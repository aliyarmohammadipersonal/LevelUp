import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart' show WorkoutSetLog;
import '../../core/theme/app_theme.dart';
import 'workout_provider.dart';

class WorkoutHistoryScreen extends ConsumerWidget {
  const WorkoutHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(workoutProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('تاریخچه‌ی تمرین')),
      body: overview.isLoading
          ? const Center(child: CircularProgressIndicator())
          : overview.history.isEmpty
              ? const _HistoryEmptyState()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                  children: [
                    if (overview.personalRecords.isNotEmpty) ...[
                      _PersonalRecordsPanel(records: overview.personalRecords),
                      const SizedBox(height: 24),
                    ],
                    const Text(
                      'جلسه‌های اخیر',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    for (final entry in overview.history) ...[
                      _HistoryCard(
                        entry: entry,
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => WorkoutHistoryDetailScreen(entry: entry),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
    );
  }
}

class WorkoutHistoryDetailScreen extends StatelessWidget {
  final WorkoutHistoryEntry entry;

  const WorkoutHistoryDetailScreen({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final exerciseById = {for (final exercise in entry.exercises) exercise.id: exercise};
    final setsByExercise = <int, List<WorkoutSetLog>>{};
    for (final set in entry.sets) {
      setsByExercise.putIfAbsent(set.exerciseId, () => []).add(set);
    }
    final exerciseIds = <int>{
      ...entry.exercises.map((exercise) => exercise.id),
      ...entry.sets.map((set) => set.exerciseId),
    };
    final sortedIds = exerciseIds.toList()
      ..sort((a, b) {
        final aOrder = exerciseById[a]?.orderIndex ?? 1 << 30;
        final bOrder = exerciseById[b]?.orderIndex ?? 1 << 30;
        return aOrder.compareTo(bOrder);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('جزئیات جلسه')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.planTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 7),
                Text(_dateTime(entry.log.date), style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 4),
                Text(
                  '${_faDigits(entry.sets.length.toString())} ست ثبت‌شده'
                  '${entry.log.durationMinutes == null ? '' : ' · ${_faDigits(entry.log.durationMinutes.toString())} دقیقه'}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (sortedIds.isEmpty)
            const _NoSetsCard(message: 'برای این جلسه جزئیات حرکتی ثبت نشده است.')
          else
            for (final exerciseId in sortedIds)
              _ExerciseHistoryCard(
                name: exerciseById[exerciseId]?.name ?? 'حرکت حذف‌شده',
                plannedSets: exerciseById[exerciseId]?.sets,
                loggedSets: setsByExercise[exerciseId] ?? const [],
              ),
        ],
      ),
    );
  }
}

class _PersonalRecordsPanel extends StatelessWidget {
  final List<WorkoutPersonalRecord> records;

  const _PersonalRecordsPanel({required this.records});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'بهترین رکوردها',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 11),
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: records.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final record = records[index];
                return Container(
                  width: 190,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(record.exerciseName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 7),
                      Text(
                        record.weightKg == 0
                            ? '${_faDigits(record.reps.toString())} تکرار'
                            : '${_faDigits(record.weightKg.toStringAsFixed(1))} کیلوگرم',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      if (record.weightKg > 0)
                        Text('${_faDigits(record.reps.toString())} تکرار', style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                      const SizedBox(height: 3),
                      Text(_dateTime(record.achievedAt), style: const TextStyle(color: AppColors.muted, fontSize: 10)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      );
}

class _HistoryCard extends StatelessWidget {
  final WorkoutHistoryEntry entry;
  final VoidCallback onTap;

  const _HistoryCard({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final setCount = entry.sets.length;
    final exerciseCount = entry.sets.map((set) => set.exerciseId).toSet().length;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(color: AppColors.selected, shape: BoxShape.circle),
                child: const Icon(Icons.fitness_center_rounded, color: AppColors.primary, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.planTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(_dateTime(entry.log.date), style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                    const SizedBox(height: 3),
                    Text(
                      '${_faDigits(exerciseCount.toString())} حرکت · ${_faDigits(setCount.toString())} ست'
                      '${entry.log.durationMinutes == null ? '' : ' · ${_faDigits(entry.log.durationMinutes.toString())} دقیقه'}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseHistoryCard extends StatelessWidget {
  final String name;
  final int? plannedSets;
  final List<WorkoutSetLog> loggedSets;

  const _ExerciseHistoryCard({
    required this.name,
    required this.plannedSets,
    required this.loggedSets,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (plannedSets != null) ...[
            const SizedBox(height: 3),
            Text('برنامه: ${_faDigits(plannedSets.toString())} ست', style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          ],
          const SizedBox(height: 10),
          if (loggedSets.isEmpty)
            const _NoSetsCard(message: 'برای این حرکت ستی ثبت نشده است.')
          else
            for (final set in loggedSets)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Row(
                  children: [
                    Text('ست ${_faDigits(set.setNumber.toString())}', style: const TextStyle(fontSize: 12)),
                    const Spacer(),
                    Text('${_faDigits(set.reps.toString())} تکرار', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    const SizedBox(width: 12),
                    Text('${_faDigits(set.weightKg.toStringAsFixed(1))} کیلوگرم', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _HistoryEmptyState extends StatelessWidget {
  const _HistoryEmptyState();

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history_rounded, size: 42, color: AppColors.muted),
              SizedBox(height: 12),
              Text('هنوز جلسه‌ی کاملی ثبت نشده است.', textAlign: TextAlign.center),
              SizedBox(height: 6),
              Text('بعد از پایان اولین تمرین، خلاصه و ست‌های اجراشده اینجا می‌آیند.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.6)),
            ],
          ),
        ),
      );
}

class _NoSetsCard extends StatelessWidget {
  final String message;

  const _NoSetsCard({required this.message});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(message, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      );
}

String _dateTime(DateTime date) =>
    '${_faDigits(date.year.toString())}/${_faDigits(date.month.toString().padLeft(2, '0'))}/${_faDigits(date.day.toString().padLeft(2, '0'))} · '
    '${_faDigits(date.hour.toString().padLeft(2, '0'))}:${_faDigits(date.minute.toString().padLeft(2, '0'))}';

String _faDigits(String value) {
  const latin = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = latin.indexOf(character);
    return index < 0 ? character : persian[index];
  }).join();
}
