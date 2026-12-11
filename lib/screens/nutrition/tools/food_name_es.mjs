// Traductor determinista de descripciones USDA al español.
//
// No usa servicios externos. Compone el nombre según la categoría del alimento:
// carnes, pescados, lácteos, granos, legumbres, frutos secos, verduras, etc.
// Los descriptores que no se reconocen se descartan para no mezclar idiomas.
// El nombre original en inglés se conserva aparte y se usa para buscar.

const MEAT_HEADS = {
  beef: { animal: 'res', article: 'de', gender: 'f' },
  pork: { animal: 'cerdo', article: 'de', gender: 'm' },
  lamb: { animal: 'cordero', article: 'de', gender: 'm' },
  veal: { animal: 'ternera', article: 'de', gender: 'f' },
  chicken: { animal: 'pollo', article: 'de', gender: 'm' },
  turkey: { animal: 'pavo', article: 'de', gender: 'm' },
  duck: { animal: 'pato', article: 'de', gender: 'm' },
  goose: { animal: 'ganso', article: 'de', gender: 'm' },
  quail: { animal: 'codorniz', article: 'de', gender: 'f' },
  pheasant: { animal: 'faisán', article: 'de', gender: 'm' },
  ostrich: { animal: 'avestruz', article: 'de', gender: 'm' },
  emu: { animal: 'emú', article: 'de', gender: 'm' },
  squab: { animal: 'pichón', article: 'de', gender: 'm' },
  dove: { animal: 'paloma', article: 'de', gender: 'f' },
  'guinea hen': { animal: 'gallina de Guinea', article: 'de', gender: 'f' },
  bison: { animal: 'bisonte', article: 'de', gender: 'm' },
  rabbit: { animal: 'conejo', article: 'de', gender: 'm' },
  deer: { animal: 'venado', article: 'de', gender: 'm' },
  horse: { animal: 'caballo', article: 'de', gender: 'm' },
  elk: { animal: 'alce', article: 'de', gender: 'm' },
  goat: { animal: 'cabra', article: 'de', gender: 'f' },
  'game meat': { animal: 'caza', article: 'de', gender: 'f' },
  'frog legs': { animal: 'rana', article: 'de', gender: 'f' },
  turtle: { animal: 'tortuga', article: 'de', gender: 'f' },
  boar: { animal: 'jabalí', article: 'de', gender: 'm' },
  'wild boar': { animal: 'jabalí', article: 'de', gender: 'm' },
  antelope: { animal: 'antílope', article: 'de', gender: 'm' },
  bear: { animal: 'oso', article: 'de', gender: 'm' },
  caribou: { animal: 'caribú', article: 'de', gender: 'm' },
  moose: { animal: 'alce', article: 'de', gender: 'm' },
  bacon: { animal: 'cerdo', article: 'de', gender: 'm' },
  ham: { animal: 'cerdo', article: 'de', gender: 'm' },
  'pork loin': { animal: 'cerdo', article: 'de', gender: 'm' },
  'chicken breast tenders': { animal: 'pollo', article: 'de', gender: 'm' },
  'chicken patty': { animal: 'pollo', article: 'de', gender: 'm' },
  'turkey from whole': { animal: 'pavo', article: 'de', gender: 'm' },
  'pate de foie gras': { animal: 'ganso', article: 'de', gender: 'm' },
};

// Cortes y partes. g = género gramatical del nombre en español.
const CUTS = {
  breast: { es: 'Pechuga', g: 'f' },
  'breast tenders': { es: 'Tiras de pechuga', g: 'f' },
  thigh: { es: 'Muslo', g: 'm' },
  wing: { es: 'Ala', g: 'f' },
  drumstick: { es: 'Pierna', g: 'f' },
  leg: { es: 'Pierna', g: 'f' },
  'whole leg': { es: 'Pierna entera', g: 'f' },
  whole: { es: 'Entero', g: 'm' },
  tenderloin: { es: 'Solomillo', g: 'm' },
  loin: { es: 'Lomo', g: 'm' },
  'loin chop': { es: 'Chuleta de lomo', g: 'f' },
  'center loin': { es: 'Lomo central', g: 'm' },
  'center loin chop': { es: 'Chuleta de lomo central', g: 'f' },
  chop: { es: 'Chuleta', g: 'f' },
  chops: { es: 'Chuletas', g: 'f' },
  'rib chop': { es: 'Chuleta de costilla', g: 'f' },
  rib: { es: 'Costilla', g: 'f' },
  ribs: { es: 'Costillas', g: 'f' },
  'short ribs': { es: 'Costillas cortas', g: 'f' },
  'back ribs': { es: 'Costillas de espalda', g: 'f' },
  'country-style ribs': { es: 'Costillas estilo campo', g: 'f' },
  brisket: { es: 'Pecho', g: 'm' },
  'brisket point end': { es: 'Punta de pecho', g: 'f' },
  flank: { es: 'Falda', g: 'f' },
  skirt: { es: 'Entraña', g: 'f' },
  'inside skirt': { es: 'Entraña interna', g: 'f' },
  'outside skirt': { es: 'Entraña externa', g: 'f' },
  plate: { es: 'Falda', g: 'f' },
  'plate steak': { es: 'Bistec de falda', g: 'm' },
  round: { es: 'Cuarto trasero', g: 'm' },
  'top round': { es: 'Cuarto trasero superior', g: 'm' },
  'bottom round': { es: 'Cuarto trasero inferior', g: 'm' },
  'eye of round': { es: 'Ojo de cuarto trasero', g: 'm' },
  backfat: { es: 'Tocino de lomo', g: 'm' },
  belly: { es: 'Panceta', g: 'f' },
  'pork belly': { es: 'Panceta', g: 'f' },
  'eye of round roast': { es: 'Asado de ojo de cuarto trasero', g: 'm' },
  'eye of round steak': { es: 'Bistec de ojo de cuarto trasero', g: 'm' },
  sirloin: { es: 'Solomillo', g: 'm' },
  'top sirloin': { es: 'Solomillo superior', g: 'm' },
  'bottom sirloin': { es: 'Solomillo inferior', g: 'm' },
  'sirloin half': { es: 'Mitad de solomillo', g: 'f' },
  chuck: { es: 'Aguja', g: 'f' },
  'chuck eye': { es: 'Ojo de aguja', g: 'm' },
  'chuck eye roast': { es: 'Asado de ojo de aguja', g: 'm' },
  'chuck eye steak': { es: 'Bistec de ojo de aguja', g: 'm' },
  blade: { es: 'Paleta', g: 'f' },
  'top blade': { es: 'Paleta superior', g: 'f' },
  'under blade': { es: 'Paleta inferior', g: 'f' },
  shoulder: { es: 'Paleta', g: 'f' },
  'shoulder clod': { es: 'Paleta', g: 'f' },
  'arm picnic': { es: 'Paleta', g: 'f' },
  arm: { es: 'Paleta', g: 'f' },
  shank: { es: 'Jarrete', g: 'm' },
  foreshank: { es: 'Jarrete delantero', g: 'm' },
  'hind-shank': { es: 'Jarrete trasero', g: 'm' },
  'short loin': { es: 'Lomo corto', g: 'm' },
  'top loin': { es: 'Lomo superior', g: 'm' },
  'top loin steak': { es: 'Bistec de lomo superior', g: 'm' },
  'top loin roast': { es: 'Asado de lomo superior', g: 'm' },
  'tenderloin steak': { es: 'Bistec de solomillo', g: 'm' },
  'tenderloin roast': { es: 'Asado de solomillo', g: 'm' },
  'rib eye': { es: 'Ojo de costilla', g: 'm' },
  'rib eye steak': { es: 'Bistec de ojo de costilla', g: 'm' },
  'rib eye roast': { es: 'Asado de ojo de costilla', g: 'm' },
  'ribeye cap steak': { es: 'Bistec de capa de ojo de costilla', g: 'm' },
  'ribeye filet': { es: 'Filete de ojo de costilla', g: 'm' },
  'porterhouse steak': { es: 'Bistec porterhouse', g: 'm' },
  't-bone steak': { es: 'Bistec T-bone', g: 'm' },
  steak: { es: 'Bistec', g: 'm' },
  roast: { es: 'Asado', g: 'm' },
  'pot roast': { es: 'Asado de olla', g: 'm' },
  'breakfast strips': { es: 'Tiras de res', g: 'f' },
  back: { es: 'Espalda', g: 'f' },
  hock: { es: 'Codillo', g: 'm' },
  hocks: { es: 'Codillo', g: 'm' },
  'pickled pork hocks': { es: 'Codillos encurtidos', g: 'm' },
  jowl: { es: 'Papada', g: 'f' },
  'pork jowl': { es: 'Papada de cerdo', g: 'f' },
  foot: { es: 'Pata', g: 'f' },
  ears: { es: 'Orejas', g: 'f' },
  snout: { es: 'Hocico', g: 'm' },
  tail: { es: 'Cola', g: 'f' },
  tender: { es: 'Tierno', g: 'm' },
  'petite tender': { es: 'Tierno pequeño', g: 'm' },
  drumette: { es: 'Muslito de ala', g: 'm' },
  wingette: { es: 'Alita', g: 'f' },
  'ground': { es: 'Molida', g: 'f' },
  patty: { es: 'Hamburguesa', g: 'f' },
  patties: { es: 'Hamburguesas', g: 'f' },
  'chicken patty': { es: 'Hamburguesa de pollo', g: 'f' },
  liver: { es: 'Hígado', g: 'm' },
  heart: { es: 'Corazón', g: 'm' },
  kidney: { es: 'Riñón', g: 'm' },
  kidneys: { es: 'Riñones', g: 'm' },
  tongue: { es: 'Lengua', g: 'f' },
  tripe: { es: 'Callos', g: 'm' },
  feet: { es: 'Patas', g: 'f' },
  head: { es: 'Cabeza', g: 'f' },
  neck: { es: 'Cuello', g: 'm' },
  giblets: { es: 'Menudencias', g: 'f' },
  gizzard: { es: 'Molleja', g: 'f' },
  brain: { es: 'Cerebro', g: 'm' },
  lungs: { es: 'Pulmones', g: 'm' },
  spleen: { es: 'Bazo', g: 'm' },
  pancreas: { es: 'Páncreas', g: 'm' },
  thymus: { es: 'Timo', g: 'm' },
  sweetbread: { es: 'Mollejas', g: 'f' },
  'meat only': { es: '', g: '' },
  'meat and skin': { es: '', g: '' },
  'skin only': { es: 'Piel', g: 'f' },
  skin: { es: 'Piel', g: 'f' },
  'separable fat': { es: '', g: '' },
  'separable lean only': { es: '', g: '' },
  'separable lean and fat': { es: '', g: '' },
  'variety meats and by-products': { es: 'Vísceras', g: 'f' },
  'retail parts': { es: '', g: '' },
  'retail cuts': { es: '', g: '' },
  'composite of trimmed retail cuts': { es: '', g: '' },
  'composite of cuts': { es: '', g: '' },
  'beef composite': { es: '', g: '' },
  'meat extender': { es: '', g: '' },
  'mechanically deboned': { es: 'Deshuesada mecánicamente', g: 'f' },
  'bacon bits': { es: 'Trocitos de tocino', g: 'm' },
  frankfurter: { es: 'Salchicha Frankfurt', g: 'f' },
  sausage: { es: 'Salchicha', g: 'f' },
  meatballs: { es: 'Albóndigas', g: 'f' },
  'luncheon slices': { es: 'Fiambres', g: 'm' },
  'turkey sticks': { es: 'Palitos de pavo', g: 'm' },
  bacon: { es: 'Tocino', g: 'm' },
  'canadian bacon': { es: 'Tocino canadiense', g: 'm' },
  ham: { es: 'Jamón', g: 'm' },
  'pate de foie gras': { es: 'Paté de foie gras', g: 'm' },
};

// Estados de preparación, en masculino singular; se ajustan al sustantivo.
const STATES = {
  raw: 'crudo',
  uncooked: 'crudo',
  cooked: 'cocido',
  boiled: 'hervido',
  roasted: 'asado',
  'slow roasted': 'asado lentamente',
  'fast roasted': 'asado rápidamente',
  broiled: 'a la parrilla',
  grilled: 'a la parrilla',
  'pan-broiled': 'a la plancha',
  'pan-broil': 'a la plancha',
  'pan-fried': 'frito en sartén',
  'pan-browned': 'dorado en sartén',
  fried: 'frito',
  'stir-fried': 'salteado',
  'deep-fried': 'frito en aceite',
  'french fried': 'frito',
  baked: 'horneado',
  'oven-heated': 'calentado al horno',
  steamed: 'al vapor',
  braised: 'estofado',
  stewed: 'guisado',
  stewing: 'para guiso',
  simmered: 'cocido a fuego lento',
  microwaved: 'cocinado en microondas',
  smoked: 'ahumado',
  cured: 'curado',
  pickled: 'encurtido',
  dried: 'seco',
  dehydrated: 'deshidratado',
  'freeze-dried': 'liofilizado',
  canned: 'en lata',
  frozen: 'congelado',
  chilled: 'refrigerado',
  fresh: 'fresco',
  unprepared: '',
  prepared: 'preparado',
  brewed: 'preparado',
  'ready-to-eat': 'listo para comer',
  'ready-to-drink': 'listo para beber',
  'heat and serve': 'listo para calentar',
  'cooked in skin': 'cocido con piel',
};

const QUALIFIERS = {
  'without salt': 'sin sal',
  'no salt added': 'sin sal añadida',
  'without salt added': 'sin sal añadida',
  'salt not added in processing': 'sin sal añadida',
  'with salt': 'con sal',
  'salt added in processing': 'con sal añadida',
  'with salt added': 'con sal añadida',
  salted: 'salado',
  unsalted: 'sin sal',
  'low sodium': 'bajo en sodio',
  'reduced sodium': 'reducido en sodio',
  boneless: 'sin hueso',
  'bone-in': 'con hueso',
  skinless: 'sin piel',
  'with skin': 'con piel',
  'without skin': 'sin piel',
  'includes skin': 'con piel',
  'skin removed': 'sin piel',
  'fat-free': 'sin grasa',
  nonfat: 'sin grasa',
  'low fat': 'bajo en grasa',
  lowfat: 'bajo en grasa',
  'reduced fat': 'reducido en grasa',
  'low calorie': 'bajo en calorías',
  'reduced calorie': 'reducido en calorías',
  'low-calorie': 'bajo en calorías',
  'sugar-free': 'sin azúcar',
  'no sugar added': 'sin azúcar añadida',
  'without added sugar': 'sin azúcar añadida',
  'with added sugar': 'con azúcar añadida',
  unsweetened: 'sin azúcar',
  sweetened: 'endulzado',
  'extra lean': 'extra magro',
  'grass-fed': 'de pasto',
  'free range': 'de corral',
  organic: 'orgánico',
  'whole-grain': 'integral',
  'whole grain': 'integral',
  enriched: 'enriquecido',
  unenriched: 'sin enriquecer',
  fortified: 'fortificado',
  instant: 'instantáneo',
  'quick-cooking': 'de cocción rápida',
  'self-rising': 'con levadura química',
  'stone-ground': 'molido en piedra',
  degermed: 'sin germen',
  bleached: 'blanqueado',
  unbleached: 'sin blanquear',
  'all-purpose': 'todo uso',
  'long-grain': 'de grano largo',
  'medium-grain': 'de grano medio',
  'short-grain': 'de grano corto',
  'extra long-grain': 'de grano extra largo',
  parboiled: 'parbolizado',
  regular: '',
  'all varieties': '',
  'all types': '',
  'all classes': '',
  'all styles': '',
  'mixed species': '',
  'all commercial varieties': '',
  'year round average': '',
  commercial: '',
  industrial: '',
  domesticated: '',
  wild: 'silvestre',
  farmed: 'de cultivo',
  imported: 'importado',
  'new zealand': 'de Nueva Zelanda',
  australian: 'australiano',
  atlantic: 'atlántico',
  pacific: 'pacífico',
  european: 'europeo',
  japanese: 'japonés',
  mexican: 'mexicano',
  spanish: 'español',
  american: 'americano',
  chinese: 'chino',
  italian: 'italiano',
  french: 'francés',
  greek: 'griego',
  'with added vitamin a and vitamin d': 'con vitaminas A y D',
  'with added vitamin d': 'con vitamina D',
  'with added vitamin a': 'con vitamina A',
  'with added calcium': 'con calcio añadido',
  'vitamins a and d': 'con vitaminas A y D',
  'fortified with vitamin d': 'fortificado con vitamina D',
  'fortified with vitamin c': 'fortificado con vitamina C',
  'with added ascorbic acid': 'con vitamina C añadida',
  'without added ascorbic acid': '',
  'with added nutrients': 'con nutrientes añadidos',
  'exposed to ultraviolet light': 'expuesto a luz ultravioleta',
  pasteurized: 'pasteurizado',
  unpasteurized: 'sin pasteurizar',
  homogenized: 'homogeneizado',
  cultured: 'cultivado',
  fermented: 'fermentado',
  sprouted: 'germinado',
  toasted: 'tostado',
  hulled: 'descascarillada',
  whipped: 'batida',
  'dry roasted': 'tostado en seco',
  'oil roasted': 'tostado en aceite',
  'oil-roasted': 'tostado en aceite',
  sulfured: 'sulfurado',
  unsulfured: 'sin sulfurar',
  hydrogenated: 'hidrogenado',
  'partially hydrogenated': 'parcialmente hidrogenado',
  interesterified: 'interesterificado',
  'mechanically separated': 'separado mecánicamente',
  'from concentrate': 'de concentrado',
  'not from concentrate': 'no de concentrado',
  'frozen concentrate': 'concentrado congelado',
  reconstituted: 'reconstituido',
  'diluted with 3 volume water': 'diluido en agua',
  'prepared with water': 'preparado con agua',
  'prepared with tap water': 'preparado con agua del grifo',
  'prepared with whole milk': 'preparado con leche entera',
  'home-prepared': 'casero',
  'home recipe': 'receta casera',
  'prepared-from-recipe': 'preparado en casa',
  'commercially prepared': '',
  'as purchased': 'tal como se compra',
  'as packaged': 'tal como se envasa',
  drained: 'escurrido',
  'drained solids': 'sólidos escurridos',
  'drained solids with bone': 'sólidos escurridos con hueso',
  'solids and liquids': 'sólidos y líquidos',
  'rinsed in tap water': 'enjuagado con agua',
  liquid: 'líquido',
  fluid: 'líquido',
  powder: 'en polvo',
  powdered: 'en polvo',
  concentrate: 'concentrado',
  dry: 'seco',
  undiluted: 'sin diluir',
  condensed: 'condensado',
  evaporated: 'evaporado',
  distilled: 'destilado',
  decaffeinated: 'descafeinado',
  'contains caffeine': 'con cafeína',
  'without caffeine': 'sin cafeína',
  carbonated: 'carbonatado',
  'non-carbonated': 'sin gas',
  bottled: 'embotellado',
  tap: 'del grifo',
  generic: '',
  table: 'de mesa',
  batter: 'con rebozado',
  breaded: 'empanizado',
  'breaded and fried': 'empanizado y frito',
  'par fried': 'prefrito',
  glazed: 'glaséado',
  ripe: 'maduro',
  'mature seeds': '',
  'immature seeds': 'tiernos',
  mature: 'maduro',
  flesh: '',
  'flesh and skin': 'pulpa y piel',
  pods: 'vainas',
  'edible-podded': 'con vaina comestible',
  'kernels on cob': 'granos en mazorca',
  'kernels cut off cob': 'granos desgranados',
  'whole kernel': 'granos enteros',
  'cream style': 'crema de maíz',
  'leafy tips': 'puntas de hoja',
  young: 'joven',
  baby: 'pequeño',
  large: 'grande',
  medium: 'mediano',
  small: 'pequeño',
  'extra large': 'extra grande',
  colossal: 'colosal',
  jumbo: 'jumbo',
  fancy: 'selecto',
  sliced: 'en rodajas',
  shredded: 'rallado',
  chopped: 'picado',
  diced: 'en cubos',
  minced: 'picado finamente',
  mashed: 'machacado',
  pureed: 'en puré',
  crushed: 'triturado',
  ground: 'molido',
  whole: 'entero',
  split: 'partido',
  peeled: 'pelado',
  unpeeled: 'con piel',
  pitted: 'sin hueso',
  seeded: 'sin semillas',
  stemmed: 'sin tallo',
  trimmed: 'recortado',
  cut: 'cortado',
  cubed: 'en cubos',
  crumbled: 'desmenuzado',
  granules: 'en gránulos',
  flakes: 'en copos',
  chips: 'en trozos',
  sticks: 'en palitos',
  wedges: 'en gajos',
  rings: 'en anillos',
  halves: 'en mitades',
  pieces: 'en trozos',
  nuggets: 'en trocitos',
  fillets: 'filetes',
  steaks: 'bistecs',
  roasts: 'asados',
  'red wine': 'de vino tinto',
  'white wine': 'de vino blanco',
  cider: 'de manzana',
  balsamic: 'balsámico',
  malt: 'de malta',
  'no alcohol': 'sin alcohol',
  imitation: 'artificial',
  'fruit flavored': 'saborizada',
  'with peanuts': 'con cacahuetes',
  'with pork': 'con cerdo',
  'with pork and sweet sauce': 'con cerdo y salsa dulce',
  'in syrup': 'en almíbar',
  'heavy syrup pack': 'en almíbar espeso',
  'light syrup pack': 'en almíbar ligero',
  'extra heavy syrup pack': 'en almíbar extra espeso',
  'water pack': 'en agua',
  'juice pack': 'en jugo',
};

const DROP = new Set([
  '', 'all grades', 'choice', 'select', 'prime', 'commercial', 'regular',
  'not further specified', 'ns as to type', 'ns as to species', 'unknown',
  'usda', 'commodity', "includes foods for usda's food distribution program",
  "includes foods for usda's food distribution program.",
  'survey', 'retail', 'pack', 'package', 'content', 'brand', 'variety',
  'year round average', 'all commercial varieties', 'all varieties',
  'all types', 'all classes', 'all styles', 'composite', 'composite of cuts',
  'composite of trimmed retail cuts', 'mixed species', 'domesticated',
  'industrial', 'regular pack', 'vacuum pack', 'stick/tub/bottle',
  'store made', 'prepared from recipe', 'home recipe', 'home-prepared',
  'restaurant', 'fast food', 'ready-to-eat', 'ready-to-drink',
]);

const HEAD_ES = {
  // Frutas
  apples: 'Manzana', apple: 'Manzana', applesauce: 'Puré de manzana',
  apricots: 'Albaricoque', avocados: 'Aguacate', bananas: 'Plátano',
  blackberries: 'Mora', blueberries: 'Arándano', boysenberries: 'Boysenberry',
  breadfruit: 'Fruta del pan', carambola: 'Carambola', cherries: 'Cereza',
  'maraschino cherries': 'Cereza al marrasquino', cranberries: 'Arándano rojo',
  currants: 'Grosella', dates: 'Dátil', durian: 'Durian', elderberries: 'Saúco',
  feijoa: 'Feijoa', figs: 'Higo', fruit: 'Fruta', 'fruit cocktail': 'Cóctel de frutas',
  'fruit salad': 'Ensalada de frutas', gooseberries: 'Grosella espinosa',
  grapes: 'Uva', grape: 'Uva', guavas: 'Guayaba', jackfruit: 'Jackfruit', jujube: 'Azufaifa',
  kiwifruit: 'Kiwi', kumquats: 'Kumquat', lemons: 'Limón', limes: 'Lima',
  litchis: 'Lichi', longans: 'Longan', loquats: 'Níspero', mangos: 'Mango',
  mango: 'Mango', melons: 'Melón', mulberries: 'Mora', nectarines: 'Nectarina',
  oranges: 'Naranja', papayas: 'Papaya', papaya: 'Papaya', passionfruit: 'Maracuyá',
  'passion-fruit': 'Maracuyá', peaches: 'Durazno', pear: 'Pera', pears: 'Pera',
  persimmons: 'Caqui', pineapple: 'Piña', plums: 'Ciruela', pomegranates: 'Granada',
  pricklypears: 'Tuna', 'prickly pears': 'Tuna', prunes: 'Ciruela pasa',
  pummelo: 'Pomelo', quinces: 'Membrillo', raisins: 'Pasas', rambutan: 'Rambután',
  raspberries: 'Frambuesa', rhubarb: 'Ruibarbo', sapodilla: 'Níspero',
  sapote: 'Zapote', soursop: 'Guanábana', strawberries: 'Fresa',
  tamarinds: 'Tamarindo', tangerines: 'Mandarina', watermelon: 'Sandía',
  abiyuch: 'Abiyuch', acerola: 'Acerola', carissa: 'Carissa', cherimoya: 'Chirimoya',
  'custard-apple': 'Anona', 'rose-apples': 'Manzana rosa', 'sugar-apples': 'Anón',
  'java-plum': 'Ciruela de Java', mangosteen: 'Mangostán', nance: 'Nance',
  'horned melon (kiwano)': 'Kiwano', 'naranjilla (lulo) pulp': 'Lulo',
  'goji berries': 'Bayas de goji', groundcherries: 'Uchuva', roselle: 'Roselle',
  pitanga: 'Pitanga', oheloberries: 'Oheloberry', crabapples: 'Manzana silvestre',
  // Verduras
  artichokes: 'Alcachofa', arugula: 'Rúcula', asparagus: 'Espárrago',
  'balsam-pear (bitter gourd)': 'Melón amargo', bamboo: 'Bambú',
  'bamboo shoots': 'Brotes de bambú', beets: 'Remolacha', 'beet greens': 'Hojas de remolacha',
  borage: 'Borraja', broccoli: 'Brócoli', 'broccoli raab': 'Brócoli raab',
  'brussels sprouts': 'Coles de Bruselas', burdock: 'Bardana', cabbage: 'Repollo',
  cardoon: 'Cardo', carrots: 'Zanahoria', celeriac: 'Apio nabo', celery: 'Apio',
  celtuce: 'Lechuga china', chard: 'Acelga', chayote: 'Chayote', chicory: 'Achicoria',
  'chicory greens': 'Achicoria verde', 'chicory roots': 'Raíz de achicoria',
  chives: 'Cebollino', collards: 'Berza', corn: 'Maíz', cress: 'Berro',
  cucumber: 'Pepino', dandelion: 'Diente de león', 'dandelion greens': 'Diente de león',
  dock: 'Acedera', eggplant: 'Berenjena', endive: 'Endibia', epazote: 'Epazote',
  escarole: 'Escarola', fennel: 'Hinojo', 'fiddlehead ferns': 'Helecho fiddlehead',
  garlic: 'Ajo', 'ginger root': 'Jengibre', gourd: 'Calabaza', 'grape leaves': 'Hojas de parra',
  'hearts of palm': 'Palmitos', horseradish: 'Rábano picante', jicama: 'Jícama',
  'jerusalem-artichokes': 'Alcachofa de Jerusalén', jute: 'Yute', kale: 'Kale',
  kohlrabi: 'Colirrábano', leeks: 'Puerro', lettuce: 'Lechuga', 'lotus root': 'Raíz de loto',
  mushrooms: 'Champiñón', mushroom: 'Champiñón', mustard: 'Mostaza',
  'mustard greens': 'Hojas de mostaza', 'mustard spinach': 'Espinaca de mostaza',
  nopales: 'Nopales', okra: 'Okra', onions: 'Cebolla', parsnips: 'Chirivía',
  parsley: 'Perejil', 'peas and carrots': 'Guisantes y zanahorias',
  'peas and onions': 'Guisantes y cebollas', peppers: 'Pimiento', pimento: 'Pimiento',
  pokeberry: 'Phytolacca', potatoes: 'Papa', 'potato puffs': 'Bocaditos de papa',
  'potato wedges': 'Gajos de papa', 'pumpkin flowers': 'Flores de calabaza',
  pumpkin: 'Calabaza', purslane: 'Verdolaga', radicchio: 'Radicchio',
  radishes: 'Rábano', radish: 'Rábano', rutabagas: 'Nabo sueco', salsify: 'Salsifí',
  'sesbania flower': 'Flor de sesbania', shallots: 'Chalota', squash: 'Calabaza',
  succotash: 'Succotash', 'sweet potato': 'Camote', 'sweet potatoes': 'Camote',
  'sweet potato leaves': 'Hojas de camote', taro: 'Taro', 'taro leaves': 'Hojas de taro',
  'taro shoots': 'Brotes de taro', tomatillos: 'Tomatillo', tomatoes: 'Tomate',
  'tomato products': 'Productos de tomate', 'tree fern': 'Helecho arborescente',
  turnips: 'Nabo', 'turnip greens': 'Hojas de nabo',
  'turnip greens and turnips': 'Hojas y raíz de nabo',
  vegetables: 'Verduras', 'vegetable juice': 'Jugo de verduras',
  'vegetable juice cocktail': 'Cóctel de jugo de verduras',
  waterchestnuts: 'Castaña de agua', watercress: 'Berro',
  'water convolvulus': 'Espinaca de agua', waxgourd: 'Calabaza de cera',
  yam: 'Ñame', 'mountain yam': 'Ñame de montaña', 'yautia (tannier)': 'Yautía',
  'yardlong bean': 'Frijol de metro', 'yardlong beans': 'Frijol de metro',
  'winged bean': 'Frijol alado', 'winged bean leaves': 'Hojas de frijol alado',
  'winged bean tuber': 'Tubérculo de frijol alado', 'yambean (jicama)': 'Jícama',
  'new zealand spinach': 'Espinaca de Nueva Zelanda',
  'malabar spinach': 'Espinaca de Malabar', fungi: 'Hongos',
  "jew's ear": 'Oreja de Judas', wasabi: 'Wasabi', seaweed: 'Alga marina',
  spirulina: 'Espirulina', nori: 'Nori', butterbur: 'Petasita',
  cornsalad: 'Canónigo', chrysanthemum: 'Crisantemo',
  'chrysanthemum leaves': 'Hojas de crisantemo', 'drumstick leaves': 'Hojas de moringa',
  'drumstick pods': 'Vainas de moringa', lambsquarters: 'Quenopodio',
  arrowhead: 'Sagitaria', eppaw: 'Eppaw', cassava: 'Yuca', cocoa: 'Cacao',
  spinach: 'Espinaca',
  // Granos y panadería
  barley: 'Cebada', 'barley flour': 'Harina de cebada',
  'barley malt flour': 'Harina de malta de cebada', bread: 'Pan',
  buckwheat: 'Trigo sarraceno', 'buckwheat groats': 'Trigo sarraceno',
  'buckwheat flour': 'Harina de trigo sarraceno', bulgur: 'Bulgur',
  'corn bran': 'Salvado de maíz', cornmeal: 'Harina de maíz',
  'corn flour': 'Harina de maíz', 'corn grain': 'Maíz en grano',
  cornstarch: 'Maicena', couscous: 'Cuscús', flour: 'Harina',
  hominy: 'Maíz nixtamalizado', macaroni: 'Macarrones', millet: 'Mijo',
  'millet flour': 'Harina de mijo', noodles: 'Fideos', oats: 'Avena',
  'oat bran': 'Salvado de avena', 'oat flour': 'Harina de avena',
  pasta: 'Pasta', 'potato flour': 'Harina de papa', quinoa: 'Quinoa',
  rice: 'Arroz', 'rice bran': 'Salvado de arroz', 'rice flour': 'Harina de arroz',
  'rice noodles': 'Fideos de arroz', rye: 'Centeno', 'rye flour': 'Harina de centeno',
  'rye grain': 'Centeno en grano', semolina: 'Sémola', sorghum: 'Sorgo',
  'sorghum flour': 'Harina de sorgo', 'sorghum grain': 'Sorgo en grano',
  spaghetti: 'Espagueti', spelt: 'Espelta', tapioca: 'Tapioca', teff: 'Teff',
  triticale: 'Triticale', 'triticale flour': 'Harina de triticale',
  vermicelli: 'Fideos finos', wheat: 'Trigo', 'wheat bran': 'Salvado de trigo',
  'wheat germ': 'Germen de trigo', 'wheat flour': 'Harina de trigo',
  'wheat flours': 'Harinas de trigo', 'wild rice': 'Arroz salvaje',
  'vital wheat gluten': 'Gluten de trigo', cornmeal: 'Harina de maíz',
  // Legumbres
  beans: 'Frijoles', peas: 'Guisantes', lentils: 'Lentejas',
  chickpeas: 'Garbanzos', 'chickpeas (garbanzo beans)': 'Garbanzos',
  soybeans: 'Soja', soybean: 'Soja', cowpeas: 'Frijoles de vaca',
  'cowpeas (blackeyes)': 'Frijoles de ojo negro', 'lima beans': 'Habas',
  'mung beans': 'Frijoles mungo', 'mungo beans': 'Frijoles mungo',
  broadbeans: 'Habas', 'broadbeans (fava beans)': 'Habas',
  pigeonpeas: 'Guandú', 'pigeon peas (red gram)': 'Guandú',
  lupins: 'Altramuces', mothbeans: 'Frijoles polilla', tofu: 'Tofu',
  tempeh: 'Tempeh', natto: 'Natto', miso: 'Miso',
  'refried beans': 'Frijoles refritos', hummus: 'Hummus', falafel: 'Falafel',
  'soy flour': 'Harina de soja', 'soy meal': 'Harina de soja',
  'soy protein concentrate': 'Concentrado de proteína de soja',
  'soy protein isolate': 'Aislado de proteína de soja', okara: 'Okara',
  'peanut flour': 'Harina de cacahuete',
  'peanut butter': 'Mantequilla de cacahuete',
  'peanut spread': 'Crema de cacahuete',
  'peanut butter with omega-3': 'Mantequilla de cacahuete con omega-3',
  'sesame butter': 'Tahini', tahini: 'Tahini',
  // Lácteos y huevos
  cheese: 'Queso', 'cheese food': 'Queso procesado',
  'cheese spread': 'Queso para untar', 'cheese product': 'Producto de queso',
  'cheese substitute': 'Sustituto de queso', 'imitation cheese': 'Queso imitación',
  'parmesan cheese topping': 'Queso parmesano para espolvorear',
  milk: 'Leche', 'milk substitutes': 'Sustituto de leche', soymilk: 'Bebida de soja',
  'soymilk (all flavors)': 'Bebida de soja', yogurt: 'Yogur',
  'tofu yogurt': 'Yogur de tofu', kefir: 'Kéfir', cream: 'Crema',
  'sour cream': 'Crema agria', 'cream substitute': 'Sustituto de crema',
  'whipped cream substitute': 'Sustituto de crema batida',
  'whipped topping': 'Crema batida vegetal',
  'dessert topping': 'Cobertura para postres',
  'sour dressing': 'Aderezo agrio', butter: 'Mantequilla',
  'butter replacement': 'Sustituto de mantequilla',
  'butter oil': 'Mantequilla clarificada', egg: 'Huevo', eggs: 'Huevos',
  'egg substitute': 'Sustituto de huevo', whey: 'Suero',
  'milk dessert bar': 'Barra de postre lácteo', eggnog: 'Ponche de huevo',
  'milk shakes': 'Batido', shake: 'Batido',
  // Frutos secos y semillas
  nuts: 'Frutos secos', seeds: 'Semillas', peanuts: 'Cacahuetes',
  peanut: 'Cacahuete', almonds: 'Almendras', walnuts: 'Nueces',
  cashews: 'Anacardos', 'cashew nuts': 'Anacardos', pistachios: 'Pistachos',
  pecans: 'Pecanas', hazelnuts: 'Avellanas', chestnuts: 'Castañas',
  macadamia: 'Macadamia', 'mixed nuts': 'Frutos secos mixtos',
  'sunflower seed kernels': 'Semillas de girasol', sunflower: 'Girasol',
  'sunflower seed butter': 'Crema de semillas de girasol',
  'pistachio nuts': 'Pistachos',
  sesame: 'Sésamo', flaxseed: 'Linaza', chia: 'Chía',
  'pumpkin seeds': 'Semillas de calabaza', cottonseed: 'Semilla de algodón',
  safflower: 'Cártamo', rapeseed: 'Colza', canola: 'Canola',
  'coconut meat': 'Carne de coco', coconut: 'Coco',
  // Grasas y aceites
  oil: 'Aceite', 'fish oil': 'Aceite de pescado', fat: 'Grasa',
  shortening: 'Manteca vegetal', lard: 'Manteca de cerdo', margarine: 'Margarina',
  'margarine-like': 'Margarina', 'margarine-like spread': 'Margarina',
  'margarine-like spread with yogurt': 'Margarina con yogur',
  'margarine spread': 'Margarina', 'margarine-like shortening': 'Margarina',
  'margarine-like vegetable-oil spread': 'Margarina vegetal',
  'vegetable oil spread': 'Margarina vegetal',
  'vegetable oil-butter spread': 'Margarina con mantequilla',
  'salad dressing': 'Aderezo para ensalada', 'creamy dressing': 'Aderezo cremoso',
  dressing: 'Aderezo', mayonnaise: 'Mayonesa',
  'mayonnaise dressing': 'Mayonesa', 'sandwich spread': 'Pasta para sándwich',
  // Especias
  spices: 'Especias',
  // Bebidas
  beverages: 'Bebida', beverage: 'Bebida', water: 'Agua', coffee: 'Café',
  tea: 'Té', 'alcoholic beverage': 'Bebida alcohólica',
  'alcoholic beverages': 'Bebida alcohólica', 'carbonated beverage': 'Refresco',
  juice: 'Jugo', 'orange juice': 'Jugo de naranja',
  'apple juice': 'Jugo de manzana', 'grapefruit juice': 'Jugo de toronja',
  'pineapple juice': 'Jugo de piña', 'grape juice': 'Jugo de uva',
  'lemon juice': 'Jugo de limón', 'lime juice': 'Jugo de lima',
  'tomato juice': 'Jugo de tomate', 'carrot juice': 'Jugo de zanahoria',
  'prune juice': 'Jugo de ciruela pasa',
  'cranberry juice cocktail': 'Cóctel de jugo de arándano',
  'cranberry juice': 'Jugo de arándano',
  'cranberry juice blend': 'Mezcla de jugo de arándano',
  lemonade: 'Limonada', limeade: 'Limaida', 'malt beverage': 'Bebida de malta',
  'fruit punch drink': 'Ponche de frutas',
  'fruit juice smoothie': 'Smoothie de frutas',
  'strawberry-flavor beverage mix': 'Mezcla para bebida de fresa',
  'orange-flavor drink': 'Bebida sabor naranja',
  'meal replacement': 'Sustituto de comida',
  'protein supplement': 'Suplemento de proteína',
  'nutritional supplement for people with diabetes': 'Suplemento nutricional para diabetes',
  'malted drink mix': 'Mezcla de bebida de malta', 'cocoa mix': 'Mezcla de chocolate',
  postum: 'Postum', 'whiskey sour mix': 'Mezcla para whiskey sour',
  // Otros
  'yeast extract spread': 'Extracto de levadura', yeast: 'Levadura',
  salt: 'Sal', vinegar: 'Vinagre', honey: 'Miel', molasses: 'Melaza',
  sugar: 'Azúcar', 'baking chocolate': 'Chocolate para repostería',
  gelatin: 'Gelatina', pectin: 'Pectina', 'vanilla extract': 'Extracto de vainilla',
  'seasoning mix': 'Mezcla de condimentos',
  'original seasoning': 'Condimento original',
  'pate de foie gras': 'Paté de foie gras', papad: 'Papad',
  'frijoles rojos volteados (refried beans)': 'Frijoles rojos refritos',
  'dulce de leche': 'Dulce de leche', yokan: 'Yokan', meatless: 'Sin carne',
  'vegetarian meatloaf or patties': 'Pastel o hamburguesas vegetarianas',
  'veggie burgers or soyburgers': 'Hamburguesas vegetarianas de soja',
  'vegetarian fillets': 'Filetes vegetarianos',
  // Encabezados adicionales de alimentos individuales
  'hyacinth-beans': 'Frijoles jacinto', 'winged beans': 'Frijoles alados',
  'winged bean': 'Frijol alado',
  'tomato and vegetable juice': 'Jugo de tomate y verduras',
  'lemon juice from concentrate': 'Jugo de limón de concentrado',
  'passion-fruit juice': 'Jugo de maracuyá', 'passion fruit juice': 'Jugo de maracuyá',
  'pomegranate juice': 'Jugo de granada', 'cherry juice': 'Jugo de cereza',
  'acerola juice': 'Jugo de acerola', 'tangerine juice': 'Jugo de mandarina',
  'orange pineapple juice blend': 'Mezcla de jugo de naranja y piña',
  'ruby red grapefruit juice blend (grapefruit': 'Mezcla de jugo de toronja',
  'cranberry sauce': 'Salsa de arándano', 'fruit syrup': 'Jarabe de fruta',
  'rice cake': 'Tortita de arroz', 'barley flour or meal': 'Harina o sémola de cebada',
  'arrowroot flour': 'Harina de arrurruz', 'baobab powder': 'Polvo de baobab',
  'fruit butters': 'Mermelada de fruta', 'jams and preserves': 'Mermeladas y conservas',
  'frozen yogurts': 'Yogur helado', 'frozen novelties': 'Helados',
  'milk dessert': 'Postre lácteo', 'cheese puffs and twists': 'Aperitivo de queso',
  'pork sausage': 'Salchicha de cerdo', 'ham and cheese loaf or roll': 'Rollo de jamón y queso',
  'ham and cheese spread': 'Pasta de jamón y queso', 'cheese sauce': 'Salsa de queso',
  'garlic bread': 'Pan de ajo', 'sweet potato puffs': 'Bocaditos de camote',
  'basil': 'Albahaca', 'dill weed': 'Eneldo', 'dill seed': 'Semillas de eneldo',
  'capers': 'Alcaparras', 'curry powder': 'Curry en polvo',
  'fenugreek seed': 'Semillas de fenogreco', 'lemon peel': 'Cáscara de limón',
  'orange peel': 'Cáscara de naranja', 'meatballs': 'Albóndigas',
  'luncheon slices': 'Fiambres', 'bologna': 'Mortadela', 'frankfurter': 'Salchicha Frankfurt',
  'pork sausage rice links': 'Salchichas de cerdo con arroz',
  'tomato powder': 'Tomate en polvo', 'potato puffs': 'Bocaditos de papa',
  'milk dessert bar': 'Barra de postre lácteo', 'candied fruit': 'Fruta confitada',
  'snacks': 'Snacks', 'candies': 'Dulces', 'ice creams': 'Helados',
  'puddings': 'Pudines', 'syrups': 'Jarabes', 'desserts': 'Postres',
  'crackers': 'Galletas saladas', 'bagels': 'Bagels', 'tortillas': 'Tortillas',
  'pie crust': 'Masa de pastel', 'pie': 'Pastel', 'cake': 'Pastel',
  'cookies': 'Galletas', 'bread': 'Pan', 'rolls': 'Panecillos',
  'muffins': 'Muffins', 'waffles': 'Waffles', 'pancakes': 'Panqueques',
  // Encabezados del conjunto final
  amaranth: 'Amaranto', 'amaranth grain': 'Amaranto',
  'amaranth leaves': 'Hojas de amaranto', 'burdock root': 'Raíz de bardana',
  cauliflower: 'Coliflor', plantains: 'Plátano macho', plantain: 'Plátano macho',
  'blackberry juice': 'Jugo de mora',
  'raspberry juice concentrate': 'Concentrado de jugo de frambuesa',
  'guava sauce': 'Salsa de guayaba', 'peach nectar': 'Néctar de durazno',
  'pear nectar': 'Néctar de pera', 'guava nectar': 'Néctar de guayaba',
  'tomato sauce': 'Salsa de tomate', 'tomato paste': 'Pasta de tomate',
  'corn with red and green peppers': 'Maíz con pimientos rojos y verdes',
  'onion rings': 'Aros de cebolla', 'potato puffs': 'Bocaditos de papa',
  'potato wedges': 'Gajos de papa',
  'chickpea flour (besan)': 'Harina de garbanzo',
  'chickpeas (garbanzo beans, bengal gram)': 'Garbanzos',
  'frijoles rojos volteados (refried beans, red, canned)': 'Frijoles rojos refritos',
  'carob flour': 'Harina de algarroba', 'hyacinth beans': 'Frijoles jacinto',
  'hyacinth-beans': 'Frijoles jacinto', 'winged beans': 'Frijoles alados',
  'soy sauce': 'Salsa de soja', 'meat extender': 'Extensor de carne',
  'soy sauce made from soy (tamari)': 'Salsa de soja (tamari)',
  'soy sauce made from soy and wheat (shoyu)': 'Salsa de soja (shoyu)',
  'soy sauce made from hydrolyzed vegetable protein': 'Salsa de soja de proteína vegetal hidrolizada',
  'pumpkin leaves': 'Hojas de calabaza',
  'coriander (cilantro) leaves': 'Hojas de cilantro',
  'orange-grapefruit juice': 'Jugo de naranja y toronja',
  'ruby red grapefruit juice blend (grapefruit, grape, apple)': 'Mezcla de jugo de toronja',
  'chili with beans': 'Chili con frijoles',
  'fat free ice cream': 'Helado sin grasa', 'light ice cream': 'Helado light',
  'ice cream': 'Helado', 'ice cream sandwich': 'Sándwich de helado',
  'frozen yogurts': 'Yogur helado', 'frozen novelties': 'Helados',
  'milk shakes': 'Batido', eggnog: 'Ponche de huevo',
  'protein supplement': 'Suplemento de proteína',
  'meal replacement': 'Sustituto de comida', 'milk dessert': 'Postre lácteo',
  puddings: 'Pudín', custard: 'Natilla',
  'ginkgo nuts': 'Nueces de ginkgo', 'coconut cream': 'Crema de coco',
  'sisymbrium sp. seeds': 'Semillas de sisymbrium',
  'breadfruit seeds': 'Semillas de fruta del pan',
  'coconut milk': 'Leche de coco', 'coconut water': 'Agua de coco',
  vinegar: 'Vinagre', 'vanilla extract': 'Extracto de vainilla', mace: 'Macis',
  'poultry seasoning': 'Condimento para aves',
  'red or cayenne': 'Cayena', 'turkey from whole': 'Pavo',
  'chicken breast tenders': 'Tiras de pechuga de pollo',
  'chicken patty': 'Hamburguesa de pollo',
  'pate de foie gras': 'Paté de foie gras',
  'pork loin': 'Lomo de cerdo', bacon: 'Tocino',
  'canadian bacon': 'Tocino canadiense', ham: 'Jamón',
  'vegetable oil': 'Aceite vegetal', 'rice milk': 'Bebida de arroz',
  'coffee substitute': 'Sustituto de café',
  'grape juice drink': 'Bebida de jugo de uva',
  'almond butter': 'Crema de almendras', 'cashew butter': 'Crema de anacardos',
  'pumpkin and squash seeds': 'Semillas de calabaza',
  'lotus seeds': 'Semillas de loto',
  'cornish game hens': 'Pollo de Cornualles',
}

const FISH_SPECIES = {
  salmon: { es: 'Salmón', g: 'm' }, tuna: { es: 'Atún', g: 'm' },
  cod: { es: 'Bacalao', g: 'm' }, tilapia: { es: 'Tilapia', g: 'f' },
  trout: { es: 'Trucha', g: 'f' }, mackerel: { es: 'Caballa', g: 'f' },
  herring: { es: 'Arenque', g: 'm' }, sardine: { es: 'Sardina', g: 'f' },
  sardines: { es: 'Sardinas', g: 'f' },
  bass: { es: 'Lubina', g: 'f' }, catfish: { es: 'Bagre', g: 'm' },
  halibut: { es: 'Halibut', g: 'm' }, haddock: { es: 'Eglefino', g: 'm' },
  pollock: { es: 'Abadejo', g: 'm' }, anchovy: { es: 'Anchoa', g: 'f' },
  carp: { es: 'Carpa', g: 'f' }, eel: { es: 'Anguila', g: 'f' },
  shark: { es: 'Tiburón', g: 'm' }, swordfish: { es: 'Pez espada', g: 'm' },
  snapper: { es: 'Pargo', g: 'm' }, grouper: { es: 'Mero', g: 'm' },
  flounder: { es: 'Lenguado', g: 'm' }, sole: { es: 'Lenguado', g: 'm' },
  perch: { es: 'Perca', g: 'f' }, pike: { es: 'Lucio', g: 'm' },
  sturgeon: { es: 'Esturión', g: 'm' }, whitefish: { es: 'Pescado blanco', g: 'm' },
  roe: { es: 'Hueva', g: 'f' }, caviar: { es: 'Caviar', g: 'm' },
  shrimp: { es: 'Camarón', g: 'm' }, prawn: { es: 'Langostino', g: 'm' },
  crab: { es: 'Cangrejo', g: 'm' }, lobster: { es: 'Langosta', g: 'f' },
  oyster: { es: 'Ostra', g: 'f' }, clam: { es: 'Almeja', g: 'f' },
  scallop: { es: 'Vieira', g: 'f' }, mussel: { es: 'Mejillón', g: 'm' },
  squid: { es: 'Calamar', g: 'm' }, octopus: { es: 'Pulpo', g: 'm' },
  snail: { es: 'Caracol', g: 'm' }, jellyfish: { es: 'Medusa', g: 'f' },
  abalone: { es: 'Abulón', g: 'm' }, conch: { es: 'Caracola', g: 'f' },
  whelk: { es: 'Buccino', g: 'm' }, cuttlefish: { es: 'Sepia', g: 'f' },
  fish: { es: 'Pescado', g: 'm' }, mollusks: { es: 'Mariscos', g: 'm' },
  crustaceans: { es: 'Crustáceos', g: 'm' },
  flatfish: { es: 'Lenguado', g: 'm' }, cisco: { es: 'Cisco', g: 'm' },
  'spiny lobster': { es: 'Langosta espinosa', g: 'f' },
  crayfish: { es: 'Cangrejo de río', g: 'm' },
  crawfish: { es: 'Cangrejo de río', g: 'm' },
  rockfish: { es: 'Rocote', g: 'm' }, sablefish: { es: 'Bacalao negro', g: 'm' },
  tilefish: { es: 'Tilácea', g: 'f' }, wolffish: { es: 'Lobo de mar', g: 'm' },
  monkfish: { es: 'Rape', g: 'm' }, dogfish: { es: 'Tiburón espinoso', g: 'm' },
  lingcod: { es: 'Bacalao ling', g: 'm' }, skate: { es: 'Raya', g: 'f' },
  turbot: { es: 'Rodaballo', g: 'm' }, walleye: { es: 'Lucioperca', g: 'f' },
  bluefish: { es: 'Anjova', g: 'f' }, mullet: { es: 'Lisa', g: 'f' },
  'ocean perch': { es: 'Perca oceánica', g: 'f' },
  'orange roughy': { es: 'Reloj anaranjado', g: 'm' },
  surimi: { es: 'Surimi', g: 'm' }, abalone: { es: 'Abulón', g: 'm' },
};

const CHEESE_VARIETIES = {
  cheddar: 'cheddar', mozzarella: 'mozzarella', parmesan: 'parmesano',
  swiss: 'suizo', blue: 'azul', feta: 'feta', cottage: 'cottage',
  cream: 'crema', ricotta: 'ricotta', provolone: 'provolone',
  gouda: 'gouda', brie: 'brie', camembert: 'camembert', colby: 'colby',
  monterey: 'monterey', muenster: 'muenster', neufchatel: 'neufchatel',
  romano: 'romano', limburger: 'limburger', tilsit: 'tilsit', edam: 'edam',
  gruyere: 'gruyère', goat: 'de cabra', 'queso fresco': 'fresco',
  'queso anejo': 'añejo', 'queso asadero': 'asadero',
  'queso chihuahua': 'chihuahua', 'queso cotija': 'cotija',
  'queso panela': 'panela', american: 'americano',
  'pasteurized process': 'procesado',
};

const NUT_VARIETIES = {
  almonds: 'Almendras', walnuts: 'Nueces', 'english walnuts': 'Nueces',
  cashews: 'Anacardos', 'cashew nuts': 'Anacardos', pistachios: 'Pistachos',
  'pistachio nuts': 'Pistachos', 'sunflower seed butter': 'Crema de semillas de girasol',
  pecans: 'Pecanas', hazelnuts: 'Avellanas', filberts: 'Avellanas',
  chestnuts: 'Castañas', macadamia: 'Macadamia', peanuts: 'Cacahuetes',
  'mixed nuts': 'Frutos secos mixtos',
  'sunflower seed kernels': 'Semillas de girasol',
  'sunflower seeds': 'Semillas de girasol',
  'hemp seed': 'Semillas de cáñamo',
  'hemp seeds': 'Semillas de cáñamo',
  'pumpkin seeds': 'Semillas de calabaza',
  'sesame seeds': 'Semillas de sésamo', 'sesame butter': 'Tahini',
  flaxseed: 'Linaza', 'chia seeds': 'Semillas de chía', chia: 'Semillas de chía',
  cottonseed: 'Semilla de algodón', safflower: 'Cártamo',
  'coconut meat': 'Carne de coco',
  'sesame seed kernels': 'Semillas de sésamo',
  'ginkgo nuts': 'Nueces de ginkgo', 'coconut cream': 'Crema de coco',
  'coconut milk': 'Leche de coco', 'coconut water': 'Agua de coco',
  'breadfruit seeds': 'Semillas de fruta del pan',
  'sisymbrium sp. seeds': 'Semillas de sisymbrium',
};

const SPICE_ES = {
  cinnamon: 'Canela', pepper: 'Pimienta', 'black pepper': 'Pimienta negra',
  'white pepper': 'Pimienta blanca', 'red pepper': 'Pimiento rojo',
  'cayenne pepper': 'Pimienta cayena', paprika: 'Pimentón',
  'chili powder': 'Chile en polvo', cumin: 'Comino',
  'cumin seed': 'Semillas de comino', coriander: 'Cilantro',
  'coriander seed': 'Semillas de cilantro',
  'coriander leaves': 'Hojas de cilantro', oregano: 'Orégano',
  basil: 'Albahaca', thyme: 'Tomillo', rosemary: 'Romero', sage: 'Salvia',
  dill: 'Eneldo', 'dill weed': 'Eneldo', fennel: 'Hinojo',
  'fennel seed': 'Semillas de hinojo', cardamom: 'Cardamomo', cloves: 'Clavo',
  nutmeg: 'Nuez moscada', ginger: 'Jengibre', turmeric: 'Cúrcuma',
  saffron: 'Azafrán', 'bay leaf': 'Hoja de laurel', marjoram: 'Mejorana',
  tarragon: 'Estragón', chervil: 'Perifollo', parsley: 'Perejil',
  'parsley flakes': 'Perejil en copos', 'garlic powder': 'Ajo en polvo',
  'onion powder': 'Cebolla en polvo', 'poppy seed': 'Semillas de amapola',
  'sesame seed': 'Semillas de sésamo', mustard: 'Mostaza',
  'mustard seed': 'Semillas de mostaza', 'celery seed': 'Semillas de apio',
  'caraway seed': 'Semillas de alcaravea', 'anise seed': 'Semillas de anís',
  allspice: 'Pimienta de Jamaica', juniper: 'Enebro', mint: 'Menta',
  spearmint: 'Hierbabuena', peppermint: 'Menta piperita',
  chamomile: 'Manzanilla', 'lemon grass (citronella)': 'Hierba luisa',
  'lemon grass': 'Hierba luisa', onion: 'Cebolla', garlic: 'Ajo',
  chives: 'Cebollino', horseradish: 'Rábano picante', wasabi: 'Wasabi',
  capers: 'Alcaparras', vanilla: 'Vainilla', salt: 'Sal',
  'seasoning mix': 'Mezcla de condimentos',
  'original seasoning': 'Condimento original', chili: 'Chile',
  'chili peppers': 'Chiles', jalapeno: 'Jalapeño', vinegar: 'Vinagre',
  mace: 'Macis', 'poultry seasoning': 'Condimento para aves',
  'red or cayenne': 'Cayena', 'cayenne': 'Cayena',
  'vanilla extract': 'Extracto de vainilla', 'bay leaf': 'Hoja de laurel',
  'curry powder': 'Curry en polvo', 'fenugreek seed': 'Semillas de fenogreco',
  'lemon peel': 'Cáscara de limón', 'orange peel': 'Cáscara de naranja',
  'dill seed': 'Semillas de eneldo', 'dill weed': 'Eneldo',
  basil: 'Albahaca', capers: 'Alcaparras',
};

// ---- Género y concordancia ------------------------------------------------

const FEMININE = new Set([
  'leche', 'crema', 'agua', 'sal', 'miel', 'nuez', 'col', 'carne', 'bebida',
  'grasa', 'harina', 'pasta', 'quinoa', 'cebada', 'avena', 'soja', 'alga',
  'semilla', 'salsa', 'sopa', 'pimienta', 'canela', 'cúrcuma', 'mostaza',
  'mermelada', 'mantequilla', 'margarina', 'gelatina', 'manteca', 'sémola',
  'tapioca', 'yuca', 'piña', 'fresa', 'frambuesa', 'mora', 'cereza', 'ciruela',
  'granada', 'naranja', 'mandarina', 'lima', 'toronja', 'oliva', 'espinaca',
  'acelga', 'lechuga', 'cebolla', 'zanahoria', 'papa', 'seta', 'calabaza',
  'berenjena', 'remolacha', 'achicoria', 'coliflor', 'berza', 'rúcula',
  'endibia', 'escarola', 'verdolaga', 'okra', 'alcachofa', 'chirivía',
  'yautía', 'castaña', 'avellana', 'almendra', 'pecana', 'uva', 'pera',
  'manzana', 'sandía', 'papaya', 'guayaba', 'pitahaya', 'chirimoya',
  'guanábana', 'maracuyá', 'aceituna', 'alcaparra', 'lenteja', 'haba',
  'judía', 'arveja', 'poroto', 'tortilla', 'arepa', 'patata', 'batata',
  'berenjena', 'calabacita', 'chayote', 'jícama', 'chía',
  'linaza', 'moringa', 'albahaca', 'menta', 'hierbabuena', 'manzanilla',
  'nuez moscada', 'levadura', 'miga', 'corteza', 'aceituna', 'alcaparra',
  'lentejas', 'habas', 'almendras', 'nueces', 'pecanas',
  'avellanas', 'castañas', 'semillas', 'aceitunas', 'alcaparras', 'fresas',
  'frambuesas', 'uvas', 'peras', 'manzanas', 'naranjas', 'mandarinas',
  'limas', 'ciruelas', 'cerezas', 'granadas', 'piñas', 'papayas', 'guayabas',
  'chirimoyas', 'guanábanas', 'calabazas', 'zanahorias', 'cebollas', 'papas',
  'espinacas', 'lechugas', 'acelgas', 'berenjenas', 'remolachas',
  'alcachofas', 'arvejas', 'judías', 'tortillas', 'arepas', 'patatas',
  'batatas', 'calabacitas', 'grasas', 'harinas', 'pastas', 'quinoas',
  'cebadas', 'avenas', 'sojas', 'algas', 'salsas', 'sopas', 'pimientas',
  'canelas', 'cúrcumas', 'mostazas', 'mermeladas', 'mantequillas',
  'margarinas', 'gelatinas', 'mantecas', 'sémolas', 'tapiocas', 'yucas',
]);

const SINGULAR_S = new Set([
  'cuscús', 'hummus', 'maíz', 'arroz', 'gofio', 'tempeh', 'tofu', 'miso',
  'natto', 'seitán', 'edamame', 'teff', 'bulgur', 'couscous', 'chucrut',
  'kefir', 'yogur', 'azúcar', 'sal', 'miel', 'nuez', 'col', 'piel', 'macis',
]);

function genderNumber(base) {
  const first = base.split(' ')[0].toLowerCase();
  let plural = first.endsWith('s') && !SINGULAR_S.has(first) && !FEMININE.has(first);
  if (FEMININE.has(first)) plural = first.endsWith('s') && first !== 'cuscús';
  let gender = 'm';
  if (FEMININE.has(first)) gender = 'f';
  else if (first.endsWith('a')) gender = 'f';
  if (plural) {
    const sing = first.endsWith('es') ? first.slice(0, -2) : first.slice(0, -1);
    if (FEMININE.has(sing) || sing.endsWith('a')) gender = 'f';
  }
  return { gender, plural };
}

// Ajusta un adjetivo en masculino singular al género y número del sustantivo.
// Las frases se ajustan solo en su primera palabra (tostado en seco -> tostada en seco).
const INVARIANT = new Set(['todo uso', 'de mesa', 'para batir', 'para untar']);

const FEMININE_FORMS = {
  'concentrado congelado': 'concentrada congelada',
  'sólidos y líquidos': 'sólidas y líquidas',
  'sólidos escurridos': 'sólidas escurridas',
};

function agree(form, base) {
  if (!form) return form;
  if (INVARIANT.has(form)) return form;
  if (/^(a |al |en |con |sin |bajo |para |de |del )/i.test(form)) return form;
  const { gender, plural } = genderNumber(base);
  if (gender === 'f' && FEMININE_FORMS[form]) return FEMININE_FORMS[form];
  const words = form.split(' ');
  let first = words[0];
  if (gender === 'f') {
    if (first.endsWith('o')) first = `${first.slice(0, -1)}a`;
    else if (/és$/.test(first)) first = `${first.slice(0, -2)}esa`;
    else if (/ol$/.test(first)) first = `${first.slice(0, -2)}ola`;
    else if (/án$/.test(first)) first = `${first.slice(0, -2)}ana`;
    else if (/ón$/.test(first)) first = `${first.slice(0, -2)}ona`;
    else if (/ín$/.test(first)) first = `${first.slice(0, -2)}ina`;
  }
  if (plural) {
    if (gender === 'f' && /os$/.test(first)) {
      first = `${first.slice(0, -2)}as`;
    } else if (/(és|án|ín|ón)$/.test(first)) {
      first = `${first.normalize('NFD').replace(/[\u0300-\u036f]/g, '')}es`;
    } else if (first.endsWith('s')) {
      first = first;
    } else if (first.endsWith('a') || first.endsWith('o') || first.endsWith('e')) {
      first += 's';
    } else if (first.endsWith('z')) {
      first = `${first.slice(0, -1)}ces`;
    } else {
      first += 'es';
    }
  }
  words[0] = first;
  return words.join(' ');
}

// Limpia el nombre final: quita palabras repetidas y espacios sobrantes.
function wordKey(word) {
  return word.toLowerCase().replace(/[.,;:]/g, '');
}

function trimConnectors(words) {
  while (words.length && CONNECTOR_WORDS.has(wordKey(words[words.length - 1]))) {
    words.pop();
  }
  return words;
}

function polishName(name) {
  const seen = new Set();
  const segments = String(name)
    .replace(/\bs[oó]lidas? y l[ií]quidas?\b/gi, '')
    .split(',')
    .map((part) => part.trim())
    .filter(Boolean);
  const keptSegments = [];
  for (const segment of segments) {
    const kept = [];
    for (const word of segment.split(/\s+/)) {
      const key = wordKey(word);
      const connector = CONNECTOR_WORDS.has(key);
      if (!connector && key && seen.has(key)) {
        // Al quitar la palabra repetida también se va el conector que la
        // introducía: "cocido con piel" -> "cocido", no "cocido con".
        trimConnectors(kept);
        continue;
      }
      if (!connector && key) seen.add(key);
      kept.push(word);
    }
    trimConnectors(kept);
    if (kept.length) keptSegments.push(kept.join(' '));
  }
  return keptSegments
    .join(', ')
    .replace(/\s{2,}/g, ' ')
    .replace(/\s+,/g, ',')
    .replace(/,\s*,/g, ',')
    .replace(/^,\s*/, '')
    .replace(/,\s*$/, '')
    .trim();
}

function capitalize(value) {
  if (!value) return value;
  return value.charAt(0).toUpperCase() + value.slice(1);
}

function clean(value) {
  return String(value ?? '')
    .replace(/\(includes foods for usda'?s food distribution program\)/gi, '')
    .replace(/\([^)]*usda[^)]*\)/gi, '')
    .replace(/["“”]/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

function normalizeKey(value) {
  return clean(value).toLowerCase().replace(/\s+/g, ' ').replace(/\.$/, '');
}

function splitDescription(description) {
  const parts = [];
  let current = '';
  let depth = 0;
  for (const c of clean(description)) {
    if (c === '(') depth += 1;
    if (c === ')') depth = Math.max(0, depth - 1);
    if (c === ',' && depth === 0) {
      parts.push(current.trim());
      current = '';
    } else {
      current += c;
    }
  }
  parts.push(current.trim());
  return parts.filter(Boolean);
}

function push(list, value) {
  if (!value) return;
  const key = value.toLowerCase();
  if (list.some((item) => item.toLowerCase() === key)) return;
  list.push(value);
}

function translateSimpleHead(head) {
  const key = normalizeKey(head);
  if (Object.prototype.hasOwnProperty.call(HEAD_ES, key)) return HEAD_ES[key];
  return '';
}

function translateStates(segments) {
  const found = [];
  for (const segment of segments) {
    const key = normalizeKey(segment);
    if (Object.prototype.hasOwnProperty.call(STATES, key) && STATES[key]) {
      push(found, STATES[key]);
    }
  }
  return dedupeStates(found);
}

function dedupeStates(states) {
  const specific = states.filter((s) => !['cocido', 'preparado', 'fresco'].includes(s));
  const out = states.filter((s) => s !== 'cocido' || specific.length === 0);
  return out;
}

function translateQualifiers(segments) {
  const found = [];
  for (const segment of segments) {
    const key = normalizeKey(segment);
    if (Object.prototype.hasOwnProperty.call(QUALIFIERS, key) && QUALIFIERS[key]) {
      push(found, QUALIFIERS[key]);
    }
  }
  return found;
}

function cutCandidatesFor(value) {
  const key = normalizeKey(value);
  const candidates = new Set([key]);
  const withoutParens = key.replace(/\s*\([^)]*\)/g, '').trim();
  if (withoutParens && withoutParens !== key) candidates.add(withoutParens);
  const withoutDash = key.split(/\s+--\s+/)[0].trim();
  if (withoutDash && withoutDash !== key) candidates.add(withoutDash);
  const withoutAnd = key.split(/\s+and\s+/)[0].trim();
  if (withoutAnd && withoutAnd !== key) candidates.add(withoutAnd);
  const slash = key.split('/')[0].trim();
  if (slash && slash !== key) candidates.add(slash);
  return candidates;
}

function findCut(segments) {
  let best = null;
  const score = (cut) => cut.key.length + (PRODUCT_CUTS.has(cut.es) ? 60 : 0);
  for (const segment of segments) {
    const candidates = cutCandidatesFor(segment);
    for (const key of candidates) {
      if (!Object.prototype.hasOwnProperty.call(CUTS, key)) continue;
      const cut = { key, ...CUTS[key] };
      if (!cut.es) continue;
      if (!best || score(cut) > score(best)) best = cut;
    }
    // "ham steak", "pork belly" y similares: el corte va al inicio del segmento.
    for (const key of Object.keys(CUTS)) {
      if (key.length < 3) continue;
      if (!CUTS[key].es) continue;
      if (!normalizeKey(segment).startsWith(`${key} `)) continue;
      const cut = { key, ...CUTS[key] };
      if (!best || score(cut) > score(best)) best = cut;
    }
  }
  return best;
}

function findFish(values) {
  for (const value of values) {
    const key = normalizeKey(value);
    if (Object.prototype.hasOwnProperty.call(FISH_SPECIES, key)) return FISH_SPECIES[key];
  }
  return null;
}

function isBrandLike(value) {
  const text = clean(value);
  if (!text) return true;
  const head = text.split(',')[0];
  if (/^[A-Z0-9&'’.\- ]{4,}$/.test(head)) return true;
  if (/^(kraft|pillsbury|archway|nabisco|quaker|kellogg|campbell|general mills|post|v8|ocean spray|chobani|silk|vitasoy|mori-nu|house foods|reddi wip|hormel|breyers|haagen|ben & jerry|blue bunny|dannon|yoplait|fage|siggi|bolthouse|naked|odwalla|simply|tropicana|minute maid|sunny d|gatorade|powerade|coca-cola|pepsi|dr pepper|mountain dew|starbucks|dunkin|nestle|hershey|red bull|monster|rockstar|gerolsteiner|evian|perrier|san pellegrino|sparkling ice|la croix)/i.test(head)) return true;
  if (/\b(brand|inc\.|ltd\.|llc|gmbh|co\. kg|s\.a\.|ltda\.)\b/i.test(text)) return true;
  return false;
}

// ---- Compositores ---------------------------------------------------------

const BIRDS = new Set([
  'pollo', 'pavo', 'pato', 'ganso', 'codorniz', 'faisán', 'avestruz', 'emú',
  'pichón', 'paloma', 'gallina de Guinea',
]);

const PRODUCT_CUTS = new Set(['Tocino', 'Tocino canadiense', 'Jamón', 'Paté de foie gras']);

const CONNECTOR_WORDS = new Set([
  'de', 'del', 'la', 'el', 'los', 'las', 'y', 'con', 'sin', 'en', 'al', 'a',
  'para', 'por', 'o',
]);

// Une el nombre base, los adjetivos que van pegados y los complementos.
function assemble(base, attached, qualifiers, states) {
  const main = [base, ...attached.map((a) => agree(a, base))].filter(Boolean).join(' ');
  const inline = [];
  const tail = [];
  for (const qualifier of qualifiers) {
    const agreed = agree(qualifier, base);
    if (/^(con |sin |de |del |en |bajo |para |al |a )/i.test(agreed)) inline.push(agreed);
    else tail.push(agreed);
  }
  const head = inline.length ? `${main} ${inline[0]}` : main;
  const rest = [...inline.slice(1), ...tail];
  return [head, ...rest, ...states.map((s) => agree(s, base))]
    .filter(Boolean)
    .join(', ');
}

function joinSpanish(values) {
  const list = values.filter(Boolean);
  if (list.length <= 1) return list.join('');
  if (list.length === 2) return `${list[0]} y ${list[1]}`;
  return `${list.slice(0, -1).join(', ')} y ${list[list.length - 1]}`;
}

function resolveAnimal(headKey, segments, headInfo) {
  if (headInfo.animal !== 'caza') return headInfo;
  const species = segments
    .map(normalizeKey)
    .find((s) => MEAT_HEADS[s] && MEAT_HEADS[s].animal !== 'caza');
  return species ? MEAT_HEADS[species] : headInfo;
}

function composeMeat(head, segments, headInfo) {
  const lowerSegments = segments.map(normalizeKey);
  const headKey = normalizeKey(head);
  const info = resolveAnimal(headKey, segments, headInfo);
  const animal = info.animal;
  const isBird = BIRDS.has(animal);
  const has = (word) => lowerSegments.some((s) => s === word || s.startsWith(`${word} `) || s.includes(` ${word}`));

  if (lowerSegments.includes('meatless') || /^meatless/.test(headKey)) {
    const base = 'Pollo vegetal';
    return { name: base, gender: 'm', base };
  }

  const cut = findCut([head, ...segments]);
  let base = '';
  let gender = 'm';

  if (cut && cut.es && !['Molida', 'Hamburguesa', 'Hamburguesas', 'Para guiso'].includes(cut.es)) {
    if (cut.es === 'Entero') {
      base = isBird ? capitalize(animal) : `Carne de ${animal}`;
      gender = isBird ? 'm' : 'f';
    } else if (PRODUCT_CUTS.has(cut.es)) {
      base = cut.es;
      gender = cut.g || 'm';
    } else {
      base = `${cut.es} de ${animal}`;
      gender = cut.g || 'm';
    }
  } else if (has('ground') || has('patty') || has('patties') || has('crumbles')) {
    base = isBird ? `${capitalize(animal)} molido` : `Carne de ${animal} molida`;
    gender = isBird ? 'm' : 'f';
  } else if (isBird) {
    base = capitalize(animal);
    gender = 'm';
  } else {
    base = `Carne de ${animal}`;
    gender = 'f';
  }

  const attached = [];
  const qualifiers = [];
  for (const segment of lowerSegments) {
    const percent = segment.match(/^(\d+)% lean meat \/ (\d+)% fat$/);
    if (percent) {
      push(attached, `${percent[1]}% ${gender === 'f' ? 'magra' : 'magro'}`);
      continue;
    }
    if (segment.includes('separable lean only')) {
      push(attached, gender === 'f' ? 'magra' : 'magro');
      continue;
    }
    if (segment === 'meat and skin' || segment === 'includes skin') {
      push(qualifiers, 'con piel');
      continue;
    }
    if (segment === 'skin only') {
      push(qualifiers, 'solo piel');
      continue;
    }
    if (segment === 'ground' && base.includes('molida')) continue;
    if (segment.startsWith('trimmed to ')) {
      const trim = segment.match(/^trimmed to ([\d/]+)" fat$/);
      if (trim) push(qualifiers, `recortado a ${trim[1]} pulg. de grasa`);
      continue;
    }
    if (Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) && QUALIFIERS[segment]) {
      push(qualifiers, QUALIFIERS[segment]);
    }
  }

  const states = translateStates(segments).filter(
    (s) => !(s === 'asado' && base.toLowerCase().includes('asado')),
  );
  const cleanedStates = states.includes('guisado') || states.includes('estofado')
    ? states.filter((s) => s !== 'para guiso')
    : states;
  const name = assemble(base, attached, qualifiers, cleanedStates);
  return { name: capitalize(name), gender, base };
}

function composeFish(head, segments) {
  const species = findFish([...segments, head]);
  const base = species ? species.es : 'Pescado';
  const lowerSegments = segments.map(normalizeKey);
  const attached = [];
  const qualifiers = [];
  for (const segment of lowerSegments) {
    if (segment === 'atlantic') push(attached, 'atlántico');
    else if (segment === 'pacific') push(attached, 'del Pacífico');
    else if (segment === 'farmed') push(attached, 'de cultivo');
    else if (segment === 'wild') push(attached, 'silvestre');
    else if (segment === 'smoked') push(qualifiers, 'ahumado');
    else if (segment === 'salted') push(qualifiers, 'salado');
    else if (segment === 'canned in water') push(qualifiers, 'en lata al agua');
    else if (segment === 'canned in oil') push(qualifiers, 'en lata en aceite');
    else if (segment === 'drained solids') push(qualifiers, 'sólidos escurridos');
    else if (Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) && QUALIFIERS[segment]) {
      push(qualifiers, QUALIFIERS[segment]);
    }
  }
  const states = translateStates(segments).filter(
    (s) => !(s === 'ahumado' && qualifiers.includes('ahumado')),
  );
  const name = assemble(base, attached, qualifiers, states);
  return { name: capitalize(name), gender: species ? species.g : 'm', base };
}

function composeCheese(head, segments) {
  let variety = '';
  for (const segment of segments) {
    const key = normalizeKey(segment);
    if (Object.prototype.hasOwnProperty.call(CHEESE_VARIETIES, key)) {
      variety = CHEESE_VARIETIES[key];
      break;
    }
  }
  const base = variety ? `Queso ${variety}` : 'Queso';
  const attached = [];
  const qualifiers = [];
  for (const segment of segments.map(normalizeKey)) {
    if (!Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) || !QUALIFIERS[segment]) continue;
    const q = QUALIFIERS[segment];
    if (['rallado', 'en rodajas', 'en cubos', 'en trozos'].includes(q)) push(attached, q);
    else push(qualifiers, q);
  }
  const name = assemble(base, attached, qualifiers, []);
  return { name: capitalize(name), gender: 'm', base };
}

function composeMilk(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  let base = 'Leche';
  if (head === 'Soymilk' || lowerSegments.includes('soymilk')) base = 'Bebida de soja';
  else if (head === 'Milk substitutes') base = 'Bebida vegetal';
  else if (lowerSegments.includes('buttermilk') || lowerSegments.some((s) => s.includes('buttermilk'))) base = 'Suero de mantequilla';

  const attached = [];
  const qualifiers = [];
  if (lowerSegments.includes('chocolate')) push(attached, 'con chocolate');
  if (lowerSegments.includes('strawberry')) push(attached, 'con fresa');
  if (lowerSegments.includes('vanilla')) push(attached, 'con vainilla');
  if (lowerSegments.some((s) => s === 'whole' || s === 'whole milk' || s.includes('3.25% milkfat'))) push(attached, 'entera');
  if (lowerSegments.some((s) => s === '2% milkfat' || s === 'reduced fat')) push(attached, 'semidescremada');
  if (lowerSegments.some((s) => s === '1% milkfat' || s === 'lowfat' || s === 'low fat')) push(attached, 'baja en grasa');
  if (lowerSegments.some((s) => s === 'nonfat' || s === 'skim' || s === 'fat-free' || s === 'fat free')) push(attached, 'descremada');
  if (lowerSegments.some((s) => s.includes('vitamin d'))) push(qualifiers, 'con vitamina D');
  if (lowerSegments.some((s) => s.includes('vitamin a') && !s.includes('vitamin d'))) push(qualifiers, 'con vitamina A');
  if (lowerSegments.some((s) => s.includes('calcium'))) push(qualifiers, 'con calcio');
  const name = assemble(base, attached, qualifiers, []);
  return { name: capitalize(name), gender: 'f', base };
}

function composeYogurt(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  const attached = [];
  if (lowerSegments.includes('greek')) push(attached, 'griego');
  if (lowerSegments.includes('plain')) push(attached, 'natural');
  if (lowerSegments.includes('vanilla')) push(attached, 'de vainilla');
  if (lowerSegments.includes('chocolate')) push(attached, 'de chocolate');
  if (lowerSegments.includes('strawberry')) push(attached, 'de fresa');
  if (lowerSegments.includes('blueberry')) push(attached, 'de arándano');
  if (lowerSegments.includes('peach')) push(attached, 'de durazno');
  if (lowerSegments.some((s) => s === 'whole' || s === 'whole milk')) push(attached, 'entero');
  if (lowerSegments.some((s) => s === 'lowfat' || s === 'low fat' || s === '2% milkfat')) push(attached, 'bajo en grasa');
  if (lowerSegments.some((s) => s === 'nonfat' || s === 'fat-free' || s === 'skim')) push(attached, 'descremado');
  const base = head === 'Tofu yogurt' ? 'Yogur de tofu' : 'Yogur';
  const name = assemble(base, attached, [], []);
  return { name: capitalize(name), gender: 'm', base };
}

function composeCream(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  let base = 'Crema';
  if (head === 'Sour cream') base = 'Crema agria';
  if (head === 'Cream substitute') base = 'Sustituto de crema';
  if (head === 'Whipped topping') base = 'Crema batida vegetal';
  if (head === 'Dessert topping') base = 'Cobertura para postres';
  if (head === 'Sour dressing') base = 'Aderezo agrio';
  const attached = [];
  if (lowerSegments.includes('heavy whipping')) push(attached, 'para batir');
  if (lowerSegments.includes('light') || lowerSegments.includes('light whipping')) push(attached, 'ligera');
  if (lowerSegments.includes('half and half')) base = 'Media crema';
  const qualifiers = [];
  for (const segment of lowerSegments) {
    if (!Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) || !QUALIFIERS[segment]) continue;
    push(qualifiers, QUALIFIERS[segment]);
  }
  const name = assemble(base, attached, qualifiers, []);
  return { name: capitalize(name), gender: 'f', base };
}

function composeButter(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  const base = translateSimpleHead(head) || 'Mantequilla';
  const qualifiers = [];
  if (lowerSegments.includes('without salt') || lowerSegments.includes('unsalted')) push(qualifiers, 'sin sal');
  if (lowerSegments.includes('with salt') || lowerSegments.includes('salted')) push(qualifiers, 'con sal');
  const name = assemble(base, [], qualifiers, []);
  return { name: capitalize(name), gender: 'f', base };
}

function composeEgg(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  let base = 'Huevo';
  if (lowerSegments.includes('white')) base = 'Clara de huevo';
  else if (lowerSegments.includes('yolk')) base = 'Yema de huevo';
  else if (lowerSegments.includes('whole')) base = 'Huevo entero';
  if (lowerSegments.includes('omelet')) base = 'Tortilla de huevo';
  const attached = [];
  const qualifiers = [];
  for (const segment of lowerSegments) {
    if (segment === 'dried') push(qualifiers, 'deshidratado');
    else if (segment === 'frozen') push(qualifiers, 'congelado');
    else if (segment === 'pasteurized') push(qualifiers, 'pasteurizado');
    else if (segment === 'scrambled') push(qualifiers, 'revuelto');
    else if (Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) && QUALIFIERS[segment]) push(qualifiers, QUALIFIERS[segment]);
  }
  const states = translateStates(segments);
  const name = assemble(base, attached, qualifiers, states);
  return { name: capitalize(name), gender: 'm', base };
}

const COLORS = {
  red: 'rojo', green: 'verde', yellow: 'amarillo', white: 'blanco',
  black: 'negro', purple: 'morado', brown: 'marrón', pink: 'rosado',
  orange: 'naranja',
};

const PIECE_QUALIFIERS = new Set([
  'en rodajas', 'en cubos', 'en gajos', 'en trozos', 'en mitades', 'en anillos',
  'rallado', 'picado', 'picado finamente', 'machacado', 'en puré', 'pelado',
  'desmenuzado', 'triturado', 'en palitos', 'en copos', 'en gránulos',
]);

function composeProduce(head, segments) {
  let base = translateSimpleHead(head);
  let rest = segments;
  if (!base) {
    base = translateSimpleHead(segments[0] || '') || capitalize(clean(head));
    rest = segments.slice(1);
  }
  const lowerRest = rest.map(normalizeKey);
  if (base === 'Calabaza' && lowerRest.includes('zucchini')) base = 'Calabacín';
  if (base === 'Frijoles de vaca' && lowerRest.includes('leafy tips')) base = 'Hojas de frijol de vaca';
  if (base === 'Jugo') {
    const fruits = [];
    for (const segment of lowerRest) {
      for (const piece of segment.split(/\s+and\s+|\s*,\s*|\s*&\s*/)) {
        const key = normalizeKey(piece.replace(/\b(blend|juice|juices|concentrate)\b/g, '').trim());
        const fruit = HEAD_ES[key];
        if (fruit && !fruits.includes(fruit)) fruits.push(fruit);
      }
    }
    if (fruits.length) {
      base = `Jugo de ${joinSpanish(fruits.map((fruit) => fruit.toLowerCase()))}`;
    }
  }
  if (base === 'Verduras' && lowerRest.includes('mixed')) {
    base = 'Verduras mixtas';
  }

  const attached = [];
  const qualifiers = [];
  for (const segment of lowerRest) {
    const key = normalizeKey(segment);
    if (Object.prototype.hasOwnProperty.call(COLORS, key)) {
      push(attached, COLORS[key]);
    } else if (key === 'flesh') {
      push(qualifiers, 'pulpa');
    } else if (key === 'skin') {
      push(qualifiers, 'con piel');
    } else if (Object.prototype.hasOwnProperty.call(QUALIFIERS, key) && QUALIFIERS[key]) {
      const q = QUALIFIERS[key];
      if (PIECE_QUALIFIERS.has(q)) push(qualifiers, q);
      else push(attached, q);
    }
  }
  const states = translateStates(rest);
  const name = assemble(base, attached, qualifiers, states);
  return { name: capitalize(name), gender: genderNumber(base).gender, base };
}

function composeGrain(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  let base = translateSimpleHead(head) || capitalize(clean(head));
  if (base === 'Harina' && lowerSegments.includes('wheat')) base = 'Harina de trigo';
  if (base === 'Harina' && lowerSegments.includes('rice')) base = 'Harina de arroz';
  if (base === 'Harina' && lowerSegments.includes('corn')) base = 'Harina de maíz';
  if (base === 'Arroz') {
    if (lowerSegments.includes('brown')) base = 'Arroz integral';
    else if (lowerSegments.includes('white')) base = 'Arroz blanco';
    if (lowerSegments.includes('glutinous')) base = 'Arroz glutinoso';
  }
  if (base === 'Pan' && lowerSegments.includes('white')) base = 'Pan blanco';
  if (base === 'Pan' && (lowerSegments.includes('whole-wheat') || lowerSegments.includes('whole wheat'))) base = 'Pan integral';
  if (base === 'Pasta' && lowerSegments.includes('whole-wheat')) base = 'Pasta integral';
  if (base === 'Fideos' && lowerSegments.includes('soba')) base = 'Fideos de soba';

  const attached = [];
  const qualifiers = [];
  for (const segment of lowerSegments) {
    if (!Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) || !QUALIFIERS[segment]) continue;
    const q = QUALIFIERS[segment];
    if (['blanco', 'integral', 'glutinoso'].includes(q) && base.toLowerCase().includes(q)) continue;
    if (['todo uso', 'de grano largo', 'de grano medio', 'de grano corto', 'parbolizado', 'instantáneo', 'glutinoso'].includes(q)) push(attached, q);
    else push(qualifiers, q);
  }
  const states = translateStates(segments);
  const name = assemble(base, attached, qualifiers, states);
  return { name: capitalize(name), gender: genderNumber(base).gender, base };
}

function composeLegume(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  let base = translateSimpleHead(head) || capitalize(clean(head));
  if (lowerSegments.includes('curd cheese')) base = 'Tofu';
  if (/^(black|kidney|pinto|navy|white|red|pink|adzuki|cranberry|great northern|small white|snap|yellow|mung|soy|fava) beans?$/i.test(head.trim())) {
    const variety = head.trim().replace(/\s*beans?$/i, '').toLowerCase();
    const map = {
      black: 'negros', kidney: 'rojos', pinto: 'pinto', navy: 'blancos',
      white: 'blancos', red: 'rojos', pink: 'rosados', adzuki: 'adzuki',
      cranberry: 'romanos', 'great northern': 'blancos grandes',
      'small white': 'blancos pequeños', snap: 'verdes', yellow: 'amarillos',
      mung: 'mungo', soy: 'soja', fava: 'habas',
    };
    if (map[variety]) base = `Frijoles ${map[variety]}`;
  }
  if (/^(green|split|dry) peas?$/i.test(head.trim())) {
    base = /^green/i.test(head.trim()) ? 'Guisantes verdes' : 'Guisantes secos';
  }
  if (base === 'Frijoles') {
    const varieties = {
      black: 'negros', kidney: 'rojos', pinto: 'pinto', navy: 'blancos',
      'great northern': 'blancos grandes', adzuki: 'adzuki',
      'cranberry (roman)': 'romanos', cranberry: 'romanos', snap: 'verdes',
      yellow: 'amarillos', white: 'blancos', pink: 'rosados', red: 'rojos',
      'small white': 'blancos pequeños', fava: 'habas', lima: 'habas',
      mung: 'mungo', soy: 'soja',
    };
    for (const segment of lowerSegments) {
      if (Object.prototype.hasOwnProperty.call(varieties, segment)) {
        base = `Frijoles ${varieties[segment]}`;
        break;
      }
    }
  }
  if (base === 'Guisantes' && lowerSegments.includes('green')) base = 'Guisantes verdes';
  if (base === 'Guisantes' && (lowerSegments.includes('split') || lowerSegments.includes('dry'))) base = 'Guisantes secos';
  const attached = [];
  const qualifiers = [];
  for (const segment of lowerSegments) {
    if (!Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) || !QUALIFIERS[segment]) continue;
    const q = QUALIFIERS[segment];
    if (['negro', 'rojo', 'blanco', 'verde'].some((c) => base.endsWith(c) && q.startsWith(c))) continue;
    if (['tiernos', 'seco', 'maduro', 'partido'].includes(q)) push(attached, q);
    else push(qualifiers, q);
  }
  const states = translateStates(segments);
  const name = assemble(base, attached, qualifiers, states);
  return { name: capitalize(name), gender: genderNumber(base).gender, base };
}

function composeNut(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  let base = '';
  for (const segment of lowerSegments) {
    if (Object.prototype.hasOwnProperty.call(NUT_VARIETIES, segment)) {
      base = NUT_VARIETIES[segment];
      break;
    }
  }
  if (!base) base = translateSimpleHead(head) || 'Frutos secos';
  const attached = [];
  const qualifiers = [];
  for (const segment of lowerSegments) {
    if (Object.prototype.hasOwnProperty.call(COLORS, segment)) {
      push(attached, COLORS[segment]);
      continue;
    }
    if (!Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) || !QUALIFIERS[segment]) continue;
    const q = QUALIFIERS[segment];
    if (['tostado en seco', 'tostado en aceite', 'tostado', 'crudo', 'entero', 'en copos', 'rallado'].includes(q)) push(attached, q);
    else push(qualifiers, q);
  }
  const states = translateStates(segments);
  const name = assemble(base, attached, qualifiers, states);
  return { name: capitalize(name), gender: genderNumber(base).gender, base };
}

const OIL_VARIETIES = {
  olive: 'oliva', canola: 'canola', sunflower: 'girasol', corn: 'maíz',
  soybean: 'soja', coconut: 'coco', palm: 'palma', peanut: 'cacahuete',
  safflower: 'cártamo', sesame: 'sésamo', cottonseed: 'semilla de algodón',
  flaxseed: 'linaza', 'cod liver': 'hígado de bacalao', vegetable: 'vegetal',
  'palm kernel': 'palmiste', 'olive pomace': 'orujo de oliva', grapeseed: 'uva',
  hazelnut: 'avellana', walnut: 'nuez', almond: 'almendra', avocado: 'aguacate',
  'rice bran': 'salvado de arroz', mustard: 'mostaza', poppy: 'amapola',
};

function composeFat(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  let base = translateSimpleHead(head) || 'Grasa';

  const isOil = base.startsWith('Aceite') || head === 'Fish oil';
  if (isOil) {
    const tokens = segments
      .join(',')
      .split(/[,;]/)
      .flatMap((part) => part.split(/\band\b/i))
      .map((part) => normalizeKey(part))
      .filter(Boolean);
    const varieties = [];
    for (const token of tokens) {
      const found = OIL_VARIETIES[token];
      if (found) push(varieties, found);
    }
    if (head === 'Fish oil') base = 'Aceite de pescado';
    else if (varieties.length > 1) base = `Aceite de ${joinSpanish(varieties.filter((v) => v !== 'vegetal'))}`;
    else if (varieties.length === 1) base = `Aceite de ${varieties[0]}`;
  }

  const qualifiers = [];
  for (const segment of lowerSegments) {
    if (segment === 'salad or cooking') continue;
    if (!Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) || !QUALIFIERS[segment]) continue;
    push(qualifiers, QUALIFIERS[segment]);
  }
  const name = assemble(base, [], qualifiers, []);
  return { name: capitalize(name), gender: genderNumber(base).gender, base };
}

function composeSpice(head, segments) {
  const headKey = normalizeKey(head);
  const generic = ['spices', 'spice'].includes(headKey);
  let base = '';
  let rest = segments;
  if (!generic && Object.prototype.hasOwnProperty.call(SPICE_ES, headKey)) {
    base = SPICE_ES[headKey];
  } else if (!generic && Object.prototype.hasOwnProperty.call(HEAD_ES, headKey)) {
    base = HEAD_ES[headKey];
  } else if (segments.length > 0) {
    const key = normalizeKey(segments[0]);
    if (Object.prototype.hasOwnProperty.call(SPICE_ES, key)) {
      base = SPICE_ES[key];
      rest = segments.slice(1);
    } else if (Object.prototype.hasOwnProperty.call(HEAD_ES, key)) {
      base = HEAD_ES[key];
      rest = segments.slice(1);
    } else {
      base = capitalize(clean(segments[0]));
      rest = segments.slice(1);
    }
  }
  if (!base) base = 'Especias';
  const attached = [];
  for (const segment of rest) {
    const key = normalizeKey(segment);
    if (key === 'ground') push(attached, 'molido');
    else if (key === 'whole') push(attached, 'entero');
    else if (key === 'black') push(attached, 'negro');
    else if (key === 'white') push(attached, 'blanco');
    else if (key === 'red') push(attached, 'rojo');
    else if (Object.prototype.hasOwnProperty.call(QUALIFIERS, key) && QUALIFIERS[key]) push(attached, QUALIFIERS[key]);
  }
  const name = assemble(base, attached, [], []);
  return { name: capitalize(name), gender: genderNumber(base).gender, base };
}

const BEVERAGE_BASES = [
  ['coffee and cocoa', 'Bebida de café y cacao'],
  ['aloe vera', 'Bebida de aloe vera'],
  ['coconut water', 'Agua de coco'],
  ['tonic water', 'Agua tónica'],
  ['hibiscus', 'Té de hibisco'],
  ['lemonade', 'Limonada'],
  ['limeade', 'Limonada de lima'],
  ['soymilk', 'Bebida de soja'],
  ['soy milk', 'Bebida de soja'],
  ['almond milk', 'Bebida de almendra'],
  ['coconut milk', 'Bebida de coco'],
  ['coffee', 'Café'],
  ['tea', 'Té'],
  ['cocoa', 'Chocolate'],
  ['juice', 'Jugo'],
  ['water', 'Agua'],
  ['milk', 'Bebida de leche'],
];

const PREPARATION_SEGMENT = /^(prepared|diluted|made|home-prepared|commercially prepared|ready-to-drink|ready-to-serve)\b/;

function detectBeverageBase(values) {
  for (const [needle, base] of BEVERAGE_BASES) {
    // "prepared with water" describe la preparación, no el producto:
    // no deben convertir una bebida en polvo en "Agua".
    if (values.some((v) => !PREPARATION_SEGMENT.test(v) && v.includes(needle))) {
      return base;
    }
  }
  return '';
}

function composeBeverage(head, segments) {
  const lowerSegments = segments.map(normalizeKey);
  const headKey = normalizeKey(head);
  let base = translateSimpleHead(head) || '';
  const generic = !base || ['bebida', 'refresco', 'bebida alcohólica'].includes(base.toLowerCase());
  if (generic) {
    base = detectBeverageBase([headKey, ...lowerSegments]) || base || 'Bebida';
  }

  const attached = [];
  const qualifiers = [];
  for (const segment of lowerSegments) {
    if (segment === 'red' && base === 'Vino') { push(attached, 'tinto'); continue; }
    if (segment === 'white' && base === 'Vino') { push(attached, 'blanco'); continue; }
    if (segment === 'rose' && base === 'Vino') { push(attached, 'rosado'); continue; }
    if (segment === 'fruit flavored') { push(attached, 'saborizada'); continue; }
    if (segment === 'lemon' && base.startsWith('Té')) { push(attached, 'con limón'); continue; }
    if (segment === 'lemon-flavored') { push(attached, 'sabor limón'); continue; }
    if (segment === 'diet') { push(qualifiers, 'sin azúcar'); continue; }
    if (segment === 'half the caffeine') { push(qualifiers, 'con la mitad de cafeína'); continue; }
    if (segment === 'decaffeinated') { push(attached, 'descafeinado'); continue; }
    if (segment === 'instant') { push(attached, 'instantáneo'); continue; }
    if (segment === 'carbonated') { push(attached, 'carbonatado'); continue; }
    if (segment === 'non-carbonated') { push(attached, 'sin gas'); continue; }
    if (!Object.prototype.hasOwnProperty.call(QUALIFIERS, segment) || !QUALIFIERS[segment]) continue;
    const q = QUALIFIERS[segment];
    if (['descafeinado', 'instantáneo', 'en polvo', 'carbonatado', 'sin gas', 'embotellado', 'del grifo', 'saborizada'].includes(q)) push(attached, q);
    else push(qualifiers, q);
  }
  const states = translateStates(segments).filter((s) => s !== 'crudo');
  const name = assemble(base, attached, qualifiers, states);
  return { name: capitalize(name), gender: genderNumber(base).gender, base };
}

// ---- API ------------------------------------------------------------------

const MEAT_KEYS = new Set(Object.keys(MEAT_HEADS));
const FISH_HEADS = new Set(['fish', 'mollusks', 'crustaceans', 'salmon', 'tuna', 'cod', 'trout', 'shrimp', 'crab', 'oyster', 'clam', 'scallop', 'lobster', 'mussel', 'squid', 'octopus', 'sardines', 'mackerel', 'herring', 'catfish', 'tilapia', 'halibut', 'pollock', 'bass', 'perch', 'pike', 'sturgeon', 'eel', 'anchovy', 'carp', 'shark', 'swordfish', 'snapper', 'grouper', 'flounder', 'sole', 'whitefish', 'roe', 'caviar', 'abalone', 'conch', 'whelk', 'cuttlefish', 'jellyfish', 'snail']);
const CHEESE_HEADS = new Set(['cheese', 'cheese food', 'cheese spread', 'cheese product', 'cheese substitute', 'imitation cheese', 'parmesan cheese topping']);
const MILK_HEADS = new Set(['milk', 'milk substitutes', 'soymilk', 'soymilk (all flavors)']);
const YOGURT_HEADS = new Set(['yogurt', 'tofu yogurt']);
const CREAM_HEADS = new Set(['cream', 'sour cream', 'cream substitute', 'whipped cream substitute', 'whipped topping', 'dessert topping', 'sour dressing']);
const BUTTER_HEADS = new Set(['butter', 'butter replacement', 'butter oil']);
const EGG_HEADS = new Set(['egg', 'eggs', 'egg substitute']);
const SPICE_HEADS = new Set(['spices']);
const BEVERAGE_CATEGORIES = new Set(['Beverages']);
const GRAIN_CATEGORIES = new Set(['Cereal Grains and Pasta']);
const LEGUME_CATEGORIES = new Set(['Legumes and Legume Products']);
const NUT_CATEGORIES = new Set(['Nut and Seed Products']);
const FAT_CATEGORIES = new Set(['Fats and Oils']);
const PRODUCE_CATEGORIES = new Set(['Vegetables and Vegetable Products', 'Fruits and Fruit Juices']);
const MEAT_CATEGORIES = new Set(['Beef Products', 'Pork Products', 'Poultry Products', 'Lamb, Veal, and Game Products']);
const FISH_CATEGORIES = new Set(['Finfish and Shellfish Products']);

/**
 * Traduce una descripción USDA a un nombre legible en español.
 * @param {string} description Descripción original en inglés.
 * @param {string} [category] Categoría USDA (en inglés).
 * @returns {string}
 */
export function translateFoodName(description, category = '') {
  if (!description) return 'Alimento';
  if (isBrandLike(description)) return capitalize(clean(description).split(',')[0]);

  const parts = splitDescription(description);
  if (parts.length === 0) return 'Alimento';
  const head = parts[0];
  const segments = parts.slice(1);
  const headKey = normalizeKey(head);

  let result;
  if (MEAT_KEYS.has(headKey)) {
    result = composeMeat(head, segments, MEAT_HEADS[headKey]);
  } else if (FISH_HEADS.has(headKey) || FISH_CATEGORIES.has(category)) {
    result = composeFish(head, segments);
  } else if (CHEESE_HEADS.has(headKey)) {
    result = composeCheese(head, segments);
  } else if (MILK_HEADS.has(headKey)) {
    result = composeMilk(head, segments);
  } else if (YOGURT_HEADS.has(headKey)) {
    result = composeYogurt(head, segments);
  } else if (CREAM_HEADS.has(headKey)) {
    result = composeCream(head, segments);
  } else if (BUTTER_HEADS.has(headKey)) {
    result = composeButter(head, segments);
  } else if (EGG_HEADS.has(headKey)) {
    result = composeEgg(head, segments);
  } else if (SPICE_HEADS.has(headKey) || category === 'Spices and Herbs') {
    result = composeSpice(head, segments);
  } else if (BEVERAGE_CATEGORIES.has(category) || ['beverages', 'beverage', 'water', 'coffee', 'tea', 'alcoholic beverage', 'alcoholic beverages', 'carbonated beverage'].includes(headKey)) {
    result = composeBeverage(head, segments);
  } else if (GRAIN_CATEGORIES.has(category)) {
    result = composeGrain(head, segments);
  } else if (LEGUME_CATEGORIES.has(category)) {
    result = composeLegume(head, segments);
  } else if (NUT_CATEGORIES.has(category)) {
    result = composeNut(head, segments);
  } else if (FAT_CATEGORIES.has(category)) {
    result = composeFat(head, segments);
  } else if (PRODUCE_CATEGORIES.has(category)) {
    result = composeProduce(head, segments);
  } else if (MEAT_CATEGORIES.has(category)) {
    const info = MEAT_HEADS[headKey] || { animal: 'carne', article: 'de', gender: 'f' };
    result = composeMeat(head, segments, info);
  } else {
    const base = translateSimpleHead(head) || capitalize(clean(head));
    const states = translateStates(segments).map((s) => agree(s, base));
    const name = [base, ...states].filter(Boolean).join(', ');
    result = { name: capitalize(name), gender: genderNumber(base).gender, base };
  }

  let name = polishName(result.name);
  if (!name) name = capitalize(clean(description).split(',')[0]);
  return name;
}

export { HEAD_ES, MEAT_HEADS, CUTS, STATES, QUALIFIERS, FISH_SPECIES, isBrandLike };
