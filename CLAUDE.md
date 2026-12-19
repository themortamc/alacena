# Alacena

App Flutter (Android + web) para seguir calorías y macros sin balanza: una sola pantalla (Diario) + cámara + Perfil. Nació en la Deskathon 2026; hoy la mantiene una sola persona.

## Verificar antes de commitear
```bash
export PATH=$HOME/development/flutter/bin:$PATH
flutter analyze   # sin issues
flutter test      # todos en verde
```
Push directo a `main`: CI compila el APK (release "ultima") y publica la web en Cloudflare (`alacena.lautaby12.workers.dev`).

## Convenciones
- Importar `package:material_ui/material_ui.dart` / `cupertino_ui`, no `flutter/material.dart`.
- Nada de `dart:io` en pantallas ni servicios (rompe la web).
- Colores solo de `AppColors` (claro / oscuro AMOLED); el tema por defecto es oscuro.
- Textos de UI en tuteo neutro ("Registra", "tienes").
- Estado con cubits en `lib/screens/home/cubit/`; persistencia local con `shared_preferences`.

## Revisión visual
`flutter build web --release`, servir `build/web` y capturar a 390×844 con Playwright (`~/node_modules/playwright`, Chrome en `/usr/bin/google-chrome-stable`). Flutter dibuja en un canvas: navegar con clics por coordenadas.
