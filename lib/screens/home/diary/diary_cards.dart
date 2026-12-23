import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../domain/adaptive_tdee.dart';
import '../domain/week_summary.dart';
import '../hydration/hydration_cubit.dart';
import '../hydration/hydration_goal.dart';
import '../hydration/hydration_row.dart';
import '../training/training_row.dart';
import '../walking/walking_row.dart';
import 'day_goal.dart';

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
        final goal = watchDayGoal(context, state.selectedDay);
        final waterGoal = HydrationGoal.forWeight(state.latestWeight);
        final water = context.select((HydrationCubit c) => c.on(state.selectedDay));
        final eaten = state.consumed;
        double p(int v, int g) => g <= 0 ? 0 : v / g;

        final rings = <_RingData>[
          _RingData('Calorías', '${_thousands(eaten.kcal)}/${_thousands(goal.kcal)}', 'KCAL',
              p(eaten.kcal, goal.kcal), AppColors.calories, over: eaten.kcal > goal.kcal),
          _RingData('Proteína', '${eaten.protein}/${goal.protein}', 'G', p(eaten.protein, goal.protein), AppColors.protein),
          _RingData('Agua', '${_liters(water)}/${_liters(waterGoal)}', 'L',
                p(water, waterGoal), AppColors.ringWater),
        ];

        return GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardTitle(state.isToday ? 'Anillos de hoy' : 'Anillos del día'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Semantics(
                    label: [for (final r in rings) '${r.label} ${r.value} ${r.unit}'].join(', '),
                    child: SizedBox.square(
                      dimension: 132,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          for (var i = 0; i < rings.length; i++)
                            ProgressRing(
                              progress: rings[i].progress,
                              color: rings[i].color,
                              trackColor: rings[i].color.withValues(alpha: 0.22),
                              size: 132 - i * 36.0,
                              strokeWidth: 16,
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
                                TextSpan(text: r.value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: r.color, letterSpacing: -0.3)),
                                TextSpan(text: ' ${r.unit}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.color)),
                              ]),
                            ),
                            if (r.over)
                              Text('Te pasaste de la meta', style: AppText.caption.copyWith(color: AppColors.missing)),
                            if (r != rings.last) const SizedBox(height: 4),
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
    final goal = watchDayGoal(context, context.select((DayLogCubit c) => c.state.selectedDay));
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
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 12),
      child: Semantics(
        label: '$label: $grams de $goal gramos',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(child: _CardTitle(label)),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: '$grams', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color, letterSpacing: -0.3)),
                    TextSpan(text: '/$goal G', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
        final active = [for (final d in state.week) watchActiveKcal(context, d)];
        final w = WeekSummary(totals, goal, active: active);
        final diff = w.kcalVsGoal;
        return GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardTitle('Esta semana'),
              const SizedBox(height: 14),
              _WeekBars(totals: totals, goal: goal.kcal, active: active, letters: _letters),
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
  const _WeekBars({required this.totals, required this.goal, required this.active, required this.letters});

  final List<Macros?> totals;
  final int goal;
  final List<int> active;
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
                    for (final (i, t) in totals.indexed)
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
                                    : (t.kcal > goal + active[i] ? AppColors.missing : AppColors.calories),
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


String _liters(int ml) => (ml / 1000).toStringAsFixed(ml % 1000 == 0 ? 0 : (ml % 100 == 0 ? 1 : 2)).replaceAll('.', ',');

String _kg(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

/// Gasto real (Perfil): con 2 semanas de pesadas y comidas registradas,
/// calcula cuánto gastas de verdad y sugiere la meta de definición.
class WeightCard extends StatelessWidget {
  const WeightCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DayLogCubit, DayLogState>(
      buildWhen: (a, b) => a.weights != b.weights || a.recentKcal != b.recentKcal,
      builder: (context, state) {
        final latest = state.latestWeight;
        final tdee = state.tdee;
        final goal = context.select((ProfileCubit c) => c.state.settings.goals.kcal);
        // El gasto real ya incluye caminatas y entreno, que se suman aparte a la
        // meta de cada día: se descuenta el promedio para no contarlo dos veces.
        final days = state.recentKcal.keys;
        final active = days.isEmpty ? 0 : days.fold(0, (s, d) => s + watchActiveKcal(context, d)) / days.length;
        final suggested = tdee == null ? 0 : ((tdee.cutKcal - active) / 10).round() * 10;
        return GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardTitle('Gasto real'),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: latest == null ? '—' : _kg(latest),
                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                      ),
                      TextSpan(
                        text: ' kg',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text('último peso', style: AppText.footnote),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (tdee != null) ...[
                Wrap(
                  runSpacing: 14,
                  children: [
                    _Trend(
                      label: 'Gasto real',
                      value: '${_thousands(tdee.kcal)} kcal/día',
                      up: true,
                      color: AppColors.calories,
                    ),
                    _Trend(
                      label: 'Tendencia',
                      value: '${tdee.weeklyChangeKg < 0 ? '−' : '+'}${_kg(tdee.weeklyChangeKg.abs())} kg/sem',
                      up: tdee.weeklyChangeKg > 0,
                      color: tdee.weeklyChangeKg <= 0 ? AppColors.primary : AppColors.missing,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if ((suggested - goal).abs() >= 50)
                  PillButton(
                    key: const Key('use-cut-goal'),
                    label: 'Usar ${_thousands(suggested)} kcal como meta',
                    icon: CupertinoIcons.checkmark_circle_fill,
                    expand: true,
                    onPressed: () async {
                      final profile = context.read<ProfileCubit>();
                      await profile.setKcalGoal(suggested);
                      if (context.mounted) {
                        showToast(context, 'Meta actualizada: ${_thousands(profile.state.settings.goals.kcal)} kcal');
                      }
                    },
                  )
                else
                  Text('Tu meta ya está en un 20 % por debajo de tu gasto real.', style: AppText.footnote),
              ] else
                Text(_missingText(state), style: AppText.footnote),
            ],
          ),
        );
      },
    );
  }

  static String _missingText(DayLogState s) =>
      switch (AdaptiveTdee.missing(weights: s.weights, intake: s.recentKcal, today: s.today)) {
        TdeeMissing.weighIns =>
          'Pésate en ayunas 2 o 3 veces por semana. Con 2 semanas de pesadas y comidas registradas, '
              'calculo tu gasto real y corrijo tu meta, aunque las fotos no sean exactas.',
        TdeeMissing.span =>
          'Llevas ${AdaptiveTdee.spanDays(s.weights, s.today)} de ${AdaptiveTdee.minSpanDays} días de datos para calcular tu gasto real.',
        TdeeMissing.loggedDays =>
          'Registra tus comidas casi todos los días: con días sin registrar no puedo calcular tu gasto real.',
        null => '',
      };

  static Future<double?> _askWeight(BuildContext context, double? last) async {
    final controller = TextEditingController(text: last == null ? '' : _kg(last));
    String? error;
    final kg = await showCupertinoDialog<double>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          void submit() {
            final v = double.tryParse(controller.text.trim().replaceAll(',', '.'));
            if (v == null || v < 30 || v > 300) {
              setState(() => error = 'Ingresa un peso entre 30 y 300 kg');
              return;
            }
            Navigator.pop(ctx, v);
          }

          return CupertinoAlertDialog(
            title: const Text('Peso del día'),
            content: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                children: [
                  CupertinoTextField(
                    key: const Key('weight-field'),
                    controller: controller,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    placeholder: 'Ej. 78,5',
                    suffix: const Padding(padding: EdgeInsets.only(right: 8), child: Text('kg')),
                    onSubmitted: (_) => submit(),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 6),
                    Text(error!, style: TextStyle(color: AppColors.missing, fontSize: 12)),
                  ],
                ],
              ),
            ),
            actions: [
              CupertinoDialogAction(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              CupertinoDialogAction(isDefaultAction: true, onPressed: submit, child: const Text('Guardar')),
            ],
          );
        },
      ),
    );
    // Sin dispose: el diálogo aún anima su cierre y usaría un controller ya liberado.
    return kg;
  }
}

/// Lo que se anota cada día, todo junto y a la vista al abrir la app.
class DayActionsCard extends StatelessWidget {
  const DayActionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    Widget line() => Container(margin: const EdgeInsets.only(left: 52), height: 0.5, color: AppColors.border);
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          const DayWeightRow(),
          line(),
          const HydrationRow(),
          line(),
          const WalkingRow(),
          line(),
          const TrainingRow(),
        ],
      ),
    );
  }
}

/// Peso del día elegido: se anota o corrige día por día, como las comidas.
class DayWeightRow extends StatelessWidget {
  const DayWeightRow({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DayLogCubit, DayLogState>(
      buildWhen: (a, b) => a.weights != b.weights || a.selectedDay != b.selectedDay,
      builder: (context, state) {
        final kg = state.selectedWeight;
        final last = state.latestWeight;
        final future = state.selectedDay.isAfter(state.today);
        Future<void> ask() async {
          final day = state.selectedDay;
          final v = await WeightCard._askWeight(context, kg ?? last);
          if (v != null && context.mounted) await context.read<DayLogCubit>().logWeight(v, day: day);
        }

        return DayRow(
          icon: Icons.monitor_weight_outlined,
          color: AppColors.calories,
          title: kg == null ? 'Peso' : 'Peso · ${_kg(kg)} kg',
          subtitle: kg != null
              ? 'Toca para corregir'
              : last == null
                  ? 'Anota tu peso'
                  : 'Último: ${_kg(last)} kg',
          onTap: future ? null : ask,
          buttons: [
            CounterButton(
              key: const Key('log-weight'),
              icon: kg == null ? CupertinoIcons.plus : CupertinoIcons.pencil,
              label: kg == null ? 'Anotar peso' : 'Corregir peso',
              color: AppColors.calories,
              filled: kg == null,
              onPressed: future ? null : ask,
            ),
          ],
        );
      },
    );
  }
}
