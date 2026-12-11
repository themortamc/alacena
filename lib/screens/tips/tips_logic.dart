import 'package:alacena/services/services.dart';
import 'package:alacena/screens/tips/tips_models.dart';

const double kDefaultKcalGoal = 2000;
const double kDefaultWeeklyWasteGoalKg = 2.0;
const int kExpiringSoonDays = 3;

const Set<String> _stopwords = {
  'con', 'del', 'las', 'los', 'una', 'para', 'fresca', 'fresco', 'cocida', 'cocido',
};

TipsSummary buildTipsSummary(
  AlacenaAnalysisResult result, {
  double kcalGoal = kDefaultKcalGoal,
  double wasteGoalKg = kDefaultWeeklyWasteGoalKg,
}) {
  final ingredients = result.ingredients;
  final mealTokens = <String>{
    for (final meal in result.meals)
      for (final ingredient in meal.ingredients) ..._tokens(ingredient),
  };
  final usedCount = ingredients
      .where((ingredient) => _tokens(ingredient.name).any(mealTokens.contains))
      .length;
  final total = ingredients.length;
  final kcal = result.dailyNutrition.kcal;
  final waste = result.wasteAvoidedKg;
  final hasIngredients = total > 0;

  final rings = <RingMetric>[
    RingMetric(
      kind: RingKind.aprovechados,
      label: 'Ingredientes aprovechados',
      progress: hasIngredients ? _ratio(usedCount, total) : 0,
      valueText: hasIngredients ? '$usedCount de $total' : 'Sin datos',
      caption: result.mode == ScanMode.pantry
          ? 'de lo que tienes en casa'
          : 'de los ingredientes del plato',
    ),
    RingMetric(
      kind: RingKind.meta,
      label: 'Meta nutricional',
      progress: _ratio(kcal, kcalGoal),
      valueText: '$kcal kcal',
      caption: 'de ${_number(kcalGoal)} kcal diarias',
    ),
    RingMetric(
      kind: RingKind.ahorro,
      label: 'Ahorro',
      progress: _ratio(waste, wasteGoalKg),
      valueText: '${waste.toStringAsFixed(1)} kg',
      caption: 'evitados · meta ${wasteGoalKg.toStringAsFixed(1)} kg',
    ),
  ];

  final tips = <TipItem>[];
  final seenIds = <String, int>{};
  String uniqueId(String baseId) {
    final occurrence =
        seenIds.update(baseId, (count) => count + 1, ifAbsent: () => 0);
    return occurrence == 0 ? baseId : '$baseId:$occurrence';
  }

  for (final ingredient in ingredients) {
    final days = ingredient.expiresInDays;
    if (days == null || days > kExpiringSoonDays) continue;
    final expired = days < 0;
    final detail = expired
        ? 'Ya venció, revisa si sigue en buen estado · ${ingredient.quantity}'
        : days == 0
        ? 'Vence hoy · ${ingredient.quantity}'
        : days == 1
        ? 'Vence mañana · ${ingredient.quantity}'
        : 'Vence en $days días · ${ingredient.quantity}';
    tips.add(TipItem(
      id: uniqueId('exp:${_slug(ingredient.name)}'),
      title: 'Usa primero: ${ingredient.name}',
      detail: detail,
      category: expired ? TipCategory.conservar : TipCategory.aprovechar,
      urgency: days <= 1 ? TipUrgency.alta : TipUrgency.media,
    ));
  }

  for (final text in result.zeroWasteTips) {
    final title = text.trim();
    if (title.isEmpty) continue;
    final slug = _slug(title);
    final truncatedSlug = slug
        .substring(0, slug.length.clamp(0, 48).toInt())
        .replaceAll(RegExp(r'-+$'), '');
    final baseId = 'tip:$truncatedSlug';
    final id = uniqueId(baseId);
    final normalized = _normalize(title);
    final category = RegExp(r'guard|conserv|refriger|congel|herm.tic').hasMatch(normalized)
        ? TipCategory.conservar
        : RegExp(r'sobra|reutiliz|resto|tallo|c.scara|caldo').hasMatch(normalized)
        ? TipCategory.reutilizar
        : TipCategory.aprovechar;
    tips.add(TipItem(
      id: id,
      title: title,
      category: category,
      urgency: TipUrgency.baja,
    ));
  }

  final orderedTips = tips.indexed.toList()
    ..sort((a, b) {
      final urgencyOrder = _urgencyRank(a.$2.urgency).compareTo(
        _urgencyRank(b.$2.urgency),
      );
      return urgencyOrder == 0 ? a.$1.compareTo(b.$1) : urgencyOrder;
    });
  return TipsSummary(
    headline: hasIngredients
        ? 'Aprovechas $usedCount de $total ingredientes'
        : 'Aún no hay ingredientes para aprovechar',
    rings: rings,
    tips: List.unmodifiable(orderedTips.take(8).map((entry) => entry.$2)),
  );
}

List<Challenge> defaultChallenges() => const [
  Challenge(
    id: 'sin-desperdicio-3',
    title: '3 días sin tirar comida',
    description: 'Aprovecha lo que tienes durante tres días.',
    target: 3,
  ),
  Challenge(
    id: 'usa-lo-que-vence',
    title: 'Usa 3 ingredientes por vencer',
    description: 'Prepara algo con tres ingredientes próximos a vencer.',
    target: 3,
  ),
  Challenge(
    id: 'sobras-renovadas',
    title: 'Convierte sobras en un plato nuevo',
    description: 'Dale una nueva vida a lo que sobró de otra comida.',
    target: 2,
  ),
  Challenge(
    id: 'semana-cero',
    title: 'Semana cero desperdicio',
    description: 'Completa siete días aprovechando tus alimentos.',
    target: 7,
  ),
];

double _ratio(num value, num goal) =>
    goal <= 0 ? 0 : (value / goal).clamp(0.0, 1.0).toDouble();

String _number(double value) =>
    value == value.roundToDouble() ? value.toInt().toString() : '$value';

int _urgencyRank(TipUrgency urgency) => switch (urgency) {
  TipUrgency.alta => 0,
  TipUrgency.media => 1,
  TipUrgency.baja => 2,
};

Set<String> _tokens(String value) => _normalize(value)
    .split(RegExp(r'[^a-z]+'))
    .where((token) => token.length >= 3 && !_stopwords.contains(token))
    .map((token) => token.length > 3 && token.endsWith('s')
        ? token.substring(0, token.length - 1)
        : token)
    .toSet();

String _normalize(String value) {
  var normalized = value.toLowerCase();
  const replacements = {
    'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n',
  };
  for (final entry in replacements.entries) {
    normalized = normalized.replaceAll(entry.key, entry.value);
  }
  return normalized;
}

String _slug(String value) => _normalize(value)
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');
