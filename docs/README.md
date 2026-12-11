# Docs de Alacena — índice

Lee **este índice primero**. Cada doc es corto y tiene un solo tema. Si eres una IA, lee `AGENTS.md` (raíz) + los docs marcados para tu tarea.

| Doc | Qué define | Léelo cuando… |
|---|---|---|
| [product.md](product.md) | Qué hace la app, flujo principal, decisiones de producto y casos límite | empiezas cualquier tarea (**léelo primero**) |
| [ownership.md](ownership.md) | Quién es dueño de cada carpeta y qué archivos son compartidos | vas a crear o editar cualquier archivo |
| [architecture.md](architecture.md) | Estructura de `lib/`, capas, navegación, estado | vas a crear pantallas o servicios |
| [ui-guidelines.md](ui-guidelines.md) | Colores, tarjetas, pantallas (Home, Nutrición, Tips) | vas a tocar UI |
| [web-mobile.md](web-mobile.md) | Reglas para que el mismo código corra en Web y Android | usas imágenes, plataforma o paquetes |
| [models-contracts.md](models-contracts.md) | Modelos y mocks compartidos (contrato entre módulos) | pasas datos entre pantallas/servicios |
| [ai-services.md](ai-services.md) | Servicios de IA, auth y modos de ejecución | llamas a IA o auth |
| [git-workflow.md](git-workflow.md) | Ramas, checklist de push, CI/CD | vas a commitear o pushear |
| [contingencies.md](contingencies.md) | Plan B: "si pasa X → haz Y" | algo falla o se acerca la demo |

## Precedencia
1. `AGENTS.md` (raíz) manda. Si un doc lo contradice, gana `AGENTS.md`.
2. Estos docs lo desarrollan; no lo reemplazan.
3. Si algo no está definido, **pregunta en Discord** antes de inventarlo.

## Mantenimiento
- Cada doc lo mantiene el dueño del área (ver `ownership.md`). Cambios a `ownership.md`, `git-workflow.md` y `models-contracts.md` se avisan en Discord.
- Si cambias una regla, actualiza el doc en el mismo PR.
