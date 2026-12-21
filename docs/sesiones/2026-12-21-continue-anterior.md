# Continue — Estado Completo y Guía de Continuación (Santiago Centro)

Última actualización: 2026-12-21

Este documento deja trazado todo lo implementado, verificado y los siguientes pasos posibles para que cualquier otro agente pueda retomar el proyecto de inmediato sin romper sistemas ni repetir trabajo.

## PAUSA GENERAL — estado al 2026-12-21 ~14:25 y todo lo que falta (orquestador stgo-20)

> El usuario pidió pausar todo. Nada está commiteado; `scripts/world/`, `data/` y `screenshots/` no están versionados (screenshots está en .gitignore). Las fases de más abajo ("completadas y verificadas") son de una sesión anterior y la auditoría de hoy las contradijo; lo vigente es esta sección.
> Sesiones de hoy: stgo-a1 edificios/mundo · stgo-b0 vehículos · stgo-92 personajes y mobiliario · stgo-f8 verificador · stgo-20 orquestador (+ 2 subagentes: vegetación y red vial).
> Prueba de aceptación común: `tools/qa/audit_world.sh --no-shots` (0 PASA, 1 FALLA, 3 INVÁLIDA = repetir). Validador de edificios: `tools/qa/world_precision.sh`. El candado de Godot (`tools/qa/godot_lock.sh` y `run_godot` en `assetctl.py`) ahora es fila por orden de llegada (`$TMPDIR/stgo-godot.queue`).
> OJO al retomar: `tools/qa/check_scripts.sh` abre un Godot headless por archivo; con varias sesiones satura la RAM. No correr nada de Godot mientras el usuario prueba el juego.

### Última medición independiente (stgo-f8, 14:11, anterior a los últimos lotes de a1 y b0)
C1 PASA · C2 PASA (0/58 manzanas) · C4 PASA · A1a–d PASA · A2 PASA · A4 PASA · C3 FALLA (zócalos coplanares a y = 1.04 en EdificiosPatrimoniales) · A3 FALLA (U. de Chile 2.6 m; EdificiosPatrimoniales#11 girado 5.7°; EdificiosOSM#22 girado 9.2°; EdificiosOSM#7 a 2.9 m; 3 solapes volumétricos: Entel/edificio OSM 58 m² en (−265, 435), Portal Fernández Concha/vecino 57 m² en (288, −231), MOP/vecino 12 m² en (41, 265)) · A5: con el spawner nuevo de b0 dio PASA (0 de 71) antes del arreglo de tráfico. FPS: `world_precision` midió 52.9 en la Alameda (sin aclarar si es la geometría nueva del suelo o la carga de la máquina).

### 0. SEGUNDA PAUSA (~16:25) — novedades desde la primera; lo de abajo sigue vigente salvo lo que aquí se corrige
- Ya cargado y medido en Godot (auditoría de las 16:07, mundo actual, sin errores de script): C1, C2, C3, C4, A1a–d, A2, A4 en PASA. El "código nunca cargado" de la sección 1 ya se cargó, salvo lo que se indica aquí.
- **Colisiones**: el arreglo de soleras funciona (236 caminantes de prueba de f8 y 30 cruces de stgo-92 en el juego real, 0 trabados en borde bajo). Vehículos suben la solera sin trabarse ni volcar (b0 aislado + f8 en calle Catedral).
- [x] **Muros límite: remate visible instalado (~20:30, subagente de calles)**: barrera de hormigón en todo el perímetro + cierre a franjas amarillo/grafito donde llega una calzada; suelo recortado al rectángulo de los muros (`play_limit_rect`, `_build_boundary_barrier` en `road_network_generator.gd`; `PLAY_LIMIT_*` en `fetch_santiago_centro.py` deben coincidir; `tools/qa/border_shots.sh`). Vistas por el orquestador: `borde_oeste_agustinas.png`, `borde_norte_morande.png`. Falta: que f8 confirme los 10 casos de A6, coincidencia cara/colisión caminando, cuántos cruces tienen cierre, `world_precision.sh` tras el recorte; el usuario no ha confirmado la opción (se eligió por defecto). Detrás de la barrera queda plano gris vacío hasta el horizonte.
- Red vial, sin hacer: baldosas del bandejón, 6 escalones A6 de los pozos (a1 extiende baranda), `fit_paseo_widths`, `.venv` en `.gitignore`. Respaldo: scratchpad `respaldo_etapa3/`.
- Personajes (20:20): verificados en el mundo 27 carabineros fuera de calzada, guardias en Catedral y Casa Central, ranas que huyen sin pisar calzada. Sin verificar: rana agachada sin salida, golpe con botón real. Nueva herramienta `tools/qa/run_script.sh` (stgo-92).
- Auditoría f8 de las ~20:15 (`screenshots/audit_run_reanudacion2.txt`): todo PASA salvo A3 (4 edificios fuera de huella, 5 solapes de cornisa) y A6 (borde oriente pozo CCLM 0.48 m); 60 FPS; capturas de auditoría arregladas.
- (histórico) **MUROS LÍMITE INVISIBLES (probable causa del "choco y no puedo seguir" del usuario)**: 4 `StaticBody` de 16 m sin malla creados en `RoadNetwork/_build_base_ground`, en x = −522, x = 563, z = −599, z = 582; 58 calles los cruzan y siguen dibujadas más allá. Decidir con el usuario: remate visible (valla, barrera, fin del mapa), mover el muro al fin del dibujo, o aviso en HUD.
- [ ] El jugador puede quedar bloqueado 1–2 s por ratas que lo rodean en las esquinas (`alley_corners`). Decisión de jugabilidad pendiente del usuario: ¿el jugador empuja a los NPC?
- [x] La solera (0.145 m) no retiene a los autos: **decidido por el usuario (19:59): está bien así, no tocar**.
- [x] Godot huérfanos: `tools/qa/godot_lock.sh` ahora mata al Godot en segundo plano (`$PID`) si el script muere antes de `godot_unlock` (EXIT/INT/TERM/HUP). Probado con un proceso de reemplazo. Cubre `audit_world.sh`, `capture.sh`, `studio.sh`, `world_precision.sh`. Falta: `kit_zfight.sh` (Godot en primer plano) y `check_scripts.sh` (sin candado).
- **Reanudado a las ~20:00** por orden del usuario ("continue").
- Vehículos (b0): spawner arreglado (34 ubicados: 17 estacionados con los 3 buses, 3 superdeportivos, 13 de tráfico; causas: `node_ids` float y subtramos cortos), A5 solo marca el bloque externo, `drive` 20/20. Sin medir: buses repartidos junto a paraderos de la Alameda y superdeportivos con espacio (ya en `vehicle_spawner.gd`, solo sintaxis), `flota_estacionados.png`, FPS con 35 vehículos ≥ 30 s, buses doblando.
- **Cambios EXTERNOS durante la primera pausa (14:59), autor sin confirmar (¿usuario u otro agente?)**: bloque `SuperdeportivoSpawn` en `vehicle_spawner.gd` (Ferrari junto al punto de inicio; queda a 19.5 m de la calzada, en la Plaza de la Constitución; tratado como excepción intencional de A5); `add_indexed` de `road_network_generator.gd` (omite triángulos degenerados y unifica el giro de las caras de colisión); `npc_spawner.gd` (cambio sin identificar).
- Edificios (a1): solapes volumétricos cerrados; U. de Chile en PASA; colisión de la Entel ajustada; bandejón de la Alameda poblado (56 árboles, 27 luminarias, 24 bancas); pozos del CCLM con escalinata de 26 peldaños y colisión; claros en la arboleda de Plaza de Armas; 5 `arch-` registrados (`arch-balaustrada-01`, `arch-galeria-arcos-01`, `arch-ventana-clasica-01`, `arch-mansarda-lucarnas-01`, `arch-torreon-cupula-01`); `world_precision.sh` ahora cierra siempre su Godot. Falta: documentar como excepción EdificiosOSM #11/#15/#22 y patrimonial #11 (giro/desfase por recorte), Catedral/Sagrario, Plaza de la Constitución a altura de persona, llamadas al kit de mobiliario, docs. Su reporte del bandejón y pozos no está re-auditado.
- Red vial (subagente): piso invisible de los pozos corregido (`ground_holes` en veredas, lotes y plataformas); adoquín instalado (`StoneCarriageways`); achurados y línea de borde instalados (no vistos en captura). Falta: docs (adoquín, `road_system.gd`, comando del venv de shapely; `.venv` no está en `.gitignore`), 6 escalones de A6 en el borde de los pozos (comparar `CCLM_PITS` de a1 con `DEFAULT_GROUND_HOLES`; f8 sugiere eximirlos), `fit_paseo_widths`. Pavimento del bandejón muy liso: falta dibujo de baldosas.
- Personajes (stgo-92): `office_worker.gd` (huida sin cruzar calzada) y `carabinero_spawner.gd` (guardias en puertas de Catedral y Casa Central) escritos, solo con sintaxis: falta verificarlos en el mundo. Paraderos sobre vereda y mobiliario fase 2: sin empezar.
- Vegetación: colores corregidos en `vegetation_kit.gd` (jacarandá lila `#8278b4`/`#a096cc`, tronco de plátano `#857a66`, estípite de palma `#6e6152`); sin ver en el juego.
- [ ] **Godot huérfanos / máquina saturada (carga 112 con 3 Godot a la vez)**: si el shell de una corrida expira, el `trap EXIT` suelta el candado y el Godot hijo queda vivo fuera de la fila. Arreglo pendiente en `audit_world.sh`, `capture.sh`, `studio.sh` (y revisar `assetctl.py`): `trap 'kill $PID; godot_unlock' EXIT INT TERM HUP` tras lanzar Godot, más tope de tiempo. Las capturas de `audit_world.sh` salieron todas iguales en una corrida (cámara del jugador): revisar. `check_scripts.sh` abre un Godot por archivo.
- [ ] Manzanas sin edificios (mitad norte del mapa): grandes planos grises; sin asignar. Pregunta abierta al usuario: ¿rellenar con edificios genéricos sobre huellas OSM?

### 1. Lo primero al retomar (código editado que NUNCA se cargó en Godot)
- [ ] stgo-a1, último lote solo con sintaxis verificada: `civic_district_builder.gd` (`_landmark_circles` recorta contra Torre Entel; `_road_buffers` suma paseos; `offset_largest`), `plaza_de_armas_builder.gd` (`_paving` recorta paseos; claros de 11 m en pileta y Odeón; ejes de 8 m), `spatial_occupancy.gd`, validador (voladizo sobre vecino informativo; solape de volumen falla), `building_kit.gd` (`plinth_h`, techo `#646b66`). Paso: `tools/qa/world_precision.sh` → deben caer los solapes Entel/FC/MOP; luego `assetctl export` + `qa` de `bld-portal-fernandez-concha-01`, `bld-edificio-patrimonial-01` y demás `bld-` (sus exports están desactualizados).
- [ ] Red vial: `road_network_generator.gd` (malla de adoquín) y `road_system.gd` (`get_lane_centerline` limitado a `width/2 − 1,5`; nuevas `get_carriageway_width`, `fits_two_way_lanes`) pasan sintaxis pero no se cargaron en Godot. Paso: `world_precision.sh` o `assetctl drive`.
- [ ] stgo-b0: `vehicle_traffic_system.gd` (cada agente conoce su ancho/largo, `_lane()`, no entra a calles angostas, buses abren la curva) sin medir. Paso: `audit_world.sh --no-shots` (A5) + `assetctl drive` 20/20.

### 1b. Colisiones: jugador trabado en las soleras (arreglo rápido de stgo-20, pedir confirmación al usuario)
- Causa: al corregir las caras invertidas del suelo (C1), las láminas de colisión de veredas, paseos y bandejones (0.14–0.145 m) empezaron a colisionar desde arriba; antes se atravesaban. Contra el borde, la cápsula toca con una normal a ~54° y con `floor_max_angle` de 45° eso es una pared. Reproducido en una prueba mínima sin ventana (45°: se detiene en el borde; 60°: sube).
- Arreglo: `floor_max_angle = 60°` en `scripts/player.gd` y, según el radio de la cápsula, en `scripts/npc/npc_body.gd`. Sin verificar en el juego real por el orquestador.
- [ ] Verificar en juego (jugador, NPC, carabineros, ratas) y con `tools/qa/capture.sh`. Revisar vehículos contra las soleras (son `RigidBody3D`, no se tocaron). Mejor solución de fondo: rampa de colisión en el borde de las plataformas o un "step-up" explícito, en vez de depender del ángulo. Bordes más altos siguen bloqueando a propósito (espejos de agua 0.35).

### 2. Vehículos (stgo-b0)
- Hecho y verificado: 9 vehículos nuevos (`veh-lamborghini-huracan-01`, `veh-ferrari-f8-01`, `veh-audi-r8-01`, `veh-volkswagen-golf-01`, `veh-mazda-3-01`, `veh-hyundai-tucson-01`, `veh-chevrolet-onix-01`, `veh-tesla-model3-01`, `veh-byd-seal-01`), QA 0, presets, `drive` 3 corridas en 20/20 (la falla del sedán era la ventana de Godot perdiendo el foco; arreglado en `vehicle_drive_test.gd`).
- [ ] **El spawner nuevo ubica muy pocos vehículos**: solo 17; faltan los 3 buses estacionados y los 13 de tráfico IA, y los superdeportivos quedan lejos, en (416, −13) y (−453, 737), no junto a La Moneda ni Plaza de Armas. Paso: cargar el mundo una vez y leer la línea `[vehicles] … descartados: {...}` (contadores `_reject` en `vehicle_spawner.gd`); sospechas: radio de cruce `0,9×ancho + medio largo + 2 m` o el chequeo de occupancy con margen +0,4. Respaldos para volver al comportamiento anterior: `scripts/legacy/vehicle_spawner_antes_flota.gd.txt` y `scripts/legacy/vehicle_traffic_system_antes_flota.gd.txt`.
- [ ] Estacionados en la Alameda (hoy excluida por ancho > 12 m; el bandejón ya existe). Captura en juego de la flota circulando y estacionada. CHANGELOG del spawner y del tráfico. 24 triángulos degenerados en `veh-carabineros-pickup-01`.
- **Estilo 2026 descartado por el usuario por ahora** ("déjalos como están… otro día lo veremos bien"): opt-in `modern` apagado en el kit; antes/después en `screenshots/vehiculo_2026_antes_despues.png`; reparos anotados en `docs/VEHICLE_PIPELINE.md` (cabina como bloque negro, capó largo). Pedido original: "se ven cuadrados, antiguos… necesito que se vean contemporáneos, 2026".

### 3. Edificios y plazas (stgo-a1)
- Hecho y verificado por f8: La Moneda (0.2 m, IoU 0.88), Hacienda, MOP, BancoEstado + Teatro Nacional, Catedral (0.8 m, IoU 0.93), Correo, Museo Histórico, Municipalidad, Palacio Arzobispal, portales, Torre Entel (0.0 m). Assets `bld-` nuevos: barrio-civico, ministerio-hacienda, intendencia-santiago, bancoestado-casa-matriz, ministerio-obras-publicas, catedral-santiago, palacio-arzobispal, correo-central, museo-historico-nacional, municipalidad-santiago, portal-fernandez-concha, portal-bulnes, torre-plaza-armas, edificio-patrimonial; modificados: palacio-la-moneda (0.2.0), universidad-de-chile, entel-tower.
- Hecho según a1 (sin re-auditar): arboleda densa de Plaza de Armas pedida por el usuario (137 palmas, 200 plátanos, 123 quillay, 37 jacarandás; 60 FPS), `VegKit` aplicado en `vegetation_system.gd`, Catedral con torres a escala, reloj del Museo, vidrio de la torre `#34444f`, techos más cálidos. Capturas `screenshots/v4_arboleda_*` sin abrir.
- [ ] Confirmar tras el lote pendiente: los 3 solapes volumétricos, zócalos coplanares (C3).
- [ ] U. de Chile a 2.6 m (umbral 2 m). EdificiosPatrimoniales#11 girado 5.7°; EdificiosOSM#22 girado 9.2°; EdificiosOSM#7 a 2.9 m. Intendencia 0.8 % sobre Morandé.
- [ ] Paseo 21 de Mayo: edificios hasta 1.9 m dentro si el paseo mide 11 m (verificar ancho real). Explanada invade 2 m la calle "Plaza de Armas" en (191, −302).
- [ ] Catedral tapada por el Sagrario. Plaza de la Constitución ilegible a altura de persona (círculo, senderos, prados). Espejos de agua y estatua de San Martín: revisar con la luz nueva. `Label3D` del Teatro Nacional: confirmar en captura.
- [ ] **Eje Alameda (sección 5 del pedido)**: sin empezar del lado de a1. El bandejón ya existe (`MedianPlatforms`, y = 0.14, sin el Óvalo): faltan arbolado, bancas, luminarias, Óvalo con Bandera Bicentenario registrado, paraderos, achurados.
- [ ] Registrar como `arch-`: balaustrada, galería/arcada, ventana clásica, mansarda con lucarnas, torreón con cúpula (hoy funciones de `building_kit.gd`).
- [ ] Cambiar las llamadas de sus builders al kit de mobiliario de stgo-92 (fase 2).
- [ ] Abrir y revisar todas las capturas nuevas; docs.

### 4. Red vial y suelo (subagente de stgo-20; terminado, con pendientes)
- Hecho y verificado: C1, C2, C3 (su parte), C4, A1, A2; bandejón de la Alameda; huecos del plano base para los pozos del CCLM (`ground_holes`); pistas, SOLO BUS y cebras de la Alameda.
- Cambios que afectan a otros: `data/osm/santiago_centro.json` regenerado (686 vías, 215 conducibles, 222 intersecciones, 58 manzanas; desaparecen blk 001, 012, 013, 023, 024, 040, 044, 045, 057, 065, 066; puntos intermedios con id negativo; claves nuevas `surfaces`, `blocks[].ground`, `intersections[].pad`, `pedestrian_areas`). `tools/osm/fetch_santiago_centro.py` ahora **requiere `shapely` ≥ 2.1** (no instalado en el Python del sistema; venv en el scratchpad del orquestador: decidir si se instala o se versiona un requirements). Nodos nuevos bajo `RoadNetwork/` (`BaseGround`, `MedianPlatforms`, `OuterSidewalks`, `StoneCarriageways`…); ya no existe `PrimaryRoads`. Lotes vacíos y tope de solera a 0.145.
- [ ] Calle "Plaza de Armas" (way 149899922) se ve como zanja oscura frente al Portal Fernández Concha: en OSM es calzada de adoquín con buses. Solución preparada y NO instalada: calzadas `sett/paving_stones` en piedra gris `#8d8a84` a 0.02 (`surfaces.stone_roads`). Paso: `<venv>/bin/python tools/osm/fetch_santiago_centro.py` y luego `tools/qa/audit_world.sh`. Decisión del usuario pendiente: ¿esa calle peatonal a nivel de explanada (0.14)?
- [ ] Ancho real de paseos (`fit_paseo_widths`, opción `--fit-paseos`, desactivada: con percentil 20 aborta por "superficie elevada sobre la calzada").
- [ ] Achurados de la Alameda y líneas de borde blancas. Colisión de los huecos del CCLM sin probar en juego. FPS 52.9 en la Alameda sin aclarar.
- [ ] Asfalto moteado azul/oliva de cerca (deriva cálida/fría de `shaders/lowpoly.gdshader` sobre colores oscuros). Manzanas sin edificios = planos grises grandes.
- Respaldos de los originales: `<scratchpad del orquestador>/respaldo_calles/`.

### 5. Personajes y comportamiento (stgo-92)
- Hecho y aprobado por el usuario: `chr-carabinero-guard-01` y familia `chr-carabinero-01` (12). Carabineros solo contraatacan al jugador que los golpea; ranas huyen corriendo al ser golpeadas (vecinas a ≤ 6 m también).
- [ ] Huida de ranas sin cruzar la calzada (consultar `road_system.is_on_road`). Re-verificar puestos de carabineros con la red nueva. Guardia de la Catedral. Puerta de la Casa Central (provisional). Probar el golpe con el botón real. Uniforme: falta escudo de brazo.

### 6. Biblioteca completa y organizada (pedido del usuario)
- Hecho: variantes visibles y nombradas (`manifest.variants`, `renders/variants.png`) en ranas (10), ratas (10) y carabineros (12); `prop-hand-objects-01` (12) y `prop-rat-weapons-01` (6); vegetación: `scripts/kit/vegetation_kit.gd` + `veg-plane-tree-01`, `veg-quillay-01`, `veg-sweetgum-01`, `veg-purple-plum-01`, `veg-palm-02`, `veg-jacaranda-01`, `veg-shrub-01`, `veg-flower-bed-01`, `veg-tree-pit-01`; mobiliario fase 1: `scripts/kit/furniture_kit.gd` + `fur-traffic-light-01`, `fur-street-sign-01`, `fur-bus-stop-red-01`, `fur-street-lamp-01`, `fur-rubbish-bin-01`, `fur-flagpole-chile-01` (semáforo y paradero RED rehechos; capturas `screenshots/mobiliario_*.png`).
- [ ] Mobiliario fase 2 (piezas de los builders de a1, firma acordada `KF.x(m: BK.Mesher, mats, xf)`, sin empezar): farol ornamental, torre de focos, kiosco, boca de Metro, banca corrida, garita, estatua de pie y ecuestre, pileta redonda, Monumento a la Libertad Americana, Odeón, Km Cero, lucarna CCLM, baranda de vidrio.
- [ ] Decals viales (`dec-crosswalk-01`, `dec-road-arrow-01`, `dec-stop-line-01`): sin empezar.
- [ ] Paraderos OSM quedan sobre el suelo interior de la manzana, no sobre la vereda (`street_sign_system._build_bus_stops`).
- [ ] Jacarandá violeta muy saturado y troncos casi blancos: ajustar en `vegetation_kit.gd`. Cinco especies simplifican anillos del tronco para caber en 400 tris.
- [ ] Panel "Variantes" de la galería (`tools/asset-studio/studio.js`) sin ver en navegador.

### 7. Iluminación
- [x] Aplicada y aprobada por el usuario ("me encanta la nueva iluminación"): `cinematic` (por defecto del juego y del exportador) = "Santiago azul sin quemar"; valores previos en `cinematic_anterior`; `golden_hour` y `atardecer_rosado` disponibles. Láminas: `screenshots/luz_antes_despues.png`, `screenshots/luz_perfiles_stgo.png`. Docs: `docs/LIGHTING.md`.
- [ ] **PARA OTRO DÍA (pedido del usuario): reloj del juego con paso de cielos y luces, incluida la noche.** No implementar ahora.
  - Qué pide: que el tiempo avance y el juego pase por los cielos y luces aprobados (día azul → golden hour → atardecer rosado → noche → amanecer), en vez de un perfil fijo.
  - Punto de partida: los presets `cinematic_azul`, `golden_hour` y `atardecer_rosado` ya existen; falta crear `noche` (y probablemente `amanecer`). `scripts/lighting/lighting_rig.gd` hoy aplica un perfil fijo y solo pasa al cielo `zenith`, `horizon` y `cloud`.
  - Diseño sugerido: un reloj (hora del día 0–24, velocidad configurable, pausable y fijable por flag para pruebas y para el exportador, que debe seguir usando un perfil fijo); interpolación continua entre presets vecinos (sol: elevación, azimut, color, energía; ambiente; niebla; tonemap; cielo), no saltos.
  - Noche: cielo azul profundo, luna, luz ambiente fría y baja pero jugable; encender luminarias, faroles ornamentales, torres de focos, ventanas de edificios, semáforos y luces de vehículos (los `Headlights`/`BrakeLights` y los emisivos ya existen); cuidar el costo en el renderer Mobile (pocas luces reales, el resto emisivo).
  - Pendientes de cielo detectados hoy que conviene resolver junto con esto (tocan código del cielo, sin autorizar aún): (a) abanico de triángulos en el cénit: en `shaders/sky.gdshader` facetear en proyección estereográfica `p = d.xz / (1.0 + d.y)` en vez de `(az, el)`; (b) exponer en el perfil y en el rig `sky_mid_color`, `sky_golden_color`, `golden_strength` y `sun_glow` para que el arrebol rosado no quede en una franja baja; (c) asfalto casi negro con sol bajo: subir ambiente o exposición en `golden_hour`/`atardecer_rosado`; (d) reflejo azul eléctrico en vidrios (metallic 0.88 / roughness 0.07) con sol bajo.
  - Preferencia del usuario: la luz debe ser "como la de Santiago, y Santiago es bien azul"; le gustan los cielos rosados y la golden hour.

### 8. Integración final (stgo-20; sin empezar)
- [ ] `assetctl export` global (los previews mezclan la luz anterior y la nueva), `qa`, `validate`, `regress` global y revisión de líneas base (`regress` lista ≈ 21 assets "nuevo, sin línea base" y cambios en `bld-entel-tower-01` y `bld-universidad-de-chile-01`), `assetctl catalog`, `tools/qa/contact_sheets.sh`.
- [ ] `tools/qa/capture.sh`: la batería de `scripts/tools/capture.gd` aún busca `Iglesia` y `DummyA` del mapa antiguo; migrarla antes. `LOCO_STATES` cambió (clip `attention`).
- [ ] Re-auditoría completa de stgo-f8 con la luz nueva (aérea y peatonal), FPS y todos los hallazgos en PASA.
- [ ] Visto una vez sin explicar: dos Godot con ventana a la vez (audit_world.gd y studio.gd).
- [ ] Commit local de respaldo (ofrecido al usuario, sin respuesta): hoy nada de esto está en git.

## Estado actual — Todas las fases completadas y verificadas ✅

- [x] **Fase 1: Estudio botánico + extracción de hitos reales OSM**
  - Estudio documentado en `docs/research/SANTIAGO_URBAN_TREES.md` (censos U. de Chile / FONDECYT / Chloris Chilensis): Plátano oriental, Quillay (nativo #1), Liquidámbar, Ciruelo de flor (*Prunus*), Palma chilena/canaria y Jacarandá + arbustos y flores.
  - Coordenadas reales extraídas de `data/osm/santiago_centro_raw.json`:
    - **Palacio de La Moneda** (`Relation 394238`): `(-53.06, 0.14, 225.84)`, rot `187.5°`
    - **Plaza de Armas**: `(259.5, 0.0, -317.5)`, rot `7.5°` (Catedral `(152, -308)`, Correo `(207, -420)`, Museo Histórico `(249, -415)`, Municipalidad `(292, -410)`, Portal Fernández Concha `(268, -214)`, Portal Bulnes `(368, -326)`)
    - **Casa Central Universidad de Chile** (`bld-universidad-de-chile-01`): `(213.5, 0.14, 424.0)`, rot `191.0°` (Alameda 1058, mirando al norte)
    - **Torre Entel** (`bld-entel-tower-01`): `(-257.9, 0.14, 438.0)`, rot `15.0°` (Alameda con Amunátegui)
- [x] **Fase 2: Precisión espacial y cero superposiciones (`SpatialOccupancy`)**
  - `tools/osm/fetch_santiago_centro.py` ahora calcula `sidewalk_polygon` y `lot_polygon` **por arista** según `edge_half_width` real de cada calle adyacente (evitando que veredas invadan Alameda o avenidas anchas).
  - `scripts/world/sidewalk_system.gd` usa colisiones poligonales exactas (`ConcavePolygonShape3D`) en vez de cajas AABB (evitando desbordes en manzanas inclinadas `7.5°`), y excluye zonas de plazas cívicas (`EXCLUDED_ZONES`).
  - `scripts/world/spatial_occupancy.gd` registra cada edificio, pileta, estatua, semáforo, letrero, paradero, luminaria, basurero, banca y árbol, desplazando o descartando colisiones antes de instanciar.
- [x] **Fase 3: Calles, veredas y letreros auténticos de Santiago Centro**
  - `scripts/world/street_sign_system.gd`: placas **negras con borde blanco (`#181b20` / `#eceee8`)**, nombre en mayúsculas, numeración de cuadra y placa lateral con flecha blanca (`→`/`←`/`↔`). Cada placa usa `rot_y = atan2(-flow.y, flow.x)` derivado del vector real de la calle y su sentido `oneway`.
  - `scripts/world/sidewalk_system.gd`: juntas de baldosas santiaguinas cada `2.4 m`, soleras con **esquinas amarillas** (`#e2b629`).
  - `scripts/world/road_network_generator.gd`: asfalto grafito, doble línea amarilla, líneas de borde, `SOLO BUS`, achurados diagonales en avenidas anchas, líneas de detención y pasos de cebra perpendiculares.
- [x] **Fase 4: Fachada Sur (Alameda) y Norte de La Moneda (`bld-palacio-la-moneda-01`)**
  - `asset-library/buildings/bld-palacio-la-moneda-01/source/generator.gd`: remodelada la fachada sur (Alameda / Plaza de la Ciudadanía) con 4 pares de columnas toscanas, Puerta de la Alameda arqueada (`arch-arched-opening-01`), 3 balcones con frontoncillos, ático con balaustrada y frontón, escalinata baja y Patio de los Naranjos; bandera chilena sur en `CivicDistrictBuilder`.
  - Exportado y aprobado por QA (`assetctl.py qa` y `validate`: `0 errores`, `< 8000` triángulos, `<= 12` superficies).
- [x] **Fase 5: Arbolado botánico de Santiago con MultiMesh**
  - `scripts/world/vegetation_system.gd`: 6 especies modeladas con troncos ahusados, ramas y copas facetadas (`PlatanoOriental`, `Quillay`, `Liquidambar`, `CirueloPrunus`, `PalmaChilena`, `Jacaranda`) + `Arbustos`, `Flores` y `Alcorques` (tazas de tierra), con `vertex_color_is_srgb = true` y 9 draw calls totales vía `MultiMeshInstance3D`.
- [x] **Fase 6: Plaza de Armas + Universidad de Chile + Torre Entel**
  - `scripts/world/plaza_de_armas_builder.gd`: explanada de granito, arboleda de palmas/árboles, pileta central, Odeón abovedado, bancas corridas de madera, torres de focos, Catedral Metropolitana (reutilizando `arch-bell-tower-01` y `arch-arched-opening-01`), Correo Central, Museo Histórico con torre del reloj, Municipalidad, Portales y torre de vidrio con franjas de piso.
  - `scripts/world/santiago_world_manager.gd`: integra `bld-universidad-de-chile-01` y `bld-entel-tower-01` en sus ubicaciones reales OSM.

## Últimos resultados de validación (`tools/godot/validate_world_precision.gd`)
- `conectividad`: **1 componente conexa** (`303/303` tramos vehiculares, `0` aislados)
- `superposiciones_objetos`: **0**
- `invasiones_calzada`: **0**
- `letreros_totales`: **143**, `mal_orientados`: **0**
- `conduccion`: `calle='Bandera'`, `dist=26.9 m`, `max_kmh=52.1 km/h`, **`avg_fps=60.3`**
- Capturas inspeccionadas visualmente:
  - `screenshots/v2_moneda_sur_alameda.png`
  - `screenshots/v2_plaza_armas.png`
  - `screenshots/v2_letrero_vereda.png`
  - `screenshots/v2_uchile_alameda.png`
  - `screenshots/v2_torre_entel.png`

## Carabineros (agente de personajes, 2026-12-21)
- `chr-carabinero-01` es una familia de 12 variantes (ficha `CARABINEROS`). `chr-carabinero-guard-01` es la Guardia de Palacio, que pone `civic_district_builder.gd`.
- Comportamiento: `scripts/npc/carabinero_npc.gd`, con modos `GUARD`, `PATROL` (`partner` = pareja) y `TRAFFIC`. Colocación: `scripts/npc/carabinero_spawner.gd`, llamado desde `npc_spawner.gd`.
- Pendiente:
  - guardia de la Catedral, cuando se rehaga la Plaza de Armas;
  - confirmar la puerta de la Casa Central U. de Chile (hoy es provisional, en `UCHILE` del spawner);
  - lista de puestos con nombre del Barrio Cívico (stgo-a1);
  - grupo `carabineros_parked` en `vehicle_spawner.gd` (stgo-b0).

## Ideas para el siguiente agente (próximas fases opcionales)
1. **Edificios patrimoniales adicionales**: modelar activos dedicados en `asset-library/buildings/` para Catedral Metropolitana (`bld-catedral-santiago-01`), Bolsa de Comercio (calle Nueva York / La Bolsa), Banco Central (Agustinas / Morandé) y Club de la Unión (Alameda / Bandera).
2. **Paraderos y rutas RED reales**: vincular los buses IA de `VehicleTrafficSystem` a paradas programadas en `RedBusStops` a lo largo de la Alameda y San Antonio.
3. **Semáforos peatonales y cruces NPC**: hacer que `OfficeWorker` consulte `TrafficLightSystem.pedestrian_can_cross()` antes de cruzar entre manzanas por los pasos de cebra.
4. **Actualizar batería de pruebas `scripts/tools/capture.gd`**: migrar las pruebas antiguas que buscaban `Iglesia` y `DummyA` al nuevo mapa de Santiago Centro.

## Comandos clave para retomar
```sh
python3 tools/osm/fetch_santiago_centro.py                          # regenerar JSON desde caché OSM
tools/export_assets.sh bld-palacio-la-moneda-01                     # exportar GLB + preview + stats
python3 tools/asset_pipeline/assetctl.py qa bld-palacio-la-moneda-01
tools/qa/check_scripts.sh                                           # sintaxis GDScript
GODOT="${GODOT:-$HOME/Applications/Godot_4.3.app/Contents/MacOS/Godot}"
"$GODOT" --path . -s tools/godot/validate_world_precision.gd        # validador estricto + capturas
"$GODOT" --path .                                                   # abrir el juego
```
