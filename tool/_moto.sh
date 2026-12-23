# Define SERIAL y las funciones adb/root apuntando al Moto g23 (USB o Tailscale). Se usa con `source`.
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
