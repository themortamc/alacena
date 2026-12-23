# Propiedad de carpetas

Regla de oro: **solo editas tus carpetas.** Es lo que evita conflictos de Git.

| Miembro | Carpetas | Responsabilidad |
|---|---|---|
| Natanael (`nathaniel_25`) | `lib/models/`, `lib/theme/`, `lib/widgets/`, `lib/screens/home/` | Modelos/mocks, estilos, widgets base, navegación, tablero |
| Anne | `lib/screens/auth/`, `lib/screens/capture/` | Login/registro, captura de foto, formulario, progreso |
| ProPlayer on Bush | `lib/screens/nutrition/`, `lib/prompts/` | Vista nutricional, recetas, prompts y reglas |
| mort4mc | `lib/services/` | Auth, config de IA, orquestador de IA |
| (Perfil) | `lib/screens/home/profile/` → **Natanael** | Metas y preferencias (acordado; avisar en Discord) |
| Starfire (`Starfire [TDP]`) | `lib/screens/tips/` | Tips/retos cero desperdicio, pruebas APK, video demo |

## Archivos compartidos (avisar en Discord antes de tocar)
- `lib/main.dart` y `pubspec.yaml` — coordinan Natanael y mort4mc
- `.github/`
- `lib/models/` — lo edita Natanael, pero todos dependen de él
- `AGENTS.md`, `docs/`

## Cómo pedir un cambio en carpeta ajena
1. Escribe en Discord: *qué* necesitas, *en qué archivo*, *por qué*.
2. El dueño lo hace, o te da el OK explícito.
3. No edites "solo una línea" sin aviso.

## Contrato con IAs de código
Al pedirle código a una IA, pásale `AGENTS.md` y dile: *"solo puedes editar `<mis carpetas>`"*. Si la IA propone tocar otra carpeta, recházalo y avisa al dueño.
