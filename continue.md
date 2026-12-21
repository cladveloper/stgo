# Continue — relevo de la sesión del 2026-12-21 (Santiago Centro)

Este documento es el punto de partida del agente que retome el trabajo. Léelo completo antes de tocar nada.
Lo escribió el orquestador de una sesión con 4 sesiones paralelas y 2 subagentes. El detalle por área está en
[`docs/sesiones/2026-12-21-reportes-finales.md`](docs/sesiones/2026-12-21-reportes-finales.md); la versión anterior de este archivo (historial de pausas y fases antiguas) quedó en
[`docs/sesiones/2026-12-21-continue-anterior.md`](docs/sesiones/2026-12-21-continue-anterior.md).

**Orden de lectura:** 1 → 2 → 3 (obligatorios) → 5 (qué hacer) → 4 (trampas del área que vayas a tocar).

---

## 1. Estado en que queda el proyecto

- El juego abre y se juega: `open -na "$HOME/Applications/Godot_4.3.app" --args --path /Users/claudio/Development/stgo`.
- **Todo lo de hoy está en git y subido** (commit `4893621` en `main`, github.com/cladveloper/stgo, repositorio público). `screenshots/`, `.venv/` y `referencias/` quedan fuera por `.gitignore`: las capturas citadas en este documento existen solo en el disco local. Antes de editar: `git status` y `git pull`; commits propios y chicos; sin push salvo que el usuario lo pida.
- Todas las sesiones quedaron detenidas, sin archivos a medio escribir y sin Godot corriendo.
- El mundo: red vial desde OSM (215 tramos conducibles, 58 manzanas), La Moneda + Barrio Cívico, eje Alameda con bandejón, Plaza de Armas con arboleda densa, Catedral, U. de Chile, Torre Entel, 34 vehículos (20 modelos), carabineros (12 variantes + Guardia de Palacio), ranas y ratas, mobiliario urbano, barrera visible en el límite del mapa, iluminación "Santiago azul".

### Última medición independiente

<!-- ESTADO-MEDIDO -->
Auditoría final del verificador (corrida de las 20:11, posterior al último cambio de `scripts/world`, 20:09), sin errores de script. Log: [`docs/sesiones/2026-12-21-auditoria-final-log.txt`](docs/sesiones/2026-12-21-auditoria-final-log.txt); tabla histórica: [`docs/sesiones/2026-12-21-auditoria-informe.md`](docs/sesiones/2026-12-21-auditoria-informe.md).

| Chequeo | Resultado | Detalle |
|---|---|---|
| C1, C2, C3, C4 | PASA | 0 de 58 manzanas con problemas |
| A1a–d | PASA | 215 tramos, 1 componente |
| A2, A4 | PASA | |
| A3 | **FALLA menor** | 4 edificios fuera de huella (EdificiosOSM#11 desfase 2,2 m; #15 3,3°; #22 IoU 0,74 y 9,2°; EdificiosPatrimoniales#11 5,7°). 4 solapes de cornisa: Torre Plaza de Armas × Patrimoniales#9 6 m² en (155.5, −407.5); MOP × OSM#13 4 m² en (46.5, 215.5); Catedral × Arzobispal 3 m² en (156.5, −324.5); Portal Fernández Concha × Patrimoniales#10 2 m² |
| A5 | PASA con excepción | Solo `SuperdeportivoSpawn` (−65.7, 147.9) |
| A6 | **FALLA** | Pozos del CCLM: oriente x 0..4, z 322 (escalones 0,16 / 0,32 / 0,48 m; cuerpo alto: `SidewalkCollisions`); poniente x −78..−80, z 332 (0,32 y 0,48 m). 0 colisiones invisibles; 0 de 236 caminantes trabados en bordes bajos |
| `world_precision.sh --no-shots` | OK | conectividad 1, superposiciones 0, colisiones 0, invasiones 0, z-fighting 0, letreros 135 (0 mal orientados) |
| FPS | 59,5–60 | 4 vistas, 1 467–3 413 draw calls, máquina libre; mínimo manejando 58,6 |

Barrera del límite: los caminantes chocan contra la barrera visible; la cara visible coincide con la colisión en la base (se retira 0,15 m a 0,85 m de altura por el perfil trapecial). Sobre 0,85 m la colisión sigue siendo invisible hasta 16 m (un doble salto chocaría contra el aire; no probado). 16 de 39 cruces calzada-borde con cierre a franjas confirmado; los otros 23 sin evidencia (límite de muestra del volcado), no vistos. Resto del recorte: 3 triángulos de `MarkingsWhite` fuera del muro sur en (386.7, 586–588).

**No verificado por nadie:** buses doblando y tráfico en movimiento; carabineros caminando; Sagrario (captura tapada por árboles); pozo del CCLM y Plaza de la Constitución en detalle; doble salto contra la barrera; el golpe con el botón real; `capture.sh` (87 pruebas de juego) no se puede correr aún; export / regresión global de la biblioteca.
<!-- /ESTADO-MEDIDO -->

### Preferencias y decisiones del usuario (vigentes; no re-preguntar)

| Tema | Decisión |
|---|---|
| Luz | "Santiago es bien azul": cielo azul intenso y sombras frías son intencionales. Perfil `cinematic` aprobado ("me encanta"). También le gustan el cielo rosado y la golden hour (`atardecer_rosado`, `golden_hour` ya existen). Corregir quemado, nunca neutralizar el azul. |
| Plaza de Armas | Vegetación densa: "uno cuando está ahí ni ve nada a su alrededor de tanto árbol". No despejar vistas. |
| Vehículos | Restyling "2026" **descartado por ahora** ("déjalos como están, otro día lo veremos bien"). Código latente apagado (`"modern": false`). |
| Soleras y autos | La solera **no** debe frenar a los autos ("está bien que no pierdan velocidad"). |
| Carabineros | Familia de 12 aprobada. Solo atacan si son atacados. Las ranas corren cuando las atacan. |
| Reloj día/noche | Lo quiere, **otro día** (diseño en 5, P2-1). No implementar sin que lo pida. |
| Publicación | Todo local: HTML en el repo, nada publicado. Sin commit ni push salvo que lo pida. |
| Ritmo | Pidió varias veces rapidez y, al final, **decisiones de cierre, no de mejora**: hacer lo imprescindible, anotar el resto. |
| RAM | Le molesta que haya instancias de Godot abiertas mientras prueba el juego. Ver 2.2. |

### Decisiones del usuario al cierre (2026-12-21; ya tomadas, ejecutar)

| Tema | Decisión | Qué hacer |
|---|---|---|
| Empujar NPC | **Sí, el jugador puede empujar.** El usuario escribió "ranas"; la pregunta era por las ratas que lo rodean en las esquinas (`alley_corners`). Aplicarlo a ranas y ratas; confirmar con él si los carabineros también. | P1-11 |
| Manzanas vacías (norte y franja hasta el límite) | **Sí, rellenar con edificios genéricos sobre huellas OSM**, excepto los edificios que el usuario pedirá hacer aparte. Preguntarle cuáles son antes de rellenar esas manzanas. | P1-6 |
| Ferrari en el punto de inicio (`SuperdeportivoSpawn` en `vehicle_spawner.gd`) | **Lo puso el usuario; "funciona por mientras".** No tocar; es excepción aceptada de A5. | — |
| Calle "Plaza de Armas" (way 149899922) | **Calzada de adoquín, "bien bonito".** Queda como calzada (no peatonal); cuidar que el adoquín se vea bien (hoy sin captura a nivel de calle). | P1-5 |
| Sagrario delante de la Catedral | **Sí, recortarlo** para que no tape el frente de la Catedral. | P1-4 |

### Decisiones abiertas (preguntar al usuario; no decidir solo)

1. Barrera del límite del mapa: se instaló por defecto (barrera de hormigón + cierre a franjas) porque no eligió entre barrera / mover el muro / aviso en pantalla. No respondió al cierre; falta su visto bueno.
2. Los cambios de las 14:59 en `add_indexed` (`road_network_generator.gd`) y en `npc_spawner.gd` llegaron junto con el Ferrari; se asume que también son del usuario, sin confirmar.
3. ¿Qué edificios pedirá hacer aparte? (para no rellenar esas manzanas con genéricos).

---

## 2. Procedimientos (seguirlos al pie de la letra)

### 2.1 Antes de empezar cualquier tarea
1. Leer `AGENTS.md`, `docs/AGENT_WORKFLOW.md`, `docs/ART_DIRECTION.md` y el pipeline del área. Cargar las skills que apliquen (`.claude/skills/`).
2. `python3 tools/asset_pipeline/assetctl.py search <texto>` antes de crear cualquier asset.
3. Ver quién más está trabajando (otras sesiones) y avisar qué archivos vas a tocar. Archivos compartidos: reemplazos puntuales, nunca reescribirlos.

### 2.2 Godot: una sola instancia, siempre con candado
- **Nunca llamar al binario de Godot directo.** Usar solo estas herramientas, que toman el candado (`$TMPDIR/stgo-godot.lock`) y hacen fila por orden de llegada (`$TMPDIR/stgo-godot.queue`):

| Para | Comando | Duración aprox. |
|---|---|---|
| Auditoría del mundo (calles, suelo, edificios, actores, transitabilidad) | `tools/qa/audit_world.sh [--no-shots] [--shots=<filtro>] [--curb] [--no-walk]` → 0 PASA, 1 FALLA, 3 INVÁLIDA (repetir) | 2–5 min |
| Validador de edificios y precisión | `tools/qa/world_precision.sh [--no-shots] [--only=<prefijo>]` | 2–5 min |
| Script de verificación propio | `tools/qa/run_script.sh <script.gd> '<marca_fin>' [seg] [--window]` (el script imprime la marca y llama `quit()`) | según script |
| Capturas del borde del mapa | `tools/qa/border_shots.sh` | 1–2 min |
| Render de inspección de un asset | `tools/qa/studio.sh <png> --asset=<id>` | < 1 min |
| Exportar / QA / validar / regresión | `assetctl export <id>…`, `qa`, `validate`, `regress`, `baseline <id>`, `drive` | variable |
| Sintaxis de `.gd` | `tools/qa/check_scripts.sh <archivo>` — **solo los archivos tocados**; abre un Godot por archivo y **no toma candado** | 5 s por archivo |

- `tools/qa/capture.sh` (87 pruebas de juego) **no se puede usar todavía**: `scripts/tools/capture.gd` busca nodos del mapa antiguo (`Iglesia`, `DummyA`). Ver P1-7.
- Para script propio sin wrapper: `PID=$!` inmediatamente después de lanzar en segundo plano; el candado mata `$PID` si el script muere (probado con un proceso de reemplazo, no con Godot real). macOS no tiene `timeout`: usar un lazo `kill -0` y `kill`.
- Si ves un Godot que no es tuyo: no lo mates; avisa al usuario o a la sesión dueña. Ver procesos: `pgrep -fl Godot`.
- No medir FPS con carga de máquina > ~10 (`uptime`) ni con la ventana tapada o sin foco: macOS estrangula el proceso y los números y la física no valen.
- Definir `SHOT_DIR=screenshots` en scripts de captura propios; sin él los PNG caen en la raíz del repo.

### 2.3 Cuando el usuario dice "pausa" o quiere probar el juego
1. Mandar a todas las sesiones: **"ALTO TOTAL A GODOT: no lanzar Godot, no editar, no correr revisiones de sintaxis; confirmar qué quedó a medio escribir"**. No pedir "verifica antes de parar": eso abre más instancias (pasó, y el usuario se quejó).
2. Esperar confirmaciones; `pgrep -fl Godot` debe quedar vacío; `rmdir "$TMPDIR/stgo-godot.lock"` si quedó.
3. Abrir el juego con `open -na "$HOME/Applications/Godot_4.3.app" --args --path /Users/claudio/Development/stgo`. Un Godot lanzado como hijo del shell de la herramienta (con `nohup` o `&`) muere al terminar el comando.
4. No reanudar hasta que el usuario lo diga.

### 2.4 Cambiar algo del mundo (edificios, calles, mobiliario, vegetación)
1. Editar con reemplazos puntuales.
2. `tools/qa/check_scripts.sh <archivos tocados>`.
3. `tools/qa/world_precision.sh --no-shots` **y** `tools/qa/audit_world.sh --no-shots`. Las dos: no miden lo mismo (el validador usa las huellas registradas; la auditoría rasteriza la geometría real). Varias correcciones pasaron el primero y fallaron en la segunda.
4. Captura a altura de persona (1,7 m) del lugar cambiado y **abrirla** (Read) antes de reportar. "Pasa el validador" no es "se ve bien".
5. Anotar en `docs/CHANGELOG.md`.

### 2.5 Regenerar la red vial
1. `python3 -m venv .venv && .venv/bin/pip install "shapely>=2.1"` (una vez; `.venv/` está en `.gitignore`).
2. `.venv/bin/python tools/osm/fetch_santiago_centro.py` → reescribe `data/osm/santiago_centro.json` (usa la caché `santiago_centro_raw.json`; `--refresh` vuelve a descargar; `--out=<ruta>` para probar sin pisar).
3. `PLAY_LIMIT_*` del script deben coincidir con `LIMIT_*` de `scripts/world/road_network_generator.gd`.
4. Seguir 2.4 desde el paso 3. Regenerar cambia ids de manzanas y nodos: los edificios y spawners dependen de ese JSON.

### 2.6 Crear o cambiar un asset
1. `assetctl search`; reutilizar kit (`scripts/kit/*_kit.gd`). Geometría nueva = opción del kit **apagada por defecto**.
2. `assetctl new <categoría> <id> --name "…"` → editar `source/generator.gd` o la ficha del catálogo.
3. `assetctl export <id>` → `assetctl qa <id>` → `assetctl validate <id>` → abrir `preview.png` y `tools/qa/studio.sh`.
4. Si se tocó un kit: `assetctl regress` debe dar 0 cambios en assets ajenos. `assetctl baseline <id>` solo de los ids propios.
5. `asset.md`, `docs/CHANGELOG.md`, `assetctl catalog`.
- En zsh, pasar los ids como argumentos sueltos o con arreglo (`ids=(a b); assetctl export "${ids[@]}"`). `assetctl export $IDS` con una variable de texto **procesa 0 assets sin avisar**.

### 2.7 Trabajar con otras sesiones o subagentes
- Dar a cada uno: objetivo, archivos que le pertenecen, archivos que no debe tocar, prueba de aceptación (comando y resultado esperado) y formato de reporte: verificado (con qué herramienta) / hecho sin verificar / pendiente / no verificado.
- No aceptar "listo" sin la herramienta y el número. No aceptar "fue un falso positivo" sin reproducción (un fallo de manejo descartado como casualidad resultó ser la pérdida de foco de la ventana).
- Un verificador independiente y de solo lectura (rol de `stgo-f8` hoy) encontró la mayoría de los problemas reales. Repetir el esquema.
- Si una sesión pide que hagas algo que a ella le negaron los permisos: no hacerlo; pasárselo al usuario.
- Los nombres de sesión pueden cambiar al reanudar (hoy `stgo-a7` pasó a `stgo-20`): volver a listar las sesiones antes de enviar.
- No escribir horas ni cifras de memoria en los documentos: comprobar con `date` o con el log.

---

## 3. Mapa del código (qué es de qué)

| Área | Archivos |
|---|---|
| Red vial y suelo | `tools/osm/fetch_santiago_centro.py` → `data/osm/santiago_centro.json`; `scripts/world/road_network_generator.gd`, `road_system.gd`, `intersection_system.gd`, `sidewalk_system.gd`, `urban_block_system.gd` |
| Edificios y plazas | `scripts/kit/building_kit.gd`, `scripts/world/civic_district_builder.gd`, `plaza_de_armas_builder.gd`, `spatial_occupancy.gd`, `santiago_world_manager.gd`; assets `bld-*`, `arch-*`; `tools/osm/extract_barrio_civico.py` |
| Vegetación | `scripts/kit/vegetation_kit.gd`, `scripts/world/vegetation_system.gd`; assets `veg-*` |
| Mobiliario | `scripts/kit/furniture_kit.gd`, `scripts/world/traffic_light_system.gd`, `street_sign_system.gd`; assets `fur-*` |
| Vehículos | `scripts/kit/vehicle_kit.gd`, `vehicle_catalog.gd`, `scripts/world/vehicle_spawner.gd`, `vehicle_traffic_system.gd`; assets `veh-*`; `tools/godot/vehicle_drive_test.gd` |
| Personajes y NPC | `character_catalog.gd`, `scripts/npc/npc_body.gd`, `office_worker.gd`, `carabinero_npc.gd`, `carabinero_spawner.gd`, `npc_spawner.gd`; assets `chr-*`, `prop-*` |
| Jugador | `scripts/player.gd` |
| Luz y cielo | `scripts/lighting/lighting_presets.gd`, `lighting_rig.gd`, `shaders/sky.gdshader`; `docs/LIGHTING.md` |
| Verificación | `tools/qa/audit_world.sh` + `tools/godot/audit_world.gd` + `tools/qa/audit_world.py`; `tools/qa/world_precision.sh` + `tools/godot/validate_world_precision.gd`; `tools/qa/run_script.sh`; `tools/qa/border_shots.sh`; scripts sueltos de la sesión en `tools/godot/sesion-2026-12-21/` |
| Candado | `tools/qa/godot_lock.sh`; `run_godot` en `tools/asset_pipeline/assetctl.py` |

Respaldos: `respaldos/2026-12-21-red-vial-etapas.tar.gz` (red vial antes de cada etapa de hoy); `scripts/legacy/vehicle_spawner_antes_flota.gd.txt` y `vehicle_traffic_system_antes_flota.gd.txt`.

Qué mide la auditoría (`audit_world.sh`): **C1** suelo visible desde arriba (caras bien orientadas) · **C2** manzanas con suelo y polígonos válidos · **C3** sin z-fighting en la capa de suelo · **C4** nada elevado sobre la calzada · **A1a–d** vías reales, sin duplicadas, cruces con nodo, red conexa · **A2** jerarquía de alturas · **A3** edificios en su huella OSM y sin solapes · **A4** volúmenes, props, árboles y personas fuera de la calzada · **A5** vehículos y personajes bien ubicados · **A6** transitabilidad (escalones, colisiones invisibles, caminantes trabados).

Jerarquía de alturas (A2; no cambiar sin revisar todo): base 0,00 · asfalto 0,02 · intersecciones 0,024 · demarcación 0,034 · veredas y explanadas 0,14 · dibujos de pavimento, lotes y tope de solera 0,145 · prados 0,18–0,22 · borde de espejos de agua 0,35 (superficie 0,28).

---

## 4. Lecciones de la sesión (trampas que un agente nuevo repetiría)

### Generales
- **Verificar es cargar en Godot y mirar**, no pasar la sintaxis. Varias veces hubo código "terminado" que nunca se había cargado.
- **Luz contra material:** fachadas que se veían blancas no tenían albedo malo; era sobreexposición. Medir el albedo antes de culpar a un asset.
- **Arreglar una cosa destapa otra:** al corregir las caras invertidas del suelo (C1), las láminas de colisión de las veredas (0,14–0,145 m) empezaron a colisionar y el jugador quedó trabado en las soleras. La cápsula (r = 0,35) toca el borde con una normal a ~54°, y con `floor_max_angle` de 45° eso es una pared. Arreglo: 60° en `scripts/player.gd`; fórmula según el radio en `scripts/npc/npc_body.gd`. Tras un cambio de geometría de suelo, probar caminar.
- Coordenadas: x = este, z = sur (z más negativo = más al norte). Frente de los assets hacia +Z; vehículos con conductor en +X. La calle Catedral está en z ≈ −362, al norte de la plaza.
- Un mensaje a otra sesión no es una orden cumplida: esperar el reporte.

### Red vial
- Los `node_ids` del JSON son **float**: comparar con `int()`.
- Los segmentos tienen puntos intermedios (ids negativos) y subtramos cortos: muestrear por largo de arco de la polilínea completa.
- El borde exterior de `sidewalk_polygon` no siempre da a la calzada (plazas, paseos): comprobar `road_system.signed_distance_to_road(p) < 1`.
- Caras inferiores de piezas apoyadas en el suelo (postes, tablones) hacen fallar C1 y C3: no generarlas.
- Recortar el dibujo no es recortar la red: `roads` (datos de tráfico) no se recortó en el límite del mapa a propósito.

### Edificios
- Registrar en `SpatialOccupancy` exactamente la huella construida (misma simplificación y mismo recorte), después de `split_party`; cornisas con `BK.envelope` (0,65 m).
- `split_party` / `party_edges` son índices sobre el polígono ya partido: pasar `"simplify": false` al generador.
- Escalar un `arch-` de forma no uniforme cambia la altura real: calcularla (el campanario decía "≈ 44 m" y medía 37,6).
- Toda caída de más de 0,17 m necesita baranda con colisión, incluidas las esquinas de las entradas (los peldaños de 0,16 m sí se suben).
- `voladizos_sobre_vecino` es informativa; la señal de solape real es `cornisa_contra_cornisa` y el A3 de la auditoría.

### Vehículos y tráfico
- Chequeos de "vehículo adelante": usar distancia a lo largo y desvío lateral, no distancia + ángulo (un auto estacionado en la pista vecina detenía un bus para siempre). El centro del bus está 6 m detrás de su frente.
- Las pruebas de manejo con ventana pierden las teclas "presionadas" si la ventana pierde el foco: re-afirmar la entrada en cada `physics_frame` (ya hecho en `vehicle_drive_test.gd`).
- Kit: opción nueva apagada por defecto; `regress` con 0 cambios; headroom ≥ 1,45; colisión desde clearance + 0,1.
- Puntos de spawn de prueba: un carril sin vehículos en 9 m (los estacionados bloquean).

### Personajes y NPC
- Familias: `VARIANT_COUNT` literal en el generador, variantes nuevas solo al final, `manifest.variants` al día (si no, `validate` da ERROR). El orden de variantes y de personajes jugables no cambia.
- `npc_body`: `_wanted` se pone en cero cada cuadro; la posición la fija el spawner después de `add_child` (leer `home` en el primer `_behave`, no en `_ready`).
- Nombres "Carabineros*" (patrullas, vehículos) chocan con "CarabineroN" (NPC) al buscar por nombre.
- No usar el peinado "bun" con gorra. La preview con luces encendidas suma materiales y puede pasar el límite de superficies del QA.

### Verificación
- La cámara del jugador y de los autos hace `make_current()` y le roba la cámara a los scripts de captura: reafirmar la cámara propia en cada cuadro y ocultar el HUD (ya hecho en `audit_world.gd`; copiar ese patrón en scripts nuevos).
- Capturas idénticas en una corrida = corrida inválida (la auditoría ya lo detecta por md5).
- Resultado INVÁLIDA (código 3) no es FALLA: repetir la corrida.

---

## 5. Pendientes, por prioridad

### P0 — Imprescindible (hacer primero)
1. ~~Respaldo en git~~: hecho (commit `4893621`, con push autorizado por el usuario).
2. **Confirmar con el usuario que ya no se queda trabado.** Su queja fue "de repente choco y no puedo seguir moviéndome". Causas tratadas: soleras (arreglado y verificado) y muros invisibles del límite (ahora con barrera visible). Causa conocida sin tratar: ratas que lo rodean (decidido: el jugador podrá empujarlas, P1-11).
3. **Caída sin protección en los pozos del CCLM (A6 en FALLA).** En `scripts/world/civic_district_builder.gd`, `_cclm_pit`, se agregaron tramos de baranda de vidrio (`PIT_RAIL_STUB = 2.0` m) en las esquinas de la entrada, y se ven en la captura, pero la auditoría sigue midiendo escalones de hasta 0,48 m en el pozo oriente (x 0..4, z 322) y en el poniente (x −78..−80, z 332). Hipótesis del verificador: la baranda no tiene colisión o no cubre ese tramo; otra posibilidad es que el sondeo (rayos cada 1 m) caiga sobre los peldaños de 0,16 × 0,377 m junto al borde. Pasos: (a) leer `_cclm_pit` y confirmar que cada tramo de baranda crea `CollisionShape3D` y qué x cubre; (b) comparar el hueco del suelo (`DEFAULT_GROUND_HOLES` en la red vial, `CCLM_PITS` en el builder) con el borde de la escalera: el cuerpo alto que se reporta es `SidewalkCollisions`, es decir, la vereda llega hasta el borde del pozo sin baranda; (c) extender la baranda con colisión a todo borde con caída > 0,17 m, dejando libre solo el ancho de la escalera; (d) `tools/qa/audit_world.sh --no-shots` hasta que A6 pase; (e) agregar una captura en (4, 1.7, 326) mirando a (0, −1, 316) y abrirla.
4. A3: los 4 solapes de cornisa y las 4 excepciones de huella (ver tabla de la sección 1). Las excepciones de huella se documentan en `docs/WORLD_DESIGN.md` con la causa (están en el reporte de edificios); los solapes se corrigen en `split_party` / `_place_singular`.

### P1 — Importante, siguiente sesión
1. **Buses doblando**: nunca se vio a un bus girar en un cruce real, y hubo vehículos "quietos" en corridas no válidas. Procedimiento en el reporte de vehículos (pendiente 2): `tools/qa/run_script.sh tools/godot/sesion-2026-12-21/fleet_fps.gd '<marca>' 200 --window` con la ventana visible.
2. **Integración de la biblioteca** (no se hizo): `assetctl export` global (los previews mezclan la luz anterior y la nueva) → `qa` → `validate` → `regress` (lista ≈ 21 assets "nuevo, sin línea base" y cambios en `bld-entel-tower-01`, `bld-universidad-de-chile-01`, `bld-catedral-santiago-01`; revisar cada uno antes de `baseline`) → `assetctl catalog` → `tools/qa/contact_sheets.sh`. Es largo: correrlo sin otras sesiones usando Godot.
3. **Mobiliario fase 2**: pasar al kit las piezas que hoy viven en los builders de edificios (farol ornamental, bancas, torre de focos, kiosco, boca de Metro, garita, estatuas, pileta, Odeón, Km Cero, lucarna y baranda del CCLM). Pasos exactos en el reporte de personajes (pendiente 1) y de edificios (pendiente 3).
4. **Edificios**: **recortar el Sagrario** (decidido): sobresale 4 m al oriente del frente de la Catedral (x máx. 188,9 contra 184,9); en `plaza_de_armas_builder.gd`, `_buildings`, recortar su huella por el plano `x_local ≤ front_x` de la Catedral antes de `split_party`, registrar la huella recortada, y verificar con `world_precision.sh`, `audit_world.sh` (A3) y una captura a 1,7 m sin árboles delante. Además: cornisa Correo Central × Museo Histórico (10,2 m² según el validador); revisar capturas del Sagrario, Plaza de la Constitución y pozo del CCLM (cambiados sin mirar); `BUILDING_PIPELINE.md` línea 74 desactualizada. Detalle en el reporte de edificios.
5. **Red vial**: la calle "Plaza de Armas" queda como **calzada de adoquín y debe verse bonita** (decidido): tomar captura a nivel de calle de `StoneCarriageways` frente al Portal Fernández Concha y mejorar el dibujo del adoquín si se ve plano. Además: dibujo de baldosas en el bandejón de la Alameda (pavimento crema liso); `fit_paseo_widths` (`--fit-paseos`, desactivada: con percentil 20 aborta); adoquín, achurados y líneas de borde sin captura a nivel de calle; asfalto moteado azul/oliva de cerca (`shaders/lowpoly.gdshader` sobre colores oscuros).
6. **Rellenar manzanas vacías** (decidido): edificios genéricos sobre huellas OSM en la mitad norte y en la franja hasta el límite, reutilizando `bld-edificio-patrimonial-01` y el flujo de `EdificiosOSM` de `civic_district_builder.gd` (huella construida = huella registrada); preguntar antes al usuario qué edificios hará aparte y dejar esas manzanas libres; medir FPS después. **Límite del mapa**: la colisión sobre la barrera (de 0,85 a 16 m) es invisible: bajar el muro o probar el doble salto; borrar los 3 triángulos de `MarkingsWhite` en (386.7, 586–588); revisar los 23 cruces sin confirmar (lados norte y sur) con `tools/qa/border_shots.sh`; detrás de la barrera queda un plano gris vacío hasta el horizonte; las cuadras entre el centro y el borde no tienen edificios.
7. **`tools/qa/capture.sh`**: migrar `scripts/tools/capture.gd` (busca `Iglesia`, `DummyA`; `LOCO_STATES` ganó el clip `attention`) y recién entonces correr las 87 pruebas.
8. **Docs**: entrada de `_vehicle_ahead` en `docs/CHANGELOG.md`; lote de edificios en `CHANGELOG.md` y `BUILDING_PIPELINE.md`.
9. **Candado**: `tools/qa/kit_zfight.sh` corre Godot en primer plano (el aborto no lo mata) y `check_scripts.sh` no toma candado. Bajo riesgo si se usan con un archivo a la vez.
10. Sin verificar de personajes: rana agachada sin salida; golpe con el botón real del jugador; panel "Variantes" de `tools/asset-studio/studio.js` en un navegador. Decals viales (`dec-crosswalk-01`, `dec-road-arrow-01`, `dec-stop-line-01`) sin empezar.

11. **Empujar NPC** (decidido): hoy los NPC son `CharacterBody3D` (`scripts/npc/npc_body.gd`) y bloquean al jugador. Opción simple: en `scripts/player.gd`, tras `move_and_slide()`, recorrer `get_slide_collision(i)` y, si el colisionador es un NPC, sumarle velocidad horizontal en la dirección del empuje (el NPC ya integra `velocity` en su `_physics_process`). Verificar con un script por `tools/qa/run_script.sh`: jugador rodeado por 3 ratas en una esquina sale en < 0,5 s; y que los NPC empujados no terminan en la calzada ni dentro de edificios.

### P2 — Otro día (solo cuando el usuario lo pida)
1. **Reloj del juego con paso de cielos y luces, incluida la noche.**
   - Qué pide: que el tiempo avance por los cielos aprobados (día azul → golden hour → atardecer rosado → noche → amanecer) en vez de un perfil fijo.
   - Punto de partida: presets `cinematic`, `golden_hour`, `atardecer_rosado` en `scripts/lighting/lighting_presets.gd`; faltan `noche` y `amanecer`. `lighting_rig.gd` aplica un perfil fijo y solo pasa al cielo `zenith`, `horizon` y `cloud`.
   - Diseño sugerido: reloj (hora 0–24, velocidad configurable, pausable, fijable por flag para pruebas y para el exportador, que debe seguir con perfil fijo); interpolación continua entre presets vecinos (sol: elevación, azimut, color, energía; ambiente; niebla; tonemap; cielo).
   - Noche: cielo azul profundo, luna, ambiente frío y bajo pero jugable; encender luminarias, faroles, torres de focos, ventanas, semáforos y luces de vehículos (los `Headlights` / `BrakeLights` y emisivos ya existen); pocas luces reales y el resto emisivo (renderer Mobile).
   - Resolver junto con esto (toca el cielo, sin autorizar aún): abanico de triángulos en el cénit (`shaders/sky.gdshader`: facetear con `p = d.xz / (1.0 + d.y)` en vez de `(az, el)`); exponer `sky_mid_color`, `sky_golden_color`, `golden_strength`, `sun_glow` en el perfil; asfalto casi negro con sol bajo; reflejo azul eléctrico en vidrios (metallic 0,88 / roughness 0,07).
2. **Restyling de vehículos "2026"**: pedido original "se ven cuadrados, antiguos… contemporáneos, 2026"; prototipo Tesla aprobado "por ahora" y luego todo descartado. Cómo retomarlo: reporte de vehículos, pendiente 6. Antes/después en `screenshots/vehiculo_2026_antes_despues.png`.
3. Ideas: Bolsa de Comercio, Banco Central, Club de la Unión; buses con paradas programadas; peatones que respetan semáforos.
