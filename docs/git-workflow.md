# Git y CI

## Ramas
- Trabaja en tu rama (`feat/<nombre>`), ej. `feat/nathaniel`.
- `main` dispara CI de **APK** y **Web**: no pushear código roto.

## Commits
Convención: `tipo(área): descripción` — `feat(home): ...`, `fix(web): ...`, `docs: ...`. En español, corto.

## Antes de `git push` (obligatorio)
1. `flutter analyze` → sin errores.
2. `flutter test` → todo pasando.
3. `git pull --rebase` (a `main`).
4. Verifica `git status`: solo archivos de **tus** carpetas.

## CI (`.github/`)
- `apk.yml`: build APK release (Java 21) y publica en el release `ultima`.
- `web.yml`: build web release y deploy con wrangler v4 (Cloudflare).
- Un cambio en `.github/` se avisa en Discord.

## Conflictos
- Si hay conflicto en archivo ajeno: **no resuelvas por tu cuenta**; avisa al dueño.
- Nunca `git push --force` sobre `main`.

## No commitear
Claves de API, `.env`, builds (`build/`), archivos de IDE personales.
