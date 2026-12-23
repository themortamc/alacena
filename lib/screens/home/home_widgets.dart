import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cubit/day_log_cubit.dart';
import 'cubit/profile_cubit.dart';
import 'domain/calorie_calculator.dart';
import 'hydration/hydration_cubit.dart';
import 'hydration/hydration_goal.dart';
import 'scan_launcher.dart';
import 'training/training_cubit.dart';
import 'walking/walking_cubit.dart';

/// Une la app con los widgets de Android (`Widgets.kt`): les deja las metas
/// calculadas, los redibuja cuando algo cambia, vuelve a leer lo que se sumó
/// desde ellos y abre la cámara si se tocó "foto".
class HomeWidgetsSync extends StatefulWidget {
  const HomeWidgetsSync({super.key, required this.child});

  final Widget child;

  static const channel = MethodChannel('morfometro/widgets');
  static const goalsKey = 'alacena_widget_v1';

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Pide agregar un widget a la pantalla de inicio (los nombres
  /// están en `pinWidget`, en `Widgets.kt`). `false` si el celular no deja hacerlo desde la app.
  static Future<bool> pin(String name) async {
    try {
      return await channel.invokeMethod<bool>('pin', name) ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  State<HomeWidgetsSync> createState() => _HomeWidgetsSyncState();
}

class _HomeWidgetsSyncState extends State<HomeWidgetsSync> with WidgetsBindingObserver {
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HomeWidgetsSync.channel.setMethodCallHandler((call) async {
      if (call.method == 'camera') await _openCameraIfAsked();
    });
    _changed();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openCameraIfAsked());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    HomeWidgetsSync.channel.setMethodCallHandler(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
    if (state == AppLifecycleState.paused) _push();
  }

  /// Con la app en segundo plano los widgets pudieron sumar algo.
  Future<void> _reload() async {
    final water = context.read<HydrationCubit>();
    final walk = context.read<WalkingCubit>();
    final strength = context.read<StrengthCubit>();
    final cardio = context.read<CardioCubit>();
    final log = context.read<DayLogCubit>();
    await (await SharedPreferences.getInstance()).reload();
    await Future.wait([water.load(), walk.load(), strength.load(), cardio.load(), log.refreshDay()]);
  }

  /// Espera un momento: los cubits avisan antes de terminar de guardar.
  void _changed() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _push);
  }

  Future<void> _push() async {
    _debounce?.cancel();
    final goals = context.read<ProfileCubit>().state.settings.goals;
    final kg = context.read<DayLogCubit>().state.latestWeight;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      HomeWidgetsSync.goalsKey,
      jsonEncode({
        'kcal': goals.kcal,
        'protein': goals.protein,
        'water': HydrationGoal.forWeight(kg),
        'kcalPerMinute': (kg ?? 0) * CalorieCalculator.walkingPerKgHour / 60,
        'kcalPerStrengthMinute': (kg ?? 0) * CalorieCalculator.strengthPerKgHour / 60,
        'kcalPerCardioMinute': (kg ?? 0) * CalorieCalculator.cardioPerKgHour / 60,
        'stepsPerMinute': CalorieCalculator.stepsPerMinute,
      }),
    );
    await _invoke<void>('update');
  }

  Future<void> _openCameraIfAsked() async {
    if (await _invoke<bool>('takeCamera') != true || !mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    await showScanActions(context);
  }

  /// Fuera de Android no hay nadie del otro lado.
  Future<T?> _invoke<T>(String method) async {
    try {
      return await HomeWidgetsSync.channel.invokeMethod<T>(method);
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ProfileCubit, ProfileState>(listener: (_, _) => _changed()),
        BlocListener<DayLogCubit, DayLogState>(listener: (_, _) => _changed()),
        BlocListener<HydrationCubit, Map<String, int>>(listener: (_, _) => _changed()),
        BlocListener<WalkingCubit, Map<String, int>>(listener: (_, _) => _changed()),
        BlocListener<StrengthCubit, Map<String, int>>(listener: (_, _) => _changed()),
        BlocListener<CardioCubit, Map<String, int>>(listener: (_, _) => _changed()),
      ],
      child: widget.child,
    );
  }
}
