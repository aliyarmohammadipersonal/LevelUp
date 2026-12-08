import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import 'weight_provider.dart';

class WeightScreen extends ConsumerWidget {
  const WeightScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(weightTrackerProvider);
    final notifier = ref.read(weightTrackerProvider.notifier);
    final currentWeight = state.latest?.weightKg ?? state.profile?.weightKg;
    final height = state.profile?.heightCm;
    final bmi = currentWeight != null && height != null && height > 0
        ? currentWeight / math.pow(height / 100, 2)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('مدیریت وزن'),
        actions: [
          IconButton(
            tooltip: 'تنظیم هدف و قد',
            onPressed: () => _showProfileDialog(context, notifier, state.profile),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-weight-fab',
        onPressed: () => _showWeightDialog(context, notifier),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('ثبت وزن'),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 92),
              children: [
                _WeightOverviewCard(
                  currentWeight: currentWeight,
                  goalWeight: state.profile?.goalWeightKg,
                  bmi: bmi,
                ),
                const SizedBox(height: 20),
                const _TitleRow(title: 'روند وزن', subtitle: 'تغییرات ثبت‌شده‌ی تو'),
                const SizedBox(height: 10),
                _WeightChart(entries: state.entries),
                const SizedBox(height: 21),
                _TitleRow(
                  title: 'تاریخچه‌ی ثبت‌ها',
                  subtitle: state.entries.isEmpty ? 'با اولین ثبت، روندت اینجا نمایش داده می‌شود' : '${_faDigits(state.entries.length.toString())} ثبت اخیر',
                ),
                const SizedBox(height: 8),
                if (state.entries.isEmpty)
                  const _EmptyWeightHistory()
                else
                  ...state.entries.take(20).map((entry) => _WeightEntryTile(
                        entry: entry,
                        previous: _previousEntry(state.entries, entry),
                        onDelete: () => _confirmDelete(context, notifier, entry),
                      )),
                const SizedBox(height: 12),
                const Text(
                  'BMI فقط یک شاخص تخمینی است و تشخیص پزشکی نیست. وزن روزانه هم می‌تواند به‌دلیل آب بدن و زمان اندازه‌گیری نوسان داشته باشد؛ روند چند هفته‌ای مهم‌تر است.',
                  style: TextStyle(color: Color(0xFF8290A3), fontSize: 11, height: 1.8),
                ),
              ],
            ),
    );
  }

  WeightLog? _previousEntry(List<WeightLog> entries, WeightLog current) {
    final index = entries.indexWhere((entry) => entry.id == current.id);
    return index >= 0 && index + 1 < entries.length ? entries[index + 1] : null;
  }

  Future<void> _showWeightDialog(BuildContext context, WeightTrackerNotifier notifier) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ثبت وزن امروز'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'وزن', suffixText: 'کیلوگرم', hintText: 'مثلاً ۷۲٫۵'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
          FilledButton(
            onPressed: () {
              final value = _parseNumber(controller.text);
              if (value == null || value <= 0 || value > 500) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('وزن معتبر وارد کن.')));
                return;
              }
              notifier.addWeight(value);
              Navigator.pop(dialogContext);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _showProfileDialog(BuildContext context, WeightTrackerNotifier notifier, UserProfile? profile) async {
    final name = TextEditingController(text: profile?.name ?? '');
    final height = TextEditingController(text: profile?.heightCm?.toString() ?? '');
    final target = TextEditingController(text: profile?.goalWeightKg?.toString() ?? '');
    final calorieGoal = TextEditingController(text: profile?.dailyCalorieGoal.toString() ?? '2000');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('هدف و اطلاعات بدنی'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, textDirection: TextDirection.rtl, decoration: const InputDecoration(labelText: 'نام')),
              const SizedBox(height: 10),
              TextField(controller: height, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'قد', suffixText: 'سانتی‌متر')),
              const SizedBox(height: 10),
              TextField(controller: target, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'وزن هدف', suffixText: 'کیلوگرم')),
              const SizedBox(height: 10),
              TextField(controller: calorieGoal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'هدف کالری روزانه', suffixText: 'کیلوکالری')),
              const SizedBox(height: 10),
              const Text('این اطلاعات فقط روی همین دستگاه ذخیره می‌شود. هدف کالری را بر اساس شرایط بدنی و با نظر متخصص تنظیم کن.', style: TextStyle(fontSize: 11, height: 1.6, color: Color(0xFF8290A3))),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
          FilledButton(
            onPressed: () {
              final heightValue = _parseNumber(height.text);
              final targetValue = _parseNumber(target.text);
              final calorieValue = _parseNumber(calorieGoal.text)?.round();
              if ((height.text.isNotEmpty && (heightValue == null || heightValue < 80 || heightValue > 250)) ||
                  (target.text.isNotEmpty && (targetValue == null || targetValue <= 0 || targetValue > 500)) ||
                  calorieValue == null || calorieValue <= 0 || calorieValue > 10000) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اطلاعات واردشده معتبر نیست.')));
                return;
              }
              notifier.saveProfile(name: name.text, heightCm: heightValue, goalWeightKg: targetValue, dailyCalorieGoal: calorieValue);
              Navigator.pop(dialogContext);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
    name.dispose();
    height.dispose();
    target.dispose();
    calorieGoal.dispose();
  }

  Future<void> _confirmDelete(BuildContext context, WeightTrackerNotifier notifier, WeightLog entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف ثبت وزن؟'),
        content: Text('ثبت ${_faDigits(entry.weightKg.toStringAsFixed(1))} کیلوگرم حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حذف')),
        ],
      ),
    );
    if (confirmed == true) await notifier.deleteEntry(entry.id);
  }
}

class _WeightOverviewCard extends StatelessWidget {
  final double? currentWeight;
  final double? goalWeight;
  final double? bmi;

  const _WeightOverviewCard({required this.currentWeight, required this.goalWeight, required this.bmi});

  @override
  Widget build(BuildContext context) {
    final difference = currentWeight != null && goalWeight != null ? currentWeight! - goalWeight! : null;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF3269E8), Color(0xFF6597FF)], begin: Alignment.topRight, end: Alignment.bottomLeft),
        borderRadius: BorderRadius.circular(23),
        boxShadow: const [BoxShadow(color: Color(0x263B82F6), blurRadius: 20, offset: Offset(0, 9))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('وزن فعلی', style: TextStyle(color: Color(0xFFDCE8FF), fontSize: 13)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(currentWeight == null ? '—' : _faDigits(currentWeight!.toStringAsFixed(1)), style: const TextStyle(color: Colors.white, fontSize: 38, height: 1.2, fontWeight: FontWeight.w800)),
              const Padding(padding: EdgeInsets.only(bottom: 7, right: 6), child: Text('کیلوگرم', style: TextStyle(color: Color(0xFFE8F0FF), fontSize: 13))),
              const Spacer(),
              if (bmi != null) _BmiPill(value: bmi!),
            ],
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: const Color(0x22FFFFFF), borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                const Icon(Icons.flag_outlined, size: 18, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text(goalWeight == null ? 'برای خودت وزن هدف تعیین کن' : 'هدف: ${_faDigits(goalWeight!.toStringAsFixed(1))} کیلوگرم', style: const TextStyle(color: Colors.white, fontSize: 12))),
                if (difference != null)
                  Text('${difference > 0 ? '−' : '+'}${_faDigits(difference.abs().toStringAsFixed(1))} kg', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BmiPill extends StatelessWidget {
  final double value;
  const _BmiPill({required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(color: const Color(0x22FFFFFF), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('BMI', style: TextStyle(color: Color(0xFFDCE8FF), fontSize: 9)), Text(_faDigits(value.toStringAsFixed(1)), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
    );
  }
}

class _WeightChart extends StatelessWidget {
  final List<WeightLog> entries;
  const _WeightChart({required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.length < 2) {
      return Container(
        height: 170,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFEFF2F7))),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [Icon(Icons.show_chart_rounded, color: AppColors.primary, size: 34), SizedBox(height: 8), Text('برای نمایش نمودار، دست‌کم دو بار وزن ثبت کن.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF8290A3), fontSize: 12))],
        ),
      );
    }

    final chronological = entries.take(30).toList().reversed.toList();
    final weights = chronological.map((entry) => entry.weightKg).toList();
    final low = weights.reduce((a, b) => a < b ? a : b);
    final high = weights.reduce((a, b) => a > b ? a : b);
    final padding = math.max((high - low) * .25, .5).toDouble();
    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(8, 18, 14, 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFEFF2F7))),
      child: LineChart(
        LineChartData(
          minY: low - padding,
          maxY: high + padding,
          minX: 0,
          maxX: (chronological.length - 1).toDouble(),
          gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: math.max((high - low + padding * 2) / 4, .5).toDouble(), getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFFF0F2F6), strokeWidth: 1)),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 42, getTitlesWidget: (value, meta) => Padding(padding: const EdgeInsets.only(left: 4), child: Text(_faDigits(value.toStringAsFixed(1)), style: const TextStyle(fontSize: 9, color: Color(0xFF8D98A8)))))),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, interval: math.max(1, (chronological.length / 4).ceil()).toDouble(), getTitlesWidget: (value, meta) {
              final index = value.round();
              if (index < 0 || index >= chronological.length) return const SizedBox.shrink();
              final date = chronological[index].date;
              return Padding(padding: const EdgeInsets.only(top: 8), child: Text('${_faDigits(date.month.toString().padLeft(2, '0'))}/${_faDigits(date.day.toString().padLeft(2, '0'))}', style: const TextStyle(fontSize: 9, color: Color(0xFF8D98A8))));
            })),
          ),
          lineTouchData: const LineTouchData(enabled: true),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(chronological.length, (index) => FlSpot(index.toDouble(), chronological[index].weightKg)),
              isCurved: true,
              curveSmoothness: .22,
              color: AppColors.primary,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(show: true, color: AppColors.primary.withValues(alpha: .10)),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightEntryTile extends StatelessWidget {
  final WeightLog entry;
  final WeightLog? previous;
  final VoidCallback onDelete;
  const _WeightEntryTile({required this.entry, required this.previous, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final change = previous == null ? null : entry.weightKg - previous!.weightKg;
    final color = change == null || change == 0 ? const Color(0xFF8290A3) : change < 0 ? AppColors.success : AppColors.warning;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFEFF2F7))),
      child: Row(
        children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.monitor_weight_outlined, color: AppColors.primary, size: 20)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_formatDate(entry.date), style: const TextStyle(fontSize: 11, color: Color(0xFF8290A3))), const SizedBox(height: 2), Text('${_faDigits(entry.weightKg.toStringAsFixed(1))} کیلوگرم', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.dark))])),
          if (change != null) Text('${change > 0 ? '+' : ''}${_faDigits(change.toStringAsFixed(1))}', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
          IconButton(onPressed: onDelete, tooltip: 'حذف', visualDensity: VisualDensity.compact, icon: const Icon(Icons.delete_outline_rounded, size: 19, color: Color(0xFF9AA4B3))),
        ],
      ),
    );
  }
}

class _EmptyWeightHistory extends StatelessWidget {
  const _EmptyWeightHistory();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFEFF2F7))),
        child: const Column(children: [Icon(Icons.monitor_weight_outlined, color: AppColors.primary, size: 34), SizedBox(height: 7), Text('هنوز وزنی ثبت نشده', style: TextStyle(fontWeight: FontWeight.bold)), SizedBox(height: 4), Text('ثبت‌های منظم کمک می‌کنند روندت را بهتر ببینی.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Color(0xFF8290A3)))]),
      );
}

class _TitleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  const _TitleRow({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.dark)), const SizedBox(height: 3), Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF8994A5)))]);
}

String _formatDate(DateTime date) => '${_faDigits(date.year.toString())}/${_faDigits(date.month.toString().padLeft(2, '0'))}/${_faDigits(date.day.toString().padLeft(2, '0'))}';

String _faDigits(String value) {
  const latin = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = latin.indexOf(character);
    return index < 0 ? character : persian[index];
  }).join();
}

double? _parseNumber(String value) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  var normalized = value.trim().replaceAll('٫', '.').replaceAll(',', '.');
  for (var i = 0; i < 10; i++) {
    normalized = normalized.replaceAll(persian[i], '$i').replaceAll(arabic[i], '$i');
  }
  return double.tryParse(normalized);
}
