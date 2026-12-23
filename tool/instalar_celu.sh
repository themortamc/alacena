#!/usr/bin/env bash
# Compila e instala la app en el Moto g23 por ADB (USB o Tailscale).
# Reemplaza la versión anterior conservando los datos; si la firma no coincide
# (APK bajado de CI), desinstala y restaura el respaldo con root.
set -euo pipefail
cd "$(dirname "$0")/.."
PATH="$HOME/development/flutter/bin:$PATH"
# El Java del sistema es solo JRE: Gradle necesita un JDK 21 con javac.
for j in "$HOME"/.gradle/jdks/*-21-amd64-linux*/; do
  [ -x "$j/bin/javac" ] && export JAVA_HOME="${j%/}"
done
APP=dev.deskathon.alacena
APK=build/app/outputs/flutter-apk/app-release.apk
RESPALDOS="$HOME/.local/share/alacena-respaldos"

buscar_moto() {
  local s
  for s in $(adb devices | awk '$2=="device"{print $1}'); do
    [ "$(adb -s "$s" shell getprop ro.product.model </dev/null | tr -d '\r')" = "moto g23" ] && { echo "$s"; return 0; }
  done
  return 1
}
if ! SERIAL=$(buscar_moto); then
  adb connect "$(tailscale ip -4 moto-g23):5555" >/dev/null || true
  SERIAL=$(buscar_moto) || { echo "No encuentro el Moto por ADB (¿prendido y con Tailscale?)" >&2; exit 1; }
fi
adb() { command adb -s "$SERIAL" "$@"; }
root() { adb shell "su -c '$1'"; }

flutter build apk --release --target-platform android-arm64

TAR=""
if adb shell pm path "$APP" | grep -q package:; then
  mkdir -p "$RESPALDOS"; chmod 700 "$RESPALDOS"
  TAR="$RESPALDOS/$(date +%F_%H%M%S).tar"
  adb shell am force-stop "$APP"
  adb exec-out "su -c 'tar -C /data/data/$APP -cf - shared_prefs app_flutter'" > "$TAR"
  tar -tf "$TAR" | grep -q shared_prefs/ || { echo "El respaldo salió mal; no toco la app instalada" >&2; exit 1; }
fi

if ! SALIDA=$(adb install -r "$APK" 2>&1); then
  if [ -z "$TAR" ] || ! grep -q INSTALL_FAILED_UPDATE_INCOMPATIBLE <<<"$SALIDA"; then
    echo "$SALIDA" >&2; exit 1
  fi
  echo "Firma distinta: desinstalo y restauro los datos ($TAR)"
  adb uninstall "$APP"
  adb install "$APK"
  adb push "$TAR" /data/local/tmp/alacena.tar >/dev/null
  root "D=/data/data/$APP; U=\$(stat -c %u \$D); tar -C \$D -xf /data/local/tmp/alacena.tar && chown -R \$U:\$U \$D/shared_prefs \$D/app_flutter && restorecon -R \$D; rm /data/local/tmp/alacena.tar"
fi
adb shell dumpsys package "$APP" | grep -m1 lastUpdateTime
echo "Instalada: $(git rev-parse --abbrev-ref HEAD) $(git rev-parse --short HEAD)"
