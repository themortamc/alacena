import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSlidingSegmentedControl;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/expandable.dart';
import '../home/cubit/day_log_cubit.dart';
import 'capture_request.dart';
import 'widgets/ui_kit.dart';

/// Resultado de la foto de un plato: calorías, macros y detalle estimados,
/// con la opción de afinar la estimación con una descripción y de guardarlo
/// en las comidas de hoy.
class MealResultScreen extends StatefulWidget {
  const MealResultScreen({
    super.key,
    required this.result,
    required this.request,
    required this.onDone,
  });

  final AlacenaAnalysisResult result;

  /// Lo que se envió a la IA (foto y notas), para poder volver a estimar.
  final CaptureRequest request;

  /// Se llama al terminar (guardado o no) para cerrar el flujo de captura.
  final VoidCallback onDone;

  @override
  State<MealResultScreen> createState() => _MealResultScreenState();
}

class _MealResultScreenState extends State<MealResultScreen> {
  late AlacenaAnalysisResult _result = widget.result;
  final _extra = TextEditingController();
  bool _busy = false;
  String? _error;
  MealType _type = MealType.forTime(DateTime.now());

  /// Cuántas porciones de la etiqueta se comen (solo paquetes).
  int _portions = 1;

  /// Qué parte del plato de la foto se comió (solo platos).
  double _eaten = 1;
  static final _eatenOptions = {0.5: '½', 0.75: '¾', 1.0: 'Todo', 1.5: '1½'};

  @override
  void dispose() {
    _extra.dispose();
    super.dispose();
  }

  /// Lo que el usuario fue aclarando; al guardar se recuerda para la próxima.
  final _corrections = <String>[];

  String get _itemsText => [
        for (final i in _result.ingredients) [i.name, i.quantity].where((t) => t.isNotEmpty).join(' '),
      ].join(', ');

  Future<void> _refine(String extra) async {
    if (extra.isEmpty || _busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = widget.request;
      // Se manda la descripción original, lo que el modelo detectó y lo nuevo.
      final notes = [
        if (r.promptNotes.isNotEmpty) r.promptNotes,
        'Antes se estimó "${_result.summaryTitle}" con ${_result.dailyNutrition.kcal} kcal: $_itemsText.',
        'Aclaraciones del usuario (prioridad alta): ${[..._corrections, extra].join('; ')}',
      ].join('\n');
      final next = await context.read<AiOrchestratorService>().analyzeMealPlate(
            imageBytes: r.imageBytes,
            notes: notes,
          );
      if (!mounted) return;
      setState(() {
        _result = next;
        _corrections.add(extra);
        _extra.clear();
        _portions = 1;
        _eaten = 1;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e is AiFailure ? e.message : 'No pudimos recalcular. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final n = _shown;
    final log = _readLog();
    final now = DateTime.now();
    final ai = context.read<AiOrchestratorService>();
    if (log != null) {
      if (_corrections.isNotEmpty) await ai.rememberCorrection(_result.summaryTitle, _corrections.join('; '));
      await log.addMeal(
        MealEntry(
          id: 'scan_${now.microsecondsSinceEpoch}',
          name: _result.isPackage
              ? (_portions > 1 ? '${_result.summaryTitle} (x$_portions)' : _result.summaryTitle)
              : (_eaten != 1 ? '${_result.summaryTitle} (${_eatenOptions[_eaten]})' : _result.summaryTitle),
          type: _type,
          emoji: _type.emoji,
          eatenAt: now,
          macros: Macros(
            kcal: n.kcal,
            protein: n.proteinGrams,
            carbs: n.carbsGrams,
            fat: n.fatGrams,
          ),
          detail: [widget.request.notes.trim(), ..._corrections, _itemsText].where((t) => t.isNotEmpty).join(' | '),
        ),
      );
    }
    if (!mounted) return;
    widget.onDone();
  }

  /// Valores a mostrar y guardar: por las porciones (paquete) o por la
  /// parte del plato que se comió.
  NutritionSummary get _shown => _result.dailyNutrition.scaled(
        _result.isPackage ? _portions.toDouble() : _eaten,
      );

  DayLogCubit? _readLog() {
    try {
      return context.read<DayLogCubit>();
    } catch (_) {
      return null; // sin registro de comidas (uso aislado / pruebas)
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _shown;
    // Un resultado de ejemplo (sin clave de IA) no se guarda: ensuciaría el diario.
    final hasLog = _readLog() != null && !_result.usedFallback;
    final pkg = _result.isPackage;
    return GlassPage(
      title: pkg ? 'Tu producto' : 'Tu plato',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          AnneCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_result.summaryTitle,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${n.kcal}',
                        key: const Key('meal-kcal'),
                        style: TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: AppColors.calories)),
                    Padding(
                      padding: EdgeInsets.only(left: 6, bottom: 8),
                      child: Text('kcal aprox.', style: TextStyle(color: AppColors.textSecondary)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _Macro('Proteína', '${n.proteinGrams} g', AppColors.protein),
                    _Macro('Carbos', '${n.carbsGrams} g', AppColors.carbs),
                    _Macro('Grasas', '${n.fatGrams} g', AppColors.fat),
                  ],
                ),
                if (!pkg) ...[
                  const SizedBox(height: 14),
                  Text('¿Cuánto comiste del plato?',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final e in _eatenOptions.entries)
                        ChoiceChip(
                          key: Key('eaten-${e.key}'),
                          label: Text(e.value),
                          selected: _eaten == e.key,
                          onSelected: (_) => setState(() => _eaten = e.key),
                        ),
                    ],
                  ),
                ],
                if (pkg) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _result.servingSize == null
                              ? 'Porciones'
                              : 'Porciones (1 = ${_result.servingSize})',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ),
                      IconButton(
                        key: const Key('portions-minus'),
                        tooltip: 'Menos porciones',
                        onPressed: _portions > 1 ? () => setState(() => _portions--) : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('$_portions', key: const Key('portions'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      IconButton(
                        key: const Key('portions-plus'),
                        tooltip: 'Más porciones',
                        onPressed: _portions < (_result.servingsPerPackage ?? 20)
                            ? () => setState(() => _portions++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  if (_result.servingsPerPackage != null)
                    Text('El paquete trae ${_result.servingsPerPackage} porciones.',
                        style: TextStyle(fontSize: 12, color: AppColors.textTertiary)),
                  if (_result.warnings.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final w in _result.warnings)
                          Chip(
                            label: Text(w, style: TextStyle(fontSize: 12, color: AppColors.missing)),
                            backgroundColor: AppColors.missing.withValues(alpha: 0.1),
                            side: BorderSide.none,
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ],
                ],
                if (_result.confidence != null) ...[
                  const SizedBox(height: 12),
                  Text('Confianza de la estimación: ${_result.confidence}',
                      key: const Key('meal-confidence'),
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ],
              ],
            ),
          ),
          if (_result.question case final q?) ...[
            const SizedBox(height: 12),
            AnneCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(q.text, style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  const SizedBox(height: 8),
                  if (_busy)
                    Text('Recalculando...', style: TextStyle(color: AppColors.textSecondary))
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final o in q.options)
                          ActionChip(label: Text(o), onPressed: () => _refine('${q.text} $o')),
                      ],
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: TextStyle(color: AppColors.missing)),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (_detailRows(n).isNotEmpty)
            AnneCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionLabel('Detalle nutricional'),
                  for (final row in _detailRows(n)) _Row(label: row.$1, value: row.$2),
                ],
              ),
            ),
          if (_result.ingredients.isNotEmpty || _result.assumptions.isNotEmpty) ...[
            const SizedBox(height: 12),
            AnneCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel(pkg ? 'Ingredientes' : 'Qué detectamos'),
                  for (final i in _result.ingredients)
                    _Row(
                      label: i.quantity.isEmpty ? i.name : '${i.name} · ${i.quantity}',
                      value: i.kcal == null ? '' : '${i.kcal} kcal',
                    ),
                  if (_result.assumptions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Supusimos: ${_result.assumptions.join(' · ')}',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          ExpandableTile(
            title: '¿Algo no cuadra?',
            subtitle: pkg ? 'Dinos qué producto es y recalculamos' : 'Agrega detalles y recalculamos',
            icon: Icons.tune,
            initiallyExpanded: _error != null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('meal-extra'),
                  controller: _extra,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: alacenaInputDecoration(
                    label: 'Más detalles',
                    hint: 'Ej.: 200 g de arroz, frito con aceite',
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: AppColors.missing)),
                ],
                const SizedBox(height: 10),
                PrimaryActionButton(
                  label: 'Recalcular',
                  icon: Icons.refresh,
                  tonal: true,
                  busy: _busy,
                  onPressed: _busy ? null : () => _refine(_extra.text.trim()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (hasLog) ...[
            SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<MealType>(
                key: const Key('meal-type'),
                groupValue: _type,
                children: {
                  for (final t in MealType.values)
                    t: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(t.label, style: const TextStyle(fontSize: 13)),
                    ),
                },
                onValueChanged: (t) {
                  if (t != null) setState(() => _type = t);
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          PrimaryActionButton(
            label: hasLog ? 'Guardar en mis comidas' : 'Listo',
            icon: Icons.check,
            onPressed: hasLog ? _save : widget.onDone,
          ),
          if (hasLog)
            TextButton(onPressed: widget.onDone, child: const Text('Descartar')),
          const SizedBox(height: 8),
          Text(
            _result.usedFallback
                ? 'Resultado de ejemplo: no se guarda en tu diario. Agrega tu clave de IA en Perfil.'
                : 'Estimación a partir de la foto; puede variar.',
            key: _result.usedFallback ? const Key('meal-demo-badge') : null,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textTertiary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  List<(String, String)> _detailRows(NutritionSummary n) => [
        if (n.fiberGrams != null) ('Fibra', '${n.fiberGrams} g'),
        if (n.sugarGrams != null) ('Azúcares', '${n.sugarGrams} g'),
        if (n.saturatedFatGrams != null) ('Grasa saturada', '${n.saturatedFatGrams} g'),
        if (n.sodiumMg != null) ('Sodio', '${n.sodiumMg} mg'),
        if (n.cholesterolMg != null) ('Colesterol', '${n.cholesterolMg} mg'),
      ];
}

class _Macro extends StatelessWidget {
  const _Macro(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ]),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(color: AppColors.textPrimary))),
          Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
