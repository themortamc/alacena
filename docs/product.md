# Producto: qué es Alacena

## Problema
Una persona ocupada, en la calle y con mala memoria, no recuerda qué tiene en casa para cocinar ni qué le falta comprar.

## Propuesta
Una app en el celular que guarda el **inventario de la despensa** y responde: *"para este plato, ¿qué sí tengo y qué me falta?"*. La nutrición y el cero desperdicio acompañan, pero el centro es la despensa.

## Flujo principal
1. **Cargar despensa** (de tres formas, combinables):
   - Foto de la alacena → la IA detecta ingredientes.
   - Foto del ticket de compra → la IA extrae los productos.
   - Catálogo con chips tocables → marca lo que tiene.
2. **Consultar un plato**: escribe el nombre en un campo de texto (ej. "tallarines verdes").
3. **Resultado accionable**: lista "Tengo" ✅ y "Me falta" ❌ para ese plato, con acción *Agregar faltantes a la lista de compras*.
4. **Seguimiento**: resumen nutricional del día y tips de cero desperdicio (ingredientes por vencer).

## Decisiones tomadas
| Tema | Decisión |
|---|---|
| Inicio | Resumen estilo apps de salud (anillo de calorías + macros) **y** un apartado de despensa, con **más peso a la despensa** |
| Cómo se pide un plato | Campo de texto libre (no solo recetas sugeridas) |
| Cómo se carga el inventario | Foto de alacena + foto de ticket + catálogo de chips |
| Datos | Inventario guardado **en el dispositivo** (`shared_preferences`), funciona sin internet |
| Estilo | Cero chat: formularios, cámara, progreso visual, tarjetas accionables |
| Plataforma (módulo de Natanael) | **Solo móvil** (Android/iOS). No se hacen ajustes para web ni escritorio. ⚠️ Choca con "Web + Móvil" de `AGENTS.md`: coordinar en Discord |
| Lógica de negocio | `flutter_bloc` (Cubits) |
| Datos de ejemplo | Sí, para la demo. Interruptor en Perfil (quita solo los insumos de ejemplo) y en compilación: `--dart-define=ALACENA_DEMO=false` |
| Ingredientes de un plato | Primero la IA configurada (Gemini/Groq/Ollama vía `CloudAiClient`); si no hay IA o falla → catálogo local |
| Revisión de lo escaneado | La hace **Anne** en su pantalla de captura, antes de enviar a la despensa |
| Perfil | Lo hace **Natanael** (`lib/screens/home/profile/`): metas diarias, cocino para N personas, dieta, ingredientes evitados, aviso de vencimiento, datos de ejemplo |
| Look & feel | Vidrio esmerilado (Gaussian blur) + navegación estilo iOS (título grande que se contrae, deslizar para volver, hojas iOS). Sin `AppBar` genérico |

## Glosario
- **Despensa / Inventario**: lista de ingredientes que el usuario tiene (nombre, cantidad, vencimiento opcional).
- **Plato**: lo que el usuario quiere preparar (texto).
- **Requerimientos del plato**: ingredientes que necesita ese plato (los da la IA, o un catálogo mock sin conexión).
- **Faltantes**: requerimientos que no están en la despensa.
- **Lista de compras**: faltantes confirmados por el usuario.

## Casos límite (ver también `contingencies.md`)
- Plato que la IA no reconoce → mostrar "No encontré ese plato", sugerir platos parecidos del catálogo mock.
- Mismo ingrediente con nombres distintos ("palta"/"aguacate") → normalizar nombre (minúsculas, sin tildes) y mantener un mapa de sinónimos.
- Cantidades insuficientes (tengo 1 huevo, necesito 3) → marcar "Poco" en vez de "Tengo".
- Despensa vacía → estado vacío con acciones: *Escanear alacena*, *Escanear ticket*, *Elegir del catálogo*.
- Ingredientes duplicados al escanear dos veces → fusionar y sumar cantidad, sin crear filas repetidas.
- Detección errónea de la IA → el usuario debe poder **revisar y editar** antes de guardar.

## Fuera de alcance (por ahora)
Chat con IA, cuentas en la nube, sincronización entre dispositivos, compras en línea.
