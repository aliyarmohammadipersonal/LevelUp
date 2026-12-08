import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../fasting/fasting_provider.dart';
import '../habits/habits_provider.dart';
import '../nutrition/nutrition_provider.dart';
import '../weight/weight_provider.dart';
import '../workout/workout_provider.dart';
import 'weight_shortcut.dart';

const _ink = Color(0xFF08090B);
const _surface = Color(0xFF111317);
const _raised = Color(0xFF191C21);
const _line = Color(0xFF2A2D33);
const _accent = Color(0xFFF4F1E8);
const _accentSoft = Color(0xFF292B30);
const _white = Color(0xFFF4F1E8);
const _muted = Color(0xFFA4A7AF);
const _subtle = Color(0xFF858991);

/// Home dashboard: all displayed values come from the current local providers.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fasting = ref.watch(fastingProvider);
    final habits = ref.watch(habitsProvider);
    final nutrition = ref.watch(nutritionProvider);
    final weight = ref.watch(weightTrackerProvider);
    final workouts = ref.watch(workoutProvider);

    final completedHabits = habits.where((item) => item.doneToday).length;
    final profile = weight.profile;
    final currentWeight = weight.latest?.weightKg ?? profile?.weightKg;
    final weightDate = weight.latest?.date;
    final calorieGoal = profile?.dailyCalorieGoal;
    final completedWorkoutsToday =
        workouts.plans.where((item) => item.completedToday).length;

    return Scaffold(
      backgroundColor: _ink,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            const _BrandHeader(),
            const SizedBox(height: 26),
            const Text(
              'یک قدم بهتر از دیروز',
              style: TextStyle(
                color: _muted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'سلام، ${_displayName(profile?.name)}!',
              style: const TextStyle(
                color: _white,
                fontSize: 27,
                height: 1.3,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _TopMetricCard(
                    icon: Icons.fitness_center_rounded,
                    value: _faDigits(workouts.plans.length.toString()),
                    unit: 'برنامه',
                    title: 'برنامه‌های تمرینی',
                    caption: workouts.plans.isEmpty
                        ? 'هنوز برنامه‌ای نساختی'
                        : 'برای شروع آماده‌اند',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TopMetricCard(
                    icon: Icons.monitor_weight_outlined,
                    value: currentWeight == null
                        ? '—'
                        : _faDigits(currentWeight.toStringAsFixed(1)),
                    unit: currentWeight == null ? '' : 'کیلوگرم',
                    title: 'وزن بدن',
                    caption: _relativeDate(weightDate),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _WorkoutWeekCard(
              completedDays: workouts.completedDays,
              sessions: workouts.sessionsLast7Days,
            ),
            const SizedBox(height: 12),
            _WeeklySummaryCard(sessions: workouts.sessionsLast7Days),
            const SizedBox(height: 25),
            const _SectionHeading(
              title: 'نمای کلی امروز',
              subtitle: 'وضعیت واقعی ثبت‌های امروزت',
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: _TodayCard(
                    icon: Icons.timer_outlined,
                    title: 'فستینگ',
                    value: fasting.isFasting
                        ? _formatDuration(fasting.remaining)
                        : 'بدون فست',
                    caption: fasting.isFasting
                        ? 'باقی‌مانده · ${fasting.activeSession!.protocol}'
                        : 'جلسه‌ی فعالی ثبت نیست',
                    progress: fasting.isFasting ? fasting.progressPercent : null,
                    accent: _accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TodayCard(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'عادت‌ها',
                    value: '${_faDigits(completedHabits.toString())} از ${_faDigits(habits.length.toString())}',
                    caption: habits.isEmpty
                        ? 'هنوز عادتی اضافه نشده'
                        : 'عادت تکمیل‌شده‌ی امروز',
                    progress: habits.isEmpty
                        ? null
                        : completedHabits / habits.length,
                    accent: const Color(0xFFD2D4D8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TodayCard(
                    icon: Icons.fitness_center_rounded,
                    title: 'تمرین امروز',
                    value: _faDigits(completedWorkoutsToday.toString()),
                    caption: completedWorkoutsToday == 0
                        ? 'جلسه‌ای تکمیل نشده'
                        : 'برنامه‌ی تکمیل‌شده',
                    progress: null,
                    accent: _accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TodayCard(
                    icon: Icons.restaurant_outlined,
                    title: 'تغذیه',
                    value: _faDigits(nutrition.totalCalories.toString()),
                    unit: 'کیلوکالری',
                    caption: calorieGoal == null
                        ? 'هدف روزانه تنظیم نشده'
                        : 'از ${_faDigits(calorieGoal.toString())} کیلوکالری',
                    progress: calorieGoal == null || calorieGoal <= 0
                        ? null
                        : (nutrition.totalCalories / calorieGoal)
                            .clamp(0, 1)
                            .toDouble(),
                    accent: const Color(0xFFB8BBC2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _MacroSummary(
              protein: nutrition.totalProtein,
              carbs: nutrition.totalCarbs,
              fat: nutrition.totalFat,
            ),
            const SizedBox(height: 14),
            const WeightShortcut(),
          ],
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _accentSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _accent.withValues(alpha: .22)),
          ),
          child: const Icon(Icons.bolt_rounded, color: _accent, size: 25),
        ),
        const SizedBox(width: 11),
        const Text(
          'Level',
          style: TextStyle(color: _white, fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const Text(
          'Up',
          style: TextStyle(color: _accent, fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _line),
          ),
          child: const Row(
            children: [
              Icon(Icons.circle, size: 7, color: Color(0xFFD2D4D8)),
              SizedBox(width: 7),
              Text(
                'محلی و خصوصی',
                style: TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopMetricCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String unit;
  final String title;
  final String caption;

  const _TopMetricCard({
    required this.icon,
    required this.value,
    required this.unit,
    required this.title,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 166,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF202126),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _line.withValues(alpha: .72)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _subtle, size: 19),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _white,
                    fontSize: 32,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.5,
                  ),
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 5),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      unit,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(color: _white, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 10)),
        ],
      ),
    );
  }
}

class _WorkoutWeekCard extends StatelessWidget {
  final Set<DateTime> completedDays;
  final int sessions;

  const _WorkoutWeekCard({required this.completedDays, required this.sessions});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dates = List.generate(7, (index) {
      final day = DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: 6 - index));
      return day;
    });

    return Container(
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 15),
      decoration: BoxDecoration(
        color: const Color(0xFF202126),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _line.withValues(alpha: .72)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('تحرکت در هفته', style: TextStyle(color: _white, fontSize: 15, fontWeight: FontWeight.w700)),
                    SizedBox(height: 3),
                    Text('جلسه‌های ثبت‌شده در ۷ روز اخیر', style: TextStyle(color: _muted, fontSize: 10)),
                  ],
                ),
              ),
              Text(
                _faDigits('$sessions'),
                style: const TextStyle(color: _accent, fontSize: 23, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: dates.map((date) {
              final completed = completedDays.any((item) => _sameDay(item, date));
              final isToday = _sameDay(date, today);
              return Expanded(
                child: Column(
                  children: [
                    Text(
                      _weekdayLetter(date.weekday),
                      style: TextStyle(
                        color: isToday ? _white : _subtle,
                        fontSize: 10,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 31,
                      height: 31,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: completed ? _accent : _raised,
                        border: isToday && !completed
                            ? Border.all(color: _accent, width: 1.4)
                            : Border.all(color: _line.withValues(alpha: .7)),
                      ),
                      child: completed
                          ? const Icon(Icons.check_rounded, color: _ink, size: 17)
                          : Text(
                              _faDigits('${date.day}'),
                              style: const TextStyle(color: _muted, fontSize: 9),
                            ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: completed ? _accent : Colors.transparent,
                      ),
                    ),
                  ],
                ),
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
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('جلسه‌های تکمیل‌شده', style: TextStyle(color: _white, fontSize: 13, fontWeight: FontWeight.w700)),
                  SizedBox(height: 3),
                  Text('در ۷ روز اخیر', style: TextStyle(color: _muted, fontSize: 10)),
                ],
              ),
            ),
          ),
          Container(width: 1, height: 54, color: _line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(_faDigits('$sessions'), style: const TextStyle(color: _white, fontSize: 31, height: 1, fontWeight: FontWeight.w800)),
                const SizedBox(width: 6),
                const Padding(padding: EdgeInsets.only(bottom: 3), child: Text('جلسه', style: TextStyle(color: _muted, fontSize: 12))),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 14),
            child: Icon(Icons.query_stats_rounded, color: _subtle, size: 19),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionHeading({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: _white, fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11)),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String caption;
  final String? unit;
  final double? progress;
  final Color accent;

  const _TodayCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.caption,
    required this.progress,
    required this.accent,
    this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 145),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .11),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const Spacer(),
              if (progress != null)
                SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    value: progress!.clamp(0, 1).toDouble(),
                    strokeWidth: 2.5,
                    backgroundColor: _raised,
                    valueColor: AlwaysStoppedAnimation(accent),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _white, fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: 4),
                Flexible(
                  child: Text(unit!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 9)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 3),
          Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _subtle, fontSize: 9)),
        ],
      ),
    );
  }
}

class _MacroSummary extends StatelessWidget {
  final double protein;
  final double carbs;
  final double fat;

  const _MacroSummary({required this.protein, required this.carbs, required this.fat});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: _raised,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _line.withValues(alpha: .8)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text('درشت‌مغذی‌های امروز', style: TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600)),
          ),
          _MacroValue(label: 'پ', value: protein, color: const Color(0xFFF4F1E8)),
          const SizedBox(width: 14),
          _MacroValue(label: 'ک', value: carbs, color: const Color(0xFFB8BBC2)),
          const SizedBox(width: 14),
          _MacroValue(label: 'چ', value: fat, color: const Color(0xFFB8BBC2)),
        ],
      ),
    );
  }
}

class _MacroValue extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const _MacroValue({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
        const SizedBox(width: 4),
        Text('${_faDigits(value.toStringAsFixed(0))}g', style: const TextStyle(color: _white, fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

String _displayName(String? name) =>
    name == null || name.trim().isEmpty ? 'قهرمان' : name.trim();

String _formatDuration(Duration duration) {
  if (duration.isNegative) return 'پایان‌یافته';
  final hours = duration.inHours.toString().padLeft(2, '0');
  final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
  return _faDigits('$hours:$minutes');
}

String _relativeDate(DateTime? date) {
  if (date == null) return 'هنوز ثبت نشده';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final recorded = DateTime(date.year, date.month, date.day);
  final days = today.difference(recorded).inDays;
  if (days <= 0) return 'آخرین ثبت · امروز';
  if (days == 1) return 'آخرین ثبت · دیروز';
  return 'آخرین ثبت · ${_faDigits('$days')} روز پیش';
}

String _weekdayLetter(int weekday) => const ['', 'د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی'][weekday];

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _faDigits(String value) {
  const latin = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = latin.indexOf(character);
    return index < 0 ? character : persian[index];
  }).join();
}
