import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../weight/weight_provider.dart';
import '../weight/weight_screen.dart';
import 'workout_provider.dart';
import 'workout_history_screen.dart';
import 'workout_session_screen.dart';

const _workoutBackground = AppColors.background;
const _workoutCard = AppColors.surface;
const _workoutCardAlt = AppColors.surfaceRaised;
const _workoutMuted = AppColors.muted;
const _workoutLine = AppColors.line;

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  bool _sortByName = false;

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(workoutProvider);
    final weight = ref.watch(weightTrackerProvider);
    final notifier = ref.read(workoutProvider.notifier);
    final plans = [...overview.plans];
    if (_sortByName) {
      plans.sort((a, b) => a.plan.title.toLowerCase().compareTo(b.plan.title.toLowerCase()));
    }
    final currentWeight = overviewWeight(weight);

    return Scaffold(
      backgroundColor: _workoutBackground,
      appBar: AppBar(
        backgroundColor: _workoutBackground,
        foregroundColor: AppColors.primary,
        elevation: 0,
        titleSpacing: 22,
        title: const Text('تمرین‌ها', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.5)),
        actions: [
          IconButton(
            tooltip: 'تاریخچه‌ی تمرین',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const WorkoutHistoryScreen(),
              ),
            ),
          ),
          PopupMenuButton<bool>(
            tooltip: 'مرتب‌سازی برنامه‌ها',
            color: _workoutCard,
            icon: const _RoundActionIcon(icon: Icons.tune_rounded),
            onSelected: (value) => setState(() => _sortByName = value),
            itemBuilder: (context) => [
              PopupMenuItem(value: false, child: Text('ترتیب پیش‌فرض', style: TextStyle(color: _sortByName ? AppColors.muted : AppColors.primary))),
              PopupMenuItem(value: true, child: Text('مرتب‌سازی بر اساس نام', style: TextStyle(color: _sortByName ? AppColors.primary : AppColors.muted))),
            ],
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: _RoundActionIconButton(icon: Icons.add_rounded, tooltip: 'برنامه‌ی جدید', onPressed: () => _showAddPlanDialog(context, notifier)),
          ),
        ],
      ),
      body: overview.isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
              children: [
                Row(
                  children: [
                    Expanded(child: _PlanCountCard(count: plans.length)),
                    const SizedBox(width: 12),
                    Expanded(child: _BodyWeightCard(weightKg: currentWeight, measuredAt: weight.latest?.date, onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WeightScreen())))),
                  ],
                ),
                const SizedBox(height: 16),
                _ActivityWeekCard(
                  completedDays: overview.completedDays,
                  sessionsLast7Days: overview.sessionsLast7Days,
                ),
                const SizedBox(height: 14),
                _WeeklySummaryCard(sessions: overview.sessionsLast7Days),
                if (overview.activeSession != null) ...[
                  const SizedBox(height: 14),
                  _ActiveWorkoutBanner(
                    session: overview.activeSession!,
                    onResume: () => _openSession(
                      context,
                      notifier,
                      overview.activeSession!.log.workoutPlanId,
                    ),
                  ),
                ],
                const SizedBox(height: 25),
                Row(
                  children: [
                    const Expanded(child: Text('برنامه‌های من', style: TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.w800))),
                    Text('${_faDigits(plans.length.toString())} برنامه', style: const TextStyle(color: _workoutMuted, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 12),
                if (plans.isEmpty)
                  _EmptyWorkoutCard(onAdd: () => _showAddPlanDialog(context, notifier))
                else
                  ...plans.asMap().entries.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: _WorkoutPlanCard(
                          index: entry.key + 1,
                          workout: entry.value,
                          onStartSession: () => _openSession(context, notifier, entry.value.plan.id),
                          isActiveSession: overview.activeSession?.log.workoutPlanId == entry.value.plan.id,
                          hasActiveSession: overview.activeSession != null,
                          onAddExercise: () => _showAddExerciseDialog(context, notifier, entry.value.plan.id),
                        ),
                      )),
              ],
            ),
    );
  }

  double? overviewWeight(WeightTrackerState state) => state.latest?.weightKg ?? state.profile?.weightKg;

  Future<void> _openSession(
    BuildContext context,
    WorkoutNotifier notifier,
    int planId,
  ) async {
    try {
      final sessionId = await notifier.startSession(planId);
      if (!context.mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => WorkoutSessionScreen(sessionId: sessionId),
        ),
      );
    } on StateError catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
    }
  }

  Future<void> _showAddPlanDialog(BuildContext context, WorkoutNotifier notifier) async {
    final titleController = TextEditingController();
    final muscleController = TextEditingController();
    String selectedDay = '';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: _workoutCard,
          title: const Text('برنامه‌ی تمرینی جدید', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DarkTextField(controller: titleController, label: 'نام برنامه', hint: 'مثلاً: بالاتنه'),
                const SizedBox(height: 12),
                _DarkTextField(controller: muscleController, label: 'عضلات هدف', hint: 'مثلاً: سینه، پشت بازو'),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedDay,
                  dropdownColor: _workoutCard,
                  style: const TextStyle(color: AppColors.primary),
                  decoration: _darkInputDecoration('روز تمرین'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('بدون روز ثابت')),
                    DropdownMenuItem(value: 'شنبه', child: Text('شنبه')),
                    DropdownMenuItem(value: 'یکشنبه', child: Text('یکشنبه')),
                    DropdownMenuItem(value: 'دوشنبه', child: Text('دوشنبه')),
                    DropdownMenuItem(value: 'سه‌شنبه', child: Text('سه‌شنبه')),
                    DropdownMenuItem(value: 'چهارشنبه', child: Text('چهارشنبه')),
                    DropdownMenuItem(value: 'پنجشنبه', child: Text('پنجشنبه')),
                    DropdownMenuItem(value: 'جمعه', child: Text('جمعه')),
                  ],
                  onChanged: (value) => setDialogState(() => selectedDay = value ?? ''),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف', style: TextStyle(color: _workoutMuted))),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: _workoutBackground),
              onPressed: () {
                if (titleController.text.trim().isEmpty) return;
                notifier.createPlan(titleController.text.trim(), muscleController.text.trim(), dayOfWeek: selectedDay.isEmpty ? null : selectedDay);
                Navigator.pop(dialogContext);
              },
              child: const Text('ساخت برنامه'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    muscleController.dispose();
  }

  Future<void> _showAddExerciseDialog(BuildContext context, WorkoutNotifier notifier, int planId) async {
    final nameController = TextEditingController();
    final setsController = TextEditingController(text: '3');
    final repsController = TextEditingController(text: '10');
    final weightController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _workoutCard,
        title: const Text('افزودن حرکت', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _DarkTextField(controller: nameController, label: 'نام حرکت', hint: 'مثلاً: پرس سینه'),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _DarkTextField(controller: setsController, label: 'ست', hint: '۳', keyboardType: TextInputType.number)),
              const SizedBox(width: 10),
              Expanded(child: _DarkTextField(controller: repsController, label: 'تکرار', hint: '۱۰', keyboardType: TextInputType.number)),
            ]),
            const SizedBox(height: 10),
            _DarkTextField(controller: weightController, label: 'وزنه‌ی پیشنهادی (اختیاری)', hint: 'کیلوگرم', keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف', style: TextStyle(color: _workoutMuted))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: _workoutBackground),
            onPressed: () {
              final sets = _parseWorkoutNumber(setsController.text)?.toInt();
              final reps = _parseWorkoutNumber(repsController.text)?.toInt();
              final weight = weightController.text.trim().isEmpty ? 0.0 : _parseWorkoutNumber(weightController.text);
              if (nameController.text.trim().isEmpty ||
                  sets == null || sets < 1 || sets > 100 ||
                  reps == null || reps < 1 || reps > 1000 ||
                  weight == null || !weight.isFinite || weight < 0 || weight > 1500) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نام حرکت و مقادیر ست، تکرار و وزنه را بررسی کن.')));
                return;
              }
              notifier.addExercise(planId, nameController.text.trim(), sets, reps, weightKg: weight);
              Navigator.pop(dialogContext);
            },
            child: const Text('افزودن حرکت'),
          ),
        ],
      ),
    );
    nameController.dispose();
    setsController.dispose();
    repsController.dispose();
    weightController.dispose();
  }
}

class _RoundActionIcon extends StatelessWidget {
  final IconData icon;
  const _RoundActionIcon({required this.icon});

  @override
  Widget build(BuildContext context) => Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(color: _workoutCard, shape: BoxShape.circle),
        child: Icon(icon, color: AppColors.primaryLight, size: 21),
      );
}

class _RoundActionIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  const _RoundActionIconButton({required this.icon, required this.tooltip, required this.onPressed});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(backgroundColor: _workoutCard, foregroundColor: AppColors.primary, fixedSize: const Size(42, 42)),
        icon: Icon(icon, size: 25),
      );
}

class _PlanCountCard extends StatelessWidget {
  final int count;
  const _PlanCountCard({required this.count});

  @override
  Widget build(BuildContext context) => Container(
        height: 154,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: _workoutCard, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              SizedBox(
                width: 58,
                height: 58,
                child: Stack(alignment: Alignment.center, children: [
                  const CircularProgressIndicator(value: 1, strokeWidth: 4, backgroundColor: AppColors.line, valueColor: AlwaysStoppedAnimation(AppColors.subtle)),
                  CircularProgressIndicator(value: count == 0 ? 0 : 1, strokeWidth: 4, backgroundColor: Colors.transparent, valueColor: const AlwaysStoppedAnimation(AppColors.primary)),
                  Text(_faDigits(count.toString()), style: const TextStyle(color: AppColors.primary, fontSize: 19, fontWeight: FontWeight.w700)),
                ]),
              ),
              const Spacer(),
              const Icon(Icons.tune_rounded, color: AppColors.subtle, size: 20),
            ]),
            const Spacer(),
            const Text('برنامه‌های تمرین', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.primary, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('برنامه‌ی اختصاصی باشگاه', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: _workoutMuted, fontSize: 11)),
          ],
        ),
      );
}

class _BodyWeightCard extends StatelessWidget {
  final double? weightKg;
  final DateTime? measuredAt;
  final VoidCallback onTap;
  const _BodyWeightCard({required this.weightKg, required this.measuredAt, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
        height: 154,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: _workoutCard, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Align(alignment: Alignment.topLeft, child: Icon(Icons.tune_rounded, color: AppColors.subtle, size: 20)),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(weightKg == null ? '—' : _faDigits(weightKg!.toStringAsFixed(1)), style: const TextStyle(color: AppColors.primary, fontSize: 37, height: 1.05, fontWeight: FontWeight.w800)),
                const Padding(padding: EdgeInsets.only(right: 5, bottom: 5), child: Text('kg', style: TextStyle(color: _workoutMuted, fontSize: 15))),
              ]),
            ),
            const SizedBox(height: 7),
            const Text('وزن بدن', style: TextStyle(color: AppColors.primary, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(measuredAt == null ? 'برای ثبت وزن لمس کن' : _relativeDate(measuredAt!), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _workoutMuted, fontSize: 10)),
          ],
        ),
        ),
      );
}

class _ActivityWeekCard extends StatelessWidget {
  final Set<DateTime> completedDays;
  final int sessionsLast7Days;
  const _ActivityWeekCard({required this.completedDays, required this.sessionsLast7Days});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final firstDay = DateTime(today.year, today.month, today.day).subtract(const Duration(days: 6));
    final days = List.generate(7, (index) => firstDay.add(Duration(days: index)));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 15),
      decoration: BoxDecoration(color: _workoutCard, borderRadius: BorderRadius.circular(23), border: Border.all(color: AppColors.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [const Expanded(child: Text('فعالیت هفتگی', style: TextStyle(color: AppColors.primary, fontSize: 15, fontWeight: FontWeight.w700))), Text('${_faDigits(sessionsLast7Days.toString())} جلسه', style: const TextStyle(color: _workoutMuted, fontSize: 11))]),
          const SizedBox(height: 15),
          Row(
            children: days.map((day) {
              final normalized = DateTime(day.year, day.month, day.day);
              final done = completedDays.contains(normalized);
              final isToday = day.year == today.year && day.month == today.month && day.day == today.day;
              return Expanded(
                child: Column(children: [
                  Text(_weekdayShort(day.weekday), style: const TextStyle(color: _workoutMuted, fontSize: 9)),
                  const SizedBox(height: 8),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: done ? AppColors.primary : AppColors.selected,
                      shape: BoxShape.circle,
                      border: isToday && !done ? Border.all(color: AppColors.primary, width: 1.4) : null,
                    ),
                    alignment: Alignment.center,
                    child: done
                        ? const Icon(Icons.check_rounded, color: _workoutBackground, size: 17)
                        : Text(_faDigits(day.day.toString()), style: TextStyle(color: isToday ? AppColors.primary : _workoutMuted, fontSize: 10, fontWeight: isToday ? FontWeight.bold : FontWeight.normal)),
                  ),
                ]),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _WeeklySummaryCard extends StatelessWidget {
  final int sessions;
  const _WeeklySummaryCard({required this.sessions});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: _workoutCardAlt, borderRadius: BorderRadius.circular(19), border: Border.all(color: _workoutLine)),
        child: Row(children: [
          const Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'جلسه‌های تکمیل‌شده',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'در ۷ روز اخیر',
                    style: TextStyle(color: _workoutMuted, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
          Container(width: 1, height: 54, color: _workoutLine),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(_faDigits(sessions.toString()), style: const TextStyle(color: AppColors.primary, fontSize: 31, height: 1, fontWeight: FontWeight.w800)),
              const SizedBox(width: 6),
              const Padding(padding: EdgeInsets.only(bottom: 3), child: Text('جلسه', style: TextStyle(color: _workoutMuted, fontSize: 12))),
            ]),
          ),
          const Padding(padding: EdgeInsets.only(left: 14), child: Icon(Icons.tune_rounded, color: AppColors.subtle, size: 19)),
        ]),
      );
}

class _ActiveWorkoutBanner extends StatelessWidget {
  final WorkoutSessionSnapshot session;
  final VoidCallback onResume;

  const _ActiveWorkoutBanner({required this.session, required this.onResume});

  @override
  Widget build(BuildContext context) {
    final started = session.log.date;
    final time = '${_faDigits(started.hour.toString().padLeft(2, '0'))}:${_faDigits(started.minute.toString().padLeft(2, '0'))}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _workoutCardAlt,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _workoutLine),
      ),
      child: Row(
        children: [
          const Icon(Icons.play_circle_outline_rounded, color: AppColors.primary, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(session.plan.title, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                Text('جلسه‌ی باز · شروع $time', style: const TextStyle(color: _workoutMuted, fontSize: 11)),
              ],
            ),
          ),
          TextButton(onPressed: onResume, child: const Text('ادامه')),
        ],
      ),
    );
  }
}

class _WorkoutPlanCard extends StatelessWidget {
  final int index;
  final WorkoutPlanWithExercises workout;
  final VoidCallback onStartSession;
  final bool isActiveSession;
  final bool hasActiveSession;
  final VoidCallback onAddExercise;
  const _WorkoutPlanCard({required this.index, required this.workout, required this.onStartSession, required this.isActiveSession, required this.hasActiveSession, required this.onAddExercise});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: _workoutCard, borderRadius: BorderRadius.circular(21), border: Border.all(color: AppColors.line)),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent, splashColor: AppColors.primary.withValues(alpha: .1), highlightColor: AppColors.primary.withValues(alpha: .1)),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            childrenPadding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
            leading: _PlanNumber(index: index, complete: workout.completedToday),
            title: Text(workout.plan.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.primary, fontSize: 15, fontWeight: FontWeight.w700)),
            subtitle: Text('${workout.plan.muscleGroups}${workout.plan.dayOfWeek == null ? '' : ' • ${workout.plan.dayOfWeek}'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _workoutMuted, fontSize: 11)),
            iconColor: _workoutMuted,
            collapsedIconColor: _workoutMuted,
            children: [
              const Divider(color: _workoutLine, height: 1),
              const SizedBox(height: 7),
              if (workout.exercises.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('هنوز حرکتی اضافه نشده است.', style: TextStyle(color: _workoutMuted, fontSize: 12)))
              else
                ...workout.exercises.map((exercise) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(children: [
                        const Icon(Icons.fitness_center_rounded, color: AppColors.subtle, size: 16),
                        const SizedBox(width: 9),
                        Expanded(child: Text(exercise.name, style: const TextStyle(color: AppColors.primary, fontSize: 12))),
                        Text('${_faDigits(exercise.sets.toString())} × ${_faDigits(exercise.reps.toString())}', style: const TextStyle(color: _workoutMuted, fontSize: 11)),
                        if (exercise.weightKg > 0) Text('  •  ${_faDigits(exercise.weightKg.toStringAsFixed(0))} kg', style: const TextStyle(color: _workoutMuted, fontSize: 10)),
                      ]),
                    )),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onAddExercise,
                  style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('افزودن حرکت'),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: hasActiveSession && !isActiveSession ? null : onStartSession,
                  style: FilledButton.styleFrom(
                    backgroundColor: hasActiveSession && !isActiveSession
                        ? AppColors.selected
                        : AppColors.primary,
                    foregroundColor: hasActiveSession && !isActiveSession
                        ? AppColors.muted
                        : _workoutBackground,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: Icon(isActiveSession ? Icons.play_arrow_rounded : Icons.fitness_center_rounded),
                  label: Text(isActiveSession
                      ? 'ادامه‌ی جلسه'
                      : hasActiveSession
                          ? 'جلسه‌ی دیگری فعال است'
                          : 'شروع تمرین'),
                ),
              ),
            ],
          ),
        ),
      );
}

class _PlanNumber extends StatelessWidget {
  final int index;
  final bool complete;
  const _PlanNumber({required this.index, required this.complete});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 45,
        height: 45,
        child: Stack(alignment: Alignment.center, children: [
          CircularProgressIndicator(value: complete ? 1 : .85, strokeWidth: 2.5, backgroundColor: AppColors.line, valueColor: const AlwaysStoppedAnimation(AppColors.primary)),
          Text(_faDigits(index.toString()), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
        ]),
      );
}

class _EmptyWorkoutCard extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyWorkoutCard({required this.onAdd});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onAdd,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 150,
          decoration: BoxDecoration(color: _workoutCardAlt, borderRadius: BorderRadius.circular(22), border: Border.all(color: _workoutLine)),
          child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_rounded, color: AppColors.subtle, size: 42), SizedBox(height: 8), Text('اولین برنامه‌ی تمرینی‌ات را بساز', style: TextStyle(color: _workoutMuted, fontSize: 12))]),
        ),
      );
}

class _DarkTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  const _DarkTextField({required this.controller, required this.label, required this.hint, this.keyboardType});

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(color: AppColors.primary),
        decoration: _darkInputDecoration(label).copyWith(hintText: hint, hintStyle: const TextStyle(color: AppColors.subtle)),
      );
}

InputDecoration _darkInputDecoration(String label) => InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _workoutMuted),
      filled: true,
      fillColor: _workoutBackground,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _workoutLine)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _workoutLine)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: AppColors.muted)),
    );

String _relativeDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final measured = DateTime(date.year, date.month, date.day);
  final days = today.difference(measured).inDays;
  if (days == 0) return 'امروز';
  if (days == 1) return 'دیروز';
  return '${_faDigits(days.toString())} روز پیش';
}

String _weekdayShort(int weekday) => const ['', 'د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی'][weekday];

double? _parseWorkoutNumber(String value) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  var normalized = value.trim().replaceAll('٫', '.').replaceAll(',', '.');
  for (var i = 0; i < 10; i++) {
    normalized = normalized.replaceAll(persian[i], '$i').replaceAll(arabic[i], '$i');
  }
  return double.tryParse(normalized);
}

String _faDigits(String value) {
  const latin = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = latin.indexOf(character);
    return index < 0 ? character : persian[index];
  }).join();
}
