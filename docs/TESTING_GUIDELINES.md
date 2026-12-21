# Guía de pruebas

Qué pruebas existen, cómo correrlas y cuándo. Qué exige cada una: [ASSET_QUALITY_STANDARDS.md](ASSET_QUALITY_STANDARDS.md).

## Preparación

Godot 4.3. Las herramientas lo buscan en la variable `GODOT` y, si no está, en `~/Applications/Godot_4.3.app/Contents/MacOS/Godot`.

```sh
export GODOT=/ruta/a/Godot.app/Contents/MacOS/Godot
```

Todas las pruebas que renderizan **abren una ventana** (no funcionan con `--headless`). Correr **una a la vez**: dos instancias de Godot compiten por la GPU y producen cuelgues y fallas de tiempo. Las herramientas del repositorio (`studio.sh`, `capture.sh`, `assetctl.py export|qa|drive`) toman solas un **candado** (`tools/qa/godot_lock.sh`) y hacen fila; no llamar a Godot directamente. La ventana del modo captura queda siempre encima: si otra ventana la tapa, macOS deja de dibujarla y la prueba se pega.

## Resumen

| Prueba | Comando | Qué cubre | Tiempo |
|---|---|---|---|
| Calidad de assets | `python3 tools/asset_pipeline/assetctl.py qa [id…]` | Geometría, rig, pesos, clips, contrato de vehículos, presupuestos → `qa.json` | ~30 s todo |
| Biblioteca | `python3 tools/asset_pipeline/assetctl.py validate [id…]` | Manifiestos, GLB, referencias, previews, informes | 1 s |
| Regresión | `python3 tools/asset_pipeline/assetctl.py regress [id…]` | Medidas contra `tools/qa/baseline.json` | 1 s |
| Conducción | `python3 tools/asset_pipeline/assetctl.py drive` | Los 11 vehículos, uno por uno: reposo, 0→50 km/h, frenado, radio de giro, inclinación, reversa y ángulo del remolque, contra rangos por clase | ~4 min |
| Sintaxis | `tools/qa/check_scripts.sh [archivos]` | Compila los `.gd` sin ventana | segundos |
| Juego | `tools/qa/capture.sh <tag>` | 87 pruebas con inputs simulados: movimiento, combate (livianos, fuertes y mixtos), personajes, ratas, vida (saludo, objetos, pestañeo, pelo), vehículos; FPS y capturas | ~5 min |
| Visual | `tools/qa/studio.sh <png> --asset=<id> …` y `tools/qa/contact_sheets.sh` | Renders de inspección (los mira una persona o agente) | 5 s c/u |

Todos devuelven código de salida distinto de 0 si fallan, salvo la prueba de juego (leer `gameplay: N/N PASS` en su salida).

## Qué correr según el cambio

| Cambio | Pruebas |
|---|---|
| Una ficha (personaje o vehículo) | render → `export <id>` → `qa <id>` → `validate <id>` → `regress` → `baseline <id>` |
| Un kit (`scripts/kit/*`, `scripts/mesh/*`) | render de familias → `export` de los assets afectados → `qa` (todos) → `regress` (revisar **cada** cambio) → juego |
| Animaciones | render de poses → `export anim-humanoid-locomotion-01` → `qa` → juego |
| Vehículos (kit, catálogo, presets, `scripts/vehicles/*`) | `qa` → `drive` → juego (pruebas V1–V14) |
| Jugador, combate, NPC | juego |
| Iluminación | juego (comparar capturas y FPS antes/después) |

## Calidad de assets (`tools/godot/asset_qa.gd`)

```sh
python3 tools/asset_pipeline/assetctl.py qa                      # todos los no deprecados
python3 tools/asset_pipeline/assetctl.py qa chr-bernardo-01 veh-bus-red-01
```

Construye cada asset con su generador, lo mide y escribe `asset-library/<cat>/<id>/qa.json` con `result`, `errors`, `warnings` y `metrics` (por variante en las familias). `validate` y `approve` leen ese informe.

Para agregar un chequeo: editar `_geometry`, `_character` o `_vehicle` en `asset_qa.gd`, agregar la fila a la tabla de [ASSET_QUALITY_STANDARDS.md](ASSET_QUALITY_STANDARDS.md) y comprobar que **falla cuando debe** (sembrar el defecto en una ficha, correr, deshacer).

## Regresión

```sh
python3 tools/asset_pipeline/assetctl.py regress            # compara
python3 tools/asset_pipeline/assetctl.py baseline <id>      # acepta el estado actual de un asset
python3 tools/asset_pipeline/assetctl.py baseline --prune   # quita de la línea base los assets eliminados o deprecados
```

La línea base se alimenta de `stats.json` y `qa.json`: correr `export` y `qa` antes de `regress`. Nunca actualizar la línea base "para que pase": primero entender cada diferencia.

## Pruebas de juego (modo captura)

```sh
$GODOT --path . -- --capture=mi-cambio                    # todo
$GODOT --path . -- --capture=mi-cambio --tests=vehicles   # solo vehículos
```

Imprime una línea `PASS` / `FAIL` por prueba y `gameplay: N/N PASS` al final; guarda `screenshots/<tag>_plaza.png`, `_personaje.png`, `_lateral.png`, `_anim.png`, `_hud.png` y `_fps.txt`. Si la ventana no se cierra sola al terminar, cerrarla. Código: `scripts/tools/capture.gd`.

| Serie | Cubre |
|---|---|
| M1–M13, combate | Estados de movimiento, combos, ataques contextuales, aterrizajes |
| H1–H11 | Golpes fuertes, combos mixtos, remates y contextos (agachado, aire, carrera) |
| P1–P6 | Cambio de personaje (Tab), ranas que caminan, rata que persigue, muere y reaparece; festejo |
| R1–R8 | Ratas: daño por arma, veloz, esquiva, pedrada, embestida, aguante, salto, grito |
| G1–G5 | Saludo de las ranas, uso de objetos, pestañeo, pelo dinámico, media vuelta |
| V1–V14 | Subir y bajar, aceleración, velocímetro, frenado, reversa, cámara, choque, derrape, HUD, audio |

Restricción del mundo para estas pruebas: la franja z = 58 (de x = -60 a +60) y la plaza frente a la iglesia deben estar despejadas.

## Pruebas visuales

```sh
tools/qa/studio.sh /tmp/x.png --asset=chr-eloisa-01                      # frente
tools/qa/studio.sh /tmp/x.png --asset=chr-eloisa-01 --yaw=200            # espalda
tools/qa/studio.sh /tmp/x.png --asset=chr-eloisa-01 --view=head          # cara
tools/qa/studio.sh /tmp/x.png --asset=chr-eloisa-01 --anim=walk --t=0.2 --yaw=-30
tools/qa/studio.sh /tmp/x.png --asset=chr-rat-zombie-01 --variants=0-9   # familia
tools/qa/studio.sh /tmp/x.png --asset=veh-taxi-old-01 --cam=34 --bg=light
tools/qa/studio.sh /tmp/x.png --asset=veh-taxi-old-01 --light=game       # con la luz del juego
tools/qa/contact_sheets.sh                                                # regenera docs/art/
```

Opciones completas en el encabezado de `tools/godot/studio.gd`. **Después de renderizar hay que abrir la imagen y mirarla**: ninguna prueba automática detecta una cara fea, un rótulo espejado o una capucha que parece pelo.

## Límites conocidos

- No hay comparación automática de imágenes (píxel a píxel): la regresión visual es por medidas más revisión humana de las hojas de contacto.
- Las pruebas de juego (V1–V14) conducen solo el sedán. Los demás vehículos se validan por contrato (`qa`) y con `drive` (suelo plano, sin obstáculos): eso prueba que funcionan, no que su manejo esté afinado.
- Vehículo nuevo: agregarlo a la lista `cases` de `tools/godot/vehicle_drive_test.gd`.
- El audio se verifica por frecuencia, no por cómo suena.
