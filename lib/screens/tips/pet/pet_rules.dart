import 'package:alacena/screens/tips/pet/pet_models.dart';

const int kStartVitality = 50;
const int kGraceDays = 1;
const int kDecayPerDay = 8;
const int kMaxDecay = 48;
const int kDailyCarePointCap = 30;
const int kTipPoints = 4;
const int kChallengeDayPoints = 10;
const int kChallengePoints = 15;

const List<Accessory> kAccessoryCatalog = <Accessory>[
  Accessory(
    id: 'chef_hat',
    name: 'Gorro de chef',
    slot: AccessorySlot.head,
    rule: ChallengeCompletedRule('sin-desperdicio-3'),
    unlockHint: 'Completa «3 días sin tirar comida»',
  ),
  Accessory(
    id: 'leaf_crown',
    name: 'Corona de hojas',
    slot: AccessorySlot.head,
    rule: ChallengeCompletedRule('semana-cero'),
    unlockHint: 'Completa «Semana cero desperdicio»',
  ),
  Accessory(
    id: 'sunglasses',
    name: 'Lentes de sol',
    slot: AccessorySlot.face,
    rule: ChallengeCompletedRule('sobras-renovadas'),
    unlockHint: 'Completa «Convierte sobras en un plato nuevo»',
  ),
  Accessory(
    id: 'round_glasses',
    name: 'Lentes redondos',
    slot: AccessorySlot.face,
    rule: TipsDoneRule(10),
    unlockHint: 'Completa 10 tips',
  ),
  Accessory(
    id: 'scarf',
    name: 'Bufanda',
    slot: AccessorySlot.neck,
    rule: ChallengeCompletedRule('usa-lo-que-vence'),
    unlockHint: 'Completa «Usa 3 ingredientes por vencer»',
  ),
  Accessory(
    id: 'bow_tie',
    name: 'Moño',
    slot: AccessorySlot.neck,
    rule: BestStreakRule(3),
    unlockHint: 'Cuida a Brote 3 días seguidos',
  ),
  Accessory(
    id: 'bg_kitchen',
    name: 'Fondo cocina',
    slot: AccessorySlot.background,
    rule: BestStreakRule(5),
    unlockHint: 'Cuida a Brote 5 días seguidos',
  ),
  Accessory(
    id: 'bg_garden',
    name: 'Fondo huerto',
    slot: AccessorySlot.background,
    rule: ChallengeDaysRule(10),
    unlockHint: 'Marca retos en 10 días distintos',
  ),
];

String dateKey(DateTime d) {
  final local = d.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

int daysBetween(String fromKey, String toKey) {
  final from = _parseKey(fromKey);
  final to = _parseKey(toKey);
  if (from == null || to == null) return 0;
  return to.difference(from).inDays;
}

DateTime? _parseKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
}

PetMood moodFor(int vitality) {
  if (vitality < 20) return PetMood.marchito;
  if (vitality < 40) return PetMood.decaido;
  if (vitality < 60) return PetMood.normal;
  if (vitality < 80) return PetMood.feliz;
  return PetMood.radiante;
}

int vitalityOn(PetState s, DateTime today) {
  final last = s.lastCareDate;
  if (last == null) return s.baseVitality.clamp(0, 100).toInt();
  final elapsed = daysBetween(last, dateKey(today));
  final missed = elapsed - kGraceDays;
  if (missed <= 0) return s.baseVitality.clamp(0, 100).toInt();
  final decay = (kDecayPerDay * missed).clamp(0, kMaxDecay).toInt();
  return (s.baseVitality - decay).clamp(0, 100).toInt();
}

int careStreakOn(PetState s, DateTime today) {
  final last = s.lastCareDate;
  if (last == null) return 0;
  final elapsed = daysBetween(last, dateKey(today));
  if (elapsed > kGraceDays) return 0;
  return s.careStreak;
}

CareResult applyCare(PetState s, CareEvent e, DateTime today) {
  final todayKey = dateKey(today);
  final isNewCreditDay = s.creditDate != todayKey;
  final creditedKeys = isNewCreditDay
      ? <String>{}
      : Set<String>.of(s.creditedKeys);
  final pointsToday = isNewCreditDay ? 0 : s.pointsToday;
  final key = _careKey(e);

  if (creditedKeys.contains(key)) {
    return CareResult(s, 0, const <String>[]);
  }

  var earned = 0;
  var cappedEarned = 0;
  var earnedOutsideCap = 0;
  final completedChallenges = Set<String>.of(s.completedChallenges);
  var totalTipsDone = s.totalTipsDone;
  var totalChallengeDays = s.totalChallengeDays;
  // creditedKeys contiene solo eventos del día actual; basta comprobar si
  // ya se registró alguna marca de reto para contar este día una sola vez.
  final firstChallengeDayToday = e is ChallengeDayCare &&
      !creditedKeys.any((creditedKey) => creditedKey.startsWith('day:'));

  switch (e) {
    case TipDoneCare():
      earned = kTipPoints;
      totalTipsDone += 1;
      break;
    case ChallengeDayCare():
      earned = kChallengeDayPoints;
      if (firstChallengeDayToday) totalChallengeDays += 1;
      break;
    case ChallengeCompletedCare(:final challengeId):
      if (!completedChallenges.contains(challengeId)) {
        completedChallenges.add(challengeId);
        earnedOutsideCap = kChallengePoints;
      }
      break;
  }

  if (earned > 0) {
    final room = (kDailyCarePointCap - pointsToday)
        .clamp(0, kDailyCarePointCap)
        .toInt();
    cappedEarned = earned < room ? earned : room;
  }
  final gained = cappedEarned + earnedOutsideCap;

  // Racha: un cuidado siempre cuenta al menos como el día 1. Una mascota
  // nueva nace con lastCareDate = hoy y careStreak = 0; su primer cuidado
  // del mismo día debe dejar la racha en 1, no en 0.
  final elapsed = s.lastCareDate == null
      ? null
      : daysBetween(s.lastCareDate!, todayKey);
  final int streak;
  if (elapsed == null || elapsed > kGraceDays) {
    streak = 1;
  } else if (elapsed <= 0) {
    streak = s.careStreak < 1 ? 1 : s.careStreak;
  } else {
    streak = (s.careStreak < 1 ? 0 : s.careStreak) + 1;
  }
  final bestStreak = streak > s.bestStreak ? streak : s.bestStreak;

  final vitality = (vitalityOn(s, today) + gained).clamp(0, 100).toInt();

  var next = s.copyWith(
    baseVitality: vitality,
    lastCareDate: todayKey,
    careStreak: streak,
    bestStreak: bestStreak,
    pointsToday: pointsToday + cappedEarned,
    creditDate: todayKey,
    creditedKeys: <String>{...creditedKeys, key},
    totalTipsDone: totalTipsDone,
    totalChallengeDays: totalChallengeDays,
    completedChallenges: completedChallenges,
  );

  final newlyUnlocked = evaluateUnlocks(next);
  if (newlyUnlocked.isNotEmpty) {
    next = next.copyWith(
      unlocked: <String>{
        ...next.unlocked,
        for (final accessory in newlyUnlocked) accessory.id,
      },
    );
  }

  return CareResult(
    next,
    gained,
    List<String>.unmodifiable(newlyUnlocked.map((accessory) => accessory.id)),
  );
}

String _careKey(CareEvent event) => switch (event) {
  TipDoneCare(:final tipId) => 'tip:$tipId',
  ChallengeDayCare(:final challengeId) => 'day:$challengeId',
  ChallengeCompletedCare(:final challengeId) => 'done:$challengeId',
};

bool _ruleMet(UnlockRule rule, PetState s) => switch (rule) {
  ChallengeCompletedRule(:final challengeId) => s.completedChallenges.contains(
    challengeId,
  ),
  BestStreakRule(:final days) => s.bestStreak >= days,
  TipsDoneRule(:final count) => s.totalTipsDone >= count,
  ChallengeDaysRule(:final count) => s.totalChallengeDays >= count,
};

List<Accessory> evaluateUnlocks(PetState s) {
  final result = <Accessory>[];
  for (final accessory in kAccessoryCatalog) {
    if (s.unlocked.contains(accessory.id)) continue;
    if (_ruleMet(accessory.rule, s)) result.add(accessory);
  }
  return List<Accessory>.unmodifiable(result);
}

PetState equip(PetState s, String accessoryId) {
  if (!s.unlocked.contains(accessoryId)) return s;
  Accessory? accessory;
  for (final candidate in kAccessoryCatalog) {
    if (candidate.id == accessoryId) {
      accessory = candidate;
      break;
    }
  }
  if (accessory == null) return s;
  final equipped = Map<AccessorySlot, String>.of(s.equipped);
  equipped[accessory.slot] = accessory.id;
  return s.copyWith(equipped: equipped);
}

PetState unequip(PetState s, AccessorySlot slot) {
  if (!s.equipped.containsKey(slot)) return s;
  final equipped = Map<AccessorySlot, String>.of(s.equipped)..remove(slot);
  return s.copyWith(equipped: equipped);
}

String moodMessage(PetMood mood) => switch (mood) {
  PetMood.marchito =>
    'Me siento sin fuerzas… un tip hoy y empiezo a recuperarme',
  PetMood.decaido => 'Hoy estoy bajito; un reto pequeño me dará ánimo',
  PetMood.normal => 'Voy bien. Un tip más y me pongo contento',
  PetMood.feliz => '¡Me siento bien! Gracias por cuidarme',
  PetMood.radiante => '¡Estoy radiante! Seguimos cuidando juntos',
};
