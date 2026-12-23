import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../domain/calorie_calculator.dart';
import '../hydration/hydration_goal.dart';

/// Peso, altura, edad, sexo, cómo es el día y cuánto entrena: de ahí salen las calorías, los macros
/// y el agua. Es lo primero que se ve al estrenar la app y se vuelve a abrir
/// desde Perfil con [editing].
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, this.editing = false});

  final bool editing;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  /// Solo si se eligió acá; si no, vale la última pesada del Diario.
  double? _pickedKg;
  int? _height, _age;
  Sex? _sex;
  DailyMovement? _movement;
  Training _walking = Training.none, _strength = Training.none, _cardio = Training.none;

  @override
  void initState() {
    super.initState();
    final body = context.read<ProfileCubit>().state.settings.body;
    _height = body?.heightCm;
    _age = body?.age;
    _sex = body?.sex;
    _movement = body?.movement;
    _walking = body?.walking ?? Training.none;
    _strength = body?.strength ?? Training.none;
    _cardio = body?.cardio ?? Training.none;
  }

  BodyProfile? get _body {
    final (sex, age, height, movement) = (_sex, _age, _height, _movement);
    if (sex == null || age == null || height == null || movement == null) return null;
    return BodyProfile(
      sex: sex,
      age: age,
      heightCm: height,
      movement: movement,
      walking: _walking,
      strength: _strength,
      cardio: _cardio,
    );
  }

  Future<void> _save(BodyProfile body, double kg) async {
    final log = context.read<DayLogCubit>();
    final profile = context.read<ProfileCubit>();
    if (widget.editing) Navigator.of(context).pop();
    // Sin tocar el peso no se inventa una pesada de hoy: torcería el gasto real.
    if (_pickedKg != null && _pickedKg != log.state.latestWeight) await log.logWeight(kg);
    await profile.setBody(body, kg);
  }

  @override
  Widget build(BuildContext context) {
    final kg = _pickedKg ?? context.select((DayLogCubit c) => c.state.latestWeight);
    final body = _body;
    // Promedio por día, para ver cuánto pesa cada actividad.
    String hint(Training t, double perKgHour, String example, {bool steps = false}) {
      if (t.perWeek == 0) return example;
      final parts = [
        if (steps) '${CalorieCalculator.walkingSteps(t)} pasos',
        if (kg != null) '${CalorieCalculator.activityKcal(t, kg, perKgHour)} kcal',
      ];
      return parts.isEmpty ? example : '≈ ${parts.join(' y ')} por día';
    }

    return AppleScaffold(
      title: 'Tus datos',
      previousPageTitle: widget.editing ? 'Perfil' : null,
      trailing: widget.editing
          ? null
          : CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: context.read<ProfileCubit>().skipSetup,
              child: Text('Ahora no', style: AppText.body.copyWith(color: AppColors.textSecondary)),
            ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverList.list(
            children: [
              Text(
                'Con esto calculamos tus calorías, macros y agua. Lo puedes cambiar cuando quieras en Perfil.',
                style: AppText.footnote,
              ),
              const SizedBox(height: 14),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _ValueRow(
                      key: const Key('setup-weight'),
                      label: 'Peso',
                      value: kg == null ? null : '${kg.toStringAsFixed(1).replaceAll('.', ',')} kg',
                      onTap: () async {
                        final v = await _pickWeight(context, kg ?? 70);
                        if (v != null && mounted) setState(() => _pickedKg = v);
                      },
                    ),
                    const _Line(),
                    _ValueRow(
                      key: const Key('setup-height'),
                      label: 'Altura',
                      value: _height == null ? null : '$_height cm',
                      onTap: () async {
                        final v = await _pickInt(context, 'Altura', 'cm', 120, 230, _height ?? 170);
                        if (v != null && mounted) setState(() => _height = v);
                      },
                    ),
                    const _Line(),
                    _ValueRow(
                      key: const Key('setup-age'),
                      label: 'Edad',
                      value: _age == null ? null : '$_age años',
                      onTap: () async {
                        final v = await _pickInt(context, 'Edad', 'años', 18, 100, _age ?? 25);
                        if (v != null && mounted) setState(() => _age = v);
                      },
                    ),
                    const _Line(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
                      child: Row(
                        children: [
                          Expanded(child: Text('Sexo', style: AppText.body)),
                          CupertinoSlidingSegmentedControl<Sex>(
                            groupValue: _sex,
                            children: {for (final s in Sex.values) s: Text(s.label)},
                            onValueChanged: (v) => setState(() => _sex = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const SectionHeader(title: 'Actividad: tu día normal'),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final m in DailyMovement.values) ...[
                      if (m != DailyMovement.values.first) const _Line(),
                      _MovementRow(movement: m, selected: m == _movement, onTap: () => setState(() => _movement = m)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const SectionHeader(title: 'Lo que sumas en la semana'),
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _ValueRow(
                      key: const Key('setup-walking'),
                      label: 'Caminatas',
                      hint: hint(_walking, CalorieCalculator.walkingPerKgHour, 'Ida y vuelta a la facultad, al trabajo...', steps: true),
                      value: _trainingLabel(_walking),
                      onTap: () async {
                        final v = await _pickTraining(context, 'Minutos por día, ida y vuelta', _walking, maxPerWeek: 7);
                        if (v != null && mounted) setState(() => _walking = v);
                      },
                    ),
                    const _Line(),
                    _ValueRow(
                      key: const Key('setup-strength'),
                      label: 'Fuerza',
                      hint: hint(_strength, CalorieCalculator.strengthPerKgHour, 'Pesas o máquinas, con los descansos'),
                      value: _trainingLabel(_strength),
                      onTap: () async {
                        final v = await _pickTraining(context, 'Fuerza', _strength);
                        if (v != null && mounted) setState(() => _strength = v);
                      },
                    ),
                    const _Line(),
                    _ValueRow(
                      key: const Key('setup-cardio'),
                      label: 'Cardio o deporte',
                      hint: hint(_cardio, CalorieCalculator.cardioPerKgHour, 'Correr, bici, fútbol...'),
                      value: _trainingLabel(_cardio),
                      onTap: () async {
                        final v = await _pickTraining(context, 'Cardio o deporte', _cardio);
                        if (v != null && mounted) setState(() => _cardio = v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: body == null || kg == null
                    ? SizedBox(
                        width: double.infinity,
                        child: Text(
                          'Completa todos los datos para ver tus metas.',
                          style: AppText.footnote,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : _PlanCard(body: body, kg: kg),
              ),
              const SizedBox(height: 14),
              PillButton(
                key: const Key('setup-save'),
                label: widget.editing ? 'Usar estas metas' : 'Empezar',
                color: AppColors.calories,
                expand: true,
                onPressed: body == null || kg == null ? null : () => _save(body, kg),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) =>
      Container(margin: const EdgeInsets.only(left: 14), height: 0.5, color: AppColors.border);
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({super.key, required this.label, this.hint, required this.value, required this.onTap});

  final String label;
  final String? hint;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.99,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: hint == null ? 15 : 11),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.body),
                    if (hint != null) ...[
                      const SizedBox(height: 2),
                      Text(hint!, style: AppText.footnote.copyWith(fontSize: 12)),
                    ],
                  ],
                ),
              ),
              Text(
                value ?? 'Elegir',
                style: AppText.headline.copyWith(
                  fontSize: 16,
                  color: value == null ? AppColors.textTertiary : AppColors.calories,
                ),
              ),
              const SizedBox(width: 6),
              Icon(CupertinoIcons.chevron_right, size: 16, color: AppColors.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({required this.movement, required this.selected, required this.onTap});

  final DailyMovement movement;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.99,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(movement.label, style: AppText.body),
                    const SizedBox(height: 2),
                    Text(movement.description, style: AppText.footnote.copyWith(fontSize: 12)),
                  ],
                ),
              ),
              AnimatedOpacity(
                opacity: selected ? 1 : 0,
                duration: const Duration(milliseconds: 160),
                child: Icon(CupertinoIcons.checkmark_alt, size: 22, color: AppColors.calories),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Las metas que quedarían, para verlas antes de guardar.
class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.body, required this.kg});

  final BodyProfile body;
  final double kg;

  @override
  Widget build(BuildContext context) {
    final g = CalorieCalculator.cutGoals(body, kg);
    final spent = CalorieCalculator.tdee(body, kg);
    final active = CalorieCalculator.activeKcal(body, kg);
    Widget value(String label, String text, Color color) => Expanded(
          child: Column(
            children: [
              Text(text, style: AppText.headline.copyWith(color: color)),
              const SizedBox(height: 2),
              Text(label, style: AppText.footnote.copyWith(fontSize: 12)),
            ],
          ),
        );
    return GlassCard(
      strong: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text('${g.kcal} kcal', style: AppText.largeTitle.copyWith(color: AppColors.calories)),
          const SizedBox(height: 4),
          Text(
            spent > g.kcal
                ? 'Gastas unas $spent al día${active == 0 ? '' : ' ($active por moverte)'}. '
                    'Son ${spent - g.kcal} menos, para perder grasa.'
                : 'Es lo que gastas al día: no conviene bajar más.',
            style: AppText.footnote,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              value('Proteína', '${g.protein} g', AppColors.protein),
              value('Carbos', '${g.carbs} g', AppColors.carbs),
              value('Grasas', '${g.fat} g', AppColors.fat),
              value('Agua', '${HydrationGoal.forWeight(kg)} ml', AppColors.ringWater),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Ninguna fórmula es exacta: puede errar unas 250 kcal. Con 2 semanas de pesadas y comidas, "Gasto real" la corrige.',
            style: AppText.footnote.copyWith(fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

Future<int?> _pickInt(BuildContext context, String title, String unit, int min, int max, int initial) async {
  final v = await _showWheels(context, title, [
    (count: max - min + 1, initial: initial - min, label: (i) => '${min + i} $unit'),
  ]);
  return v == null ? null : min + v.single;
}

Future<double?> _pickWeight(BuildContext context, double initial) async {
  final tenths = (initial.clamp(30, 300) * 10).round();
  final v = await _showWheels(context, 'Peso', [
    (count: 271, initial: tenths ~/ 10 - 30, label: (i) => '${30 + i}'),
    (count: 10, initial: tenths % 10, label: (i) => ',$i kg'),
  ]);
  return v == null ? null : ((30 + v[0]) * 10 + v[1]) / 10;
}

String _trainingLabel(Training t) => t.perWeek == 0 ? 'No hago' : '${t.perWeek} × ${t.minutes} min';

/// Veces por semana y minutos de cada una.
Future<Training?> _pickTraining(BuildContext context, String title, Training t, {int maxPerWeek = 14}) async {
  final v = await _showWheels(context, title, [
    (count: maxPerWeek + 1, initial: t.perWeek == 0 ? 3 : t.perWeek, label: (i) => i == 0 ? 'No hago' : '$i por sem.'),
    (count: 36, initial: (t.perWeek == 0 ? 60 : t.minutes) ~/ 5 - 1, label: (i) => '${(i + 1) * 5} min'),
  ]);
  if (v == null) return null;
  return v[0] == 0 ? Training.none : Training(v[0], (v[1] + 1) * 5);
}

typedef _Wheel = ({int count, int initial, String Function(int) label});

/// Ruedas de iOS en una hoja inferior. `null` si se cierra sin tocar "Listo".
Future<List<int>?> _showWheels(BuildContext context, String title, List<_Wheel> wheels) {
  final picked = [for (final w in wheels) w.initial];
  return showCupertinoModalPopup<List<int>>(
    context: context,
    // Fuera de un Scaffold no hay estilo de texto: sin esto sale subrayado en amarillo.
    builder: (ctx) => DefaultTextStyle(
      style: AppText.body,
      child: Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: AppText.headline)),
                  CupertinoButton(
                    onPressed: () => Navigator.pop(ctx, picked),
                    child: Text(
                      'Listo',
                      style: AppText.headline.copyWith(color: AppColors.calories),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 216,
              child: Row(
                children: [
                  for (final (n, w) in wheels.indexed)
                    Expanded(
                      child: CupertinoPicker.builder(
                        itemExtent: 40,
                        scrollController: FixedExtentScrollController(initialItem: w.initial),
                        childCount: w.count,
                        onSelectedItemChanged: (i) {
                          picked[n] = i;
                          HapticFeedback.selectionClick();
                        },
                        itemBuilder: (_, i) => Center(child: Text(w.label(i), style: AppText.title)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    ),
  );
}
