# Alacena

App para seguir una definición (o cualquier meta de calorías) **sin pesar comida**: sacás una foto del plato o lo medís con la mano, y la app lleva la cuenta del día y de la semana contra tu meta.

**Probala:** [alacena.lautaby12.workers.dev](https://alacena.lautaby12.workers.dev) · **APK Android:** [última versión](https://github.com/themortamc/alacena/releases/download/ultima/alacena.apk)

<p>
  <img src="docs/capturas/diario.png" width="200" alt="Diario: anillos de calorías, proteína y agua">
  <img src="docs/capturas/semana.png" width="200" alt="Resumen de la semana con barras por día">
  <img src="docs/capturas/porcion.png" width="200" alt="Porción medida con la palma de la mano">
</p>

## De dónde salió

Alacena empezó en la **Deskathon 2026** (10 al 12 de diciembre), una hackathon de 48 horas que hicimos en un equipo de cinco. La idea original era sacarle una foto a la heladera y armar el menú de la semana con lo que había. **Salimos 7.º.**

Después de la hackathon la seguí por mi cuenta para usarla en mi propia definición. Saqué lo que no usaba y le agregué lo que me faltaba:

- **Saqué** todo lo que no usaba para definir: el login, lo de cuidado ambiental (retos de cero desperdicio, kg salvados), la despensa (foto de la alacena, ticket y vencimientos), la lista de compras, "¿qué cocino?", el mapa de restaurantes, las preferencias de dieta y los datos de ejemplo.
- **Agregué** el Diario como pantalla principal (con borrado), el gasto real con pesadas, el agua según el peso, Gemini Pro para las fotos, porciones medidas con la mano, "¿cuánto comiste del plato?", metas desde la calculadora, el resumen semanal y el modo oscuro AMOLED.
- **Arreglé** la base de alimentos: todos los micronutrientes estaban corridos cuatro columnas (el pollo mostraba 73 g de omega-3), y "Huevo" era en realidad un sustituto sin grasa.

## Qué hace

- **Diario:** es la pantalla principal. Tiene los anillos del día (calorías, proteína y agua), carbos y grasas, la lista de comidas (se borran deslizando) y la semana: kcal por día contra la meta, promedio y días en déficit.
- **Foto del plato:** la IA identifica los alimentos, estima porciones y devuelve calorías, macros y micronutrientes. Podés sumarle una descripción ("con 2 cucharadas de aceite") para que recalcule, y elegir cuánto comiste (½, ¾, todo o 1½).
- **Foto del paquete:** lee la tabla nutricional y los sellos de advertencia, y multiplica por las porciones que comiste.
- **Sin balanza:** en la ficha de cada alimento elegís palma, puño, pulgar, cucharada, taza o unidad (huevo, banana…), de medio en medio. Si es un cereal crudo, te avisa que lo midas cocido.
- **Gasto real:** te pesás 2 o 3 veces por semana y, con dos semanas de datos, la app compara lo que registraste con la tendencia de tu peso. Así saca cuánto gastás de verdad y te sugiere la meta. Si las fotos subestiman siempre un poco, el gasto calculado baja igual y la meta lo compensa (el mismo principio que usa MacroFactor).
- **Fotos con Gemini Pro:** la app usa el Gemini Pro más nuevo que tenga tu clave y, si falla, pasa a Flash. El prompt pide referencias de tamaño (plato, palma, puño), contar el aceite aunque no se vea y no achicar las porciones grandes.
- **Agua:** la meta es de 35 ml por kg de tu último peso; trae recordatorios opcionales en el celular.
- **Calculadora:** Mifflin-St Jeor + actividad + objetivo (−20 % para perder grasa). Con "Usar como mis metas" pasás el resultado al Diario.
- **Base de 2.916 alimentos** de USDA FoodData Central, con macros, micronutrientes y beneficios explicados.

## Stack

- **Flutter** (Android + web con el mismo código), `flutter_bloc` + `provider`, persistencia local con `shared_preferences`: sin cuenta ni servidor propio.
- **IA de visión** intercambiable: Gemini, Groq, Ollama o un modelo local en el celular (Cactus), con respuestas en JSON y validación.
- **Datos:** USDA FoodData Central (SR Legacy), procesados con `lib/screens/nutrition/tools/build_food_db.mjs`.
- **CI:** cada push a `main` compila el APK (GitHub Releases) y publica la web en Cloudflare.

## Correrla

```bash
flutter pub get
flutter run -d chrome      # o un celular Android conectado
flutter analyze && flutter test
```

Para el análisis de fotos hace falta una clave de Gemini o de Groq, que se carga en **Perfil** (el botón redondo arriba a la derecha del Diario). Sin clave, la app muestra un resultado de ejemplo y no lo guarda en el diario.
