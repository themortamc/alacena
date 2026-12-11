# Alacena (Deskathon 2026)

App Flutter para planificar comidas, aprovechar lo que ya hay en la alacena/heladera, cuidar la nutrición y evitar el desperdicio de alimentos.

## Estructura de carpetas (para no pisarnos en Git)

Cada integrante trabaja solo en sus carpetas dentro de `lib/`. Antes de pedirle código a tu IA, pásale `AGENTS.md`.

- `lib/models/` — **Natanael**: Modelos de datos compartidos y mocks.
- `lib/theme/` — **Natanael**: Colores, tipografía y tema visual.
- `lib/widgets/` — **Natanael**: Componentes reutilizables.
- `lib/screens/home/` — **Natanael**: Tablero principal, menú semanal y lista de compras.
- `lib/screens/auth/` — **Anne**: Login y registro.
- `lib/screens/capture/` — **Anne**: Cámara/carga de foto de alacena o plato y pantalla de progreso.
- `lib/screens/nutrition/` — **ProPlayer on Bush**: Detalle nutricional, calorías, macros y recetas.
- `lib/prompts/` — **ProPlayer on Bush**: Prompts y reglas de nutrición.
- `lib/screens/tips/` — **Starfire**: Retos y tips de cero desperdicio.
- `lib/services/` — **mort4mc**: Conexión con IA local/nube y autenticación.

## Comandos rápidos

```bash
# Correr en navegador para probar rápido
flutter run -d chrome

# Verificar que no haya errores antes de pushear
flutter analyze
flutter test
```

## APK de prueba
Cada push a `main` compila automáticamente el APK en GitHub Actions y lo publica en:
https://github.com/themortamc/alacena/releases/download/ultima/alacena.apk



subiendo una modificación presente