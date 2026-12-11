# Pantallas de Anne: Auth + Captura

Dueña: **Anne**. Carpetas: `lib/screens/auth/` y `lib/screens/capture/`.
Estas pantallas no importan nada de `home/`, `nutrition/` ni `tips/`. Para salir de ellas usan callbacks, y quien coordina la navegación (Natanael) decide a dónde ir.

## Flujo

```
Abrir app
  └─ AuthGate ── ¿sesión guardada? ── sí ──► signedInBuilder (app de Natanael)
        └─ no ─► LoginScreen ─┬─ Entrar como invitado ──┐
                              ├─ Correo + contraseña ───┤──► app
                              └─ Crear cuenta ──────────┘   (RegisterScreen)

Botón de cámara de Inicio (ScanFab)
  └─ Hoja: "Escanear alacena" | "Escanear plato"
        └─ CaptureScreen [Alacena | Plato] (abre en el modo elegido)
              ├─ foto (Cámara / Galería) + formulario + nota
              └─ "Analizar con IA" ─► ProgressScreen (3 agentes)
                    └─ "Ver resultado" ─► cierra captura y progreso,
                                          vuelve a Inicio y llama onResult(resultado)
```

## Decisiones acordadas

| # | Decisión |
|---|---|
| Q1 | Un solo plan con auth y captura. La prioridad es captura/progreso (se ve en la demo). |
| Q2 | La primera pantalla es Login. **Entrar como invitado** es el botón principal; correo y contraseña van debajo; Registro tiene su propia pantalla. |
| Q3 | `AuthGate` lee la sesión guardada y salta el login si ya existe. Al hacer `logout()` vuelve solo al login. |
| Q4 | Los servicios se leen con `provider` (`context.read/watch`). Natanael los registra en `main.dart` (ver abajo). |
| Q5 | Salida por callbacks: `LoginScreen(onLoggedIn)` y `CaptureScreen(onResult)`. |
| Q6 | Una sola pantalla de captura con selector Alacena/Plato y `initialMode`. |
| Q7 | Cámara y Galería (en web, "Cámara" abre el selector de archivos). Para analizar hace falta foto **o** nota. |
| Q8 | El formulario de Alacena trae valores por defecto, así que se puede analizar sin tocar nada (ver tabla). En modo Plato solo hay foto y nota. |
| Q9 | El progreso muestra 3 tarjetas de agentes y una barra general. Al terminar aparece una tarjeta de resultado con **Ver resultado**. No hay botón de cancelar porque el servicio no lo permite. |
| Q10 | Si el resultado es de demostración (`usedFallback`), se ve la etiqueta *"Resultado de ejemplo · configura la IA para un análisis real"*. |
| Q11 | Hay pruebas en `test/screens/auth/` y `test/screens/capture/`. |
| Q12 | La documentación es este archivo. |
| Q13 | El botón flotante de cámara (`ScanFab`) vive en `capture/`. Natanael solo lo pone en su `Scaffold`. Abre una hoja con dos opciones: "Escanear alacena" y "Escanear plato". |
| Q14 | Elegir una opción abre `CaptureScreen` en ese modo. La cámara no se abre sola: en Alacena primero va el formulario, y en web la cámara es un selector de archivos. |
| Q16 | La idea tiene 4 agentes, pero el servicio hoy manda 3 pasos ("Compras y Hábitos" juntos). Se espera a que mort4mc los separe en el servicio. Cuando lo haga, Anne solo actualiza la lista inicial de `progress_screen.dart` a 4 agentes. |
| Q15 | Al tocar "Ver resultado", `ScanFab` cierra captura y progreso, vuelve a Inicio y recién ahí llama a `onResult`. Natanael solo tiene que abrir el detalle. |

### Formulario de Alacena (valores por defecto)

| Campo | Control | Por defecto | Va al servicio como |
|---|---|---|---|
| Personas | botones − / + (1 a 12) | 2 | `people` |
| Presupuesto semanal | campo numérico; si está vacío o en 0 bloquea "Analizar" | 500 (MXN) / 60000 (ARS) | `weeklyBudget` |
| Moneda | selector MXN / ARS. Si no tocaste el monto, se adapta a la moneda | MXN | `currency` |
| Objetivo | chips de una opción | Comer sano y evitar desperdicio | `goal` |
| Restricciones | chips múltiples (Vegetariano, Sin gluten, Sin lactosa) | ninguna | `restrictions` |
| Nota | texto libre | vacío | `notes` |

## Archivos

| Archivo | Qué hace |
|---|---|
| `auth/auth.dart` | Export único: `import 'package:alacena/screens/auth/auth.dart';` |
| `auth/auth_gate.dart` | `AuthGate(signedInBuilder: ...)`: carga, login o app. |
| `auth/login_screen.dart` | `LoginScreen({onLoggedIn})`: invitado, correo y contraseña, link a registro. |
| `auth/register_screen.dart` | `RegisterScreen()`: nombre, correo y contraseña. Termina con `pop(true)`. |
| `capture/capture.dart` | Export único: `import 'package:alacena/screens/capture/capture.dart';` |
| `capture/capture_request.dart` | `CaptureRequest` (datos del formulario + `run(ai)`) y `CaptureDefaults`. |
| `capture/capture_screen.dart` | `CaptureScreen({initialMode, onResult})`. |
| `capture/progress_screen.dart` | `ProgressScreen({request, onResult})`: agentes, resultado y reintento. |
| `capture/scan_launcher.dart` | `ScanFab({onResult})`, `openScanner(context, onResult:)` y `showScanOptions(context)`. |
| `capture/widgets/ui_kit.dart` | Botón principal, inputs, errores y animaciones compartidas por las dos carpetas. |

## Lo que necesita Natanael en `lib/main.dart`

Anne no toca `main.dart`. Este es el bloque para conectar las pantallas:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/auth/auth.dart';
import 'screens/capture/capture.dart';
import 'services/services.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final aiConfig = AiConfigService();
  await aiConfig.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider.value(value: aiConfig),
        ChangeNotifierProvider(
          create: (_) => AiOrchestratorService(config: aiConfig),
        ),
      ],
      child: MaterialApp(
        title: 'Alacena',
        theme: AppTheme.light,
        home: AuthGate(signedInBuilder: (_) => const HomeScreen()),
      ),
    ),
  );
}

// En el Scaffold de Inicio (HomeScreen):
Scaffold(
  // ...
  floatingActionButton: ScanFab(
    onResult: (result) {
      // Captura y progreso ya se cerraron: aquí solo se abre el detalle.
      // Navigator.of(context).push(... NutritionScreen(result: result) ...);
    },
  ),
);

// Desde otro lugar (por ejemplo, una tarjeta vacía de Inicio):
// openScanner(context, onResult: (result) { ... });
```

Para cerrar sesión (desde Perfil): `context.read<AuthService>().logout();`. `AuthGate` vuelve solo al login.

## Diseño (Better UI)

- **Tema:** `AppColors` y `AppTheme.light`. Fondo cálido, tarjetas blancas con radio 20 y borde sutil (convención del equipo).
- **Radios concéntricos:** las tarjetas de 20 px con padding de 12 px tienen la foto y los botones internos a 8 px (radio externo = interno + padding). Los inputs y botones sueltos usan 14 px.
- **Inputs:** fondo blanco con borde `#A8A29E` visible sobre el fondo cálido. Al enfocar, el borde pasa a verde de 2 px.
- **Foto:** contorno interno de 1 px negro al 10 %, para que no se funda con la tarjeta.
- **Presionar botón:** escala 0.96 en 150 ms con ease-out. Los botones deshabilitados no escalan.
- **Tarjetas de agentes:** entran escalonadas cada 100 ms, con opacidad, blur de 4 px y 12 px hacia arriba en 300 ms con ease-out.
- **Ícono de estado:** cambia con escala 0.25 → 1, opacidad y blur 4 → 0 en 300 ms, `cubic-bezier(0.2, 0, 0, 1)`. Además siempre hay un texto de estado ("En espera", "Trabajando…", "Listo"), así que la animación nunca es la única señal.
- **Cambiar Alacena/Plato:** instantáneo (es una interacción frecuente).
- **Hoja de escaneo:** fondo blanco con radio superior de 20 px. Cada opción mide 72 px de alto, tiene borde sutil, ícono en un cuadro de color suave (verde para Alacena, naranja para Plato) y escala 0.96 al presionar.
- **Reducir movimiento:** si el sistema lo pide, solo queda el fundido de opacidad.
- **Íconos:** de contorno por defecto; relleno solo en "Listo".
- **Accesibilidad:** errores y estados con `liveRegion`, tooltips en botones de ícono, autofill en correo y contraseña, y botones de 48 px como mínimo.
- **Progreso mínimo de 1.2 s:** en modo demo el análisis es casi instantáneo; así se alcanza a ver a los agentes trabajar.

## Pruebas

- `test/screens/auth/auth_screens_test.dart`: el invitado entra, se muestra el error del servicio, el registro crea la cuenta, y `AuthGate` muestra el login o salta a la app.
- `test/screens/capture/scan_launcher_test.dart`: el botón muestra las dos opciones; cerrar la hoja no abre nada; cada opción abre la captura en su modo; "Ver resultado" vuelve a Inicio y entrega el resultado.
- `test/screens/capture/capture_screens_test.dart`: "Analizar" se activa solo con foto o nota; cancelar la galería no lo activa; la foto se puede quitar; el modo Plato oculta el formulario; el presupuesto vacío bloquea; el progreso llega al resultado demo y entrega `onResult`.

## Antes de hacer push

```bash
flutter pub get
flutter analyze
flutter test
git pull --rebase
git push
```

Después hay que avisar en Discord que se crearon `test/screens/auth/` y `test/screens/capture/`, y pasarle a Natanael el bloque de `main.dart`.
