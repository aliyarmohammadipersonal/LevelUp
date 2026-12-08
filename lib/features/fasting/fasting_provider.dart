import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/app_database.dart';
import '../../core/providers/database_provider.dart';

/// پروتکل‌های رایج فستینگ به همراه ساعت فستینگ آن‌ها
const Map<String, int> fastingProtocols = {
  '16:8': 16,
  '18:6': 18,
  '20:4': 20,
  '14:10': 14,
};

class FastingState {
  final FastingSession? activeSession;
  final Duration remaining; // زمان باقی‌مانده تا پایان فست (اگر منفی باشد یعنی فست تمام شده)
  final Duration elapsed;

  const FastingState({this.activeSession, this.remaining = Duration.zero, this.elapsed = Duration.zero});

  bool get isFasting => activeSession != null;

  double get progressPercent {
    if (activeSession == null) return 0;
    final total = activeSession!.plannedEndTime.difference(activeSession!.startTime).inSeconds;
    if (total <= 0) return 0;
    return (elapsed.inSeconds / total).clamp(0, 1).toDouble();
  }
}

class FastingNotifier extends StateNotifier<FastingState> {
  final AppDatabase db;
  Timer? _ticker;

  FastingNotifier(this.db) : super(const FastingState()) {
    _loadActiveSession();
  }

  Future<void> _loadActiveSession() async {
    final query = db.select(db.fastingSessions)..where((t) => t.isActive.equals(true));
    final active = await query.getSingleOrNull();
    if (active != null) {
      _startTicking(active);
    }
  }

  void _startTicking(FastingSession session) {
    _ticker?.cancel();
    _updateElapsed(session);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _updateElapsed(session));
  }

  void _updateElapsed(FastingSession session) {
    final now = DateTime.now();
    state = FastingState(
      activeSession: session,
      elapsed: now.difference(session.startTime),
      remaining: session.plannedEndTime.difference(now),
    );
  }

  /// شروع یک فست جدید با پروتکل انتخابی (مثلا 16:8)
  Future<void> startFast(String protocol) async {
    final hours = fastingProtocols[protocol];
    if (hours == null) throw ArgumentError('پروتکل فست معتبر نیست.');
    final existing = await (db.select(db.fastingSessions)
          ..where((session) => session.isActive.equals(true))
          ..orderBy([(session) => OrderingTerm.desc(session.startTime)]))
        .get();
    if (existing.isNotEmpty) {
      _startTicking(existing.first);
      throw StateError('یک فست فعال وجود دارد؛ ابتدا همان را پایان بده.');
    }
    final now = DateTime.now();
    final id = await db.into(db.fastingSessions).insert(
          FastingSessionsCompanion.insert(
            startTime: now,
            plannedEndTime: now.add(Duration(hours: hours)),
            protocol: Value(protocol),
            isActive: const Value(true),
          ),
        );
    final session = await (db.select(db.fastingSessions)..where((t) => t.id.equals(id))).getSingle();
    _startTicking(session);
  }

  /// پایان دستی فست (End Fast)
  Future<void> endFast() async {
    final session = state.activeSession;
    if (session == null) return;
    await (db.update(db.fastingSessions)..where((t) => t.id.equals(session.id))).write(
      FastingSessionsCompanion(
        isActive: const Value(false),
        actualEndTime: Value(DateTime.now()),
      ),
    );
    _ticker?.cancel();
    state = const FastingState();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

final fastingProvider = StateNotifierProvider<FastingNotifier, FastingState>((ref) {
  final db = ref.watch(databaseProvider);
  return FastingNotifier(db);
});
