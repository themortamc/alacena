# Guía visual / UI

Todos usan `AppColors` y `AppTheme.light` (`lib/theme/app_theme.dart`). **Prohibido hardcodear colores** en pantallas.

## Tokens
| Token | Valor | Uso |
|---|---|---|
| `background` | `#F7F5F0` | fondo de pantalla |
| `surface` | `#FFFFFF` | tarjetas |
| `border` | `#E6E1D6` | borde sutil de tarjetas |
| `textPrimary` / `textSecondary` | `#18181B` / `#71717A` | textos |
| `primary` | `#16A34A` | acento verde / cero desperdicio |
| `cameraAccent` | `#2563EB` | botón flotante de escaneo |
| `calories` / `protein` / `carbs` / `fat` | naranja / rojo / ámbar / azul | métricas |

## Vidrio + iOS (widgets en `lib/widgets/`)
- `GlassCard`: Gaussian blur del fondo + blanco translúcido, radio 20. En listas usa `blur: false` (el blur es caro en móvil).
- `GlassBackground`: fondo cálido con manchas de color suaves (hacen visible el blur).
- `AppleScaffold`: reemplaza al `AppBar`. Título grande que se contrae, fondo con blur, rebote, pull-to-refresh iOS.
- Navegar con `pushApple(...)` (CupertinoPageRoute: deslizar para volver + título animado).
- Hojas: `showAppleSheet` (iOS sheet). Avisos: `showToast` (no SnackBar). Diálogos: `CupertinoAlertDialog` / `CupertinoActionSheet`.
- Microinteracciones: `Pressable` (escala + háptico), `FadeSlideIn` (entrada escalonada), anillos y barras animadas.

## Reglas
- Tarjetas blancas, `borderRadius: 20`, borde `border`. Sin sombras fuertes.
- Sin fondo negro, sin ruido visual, espaciado generoso.
- Importa `package:material_ui/material_ui.dart` (no `flutter/material.dart`).
- Cada pantalla envuelta en `ResponsiveShell`.
- Textos de UI en **español**.
- Estados obligatorios en cada pantalla: **cargando**, **vacío**, **error**.

## Pantallas
- **Inicio** (prioridad: despensa):
  1. Selector semanal.
  2. Tarjeta **Despensa** (la más grande): cantidad de ingredientes, los que vencen pronto, botón *Ver despensa* y acciones *Escanear alacena / ticket / Agregar*.
  3. Campo **"¿Qué quieres cocinar?"** (texto) → abre resultado Tengo / Me falta.
  4. Resumen de salud (más compacto): anillo de calorías + 3 mini-tarjetas (Proteína, Carbos, Grasas).
  5. Lista de comidas del día con miniatura + `kcal · P · C · F`.
  6. FAB de cámara.
- **Despensa**: lista agrupada (por pasillo/categoría), chips de filtro, estado de vencimiento, edición rápida de cantidad, catálogo de chips tocables para agregar.
- **Resultado de plato**: dos secciones `Tengo ✅` y `Me falta ❌` (más `Poco ⚠️`), botón *Agregar faltantes a la lista de compras*.
- **Nutrición**: foto del plato, badge calidad (`A+ · 95%`), selector rápido de porción, desglose de macros.
- **Tips**: anillos concéntricos (ingredientes aprovechados, meta nutricional, ahorro) + lista accionable.
- **Perfil / Auth / Captura**: mismo tema; captura con progreso visual por pasos.

## Accesibilidad mínima
- Contraste suficiente de texto sobre tarjetas, áreas táctiles ≥ 48 px, `Semantics`/tooltip en botones solo-icono.
