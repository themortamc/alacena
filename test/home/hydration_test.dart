import 'package:alacena/screens/home/hydration/hydration_cubit.dart';
import 'package:alacena/screens/home/hydration/hydration_reminders.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('suma vasos, no baja de 0 y se guarda', () async {
    final c = HydrationCubit();
    await c.add(250);
    await c.add(250);
    expect(c.state, 500);
    await c.add(-1000);
    expect(c.state, 0);
    await c.add(250);

    final reloaded = HydrationCubit();
    await reloaded.load();
    expect(reloaded.state, 250);
  });

  test('un dato corrupto no rompe la carga', () async {
    SharedPreferences.setMockInitialValues({'alacena_hydration_v1': 'no-json'});
    final c = HydrationCubit();
    await c.load();
    expect(c.state, 0);
  });

  test('horas de recordatorio entre 8 y 22', () {
    expect(HydrationReminders.hoursFor(2), [8, 10, 12, 14, 16, 18, 20, 22]);
    expect(HydrationReminders.hoursFor(4), [8, 12, 16, 20]);
  });
}
