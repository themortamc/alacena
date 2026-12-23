"""Lee por stdin las SharedPreferences de la app, guarda los datos en JSON (argv[1]) y los resume por día."""
import json
import sys
import xml.etree.ElementTree as ET
from collections import defaultdict

CLAVES = {'comidas': 'alacena_meals_v1', 'pesos': 'alacena_weights_v1', 'agua_ml': 'alacena_hydration_v1', 'caminata_min': 'alacena_walking_v1',
          'fuerza_min': 'alacena_strength_v1', 'cardio_min': 'alacena_cardio_v1', 'metas': 'alacena_profile_v1'}


def leer(xml):
    prefs = {e.get('name'): e.text for e in ET.fromstring(xml) if e.tag == 'string'}
    return {k: json.loads(prefs.get('flutter.' + v) or 'null') for k, v in CLAVES.items()}


def resumen(d):
    comidas = defaultdict(list)
    for c in d['comidas'] or []:
        comidas[c['eatenAt'][:10]].append(c)
    pesos, agua, camina = d['pesos'] or {}, d['agua_ml'] or {}, d['caminata_min'] or {}
    fuerza, cardio = d['fuerza_min'] or {}, d['cardio_min'] or {}
    lineas = [f"Metas: {json.dumps(d['metas'], ensure_ascii=False)}"]
    for dia in sorted({*comidas, *pesos, *agua, *camina, *fuerza, *cardio}):
        cs = sorted(comidas[dia], key=lambda c: c['eatenAt'])
        t = {k: sum(c[k] for c in cs) for k in ('kcal', 'protein', 'carbs', 'fat')}
        lineas.append(f"\n{dia}: {t['kcal']} kcal · P {t['protein']} · C {t['carbs']} · G {t['fat']} · "
                      f"agua {agua.get(dia, 0)} · caminó {camina.get(dia, 0)} min · fuerza {fuerza.get(dia, 0)} min · cardio {cardio.get(dia, 0)} min · peso {pesos.get(dia, '-')}")
        lineas += [f"  {c['eatenAt'][11:16]} {c['name']}: {c['kcal']} kcal, P {c['protein']} C {c['carbs']} G {c['fat']}"
                   + (f" ({c['detail']})" if c.get('detail') else '') for c in cs]
    return '\n'.join(lineas)


if __name__ == '__main__':
    datos = leer(sys.stdin.read())
    with open(sys.argv[1], 'w') as f:
        json.dump(datos, f, ensure_ascii=False, indent=1)
    print(resumen(datos))
