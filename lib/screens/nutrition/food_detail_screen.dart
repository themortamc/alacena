import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/nutrition.dart';
import '../../theme/app_theme.dart';
import '../../widgets/apple_scaffold.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pressable.dart';
import '../../widgets/quantity_stepper.dart';
import '../../widgets/responsive_shell.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_pill.dart';
import 'domain/benefit_engine.dart';
import 'domain/food_item.dart';

/// Ficha de un alimento: macros, porción ajustable, beneficios explicados y
/// micronutrientes con su porcentaje de referencia diaria.
class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({super.key, required this.food});

  final FoodItem food;

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  static const _quickGrams = [50.0, 100.0, 150.0, 200.0, 250.0];

  double _grams = 100;
  late final FoodBenefitReport _report =
      const BenefitEngine().analyze(widget.food);

  FoodItem get food => widget.food;

  Macros _macrosFor(double grams) {
    final factor = grams / 100;
    return Macros(
      kcal: (food.kcal * factor).round(),
      protein: (food.protein * factor).round(),
      carbs: (food.carbs * factor).round(),
      fat: (food.fat * factor).round(),
    );
  }

  void _setGrams(double value) {
    setState(() => _grams = value.clamp(10, 1000));
  }

  @override
  Widget build(BuildContext context) {
    final plan = _macrosFor(_grams);

    return ResponsiveShell(
      child: AppleScaffold(
        title: food.nameEs,
        previousPageTitle: 'Nutrición',
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            sliver: SliverToBoxAdapter(child: _buildHeader()),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverToBoxAdapter(child: _buildPortionCard(plan)),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            sliver: SliverToBoxAdapter(child: const SectionHeader(title: 'Beneficios')),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverList.builder(
              itemCount: _report.benefits.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BenefitCard(benefit: _report.benefits[index]),
              ),
            ),
          ),
          if (_report.cautions.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _CautionsCard(lines: _report.cautions),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            sliver: SliverToBoxAdapter(
              child: const SectionHeader(title: 'Micronutrientes'),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Por 100 g. El porcentaje es la referencia diaria para adultos.',
                style: AppText.footnote,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            sliver: SliverToBoxAdapter(child: _buildNutrientTable()),
          ),
          if (_report.notes.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    for (final note in _report.notes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(CupertinoIcons.info_circle,
                                size: 15, color: AppColors.textTertiary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(note, style: AppText.caption.copyWith(height: 1.4)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Fuente: USDA FoodData Central · SR Legacy (2018-04). '
                'Los valores son por 100 g y pueden variar según la variedad '
                'y la preparación.',
                style: AppText.caption.copyWith(color: AppColors.textTertiary, height: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return GlassCard(
      strong: true,
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(
                label: food.category.label,
                color: AppColors.primary,
                icon: null,
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: '100 g',
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${food.kcal.round()}',
            style: AppText.largeTitle.copyWith(fontSize: 44, height: 1),
          ),
          Text('kcal por 100 g', style: AppText.footnote),
          const SizedBox(height: 14),
          Row(
            children: [
              _MacroBox(label: 'Proteína', value: food.protein, color: AppColors.protein),
              const SizedBox(width: 8),
              _MacroBox(label: 'Carbos', value: food.carbs, color: AppColors.carbs),
              const SizedBox(width: 8),
              _MacroBox(label: 'Grasas', value: food.fat, color: AppColors.fat),
            ],
          ),
          if (food.nameEn.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              food.nameEn,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPortionCard(Macros plan) {
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tu porción', style: AppText.headline),
                    const SizedBox(height: 2),
                    Text('Ajusta los gramos y mira el impacto real.', style: AppText.footnote),
                  ],
                ),
              ),
              QuantityStepper(
                label: '${_grams.round()} g',
                onDecrement: () => _setGrams(_grams - 10),
                onIncrement: () => _setGrams(_grams + 10),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final grams in _quickGrams)
                _GramChip(
                  label: '${grams.round()} g',
                  selected: _grams == grams,
                  onTap: () => _setGrams(grams),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Row(
            children: [
              _MacroBox(label: 'Calorías', value: plan.kcal.toDouble(), color: AppColors.calories, unit: 'kcal'),
              const SizedBox(width: 8),
              _MacroBox(label: 'Proteína', value: plan.protein.toDouble(), color: AppColors.protein),
              const SizedBox(width: 8),
              _MacroBox(label: 'Carbos', value: plan.carbs.toDouble(), color: AppColors.carbs),
              const SizedBox(width: 8),
              _MacroBox(label: 'Grasas', value: plan.fat.toDouble(), color: AppColors.fat),
            ],
          ),
          if (food.fiber != null || food.sugar != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (food.fiber != null)
                  _MiniFact(
                    label: 'Fibra',
                    value: '${((food.fiber! * _grams / 100)).toStringAsFixed(1)} g',
                  ),
                if (food.fiber != null && food.sugar != null) const SizedBox(width: 16),
                if (food.sugar != null)
                  _MiniFact(
                    label: 'Azúcar',
                    value: '${((food.sugar! * _grams / 100)).toStringAsFixed(1)} g',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNutrientTable() {
    final nutrients = food.micronutrients.where((n) => n.amount > 0).toList();
    if (nutrients.isEmpty) {
      return GlassCard(
        blur: false,
        child: Text(
          'USDA no reporta micronutrientes para este alimento.',
          style: AppText.footnote,
        ),
      );
    }
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          for (var i = 0; i < nutrients.length; i++) ...[
            _NutrientRow(nutrient: nutrients[i]),
            if (i != nutrients.length - 1)
              Container(height: 1, color: AppColors.border.withValues(alpha: 0.6)),
          ],
        ],
      ),
    );
  }
}

class _MacroBox extends StatelessWidget {
  const _MacroBox({
    required this.label,
    required this.value,
    required this.color,
    this.unit = 'g',
  });

  final String label;
  final double value;
  final Color color;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(color: color, fontSize: 10),
            ),
            const SizedBox(height: 2),
            Text(
              '${value.round()} $unit',
              style: AppText.headline.copyWith(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniFact extends StatelessWidget {
  const _MiniFact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(width: 4),
        Text(value, style: AppText.caption.copyWith(color: AppColors.textPrimary)),
      ],
    );
  }
}

class _GramChip extends StatelessWidget {
  const _GramChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          label,
          style: AppText.footnote.copyWith(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({required this.benefit});

  final FoodBenefit benefit;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(benefit.emoji, style: const TextStyle(fontSize: 19)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(benefit.title, style: AppText.headline.copyWith(fontSize: 15)),
                const SizedBox(height: 3),
                Text(
                  benefit.description,
                  style: AppText.footnote.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CautionsCard extends StatelessWidget {
  const _CautionsCard({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.low.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.low.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.exclamationmark_triangle,
                  size: 16, color: AppColors.low),
              const SizedBox(width: 6),
              Text('Para tener en cuenta', style: AppText.headline.copyWith(fontSize: 14)),
            ],
          ),
          const SizedBox(height: 6),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(line, style: AppText.footnote.copyWith(height: 1.4)),
            ),
        ],
      ),
    );
  }
}

class _NutrientRow extends StatelessWidget {
  const _NutrientRow({required this.nutrient});

  final Micronutrient nutrient;

  @override
  Widget build(BuildContext context) {
    final percent = nutrient.dailyPercent;
    final color = nutrient.isLimit ? AppColors.low : AppColors.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          SizedBox(
            width: 116,
            child: Text(nutrient.label, style: AppText.footnote.copyWith(color: AppColors.textPrimary)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: SizedBox(
                height: 6,
                child: Stack(
                  children: [
                    Positioned.fill(child: ColoredBox(color: color.withValues(alpha: 0.13))),
                    FractionallySizedBox(
                      widthFactor: (percent / 100).clamp(0.02, 1.0),
                      child: ColoredBox(color: color),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 88,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(nutrient.amountLabel, style: AppText.caption.copyWith(color: AppColors.textPrimary)),
                Text('${percent.round()} % VD', style: AppText.caption.copyWith(fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
