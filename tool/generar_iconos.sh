#!/usr/bin/env bash
# Regenera todos los íconos (web y Android) desde un único dibujo. Requiere rsvg-convert.
# El primer plano adaptativo de Android repite el dibujo en res/drawable/ic_launcher_foreground.xml.
set -euo pipefail
cd "$(dirname "$0")/.."
DIBUJO='<circle cx="54" cy="54" r="25" fill="none" stroke="#FF9F0A" stroke-opacity=".28" stroke-width="8"/>
<path d="M54,29 A25,25 0 1 1 30.22,46.27" fill="none" stroke="#FF9F0A" stroke-width="8" stroke-linecap="round"/>
<path d="M48.5,41 V47 A5.5,5.5 0 0 0 59.5,47 V41 M54,41 V67" fill="none" stroke="#FFF" stroke-width="3.4" stroke-linecap="round"/>'
svg() { # $1 viewBox, $2 fondo
  echo "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"$1\">$2$DIBUJO</svg>"
}
REDONDO=$(svg "20 20 68 68" '<rect x="20" y="20" width="68" height="68" rx="16" fill="#000"/>')
LLENO=$(svg "9 9 90 90" '<rect width="108" height="108" fill="#000"/>')
png() { rsvg-convert -w "$2" -h "$2" -o "$3" <<<"$1"; }
png "$REDONDO" 64 web/favicon.png
for t in 192 512; do
  png "$REDONDO" $t web/icons/Icon-$t.png
  png "$LLENO" $t web/icons/Icon-maskable-$t.png
done
png "$LLENO" 180 web/icons/apple-touch-icon.png
RES=android/app/src/main/res
for d in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  png "$REDONDO" "${d#*:}" "$RES/mipmap-${d%:*}/ic_launcher.png"
done
