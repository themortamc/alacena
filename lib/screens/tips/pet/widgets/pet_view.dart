import 'dart:math' as math;

import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/pet_rules.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_painter.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

const Map<PetMood, String> _kMoodNames = {
  PetMood.marchito: 'marchito',
  PetMood.decaido: 'decaído',
  PetMood.normal: 'normal',
  PetMood.feliz: 'feliz',
  PetMood.radiante: 'radiante',
};

/// Brote dibujado con CustomPainter.
///
/// - [vitality] 0..100 (se acota).
/// - [equipped] accesorios por ranura; el fondo solo se pinta si trae
///   la ranura `background`.
/// - [animate] false: no se crea ningún AnimationController (imagen fija).
///   Con animación del sistema desactivada también se queda fija.
/// - [celebrateTick]: cada cambio lanza un saltito con destellos de 1.2 s
///   (solo si hay animación activa).
class PetView extends StatefulWidget {
  const PetView({
    super.key,
    required this.vitality,
    this.equipped = const {},
    this.size = 200,
    this.animate = true,
    this.celebrateTick = 0,
  });

  final int vitality;
  final Map<AccessorySlot, String> equipped;
  final double size;
  final bool animate;
  final int celebrateTick;

  @override
  State<PetView> createState() => _PetViewState();
}

class _PetViewState extends State<PetView> with TickerProviderStateMixin {
  static const int _periodSeconds = 8;

  final PetMotion _motion = PetMotion();
  AnimationController? _controller;
  double _lastValue = 0;
  bool _reduceMotion = false;
  bool _hidden = false;

  int get _vitality => math.max(0, math.min(100, widget.vitality)).toInt();
  bool get _shouldRun => widget.animate && !_reduceMotion && !_hidden;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    // Las pestañas de la app viven en un IndexedStack: Tips se construye
    // aunque no se vea. Si está oculta, Brote se queda quieto para no gastar
    // batería ni dejar la app "animando" en segundo plano.
    _hidden = !Visibility.of(context);
    _syncController();
  }

  @override
  void didUpdateWidget(PetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncController();
    if (widget.celebrateTick != oldWidget.celebrateTick &&
        _controller != null) {
      _motion.startCelebration();
    }
  }

  void _syncController() {
    if (_shouldRun) {
      if (_controller != null) {
        return;
      }
      final c = AnimationController(
        vsync: this,
        duration: const Duration(seconds: _periodSeconds),
      );
      _lastValue = 0;
      c.addListener(_onTick);
      c.repeat();
      _controller = c;
    } else {
      final c = _controller;
      if (c == null) {
        return;
      }
      c.removeListener(_onTick);
      c.dispose();
      _controller = null;
      _motion.reset();
    }
  }

  void _onTick() {
    final c = _controller;
    if (c == null) {
      return;
    }
    var d = c.value - _lastValue;
    if (d < 0) {
      d += 1;
    }
    _lastValue = c.value;
    final mood = moodFor(_vitality);
    _motion.advance(
      d * _periodSeconds,
      speed: petMotionSpeed(mood),
      canBlink: mood != PetMood.marchito,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vitality = _vitality;
    final mood = moodFor(vitality);
    final brightness = Theme.of(context).brightness;
    final border = AppColors.border;
    final sparkle = Color.lerp(border, kPetSparkleGold, 0.85)!;
    final moodName = _kMoodNames[mood] ?? 'normal';

    return RepaintBoundary(
      child: Semantics(
        label: 'Brote, ánimo $moodName, vitalidad $vitality de 100',
        image: true,
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: PetPainter(
            vitality: vitality,
            equipped: Map<AccessorySlot, String>.of(widget.equipped),
            motion: _motion,
            shadowColor: border,
            sparkleColor: sparkle,
            brightness: brightness,
          ),
        ),
      ),
    );
  }
}
