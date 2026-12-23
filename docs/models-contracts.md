# Modelos y contratos compartidos

`lib/models/` (Natanael) es el **contrato** entre pantallas. Cambiarlo rompe a otros: avisar siempre.

## Ya existen (en `lib/services/service_models.dart`, de mort4mc)
`ScanMode`, `AiMode`, `PipelineStep`, `UserSession`, `LocalModelInfo`, `DetectedIngredient`, `NutritionSummary` (kcal, proteína, carbos, grasas, `utilizationScore`, `grade`), `MealSuggestion`, `ShoppingItemSuggestion`, `AlacenaAnalysisResult`.

## Por definir en `lib/models/` (Natanael)
- `Meal` / entrada diaria: nombre, foto (`Uint8List?` o URL), `kcal`, `P`, `C`, `F`, hora.
- `DailyGoals`: metas de calorías y macros.
- Mocks: `mockMeals`, `mockGoals`, `mockWeek` para que Home/Nutrición/Tips funcionen sin IA.

## Nuevos por la despensa (propuesta, a confirmar con Natanael y mort4mc)
- `PantryItem`: `id`, `name`, `normalizedName`, `quantity`, `unit`, `expiresAt?`, `category`, `source` (`manual` | `photo` | `receipt` | `catalog`).
- `DishRequest`: texto del plato.
- `DishRequirement`: ingrediente necesario + cantidad.
- `DishAvailability`: por requerimiento → `have` | `low` | `missing`; incluye lista de faltantes.
- `ShoppingListItem`: faltante confirmado, marcado/comprado.
- Mocks: `mockPantry`, `mockDishCatalog` (platos y sus requerimientos, para funcionar sin IA).
- `ScanMode` hoy es `pantry | meal`; el ticket necesita un modo nuevo (`receipt`) → **cambio en `lib/services/`, avisar a mort4mc**.

## Reglas
- **Decisión pendiente:** reutilizar `NutritionSummary` de services o definir modelos propios en `models/` y mapear. Recomendado: `models/` define los de UI y un mapper convierte desde `AlacenaAnalysisResult`.
- Modelos inmutables (`final`), con `fromJson`/`toJson` si se persisten.
- Todo modelo tiene su mock correspondiente.
- Sin lógica de UI ni imports de Flutter widgets en modelos.
- Cambios de campos: avisar en Discord y mantener compatibilidad un ciclo.
