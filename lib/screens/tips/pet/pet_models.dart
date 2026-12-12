/// Modelos de dominio de la mascota Brote. Este archivo no depende de Flutter.

enum PetMood { marchito, decaido, normal, feliz, radiante }

enum AccessorySlot { head, face, neck, background }

sealed class UnlockRule {
  const UnlockRule();
}

final class ChallengeCompletedRule extends UnlockRule {
  const ChallengeCompletedRule(this.challengeId);
  final String challengeId;
}

final class BestStreakRule extends UnlockRule {
  const BestStreakRule(this.days);
  final int days;
}

final class TipsDoneRule extends UnlockRule {
  const TipsDoneRule(this.count);
  final int count;
}

final class ChallengeDaysRule extends UnlockRule {
  const ChallengeDaysRule(this.count);
  final int count;
}

class Accessory {
  const Accessory({
    required this.id,
    required this.name,
    required this.slot,
    required this.rule,
    required this.unlockHint,
  });

  final String id;
  final String name;
  final String unlockHint;
  final AccessorySlot slot;
  final UnlockRule rule;
}

sealed class CareEvent {
  const CareEvent();
}

final class TipDoneCare extends CareEvent {
  const TipDoneCare(this.tipId);
  final String tipId;
}

final class ChallengeDayCare extends CareEvent {
  const ChallengeDayCare(this.challengeId);
  final String challengeId;
}

final class ChallengeCompletedCare extends CareEvent {
  const ChallengeCompletedCare(this.challengeId);
  final String challengeId;
}

class PetState {
  const PetState({
    this.name = 'Brote',
    this.baseVitality = 50,
    this.lastCareDate,
    this.careStreak = 0,
    this.bestStreak = 0,
    this.pointsToday = 0,
    this.creditDate,
    this.creditedKeys = const <String>{},
    this.totalTipsDone = 0,
    this.totalChallengeDays = 0,
    this.completedChallenges = const <String>{},
    this.unlocked = const <String>{},
    this.equipped = const <AccessorySlot, String>{},
  });

  final String name;
  final int baseVitality;
  final String? lastCareDate;
  final int careStreak;
  final int bestStreak;
  final int pointsToday;
  final String? creditDate;
  final Set<String> creditedKeys;
  final int totalTipsDone;
  final int totalChallengeDays;
  final Set<String> completedChallenges;
  final Set<String> unlocked;
  final Map<AccessorySlot, String> equipped;

  PetState copyWith({
    String? name,
    int? baseVitality,
    String? lastCareDate,
    bool clearLastCareDate = false,
    int? careStreak,
    int? bestStreak,
    int? pointsToday,
    String? creditDate,
    bool clearCreditDate = false,
    Set<String>? creditedKeys,
    int? totalTipsDone,
    int? totalChallengeDays,
    Set<String>? completedChallenges,
    Set<String>? unlocked,
    Map<AccessorySlot, String>? equipped,
  }) {
    return PetState(
      name: name ?? this.name,
      baseVitality: (baseVitality ?? this.baseVitality).clamp(0, 100).toInt(),
      lastCareDate: clearLastCareDate ? null : (lastCareDate ?? this.lastCareDate),
      careStreak: careStreak ?? this.careStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      pointsToday: pointsToday ?? this.pointsToday,
      creditDate: clearCreditDate ? null : (creditDate ?? this.creditDate),
      creditedKeys: creditedKeys ?? this.creditedKeys,
      totalTipsDone: totalTipsDone ?? this.totalTipsDone,
      totalChallengeDays: totalChallengeDays ?? this.totalChallengeDays,
      completedChallenges: completedChallenges ?? this.completedChallenges,
      unlocked: unlocked ?? this.unlocked,
      equipped: equipped ?? this.equipped,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': 1,
        'name': name,
        'baseVitality': baseVitality,
        'lastCareDate': lastCareDate,
        'careStreak': careStreak,
        'bestStreak': bestStreak,
        'pointsToday': pointsToday,
        'creditDate': creditDate,
        'creditedKeys': creditedKeys.toList()..sort(),
        'totalTipsDone': totalTipsDone,
        'totalChallengeDays': totalChallengeDays,
        'completedChallenges': completedChallenges.toList()..sort(),
        'unlocked': unlocked.toList()..sort(),
        'equipped': {
          for (final entry in equipped.entries) entry.key.name: entry.value,
        },
      };

  /// Acepta datos antiguos, tipos inesperados y claves desconocidas.
  factory PetState.fromJson(Map<String, dynamic> json) {
    final rawEquipped = json['equipped'];
    final equipped = <AccessorySlot, String>{};
    if (rawEquipped is Map) {
      for (final entry in rawEquipped.entries) {
        if (entry.key is! String || entry.value is! String) continue;
        for (final slot in AccessorySlot.values) {
          if (slot.name == entry.key) {
            final id = (entry.value as String).trim();
            if (id.isNotEmpty) equipped[slot] = id;
            break;
          }
        }
      }
    }

    final rawName = json['name'];
    final cleanName = rawName is String ? rawName.trim() : '';
    final name = cleanName.isNotEmpty
        ? (cleanName.length > 16 ? cleanName.substring(0, 16) : cleanName)
        : 'Brote';

    return PetState(
      name: name,
      baseVitality: _safeInt(json['baseVitality'], 50).clamp(0, 100).toInt(),
      lastCareDate: _safeString(json['lastCareDate']),
      careStreak: _safeInt(json['careStreak']).clamp(0, 100000).toInt(),
      bestStreak: _safeInt(json['bestStreak']).clamp(0, 100000).toInt(),
      pointsToday: _safeInt(json['pointsToday']).clamp(0, 30).toInt(),
      creditDate: _safeString(json['creditDate']),
      creditedKeys: _safeStringSet(json['creditedKeys']),
      totalTipsDone: _safeInt(json['totalTipsDone']).clamp(0, 10000000).toInt(),
      totalChallengeDays:
          _safeInt(json['totalChallengeDays']).clamp(0, 10000000).toInt(),
      completedChallenges: _safeStringSet(json['completedChallenges']),
      unlocked: _safeStringSet(json['unlocked']),
      equipped: equipped,
    );
  }
}

class CareResult {
  const CareResult(this.state, this.gained, this.newlyUnlocked);

  final PetState state;
  final int gained;
  final List<String> newlyUnlocked;
}

int _safeInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

String? _safeString(Object? value) {
  if (value is! String) return null;
  final result = value.trim();
  return result.isEmpty ? null : result;
}

Set<String> _safeStringSet(Object? value) {
  if (value is! Iterable) return <String>{};
  return <String>{
    for (final item in value)
      if (item is String && item.trim().isNotEmpty) item.trim(),
  };
}
