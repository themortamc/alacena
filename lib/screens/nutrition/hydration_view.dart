import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/pill_button.dart';
import '../../../widgets/section_header.dart';
import 'data/nutrition_profile_store.dart';
import 'domain/hydration_calculator.dart';
import 'utils/nutrition_format.dart';

/// Pestaña de hidratación: estima el agua diaria con peso, edad, ejercicio y
/// clima, y guarda el resultado para no tener que repetirlo.
class HydrationView extends StatefulWidget {
  const HydrationView({super.key, this.store = const LocalNutritionProfileStore()});

  final NutritionProfileStore store;

  @override
  State<HydrationView> createState() => _HydrationViewState();
}

class _HydrationViewState extends State<HydrationView> {
  final _weightController = TextEditingController(text: '70');
  final _ageController = TextEditingController(text: '30');

  static const _exerciseOptions = [0, 30, 60, 90, 120];

  int _exerciseMinutes = 30;
  bool _hotClimate = false;
  HydrationPlan? _plan;
  String? _error;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _weightController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final plan = await widget.store.loadHydration();
      if (!mounted || plan == null) return;
      setState(() {
        _plan = plan;
        _weightController.text = plan.weightLabel;
        _ageController.text = '${plan.input.age}';
        _exerciseMinutes = plan.input.exerciseMinutes;
        _hotClimate = plan.input.hotClimate;
        _saved = true;
      });
    } catch (_) {
      // Sin almacenamiento: se parte de los valores por defecto.
    }
  }

  Future<void> _calculate() async {
    FocusScope.of(context).unfocus();
    final weight = double.tryParse(
      _weightController.text.trim().replaceAll(',', '.'),
    );
    final age = int.tryParse(_ageController.text.trim());

    String? error;
    if (weight == null || weight < 30 || weight > 250) {
      error = 'Ingresa un peso entre 30 y 250 kg.';
    } else if (age == null || age < 14 || age > 100) {
      error = 'Ingresa una edad entre 14 y 100 años.';
    }

    if (error != null) {
      setState(() {
        _error = error;
        _plan = null;
      });
      return;
    }

    final plan = HydrationCalculator.calculate(HydrationInput(
      weightKg: weight!,
      age: age!,
      exerciseMinutes: _exerciseMinutes,
      hotClimate: _hotClimate,
    ));

    setState(() {
      _error = null;
      _plan = plan;
      _saved = false;
    });

    try {
      await widget.store.saveHydration(plan);
      if (mounted) setState(() => _saved = true);
    } catch (_) {
      // Sin almacenamiento: el cálculo sigue visible en esta visita.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tu agua, calculada',
          style: AppText.title.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 4),
        Text(
          'Usamos 35 ml por kg de peso (30 ml desde los 65 años), más el agua '
          'que pierdes al entrenar y un ajuste si hace calor.',
          style: AppText.footnote.copyWith(height: 1.35),
        ),
        const SizedBox(height: 14),
        _buildForm(),
        if (_plan != null) ...[
          const SizedBox(height: 14),
          _buildPlan(_plan!),
        ],
        const SizedBox(height: 14),
        _buildMethod(),
      ],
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
          Row(
            children: [
              Expanded(
                child: _NumberField(
                  controller: _weightController,
                  label: 'Peso',
                  suffix: 'kg',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _NumberField(
                  controller: _ageController,
                  label: 'Edad',
                  suffix: 'años',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Ejercicio al día',
            style: AppText.caption.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _exerciseMinutes,
                isExpanded: true,
                borderRadius: BorderRadius.circular(14),
                icon: const Icon(CupertinoIcons.chevron_down, size: 16),
                style: AppText.body,
                items: [
                  for (final minutes in _exerciseOptions)
                    DropdownMenuItem(
                      value: minutes,
                      child: Text(
                        minutes == 0 ? 'Sin ejercicio' : '$minutes minutos',
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _exerciseMinutes = value);
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Clima caluroso (+10 %)',
                  style: AppText.body.copyWith(color: AppColors.textPrimary),
                ),
              ),
              CupertinoSwitch(
                value: _hotClimate,
                activeTrackColor: AppColors.primary,
                onChanged: (value) => setState(() => _hotClimate = value),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(
              _error!,
              style: AppText.footnote.copyWith(color: AppColors.missing),
            ),
          ],
          const SizedBox(height: 10),
          PillButton(
            label: 'Calcular mi agua',
            icon: CupertinoIcons.drop,
            expand: true,
            onPressed: _calculate,
          ),
        ],
      ),
    );
  }

  Widget _buildPlan(HydrationPlan plan) {
    return GlassCard(
      strong: true,
      blur: false,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tu meta diaria', style: AppText.caption),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatThousands(plan.totalMl),
                style: AppText.largeTitle.copyWith(fontSize: 42, height: 1),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('ml', style: AppText.headline),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '≈ ${plan.glasses} vasos de 250 ml · ${plan.weightLabel} kg · '
            '${plan.input.age} años',
            style: AppText.footnote,
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          _MetricRow(
            label: 'Base por peso',
            value: '${formatThousands(plan.baseMl)} ml',
          ),
          _MetricRow(
            label: 'Ejercicio',
            value: '${formatThousands(plan.exerciseMl)} ml',
          ),
          _MetricRow(
            label: 'Clima caluroso',
            value: '${formatThousands(plan.climateMl)} ml',
          ),
          if (_saved) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  CupertinoIcons.check_mark_circled_solid,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Meta guardada en tu perfil de nutrición.',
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
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Cómo lo calculamos'),
          Text(
            'Ingesta de referencia EFSA: 35 ml por kg al día en adultos de '
            '18–64 años y 30 ml/kg desde los 65. Sumamos unos 500 ml por hora '
            'de ejercicio (ACSM) y un 10 % en clima caluroso. Se limita el '
            'resultado a un rango seguro de 1,5–5 litros.',
            style: AppText.footnote.copyWith(height: 1.45),
          ),
          const SizedBox(height: 8),
          Text(
            'No incluye el agua de los alimentos ni reemplaza la indicación de '
            'un profesional si tienes una condición renal o cardíaca.',
            style: AppText.caption.copyWith(
              color: AppColors.textTertiary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.suffix,
  });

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
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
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
          Text(
            value,
            style: AppText.footnote.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
