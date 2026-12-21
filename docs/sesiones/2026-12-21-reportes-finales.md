# Reportes finales de las sesiones del 2026-12-21

Texto de los reportes de cierre de cada sesión, tal como llegaron al orquestador (stgo-20).
El resumen, las prioridades y los procedimientos están en [`continue.md`](../../continue.md); esto es el detalle.

## Personajes, comportamiento y mobiliario (stgo-92)

### Hecho y verificado
1. `chr-carabinero-guard-01`: Guardia de Palacio, quepí, guerrera, terciado, botas de montar y carabina. Clip `attention` en `anim-humanoid-locomotion-01` + `LOCO_STATES`. Verificado con `assetctl qa/validate/regress` y `studio.sh`.
2. `chr-carabinero-01`: 12 variantes (`CARABINEROS` en `character_catalog.gd`), entre 3 066 y 3 594 triángulos, 2 superficies. `qa` 0 errores; `regress` sin cambios ajenos; renders `screenshots/carabineros_familia.png` y `carabineros_rostros.png`. Aprobada por el usuario.
3. `scripts/npc/carabinero_npc.gd` (GUARD / PATROL + partner / TRAFFIC; solo contraataca al jugador que lo golpea, con `take_damage`) y `scripts/npc/office_worker.gd` (las ranas huyen con `run`; las vecinas a ≤ 6 m también; no cruzan la calzada; se agachan si no tienen salida). Prueba sin ventana de 21 casos, 0 fallas; en el juego real, salud 100 → 92 tras el contraataque; 3 ranas reales huyen sin pisar la calzada (`run_script.sh` + `verify_posts.gd`).
4. `scripts/npc/carabinero_spawner.gd`, llamado desde `npc_spawner.spawn_all` (parámetros opcionales `occupancy` y `road_system`; `santiago_world_manager.gd:174` se los pasa). 27 carabineros, ninguno sobre la calzada. Guardias leídas del nodo del edificio: `CatedralMetropolitana` (fachada +X en `Catedral.DEFAULTS.front_x/axis_z`) y `UniversidadDeChile` (fachada +Z, a 26,8 m, abiertos 4,6 m por la estatua). Capturas `screenshots/carabineros_guardia_*.png`.
5. Biblioteca: `manifest.variants` (index, name, title, description) en `chr-frog-office-01`, `chr-rat-zombie-01` (+ weapon, ai), `chr-carabinero-01`, `prop-hand-objects-01` (12) y `prop-rat-weapons-01` (6). El exportador genera `renders/vNN-<nombre>.png` y la hoja `renders/variants.png`, que es el preview. `assetctl search` encuentra variantes y `validate` da ERROR si `variants` ≠ `VARIANT_COUNT`. `studio.js` tiene el panel "Variantes".
6. `scripts/kit/furniture_kit.gd` + `fur-traffic-light-01` (276 triángulos / 4 superficies), `fur-street-sign-01`, `fur-bus-stop-red-01` (168 / 4), `fur-street-lamp-01`, `fur-rubbish-bin-01` y `fur-flagpole-chile-01` (delega en `ChileanFlag.build_flagpole`, firma intacta). `traffic_light_system.gd` y `street_sign_system.gd` usan el kit. `qa/validate` 0, `studio.sh`, `audit_world --no-shots` (A4 y A5 pasan), capturas `mobiliario_*.png`.
7. Paraderos sobre la vereda (`street_sign_system._build_bus_stops` → `_nearest_curb`, `_width_to_lot`, `_fit_stop`): 22 (11 con refugio), todos en la franja entre solera y lote, frente a la calle. `run_script.sh` + captura `screenshots/paradero_vereda.png`. Esa corrida cargó `main.tscn` sin SCRIPT ERROR.
8. Soleras (arreglo en `player.gd` y `npc_body.gd`): 30 cruces calzada → vereda → calzada (2 en bandejón) para jugador, rana, rata y carabinero, sin trabarse; no suben a piletas ni bancas; la rata persigue de la calzada a la vereda.

### Hecho sin verificar
- El modo "agachada" de la rana sin salida (en la prueba ninguna quedó sin salida).
- El golpe con el botón real del jugador (siempre se simuló `take_hit` con el mismo diccionario de `player_combat_controller`).
- El panel "Variantes" de la galería en un navegador (solo `node --check`).
- `audit_world.sh` después del cambio de paraderos.
- `capture.sh` nunca se corrió. `assetctl catalog` sin correr.

### Pendientes
1. **Mobiliario fase 2** (piezas de los builders de edificios). Firma acordada: `KF.<pieza>(m: BK.Mesher, mats: Dictionary, xf: Transform3D)`, y dentro: `var old := m.xf; m.xf = m.xf * xf; …dibujar…; m.xf = old`.
   - Fuentes a copiar tal cual: `civic_district_builder.gd` → `figure()`, `statue()`, `equestrian()`, `ornamental_lamp()`, `round_fountain()`, `_cclm_pit()` (baranda de vidrio al final), bloque "Lucarnas" en `_build_ciudadania()`, garitas en `_spawn_guards()`; `plaza_de_armas_builder.gd` → `_monuments()` (Libertad Americana, Odeón, Km Cero), `_furniture()` (bancas, torres de focos, kioscos), `_metro_entrance()`.
   - Claves de `mats`: granite, granite_dark, curb, bronze, stone, iron, lamp, wood, kiosk, metro_red, dome, glass, rail_glass.
   - Pasos: (i) copiar cada pieza como función en `furniture_kit.gd`; (ii) por pieza, `assetctl new street-furniture fur-…-01` (o props / arch- según tamaño: props máx. 5 m y 600 triángulos; street-furniture máx. 8 m, 300 triángulos y 4 superficies; architecture-details 0,2–40 m, 1 500 triángulos, 8 superficies), con un generator que cree `BK.Mesher.new()`, arme `mats` con `LP.mat`, llame a `KF.x(m, mats, Transform3D())` y haga `m.commit(root, "Mesh")`; (iii) `export`, `qa`, `validate` y `baseline` de ese id; (iv) recién entonces reemplazar las llamadas en los builders.
2. Ratas que rodean al jugador en esquinas (`alley_corners`): espera decisión del usuario.

### Lecciones
- Para un script de verificación propio: `tools/qa/run_script.sh <script.gd> '<marca_fin>' <seg> [--window]`; el script debe imprimir la marca y llamar `quit()`. Corta solo con "SCRIPT ERROR" y siempre mata a Godot.
- Familias: `VARIANT_COUNT` literal en el generador, variantes nuevas solo al final y `manifest.variants` al día (si no, `validate` da ERROR). Variantes de una familia: al menos 3 ejes distintos.
- Personajes con `head.hat`: los mechones bajo la copa se filtran (`_hair`); no usar el peinado "bun" con gorra.
- Presupuestos de QA por categoría (`asset_qa.gd`: `BUDGET` y `SCALE`). La preview de un asset con luces encendidas suma materiales y puede pasar el límite de superficies.
- `npc_body`: `_wanted` se pone en cero cada cuadro; la posición la fija el spawner después de `add_child` (leer `home` en el primer `_behave`, no en `_ready`).
- Los nombres "Carabineros*" (patrullas) chocan con "CarabineroN" (NPC): filtrar con `substr(10).is_valid_int()`.
- El borde exterior de `sidewalk_polygon` no siempre da a la calzada (plazas, paseos): comprobar `road_system.signed_distance_to_road(cp) < 1`.
- `assetctl export` regenera `registry.json` y `registry.js` solo. `baseline <id>` toca solo ese id.

## Edificios, plazas y mundo (stgo-a1)

Árbol cargable: `tools/qa/world_precision.sh --no-shots` corre sin errores de script, `RESULTADO: OK`.

### Hecho y verificado
- `tools/qa/world_precision.sh` (completo 20:08 y `--no-shots` 20:11): colisiones_volumenes 0, objetos_dentro 0, invasiones_calzada 0, zfighting 0, superposiciones 0, letreros 135 / 0 mal orientados. fps_min_manejo 58,6–59,2, fps_arboleda 59,3–59,7 (carga media 4–8).
- Catedral (`asset-library/buildings/bld-catedral-santiago-01/source/generator.gd`): torres `arch-bell-tower-01` escaladas (1.82, 1.72, 1.82); antes 1.45 en vertical. La cruz queda a ≈ 44,5 m (OSM 44,25); colisión por torre: caja 8,2 × 27,5 × 9,1 a y 13,75. `assetctl export/qa/validate` 0 errores (aviso: 56 triángulos degenerados). Capturas `v5_catedral_frente/norte` revisadas.
- Validador (`tools/godot/validate_world_precision.gd`): flag `--only=<prefijo>` (implica `--shots-only`), p. ej. `tools/qa/world_precision.sh --only=v5_`; 6 capturas nuevas a 1,7 m (`v5_catedral_*`, `v5_constitucion_*`); métrica informativa `cornisa_contra_cornisa` (envolvente contra envolvente, solo área en el aire, ordenada por área) y `voladizos_sobre_vecino` ordenado por área.

### Hecho sin verificar visualmente (pasa el validador)
- **Baranda del pozo CCLM** (`scripts/world/civic_district_builder.gd`, `_cclm_pit`): el borde de entrada (sur) tiene tramos de baranda de vidrio con colisión de `PIT_RAIL_STUB = 2.0` m en cada esquina; la entrada queda al centro (≈ 4,2 m). Peldaños a `sz.x − 0.04` (antes 0.2). Sin captura. Si el escalón de 0,48 m en x 1..5, z 322 sigue apareciendo en A6: o es el muestreo del sondeo sobre peldaños de 0,16 × 0,377 m, o hay que subir `PIT_RAIL_STUB`.
- **Medianeras** (`split_party` en `civic_district_builder.gd`): segunda sonda a `2 × FACADE_PROTRUSION − 0.05 = 1.25` m; si el vecino está a menos, el tramo queda como medianera sin cornisa. `_landmark_circles` recorta con radio + 0.3 + 0.65 para que las cornisas no entren en la Entel. Con la métrica propia ninguno de los 5 pares de la auditoría aparece en el top 12; falta re-medir con la auditoría.
- **Sagrario** (`plaza_de_armas_builder.gd`, `_buildings`): edificios OSM con kind "church" salen con 2 niveles, `floor_h = max(4.5, h/2)` y sin balcones. Sin captura revisada.
- **Plaza de la Constitución** (`_build_constitucion`): anillo central de granito oscuro de 6,8 a 5,2 m, 32 segmentos, a `Y_JOINT`. Sin captura revisada.

### Pendientes
1. Cornisa Correo Central × Museo Histórico: 10,2 m² en (220, −418), el mayor de `cornisa_contra_cornisa`; más 13 pares de 1–2 m² en calles angostas. Los singulares se colocan en `_place_singular` con `split_party` contra `placed` (incluye al otro singular). Revisar si `bld-correo-central-01` (mansarda 3,4 m) o `bld-museo-historico-nacional-01` (arcada) usan `party_edges`; si el generador simplifica la huella después de `split_party`, los índices de medianera se desalinean (pasar `"simplify": false` y comprobar que el generador no re-simplifique). Correr `tools/qa/world_precision.sh --no-shots` y mirar la línea `cornisa_contra_cornisa`.
2. Excepciones de A3 por documentar en `docs/WORLD_DESIGN.md` (sección Validación), **después de re-medir**:
   - EdificiosOSM#11 (relation 15579684): desfase 2,2 m porque el recorte contra calzadas (1,0 m, END_ROUND) mueve el centroide.
   - EdificiosOSM#15: 4 huellas OSM fusionadas; el OBB gira 3,3°.
   - EdificiosOSM#22 (way 1152778939): franja de 25 × 8 m recortada por el círculo de la Entel; IoU 0,74, gira 9,2°.
   - Patrimonial#11 (way 1153267169 + relation 17174866): giro de 5,7° por el recorte.
3. Mobiliario: `furniture_kit.gd` no tiene equivalente de `ornamental_lamp` ni de las bancas `#9e6838` (`_bench`, y bancas OSM de `plaza_de_armas_builder.gd`). Agregar `ornamental_lamp_parts` y `bench_parts` al kit; luego reemplazar el cuerpo por `KF.append(batch, KF.x_parts(), xform)` y un único `KF.commit` por builder, sin cambiar posiciones ni el registro en occupancy.
4. Docs del lote (`docs/CHANGELOG.md`, `docs/BUILDING_PIPELINE.md`): bandejón (56 árboles, 27 luminarias, 24 bancas); pozos CCLM (26 peldaños de 0,16 m, tramos de baranda); 5 `arch-`; envelope / split_party con 2 sondas; círculos de hitos con vuelo; torres de la Catedral a 1.72; validador (`--only`, `v5_*`, `cornisa_contra_cornisa`). `BUILDING_PIPELINE.md` línea 74 dice "margen 0,4 m": hoy es 1,0 m, END_ROUND, con paseos peatonales.
5. El Sagrario sobresale 4 m al oriente del frente de la Catedral (OSM: x máx. 188,9 contra 184,9); se dejó según OSM. Si se quiere tapar: recortar por el plano `x_local ≤ front_x` de la Catedral en `_buildings`, antes de `split_party`.
6. Captura del pozo CCLM: agregar un SHOT en (4, 1.7, 326) → (0, −1, 316) y revisarla.

### Lecciones
- El validador de edificios (`world_precision.sh`) **no mide lo mismo** que la auditoría (`audit_world.sh`). Varias correcciones pasaron el primero y fallaron en el raster de la segunda. Las huellas registradas deben ser exactamente las construidas: misma simplificación y mismo recorte. Usar `BK.envelope` para las cornisas (0,65 m) y registrar después de `split_party`.
- `split_party` / `party_edges` son índices sobre el polígono ya partido. Si después se re-simplifica, las medianeras quedan mal: pasar `"simplify": false`.
- Proyección OSM: x = este, z = sur (z más negativo = más al norte). `rot_y` del OBB es la rotación Y de Godot; de mundo a local se rota con `−rot_y` (ver `_place_singular`). La calle Catedral está en z ≈ −362, al norte de la plaza.
- Escalar assets `arch-` de forma no uniforme deforma vanos y altura real: calcular la altura final (campanario: cruz en 25,9 m × escala Y). El `asset.md` decía "≈ 44 m" con × 1.45 cuando eran 37,6 m.
- No medir FPS con carga de máquina > ~10 (corridas con 24 y 6 FPS no valían).
- Sondeo de escalones: los peldaños de 0,16 m pasan el controlador; las barandas con colisión deben cubrir todo borde de más de 0,17 m de desnivel, incluidas las esquinas de la entrada.
- Puntos de spawn de pruebas de manejo: elegir un punto de carril sin vehículos en 9 m (los estacionados bloquean).
- `voladizos_sobre_vecino` (106) cuenta cornisas sobre techos vecinos más bajos: es informativa, no equivale a solape. La señal útil es `cornisa_contra_cornisa`.

## Vehículos, spawner y tráfico (stgo-b0)

### Hecho y verificado
- Flota de 9 vehículos (`veh-lamborghini-huracan-01`, `veh-ferrari-f8-01`, `veh-audi-r8-01`, `veh-volkswagen-golf-01`, `veh-mazda-3-01`, `veh-hyundai-tucson-01`, `veh-chevrolet-onix-01`, `veh-tesla-model3-01`, `veh-byd-seal-01`): `assetctl export/qa/validate` 0 errores; `regress` 65 comparados, 0 cambios; `baseline` solo de ids propios; `assetctl drive` 20/20.
- Restyling 2026 revertido: `regress` 0 cambios en los 20 vehículos.
- En juego: "[vehicles] 34 vehículos ubicados; espacios descartados: { cruce: 45 }".
- **Bug corregido** en `scripts/world/vehicle_traffic_system.gd::_vehicle_ahead`: solo miraba distancia < 11,5 m y ángulo (cos > 0,82); un auto estacionado en la pista vecina dejaba al `TraficoBus507` detenido para siempre. Ahora compara distancia a lo largo (0,5 < along < length/2 + 11) y desvío lateral (< half_w + 1,2), y recibe `half_w` y `length` del agente. Medido después: 13 de 13 vehículos IA avanzaron > 15 m en 30 s; el bus se detiene en rojo y cruza.
- FPS con 34 vehículos, 30 s (ventana sin estrangular, 29 muestras): mín. 42, prom. 59, máx. 60.
- Bus seguido 30 s: peor esquina de la huella −1,14 m (dentro de la calzada). En 75 s: −0,67 m.
- Capturas miradas: `screenshots/flota_estacionados.png`, `flota_alameda_buses.png`, `flota_superdeportivo.png`.
- Solera: todos los vehículos suben, vy ≤ 0,58 m/s, cabeceo ≤ 3,6°. Decisión del usuario: la solera no frena a los autos.

### Sin verificar o a medias
- **Buses doblando en un cruce real: no observado.** Las 2 corridas de 75 s salieron estranguladas (ventana tapada, mín. 2 FPS) y no sirven. En ellas aparecieron "quietos" `TraficoCarabineros2` y `TraficoTucson` (y en una, `Bus516` y `Carabineros1`): no se sabe si es el estrangulamiento o un atasco real.
- Reparto de los 3 buses en paraderos (≥ 60 m entre sí): solo se vio `BusRed506`.
- Superdeportivos cerca de La Moneda y Plaza de Armas: solo se miró el Audi R8 tras el último cambio.
- `audit_world.sh --no-shots` (A5) y `assetctl drive` no se re-corrieron tras el arreglo de `_vehicle_ahead`.

### Pendientes
1. `docs/CHANGELOG.md`: entrada del arreglo de `_vehicle_ahead`.
2. Verificar el giro de buses con `tools/godot/sesion-2026-12-21/fleet_fps.gd` (copia del script de la sesión; carga `res://main.tscn`, espera 120 physics_frames, sigue a `TraficoBus507` 75 s, detecta giro > 60°, muestrea las esquinas de la huella con `road_system.signed_distance_to_road` cada 0,25 s y cuenta cuadros por segundo de reloj). Correrlo con `tools/qa/run_script.sh … --window` y `SHOT_DIR=screenshots`, **con la ventana visible**; descartar la corrida si muestras < duración − 2.
3. Re-correr `tools/qa/audit_world.sh --no-shots` y confirmar A5.
4. Medir la distancia entre los 3 buses estacionados (`BusRed506`, `BusRedElectrico516`, `BusRedArticulado508`) y el `fur-bus-stop-red-01` más cercano.
5. Decisión del usuario: bloque `SuperdeportivoSpawn` en `vehicle_spawner.gd` (Ferrari junto al inicio, autor externo); A5 lo marca.
6. Restyling 2026 ("otro día"): código latente en `scripts/kit/vehicle_kit.gd` con `"modern": false` en DEFAULTS (`paint_gloss()`, carrocería smooth de 24 segmentos, estaciones extra de nariz/cola, cabina cápsula, llantas de bajo perfil, manillas al ras, rama bus moderno) y `mesh_kit.gd facet()` con `m.smooth = opts.get("smooth", false)`. Para retomarlo: `"modern": true` SOLO en la ficha `ev_tesla_model3` de `vehicle_catalog.gd`; `assetctl export veh-tesla-model3-01`; `studio.sh --cam=34|34b|side|top`; mirar; pedir OK al usuario antes de extender; luego `regress` + `baseline` de los afectados.
7. Pickup: 24 triángulos degenerados (nota en `VEHICLE_PIPELINE.md`). El dedupe probado se revirtió porque cambiaba stats de otros vehículos.

### Lecciones
- Los `node_ids` del JSON de calles son **float**: comparar con `int()`; con `==` daba 0 cruces y el spawner ponía autos en las esquinas.
- Los segmentos tienen puntos intermedios (ids negativos) y subtramos cortos: muestrear por largo de arco de la polilínea completa, no por subtramo.
- Tráfico: el bus tiene el centro 6 m detrás del frente; todo chequeo "adelante" debe usar desvío lateral, no solo ángulo. `_advance_segment` salta calles con ancho < 2·half_w + 1; `_lane` limita el offset a width/2 − half_w − 0,2.
- Foco de ventana: Godot suelta las acciones presionadas al perder foco; el test de manejo re-afirma `_held` en cada physics_frame (`tools/godot/vehicle_drive_test.gd`). Con la ventana tapada macOS estrangula el proceso: FPS y física inválidos (detectarlo contando cuadros por segundo de reloj).
- Kit de vehículos: toda opción nueva apagada por defecto y `regress` con 0 cambios; headroom ≥ 1,45 (`roof_y − (seat[1] − 0,14)`); frente +Z, conductor +X; colisión desde clearance + 0,1.
- macOS no tiene `timeout`: lazo `kill -0` + `kill PID`; asignar `PID=$!` inmediatamente después de lanzar.
- Sin `SHOT_DIR` los PNG caen en la raíz del repo.
- Respaldos previos a la flota: `scripts/legacy/vehicle_spawner_antes_flota.gd.txt` y `vehicle_traffic_system_antes_flota.gd.txt`.

## Verificador (stgo-f8)

Resultado de la auditoría final: ver la tabla "Última medición independiente" de `continue.md` y `docs/sesiones/2026-12-21-auditoria-final-log.txt`.

### Lo que no se pudo verificar
- 23 de 39 cierres a franjas del límite (el volcado guarda como máximo 3 000 vértices por malla).
- Doble salto contra la colisión invisible sobre la barrera.
- El Sagrario: la captura `audit_pa_catedral` queda tapada por árboles y no hay otra toma.
- Plaza de la Constitución: solo en `audit_civ_moneda_norte_peatonal`, plana y sin defectos. No hay captura del pozo del CCLM con la baranda en detalle.
- El bus a 5° y 30 km/h no cruzó la solera en la única corrida válida con `--curb` (sube 0,06 m, no se traba); la corrida final fue sin `--curb`. Para probar el bus subiendo la solera falta un caso más cerrado, de unos 10°. No es un hallazgo.
- No hay prueba dinámica del tráfico ni de los carabineros caminando; solo posiciones iniciales (A5).

### Cómo usar la auditoría
- `tools/qa/audit_world.sh [opciones]`:
  - `--no-shots`: sin capturas. `--shots=<filtro>`: solo capturas cuyo nombre contiene el filtro (p. ej. `--shots=civ_`). `--shot-tag=<tag>`: sufijo para los PNG.
  - `--no-walk`: sin caminantes (ahorra unos 40 s). `--curb`: prueba de vehículos contra la solera real.
  - `--lighting-list=a,b`: capturas `luz_*` por preset ("defecto" = sin aplicar).
- Volcado: variable `AUDIT_DUMP` (por defecto `screenshots/audit_dump.json`). Informe: `screenshots/audit_dump_report.json`. Capturas: `screenshots/audit_*.png`. Log crudo de Godot: `$TMPDIR/stgo-audit-world.log`.
- Duración: 3–4 min con capturas y caminantes; + 1 min con `--curb`; el análisis en Python, 30–90 s más.
- Salida: 0 PASA, 1 FALLA, 3 INVÁLIDA. Es INVÁLIDA si hay Parse / Compile / SCRIPT ERROR al cargar (otra sesión a medio editar), si el mundo no tiene vehículos, si una captura no salió desde la cámara de auditoría o si hay dos capturas idénticas (md5). Una corrida INVÁLIDA se repite; no se reporta.
- Lectura del log: líneas `[audit]`; al final, el bloque "prueba de aceptación" con una línea por chequeo y `RESULTADO`. El detalle con coordenadas está en el informe JSON, bajo `transitabilidad`, `edificios`, `solapes_edificios` y `actores`.
- El analizador se puede re-correr sobre un volcado sin abrir Godot: `python3 tools/qa/audit_world.py <dump>`.
- Umbrales: A3 = desfase ≤ 2 m, IoU ≥ 0,75, giro ≤ 3°, 0 % sobre calzada. A6 = rayos cada 1 m; escalones de 0,16–0,6 m; colisión más de 5 cm sobre lo visible; 236 caminantes (cápsulas de jugador y NPC). C3 = capas a menos de 4 mm de distinto color.

### Lecciones
1. Cámara: el jugador y los autos llaman `make_current()` al nacer, al bajarse y al activar la cámara del vehículo. Reafirmar la cámara propia en cada cuadro. Mirar siempre los PNG; no fiarse del "saved".
2. Carga de la máquina: con 3 Godot a la vez se midieron 3 FPS y 0 draw calls. Medir FPS solo con la máquina libre (`pgrep Godot` antes).
3. Luz contra albedo: un pixel claro no prueba un material claro. Comparar el mismo material en sol y en sombra.
4. Encuadre: las vistas de golden hour y arrebol caían en sombra completa; hace falta una vista con sol rasante (Alameda oriente). Revisar que la cámara no quede tapada por árboles ni dentro de un volumen.
5. Falsos positivos ya corregidos en el analizador: suelo con caras invertidas que no aparecía en las alturas; zócalos leídos como suelo de explanada; cara inferior de una torre de vidrio leída como agua; AABB de autos girados (usar esquinas orientadas); Catedral emparejada con el edificio OSM equivocado (filtrar `building:part`, nombre + altura, y restar anillos interiores).
6. Falsos positivos que siguen: rutas de caminantes que arrancan fuera del área jugable y "se traban" con la cara exterior del muro límite; el Pasaje Nueva Amunátegui, que termina contra un muro real; el tope de 3 000 vértices por malla del volcado.
7. Pruebas con vehículos: arrancar a 1,2 m de la solera, durar 4 s y medir la altura desde el reposo (después de 0,35 s); si no, el auto nunca llega a la solera y la prueba "pasa" sin probar nada.
8. Antes de reportar, confirmar que la corrida es posterior al último cambio: `find scripts/world -newermt '<inicio de la corrida>'`.
9. Comprobar con `pgrep` al terminar que no quedó ningún Godot.
