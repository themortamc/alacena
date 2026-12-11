import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/apple_scaffold.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pressable.dart';
import '../../widgets/responsive_shell.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_pill.dart';
import 'data/food_repository.dart';
import 'domain/food_item.dart';
import 'food_detail_screen.dart';
import 'macro_calculator_screen.dart';
import 'pantry_coach_screen.dart';
import 'utils/nutrition_format.dart';

/// Portada del módulo Nutrición: buscador de alimentos individuales y acceso
/// a la calculadora personalizada de calorías y macros.
class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  static const _suggestions = [
    'Pollo',
    'Huevo',
    'Avena',
    'Salmón',
    'Lentejas',
    'Espinaca',
    'Aguacate',
    'Arroz integral',
  ];

  final _controller = TextEditingController();
  final _repository = FoodRepository.instance;
  String _query = '';
  late final List<FoodItem> _featured = _repository.featured();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyQuery(String value) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    setState(() => _query = value);
  }

  void _openFood(FoodItem food) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(builder: (_) => FoodDetailScreen(food: food)),
    );
  }

  void _openCalculator() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(builder: (_) => const MacroCalculatorScreen()),
    );
  }

  void _openPantryCoach() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(builder: (_) => const PantryCoachScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim();
    final results = query.isEmpty ? const <FoodItem>[] : _repository.search(query);

    return ResponsiveShell(
      child: AppleScaffold(
        title: 'Nutrición',
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Come con datos, no con dudas.',
                    style: AppText.title.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatThousands(_repository.count)} alimentos individuales '
                    'con macros, micronutrientes y beneficios.',
                    style: AppText.footnote,
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverToBoxAdapter(child: _buildSearchField()),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverToBoxAdapter(child: _buildPantryCoachCard()),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            sliver: SliverToBoxAdapter(child: _buildCalculatorCard()),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final term in _suggestions)
                    _SuggestionChip(
                      label: term,
                      onTap: () => _applyQuery(term),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(
                title: query.isEmpty ? 'Alimentos destacados' : 'Resultados',
                actionLabel: query.isEmpty ? null : 'Limpiar',
                onAction: query.isEmpty ? null : () => _applyQuery(''),
              ),
            ),
          ),
          if (query.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Text(
                  results.isEmpty
                      ? 'Sin coincidencias para “$query”.'
                      : 'Mostrando ${results.length} resultados para “$query”.',
                  style: AppText.footnote,
                ),
              ),
            ),
          if (query.isNotEmpty && results.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              sliver: SliverToBoxAdapter(
                child: EmptyState(
                  emoji: '🔎',
                  title: 'No encontramos ese alimento',
                  message: 'Prueba con una palabra más simple: pollo, arroz, '
                      'fresa, atún o aceite de oliva.',
                  actions: [
                    _SuggestionChip(
                      label: 'Ver destacados',
                      onTap: () => _applyQuery(''),
                    ),
                  ],
                ),
              ),
            ),
          if (query.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              sliver: SliverList.builder(
                itemCount: _featured.length,
                itemBuilder: (context, index) {
                  final food = _featured[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _FoodListTile(food: food, onTap: () => _openFood(food)),
                  );
                },
              ),
            )
          else if (results.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              sliver: SliverList.builder(
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final food = results[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _FoodListTile(food: food, onTap: () => _openFood(food)),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return GlassCard(
      strong: true,
      blur: false,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Icon(CupertinoIcons.search, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _controller,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              style: AppText.body,
              decoration: InputDecoration(
                hintText: 'Busca pollo, avena, salmón…',
                hintStyle: AppText.footnote,
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          if (_query.isNotEmpty)
            Pressable(
              onTap: () => _applyQuery(''),
              child: Padding(
                padding: EdgeInsets.all(6),
                child: Icon(CupertinoIcons.clear_circled_solid,
                    size: 18, color: AppColors.textTertiary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPantryCoachCard() {
    return Pressable(
      onTap: _openPantryCoach,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.card),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary.withValues(alpha: 0.16),
              AppColors.primary.withValues(alpha: 0.05),
            ],
          ),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text('🧺', style: TextStyle(fontSize: 24)),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Aprovecha tu despensa',
                          style: AppText.headline.copyWith(fontSize: 16),
                        ),
                      ),
                      if (_repository.count > 0)
                        StatusPill(
                          label: '${formatThousands(_repository.count)} alimentos',
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Qué comer primero según tus macros, tu dieta y lo que está '
                    'por vencer. También puedes escanear tu alacena.',
                    style: AppText.footnote.copyWith(height: 1.35),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(CupertinoIcons.chevron_right,
                size: 20, color: AppColors.primary),
          ],
        ),
      ),
    );
  }

  Widget _buildCalculatorCard() {
    return Pressable(
      onTap: _openCalculator,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.card),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF15803D), Color(0xFF22C55E)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x3315803D),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(CupertinoIcons.flame, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Calcula tus calorías',
                    style: AppText.headline.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Macros personalizados según tu peso, actividad y objetivo.',
                    style: AppText.footnote.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(CupertinoIcons.chevron_right, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.94,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: AppText.footnote.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _FoodListTile extends StatelessWidget {
  const _FoodListTile({required this.food, required this.onTap});

  final FoodItem food;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(food.category.emoji, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.nameEs,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headline.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 3),
                Text(
                  '${food.category.label} · '
                  'P ${food.protein.round()} · C ${food.carbs.round()} · F ${food.fat.round()}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${food.kcal.round()}', style: AppText.headline),
              Text('kcal / 100 g', style: AppText.caption),
            ],
          ),
        ],
      ),
    );
  }
}
