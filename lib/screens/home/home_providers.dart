import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' show ChangeNotifierProvider;

import '../../services/services.dart';
import 'cubit/day_log_cubit.dart';
import 'cubit/profile_cubit.dart';
import 'hydration/hydration_cubit.dart';
import 'hydration/hydration_reminders.dart';
import 'data/meal_log_repository.dart';
import 'data/profile_repository.dart';
import 'scan_launcher.dart';
import 'training/training_cubit.dart';
import 'walking/walking_cubit.dart';

/// Provee repositorios y cubits del Diario y el Perfil.
///
/// Va **por encima** de `MaterialApp` para que las hojas (sheets) y diálogos,
/// que se abren en el Navigator raíz, también lleguen a los cubits.
class HomeProviders extends StatelessWidget {
  const HomeProviders({
    super.key,
    required this.child,
    this.mealLogRepository,
    this.profileRepository,
    this.aiConfig,
    this.scanLauncher,
  });

  final Widget child;
  final MealLogRepository? mealLogRepository;
  final ProfileRepository? profileRepository;

  /// Configuración de IA de mort4mc. Si la app ya tiene una instancia
  /// global, pásala aquí para compartirla.
  final AiConfigService? aiConfig;

  /// Quien abre la cámara (foto del plato o del paquete).
  final ScanLauncher? scanLauncher;

  @override
  Widget build(BuildContext context) {
    final config = aiConfig;
    final Widget repositories = MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MealLogRepository>(
          create: (_) => mealLogRepository ?? LocalMealLogRepository(),
        ),
        RepositoryProvider<ProfileRepository>(
          create: (_) => profileRepository ?? LocalProfileRepository(),
        ),
        RepositoryProvider<ScanLauncher>(
          create: (_) => scanLauncher ?? const PendingScanLauncher(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (c) => ProfileCubit(repository: c.read<ProfileRepository>())..load(),
          ),
          BlocProvider(
            create: (c) => DayLogCubit(repository: c.read<MealLogRepository>())..load(),
          ),
          BlocProvider(create: (_) => HydrationCubit()..load()),
          BlocProvider(create: (_) => WalkingCubit()..load()),
          BlocProvider(create: (_) => StrengthCubit()..load()),
          BlocProvider(create: (_) => CardioCubit()..load()),
        ],
        child: _HydrationRemindersSync(child: child),
      ),
    );

    // AiConfigService es un ChangeNotifier (de mort4mc): va en su propio provider.
    return config != null
        ? ChangeNotifierProvider<AiConfigService>.value(value: config, child: repositories)
        : ChangeNotifierProvider<AiConfigService>(
            create: (_) => AiConfigService()..load(),
            child: repositories,
          );
  }
}

/// Programa o cancela los recordatorios de agua cuando cambian en Perfil.
class _HydrationRemindersSync extends StatelessWidget {
  const _HydrationRemindersSync({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (a, b) =>
          b.loaded &&
          (!a.loaded ||
              a.settings.hydrationReminders != b.settings.hydrationReminders ||
              a.settings.hydrationIntervalHours != b.settings.hydrationIntervalHours),
      listener: (context, state) async {
        final s = state.settings;
        final profile = context.read<ProfileCubit>();
        try {
          final ok = await HydrationReminders.instance.apply(
            enabled: s.hydrationReminders,
            intervalHours: s.hydrationIntervalHours,
          );
          // Sin permiso de notificaciones: se apaga el interruptor para no mentir.
          if (!ok && s.hydrationReminders) await profile.setHydrationReminders(false);
        } catch (_) {
          // Plataforma sin soporte (web, tests): no hay recordatorios.
        }
      },
      child: child,
    );
  }
}
