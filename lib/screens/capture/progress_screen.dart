import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import 'capture_request.dart';
import 'widgets/ui_kit.dart';

/// Muestra el avance real del análisis de IA con sus agentes y, al completar:
/// - en Plato/Paquete avanza automáticamente a [onResult] (una sola vez);
/// - en Alacena/Ticket muestra un resumen limpio y la acción fija abajo.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({
    super.key,
    required this.request,
    required this.onResult,
    this.onResultWithRequest,
    this.stepBeat = const Duration(milliseconds: 650),
    this.autoAdvance,
    this.autoAdvanceDelay = const Duration(milliseconds: 450),
    this.resultActionLabel = 'Ver resultado',
  });

  final CaptureRequest request;
  final ValueChanged<AlacenaAnalysisResult> onResult;

  /// Si se pasa, se usa en vez de [onResult] y recibe también lo que se envió,
  /// con el detalle que se haya escrito en esta pantalla.
  final void Function(AlacenaAnalysisResult result, CaptureRequest request)? onResultWithRequest;

  /// Ritmo visual: cada agente se ve trabajando al menos este tiempo antes de
  /// pasar a "Listo". En modo demo el servicio responde al instante y, sin
  /// este ritmo, todos los agentes aparecerían listos de golpe.
  final Duration stepBeat;

  /// Si es `true`, llama a [onResult] automáticamente al completar el 100 %.
  /// Por defecto se activa en Plato/Paquete y queda manual en Alacena/Ticket.
  final bool? autoAdvance;

  /// Pausa breve al llegar a 100 % antes de auto-avanzar (se omite con
  /// "reducir movimiento").
  final Duration autoAdvanceDelay;

  /// Texto del botón principal al terminar.
  final String resultActionLabel;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  static const double _inFlightCap = 0.78;

  late CaptureRequest _request = widget.request;

  /// Cuenta los análisis: si se rehace con más detalle, la respuesta del
  /// anterior ya no vale.
  int _run = 0;

  final _detail = TextEditingController();
  final _detailFocus = FocusNode();

  bool _started = false;
  AlacenaAnalysisResult? _pending;
  AlacenaAnalysisResult? _result;
  String? _error;

  /// Cuántos agentes ya se mostraron como terminados.
  int _revealed = 0;
  double _inFlightProgress = 0.08;
  DateTime? _startedAt;
  Timer? _beat;
  Timer? _creep;
  Timer? _advanceTimer;
  bool _autoAdvanced = false;

  bool get _shouldAutoAdvance =>
      widget.autoAdvance ?? _request.mode == ScanMode.meal;

  bool get _isReceipt =>
      _request.mode == ScanMode.pantry &&
      _request.hiddenNotes.toLowerCase().contains('ticket');

  @override
  void initState() {
    super.initState();
    _detail.addListener(_onDetailChanged);
    _detailFocus.addListener(_onDetailChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _cancelTimers();
    _detail.dispose();
    _detailFocus.dispose();
    super.dispose();
  }

  void _cancelTimers() {
    _beat?.cancel();
    _creep?.cancel();
    _advanceTimer?.cancel();
  }

  /// Está escribiendo un detalle: no se pasa al resultado ni se muestra un
  /// número que no lo tenga en cuenta.
  bool get _writing =>
      _request.mode == ScanMode.meal && (_detailFocus.hasFocus || _detail.text.trim().isNotEmpty);

  void _onDetailChanged() {
    if (!mounted) return;
    setState(() {
      if (_writing && _result != null) {
        _advanceTimer?.cancel();
        _result = null;
        _autoAdvanced = false;
      }
    });
    if (!_writing) _maybeFinish();
  }

  /// Vuelve a analizar la misma foto con lo que escribió el usuario.
  void _useDetail() {
    final text = _detail.text.trim();
    if (text.isEmpty) return;
    _request = _request.withDetail(text);
    _pending = null;
    _detail.clear();
    _detailFocus.unfocus();
    _start();
  }

  void _deliver(AlacenaAnalysisResult result) {
    final withRequest = widget.onResultWithRequest;
    withRequest == null ? widget.onResult(result) : withRequest(result, _request);
  }

  Future<void> _start() async {
    if (!mounted) return;
    final run = ++_run;
    final ai = context.read<AiOrchestratorService>();
    _cancelTimers();
    setState(() {
      _started = true;
      _pending = null;
      _result = null;
      _error = null;
      _revealed = 0;
      _inFlightProgress = 0.08;
      _startedAt = DateTime.now();
      _autoAdvanced = false;
    });

    _beat = Timer.periodic(widget.stepBeat, (_) => _tickBeat());
    _creep = Timer.periodic(
      const Duration(milliseconds: 220),
      (_) => _tickCreep(),
    );

    try {
      final result = await _request.run(ai);
      if (!mounted || run != _run) return;
      _creep?.cancel();
      _pending = result;
      _maybeFinish();
    } catch (e) {
      if (!mounted || run != _run) return;
      _cancelTimers();
      setState(() => _error = e is AiFailure ? e.message : 'Revisa tu conexión e intenta de nuevo.');
    }
  }

  void _tickCreep() {
    if (!mounted || _pending != null || _error != null) {
      _creep?.cancel();
      return;
    }
    final startedAt = _startedAt;
    if (startedAt == null) return;
    final elapsedSec =
        DateTime.now().difference(startedAt).inMilliseconds / 1000.0;
    // Curva asintótica suave: comunica actividad real durante inferencias de
    // 5-15 s pero nunca supera 78 % ni marca agentes como listos sin respuesta.
    final next = (0.08 + (_inFlightCap - 0.08) * (1 - math.exp(-elapsedSec / 4.2)))
        .clamp(0.08, _inFlightCap);
    if ((next - _inFlightProgress).abs() >= 0.01) {
      setState(() => _inFlightProgress = next);
    }
  }

  void _tickBeat() {
    if (!mounted) return;
    setState(() => _revealed++);
    if (_revealed >= _stepCount) _beat?.cancel();
    _maybeFinish();
  }

  void _maybeFinish() {
    final pending = _pending;
    if (pending == null || _result != null || _revealed < _stepCount || _writing) return;
    _beat?.cancel();
    _creep?.cancel();
    setState(() => _result = pending);

    if (_shouldAutoAdvance && !_autoAdvanced) {
      _autoAdvanced = true;
      final delay = reduceMotionOf(context)
          ? Duration.zero
          : widget.autoAdvanceDelay;
      _advanceTimer = Timer(delay, () {
        if (!mounted || _result == null) return;
        _deliver(_result!);
      });
    }
  }

  int get _stepCount {
    final steps = context.read<AiOrchestratorService>().steps;
    return steps.isEmpty ? 3 : steps.length;
  }

  List<PipelineStep> _placeholderSteps(ScanMode mode) => [
        PipelineStep(
          id: 'vision',
          title: mode == ScanMode.pantry
              ? 'Agente Alacena'
              : 'Agente Visión Nutricional',
          subtitle: _runningSubtitle('vision', null),
        ),
        PipelineStep(
          id: 'nutrition',
          title: 'Agente Nutricionista',
          subtitle: _runningSubtitle('nutrition', null),
        ),
        PipelineStep(
          id: 'shopping',
          title: mode == ScanMode.pantry
              ? 'Agente Compras y Hábitos'
              : 'Calidad y recomendaciones',
          subtitle: _runningSubtitle('shopping', null),
        ),
      ];

  /// Estado que se muestra: nunca va más rápido que el ritmo visual.
  PipelineStepStatus _shownStatus(int index, PipelineStep step) {
    if (_result != null) return step.status;
    if (_error != null) {
      return step.status == PipelineStepStatus.working
          ? PipelineStepStatus.pending
          : step.status;
    }
    if (!_started) return PipelineStepStatus.pending;
    final real = step.status;
    final finished =
        real == PipelineStepStatus.done || real == PipelineStepStatus.skipped;
    if (finished && index >= _revealed) return PipelineStepStatus.working;
    return real;
  }

  String _stepTitle(PipelineStep step) {
    if (_request.mode == ScanMode.meal && step.id == 'shopping') {
      return 'Calidad y recomendaciones';
    }
    return step.title;
  }

  String _stepSubtitle(
    PipelineStep step,
    PipelineStepStatus shownStatus,
    AlacenaAnalysisResult? availableResult,
  ) {
    if (shownStatus == PipelineStepStatus.done && availableResult != null) {
      return _doneSubtitle(step.id, availableResult);
    }
    if (shownStatus == PipelineStepStatus.pending) {
      return 'En espera';
    }
    if (shownStatus == PipelineStepStatus.skipped) {
      return 'Omitido para este modo';
    }
    return _runningSubtitle(step.id, step.subtitle);
  }

  String _runningSubtitle(String id, String? serviceSubtitle) {
    final req = _request;
    if (req.mode == ScanMode.meal) {
      return switch (id) {
        'vision' => 'Identificando alimentos y porciones...',
        'nutrition' => 'Calculando calorías, macros y fibra...',
        _ => 'Revisando supuestos y avisos...',
      };
    }
    return switch (id) {
      'vision' => _isReceipt
          ? 'Leyendo productos comprados del ticket...'
          : 'Detectando ingredientes y frescura...',
      'nutrition' =>
        'Balanceando macros para ${req.people} ${req.people == 1 ? 'persona' : 'personas'}...',
      _ => 'Optimizando faltantes y ahorro estimado...',
    };
  }

  String _doneSubtitle(String id, AlacenaAnalysisResult result) {
    final n = result.dailyNutrition;
    if (result.mode == ScanMode.meal) {
      return switch (id) {
        'vision' => result.isPackage
            ? (result.servingSize != null
                ? '${result.summaryTitle} · 1 porción: ${result.servingSize}'
                : result.summaryTitle)
            : (result.ingredients.isEmpty
                ? result.summaryTitle
                : '${result.ingredients.length} ${result.ingredients.length == 1 ? 'alimento detectado' : 'alimentos detectados'}'),
        'nutrition' =>
          '${n.kcal} kcal · P ${n.proteinGrams} g · C ${n.carbsGrams} g · G ${n.fatGrams} g',
        _ => result.warnings.isNotEmpty
            ? '${result.warnings.length} ${result.warnings.length == 1 ? 'aviso' : 'avisos'} en la etiqueta'
            : (result.confidence != null
                ? 'Confianza ${result.confidence}'
                : 'Análisis listo'),
      };
    }

    final count = result.ingredients.length;
    final people = _request.people;
    return switch (id) {
      'vision' =>
        '$count ${count == 1 ? 'ingrediente identificado' : 'ingredientes identificados'}',
      'nutrition' =>
        '${n.kcal} kcal/día · $people ${people == 1 ? 'persona' : 'personas'} · grado ${n.grade}',
      _ => result.shoppingList.isNotEmpty
          ? '${result.shoppingList.length} por comprar'
          : '${result.tips.length} ${result.tips.length == 1 ? 'consejo' : 'consejos'}',
    };
  }

  String _engineLabel(AiOrchestratorService ai) {
    final finished = _result ?? _pending;
    if (finished != null) {
      if (finished.usedFallback) return 'Modo demo';
      return finished.engineUsed;
    }
    return switch (ai.config.mode) {
      AiMode.cactusLocal => 'IA local · Cactus',
      AiMode.geminiCloud => 'Gemini',
      AiMode.groqCloud => 'Groq Vision',
      AiMode.ollamaLocal => 'Ollama local',
      AiMode.auto => ai.isLocalModelLoaded
          ? 'IA local'
          : (ai.config.geminiApiKey.isNotEmpty
              ? 'Gemini'
              : (ai.config.groqApiKey.isNotEmpty ? 'Groq Vision' : 'IA híbrida')),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ai = context.watch<AiOrchestratorService>();
    final mode = _request.mode;
    final steps = _started && ai.steps.isNotEmpty
        ? ai.steps
        : _placeholderSteps(mode);
    final shown = [
      for (var i = 0; i < steps.length; i++) _shownStatus(i, steps[i]),
    ];
    final done = _result != null;
    final failed = _error != null;

    final stepProgress = done
        ? 1.0
        : shown.fold<double>(
              0,
              (sum, s) =>
                  sum +
                  switch (s) {
                    PipelineStepStatus.done ||
                    PipelineStepStatus.skipped => 1,
                    PipelineStepStatus.working => 0.4,
                    PipelineStepStatus.pending => 0,
                  },
            ) /
            steps.length;

    final double progress = done
        ? 1.0
        : failed
            ? stepProgress
            : _pending == null
                ? math.max(stepProgress, _inFlightProgress)
                : math.max(stepProgress, _inFlightProgress).clamp(0.0, 0.99);

    final completedCount = shown
        .where(
          (s) =>
              s == PipelineStepStatus.done || s == PipelineStepStatus.skipped,
        )
        .length;

    final availableResult = _result ?? (_writing ? null : _pending);
    final engine = _engineLabel(ai);

    return GlassPage(
      title: 'Análisis',
      bottomBar: _buildBottomBar(context),
      body: SafeArea(
        top: false,
        bottom: _result == null && _error == null,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _HeroCard(
              mode: mode,
              isReceipt: _isReceipt,
              progress: progress,
              done: done,
              failed: failed,
              completedCount: completedCount,
              agentCount: steps.length,
              engineLabel: engine,
              image: _request.imageBytes,
            ),
            if (mode == ScanMode.meal) ...[
              const SizedBox(height: 12),
              _detailCard(),
            ],
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Agentes trabajando',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    done
                        ? 'Completado'
                        : failed
                            ? 'Detenido'
                            : 'En vivo',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            StaggeredEntrance(
              index: 0,
              child: AnneCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Column(
                  children: [
                    for (var i = 0; i < steps.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          thickness: 0.75,
                          color: AppColors.divider,
                        ),
                      _AgentRow(
                        stepId: steps[i].id,
                        title: _stepTitle(steps[i]),
                        subtitle: _stepSubtitle(
                          steps[i],
                          shown[i],
                          availableResult,
                        ),
                        status: shown[i],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_result case final result?) ...[
              const SizedBox(height: 16),
              StaggeredEntrance(
                index: 1,
                child: _ResultSummaryCard(result: result),
              ),
            ],
            if (_error case final error?) ...[
              const SizedBox(height: 16),
              _ErrorCard(message: error),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailCard() {
    final hasText = _detail.text.trim().isNotEmpty;
    return AnneCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_request.notes.trim().isNotEmpty) ...[
            Text(
              'Contando con: ${_request.notes.trim()}',
              key: const Key('progress-notes'),
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            key: const Key('progress-detail'),
            controller: _detail,
            focusNode: _detailFocus,
            minLines: 1,
            maxLines: 4,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.send,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => _useDetail(),
            decoration: alacenaInputDecoration(
              label: '¿Qué es y cuánto?',
              hint: 'Ej.: 2 milanesas al horno, 1 cda de aceite',
              helper: 'Opcional. La IA recalcula con lo que escribas.',
            ),
          ),
          // Junto al texto y no en la barra de abajo: ahí lo taparía el teclado.
          if (hasText || (_writing && _pending != null)) ...[
            const SizedBox(height: 10),
            PrimaryActionButton(
              key: const Key('progress-use-detail'),
              label: hasText ? 'Calcular con tu detalle' : 'Seguir sin detalle',
              icon: hasText ? Icons.auto_awesome_outlined : Icons.arrow_forward_rounded,
              onPressed: hasText ? _useDetail : _detailFocus.unfocus,
            ),
          ],
        ],
      ),
    );
  }

  Widget? _buildBottomBar(BuildContext context) {
    if (_result case final result?) {
      return GlassBottomBar(
        children: [
          PrimaryActionButton(
            key: const Key('progress-primary-action'),
            label: widget.resultActionLabel,
            icon: Icons.arrow_forward_rounded,
            onPressed: () {
              _advanceTimer?.cancel();
              _deliver(result);
            },
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () {
              _advanceTimer?.cancel();
              Navigator.of(context).maybePop();
            },
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              minimumSize: const Size(48, 44),
            ),
            icon: const Icon(Icons.photo_camera_outlined, size: 18),
            label: const Text('Escanear otra vez'),
          ),
        ],
      );
    }
    if (_error != null) {
      return GlassBottomBar(
        children: [
          PrimaryActionButton(
            label: 'Reintentar',
            icon: Icons.refresh_rounded,
            onPressed: _start,
          ),
        ],
      );
    }
    return null;
  }
}

/// Tarjeta principal: motor activo, anillo con % + X de Y listos y estado.
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.mode,
    required this.isReceipt,
    required this.progress,
    required this.done,
    required this.failed,
    required this.completedCount,
    required this.agentCount,
    required this.engineLabel,
    required this.image,
  });

  final ScanMode mode;
  final bool isReceipt;
  final double progress;
  final bool done;
  final bool failed;
  final int completedCount;
  final int agentCount;
  final String engineLabel;
  final Uint8List? image;

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    final accent = failed
        ? Theme.of(context).colorScheme.error
        : mode == ScanMode.pantry
            ? AppColors.primary
            : AppColors.calories;

    final title = done
        ? '¡Listo!'
        : failed
            ? 'Algo salió mal'
            : mode == ScanMode.pantry
                ? (isReceipt
                    ? 'Leyendo tu ticket'
                    : 'Armando tu plan semanal')
                : 'Analizando tu comida';

    final subtitle = done
        ? (mode == ScanMode.pantry
            ? 'Ingredientes y plan listos para revisar.'
            : 'Calorías y macros listos.')
        : failed
            ? 'No perdiste nada: puedes reintentar ahora.'
            : (mode == ScanMode.pantry
                ? 'Reconocemos lo que tienes para sugerirte qué cocinar.'
                : 'Puede tardar hasta un minuto: la IA piensa a fondo.');

    return AnneCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  engineLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                    color: accent,
                  ),
                ),
              ),
              if (image != null) ...[
                const SizedBox(width: 12),
                Container(
                  key: const Key('progress-photo-thumb'),
                  width: 34,
                  height: 34,
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: imageOutlineColor(context)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      image!,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: reduce ? Duration.zero : const Duration(milliseconds: 420),
            curve: kEaseEmphasized,
            builder: (context, value, _) {
              final percent = (value * 100).round();
              return Semantics(
                label: 'Progreso del análisis',
                value: '$percent %, $completedCount de $agentCount listos',
                child: ProgressRing(
                  value: value,
                  color: accent,
                  trackColor: AppColors.track,
                  size: 136,
                  stroke: 10,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Progreso',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '$percent%',
                        key: const Key('progress-percent'),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                          height: 1.05,
                          color: AppColors.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$completedCount de $agentCount listos',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.35,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila limpia de agente: ícono sin fondo y estado tipográfico sin pastilla.
class _AgentRow extends StatelessWidget {
  const _AgentRow({
    required this.stepId,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  final String stepId;
  final String title;
  final String subtitle;
  final PipelineStepStatus status;

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    final agent = agentStyle(stepId);
    final active = status == PipelineStepStatus.working;
    final pending = status == PipelineStepStatus.pending;

    final (label, labelColor) = switch (status) {
      PipelineStepStatus.pending => ('En espera', AppColors.textTertiary),
      PipelineStepStatus.working => ('En curso', agent.color),
      PipelineStepStatus.done => ('Listo', agent.color),
      PipelineStepStatus.skipped => ('Omitido', AppColors.textTertiary),
    };

    // Sin fondo detrás del ícono: contorno en reposo, relleno al completar.
    final Widget iconWidget = switch (status) {
      PipelineStepStatus.done => Icon(
          Icons.check_circle_rounded,
          key: const ValueKey('done'),
          color: agent.color,
          size: 22,
        ),
      PipelineStepStatus.working => SizedBox.square(
          key: const ValueKey('working'),
          dimension: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            strokeCap: StrokeCap.round,
            color: agent.color,
            value: reduce ? 0.35 : null,
          ),
        ),
      PipelineStepStatus.skipped => Icon(
          Icons.remove_circle_outline,
          key: const ValueKey('skipped'),
          color: AppColors.textTertiary,
          size: 22,
        ),
      PipelineStepStatus.pending => Icon(
          agent.icon,
          key: const ValueKey('pending'),
          color: AppColors.textTertiary,
          size: 22,
        ),
    };

    return MergeSemantics(
      child: AnimatedOpacity(
        opacity: pending ? 0.55 : 1,
        duration: reduce ? Duration.zero : kEnterDuration,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox.square(
                dimension: 28,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: reduce ? Duration.zero : kEnterDuration,
                    transitionBuilder: statusIconTransition(reduce: reduce),
                    child: iconWidget,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        letterSpacing: -0.1,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active
                            ? AppColors.textPrimary.withValues(alpha: 0.8)
                            : AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  label,
                  style: TextStyle(
                    color: labelColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Resumen editorial limpio sin cajas tintadas ni ruido visual.
class _ResultSummaryCard extends StatelessWidget {
  const _ResultSummaryCard({required this.result});

  final AlacenaAnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final nutrition = result.dailyNutrition;
    final hasCart =
        result.shoppingList.isNotEmpty && result.estimatedShoppingCost > 0;

    final metrics = <Widget>[
      _MetricItem(
        icon: Icons.local_fire_department_outlined,
        color: AppColors.calories,
        value: nutrition.kcal.toDouble(),
        suffix: ' kcal',
        label: result.mode == ScanMode.pantry ? 'por día' : 'en tu plato',
      ),
      _MetricItem(
        icon: Icons.eco_outlined,
        color: AppColors.primary,
        value: result.ingredients.length.toDouble(),
        label:
            result.ingredients.length == 1 ? 'ingrediente' : 'ingredientes',
      ),
      if (hasCart)
        _MetricItem(
          key: const Key('progress-cart-cost'),
          icon: Icons.shopping_cart_outlined,
          color: AppColors.cameraAccent,
          value: result.estimatedShoppingCost,
          prefix: r'$',
          suffix: ' ${result.currency}',
          label: '${result.shoppingList.length} por comprar',
        ),
    ];

    return AnneCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            result.mode == ScanMode.pantry ? 'TU PLAN' : 'TU PLATO',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            result.summaryTitle,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, thickness: 0.75, color: AppColors.divider),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 14,
            children: [
              for (final metric in metrics)
                SizedBox(width: 144, child: metric),
            ],
          ),
          if (result.usedFallback) ...[
            const SizedBox(height: 14),
            Divider(height: 1, thickness: 0.75, color: AppColors.divider),
            const SizedBox(height: 10),
            Row(
              key: const Key('progress-demo-badge'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Resultado de ejemplo · configura tu clave de IA en Perfil para un análisis real.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.prefix = '',
    this.suffix = '',
  });

  final IconData icon;
  final Color color;
  final double value;
  final String label;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: CountUpText(
                  value: value,
                  decimals: 0,
                  prefix: prefix,
                  suffix: suffix,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AnneCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No pudimos completar el análisis',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          InlineError(message),
        ],
      ),
    );
  }
}
