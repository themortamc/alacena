#!/usr/bin/env bash
# Regenera todos los íconos (web y Android) desde un único dibujo. Requiere rsvg-convert.
# El primer plano adaptativo de Android repite el dibujo en res/drawable/ic_launcher_foreground.xml.
set -euo pipefail
cd "$(dirname "$0")/.."
DIBUJO='<circle cx="54" cy="54" r="26" fill="none" stroke="#FF9F0A" stroke-opacity=".28" stroke-width="9"/>
<path d="M54.00,28.00 A26,26 0 1 1 28.10,56.27" fill="none" stroke="#FF9F0A" stroke-width="9" stroke-linecap="round"/>
<path d="M60.45,23.68 L59.11,29.94 M68.07,26.38 L66.35,29.76 M74.74,30.96 L70.46,35.72 M80.00,37.12 L76.81,39.19 M83.48,44.42 L77.40,46.40 M84.96,52.38 L81.16,52.58 M84.32,60.45 L78.06,59.11 M81.62,68.07 L78.24,66.35 M77.04,74.74 L72.28,70.46 M70.88,80.00 L68.81,76.81 M63.58,83.48 L61.60,77.40 M55.62,84.96 L55.42,81.16 M47.55,84.32 L48.89,78.06 M39.93,81.62 L41.65,78.24 M33.26,77.04 L37.54,72.28 M28.00,70.88 L31.19,68.81 M24.52,63.58 L30.60,61.60" fill="none" stroke="#000" stroke-width="2"/>
<path d="M43,64 V45 L54,57 L65,45 V64" fill="none" stroke="#FFF" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"/>'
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
