import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';

/// Lista de comidas del día seleccionado.
class MealsSection extends StatelessWidget {
  const MealsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DayLogCubit, DayLogState>(
      builder: (context, state) {
        final Widget content;
        if (state.loading) {
          content = const Padding(
            key: ValueKey('loading'),
            padding: EdgeInsets.all(24),
            child: CupertinoActivityIndicator(),
          );
        } else if (state.meals.isEmpty) {
          final future = state.selectedDay.isAfter(state.today);
          content = EmptyState(
            key: const ValueKey('empty'),
            icon: future ? CupertinoIcons.calendar : CupertinoIcons.camera,
            title: future ? 'Aún no llega este día' : 'Sin comidas registradas',
            message: future
                ? 'Aquí verás lo que comas ese día.'
                : 'Toca la cámara para registrar tu plato con una foto.',
          );
        } else {
          content = Column(
            key: ValueKey(state.selectedDay),
            children: [
              for (final m in state.meals) ...[
                _DeletableMeal(meal: m),
                const SizedBox(height: 8),
              ],
            ],
          );
        }
        // Las que ya están en la lista del día no se ofrecen otra vez.
        final eaten = {for (final m in state.meals) m.name};
        final repeatable = [for (final m in state.repeatable) if (!eaten.contains(m.name)) m];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionRow(
              title: state.isToday ? 'Comidas de hoy' : 'Comidas del día',
            ),
            if (repeatable.isNotEmpty && !state.selectedDay.isAfter(state.today)) ...[
              _RepeatStrip(meals: repeatable),
              const SizedBox(height: 10),
            ],
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              child: content,
            ),
          ],
        );
      },
    );
  }
}

/// Comidas de antes: un toque las anota de nuevo.
class _RepeatStrip extends StatelessWidget {
  const _RepeatStrip({required this.meals});

  final List<MealEntry> meals;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        key: const Key('repeat-meals'),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        // Al abrir la app la cámara flota a la izquierda de esta fila: que no la tape.
        padding: const EdgeInsets.only(left: 72),
        itemCount: meals.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final m = meals[i];
          return Semantics(
            button: true,
            label: 'Repetir ${m.name}, ${m.macros.kcal} kcal',
            excludeSemantics: true,
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
              onTap: () async {
                await context.read<DayLogCubit>().repeatMeal(m);
                if (context.mounted) showToast(context, '${m.name} anotado');
              },
              child: Row(
                children: [
                  Icon(CupertinoIcons.plus_circle_fill, size: 24, color: AppColors.calories),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 170),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.label.copyWith(fontSize: 14)),
                        Text('${m.macros.kcal} kcal', style: AppText.footnote.copyWith(fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Deslizar a la izquierda borra la comida.
class _DeletableMeal extends StatelessWidget {
  const _DeletableMeal({required this.meal});

  final MealEntry meal;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(meal.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: AppColors.missing, borderRadius: BorderRadius.circular(20)),
        child: const Icon(CupertinoIcons.trash_fill, color: Colors.white),
      ),
      onDismissed: (_) {
        context.read<DayLogCubit>().removeMeal(meal.id);
        showToast(context, '${meal.name} borrado', icon: CupertinoIcons.trash);
      },
      child: _MealTile(meal: meal),
    );
  }
}

class _MealTile extends StatelessWidget {
  const _MealTile({required this.meal});

  final MealEntry meal;

  @override
  Widget build(BuildContext context) {
    final t = meal.eatenAt;
    final time =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 44,
            child: Center(
              child: Text(
                meal.emoji,
                style: const TextStyle(fontSize: 34, height: 1),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.name, style: AppType.label.copyWith(fontSize: 15.5)),
                const SizedBox(height: 2),
                Text(
                  '${meal.type.label} · $time',
                  style: AppText.footnote.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 4),
                Text(
                  meal.macros.compactLabel,
                  style: AppText.caption.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFeatures: AppType.tabular,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
