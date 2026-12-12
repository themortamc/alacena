import 'package:flutter_test/flutter_test.dart';
import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/pet_rules.dart';

DateTime _day(int day) => DateTime(2026, 12, day);

void main() {
  group('Pet rules', () {
    test('A: aplica un día de gracia y decae 8 puntos por día', () {
      const state = PetState(lastCareDate: '2026-12-10');
      final values = [
        for (var day = 10; day <= 20; day++) vitalityOn(state, _day(day)),
      ];
      expect(values, [50, 50, 42, 34, 26, 18, 10, 2, 2, 2, 2]);
    });

    test('B: nueve tips distintos respetan el tope diario de 30', () {
      var state = PetState(lastCareDate: dateKey(_day(10)));
      final gains = <int>[];
      for (var i = 0; i < 9; i++) {
        final result = applyCare(state, TipDoneCare('tip-$i'), _day(10));
        state = result.state;
        gains.add(result.gained);
      }
      expect(gains, [4, 4, 4, 4, 4, 4, 4, 2, 0]);
      expect(state.baseVitality, 80);
      expect(state.pointsToday, 30);
      final duplicate = applyCare(state, const TipDoneCare('tip-0'), _day(10));
      expect(duplicate.gained, 0);
      expect(identical(duplicate.state, state), isTrue);
    });

    test('C: cuatro marcas de reto suman 10, 10, 10 y 0', () {
      var state = PetState(lastCareDate: dateKey(_day(10)));
      final values = <int>[];
      for (final id in ['a', 'b', 'c', 'd']) {
        final result = applyCare(state, ChallengeDayCare(id), _day(10));
        state = result.state;
        values.add(state.baseVitality);
      }
      expect(values, [60, 70, 80, 80]);
    });

    test('solo cuenta una vez cada día para el desbloqueo del huerto', () {
      var state = PetState(lastCareDate: dateKey(_day(10)));
      state = applyCare(state, const ChallengeDayCare('reto-a'), _day(10)).state;
      state = applyCare(state, const ChallengeDayCare('reto-b'), _day(10)).state;
      expect(state.totalChallengeDays, 1);

      state = applyCare(state, const ChallengeDayCare('reto-c'), _day(11)).state;
      expect(state.totalChallengeDays, 2);
      for (var day = 12; day <= 19; day++) {
        state = applyCare(
          state,
          ChallengeDayCare('reto-$day'),
          _day(day),
        ).state;
      }
      expect(state.totalChallengeDays, 10);
      expect(state.unlocked, contains('bg_garden'));
    });

    test('D: racha de cuidado, día de gracia y mejor racha', () {
      var state = PetState(lastCareDate: dateKey(_day(9)));
      for (var day = 10; day <= 12; day++) {
        state = applyCare(state, const TipDoneCare('cuidado'), _day(day)).state;
        expect(careStreakOn(state, _day(day)), day - 9);
      }
      expect(state.unlocked, contains('bow_tie'));
      expect(careStreakOn(state, _day(13)), 3);
      expect(careStreakOn(state, _day(14)), 0);
      state = applyCare(state, const TipDoneCare('nuevo-cuidado'), _day(14)).state;
      expect(state.careStreak, 1);
      expect(state.bestStreak, 3);
    });

    test('E: tres días de reto y completar reto suman 45 una sola vez', () {
      var state = PetState(lastCareDate: dateKey(_day(10)));
      for (final id in ['sin-desperdicio-3', 'usa-lo-que-vence', 'sobras-renovadas']) {
        state = applyCare(state, ChallengeDayCare(id), _day(10)).state;
      }
      final completed = applyCare(
        state,
        const ChallengeCompletedCare('sin-desperdicio-3'),
        _day(10),
      );
      state = completed.state;
      expect(state.baseVitality, 95);
      expect(completed.gained, 15);
      expect(state.unlocked, contains('chef_hat'));
      final again = applyCare(
        state,
        const ChallengeCompletedCare('sin-desperdicio-3'),
        _day(10),
      );
      expect(again.gained, 0);
      expect(again.state.baseVitality, 95);
    });

    test('F: recupera 30 puntos por día hasta llegar a 100', () {
      var state = const PetState(lastCareDate: '2026-12-10');
      final values = <int>[];
      for (var day = 20; day <= 23; day++) {
        final date = _day(day);
        expect(vitalityOn(state, date), day == 20 ? 2 : values.last);
        for (var i = 0; i < 7; i++) {
          state = applyCare(state, TipDoneCare('d$day-tip$i'), date).state;
        }
        state = applyCare(state, ChallengeDayCare('d$day-challenge'), date).state;
        values.add(state.baseVitality);
      }
      expect(values, [32, 62, 92, 100]);
    });

    test('G: daysBetween usa días de calendario y cruza año', () {
      expect(daysBetween('2026-03-08', '2026-03-09'), 1);
      expect(daysBetween('2026-12-31', '2027-01-01'), 1);
    });

    test('H: el décimo tip desbloquea lentes redondos', () {
      var state = PetState(lastCareDate: dateKey(_day(10)));
      for (var i = 0; i < 10; i++) {
        state = applyCare(state, TipDoneCare('tip-$i'), _day(10)).state;
      }
      expect(state.totalTipsDone, 10);
      expect(state.unlocked, contains('round_glasses'));
    });

    test('fromJson tolera basura, valores incorrectos y claves desconocidas', () {
      final state = PetState.fromJson({
        'name': 42,
        'baseVitality': 'no-numérico',
        'lastCareDate': false,
        'careStreak': '7',
        'bestStreak': -8,
        'pointsToday': 99,
        'creditedKeys': ['ok', 4, null],
        'completedChallenges': 'no-es-lista',
        'unlocked': ['chef_hat', 7],
        'equipped': {'head': 'chef_hat', 'face': 12, 'unknown': 'x'},
        'unknownField': {'anything': true},
      });
      expect(state.name, 'Brote');
      expect(state.baseVitality, 50);
      expect(state.lastCareDate, isNull);
      expect(state.careStreak, 7);
      expect(state.bestStreak, 0);
      expect(state.pointsToday, 30);
      expect(state.creditedKeys, {'ok'});
      expect(state.unlocked, {'chef_hat'});
      expect(state.equipped, {AccessorySlot.head: 'chef_hat'});
    });

    test('moodFor y moodMessage cubren los cinco estados', () {
      expect(moodFor(0), PetMood.marchito);
      expect(moodFor(20), PetMood.decaido);
      expect(moodFor(40), PetMood.normal);
      expect(moodFor(60), PetMood.feliz);
      expect(moodFor(80), PetMood.radiante);
      for (final mood in PetMood.values) {
        expect(moodMessage(mood).length, lessThanOrEqualTo(70));
      }
    });
  });
}
