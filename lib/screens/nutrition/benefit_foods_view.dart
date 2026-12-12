import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/section_header.dart';
import 'data/food_repository.dart';
import 'domain/benefit_catalog.dart';
import 'food_detail_screen.dart';

/// Selector de beneficios con su lista de alimentos rankeados.
///
/// El beneficio se elige con chips; al cambiar se recalcula la lista con los
/// nutrientes reales de la base y se respeta la dieta y las exclusiones.
class BenefitFoodsView extends StatefulWidget {
  const BenefitFoodsView({super.key, this.profile = const ProfileSettings()});

  final ProfileSettings profile;

  @override
  State<BenefitFoodsView> createState() => _BenefitFoodsViewState();
}

class _BenefitFoodsViewState extends State<BenefitFoodsView> {
  final _repository = FoodRepository.instance;

  String _selectedId = BenefitCatalog.all.first.id;
  final Map<String, List<BenefitFoodMatch>> _cache = {};
  String _profileKey = '';

  String get _currentProfileKey {
    final p = widget.profile;
    return '${p.diet.name}|${p.excludedIngredients.join(',')}';
  }

  List<BenefitFoodMatch> _matchesFor(BenefitFocus focus) {
    if (_profileKey != _currentProfileKey) {
      _cache.clear();
      _profileKey = _currentProfileKey;
    }
    return _cache.putIfAbsent(
      focus.id,
      () => BenefitCatalog.foodsFor(
        focus,
        repository: _repository,
        profile: widget.profile,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = BenefitCatalog.byId(_selectedId) ?? BenefitCatalog.all.first;
    final matches = _matchesFor(selected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Elige qué quieres cuidar',
          style: AppText.title.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 4),
        Text(
          'Verás los alimentos que más aportan los nutrientes de ese beneficio, '
          'ordenados y ajustados a tu perfil.',
          style: AppText.footnote.copyWith(height: 1.35),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final focus in BenefitCatalog.all)
              _BenefitChip(
                focus: focus,
                selected: focus.id == _selectedId,
                onTap: () => setState(() => _selectedId = focus.id),
              ),
          ],
        ),
        const SizedBox(height: 16),
        GlassCard(
          blur: false,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(selected.emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected.title,
                      style: AppText.headline.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selected.summary,
                      style: AppText.footnote.copyWith(height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SectionHeader(
          title: matches.isEmpty ? 'Sin alimentos compatibles' : 'Mejores fuentes',
        ),
        if (matches.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              'No encontramos alimentos que cumplan tu dieta y exclusiones para '
              'este beneficio. Prueba otro beneficio o revisa tu perfil.',
              style: AppText.footnote.copyWith(height: 1.4),
            ),
          )
        else
          for (final match in matches)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BenefitFoodCard(
                match: match,
                onTap: () => Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => FoodDetailScreen(food: match.food),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _BenefitChip extends StatelessWidget {
  const _BenefitChip({
    required this.focus,
    required this.selected,
    required this.onTap,
  });

  final BenefitFocus focus;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.14)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(focus.emoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 6),
            Text(
              focus.title,
              style: AppText.footnote.copyWith(
                color: selected ? AppColors.primary : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 5),
            Icon(
              selected
                  ? CupertinoIcons.check_mark_circled_solid
                  : CupertinoIcons.circle,
              size: 14,
              color: selected ? AppColors.primary : AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitFoodCard extends StatelessWidget {
  const _BenefitFoodCard({required this.match, required this.onTap});

  final BenefitFoodMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final food = match.food;
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(food.category.emoji, style: const TextStyle(fontSize: 21)),
          ),
          const SizedBox(width: 11),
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
                  '${food.kcal.round()} kcal · P ${food.protein.round()} · '
                  'C ${food.carbs.round()} · G ${food.fat.round()} / 100 g',
                  style: AppText.caption,
                ),
                if (match.highlights.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      for (final highlight in match.highlights)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.10),
                            borderRadius:
                                BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            '${highlight.label} ${highlight.amountLabel}',
                            style: AppText.caption
                                .copyWith(color: AppColors.primary),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            CupertinoIcons.chevron_right,
            size: 16,
            color: AppColors.textTertiary,
          ),
        ],
      ),
    );
  }
}
