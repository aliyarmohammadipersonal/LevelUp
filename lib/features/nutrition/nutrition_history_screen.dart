import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_theme.dart';
import 'nutrition_provider.dart';

class NutritionHistoryScreen extends ConsumerStatefulWidget {
  const NutritionHistoryScreen({super.key});

  @override
  ConsumerState<NutritionHistoryScreen> createState() => _NutritionHistoryScreenState();
}

class _NutritionHistoryScreenState extends ConsumerState<NutritionHistoryScreen> {
  DateTime _selectedDate = _day(DateTime.now());
  List<Meal> _meals = const [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMeals());
  }

  Future<void> _loadMeals() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final database = ref.read(databaseProvider);
      final allMeals = await database.select(database.meals).get();
      if (!mounted) return;
      setState(() {
        _meals = allMeals.where((meal) => _sameDay(meal.date, _selectedDate)).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'بارگذاری تاریخچه انجام نشد.';
      });
    }
  }

  Future<void> _moveDate(int days) async {
    final next = _selectedDate.add(Duration(days: days));
    if (next.isAfter(_day(DateTime.now()))) return;
    setState(() => _selectedDate = next);
    await _loadMeals();
  }

  Future<void> _pickDate() async {
    final today = _day(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: today,
      helpText: 'انتخاب روز',
    );
    if (date == null || !mounted) return;
    setState(() => _selectedDate = _day(date));
    await _loadMeals();
  }

  Future<void> _editMeal(Meal meal) async {
    final nameController = TextEditingController(text: meal.name);
    final caloriesController = TextEditingController(text: meal.calories.toString());
    final proteinController = TextEditingController(text: meal.proteinG.toString());
    final carbsController = TextEditingController(text: meal.carbsG.toString());
    final fatController = TextEditingController(text: meal.fatG.toString());
    var mealType = meal.mealType;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('ویرایش وعده'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'نام غذا')),
                DropdownButtonFormField<String>(
                  initialValue: mealType,
                  items: const [
                    DropdownMenuItem(value: 'breakfast', child: Text('صبحانه')),
                    DropdownMenuItem(value: 'lunch', child: Text('ناهار')),
                    DropdownMenuItem(value: 'dinner', child: Text('شام')),
                    DropdownMenuItem(value: 'snack', child: Text('میان‌وعده')),
                  ],
                  onChanged: (value) => setDialogState(() => mealType = value ?? meal.mealType),
                ),
                TextField(controller: caloriesController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'کالری')),
                TextField(controller: proteinController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'پروتئین · گرم')),
                TextField(controller: carbsController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'کربوهیدرات · گرم')),
                TextField(controller: fatController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'چربی · گرم')),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
            FilledButton(
              onPressed: () async {
                final calories = _parseInt(caloriesController.text);
                final protein = _parseDouble(proteinController.text);
                final carbs = _parseDouble(carbsController.text);
                final fat = _parseDouble(fatController.text);
                if (nameController.text.trim().isEmpty || calories == null || calories < 0 ||
                    protein == null || carbs == null || fat == null ||
                    !protein.isFinite || !carbs.isFinite || !fat.isFinite ||
                    protein < 0 || carbs < 0 || fat < 0) {
                  setDialogState(() => error = 'مقادیر واردشده را بررسی کن.');
                  return;
                }
                try {
                  await ref.read(nutritionProvider.notifier).updateMeal(
                        id: meal.id,
                        name: nameController.text,
                        mealType: mealType,
                        calories: calories,
                        proteinG: protein,
                        carbsG: carbs,
                        fatG: fat,
                      );
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  await _loadMeals();
                } on ArgumentError catch (exception) {
                  if (dialogContext.mounted) {
                    setDialogState(() => error = exception.message.toString());
                  }
                } on StateError catch (exception) {
                  if (dialogContext.mounted) {
                    setDialogState(() => error = exception.message.toString());
                  }
                }
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    caloriesController.dispose();
    proteinController.dispose();
    carbsController.dispose();
    fatController.dispose();
  }

  Future<void> _deleteMeal(Meal meal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('وعده حذف شود؟'),
        content: Text('«${meal.name}» از تاریخچه حذف می‌شود.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('بازگشت')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حذف')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(nutritionProvider.notifier).deleteMeal(meal.id);
    await _loadMeals();
  }

  @override
  Widget build(BuildContext context) {
    final summary = NutritionDay.fromMeals(_meals);
    final isToday = _sameDay(_selectedDate, DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('تاریخچه‌ی وعده‌ها')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.muted)))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 26),
                  children: [
                    Row(
                      children: [
                        IconButton(onPressed: () => _moveDate(-1), icon: const Icon(Icons.chevron_right_rounded), tooltip: 'روز قبل'),
                        Expanded(
                          child: TextButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_month_rounded),
                            label: Text(isToday ? 'امروز · ${_formatDate(_selectedDate)}' : _formatDate(_selectedDate)),
                          ),
                        ),
                        IconButton(
                          onPressed: isToday ? null : () => _moveDate(1),
                          icon: const Icon(Icons.chevron_left_rounded),
                          tooltip: 'روز بعد',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _SummaryValue(label: 'کالری', value: summary.totalCalories.toString()),
                          _SummaryValue(label: 'پروتئین', value: '${summary.totalProtein.toStringAsFixed(0)} g'),
                          _SummaryValue(label: 'کربوهیدرات', value: '${summary.totalCarbs.toStringAsFixed(0)} g'),
                          _SummaryValue(label: 'چربی', value: '${summary.totalFat.toStringAsFixed(0)} g'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text('وعده‌ها · ${_faDigits(_meals.length.toString())}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    if (_meals.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 34),
                        child: Text('برای این روز وعده‌ای ثبت نشده است.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                      )
                    else
                      for (final meal in _meals)
                        Card(
                          margin: const EdgeInsets.only(bottom: 9),
                          child: ListTile(
                            title: Text(meal.name),
                            subtitle: Text('${_mealTypeLabel(meal.mealType)} · ${_faDigits(meal.calories.toString())} کالری · ${_formatTime(meal.date)}'),
                            trailing: PopupMenuButton<String>(
                              tooltip: 'عملیات وعده',
                              onSelected: (value) {
                                if (value == 'edit') _editMeal(meal);
                                if (value == 'delete') _deleteMeal(meal);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                                PopupMenuItem(value: 'delete', child: Text('حذف')),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(_faDigits(value), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 10)),
        ],
      );
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

String _formatDate(DateTime date) =>
    '${_faDigits(date.year.toString())}/${_faDigits(date.month.toString().padLeft(2, '0'))}/${_faDigits(date.day.toString().padLeft(2, '0'))}';

String _formatTime(DateTime date) =>
    '${_faDigits(date.hour.toString().padLeft(2, '0'))}:${_faDigits(date.minute.toString().padLeft(2, '0'))}';

String _mealTypeLabel(String type) => switch (type) {
      'breakfast' => 'صبحانه',
      'lunch' => 'ناهار',
      'dinner' => 'شام',
      'snack' => 'میان‌وعده',
      _ => 'وعده',
    };

int? _parseInt(String raw) => int.tryParse(_normalizeDigits(raw).replaceAll(',', '').trim());

double? _parseDouble(String raw) {
  final value = _normalizeDigits(raw).replaceAll('٫', '.').replaceAll(',', '.').trim();
  if (value.isEmpty) return 0;
  return double.tryParse(value);
}

String _faDigits(String value) {
  const latin = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = latin.indexOf(character);
    return index < 0 ? character : persian[index];
  }).join();
}

String _normalizeDigits(String value) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const latin = '0123456789';
  return value.split('').map((character) {
    final persianIndex = persian.indexOf(character);
    if (persianIndex >= 0) return latin[persianIndex];
    final arabicIndex = arabic.indexOf(character);
    if (arabicIndex >= 0) return latin[arabicIndex];
    return character;
  }).join();
}
