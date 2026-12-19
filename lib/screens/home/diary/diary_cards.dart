import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../domain/week_summary.dart';
import '../hydration/hydration_cubit.dart';

String _thousands(int v) {
  final s = v.abs().toString();
  final b = StringBuffer(v < 0 ? '−' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Título de tarjeta: texto + flecha opcional, como en las apps de salud.
class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppText.headline.copyWith(fontSize: 16));
}

/// Anillos concéntricos del día: calorías, proteína y (hoy) agua.
class DayRingsCard extends StatelessWidget {
  const DayRingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DayLogCubit, DayLogState>(
      builder: (context, state) {
        final goal = context.select((ProfileCubit c) => c.state.settings.goals);
        final waterGoal = context.select((ProfileCubit c) => c.state.settings.hydrationGoalMl);
        final water = context.watch<HydrationCubit>().state;
        final eaten = state.consumed;
        double p(int v, int g) => g <= 0 ? 0 : v / g;

        final rings = <_RingData>[
          _RingData('Calorías', '${_thousands(eaten.kcal)}/${_thousands(goal.kcal)}', 'KCAL',
              p(eaten.kcal, goal.kcal), AppColors.calories, over: eaten.kcal > goal.kcal),
          _RingData('Proteína', '${eaten.protein}/${goal.protein}', 'G', p(eaten.protein, goal.protein), AppColors.protein),
          if (state.isToday)
            _RingData('Agua', '${(water / 1000).toStringAsFixed(1)}/${(waterGoal / 1000).toStringAsFixed(1)}', 'L',
                p(water, waterGoal), AppColors.ringWater),
        ];

        return GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardTitle(state.isToday ? 'Anillos de hoy' : 'Anillos del día'),
              const SizedBox(height: 14),
              Row(
                children: [
                  Semantics(
                    label: [for (final r in rings) '${r.label} ${r.value} ${r.unit}'].join(', '),
                    child: SizedBox.square(
                      dimension: 148,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          for (var i = 0; i < rings.length; i++)
                            ProgressRing(
                              progress: rings[i].progress,
                              color: rings[i].color,
                              trackColor: rings[i].color.withValues(alpha: 0.18),
                              size: 148 - i * 40.0,
                              strokeWidth: 17,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final r in rings) ...[
                            Text(r.label, style: AppText.footnote.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                            Text.rich(
                              TextSpan(children: [
                                TextSpan(text: r.value, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: r.color, letterSpacing: -0.3)),
                                TextSpan(text: ' ${r.unit}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.color)),
                              ]),
                            ),
                            if (r.over)
                              Text('Te pasaste de la meta', style: AppText.caption.copyWith(color: AppColors.missing)),
                            const SizedBox(height: 8),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RingData {
  const _RingData(this.label, this.value, this.unit, this.progress, this.color, {this.over = false});

  final String label;
  final String value;
  final String unit;
  final double progress;
  final Color color;
  final bool over;
}

/// Carbos y grasas del día, lado a lado.
class MacroPairRow extends StatelessWidget {
  const MacroPairRow({super.key});

  @override
  Widget build(BuildContext context) {
    final eaten = context.select((DayLogCubit c) => c.state.consumed);
    final goal = context.select((ProfileCubit c) => c.state.settings.goals);
    return Row(
      children: [
        Expanded(child: _MacroCard(label: 'Carbos', grams: eaten.carbs, goal: goal.carbs, color: AppColors.carbs)),
        const SizedBox(width: 12),
        Expanded(child: _MacroCard(label: 'Grasas', grams: eaten.fat, goal: goal.fat, color: AppColors.fat)),
      ],
    );
  }
}

class _MacroCard extends StatelessWidget {
  const _MacroCard({required this.label, required this.grams, required this.goal, required this.color});

  final String label;
  final int grams;
  final int goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = goal <= 0 ? 0.0 : (grams / goal).clamp(0.0, 1.0);
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Semantics(
        label: '$label: $grams de $goal gramos',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardTitle(label),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: '$grams', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: color, letterSpacing: -0.5)),
                TextSpan(text: ' G', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
              ]),
            ),
            Text('de $goal g', style: AppText.caption),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 6,
                  backgroundColor: color.withValues(alpha: 0.18),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La semana contra la meta: barras de kcal por día y promedios. Para
/// definir importa más la semana que un día suelto.
class WeekCard extends StatelessWidget {
  const WeekCard({super.key});

  static const _letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DayLogCubit, DayLogState>(
      buildWhen: (a, b) => a.weekTotals != b.weekTotals,
      builder: (context, state) {
        final goal = context.select((ProfileCubit c) => c.state.settings.goals);
        final totals = state.weekTotals.length == 7 ? state.weekTotals : List<Macros?>.filled(7, null);
        final w = WeekSummary(totals, goal);
        final diff = w.kcalVsGoal;
        return GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardTitle('Esta semana'),
              const SizedBox(height: 14),
              _WeekBars(totals: totals, goal: goal.kcal, letters: _letters),
              const SizedBox(height: 16),
              if (w.daysLogged == 0)
                Text('Registra lo que comes y acá verás tu promedio de la semana.', style: AppText.footnote)
              else
                Wrap(
                  runSpacing: 14,
                  children: [
                    _Trend(
                      label: 'Promedio',
                      value: '${_thousands(w.avgKcal)} kcal/día',
                      up: diff > 0,
                      color: diff > 0 ? AppColors.missing : AppColors.calories,
                    ),
                    _Trend(
                      label: 'Proteína',
                      value: '${w.avgProtein} g/día',
                      up: w.avgProtein >= goal.protein * 0.9,
                      color: AppColors.protein,
                    ),
                    _Trend(
                      label: 'Días en déficit',
                      value: '${w.daysInDeficit} de ${w.daysLogged}',
                      up: w.daysInDeficit * 2 >= w.daysLogged,
                      color: AppColors.primary,
                    ),
                    _Trend(
                      label: diff > 0 ? 'Sobre la meta' : 'Bajo la meta',
                      value: '${_thousands(diff.abs())} kcal/día',
                      up: diff > 0,
                      color: diff > 0 ? AppColors.missing : AppColors.ringWater,
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Trend extends StatelessWidget {
  const _Trend({required this.label, required this.value, required this.up, required this.color});

  final String label;
  final String value;
  final bool up;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: 0.5,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.16), shape: BoxShape.circle),
            child: Icon(up ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down, size: 13, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.caption.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.totals, required this.goal, required this.letters});

  final List<Macros?> totals;
  final int goal;
  final List<String> letters;

  @override
  Widget build(BuildContext context) {
    const h = 84.0;
    final top = [goal, for (final t in totals) t?.kcal ?? 0].reduce((a, b) => a > b ? a : b) * 1.1;
    final goalY = top == 0 ? 0.0 : goal / top * h;
    return Semantics(
      label: 'Calorías por día: ${[for (var i = 0; i < 7; i++) '${letters[i]} ${totals[i]?.kcal ?? 0}'].join(', ')}. Meta $goal.',
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: h,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: goalY,
                  child: Container(height: 1, color: AppColors.textTertiary.withValues(alpha: 0.6)),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final t in totals)
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: top == 0 ? 0 : (t?.kcal ?? 0) / top * h),
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, _) => Container(
                              width: 14,
                              height: v < 3 ? 3 : v,
                              decoration: BoxDecoration(
                                color: t == null
                                    ? AppColors.track
                                    : (t.kcal > goal ? AppColors.missing : AppColors.calories),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final l in letters)
                Expanded(child: Center(child: Text(l, style: AppText.caption))),
            ],
          ),
        ],
      ),
    );
  }
}
