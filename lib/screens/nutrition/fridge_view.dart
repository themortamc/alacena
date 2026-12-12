import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/pill_button.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/status_pill.dart';
import '../home/cubit/pantry_cubit.dart';
import 'data/food_repository.dart';
import 'domain/benefit_catalog.dart';
import 'domain/food_item.dart';
import 'domain/nutrition_target.dart';
import 'domain/pantry_coach_engine.dart';
import 'food_detail_screen.dart';

/// Foto de heladera detectada + semáforo según el perfil.
///
/// La cámara agrega los alimentos a la despensa; aquí se cruzan con la base
/// USDA y se colorean: verde si encajan, ámbar si conviene moderar y rojo si
/// se pasan de tu objetivo o no entran en tu dieta.
class FridgeView extends StatelessWidget {
  const FridgeView({
    super.key,
    required this.onScan,
    required this.target,
    this.pantry,
    this.profile = const ProfileSettings(),
  });

  final VoidCallback onScan;
  final NutritionTarget target;
  final PantryCubit? pantry;
  final ProfileSettings profile;

  @override
  Widget build(BuildContext context) {
    final items = pantry?.state.items ?? const <PantryItem>[];

    return StreamBuilder<PantryState>(
      stream: pantry?.stream,
      initialData: pantry?.state,
      builder: (context, snapshot) {
        final current = snapshot.data?.items ?? items;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tu heladera, con semáforo',
              style: AppText.title.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 4),
            Text(
              'Escanea la heladera: la IA detecta cada alimento, lo agrega a tu '
              'despensa y aquí ves su información por 100 g. El color compara '
              'con tu meta de ${target.kcal} kcal (${target.sourceLabel.toLowerCase()}) '
              'y con tu dieta.',
              style: AppText.footnote.copyWith(height: 1.35),
            ),
            const SizedBox(height: 14),
            PillButton(
              label: 'Escanear heladera',
              icon: CupertinoIcons.camera,
              expand: true,
              onPressed: onScan,
            ),
            const SizedBox(height: 12),
            const _Legend(),
            const SizedBox(height: 8),
            SectionHeader(
              title: current.isEmpty ? 'Sin alimentos' : 'Detectados',
            ),
            if (current.isEmpty)
              GlassCard(
                blur: false,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                child: Text(
                  'Todavía no hay alimentos en tu heladera. Toca «Escanear '
                  'heladera» y revisa lo que detecta la cámara.',
                  style: AppText.footnote.copyWith(height: 1.4),
                ),
              )
            else
              for (final item in current)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _FridgeRow(
                    item: item,
                    profile: profile,
                    target: target,
                  ),
                ),
          ],
        );
      },
    );
  }
}

enum _FridgeTier { good, moderate, heavy, filtered, noData }

class _FridgeRow extends StatelessWidget {
  const _FridgeRow({
    required this.item,
    required this.profile,
    required this.target,
  });

  final PantryItem item;
  final ProfileSettings profile;
  final NutritionTarget target;

  @override
  Widget build(BuildContext context) {
    final food = PantryCoachEngine.matchFood(item.name, FoodRepository.instance);
    final dietReason = food == null
        ? null
        : BenefitCatalog.dietFilterReason(food, profile);
    final tier = _tierFor(food, dietReason);

    final color = switch (tier) {
      _FridgeTier.good => AppColors.primary,
      _FridgeTier.moderate => AppColors.low,
      _FridgeTier.heavy || _FridgeTier.filtered => AppColors.missing,
      _FridgeTier.noData => AppColors.textTertiary,
    };
    final label = switch (tier) {
      _FridgeTier.good => 'Encaja',
      _FridgeTier.moderate => 'Moderar',
      _FridgeTier.heavy => 'Excede',
      _FridgeTier.filtered => 'Fuera de tu dieta',
      _FridgeTier.noData => 'Sin datos',
    };

    final card = GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      onTap: food == null
          ? null
          : () => Navigator.of(context).push(
                CupertinoPageRoute<void>(
                  builder: (_) => FoodDetailScreen(food: food),
                ),
              ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 46,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              food?.category.emoji ?? '❓',
              style: const TextStyle(fontSize: 19),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.headline.copyWith(fontSize: 15),
                      ),
                    ),
                    const SizedBox(width: 6),
                    StatusPill(label: label, color: color),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  food == null
                      ? 'No encontramos una ficha USDA para este alimento.'
                      : '${food.kcal.round()} kcal · P ${food.protein.round()} · '
                          'C ${food.carbs.round()} · G ${food.fat.round()} / 100 g',
                  style: AppText.caption,
                ),
                if (food != null && (dietReason != null || tier == _FridgeTier.heavy)) ...[
                  const SizedBox(height: 3),
                  Text(
                    dietReason ?? _excessReason(food),
                    style: AppText.caption.copyWith(color: color),
                  ),
                ],
                if (food != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    '${item.quantityLabel} en tu heladera',
                    style: AppText.caption.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (food != null) ...[
            const SizedBox(width: 2),
            Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ],
        ],
      ),
    );

    return card;
  }

  _FridgeTier _tierFor(FoodItem? food, String? dietReason) {
    if (food == null) return _FridgeTier.noData;
    if (dietReason != null) return _FridgeTier.filtered;
    final share = target.kcal <= 0 ? 0.0 : food.kcal / target.kcal;
    if (share >= 0.35) return _FridgeTier.heavy;
    if (share >= 0.18) return _FridgeTier.moderate;
    return _FridgeTier.good;
  }

  String _excessReason(FoodItem food) {
    final percent = (food.kcal / target.kcal * 100).round();
    return '100 g cubren $percent % de tus ${target.kcal} kcal diarias.';
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        StatusPill(label: 'Encaja', color: AppColors.primary),
        StatusPill(label: 'Moderar', color: AppColors.low),
        StatusPill(label: 'Excede', color: AppColors.missing),
        StatusPill(label: 'Fuera de tu dieta', color: AppColors.missing),
      ],
    );
  }
}
