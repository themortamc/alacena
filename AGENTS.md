# Reglas del proyecto (AGENTS.md)

Este proyecto usa **Flutter** (`lib/`). Todo el equipo programa asistido por IA, así que **respeta estrictamente la propiedad de carpetas** para evitar conflictos en Git.

## Regla de oro
- **Trabaja únicamente dentro de tus carpetas asignadas.** No edites ni sobrescribas archivos fuera de tu módulo.
- **No modifiques** `lib/main.dart`, `pubspec.yaml`, `.github/` ni `lib/models/` sin avisar primero en Discord (esos archivos compartidos los coordinan Natanael y mort4mc).
- **Cero chat:** La app funciona con formularios/cámara rápidos, progreso visual y tarjetas de resultados accionables.

## Carpeta por persona
| Miembro | Carpetas propias | Responsabilidad |
|---|---|---|
| **Natanael (`nathaniel_25`)** | `lib/models/`, `lib/theme/`, `lib/widgets/`, `lib/screens/home/` | Modelos/mocks compartidos, estilos (Mobbin), widgets base, navegación y tablero principal. |
| **Anne** | `lib/screens/auth/`, `lib/screens/capture/` | Login/registro, captura de foto (alacena/plato), formulario inicial y pantalla de progreso. |
| **ProPlayer on Bush** | `lib/screens/nutrition/`, `lib/prompts/` | Vista y lógica nutricional (calorías, macros, recetas), prompts y reglas del producto. |
| **mort4mc** | `lib/services/` | Servicios de IA (local/nube), autenticación backend y deploy/CI. |
| **Starfire (`Starfire [TDP]`)** | `lib/screens/tips/` | Pantalla de tips/retos cero desperdicio, pruebas en APK y video demo. |

## Antes de hacer `git push`
1. Corre `flutter analyze` (sin errores).
2. Corre `flutter test` (todos pasando).
3. Haz `git pull --rebase` antes de pushear a `main`.
