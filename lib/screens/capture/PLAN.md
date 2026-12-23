# Pantallas de Anne: Auth + Captura

Dueña: **Anne**. Carpetas: `lib/screens/auth/` y `lib/screens/capture/`.
Estas pantallas no importan nada de `home/`, `nutrition/` ni `tips/`. Para salir de ellas usan callbacks, y quien coordina la navegación (Natanael) decide a dónde ir.

## Flujo

```
Abrir app
  └─ AuthGate ── ¿sesión guardada? ── sí ──► signedInBuilder (app de Natanael)
        └─ no ─► LoginScreen ─┬─ Google (solo si hay onGoogleSignIn real) ─┐
                              ├─ Correo + contraseña ──────────────────────┤──► app
                              ├─ Crear cuenta (RegisterScreen) ────────────┤
                              └─ Entrar como invitado ─────────────────────┘


Botón de cámara de Natanael → showScanActions (hoja de iOS de Natanael)
  ├─ 🥕 Catálogo ──────────► hoja de catálogo de Natanael (sin cambios)
  └─ 📷 Alacena / 🧾 Ticket ─► CaptureScanLauncher (Anne)
        └─ CaptureScreen (modo fijo, datos del Perfil ya puestos)
              ├─ foto (Cámara / Galería) + nota
              ├─ "Ajustar mi plan (opcional)" cerrado por defecto
              └─ "Analizar con IA" ─► ProgressScreen (agentes trabajando)
                    └─ "Revisar ingredientes" ─► ReviewScreen
                          ├─ corregir nombre/cantidad, quitar (con Deshacer), agregar
                          └─ "Agregar N a mi despensa"
                                └─ PantryCubit.importDetected(source: photo | receipt)
                                   cierra captura, progreso y revisión
                                   y muestra "N ingredientes agregados a tu despensa"

openMealCapture(context) (Plato, para cuando Natanael agregue la opción)
  └─ CaptureScreen(meal) ─► ProgressScreen ─► "Listo" cierra y vuelve
```

## Decisiones acordadas

| # | Decisión |
|---|---|
| Q1 | Un solo plan con auth y captura. La prioridad es captura/progreso (se ve en la demo). |
| Q2 | La primera pantalla es Login: correo y contraseña con **Entrar**, enlace a **Crear cuenta** (su propia pantalla) y **Entrar como invitado** debajo. Las cuentas son locales (viven en el dispositivo, como `AuthService` hoy). El botón de Google solo aparece si `AuthGate` recibe un `onGoogleSignIn` con OAuth real; ya no existe el selector local con cuentas de ejemplo porque dejaba entrar con cualquier correo. |
| Q3 | `AuthGate` lee la sesión guardada y salta el login si ya existe. Al hacer `logout()` vuelve solo al login. |
| Q4 | Los servicios se leen con `provider` (`context.read/watch`). |
| Q5 | Salida por callbacks: `LoginScreen(onLoggedIn)` y `CaptureScreen(onResult)`. |
| Q6 | Una sola pantalla de captura con `initialMode`. Si el modo ya se eligió en la hoja de cámara, `lockMode: true` oculta el selector. |
| Q7 | Cámara y Galería (en web, "Cámara" abre el selector de archivos). Para analizar hace falta foto **o** nota. |
| Q8 | "Ajustar mi plan" empieza cerrado: se analiza con un toque. Personas y dieta vienen del Perfil; los ingredientes excluidos van a la IA como nota oculta ("Evitar: …"). |
| Q9 | El progreso muestra los agentes con su estado real; el ritmo visual (700 ms por agente) solo retrasa el "Listo" para que se vea el trabajo. No hay cancelar porque el servicio no lo permite. |
| Q10 | Si el resultado es de demostración (`usedFallback`), se ve la etiqueta *"Resultado de ejemplo · configura la IA para un análisis real"*. En Alacena/Ticket, `ReviewScreen(isDemoResult: true)` avisa y **no deja guardar**: solo ofrece "Tomar otra foto". La despensa real nunca recibe ingredientes de ejemplo. |
| Q11 | Hay pruebas en `test/screens/auth/` y `test/screens/capture/`. |
| Q12 | La documentación es este archivo. |
| Q13 | Se usa el botón y la hoja de cámara de Natanael (`showScanActions`). Anne implementa su contrato `ScanLauncher` con `CaptureScanLauncher`; ya no existe `ScanFab`. |
| Q14 | Ticket: el servicio no tiene modo ticket, así que se analiza como alacena con una nota oculta para la IA ("Es la foto de un ticket…") y se guarda con `PantrySource.receipt`. |
| Q15 | Antes de guardar hay **revisión** (`ReviewScreen`): la despensa confía en que lo recibido ya fue revisado (contrato de Natanael). |
| Q16 | La idea tiene 4 agentes, pero el servicio hoy manda 3 pasos ("Compras y Hábitos" juntos). Cuando mort4mc los separe, Anne actualiza la lista inicial de `progress_screen.dart` a 4. |
| Q17 | Servicio de IA: si la app registra `AiOrchestratorService`, se usa ese; si no, el lanzador crea uno con la `AiConfigService` de `HomeProviders`. |
| Q18 | Plato termina en la tarjeta de resultado ("Listo" cierra). Falta que Natanael agregue la opción "Foto de tu plato" que llame a `openMealCapture(context)`. |

### Formulario de Alacena (valores por defecto)

| Campo | Control | Por defecto | Va al servicio como |
|---|---|---|---|
| Personas | botones − / + (1 a 12) | Perfil (`householdSize`) o 2 | `people` |
| Presupuesto semanal | campo numérico; si está vacío o en 0 bloquea "Analizar" | 500 (MXN) / 60000 (ARS) | `weeklyBudget` |
| Moneda | selector MXN / ARS. Si no tocaste el monto, se adapta a la moneda | MXN | `currency` |
| Objetivo | chips de una opción | Comer sano y evitar desperdicio | `goal` |
| Restricciones | chips múltiples (Vegetariano, Sin gluten, Sin lactosa) | "Vegetariano" si el Perfil es vegetariano/vegano | `restrictions` |
| Nota | texto libre (+ nota oculta del Perfil/ticket) | vacío | `notes` |

## Archivos

| Archivo | Qué hace |
|---|---|
| `auth/auth.dart` | Export único: `import 'package:alacena/screens/auth/auth.dart';` |
| `auth/auth_gate.dart` | `AuthGate(signedInBuilder: ...)`: carga, login o app. |
| `auth/login_screen.dart` | `LoginScreen({onLoggedIn, onGoogleSignIn})`: correo y contraseña, link a registro, invitado y Google solo con OAuth real. |
| `auth/google_sign_in_sheet.dart` | Solo el contrato `GoogleSignInHandler` para conectar Google real desde `AuthService`. |
| `auth/register_screen.dart` | `RegisterScreen()`: nombre, correo y contraseña. Termina con `pop(true)`. |
| `capture/capture.dart` | Export único: `import 'package:alacena/screens/capture/capture.dart';` |
| `capture/capture_scan_launcher.dart` | `CaptureScanLauncher` (contrato `ScanLauncher` de Natanael) y `openMealCapture(context)`. |
| `capture/capture_request.dart` | `CaptureRequest` (datos del formulario + `run(ai)`) y `CaptureDefaults`. |
| `capture/capture_screen.dart` | `CaptureScreen({initialMode, onResult, lockMode, initialPeople, ...})`. |
| `capture/progress_screen.dart` | `ProgressScreen({request, onResult})`: agentes, resultado y reintento. |
| `capture/review_screen.dart` | `ReviewScreen({items, onConfirm})`: corregir lo detectado antes de guardarlo. |
| `capture/preview_main.dart` | Vista previa con la app real: `flutter run -d chrome -t lib/screens/capture/preview_main.dart`. |
| `capture/widgets/ui_kit.dart` | Botón principal, inputs, tarjetas de vidrio, anillo de progreso y animaciones compartidas. |

## Lo que necesita Natanael

Anne no toca `main.dart` ni `home/`. Para conectar sus pantallas:

```dart
// lib/main.dart
import 'package:provider/provider.dart';
import 'screens/auth/auth.dart';
import 'screens/capture/capture.dart';
import 'services/services.dart';

runApp(
  ChangeNotifierProvider(
    create: (_) => AuthService(),
    child: HomeProviders(
      scanLauncher: const CaptureScanLauncher(), // antes: PendingScanLauncher
      child: MaterialApp(
        // ...
        home: AuthGate(signedInBuilder: (_) => const AppShell()),
      ),
    ),
  ),
);
```

- Cerrar sesión (desde Perfil): `context.read<AuthService>().logout();`. `AuthGate` vuelve solo al login.
- Opción de plato (opcional) en `showScanActions`: `openMealCapture(context)`.
## Diseño (Better UI)

- **Tema:** `AppColors` y `AppTheme.light`. Fondo cálido, tarjetas blancas con radio 20 y borde sutil (convención del equipo).
- **Radios concéntricos:** las tarjetas de 20 px con padding de 12 px tienen la foto y los botones internos a 8 px (radio externo = interno + padding). Los inputs y botones sueltos usan 14 px.
- **Inputs:** fondo blanco con borde `#A8A29E` visible sobre el fondo cálido. Al enfocar, el borde pasa a verde de 2 px.
- **Foto:** contorno interno de 1 px negro al 10 %, para que no se funda con la tarjeta.
- **Presionar botón:** escala 0.96 en 150 ms con ease-out. Los botones deshabilitados no escalan.
- **Tarjetas de agentes:** entran escalonadas cada 100 ms, con opacidad, blur de 4 px y 12 px hacia arriba en 300 ms con ease-out.
- **Ícono de estado:** cambia con escala 0.25 → 1, opacidad y blur 4 → 0 en 300 ms, `cubic-bezier(0.2, 0, 0, 1)`. Además siempre hay un texto de estado ("En espera", "Trabajando…", "Listo"), así que la animación nunca es la única señal.
- **Cambiar Alacena/Plato:** instantáneo (es una interacción frecuente).
- **Revisión:** cada fila con nombre y cantidad editables, etiqueta de caducidad (ámbar si vence dentro de los días de aviso del Perfil) y ✕ con "Deshacer".
- **Reducir movimiento:** si el sistema lo pide, solo queda el fundido de opacidad.
- **Íconos:** de contorno por defecto; relleno solo en "Listo".
- **Accesibilidad:** errores y estados con `liveRegion`, tooltips en botones de ícono, autofill en correo y contraseña, y botones de 48 px como mínimo.
- **Ritmo de agentes:** cada agente se ve trabajando al menos 700 ms antes de pasar a "Listo".

## Pruebas

- `test/screens/auth/auth_screens_test.dart`: sin Google real no hay botón de Google; el invitado entra; correo y contraseña inician sesión y una contraseña incorrecta muestra el error; "Crear cuenta" entra directo a la app; Google inyectado funciona, se puede cancelar y muestra sus errores; `AuthGate` muestra el login o salta a la app.
- `test/screens/capture/capture_screens_test.dart`: "Analizar" se activa solo con foto o nota; cancelar la galería no lo activa; la foto se puede quitar; el modo Plato oculta el formulario; el presupuesto vacío bloquea; el progreso llega al resultado demo y entrega `onResult`.
- `test/screens/capture/review_and_launcher_test.dart`: la revisión corrige, quita y confirma solo lo que quedó; sin ingredientes no deja confirmar; un resultado de ejemplo avisa y no deja guardar; `CaptureScanLauncher` va de la foto a la despensa con la respuesta de la IA, vuelve a la pantalla de origen y avisa; sin IA el ejemplo no llega a la despensa.

## Antes de hacer push

```bash
flutter pub get
flutter analyze
flutter test
git pull --rebase
git push
```
