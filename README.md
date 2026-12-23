# Morfómetro

App para seguir una definición (o cualquier meta de calorías) **sin pesar comida**: sacás una foto del plato y la app lleva la cuenta del día y de la semana contra tu meta.

**Probala:** [alacena.lautaby12.workers.dev](https://alacena.lautaby12.workers.dev) · **APK Android:** [última versión](https://github.com/themortamc/alacena/releases/download/ultima/alacena.apk)

<p>
  <img src="docs/capturas/diario.png" width="200" alt="Diario: anillos de calorías, proteína y agua">
  <img src="docs/capturas/semana.png" width="200" alt="Resumen de la semana con barras por día">
</p>

## De dónde salió

Morfómetro empezó como **Alacena** en la **Deskathon 2026** (10 al 12 de diciembre), una hackathon de 48 horas que hicimos en un equipo de cinco. La idea original era sacarle una foto a la heladera y armar el menú de la semana con lo que había. **Salimos 7.º.**

Después de la hackathon la seguí por mi cuenta para usarla en mi propia definición. Saqué lo que no usaba y le agregué lo que me faltaba:

- **Saqué** todo lo que no usaba para definir: el login, lo de cuidado ambiental (retos de cero desperdicio, kg salvados), la despensa (foto de la alacena, ticket y vencimientos), la lista de compras, "¿qué cocino?", el mapa de restaurantes, la sección Nutrición (buscador de alimentos, beneficios y calculadora), las preferencias de dieta y los datos de ejemplo.
- **Agregué** el Diario como pantalla principal (con borrado), el peso día por día, el gasto real, el agua según el peso, fotos con Gemini, "¿cuánto comiste del plato?", el resumen semanal y el modo oscuro AMOLED.

## Qué hace

- **Diario:** es la única pantalla. Tiene los anillos del día (calorías, proteína y agua), carbos y grasas, la lista de comidas (se borran deslizando), el peso y el agua del día, y la semana: kcal por día contra la meta, promedio y días en déficit. Se registra todo con el botón de cámara.
- **Un toque y foto:** el botón abre la cámara y la IA detecta sola si es un plato o un envoltorio. Sumás una descripción ("2 milanesas al horno, 1 cda de aceite") y, si falta un dato que cambia mucho el total, te hace una sola pregunta que se contesta con un toque. Recuerda lo que corregís para la próxima.
- **Paquetes:** lee la tabla nutricional y los sellos. Si la tabla no se ve, la busca en Open Food Facts por código de barras o por marca.
- **Metas a tu medida:** la primera vez te pide peso, altura, edad, sexo, cómo es tu día sin entrenar, y calcula calorías (20 % menos que tu gasto), macros y agua. Se cambia desde Perfil, donde calorías y macros siempre cierran entre sí.
- **Widgets de Android:** Hoy (anillos, lo que te queda, foto, agua y caminata), Planta de chorus (la hora, lo que te queda y una flor por cada día en meta), Calorías (un anillo), Semana, Peso, y Agua y caminata, más cuatro del tamaño de un ícono (Foto, Agua, Caminata y Entreno). Suman sin abrir la app; se agregan desde Perfil → Widgets.
- **Repetir:** las comidas que ya anotaste aparecen en el Diario y se anotan de nuevo con un toque.
- **Entreno:** un toque repite tu última sesión (fuerza y cardio, en minutos) y suma a la meta de ese día; si faltás, no se anota nada.
- **Caminata:** se anota cada día como el agua, en minutos o pasos, y se suma a la meta de ese día.
- **Peso y gasto real:** anotás el peso en el día que corresponda (se puede corregir días pasados). Te pesás 2 o 3 veces por semana y, con dos semanas de datos, la app compara lo que registraste con la tendencia de tu peso. Así saca cuánto gastás de verdad y, en Perfil, te sugiere la meta. Si las fotos subestiman siempre un poco, el gasto calculado baja igual y la meta lo compensa (el mismo principio que usa MacroFactor).
- **La IA estima, la app calcula:** el modelo da los gramos y los valores por 100 g de cada alimento y las sumas las hace la app. Medido contra platos pesados con balanza (Nutrition5k, muestra chica de 7 y 8 platos), el error medio de calorías bajó de 48 % a 21 % frente al prompt anterior. Usa los Gemini con uso gratis y pasa al siguiente si uno está saturado.
- **Agua:** la meta es de 35 ml por kg de tu último peso; trae recordatorios opcionales en el celular.

## Stack

- **Flutter** (Android + web con el mismo código), `flutter_bloc` + `provider`, persistencia local con `shared_preferences`: sin cuenta ni servidor propio.
- **IA de visión** intercambiable: Gemini, Groq, Ollama o un modelo local en el celular (Cactus), con respuestas en JSON y validación.
- **CI:** cada push a `compacta` compila el APK (GitHub Releases) y publica la web en Cloudflare.

## Correrla

```bash
flutter pub get
flutter run -d chrome      # o un celular Android conectado
flutter analyze && flutter test
```

Para el análisis de fotos hace falta una clave de Gemini o de Groq, que se carga en **Perfil** (el botón redondo arriba a la derecha del Diario). Sin clave, la app muestra un resultado de ejemplo y no lo guarda en el diario.
