# Servicios de IA y Auth (`lib/services/`, mort4mc)

Importar siempre desde `package:.../services/services.dart`.

| Servicio | Rol |
|---|---|
| `AuthService` | login/registro local + modo invitado (`continueAsGuest`), `restoreSession`, `logout` |
| `AiConfigService` | configuración: modo de IA, claves/URLs de Gemini, Groq, Ollama |
| `AiOrchestratorService` | corre el pipeline de análisis; expone `isProcessing`, `steps`, `lastResult`, `lastError`, progreso de descarga del modelo local |

## Orden de motores
1. **Local (Cactus)** — solo móvil; requiere descargar modelo.
2. **Nube**: Gemini / Groq / Ollama según configuración.
3. **Fallback demo** — resultado simulado si todo lo anterior falla.

El resultado indica `engineUsed` y `usedFallback`; la UI debe mostrar un aviso discreto cuando `usedFallback == true` ("resultado de demostración").

## Reglas
- Las pantallas **no** llaman APIs directamente: solo vía servicios.
- **Nunca** commitear API keys. Se ingresan en la app (guardadas en `shared_preferences`) o por `--dart-define`.
- Prompts viven en `lib/prompts/` (ProPlayer on Bush); el orquestador los consume.
- La UI refleja `steps` como progreso visual (sin chat).
- Último resultado se restaura con `restoreLastResult()`.
- La IA local no existe en Web: `isLocalAiSupported` decide qué ofrecer.

## Casos de uso de IA en la despensa
| Caso | Entrada | Salida esperada |
|---|---|---|
| Foto de alacena | imagen | lista de `DetectedIngredient` (revisable por el usuario) |
| Foto de ticket | imagen | lista de productos con cantidad; **pendiente**: modo `receipt` en `ScanMode` y su prompt |
| Plato por texto | nombre del plato | requerimientos del plato (JSON) → la app los cruza con la despensa **localmente** |

`AiDishRecipeSource` (lib/screens/home/data/) pide los ingredientes del plato a la IA según `AiConfigService` (no modifica `lib/services/`), cachea en memoria y si falla usa `LocalDishCatalog`. El prompt vive temporalmente en `DishPrompt`; **ProPlayer on Bush** puede moverlo a `lib/prompts/`.

El cruce "tengo / me falta" lo hace la app (determinista, offline); la IA solo aporta los requerimientos del plato. Sin IA, se usa `mockDishCatalog`.
