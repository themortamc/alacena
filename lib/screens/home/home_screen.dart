import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import 'cubit/day_log_cubit.dart';
import 'cubit/pantry_cubit.dart';
import 'cubit/shopping_list_cubit.dart';
import '../restaurants/restaurants_screen.dart';
import 'hydration/hydration_card.dart';
import 'shopping/shopping_list_screen.dart';
import 'widgets/dish_search_card.dart';
import 'widgets/health_summary_card.dart';
import 'widgets/meals_section.dart';
import 'widgets/pantry_summary_card.dart';

/// Tablero principal: despensa (prioridad) + "¿qué cocino?" + resumen de salud.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Duration _d(int i) => Duration(milliseconds: 70 * i);

  @override
  Widget build(BuildContext context) {
    return AppleScaffold(
      eyebrow: 'Alacena',
      title: 'Inicio',
      trailing: const _ShoppingCartButton(),
      onRefresh: () async {
        await Future.wait([
          context.read<PantryCubit>().load(),
          context.read<DayLogCubit>().load(),
        ]);
      },
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          sliver: SliverList.list(
            children: [
              FadeSlideIn(delay: _d(0), child: const _WeekSelectorCard()),
              const SizedBox(height: 16),
              FadeSlideIn(delay: _d(1), child: const PantrySummaryCard()),
              const SizedBox(height: 28),
              FadeSlideIn(delay: _d(2), child: const DishSearchCard()),
              const SizedBox(height: 16),
              FadeSlideIn(delay: _d(2), child: const _RestaurantsEntry()),
              const SizedBox(height: 16),
              FadeSlideIn(delay: _d(3), child: const HealthSummaryCard()),
              const SizedBox(height: 16),
              FadeSlideIn(delay: _d(4), child: const HydrationCard()),
              const SizedBox(height: 28),
              FadeSlideIn(delay: _d(5), child: const MealsSection()),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeekSelectorCard extends StatelessWidget {
  const _WeekSelectorCard();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DayLogCubit, DayLogState>(
      buildWhen: (a, b) => a.selectedDay != b.selectedDay,
      builder: (context, state) => AppCard(
        padding: const EdgeInsets.all(6),
        child: WeekSelector(
          days: state.week,
          selected: state.selectedDay,
          today: state.today,
          onSelected: context.read<DayLogCubit>().selectDay,
        ),
      ),
    );
  }
}

class _ShoppingCartButton extends StatelessWidget {
  const _ShoppingCartButton();

  @override
  Widget build(BuildContext context) {
    final count = context.select((ShoppingListCubit c) => c.state.pendingCount);
    return IconCircleButton(
      icon: CupertinoIcons.cart,
      iconSize: 21,
      badge: count,
      semanticLabel: 'Lista de compras, $count pendientes',
      onPressed: () => pushApple(
        context,
        title: 'Lista de compras',
        builder: (_) => const ShoppingListScreen(),
      ),
    );
  }
}

/// Acceso al mapa de restaurantes cercanos.
class _RestaurantsEntry extends StatelessWidget {
  const _RestaurantsEntry();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(
        CupertinoPageRoute<void>(builder: (_) => const RestaurantsScreen()),
      ),
      child: Row(
        children: [
          IconTile(
            icon: CupertinoIcons.location_solid,
            color: AppColors.accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Restaurantes cerca',
                  style: AppText.headline.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Opciones filtradas según tu dieta',
                  style: AppText.footnote.copyWith(fontSize: 12.5),
                ),
              ],
            ),
          ),
          Icon(
            CupertinoIcons.chevron_right,
            size: 17,
            color: AppColors.textTertiary,
          ),
        ],
      ),
    );
  }
}
