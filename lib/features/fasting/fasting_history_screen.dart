import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';
import '../../core/theme/app_theme.dart';

class FastingHistoryScreen extends ConsumerStatefulWidget {
  const FastingHistoryScreen({super.key});

  @override
  ConsumerState<FastingHistoryScreen> createState() => _FastingHistoryScreenState();
}

class _FastingHistoryScreenState extends ConsumerState<FastingHistoryScreen> {
  List<FastingSession> _sessions = const [];
  bool _isLoading = true;
  String? _error;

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
      final database = ref.read(databaseProvider);
      final sessions = await (database.select(database.fastingSessions)
            ..orderBy([(row) => OrderingTerm.desc(row.startTime)]))
          .get();
      if (!mounted) return;
      setState(() {
        _sessions = sessions
            .where((session) => !session.isActive && session.actualEndTime != null)
            .take(100)
            .toList();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری تاریخچه انجام نشد.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تاریخچه‌ی فستینگ')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.muted)))
              : _sessions.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Text(
                          'هنوز فستِ پایان‌یافته‌ای ثبت نشده است.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(18),
                      itemCount: _sessions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _FastingHistoryCard(session: _sessions[index]),
                    ),
    );
  }
}

class _FastingHistoryCard extends StatelessWidget {
  final FastingSession session;

  const _FastingHistoryCard({required this.session});

  @override
  Widget build(BuildContext context) {
    final endedAt = session.actualEndTime!;
    final measured = endedAt.difference(session.startTime);
    final duration = measured.isNegative ? Duration.zero : measured;
    final hours = duration.inHours;
    final minutes = duration.inMinutes.abs() % 60;
    final date = session.startTime;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(color: AppColors.selected, shape: BoxShape.circle),
            child: const Icon(Icons.hourglass_bottom_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_faDigits(session.protocol), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  '${_faDigits(date.year.toString())}/${_faDigits(date.month.toString().padLeft(2, '0'))}/${_faDigits(date.day.toString().padLeft(2, '0'))} · ${_faDigits(date.hour.toString().padLeft(2, '0'))}:${_faDigits(date.minute.toString().padLeft(2, '0'))}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${_faDigits(hours.toString())}س ${_faDigits(minutes.toString())}د', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('مدت واقعی', style: TextStyle(color: AppColors.muted, fontSize: 10)),
            ],
          ),
        ],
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
