import 'dart:async';

import 'package:flutter/foundation.dart' show Uint8List;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import 'capture_request.dart';
import 'widgets/ui_kit.dart';

/// Muestra a los agentes trabajando y, al terminar, una tarjeta con el
/// resultado y el botón "Ver resultado" (que llama a [onResult]).
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({
    super.key,
    required this.request,
    required this.onResult,
    this.stepBeat = const Duration(milliseconds: 700),
    this.resultActionLabel = 'Ver resultado',
  });

  final CaptureRequest request;
  final ValueChanged<AlacenaAnalysisResult> onResult;

  /// Ritmo visual: cada agente se ve trabajando al menos este tiempo antes de
  /// pasar a "Listo". En modo demo el servicio responde al instante y, sin
  /// este ritmo, todos los agentes aparecerían listos de golpe.
  final Duration stepBeat;

  /// Texto del botón de la tarjeta de resultado.
  final String resultActionLabel;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  bool _started = false;
  AlacenaAnalysisResult? _pending;
  AlacenaAnalysisResult? _result;
  String? _error;

  /// Cuántos agentes ya se mostraron como terminados.
  int _revealed = 0;
  Timer? _beat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _beat?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (!mounted) return;
    final ai = context.read<AiOrchestratorService>();
    _beat?.cancel();
    setState(() {
      _started = true;
      _pending = null;
      _result = null;
      _error = null;
      _revealed = 0;
    });
    _beat = Timer.periodic(widget.stepBeat, (_) => _tick());
    try {
      final result = await widget.request.run(ai);
      if (!mounted) return;
      _pending = result;
      _maybeFinish();
    } catch (_) {
      _beat?.cancel();
      if (!mounted) return;
      setState(() => _error = 'Revisa tu conexión e intenta de nuevo.');
    }
  }

  void _tick() {
    if (!mounted) return;
    setState(() => _revealed++);
    // Con todos los pasos revelados el ritmo ya no frena nada.
    if (_revealed >= _stepCount) _beat?.cancel();
    _maybeFinish();
  }

  void _maybeFinish() {
    final pending = _pending;
    if (pending == null || _revealed < _stepCount) return;
    _beat?.cancel();
    setState(() => _result = pending);
  }

  int get _stepCount {
    final steps = context.read<AiOrchestratorService>().steps;
    return steps.isEmpty ? 3 : steps.length;
  }

  List<PipelineStep> _placeholderSteps(ScanMode mode) => [
    PipelineStep(
      id: 'vision',
      title: mode == ScanMode.pantry
          ? 'Agente Cero Desperdicio'
          : 'Agente Visión Nutricional',
      subtitle: 'En espera',
    ),
    const PipelineStep(
      id: 'nutrition',
      title: 'Agente Nutricionista',
      subtitle: 'En espera',
    ),
    const PipelineStep(
      id: 'shopping',
      title: 'Agente Compras y Hábitos',
      subtitle: 'En espera',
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
    // Se muestra el estado real, pero un "Listo" solo aparece cuando le toca
    // en el ritmo visual. Nunca se inventa trabajo: un paso que el servicio
    // aún no empezó sigue "En espera".
    final real = step.status;
    final finished =
        real == PipelineStepStatus.done || real == PipelineStepStatus.skipped;
    if (finished && index >= _revealed) return PipelineStepStatus.working;
    return real;
  }

  @override
  Widget build(BuildContext context) {
    final ai = context.watch<AiOrchestratorService>();
    final mode = widget.request.mode;
    final steps = _started && ai.steps.isNotEmpty
        ? ai.steps
        : _placeholderSteps(mode);
    final shown = [
      for (var i = 0; i < steps.length; i++) _shownStatus(i, steps[i]),
    ];
    final done = _result != null;
    final progress = done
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

    final completedCount = shown
        .where(
          (s) =>
              s == PipelineStepStatus.done || s == PipelineStepStatus.skipped,
        )
        .length;

    return GlassPage(
      title: 'Análisis',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Hero(
              mode: mode,
              progress: progress,
              done: done,
              failed: _error != null,
              completedCount: completedCount,
              agentCount: steps.length,
              image: widget.request.imageBytes,
            ),
            const SizedBox(height: 20),
            for (var i = 0; i < steps.length; i++) ...[
              StaggeredEntrance(
                index: i,
                child: _AgentStepTile(step: steps[i], status: shown[i]),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            if (_result case final result?)
              StaggeredEntrance(
                index: 0,
                child: _ResultCard(
                  result: result,
                  onViewResult: () => widget.onResult(result),
                  onScanAgain: () => Navigator.of(context).maybePop(),
                  actionLabel: widget.resultActionLabel,
                ),
              ),
            if (_error case final error?)
              _ErrorCard(message: error, onRetry: _start),
          ],
        ),
      ),
    );
  }
}

/// Anillo grande con el porcentaje (o la foto analizada) y el título.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.mode,
    required this.progress,
    required this.done,
    required this.failed,
    required this.completedCount,
    required this.agentCount,
    required this.image,
  });

  final ScanMode mode;
  final double progress;
  final bool done;
  final bool failed;
  final int completedCount;
  final int agentCount;
  final Uint8List? image;

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    final color = failed
        ? Theme.of(context).colorScheme.error
        : mode == ScanMode.pantry
        ? AppColors.primary
        : AppColors.calories;
    final title = done
        ? '¡Listo!'
        : failed
        ? 'Algo salió mal'
        : mode == ScanMode.pantry
        ? 'Analizando tu alacena'
        : 'Analizando tu plato';
    final subtitle = done
        ? 'Tus agentes terminaron el análisis ($agentCount/$agentCount).'
        : failed
        ? 'No perdiste nada: puedes reintentar.'
        : 'Paso ${(completedCount + 1).clamp(1, agentCount)} de $agentCount · $agentCount agentes trabajando.';

    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.14),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: reduce ? Duration.zero : const Duration(milliseconds: 500),
            curve: kEaseEmphasized,
            builder: (context, value, _) => Semantics(
              label: 'Progreso del análisis',
              value: '${(progress * 100).round()} %',
              child: ProgressRing(
                value: value,
                color: color,
                size: 136,
                stroke: 12,
                child: AnimatedSwitcher(
                  duration: reduce ? Duration.zero : kEnterDuration,
                  transitionBuilder: statusIconTransition(reduce: reduce),
                  child: done
                      ? Icon(
                          Icons.check_rounded,
                          key: const ValueKey('hero-done'),
                          size: 56,
                          color: color,
                        )
                      : image != null
                      ? Container(
                          key: const ValueKey('hero-image'),
                          width: 94,
                          height: 94,
                          foregroundDecoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: imageOutlineColor(context),
                            ),
                          ),
                          child: ClipOval(
                            child: Image.memory(
                              image!,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                            ),
                          ),
                        )
                      : Text(
                          '${(value * 100).round()}%',
                          key: const ValueKey('hero-percent'),
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.6,
                            color: color,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: AppColors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _AgentStepTile extends StatelessWidget {
  const _AgentStepTile({required this.step, required this.status});

  final PipelineStep step;
  final PipelineStepStatus status;

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    final agent = agentStyle(step.id);
    final active = status == PipelineStepStatus.working;
    final finished = status == PipelineStepStatus.done;

    final (label, labelColor) = switch (status) {
      PipelineStepStatus.pending => ('En espera', AppColors.textSecondary),
      PipelineStepStatus.working => ('Trabajando…', agent.color),
      PipelineStepStatus.done => ('Listo', agent.color),
      PipelineStepStatus.skipped => ('Omitido', AppColors.textSecondary),
    };

    // Relleno = completado; contorno = el resto (guía de íconos).
    final Widget badge = switch (status) {
      PipelineStepStatus.done => Icon(
        Icons.check_circle,
        key: const ValueKey('done'),
        color: agent.color,
        size: 26,
      ),
      PipelineStepStatus.skipped => Icon(
        Icons.remove_circle_outline,
        key: ValueKey('skipped'),
        color: AppColors.textSecondary,
      ),
      _ => Icon(
        agent.icon,
        key: ValueKey('agent-$active'),
        color: active ? agent.color : AppColors.textTertiary,
      ),
    };

    return MergeSemantics(
      child: AnimatedOpacity(
        opacity: status == PipelineStepStatus.pending ? 0.6 : 1,
        duration: reduce ? Duration.zero : kEnterDuration,
        child: AnneCard(
          tint: active ? Color.lerp(AppColors.surface, agent.color, 0.08) : null,
          child: Row(
            children: [
              SizedBox.square(
                dimension: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: reduce ? Duration.zero : kEnterDuration,
                      curve: kEaseEmphasized,
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (active || finished)
                            ? agent.color.withValues(alpha: 0.14)
                            : AppColors.surfaceMuted,
                      ),
                    ),
                    if (active)
                      SizedBox.square(
                        dimension: 48,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          strokeCap: StrokeCap.round,
                          color: agent.color,
                          value: reduce ? 0.3 : null,
                        ),
                      ),
                    AnimatedSwitcher(
                      duration: reduce ? Duration.zero : kEnterDuration,
                      transitionBuilder: statusIconTransition(reduce: reduce),
                      child: badge,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      step.subtitle,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                liveRegion: true,
                child: AnimatedContainer(
                  duration: reduce ? Duration.zero : kPressDuration,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: status == PipelineStepStatus.pending
                        ? Colors.transparent
                        : labelColor.withValues(alpha: 0.12),
                    border: status == PipelineStepStatus.pending
                        ? null
                        : Border.all(color: labelColor.withValues(alpha: 0.22)),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: labelColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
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

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.onViewResult,
    required this.onScanAgain,
    required this.actionLabel,
  });

  final AlacenaAnalysisResult result;
  final VoidCallback onViewResult;
  final VoidCallback onScanAgain;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final nutrition = result.dailyNutrition;
    final hasCart =
        result.shoppingList.isNotEmpty && result.estimatedShoppingCost > 0;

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
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 92,
            ),
            children: [
              _StatTile(
                icon: Icons.local_fire_department_outlined,
                color: AppColors.calories,
                value: nutrition.kcal.toDouble(),
                suffix: ' kcal',
                label: result.mode == ScanMode.pantry
                    ? 'por día'
                    : 'en tu plato',
              ),
              _StatTile(
                icon: Icons.eco_outlined,
                color: AppColors.primary,
                value: result.ingredients.length.toDouble(),
                label: result.ingredients.length == 1
                    ? 'ingrediente'
                    : 'ingredientes',
              ),
              if (result.mode == ScanMode.pantry && result.wasteAvoidedKg > 0)
                _StatTile(
                  icon: Icons.recycling_outlined,
                  color: AppColors.primary,
                  value: result.wasteAvoidedKg,
                  decimals: 1,
                  suffix: ' kg',
                  label: 'salvados',
                ),
              // Agente Cazador de Precios: costo del carrito más barato.
              if (hasCart)
                _StatTile(
                  key: const Key('progress-cart-cost'),
                  icon: Icons.shopping_cart_outlined,
                  color: AppColors.cameraAccent,
                  value: result.estimatedShoppingCost,
                  prefix: r'$',
                  suffix: ' ${result.currency}',
                  label: '${result.shoppingList.length} por comprar',
                ),
            ],
          ),
          if (result.usedFallback) ...[
            const SizedBox(height: 12),
            Container(
              key: const Key('progress-demo-badge'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Resultado de ejemplo · configura la IA para un análisis real',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryActionButton(
            label: actionLabel,
            icon: Icons.arrow_forward,
            onPressed: onViewResult,
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton.icon(
              onPressed: onScanAgain,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                minimumSize: const Size(48, 48),
              ),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Escanear otra vez'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mini tarjeta de métrica con la cifra subiendo y el color del dato.
class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.decimals = 0,
    this.prefix = '',
    this.suffix = '',
  });

  final IconData icon;
  final Color color;
  final double value;
  final String label;
  final int decimals;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 20, color: color),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: CountUpText(
                  value: value,
                  decimals: decimals,
                  prefix: prefix,
                  suffix: suffix,
                  style: TextStyle(
                    fontSize: 18,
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
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AnneCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'No pudimos completar el análisis',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(height: 8),
          InlineError(message),
          const SizedBox(height: 16),
          PrimaryActionButton(
            label: 'Reintentar',
            icon: Icons.refresh,
            tonal: true,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
