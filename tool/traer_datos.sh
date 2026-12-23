#!/usr/bin/env bash
# Trae lo registrado en el celu (comidas, pesos, agua y metas) y muestra un resumen por día.
# Queda en ~/.local/share/alacena-datos/datos.json, fuera del repo. No copia la clave de IA.
set -euo pipefail
cd "$(dirname "$0")/.."
source tool/_moto.sh
DESTINO="$HOME/.local/share/alacena-datos"
mkdir -p "$DESTINO"; chmod 700 "$DESTINO"
adb exec-out "su -c 'cat /data/data/dev.deskathon.alacena/shared_prefs/FlutterSharedPreferences.xml'" |
  python3 -I tool/resumen_datos.py "$DESTINO/datos.json"
