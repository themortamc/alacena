# Web + Móvil (mismo código)

## Prohibido
- `import 'dart:io'` en pantallas o servicios compartidos (rompe Flutter Web).
- `File`, `Platform.isAndroid`, etc.

## Usa en su lugar
- Imágenes: `XFile` / `Uint8List` (`image_picker`). Mostrar con `Image.memory`.
- Distinguir plataforma: `kIsWeb` de `package:flutter/foundation.dart`.
- Código solo-móvil (ej. Cactus local) detrás de import condicional, como ya hace `lib/services/local_ai/`.

## Paquetes permitidos
`http`, `image_picker`, `shared_preferences`, `url_launcher`, `provider` (+ `cactus`, `path_provider` ya en pubspec, solo vía servicios). **Nuevos paquetes**: avisar en Discord (se toca `pubspec.yaml`).

## Layout
- `ResponsiveShell` en cada pantalla (ancho máx. 520 en pantallas grandes).
- Probar siempre en dos tamaños: móvil (~390 px) y navegador ancho.

## Verificación rápida
```bash
flutter run -d chrome    # web
flutter analyze && flutter test
```
Grep de control: `grep -rn "dart:io" lib/` debe dar vacío fuera de ramas condicionales de servicios.
