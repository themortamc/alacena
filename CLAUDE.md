# Morfómetro (ex Alacena)

El nombre visible es Morfómetro; no cambiar el applicationId `dev.deskathon.alacena`, el paquete Dart `alacena` ni las claves `alacena_*`: se perderían los datos instalados.

App Flutter (Android + web) para seguir calorías y macros sin balanza: una sola pantalla (Diario) + cámara + Perfil. Nació en la Deskathon 2026; hoy la mantiene una sola persona.

## Verificar antes de commitear
```bash
export PATH=$HOME/development/flutter/bin:$PATH
flutter analyze   # sin issues
flutter test      # todos en verde
```
Se trabaja en la rama `compacta` (push directo); `main` quedó con la versión de la hackathon y no publica nada. En cada push a `compacta`, CI compila el APK (release "ultima") y publica la web en Cloudflare (`alacena.lautaby12.workers.dev`).

Después de cada commit/push, instalar en el Moto sin que lo pida: `tool/instalar_celu.sh` (reemplaza la versión anterior y conserva los datos; respaldos en `~/.local/share/alacena-respaldos`). No instalar el APK de CI: tiene otra firma.

## IA de las fotos
- `lib/services/meal_estimate.dart`: la IA da gramos y valores por 100 g, la app suma. Detecta sola plato o paquete; paquete sin tabla a la vista → Open Food Facts.
- Solo modelos con uso gratis de Gemini (`AiOrchestratorService.geminiModels`); la búsqueda de Google es paga, no usarla.
- Antes de tocar el prompt, medir contra platos pesados (Nutrition5k). Decirle "ante la duda, elige el mayor" inflaba las calorías un 44 %.

## Datos del usuario
`tool/traer_datos.sh` trae comidas, pesos, agua y metas del Moto y los resume por día. Quedan fuera del repo (es público): no commitear nunca datos personales.

## Convenciones
- Importar `package:material_ui/material_ui.dart` / `cupertino_ui`, no `flutter/material.dart`.
- Nada de `dart:io` en pantallas ni servicios (rompe la web).
- Colores solo de `AppColors` (claro / oscuro AMOLED); el tema por defecto es oscuro.
- Textos de UI en tuteo neutro ("Registra", "tienes").
- Estado con cubits en `lib/screens/home/cubit/`; persistencia local con `shared_preferences`.

## Revisión visual
`flutter build web --release`, servir `build/web` y capturar a 390×844 con Playwright (`~/node_modules/playwright`, Chrome en `/usr/bin/google-chrome-stable`). Flutter dibuja en un canvas: navegar con clics por coordenadas.
