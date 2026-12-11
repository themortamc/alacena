import '../../../models/models.dart';

/// Comidas registradas por día.
abstract class MealLogRepository {
  Future<List<MealEntry>> mealsFor(DateTime day, {required bool includeDemo});
}

/// Hasta que exista el registro real de comidas (lo alimentará el escaneo de
/// platos de capture/nutrition) solo hay comidas de ejemplo, visibles cuando
/// los datos de demostración están activos.
class MockMealLogRepository implements MealLogRepository {
  const MockMealLogRepository({this.clock = DateTime.now});

  final DateTime Function() clock;

  @override
  Future<List<MealEntry>> mealsFor(DateTime day, {required bool includeDemo}) async {
    if (!includeDemo) return const [];
    final today = clock();
    final d = DateTime(day.year, day.month, day.day);
    final t = DateTime(today.year, today.month, today.day);
    if (d.isAfter(t)) return const [];
    return Mocks.mealsFor(day);
  }
}
