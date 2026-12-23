# Cómo subir este avance (Mascota Brote)

Este zip contiene SOLO los archivos nuevos o modificados, con sus rutas del repo.

1. Descomprime sobre la raíz de tu repo `alacena` (acepta sobrescribir).
2. Desde la raíz del repo:

   git checkout -b feat/mascota-brote
   git add lib/screens/tips test REVISION_P1_P5.md
   git commit -m "feat(tips): mascota Brote (P1-P7) con estado, UI y pruebas"
   git push -u origin feat/mascota-brote

3. Valida en tu equipo: `flutter analyze` y `flutter test test/tips`.

Nota: pet_store.dart conserva la constante pública `kPetStorageKey`
porque pet_controller_test.dart la usa.
