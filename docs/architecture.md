# Arquitectura

## Estructura de `lib/`
```
lib/
  main.dart          # compartido: MaterialApp + AppTheme.light + navegación raíz
  models/            # modelos y mocks compartidos (Natanael)
  theme/             # AppColors, AppTheme (Natanael)
  widgets/           # componentes reutilizables, ResponsiveShell (Natanael)
  screens/
    home/            # tablero principal (Natanael)
    auth/            # login/registro (Anne)
    capture/         # cámara, formulario, progreso (Anne)
    nutrition/       # detalle nutricional (ProPlayer on Bush)
    tips/            # cero desperdicio (Starfire)
  prompts/           # prompts y reglas de nutrición (ProPlayer on Bush)
  services/          # auth e IA (mort4mc)
```

## Capas y dependencias
- `screens/*` → pueden importar `models/`, `theme/`, `widgets/`, `services/services.dart`.
- `widgets/` → solo `theme/` y `models/`. **Nunca** importa `screens/`.
- `models/` → no importa nada del proyecto.
- `services/` → no importa `screens/` ni `widgets/`.
- **Una pantalla nunca importa a otra pantalla de otro dueño.** La navegación entre pantallas se resuelve en `main.dart`/shell de navegación o por rutas con nombre.

## Navegación
- Barra inferior, máx. 4 tabs: `Inicio`, `Nutrición`, `Tips`, `Perfil`.
- **La despensa vive en `Inicio`** (apartado visible + pantalla de detalle en `lib/screens/home/`), así no se agrega un 5.º tab ni se invade carpeta ajena.
- La consulta de plato ("¿qué tengo y qué me falta?") es un flujo que se abre desde Inicio; su pantalla vive en `lib/screens/home/`.
- Botón flotante de cámara → abre `capture` (escanear alacena o plato).
- Mientras una pantalla de otro dueño no exista, el tab muestra un **placeholder** (ver `contingencies.md`).

## Estado
- **`flutter_bloc` (Cubits)** para la lógica de negocio de las pantallas. Los servicios de mort4mc (`AuthService`, `AiConfigService`, `AiOrchestratorService`) siguen siendo `ChangeNotifier` con `provider`.
- Los providers del módulo Inicio (`HomeProviders`) van **por encima de `MaterialApp`** para que hojas y diálogos (Navigator raíz) lleguen a los cubits.
- Persistencia ligera: `shared_preferences`. El inventario y la lista de compras se guardan en el dispositivo (funcionan sin internet).
- El inventario vive en `PantryCubit` + `PantryRepository` dentro de `lib/screens/home/` (carpeta de Natanael), así no se toca `lib/services/`.

## Módulo Inicio / Despensa (`lib/screens/home/`)
```
home/
  app_shell.dart          # 4 tabs con pila propia (CupertinoTabView) + botón cámara
  home_providers.dart     # repositorios + cubits (encima de MaterialApp)
  scan_launcher.dart      # contrato ScanLauncher → lo implementa `capture` (Anne)
  home_screen.dart        # tablero
  data/                   # PantryRepository, ShoppingListRepository, MealLogRepository, DishRecipeSource
  domain/dish_matcher.dart# cruce plato × despensa (puro, offline)
  cubit/                  # PantryCubit, DishSearchCubit, ShoppingListCubit, DayLogCubit
  pantry/ dish/ shopping/ # pantallas
  widgets/                # tarjetas propias del inicio
```

## Puntos de integración con otros módulos
| Módulo | Cómo se conecta |
|---|---|
| `capture` (Anne) | Implementa `ScanLauncher` y llama a `PantryCubit.importDetected(detected, source: PantrySource.photo/receipt)` |
| `nutrition`, `tips`, perfil | Se pasan como `nutritionBuilder` / `tipsBuilder` / `profileBuilder` a `AppShell`; mientras tanto se ve "Próximamente" |
| `services` (mort4mc) | Una implementación de `DishRecipeSource` con IA puede reemplazar a `LocalDishCatalog` en `HomeProviders` |
- Una pantalla no crea sus propios servicios: los recibe con `context.read/watch`.

## Principios de producto
- **Cero chat**: formularios, cámara, progreso visual, tarjetas accionables.
- Todo flujo debe funcionar con **datos mock** si IA/red no están disponibles.
