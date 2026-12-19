import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/nutrition.dart';
import '../../widgets/glass_sheet.dart';
import '../home/cubit/profile_cubit.dart';

import '../../theme/app_theme.dart';
import '../../widgets/apple_scaffold.dart';
import '../../widgets/expandable.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/pressable.dart';
import '../../widgets/responsive_shell.dart';
import 'data/nutrition_profile_store.dart';
import 'domain/calorie_calculator.dart';
import 'utils/nutrition_format.dart';

/// Formulario que estima calorías y macros diarios con Mifflin-St Jeor.
///
/// Cuando se abre como hoja modal, [closeOnSave] hace que se cierre al guardar
/// el plan; la portada de Nutrición muestra el resumen guardado.
class MacroCalculatorScreen extends StatefulWidget {
  const MacroCalculatorScreen({super.key, this.closeOnSave = false});

  final bool closeOnSave;

  @override
  State<MacroCalculatorScreen> createState() => _MacroCalculatorScreenState();
}

class _MacroCalculatorScreenState extends State<MacroCalculatorScreen> {
  final _ageController = TextEditingController(text: '30');
  final _heightController = TextEditingController(text: '170');
  final _weightController = TextEditingController(text: '70');

  final _store = const LocalNutritionProfileStore();

  Sex _sex = Sex.male;
  ActivityLevel _activity = ActivityLevel.moderate;
  FitnessGoal _goal = FitnessGoal.maintain;
  MacroPlan? _plan;
  String? _error;
  bool _saved = false;

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    FocusScope.of(context).unfocus();
    final age = int.tryParse(_ageController.text.trim());
    final height = double.tryParse(_heightController.text.trim().replaceAll(',', '.'));
    final weight = double.tryParse(_weightController.text.trim().replaceAll(',', '.'));

    String? error;
    if (age == null || age < 14 || age > 100) {
      error = 'Ingresa una edad entre 14 y 100 años.';
    } else if (height == null || height < 120 || height > 230) {
      error = 'Ingresa una altura entre 120 y 230 cm.';
    } else if (weight == null || weight < 35 || weight > 300) {
      error = 'Ingresa un peso entre 35 y 300 kg.';
    }

    if (error != null) {
      setState(() {
        _error = error;
        _plan = null;
      });
      return;
    }

    final plan = CalorieCalculator.calculate(CalculatorInput(
      sex: _sex,
      age: age!,
      heightCm: height!,
      weightKg: weight!,
      activity: _activity,
      goal: _goal,
    ));

    setState(() {
      _error = null;
      _plan = plan;
      _saved = false;
    });

    // El plan alimenta las recomendaciones de "Aprovecha tu despensa".
    try {
      await _store.savePlan(plan);
      if (mounted) setState(() => _saved = true);
    } catch (_) {
      // Sin almacenamiento disponible: el plan sigue visible en esta visita.
    }

    if (widget.closeOnSave && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveShell(
      child: AppleScaffold(
        title: 'Calculadora',
        previousPageTitle: 'Nutrición',
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Calorías y macros según tu cuerpo y tu objetivo.',
                    style: AppText.footnote.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverToBoxAdapter(child: _buildForm()),
          ),
          if (_plan != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              sliver: SliverToBoxAdapter(child: _buildPlan(_plan!)),
            ),
          if (_plan != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              sliver: SliverToBoxAdapter(child: _buildMethod()),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Estimación para adultos sanos. No sustituye a un profesional '
                'de la salud.',
                style: AppText.caption.copyWith(color: AppColors.textTertiary, height: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return GlassCard(
      strong: true,
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel('Sexo'),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final sex in Sex.values) ...[
                Expanded(
                  child: _ChoiceBox(
                    label: sex.label,
                    selected: _sex == sex,
                    onTap: () => setState(() => _sex = sex),
                  ),
                ),
                if (sex != Sex.values.last) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 18),
          const _FieldLabel('Datos corporales'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _NumberField(controller: _ageController, label: 'Edad', suffix: 'años'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _NumberField(controller: _heightController, label: 'Altura', suffix: 'cm'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _NumberField(controller: _weightController, label: 'Peso', suffix: 'kg'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const _FieldLabel('Nivel de actividad'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<ActivityLevel>(
                value: _activity,
                isExpanded: true,
                borderRadius: BorderRadius.circular(14),
                icon: const Icon(CupertinoIcons.chevron_down, size: 16),
                style: AppText.body,
                items: [
                  for (final level in ActivityLevel.values)
                    DropdownMenuItem(value: level, child: Text(level.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _activity = value);
                },
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(_activity.description, style: AppText.caption),
          const SizedBox(height: 18),
          const _FieldLabel('Objetivo'),
          const SizedBox(height: 8),
          for (final goal in FitnessGoal.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _GoalOption(
                goal: goal,
                selected: _goal == goal,
                onTap: () => setState(() => _goal = goal),
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(
              _error!,
              style: AppText.footnote.copyWith(color: AppColors.missing),
            ),
          ],
          const SizedBox(height: 8),
          PillButton(
            label: widget.closeOnSave ? 'Guardar mi plan' : 'Calcular mis macros',
            icon: CupertinoIcons.flame,
            expand: true,
            onPressed: _calculate,
          ),
        ],
      ),
    );
  }

  ProfileCubit? _readProfile() {
    try {
      return context.read<ProfileCubit>();
    } catch (_) {
      return null; // calculadora abierta sin perfil (pruebas)
    }
  }

  Widget _buildPlan(MacroPlan plan) {
    final adjustment = plan.adjustment;
    final adjustmentLabel = adjustment == 0
        ? 'Sin ajuste'
        : '${adjustment > 0 ? '+' : '−'}${formatThousands(adjustment.abs())} kcal';

    return GlassCard(
      strong: true,
      blur: false,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tu objetivo diario', style: AppText.caption),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatThousands(plan.kcal),
                style: AppText.largeTitle.copyWith(fontSize: 42, height: 1),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('kcal', style: AppText.headline),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${plan.goal.label} · actividad ${plan.activity.label.toLowerCase()}',
            style: AppText.footnote,
          ),
          const SizedBox(height: 18),
          _MacroDistribution(
            label: 'Proteína',
            grams: plan.proteinG,
            percent: plan.proteinPct,
            color: AppColors.protein,
          ),
          const SizedBox(height: 12),
          _MacroDistribution(
            label: 'Carbohidratos',
            grams: plan.carbsG,
            percent: plan.carbsPct,
            color: AppColors.carbs,
          ),
          const SizedBox(height: 12),
          _MacroDistribution(
            label: 'Grasas',
            grams: plan.fatG,
            percent: plan.fatPct,
            color: AppColors.fat,
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          _MetricRow(label: 'Metabolismo basal', value: '${formatThousands(plan.bmr)} kcal'),
          _MetricRow(label: 'Gasto diario total', value: '${formatThousands(plan.tdee)} kcal'),
          _MetricRow(label: 'Ajuste por objetivo', value: adjustmentLabel),
          _MetricRow(label: 'Objetivo antes de redondear', value: '${formatThousands(plan.targetKcal)} kcal'),
          if (_readProfile() case final profile?) ...[
            const SizedBox(height: 14),
            PillButton(
              label: 'Usar como mis metas',
              icon: CupertinoIcons.checkmark_circle_fill,
              expand: true,
              onPressed: () async {
                await profile.setGoals(
                  Macros(kcal: plan.kcal, protein: plan.proteinG, carbs: plan.carbsG, fat: plan.fatG),
                );
                if (mounted) showToast(context, 'Metas actualizadas en tu diario');
              },
            ),
          ],
          if (_saved) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(CupertinoIcons.check_mark_circled_solid,
                    size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Plan guardado',
                    style: AppText.caption.copyWith(color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMethod() {
    return ExpandableTile(
      title: '¿Cómo lo calculamos?',
      icon: CupertinoIcons.info_circle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mifflin-St Jeor: 10 × peso + 6,25 × altura − 5 × edad + 5 (hombre) '
            'o −161 (mujer). Después multiplicamos por tu actividad (1,2–1,9) y '
            'aplicamos el ajuste del objetivo: −20 % para perder grasa, 0 % para '
            'mantener y +12 % para ganar músculo.',
            style: AppText.footnote.copyWith(height: 1.45),
          ),
          const SizedBox(height: 10),
          Text(
            'Proteína: 1,6–2 g por kg de peso. Grasa: mínimo 0,6 g/kg y en torno '
            'al 27–30 % de las calorías. Carbohidratos: el resto. Se aplican suelos '
            'de seguridad de 1.200 kcal (mujeres) y 1.500 kcal (hombres).',
            style: AppText.footnote.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(label, style: AppText.caption.copyWith(color: AppColors.textPrimary));
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({required this.controller, required this.label, required this.suffix});

  final TextEditingController controller;
  final String label;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  style: AppText.headline.copyWith(fontSize: 16),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Text(suffix, style: AppText.caption),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChoiceBox extends StatelessWidget {
  const _ChoiceBox({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.12) : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: AppText.body.copyWith(
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _GoalOption extends StatelessWidget {
  const _GoalOption({required this.goal, required this.selected, required this.onTap});

  final FitnessGoal goal;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (goal) {
        FitnessGoal.lose => CupertinoIcons.arrow_down_right,
        FitnessGoal.maintain => CupertinoIcons.equal,
        FitnessGoal.gain => CupertinoIcons.arrow_up_right,
      };

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.10) : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(
              _icon,
              size: 18,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal.label,
                    style: AppText.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                  Text(goal.description, style: AppText.caption),
                ],
              ),
            ),
            Icon(
              selected ? CupertinoIcons.check_mark_circled_solid : CupertinoIcons.circle,
              size: 20,
              color: selected ? AppColors.primary : AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroDistribution extends StatelessWidget {
  const _MacroDistribution({
    required this.label,
    required this.grams,
    required this.percent,
    required this.color,
  });

  final String label;
  final int grams;
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: AppText.footnote.copyWith(color: AppColors.textPrimary))),
            Text('$grams g · $percent %', style: AppText.caption.copyWith(color: AppColors.textPrimary)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: SizedBox(
            height: 7,
            child: Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: color.withValues(alpha: 0.13))),
                FractionallySizedBox(
                  widthFactor: (percent / 100).clamp(0.02, 1.0),
                  child: ColoredBox(color: color),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.footnote)),
          Text(value, style: AppText.footnote.copyWith(color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
