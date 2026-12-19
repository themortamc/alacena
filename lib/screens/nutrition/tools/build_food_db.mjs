// Genera la base de datos de alimentos individuales para el módulo de nutrición.
//
// Fuente: USDA FoodData Central — SR Legacy (2018-04).
//   https://fdc.nal.usda.gov/download-datasets.html
//
// Uso:
//   node lib/screens/nutrition/tools/build_food_db.mjs <carpeta_csv_sr_legacy>
//
// El resultado se escribe en lib/screens/nutrition/data/food_database.dart
// como texto plano delimitado por "|" para que el tamaño del código sea bajo
// y el parseo sea perezoso en tiempo de ejecución.

import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const here = path.dirname(path.resolve(process.argv[1] ?? '.'));
const root = path.resolve(here, '../../../..');
const sourceDir = process.argv[2] ?? process.env.USDA_SR_DIR;

if (!sourceDir || !fs.existsSync(path.join(sourceDir, 'food.csv'))) {
  console.error('Falta la carpeta del dataset SR Legacy. Usa: node build_food_db.mjs <carpeta_csv>');
  process.exit(1);
}

const translator = await import(
  pathToFileURL(path.join(here, 'food_name_es.mjs')).href
);
const { translateFoodName, isBrandLike } = translator;

// --- Categorías ------------------------------------------------------------

// Solo alimentos individuales. Quedan fuera panadería, snacks, dulces,
// embutidos, comidas preparadas, bebés, alcohol y similares.
const CATEGORIES = new Map([
  ['Vegetables and Vegetable Products', 'vegetable'],
  ['Fruits and Fruit Juices', 'fruit'],
  ['Poultry Products', 'poultry'],
  ['Beef Products', 'beef'],
  ['Pork Products', 'pork'],
  ['Lamb, Veal, and Game Products', 'lamb'],
  ['Finfish and Shellfish Products', 'fish'],
  ['Legumes and Legume Products', 'legume'],
  ['Cereal Grains and Pasta', 'grain'],
  ['Dairy and Egg Products', 'dairy'],
  ['Nut and Seed Products', 'nut'],
  ['Fats and Oils', 'fat'],
  ['Beverages', 'drink'],
  ['Spices and Herbs', 'spice'],
]);

// Bebidas alcohólicas: no forman parte de la alimentación que evalúa el módulo.
const ALCOHOL_HEAD = /^(alcoholic beverage|alcoholic beverages|beer|wine|whiskey|whisky|vodka|rum|gin|liqueur|cocktail|sake|brandy|distilled)\b/i;

// Platos compuestos o postres que viven dentro de categorías de alimentos
// individuales (por ejemplo, helados en lácteos).
const COMPOSITE_HEAD = /^(ice cream|light ice cream|fat free ice cream|ice cream sandwich|frozen yogurts?|frozen novelties|milk shakes?|eggnog|pudding|puddings|custard|milk dessert|milk dessert bar|protein supplement|meal replacement|chili with beans|onion rings|potato puffs|potato wedges|sandwich spread|yokan|candied fruit|fruit butters|jams and preserves|pie|pie crust|cake|cookies|crackers|waffles?|pancakes?|muffins?|bagels?|tortillas?|bread|rolls|luncheon|veggie burgers|soyburgers|vegetarian meatloaf|meatless|cheese sauce|cream topping|gefilte ?fish|fish sticks|fish portions|surimi|salad dressing|fruit salad)\b/i;

// Platos compuestos reconocibles por una frase dentro de la descripción.
const COMPOSITE_ANY = /canned in tomato sauce|with added solution|in bbq sauce|in teriyaki sauce|\bgefilte ?fish\b|\bfish sticks\b|\bfish portions\b|\bsurimi\b|\btuna salad\b|\bchicken salad\b|\begg salad\b|\bham salad\b|\bseafood salad\b|\bmeatless\b|\bnuggets?\b|\bpatt(?:y|ies)\b|\bshakes?\b/i;

// --- Nutrientes ------------------------------------------------------------

const NUTRIENTS = {
  kcal: ['1008', '2047', '2048'],
  protein: ['1003'],
  fat: ['1004'],
  carbs: ['1005'],
  fiber: ['1079'],
  sugar: ['2000', '1063'],
  sodium: ['1093'],
  calcium: ['1087'],
  iron: ['1089'],
  magnesium: ['1090'],
  phosphorus: ['1091'],
  potassium: ['1092'],
  zinc: ['1095'],
  copper: ['1098'],
  manganese: ['1101'],
  selenium: ['1103'],
  vitaminA: ['1106', '1104'],
  vitaminC: ['1162'],
  thiamin: ['1165'],
  riboflavin: ['1166'],
  niacin: ['1167'],
  vitaminB6: ['1175'],
  folate: ['1177'],
  vitaminB12: ['1178'],
  choline: ['1180'],
  vitaminD: ['1114'],
  vitaminE: ['1109'],
  vitaminK: ['1185'],
  omega3: ['1404', '1278', '1272', '1280'],
  transFat: ['1257'],
};

// El orden define el orden de campos en la línea del archivo Dart.
const FIELD_ORDER = [
  'kcal', 'protein', 'fat', 'carbs', 'fiber', 'sugar',
  'sodium', 'calcium', 'iron', 'magnesium', 'phosphorus', 'potassium',
  'zinc', 'copper', 'manganese', 'selenium',
  'vitaminA', 'vitaminC', 'thiamin', 'riboflavin', 'niacin', 'vitaminB6',
  'folate', 'vitaminB12', 'choline', 'vitaminD', 'vitaminE', 'vitaminK',
  'omega3', 'transFat',
];

// Micronutrientes que cuentan para elegir la mejor entrada al deduplicar.
const MICRO_FIELDS = FIELD_ORDER.filter((f) => !['kcal', 'protein', 'fat', 'carbs'].includes(f));

// --- CSV -------------------------------------------------------------------

function parseCsv(text) {
  const rows = [];
  let row = [];
  let cell = '';
  let quoted = false;
  for (let i = 0; i < text.length; i += 1) {
    const c = text[i];
    if (quoted) {
      if (c === '"' && text[i + 1] === '"') {
        cell += '"';
        i += 1;
      } else if (c === '"') {
        quoted = false;
      } else {
        cell += c;
      }
    } else if (c === '"') {
      quoted = true;
    } else if (c === ',') {
      row.push(cell);
      cell = '';
    } else if (c === '\n') {
      row.push(cell);
      rows.push(row);
      row = [];
      cell = '';
    } else if (c !== '\r') {
      cell += c;
    }
  }
  if (cell || row.length) {
    row.push(cell);
    rows.push(row);
  }
  return rows;
}

function readTable(file) {
  const rows = parseCsv(fs.readFileSync(path.join(sourceDir, file), 'utf8'));
  const header = rows[0];
  const index = Object.fromEntries(header.map((h, i) => [h, i]));
  return { rows: rows.slice(1), index };
}

// --- Formato numérico ------------------------------------------------------

function round(value, digits) {
  const factor = 10 ** digits;
  return Math.round(value * factor) / factor;
}

// Mantiene 3-4 cifras significativas para que el archivo no crezca de más.
function formatNumber(value) {
  if (value == null || Number.isNaN(value) || value === 0) {
    if (value === 0) return '0';
    return '';
  }
  const abs = Math.abs(value);
  if (abs >= 100) return String(round(value, 0));
  if (abs >= 10) return String(round(value, 1));
  if (abs >= 1) return String(round(value, 2));
  return String(round(value, 3));
}

function sanitizeName(value) {
  return String(value ?? '')
    .replace(/\|/g, '/')
    .replace(/\s+/g, ' ')
    .trim();
}

// --- Preparación -----------------------------------------------------------

const categoryTable = readTable('food_category.csv');
const categoryNameById = new Map(
  categoryTable.rows.map((r) => [r[0], r[categoryTable.index.description]]),
);

const foodTable = readTable('food.csv');
const fdc = foodTable.index;

const nutrientTable = readTable('food_nutrient.csv');
const ni = nutrientTable.index;

const nutrientIndexByNutrientId = new Map();
for (const [name, ids] of Object.entries(NUTRIENTS)) {
  for (const id of ids) {
    if (!nutrientIndexByNutrientId.has(id)) {
      nutrientIndexByNutrientId.set(id, { field: name, order: ids.indexOf(id) });
    }
  }
}

// fdc_id -> { field -> { value, order } }
const nutrientsByFood = new Map();
for (const r of nutrientTable.rows) {
  const fdcId = r[ni.fdc_id];
  const nutrientId = r[ni.nutrient_id];
  const info = nutrientIndexByNutrientId.get(nutrientId);
  if (!info) continue;
  const amount = Number(r[ni.amount]);
  if (!Number.isFinite(amount) || amount < 0) continue;
  let entry = nutrientsByFood.get(fdcId);
  if (!entry) {
    entry = {};
    nutrientsByFood.set(fdcId, entry);
  }
  const current = entry[info.field];
  if (!current || info.order < current.order) {
    entry[info.field] = { value: amount, order: info.order };
  }
}

const foods = [];
const skipped = { category: 0, alcohol: 0, composite: 0, brand: 0, name: 0 };

for (const row of foodTable.rows) {
  const categoryName = categoryNameById.get(row[fdc.food_category_id]);
  const category = CATEGORIES.get(categoryName);
  if (!category) {
    skipped.category += 1;
    continue;
  }

  const description = String(row[fdc.description] ?? '').trim();
  if (!description) {
    skipped.name += 1;
    continue;
  }
  if (ALCOHOL_HEAD.test(description)) {
    skipped.alcohol += 1;
    continue;
  }
  if (COMPOSITE_HEAD.test(description) || COMPOSITE_ANY.test(description)) {
    skipped.composite += 1;
    continue;
  }
  if (isBrandLike(description)) {
    skipped.brand += 1;
    continue;
  }

  const nutrientEntry = nutrientsByFood.get(row[fdc.fdc_id]) ?? {};
  const amountOf = (field) => {
    const item = nutrientEntry[field];
    return item ? item.value : null;
  };

  const kcal = amountOf('kcal');
  const protein = amountOf('protein');
  const fat = amountOf('fat');
  const carbs = amountOf('carbs');
  if (kcal == null || protein == null || fat == null || carbs == null) {
    skipped.name += 1;
    continue;
  }

  const nameEs = sanitizeName(translateFoodName(description, categoryName));
  if (!nameEs) {
    // El nombre quedó vacío: se marca para revisión.
    skipped.name += 1;
    continue;
  }

  const counts = {};
  let micro = 0;
  for (const field of MICRO_FIELDS) {
    const value = amountOf(field);
    counts[field] = value;
    if (value != null) micro += 1;
  }

  foods.push({
    fdcId: row[fdc.fdc_id],
    category,
    nameEs,
    nameEn: sanitizeName(description),
    kcal,
    protein,
    fat,
    carbs,
    counts,
    micro,
  });
}

// --- Deduplicación por nombre en español -----------------------------------

const bestByName = new Map();
let duplicates = 0;
for (const food of foods) {
  const key = food.nameEs.toLowerCase();
  const current = bestByName.get(key);
  if (!current) {
    bestByName.set(key, food);
    continue;
  }
  duplicates += 1;
  if (food.micro > current.micro) bestByName.set(key, food);
}

const unique = [...bestByName.values()].sort((a, b) =>
  a.nameEs.localeCompare(b.nameEs, 'es', { sensitivity: 'base' }),
);

// --- Salida Dart -----------------------------------------------------------

const lines = unique.map((food) => {
  // Las macros ya van arriba: acá solo micronutrientes (antes se duplicaban
  // y corrían todas las columnas cuatro lugares).
  const values = MICRO_FIELDS.map((field) => formatNumber(food.counts[field]));
  return [
    food.fdcId,
    food.category,
    sanitizeName(food.nameEs),
    sanitizeName(food.nameEn),
    formatNumber(food.kcal),
    formatNumber(food.protein),
    formatNumber(food.fat),
    formatNumber(food.carbs),
    ...values,
  ].join('|');
});

const output = `// GENERADO AUTOMÁTICAMENTE — no editar a mano.
//
// Fuente: USDA FoodData Central, SR Legacy (2018-04).
// Generador: lib/screens/nutrition/tools/build_food_db.mjs
//
// Formato de cada línea, separado por "|":
//   fdcId | categoría | nombre español | nombre inglés | kcal | proteína |
//   grasa | carbohidratos | fibra | azúcar | sodio | calcio | hierro |
//   magnesio | fósforo | potasio | zinc | cobre | manganeso | selenio |
//   vitamina A | vitamina C | tiamina | riboflavina | niacina | vitamina B6 |
//   folato | vitamina B12 | colina | vitamina D | vitamina E | vitamina K |
//   omega-3 | grasa trans
//
// Valores por 100 g de alimento. Cadena vacía = dato no disponible.
// Unidades: kcal, g (macros y omega-3), mg (minerales y vitaminas hidrosolubles),
// µg (selenio, vitamina A, folato, vitamina B12, vitamina D y K).

const String foodDatabaseRaw = r'''
${lines.join('\n')}
''';
`;

const outDir = path.join(root, 'lib/screens/nutrition/data');
fs.mkdirSync(outDir, { recursive: true });
fs.writeFileSync(path.join(outDir, 'food_database.dart'), output, 'utf8');

// --- Reporte ---------------------------------------------------------------

const byCategory = {};
for (const food of unique) byCategory[food.category] = (byCategory[food.category] ?? 0) + 1;
const bytes = Buffer.byteLength(output, 'utf8');

console.log('Alimentos incluidos:', unique.length);
console.log('Duplicados descartados:', duplicates);
console.log('Omitidos:', skipped);
console.log('Categorías:', byCategory);
console.log('Archivo:', path.relative(root, path.join(outDir, 'food_database.dart')), `${(bytes / 1024).toFixed(0)} KB`);

const reportDir = process.env.USDA_REPORT_DIR;
if (reportDir) {
  fs.writeFileSync(
    path.join(reportDir, 'food_report.txt'),
    unique.map((f) => `${f.nameEs}\t${f.category}\t${f.nameEn}`).join('\n'),
    'utf8',
  );
}
