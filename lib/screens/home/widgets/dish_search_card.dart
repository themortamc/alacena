import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/pantry_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../data/dish_recipe_source.dart';
import '../dish/dish_result_screen.dart';
import '../domain/diet_rules.dart';

/// "¿Qué quieres cocinar?" + platos que ya puedes preparar.
class DishSearchCard extends StatefulWidget {
  const DishSearchCard({super.key});

  @override
  State<DishSearchCard> createState() => _DishSearchCardState();
}

class _DishSearchCardState extends State<DishSearchCard> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String text) {
    final q = text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    pushApple(
      context,
      title: IngredientName.display(q),
      builder: (_) => DishResultScreen(query: q),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionRow(
          title: '¿Qué quieres cocinar?',
          trailing: 'Según tu despensa',
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: AppColors.line),
            boxShadow: AppCard.shadow,
          ),
          child: CupertinoSearchTextField(
            controller: _controller,
            placeholder: 'Ej. tallarines verdes, arroz con pollo...',
            onSubmitted: _submit,
            backgroundColor: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            padding: const EdgeInsetsDirectional.fromSTEB(8, 14, 12, 14),
            prefixInsets: const EdgeInsetsDirectional.fromSTEB(14, 0, 2, 2),
            prefixIcon: Icon(CupertinoIcons.search, color: AppColors.accent),
            itemSize: 19,
            style: AppText.body.copyWith(fontSize: 14.5),
            placeholderStyle: AppText.body.copyWith(
              fontSize: 14.5,
              color: AppColors.textTertiary,
            ),
          ),
        ),
        const _Ideas(),
      ],
    );
  }
}

enum _IdeaTab {
  ready('Puedes cocinar ya'),
  almost('Casi listos'),
  quick('Rápidos');

  const _IdeaTab(this.label);
  final String label;
}

class _Ideas extends StatefulWidget {
  const _Ideas();

  @override
  State<_Ideas> createState() => _IdeasState();
}

class _IdeasState extends State<_Ideas> {
  _IdeaTab? _tab;

  @override
  Widget build(BuildContext context) {
    final profile = context.select((ProfileCubit c) => c.state.settings);
    // Solo platos aptos para la dieta y sin ingredientes evitados.
    final catalog = DietRules.filter(
      context.read<DishRecipeSource>().catalog,
      profile,
    );
    return BlocBuilder<PantryCubit, PantryState>(
      buildWhen: (a, b) => a.items != b.items,
      builder: (context, state) {
        if (state.items.isEmpty || catalog.isEmpty) {
          return const SizedBox.shrink();
        }
        final ranked = context.read<PantryCubit>().rankDishes(
          catalog,
          servings: profile.householdSize,
        );
        final ready = ranked.where((r) => r.canCookNow).toList();
        final tab =
            _tab ?? (ready.isNotEmpty ? _IdeaTab.ready : _IdeaTab.almost);
        final ideas = switch (tab) {
          _IdeaTab.ready => ready,
          _IdeaTab.almost => ranked.where((r) => !r.canCookNow).toList(),
          _IdeaTab.quick => ranked.where((r) => r.dish.minutes <= 20).toList(),
        }.take(6).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 14),
            _Tabs(selected: tab, onSelected: (t) => setState(() => _tab = t)),
            const SizedBox(height: 12),
            if (ideas.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                child: Text(
                  tab == _IdeaTab.ready
                      ? 'Aún te faltan ingredientes para cocinar algo completo.'
                      : 'No hay platos en esta lista por ahora.',
                  style: AppType.support,
                ),
              )
            else
              SizedBox(
                height: 184,
                child: ListView.separated(
                  key: ValueKey(tab),
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  clipBehavior: Clip.none,
                  itemCount: ideas.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, i) =>
                      _IdeaTile(availability: ideas[i]),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Tabs con subrayado naranja (sin puntos).
class _Tabs extends StatelessWidget {
  const _Tabs({required this.selected, required this.onSelected});

  final _IdeaTab selected;
  final ValueChanged<_IdeaTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          for (final t in _IdeaTab.values) ...[
            Semantics(
              button: true,
              selected: t == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(t),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 2,
                        color: t == selected
                            ? AppColors.accent
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(
                    t.label,
                    style: AppType.label.copyWith(
                      fontSize: 13.5,
                      color: t == selected
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 22),
          ],
        ],
      ),
    );
  }
}

class _IdeaTile extends StatelessWidget {
  const _IdeaTile({required this.availability});

  final DishAvailability availability;

  @override
  Widget build(BuildContext context) {
    final dish = availability.dish;
    final ready = availability.canCookNow;
    final pct = (availability.readiness * 100).round();
    final kcal = dish.nutritionPerServing.kcal;
    return Pressable(
      pressedScale: 0.96,
      onTap: () => pushApple(
        context,
        title: dish.name,
        builder: (_) => DishResultScreen(dish: dish),
      ),
      child: Container(
        width: 158,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
          boxShadow: AppCard.shadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sin fondo: el emoji va suelto, como el resto de íconos de la app.
            Container(
              height: 96,
              alignment: Alignment.center,
              child: Stack(
                children: [
                  Center(
                    child: Text(
                      dish.emoji,
                      style: const TextStyle(fontSize: 56),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: _Badge(
                      label: ready ? 'Listo' : '$pct %',
                      color: ready ? AppColors.have : AppColors.warn,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dish.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.label.copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${dish.minutes} min · $kcal kcal',
                    style: AppText.footnote.copyWith(
                      fontSize: 12.5,
                      fontFeatures: AppType.tabular,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
          fontFeatures: AppType.tabular,
        ),
      ),
    );
  }
}
