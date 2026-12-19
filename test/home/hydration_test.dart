import 'package:alacena/screens/home/hydration/hydration_cubit.dart';
import 'package:alacena/screens/home/hydration/hydration_reminders.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('suma vasos, no baja de 0 y se guarda', () async {
    final today = DateTime.now();
    final c = HydrationCubit();
    await c.add(250);
    await c.add(250);
    expect(c.on(today), 500);
    await c.add(-1000);
    expect(c.on(today), 0);
    await c.add(250);

    final reloaded = HydrationCubit();
    await reloaded.load();
    expect(reloaded.on(today), 250);
  });

  test('cada día tiene su agua y se puede corregir un día pasado', () async {
    final today = DateTime.now();
    final ayer = today.subtract(const Duration(days: 1));
    final c = HydrationCubit();
    await c.add(500);
    await c.add(750, day: ayer);
    expect(c.on(today), 500);
    expect(c.on(ayer), 750);
    final reloaded = HydrationCubit()..load();
    await Future<void>.delayed(Duration.zero);
    expect(reloaded.on(ayer), 750);
  });

  test('guarda solo los últimos ${HydrationCubit.keepDays} días', () async {
    final today = DateTime.now();
    final c = HydrationCubit();
    for (var i = 0; i < 40; i++) {
      await c.add(250, day: today.subtract(Duration(days: i)));
    }
    expect(c.state, hasLength(HydrationCubit.keepDays));
    expect(c.on(today), 250);
    expect(c.on(today.subtract(const Duration(days: 39))), 0);
  });

  test('un dato corrupto no rompe la carga', () async {
    SharedPreferences.setMockInitialValues({'alacena_hydration_v1': 'no-json'});
    final c = HydrationCubit();
    await c.load();
    expect(c.on(DateTime.now()), 0);
  });

  test('horas de recordatorio entre 8 y 22', () {
    expect(HydrationReminders.hoursFor(2), [8, 10, 12, 14, 16, 18, 20, 22]);
    expect(HydrationReminders.hoursFor(4), [8, 12, 16, 20]);
  });
}
