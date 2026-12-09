import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import 'water_provider.dart';

class WaterHistoryScreen extends ConsumerStatefulWidget {
  const WaterHistoryScreen({super.key});

  @override
  ConsumerState<WaterHistoryScreen> createState() => _WaterHistoryScreenState();
}

class _WaterHistoryScreenState extends ConsumerState<WaterHistoryScreen> {
  int _days = 7;
  bool _isLoading = true;
  String? _error;
  List<WaterDaySummary> _history = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final history = await ref.read(waterTrackerProvider.notifier).loadHistory(days: _days);
      if (!mounted) return;
      setState(() {
        _history = history;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'بارگذاری تاریخچه‌ی آب انجام نشد.';
      });
    }
  }

  Future<void> _selectDays(int days) async {
    if (days == _days) return;
    setState(() => _days = days);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final goalMl = ref.watch(waterTrackerProvider).goalMl;
    final total = _history.fold<int>(0, (sum, day) => sum + day.totalMl);
    final average = _history.isEmpty ? 0 : total ~/ _history.length;
    final goalDays = _history.where((day) => day.totalMl >= goalMl).length;

    return Scaffold(
      appBar: AppBar(title: const Text('تاریخچه‌ی آب')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('۷ روز')),
                ButtonSegment(value: 30, label: Text('۳۰ روز')),
              ],
              selected: {_days},
              onSelectionChanged: (selection) => _selectDays(selection.first),
            ),
          ),
          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_error != null)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 10),
                    FilledButton.tonal(onPressed: _load, child: const Text('تلاش دوباره')),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                children: [
                  _SummaryCard(
                    averageMl: average,
                    goalDays: goalDays,
                    days: _days,
                    goalMl: goalMl,
                  ),
                  const SizedBox(height: 14),
                  ..._history.reversed.map((day) => Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _DayCard(day: day, goalMl: goalMl),
                      )),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int averageMl;
  final int goalDays;
  final int days;
  final int goalMl;

  const _SummaryCard({
    required this.averageMl,
    required this.goalDays,
    required this.days,
    required this.goalMl,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('جمع‌بندی این بازه', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryValue(
                    label: 'میانگین روزانه',
                    value: '${_faDigits(averageMl.toString())} میلی‌لیتر',
                  ),
                ),
                Expanded(
                  child: _SummaryValue(
                    label: 'روزهای رسیدن به هدف',
                    value: '${_faDigits(goalDays.toString())} از ${_faDigits(days.toString())}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'هدف فعلی: ${_faDigits(goalMl.toString())} میلی‌لیتر در روز',
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ],
        ),
      );
}

class _SummaryValue extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 10)),
        ],
      );
}

class _DayCard extends StatelessWidget {
  final WaterDaySummary day;
  final int goalMl;

  const _DayCard({required this.day, required this.goalMl});

  @override
  Widget build(BuildContext context) {
    final ratio = goalMl <= 0 ? 0.0 : (day.totalMl / goalMl).clamp(0, 1).toDouble();
    final today = DateTime.now();
    final isToday = day.date.year == today.year && day.date.month == today.month && day.date.day == today.day;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isToday ? AppColors.primaryLight : AppColors.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_weekday(day.date.weekday)} · ${_faDigits(day.date.month.toString())}/${_faDigits(day.date.day.toString())}${isToday ? ' · امروز' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ),
              Text(
                '${_faDigits(day.totalMl.toString())} میلی‌لیتر',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: AppColors.surfaceRaised,
              color: AppColors.primaryLight,
            ),
          ),
        ],
      ),
    );
  }
}

String _weekday(int weekday) => const [
      'دوشنبه',
      'سه‌شنبه',
      'چهارشنبه',
      'پنج‌شنبه',
      'جمعه',
      'شنبه',
      'یکشنبه',
    ][weekday - 1];

String _faDigits(String value) => value.replaceAllMapped(
      RegExp(r'[0-9]'),
      (match) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)],
    );
