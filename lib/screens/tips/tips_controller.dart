import 'package:alacena/screens/tips/tips_logic.dart';
import 'package:alacena/screens/tips/tips_models.dart';
import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/tips_store.dart';
import 'package:alacena/services/services.dart';
import 'package:flutter/foundation.dart';

class TipsController extends ChangeNotifier {
  TipsController({
    TipsStore? store,
    DateTime Function()? clock,
    void Function(CareEvent)? onCare,
  })  : _store = store ?? const TipsStore(),
        _clock = clock ?? DateTime.now,
        _onCare = onCare;

  final TipsStore _store;
  final DateTime Function() _clock;
  final void Function(CareEvent)? _onCare;

  bool _isLoading = false;
  bool _disposed = false;
  Future<void>? _loadFuture;

  TipsSummary? _summary;
  AlacenaAnalysisResult? _lastResult;
  final Set<String> _doneIds = <String>{};
  Map<String, ChallengeProgress> _challengeProgress =
      <String, ChallengeProgress>{};

  bool get isLoading => _isLoading;

  TipsSummary? get summary => _summary;

  int get doneTipsCount =>
      _summary?.tips.where((tip) => tip.done).length ?? 0;

  List<Challenge> get challenges {
    final today = _formatDate(_clock());
    return [
      for (final challenge in defaultChallenges())
        _mergeChallenge(
          challenge,
          _challengeProgress[challenge.id],
          today,
        ),
    ];
  }

  Future<void> load() => _loadFuture ??= _performLoad();

  Future<void> _performLoad() async {
    _isLoading = true;
    _safeNotify();
    try {
      final done = await _store.loadDoneTipIds();
      _doneIds
        ..clear()
        ..addAll(done);
    } catch (_) {
      // Sin persistencia: se sigue solo en memoria.
    }
    try {
      _challengeProgress = Map<String, ChallengeProgress>.of(
        await _store.loadChallengeProgress(),
      );
    } catch (_) {
      // Sin persistencia: se sigue solo en memoria.
    }
    _applyDoneState();
    _isLoading = false;
    _safeNotify();
  }

  void updateResult(
    AlacenaAnalysisResult? result, {
    double kcalGoal = kDefaultKcalGoal,
    double wasteGoalKg = kDefaultWeeklyWasteGoalKg,
  }) {
    if (identical(result, _lastResult)) return;
    _lastResult = result;
    if (result == null) {
      _summary = null;
      _safeNotify();
      return;
    }
    final built = buildTipsSummary(
      result,
      kcalGoal: kcalGoal,
      wasteGoalKg: wasteGoalKg,
    );
    _summary = built.copyWith(
      tips: [
        for (final tip in built.tips)
          tip.copyWith(done: _doneIds.contains(tip.id)),
      ],
    );
    _safeNotify();
  }

  Future<void> toggleTip(String id) async {
    final wasDone = _doneIds.contains(id);
    if (wasDone) {
      _doneIds.remove(id);
    } else {
      _doneIds.add(id);
    }
    _applyDoneState();
    _safeNotify();
    // La mascota solo recibe cuidado al completar el tip, nunca al deshacerlo.
    if (!wasDone) _emitCare(TipDoneCare(id));
    try {
      await _store.saveDoneTipIds(Set<String>.of(_doneIds));
    } catch (_) {
      // Sin persistencia: se sigue solo en memoria.
    }
  }

  Future<void> markChallengeToday(String id) async {
    Challenge? base;
    for (final challenge in defaultChallenges()) {
      if (challenge.id == id) {
        base = challenge;
        break;
      }
    }
    if (base == null) return;

    final now = _clock();
    final today = _formatDate(now);
    final current = _challengeProgress[id] ?? const ChallengeProgress();
    if (current.lastDoneDate == today) return;
    if (current.progress >= base.target) return;

    final yesterday = _formatDate(
      DateTime(now.year, now.month, now.day - 1),
    );
    final streak = current.lastDoneDate == yesterday ? current.streak + 1 : 1;
    final nextProgress = current.progress + 1;
    _challengeProgress = {
      ..._challengeProgress,
      id: ChallengeProgress(
        progress: nextProgress,
        streak: streak,
        lastDoneDate: today,
      ),
    };
    _safeNotify();
    _emitCare(ChallengeDayCare(id));
    if (nextProgress >= base.target) {
      _emitCare(ChallengeCompletedCare(id));
    }
    try {
      await _store.saveChallengeProgress(
        Map<String, ChallengeProgress>.of(_challengeProgress),
      );
    } catch (_) {
      // Sin persistencia: se sigue solo en memoria.
    }
  }

  Future<void> resetChallenge(String id) async {
    if (_challengeProgress.remove(id) == null) return;
    _safeNotify();
    try {
      await _store.saveChallengeProgress(
        Map<String, ChallengeProgress>.of(_challengeProgress),
      );
    } catch (_) {
      // Sin persistencia: se sigue solo en memoria.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Challenge _mergeChallenge(
    Challenge base,
    ChallengeProgress? progress,
    String today,
  ) {
    final doneToday =
        progress != null && progress.lastDoneDate == today;
    return base.copyWith(
      progress: progress?.progress ?? 0,
      streak: progress?.streak ?? 0,
      doneToday: doneToday,
    );
  }

  void _applyDoneState() {
    final current = _summary;
    if (current == null) return;
    _summary = current.copyWith(
      tips: [
        for (final tip in current.tips)
          tip.copyWith(done: _doneIds.contains(tip.id)),
      ],
    );
  }


  void _emitCare(CareEvent event) {
    final callback = _onCare;
    if (callback == null) return;
    try {
      callback(event);
    } catch (_) {
      // Un fallo de la mascota nunca debe romper la experiencia de Tips.
    }
  }

  void _safeNotify() {
    if (_disposed) return;
    notifyListeners();
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
