import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart' show WorkoutSetLog;
import '../../core/theme/app_theme.dart';
import 'workout_provider.dart';

class WorkoutSessionScreen extends ConsumerStatefulWidget {
  final int sessionId;

  const WorkoutSessionScreen({super.key, required this.sessionId});

  @override
  ConsumerState<WorkoutSessionScreen> createState() =>
      _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends ConsumerState<WorkoutSessionScreen> {
  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(workoutProvider);
    final session = overview.activeSession;

    if (overview.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (session == null || session.log.id != widget.sessionId) {
      return Scaffold(
        appBar: AppBar(title: const Text('ثبت جلسه')),
        body: const Center(child: Text('این جلسه‌ی تمرینی دیگر فعال نیست.')),
      );
    }

    final plannedSets = session.exercises.fold<int>(
      0,
      (total, exercise) => total + exercise.sets,
    );
    final minutes = DateTime.now().difference(session.log.date).inMinutes;

    WorkoutSetLog? setFor(int exerciseId, int setNumber) {
      for (final set in session.sets) {
        if (set.exerciseId == exerciseId && set.setNumber == setNumber) {
          return set;
        }
      }
      return null;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(session.plan.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined, color: AppColors.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_faDigits(minutes.toString())} دقیقه از شروع',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${_faDigits(session.sets.length.toString())} از ${_faDigits(plannedSets.toString())} ست ثبت شده',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (session.exercises.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 26),
              child: Text(
                'برای این برنامه هنوز حرکتی ثبت نشده است. می‌توانی جلسه را تمام کنی و حرکت‌ها را بعداً به برنامه اضافه کنی.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, height: 1.7),
              ),
            )
          else
            ...session.exercises.map((exercise) {
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'برنامه: ${_faDigits(exercise.sets.toString())} ست × ${_faDigits(exercise.reps.toString())} تکرار${exercise.weightKg > 0 ? ' · ${_faDigits(exercise.weightKg.toStringAsFixed(1))} کیلوگرم' : ''}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                    const SizedBox(height: 12),
                    for (var setNumber = 1;
                        setNumber <= exercise.sets;
                        setNumber++) ...[
                      if (setNumber > 1) const SizedBox(height: 8),
                      _SetLogRow(
                        key: ValueKey('${widget.sessionId}-${exercise.id}-$setNumber'),
                        setNumber: setNumber,
                        plannedReps: exercise.reps,
                        plannedWeightKg: exercise.weightKg,
                        savedSet: setFor(exercise.id, setNumber),
                        onRest: _showRestTimer,
                        onSave: (reps, weightKg) => ref
                            .read(workoutProvider.notifier)
                            .recordSet(
                              sessionId: widget.sessionId,
                              exerciseId: exercise.id,
                              setNumber: setNumber,
                              reps: reps,
                              weightKg: weightKg,
                            ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _finishSession(session.sets.isNotEmpty),
              icon: const Icon(Icons.check_rounded),
              label: const Text('پایان و ذخیره‌ی جلسه'),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _discardSession,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('لغو جلسه و حذف ثبت‌هایش'),
            style: TextButton.styleFrom(foregroundColor: AppColors.muted),
          ),
        ],
      ),
    );
  }

  void _showRestTimer() {
    showDialog<void>(
      context: context,
      builder: (_) => const _RestTimerDialog(),
    );
  }

  Future<void> _finishSession(bool hasLoggedSets) async {
    if (!hasLoggedSets) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('بدون ثبت ست تمام شود؟'),
          content: const Text(
            'هنوز هیچ ست اجراشده‌ای ثبت نکرده‌ای. جلسه بدون جزئیات ست در سابقه ذخیره شود؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('ادامه‌ی تمرین'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('پایان جلسه'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    try {
      await ref.read(workoutProvider.notifier).finishSession(widget.sessionId);
      if (mounted) Navigator.of(context).pop();
    } on StateError catch (error) {
      _showError(error.message.toString());
    } catch (_) {
      _showError('ثبت پایان جلسه انجام نشد؛ دوباره تلاش کن.');
    }
  }

  Future<void> _discardSession() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('جلسه حذف شود؟'),
        content: const Text('جلسه و ست‌هایی که ثبت کرده‌ای حذف خواهند شد.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('بازگشت'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف جلسه'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(workoutProvider.notifier).discardSession(widget.sessionId);
      if (mounted) Navigator.of(context).pop();
    } on StateError catch (error) {
      _showError(error.message.toString());
    } catch (_) {
      _showError('حذف جلسه انجام نشد؛ دوباره تلاش کن.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _SetLogRow extends StatefulWidget {
  final int setNumber;
  final int plannedReps;
  final double plannedWeightKg;
  final WorkoutSetLog? savedSet;
  final VoidCallback onRest;
  final Future<void> Function(int reps, double weightKg) onSave;

  const _SetLogRow({
    super.key,
    required this.setNumber,
    required this.plannedReps,
    required this.plannedWeightKg,
    required this.savedSet,
    required this.onRest,
    required this.onSave,
  });

  @override
  State<_SetLogRow> createState() => _SetLogRowState();
}

class _SetLogRowState extends State<_SetLogRow> {
  late final TextEditingController _repsController;
  late final TextEditingController _weightController;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repsController = TextEditingController(
      text: (widget.savedSet?.reps ?? widget.plannedReps).toString(),
    );
    _weightController = TextEditingController(
      text: (widget.savedSet?.weightKg ?? widget.plannedWeightKg) == 0
          ? ''
          : (widget.savedSet?.weightKg ?? widget.plannedWeightKg)
              .toStringAsFixed(1),
    );
  }

  @override
  void didUpdateWidget(covariant _SetLogRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.savedSet?.reps != widget.savedSet?.reps) {
      _repsController.text =
          (widget.savedSet?.reps ?? widget.plannedReps).toString();
    }
    if (oldWidget.savedSet?.weightKg != widget.savedSet?.weightKg) {
      final weight = widget.savedSet?.weightKg ?? widget.plannedWeightKg;
      _weightController.text = weight == 0 ? '' : weight.toStringAsFixed(1);
    }
  }

  @override
  void dispose() {
    _repsController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final reps = _parseInteger(_repsController.text);
    final weightKg = _parseNumber(_weightController.text);
    if (reps == null ||
        reps < 1 ||
        reps > 1000 ||
        weightKg == null ||
        !weightKg.isFinite ||
        weightKg < 0 ||
        weightKg > 1500) {
      setState(() => _error = 'تکرار و وزنه را بررسی کن.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.onSave(reps, weightKg);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message.toString());
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.savedSet != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 25,
                height: 25,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.selected,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _faDigits(widget.setNumber.toString()),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'ست ${_faDigits(widget.setNumber.toString())}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ),
              if (saved) const Icon(Icons.check_circle_rounded, color: AppColors.primaryLight, size: 17),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _repsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'تکرار',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'وزنه · کیلوگرم',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                tooltip: saved ? 'به‌روزرسانی ست' : 'ثبت ست',
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(saved ? Icons.check_rounded : Icons.save_outlined),
              ),
            ],
          ),
          if (saved) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: widget.onRest,
                icon: const Icon(Icons.timer_outlined, size: 16),
                label: const Text('استراحت ۹۰ ثانیه'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.muted,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 5),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RestTimerDialog extends StatefulWidget {
  const _RestTimerDialog();

  @override
  State<_RestTimerDialog> createState() => _RestTimerDialogState();
}

class _RestTimerDialogState extends State<_RestTimerDialog> {
  static const _presets = [60, 90, 120];
  Timer? _timer;
  int _durationSeconds = 90;
  int _remainingSeconds = 90;
  bool _isRunning = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    if (_remainingSeconds <= 0) {
      setState(() => _remainingSeconds = _durationSeconds);
    }
    _timer?.cancel();
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
        });
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _isRunning = false);
  }

  void _selectPreset(int seconds) {
    _timer?.cancel();
    setState(() {
      _durationSeconds = seconds;
      _remainingSeconds = seconds;
      _isRunning = false;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return AlertDialog(
      title: const Text('استراحت بین ست‌ها'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_faDigits(minutes)}:${_faDigits(seconds)}',
            style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            children: [
              for (final preset in _presets)
                ChoiceChip(
                  label: Text(
                    preset == 90
                        ? '۹۰ ثانیه'
                        : '${_faDigits((preset ~/ 60).toString())} دقیقه',
                  ),
                  selected: _durationSeconds == preset,
                  onSelected: (_) => _selectPreset(preset),
                ),
            ],
          ),
          const SizedBox(height: 6),
          FilledButton.icon(
            onPressed: _isRunning ? _pause : _start,
            icon: Icon(_isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
            label: Text(_isRunning ? 'مکث' : _remainingSeconds == 0 ? 'شروع دوباره' : 'ادامه'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('بستن'),
        ),
      ],
    );
  }
}

int? _parseInteger(String raw) {
  final normalized = _normalizeDigits(raw).replaceAll(',', '').trim();
  return int.tryParse(normalized);
}

double? _parseNumber(String raw) {
  final normalized = _normalizeDigits(raw)
      .replaceAll('٫', '.')
      .replaceAll(',', '.')
      .trim();
  if (normalized.isEmpty) return 0;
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
