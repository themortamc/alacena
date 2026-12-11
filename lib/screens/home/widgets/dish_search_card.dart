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
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('¿Qué quieres cocinar?', style: AppText.headline),
          const SizedBox(height: 2),
          const Text('Te digo qué tienes y qué te falta.', style: AppText.footnote),
          const SizedBox(height: 12),
          CupertinoSearchTextField(
            controller: _controller,
            placeholder: 'Ej. tallarines verdes',
            onSubmitted: _submit,
            backgroundColor: Colors.white.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(14),
            padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 8, 12),
          ),
          const SizedBox(height: 14),
          const _Ideas(),
        ],
      ),
    );
  }
}

class _Ideas extends StatelessWidget {
  const _Ideas();

  @override
  Widget build(BuildContext context) {
    final profile = context.select((ProfileCubit c) => c.state.settings);
    // Solo platos aptos para la dieta y sin ingredientes evitados.
    final catalog = DietRules.filter(context.read<DishRecipeSource>().catalog, profile);
    return BlocBuilder<PantryCubit, PantryState>(
      buildWhen: (a, b) => a.items != b.items,
      builder: (context, state) {
        if (state.items.isEmpty || catalog.isEmpty) return const SizedBox.shrink();
        final ranked = context
            .read<PantryCubit>()
            .rankDishes(catalog, servings: profile.householdSize);
        final ready = ranked.where((r) => r.canCookNow).toList();
        final ideas = (ready.isNotEmpty ? ready : ranked).take(5).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ready.isNotEmpty ? 'Puedes cocinar ya' : 'Casi listos', style: AppText.caption),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: ideas.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => _IdeaChip(availability: ideas[i]),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _IdeaChip extends StatelessWidget {
  const _IdeaChip({required this.availability});

  final DishAvailability availability;

  @override
  Widget build(BuildContext context) {
    final dish = availability.dish;
    final ready = availability.canCookNow;
    final pct = (availability.readiness * 100).round();
    return Pressable(
      onTap: () => pushApple(
        context,
        title: dish.name,
        builder: (_) => DishResultScreen(dish: dish),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: (ready ? AppColors.have : AppColors.border).withValues(alpha: 0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(dish.emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(dish.name, style: AppText.footnote.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
            Text(
              ready ? '✓' : '$pct %',
              style: AppText.caption.copyWith(color: ready ? AppColors.have : AppColors.low),
            ),
          ],
        ),
      ),
    );
  }
}
