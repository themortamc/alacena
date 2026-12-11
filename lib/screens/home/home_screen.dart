import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverList.list(
            children: [
              FadeSlideIn(delay: _d(0), child: const _WeekSelectorCard()),
              const SizedBox(height: 16),
              FadeSlideIn(delay: _d(1), child: const PantrySummaryCard()),
              const SizedBox(height: 16),
              FadeSlideIn(delay: _d(2), child: const DishSearchCard()),
              const SizedBox(height: 16),
              FadeSlideIn(delay: _d(2), child: const _RestaurantsEntry()),
              const SizedBox(height: 16),
              FadeSlideIn(delay: _d(3), child: const HealthSummaryCard()),
              const SizedBox(height: 16),
              FadeSlideIn(delay: _d(4), child: const HydrationCard()),
              const SizedBox(height: 8),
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
      builder: (context, state) => GlassCard(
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
    return Semantics(
      button: true,
      label: 'Lista de compras, $count pendientes',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: () => pushApple(
          context,
          title: 'Lista de compras',
          builder: (_) => const ShoppingListScreen(),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(CupertinoIcons.cart, size: 26),
            Positioned(
              right: -6,
              top: -4,
              child: AnimatedScale(
                scale: count > 0 ? 1 : 0,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  constraints: const BoxConstraints(minWidth: 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE11D48),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Acceso al mapa de restaurantes cercanos.
class _RestaurantsEntry extends StatelessWidget {
  const _RestaurantsEntry();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: () => Navigator.of(context).push(
        CupertinoPageRoute<void>(builder: (_) => const RestaurantsScreen()),
      ),
      child: Row(
        children: [
          const Text('📍', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Restaurantes cerca', style: AppText.headline),
                Text('Mapa con opciones según tu dieta', style: AppText.footnote),
              ],
            ),
          ),
          const Icon(CupertinoIcons.chevron_right, size: 18, color: AppColors.textTertiary),
        ],
      ),
    );
  }
}
