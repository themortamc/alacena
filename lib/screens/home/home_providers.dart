import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' show ChangeNotifierProvider;

import '../../services/services.dart';
import 'cubit/day_log_cubit.dart';
import 'cubit/pantry_cubit.dart';
import 'cubit/profile_cubit.dart';
import 'hydration/hydration_cubit.dart';
import 'hydration/hydration_reminders.dart';
import 'cubit/shopping_list_cubit.dart';
import 'data/ai_dish_recipe_source.dart';
import 'data/dish_recipe_source.dart';
import 'data/meal_log_repository.dart';
import 'data/pantry_repository.dart';
import 'data/profile_repository.dart';
import 'data/shopping_list_repository.dart';
import 'scan_launcher.dart';

/// Provee repositorios y cubits del módulo Inicio/Despensa/Perfil.
///
/// Va **por encima** de `MaterialApp` para que las hojas (sheets) y diálogos,
/// que se abren en el Navigator raíz, también lleguen a los cubits.
class HomeProviders extends StatelessWidget {
  const HomeProviders({
    super.key,
    required this.child,
    this.pantryRepository,
    this.shoppingListRepository,
    this.mealLogRepository,
    this.profileRepository,
    this.dishRecipeSource,
    this.aiConfig,
    this.scanLauncher,
  });

  final Widget child;
  final PantryRepository? pantryRepository;
  final ShoppingListRepository? shoppingListRepository;
  final MealLogRepository? mealLogRepository;
  final ProfileRepository? profileRepository;

  /// Por defecto: IA (según AiConfigService) con respaldo en el catálogo local.
  final DishRecipeSource? dishRecipeSource;

  /// Configuración de IA de mort4mc. Si la app ya tiene una instancia
  /// global, pásala aquí para compartirla.
  final AiConfigService? aiConfig;

  /// Quien abre la cámara (foto de alacena / ticket). Lo reemplaza el
  /// módulo `capture` cuando esté listo.
  final ScanLauncher? scanLauncher;

  @override
  Widget build(BuildContext context) {
    final config = aiConfig;
    final Widget repositories = MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PantryRepository>(
          create: (_) => pantryRepository ?? LocalPantryRepository(),
        ),
        RepositoryProvider<ShoppingListRepository>(
          create: (_) => shoppingListRepository ?? LocalShoppingListRepository(),
        ),
        RepositoryProvider<MealLogRepository>(
          create: (_) => mealLogRepository ?? const MockMealLogRepository(),
        ),
        RepositoryProvider<ProfileRepository>(
          create: (_) => profileRepository ?? LocalProfileRepository(),
        ),
        RepositoryProvider<DishRecipeSource>(
          create: (c) =>
              dishRecipeSource ?? AiDishRecipeSource(config: c.read<AiConfigService>()),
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
            create: (c) => PantryCubit(repository: c.read<PantryRepository>())..load(),
          ),
          BlocProvider(
            create: (c) =>
                ShoppingListCubit(repository: c.read<ShoppingListRepository>())..load(),
          ),
          BlocProvider(
            create: (c) => DayLogCubit(repository: c.read<MealLogRepository>())..load(),
          ),
          BlocProvider(create: (_) => HydrationCubit()..load()),
        ],
        child: _HydrationRemindersSync(child: _DemoDataSync(child: child)),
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

/// Aplica el interruptor "Datos de demostración" del perfil a la despensa
/// y a las comidas del día.
class _DemoDataSync extends StatefulWidget {
  const _DemoDataSync({required this.child});

  final Widget child;

  @override
  State<_DemoDataSync> createState() => _DemoDataSyncState();
}

class _DemoDataSyncState extends State<_DemoDataSync> {
  bool _initialized = false;

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (a, b) =>
          b.loaded && (!a.loaded || a.settings.demoData != b.settings.demoData),
      listener: (context, state) {
        final demo = state.settings.demoData;
        final pantry = context.read<PantryCubit>();
        context.read<DayLogCubit>().setDemoEnabled(demo);
        if (!_initialized) {
          // Primer arranque: la despensa de ejemplo se siembra una sola vez.
          _initialized = true;
          if (demo) pantry.seedDemoIfNeeded();
        } else {
          // El usuario movió el interruptor en Perfil.
          demo ? pantry.addDemoData() : pantry.removeDemoData();
        }
      },
      child: widget.child,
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
