import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

const String _doneKey = 'alacena_tips_done_v1';
const String _challengesKey = 'alacena_tips_challenges_v1';
const int _maxDoneIds = 200;

class ChallengeProgress {
  const ChallengeProgress({
    this.progress = 0,
    this.streak = 0,
    this.lastDoneDate,
  });

  final int progress;
  final int streak;
  final String? lastDoneDate;

  Map<String, dynamic> toJson() => {
    'progress': progress,
    'streak': streak,
    'lastDoneDate': lastDoneDate,
  };

  factory ChallengeProgress.fromJson(Map<String, dynamic> j) =>
      ChallengeProgress(
        progress: _asInt(j['progress']),
        streak: _asInt(j['streak']),
        lastDoneDate: j['lastDoneDate'] is String
            ? j['lastDoneDate'] as String
            : null,
      );
}

class TipsStore {
  const TipsStore();

  Future<Set<String>> loadDoneTipIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_doneKey) ?? const <String>[];
      final recent = stored.length > _maxDoneIds
          ? stored.sublist(stored.length - _maxDoneIds)
          : stored;
      return Set<String>.of(recent);
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> saveDoneTipIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final list = ids.toList(growable: false);
    final recent = list.length > _maxDoneIds
        ? list.sublist(list.length - _maxDoneIds)
        : list;
    await prefs.setStringList(_doneKey, recent);
  }

  Future<Map<String, ChallengeProgress>> loadChallengeProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_challengesKey);
      if (raw == null || raw.isEmpty) return <String, ChallengeProgress>{};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, ChallengeProgress>{};
      final result = <String, ChallengeProgress>{};
      decoded.forEach((key, value) {
        if (key is String && value is Map) {
          result[key] = ChallengeProgress.fromJson(
            Map<String, dynamic>.from(value),
          );
        }
      });
      return result;
    } catch (_) {
      return <String, ChallengeProgress>{};
    }
  }

  Future<void> saveChallengeProgress(
    Map<String, ChallengeProgress> progress,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode({
      for (final entry in progress.entries) entry.key: entry.value.toJson(),
    });
    await prefs.setString(_challengesKey, encoded);
  }
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
