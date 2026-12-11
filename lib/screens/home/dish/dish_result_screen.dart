import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/dish_search_cubit.dart';
import '../cubit/pantry_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/shopping_list_cubit.dart';
import '../data/dish_recipe_source.dart';
import '../domain/diet_rules.dart';
import '../widgets/pantry_visuals.dart';

/// "Tengo / Poco / Me falta" para un plato buscado por texto o elegido.
class DishResultScreen extends StatelessWidget {
  const DishResultScreen({super.key, this.query, this.dish})
      : assert(query != null || dish != null);

  final String? query;
  final Dish? dish;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (c) {
        final cubit = DishSearchCubit(source: c.read<DishRecipeSource>());
        final pantry = c.read<PantryCubit>().state.items;
        // Por defecto, se cocina para las personas del perfil.
        final servings = c.read<ProfileCubit>().state.settings.householdSize;
        if (dish != null) {
          cubit.showDish(dish!, pantry, servings: servings);
        } else {
          cubit.search(query!, pantry, servings: servings);
        }
        return cubit;
      },
      child: BlocListener<PantryCubit, PantryState>(
        listenWhen: (a, b) => a.items != b.items,
        listener: (c, s) => c.read<DishSearchCubit>().refresh(s.items),
        child: _DishResultView(fallbackTitle: dish?.name ?? IngredientName.display(query!)),
      ),
    );
  }
}

class _DishResultView extends StatelessWidget {
  const _DishResultView({required this.fallbackTitle});

  final String fallbackTitle;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DishSearchCubit, DishSearchState>(
      builder: (context, state) {
        final title = switch (state) {
          DishSearchFound(:final availability) => availability.dish.name,
          _ => fallbackTitle,
        };
        return AppleScaffold(
          title: title,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverToBoxAdapter(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: switch (state) {
                    DishSearchIdle() || DishSearchLoading() => const _Loading(),
                    DishSearchFound(:final availability) => _Found(
                        key: ValueKey(availability.dish.name),
                        availability: availability,
                      ),
                    DishSearchNotFound(:final query, :final suggestions) =>
                      _NotFound(query: query, suggestions: suggestions),
                    DishSearchFailure(:final query, :final message) => EmptyState(
                        emoji: '⚠️',
                        title: 'Algo salió mal',
                        message: message,
                        actions: [
                          PillButton(
                            label: 'Reintentar',
                            icon: CupertinoIcons.refresh,
                            onPressed: () => context.read<DishSearchCubit>().search(
                                  query,
                                  context.read<PantryCubit>().state.items,
                                  servings: context.read<ProfileCubit>().state.settings.householdSize,
                                ),
                          ),
                        ],
                      ),
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          CupertinoActivityIndicator(radius: 14),
          SizedBox(height: 12),
          Text('Revisando tu despensa…', style: AppText.footnote),
        ],
      ),
    );
  }
}

class _Found extends StatelessWidget {
  const _Found({super.key, required this.availability});

  final DishAvailability availability;

  Future<void> _addToList(BuildContext context) async {
    final n = await context.read<ShoppingListCubit>().addMissing(availability);
    if (context.mounted) {
      showToast(
        context,
        n == 1 ? '1 ingrediente agregado a tu lista' : '$n ingredientes agregados a tu lista',
        icon: CupertinoIcons.cart_badge_plus,
      );
    }
  }

  Future<void> _cooked(BuildContext context) async {
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('¿Cocinaste este plato?'),
        content: const Text('Descontaremos los ingredientes de tu despensa.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, descontar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await context.read<PantryCubit>().cookDish(availability.dish);
    if (context.mounted) showToast(context, '¡Buen provecho! Despensa actualizada');
  }

  @override
  Widget build(BuildContext context) {
    final a = availability;
    final dish = a.dish;
    final ready = a.canCookNow;
    final color = ready ? AppColors.have : (a.readiness >= 0.5 ? AppColors.low : AppColors.missing);
    final toBuy = a.toBuy.length;
    final profile = context.select((ProfileCubit c) => c.state.settings);
    final conflicts = DietRules.conflicts(dish, profile.excludedIngredients);
    final dietOk = DietRules.allows(dish, profile.diet);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeSlideIn(
          child: GlassCard(
            strong: true,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ProgressRing(
                      progress: a.readiness,
                      color: color,
                      size: 88,
                      strokeWidth: 9,
                      child: Text(dish.emoji, style: const TextStyle(fontSize: 34)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ready
                                ? '¡Puedes cocinarlo ya!'
                                : toBuy == 1
                                    ? 'Te falta 1 ingrediente'
                                    : 'Te faltan $toBuy ingredientes',
                            style: AppText.headline.copyWith(color: color),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tienes ${(a.readiness * 100).round()} % de lo necesario',
                            style: AppText.footnote,
                          ),
                          const SizedBox(height: 8),
                          StatusPill(label: '${dish.minutes} min', color: AppColors.textSecondary, icon: CupertinoIcons.clock),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(child: Text('Porciones', style: AppText.body)),
                    QuantityStepper(
                      label: dish.servings == 1 ? '1 persona' : '${dish.servings} personas',
                      onDecrement: () => context.read<DishSearchCubit>().setServings(
                            dish.servings - 1,
                            context.read<PantryCubit>().state.items,
                          ),
                      onIncrement: () => context.read<DishSearchCubit>().setServings(
                            dish.servings + 1,
                            context.read<PantryCubit>().state.items,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Por porción: ${dish.nutritionPerServing.compactLabel}', style: AppText.caption),
                if (conflicts.isNotEmpty || !dietOk) ...[
                  const SizedBox(height: 10),
                  StatusPill(
                    icon: CupertinoIcons.exclamationmark_triangle_fill,
                    color: AppColors.missing,
                    label: conflicts.isNotEmpty
                        ? 'Contiene ${conflicts.join(', ')} (lo evitas)'
                        : 'No es apto para tu dieta ${profile.diet.label.toLowerCase()}',
                  ),
                ],
                const SizedBox(height: 16),
                if (toBuy > 0)
                  PillButton(
                    label: toBuy == 1 ? 'Agregar 1 faltante a la lista' : 'Agregar $toBuy faltantes a la lista',
                    icon: CupertinoIcons.cart_badge_plus,
                    expand: true,
                    onPressed: () => _addToList(context),
                  ),
                if (ready)
                  PillButton(
                    label: 'Cociné este plato',
                    icon: CupertinoIcons.flame_fill,
                    expand: true,
                    onPressed: () => _cooked(context),
                  ),
              ],
            ),
          ),
        ),
        _Section(title: 'Me falta', status: AvailabilityStatus.missing, items: a.missing, delay: 1),
        _Section(title: 'Tengo poco', status: AvailabilityStatus.low, items: a.low, delay: 2),
        _Section(title: 'Tengo', status: AvailabilityStatus.have, items: a.have, delay: 3),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.status, required this.items, required this.delay});

  final String title;
  final AvailabilityStatus status;
  final List<IngredientAvailability> items;
  final int delay;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return FadeSlideIn(
      delay: Duration(milliseconds: 80 * delay),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          SectionHeader(title: '$title (${items.length})'),
          GlassCard(
            blur: false,
            strong: true,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.only(left: 60),
                      child: Divider(height: 0.5, thickness: 0.5, color: AppColors.border),
                    ),
                  _AvailabilityTile(item: items[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AvailabilityTile extends StatelessWidget {
  const _AvailabilityTile({required this.item});

  final IngredientAvailability item;

  @override
  Widget build(BuildContext context) {
    final req = item.requirement;
    final (icon, color) = switch (item.status) {
      AvailabilityStatus.have => (CupertinoIcons.checkmark_circle_fill, AppColors.have),
      AvailabilityStatus.low => (CupertinoIcons.exclamationmark_circle_fill, AppColors.low),
      AvailabilityStatus.missing => (CupertinoIcons.xmark_circle_fill, AppColors.missing),
    };
    final subtitle = item.note ??
        switch (item.status) {
          AvailabilityStatus.have => 'Tienes ${item.availableLabel ?? ''}',
          AvailabilityStatus.low => 'Tienes ${item.availableLabel ?? 'poco'}',
          AvailabilityStatus.missing => 'No está en tu despensa',
        };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Text(PantryVisuals.emojiForName(req.name), style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: req.name, style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
                    if (req.optional) TextSpan(text: '  opcional', style: AppText.caption.copyWith(color: AppColors.textTertiary)),
                  ]),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.footnote.copyWith(fontSize: 12)),
              ],
            ),
          ),
          Text(req.quantityLabel, style: AppText.footnote.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.query, required this.suggestions});

  final String query;
  final List<Dish> suggestions;

  @override
  Widget build(BuildContext context) {
    final options = suggestions.isNotEmpty
        ? suggestions
        : context.read<DishRecipeSource>().catalog.take(4).toList();
    return EmptyState(
      emoji: '🤔',
      title: 'No encontré “$query”',
      message: suggestions.isNotEmpty
          ? '¿Quisiste decir alguno de estos?'
          : 'Aún no conozco ese plato. Prueba con alguno de estos:',
      actions: [
        for (final d in options)
          PillButton(
            label: '${d.emoji} ${d.name}',
            primary: false,
            onPressed: () => context.read<DishSearchCubit>().showDish(
                  d,
                  context.read<PantryCubit>().state.items,
                  servings: context.read<ProfileCubit>().state.settings.householdSize,
                ),
          ),
      ],
    );
  }
}
