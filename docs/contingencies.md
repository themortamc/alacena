# Contingencias — "si pasa X → haz Y"

## Desarrollo
| Si… | Entonces… |
|---|---|
| Un modelo en `lib/models/` aún no existe | Usa un mock local en tu carpeta con los mismos nombres; reemplaza cuando Natanael publique |
| Una pantalla de otro dueño no está lista | `main.dart`/navegación usa un placeholder ("Próximamente") en ese tab |
| Necesitas editar carpeta ajena | Pide en Discord; no edites (ver `ownership.md`) |
| Necesitas un paquete nuevo | Avisa en Discord; se coordina `pubspec.yaml` |
| Conflicto de Git en archivo ajeno | Detente, avisa al dueño |
| `flutter analyze` o `test` fallan por código ajeno | No lo arregles tú; avisa, y no pushees si es tu código el que falla |
| La IA de código propone tocar otra carpeta o `dart:io` | Recházalo y reformula citando `AGENTS.md` |

## Runtime / producto
| Si… | Entonces… |
|---|---|
| IA local no disponible (Web o sin modelo) | Orquestador pasa a nube |
| Sin internet o API key inválida | Fallback demo; UI avisa "resultado de demostración" |
| Cámara denegada o no disponible | Ofrecer elegir de galería; si no, usar foto de ejemplo |
| Imagen no analizable / respuesta JSON inválida | Mensaje de error accionable + botón "Reintentar" + opción mock |
| Sesión corrupta o login falla | Entrar como invitado |
| Resultado guardado corrupto | Se ignora y se empieza limpio (ya implementado) |
| Plato no está en catálogo y no hay IA | "No encontré ese plato" + sugerir platos parecidos del catálogo mock + permitir armar la lista de ingredientes a mano |
| Foto de ticket ilegible | Pedir otra foto o pasar a agregar a mano / catálogo |
| Escaneo detecta ingredientes mal | Pantalla de revisión editable antes de guardar |
| Fallo al guardar inventario (`shared_preferences`) | Reintentar; mantener en memoria y avisar al usuario |
| Hay que entregar sin datos de ejemplo | Apagar "Datos de ejemplo" en Perfil o compilar con `--dart-define=ALACENA_DEMO=false` |
| La IA tarda o no responde al buscar un plato | Timeout de 15 s → catálogo local con sugerencias |
| Datos vacíos | Estado vacío con acción clara (ej. "Escanear alacena") |

## Demo / entrega
| Si… | Entonces… |
|---|---|
| Falla el build del APK en CI | Revisar `apk.yml` (Java 21); mientras, usar la versión Web |
| Falla el deploy Web (Cloudflare) | Ejecutar local con `flutter run -d chrome` y APK de respaldo |
| Sin internet durante la demo | Modo demo/mock + video grabado (Starfire) |
| Falla la IA en vivo | Resultado guardado (`restoreLastResult`) o fallback demo |
| Falta tiempo | Priorizar: Home + captura + un resultado → luego Nutrición → Tips |

## Checklist previo a demo
- [ ] APK `ultima` instalado y probado en un celular real
- [ ] Web desplegada abre sin errores
- [ ] Flujo completo con mocks funciona sin internet
- [ ] Video de respaldo grabado
- [ ] Ninguna API key en el repo
