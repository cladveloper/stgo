# Changelog

## 2026-12-21: Paraderos RED sobre la vereda

- `street_sign_system._build_bus_stops` ubica cada paradero junto a la solera más cercana que tenga calzada al lado (`_nearest_curb`).
  - Va alineado con la solera y con el frente hacia la calle.
  - Con refugio, si la vereda mide 2,4 m o más: centro a 1,3 m de la solera. Si no, solo el tótem, a 0,6 m de la solera.
  - Si choca con algo, se corre a lo largo de la solera (`_fit_stop`) y se reserva su caja real en SpatialOccupancy (`register_box("BusStop", …)`).
  - Antes el punto OSM se empujaba 3,5 m y quedaba dentro de la manzana.
- Verificado con `tools/qa/run_script.sh`: 22 paraderos (11 con refugio), todas las esquinas sobre la franja de vereda y fuera de la calzada, todos con la calle al frente. Captura: `screenshots/paradero_vereda.png`.

## 2026-12-21: Guardias en las puertas y huida de ranas fuera de la calzada

- Guardias de carabineros (`carabinero_spawner.gd`): ahora se ponen en las puertas de la Catedral Metropolitana (nueva) y de la Casa Central de la U. de Chile.
  - La posición y la orientación se leen del nodo del edificio construido, no de coordenadas fijas.
  - En la Casa Central los guardias se abren a 4,6 m para no quedar tras la estatua de Andrés Bello.
- Ranas (`office_worker.gd`): la huida no cruza la calzada (`road_system.is_on_road` cada 1 m del tramo). Sin salida por la vereda, la rana se agacha donde está (`crouch_idle`).
- Verificado en el mundo real:
  - 27 carabineros, ninguno sobre la calzada;
  - 2 guardias en cada puerta;
  - 3 ranas golpeadas junto a la calle no la pisan al huir;
  - soleras: 30 cruces calzada → vereda → calzada sin trabarse.
- Capturas: `screenshots/carabineros_guardia_*.png`.
- Herramienta: `tools/qa/run_script.sh` corre scripts de verificación propios con el candado, un tope de tiempo y cierre garantizado de Godot.

## 2026-12-21: Iluminación de día "Santiago azul sin quemar" (por defecto)

- `cinematic` (lo usan el juego y el exportador) conserva el cielo azul saturado, el ambiente azul y las sombras frías, y corrige el quemado de los materiales:
  - sol de 1.48 a 1.38 (color `#ffe2b4`, 40°);
  - ambiente de 0.68 a 0.5;
  - exposición de 1.06 a 0.95, contraste de 1.12 a 1.05 y saturación de 1.15 a 1.05 (se restauró el comentario: con saturación alta la ropa se ve chillona);
  - contraluz de 0.30 a 0.22.
- Medido: fachada crema al sol de `#e0dcd8` a `#d4ccc3`, explanada de `#dfdddd` a `#cec6c2`, sombra de `#b4bfce` a `#a4adb9` (sigue azul).
- Presets nuevos: `cinematic_anterior` (el día previo, para volver), `golden_hour` y `atardecer_rosado` (`--lighting=<preset>`).
- Láminas: `screenshots/luz_antes_despues.png` y `screenshots/luz_perfiles_stgo.png`. Criterio en `docs/LIGHTING.md`.
- `tools/godot/audit_world.gd` admite `--lighting-list=a,b,c`: saca las vistas `luz_*` de varios presets en una sola corrida de Godot.
- Los previews de assets cambiarán cuando cada asset se reexporte; no se reexportó nada.
- Sin cambios en `shaders/sky.gdshader` ni en `lighting_rig.gd`: el abanico del cenit y los uniforms del cielo quedan pendientes.

## 2026-12-21: Mobiliario urbano registrado (kit de mobiliario)

- Kit nuevo `scripts/kit/furniture_kit.gd`, fuente única de la geometría.
  - Cada pieza es una lista de partes con dos emisores: `spawn` (nodos) y `append`/`commit` (una malla por material).
  - Lo usan los generadores y los sistemas del mundo.
- Assets nuevos: `fur-traffic-light-01`, `fur-street-sign-01`, `fur-bus-stop-red-01`, `fur-street-lamp-01`, `fur-rubbish-bin-01` y `fur-flagpole-chile-01` (delega en `chilean_flag.gd::build_flagpole`; la firma no cambia).
- `traffic_light_system.gd` y `street_sign_system.gd` ahora construyen con el kit, con reemplazos puntuales.
  - No cambian las posiciones, la reserva en SpatialOccupancy ni los nombres de nodos que usan los validadores.
  - Luminarias y basureros siguen en una malla cada uno.
- Cambios visibles menores:
  - Las ampolletas del semáforo pasan de esferas a discos y los cilindros no tienen anillos intermedios (de 588 a menos de 300 triángulos).
  - El brazo de la luminaria ahora apunta a la calle.
  - La bandera normal baja de una grilla de 16×8 a 12×6 y el remate de 8×4 a 6×3; la gigante no cambia.
  - Se corrigió la normal invertida de la cara trasera de la estrella.
- Calidad:
  - El semáforo tiene lentes rojo, ámbar y verde (oscuros apagados, emisivo el encendido) y viseras.
  - El paradero RED es ahora un refugio: estructura gris, techo con franja roja, vidrio, banca y tótem con cabezal rojo y recorridos. Mira hacia la calle.
  - Captura en el juego: `screenshots/mobiliario_semaforo_paradero.png` y `screenshots/mobiliario_paradero_cerca.png`.
- QA y validate: 0 errores. Quedan avisos de pivote: el pivote está al pie del poste, a propósito.
- `audit_world.sh --no-shots`: A4 pasa (0 volúmenes sobre la calzada). A5 solo marca vehículos.

## 2026-12-21: Red vial, veredas y suelo como partición plana (sin superficies apiladas)

- `tools/osm/fetch_santiago_centro.py` (requiere `shapely` ≥ 2.1; falla con un mensaje claro si falta):
  - no dibuja en superficie túneles, pasos bajo edificios ni vías con `layer < 0` (Paso Bajo Nivel Bandera y su rampa): quedan en `underground_ways`;
  - las áreas peatonales OSM (`area=yes`) son polígonos (`pedestrian_areas`), no cintas de 11 m;
  - accesos privados (`service` + `access=private|no`) no son calzada; bahías de servicio pegadas a una calle y conectores de menos de 12 m se funden con su calle; se descartan retazos vehiculares desconectados;
  - tramos subdivididos (≤ 5 m cerca de cruces, ≤ 20 m a media cuadra) con nodos sintéticos de id negativo; los nodos OSM no cambian;
  - suelo calculado como **una partición plana anudada a 1 cm**: asfalto, cajón de cada cruce, vereda perimetral (3 m, esquinas redondeadas 2,5 m), lote, paseos, bandejones (Alameda, sin el Óvalo Bicentenario), veredas de las calles fuera de las manzanas, tope y cara de solera (amarilla a 4,5 m de cada cruce) y juntas de baldosa; cada manzana trae su malla en `blocks[].ground` y lo demás va en `surfaces`; cada intersección trae su parche en `pad`;
  - demarcación precalculada (`surfaces.markings`): pasos de cebra perpendiculares en los cruces peatonales OSM, líneas de detención, flechas por pista, separadores discontinuos, eje doble amarillo y borde amarillo continuo de las pistas SOLO BUS (`psv:lanes`); nada se pinta dentro de un cruce ni sobre otra línea;
  - `sidewalk_polygon` y `lot_polygon` son polígonos simples validados (simple, área > 0, giro fijo); el script aborta si alguno no lo es. `extra_lot_polygons` (nuevo) lleva los trozos de lote separados por una vía de servicio;
  - los id `blk-stgo-NNN` se conservan con `data/osm/santiago_centro_block_ids.json`. Ya no existen como manzana 001, 012, 013, 023, 040, 044, 045, 057, 065 y 066 (eran caras entre contornos de áreas peatonales o bandejones) ni 024 (se une a 022: Valentín Letelier pasa bajo un edificio). Nuevas: 067 y siguientes;
  - el JSON se escribe compacto (≈ 5 MB).
- `scripts/world/road_network_generator.gd`: dibuja `surfaces` (asfalto, paseos, bandejones, veredas exteriores, soleras, demarcación) con colisión para las plataformas; plano base con **huecos rectangulares parametrizables** (`ground_holes`; por defecto los 2 pozos del CCLM) en malla y colisión; utilidades estáticas compartidas (`tri_up`, `add_indexed`, `add_lines`, `add_curb_faces`, `add_collision`). Un solo tono de asfalto: ya no existe la malla `PrimaryRoads`.
- `intersection_system.gd`, `sidewalk_system.gd`, `urban_block_system.gd`: dibujan el suelo precalculado; conservan el método anterior solo como respaldo si el JSON no trae esos datos.
- Caras hacia arriba: el orden de vértices se decide por el giro real (antes calzadas, demarcación, parches, paseos y juntas quedaban descartados por `cull_back`).
- Calzadas de adoquín o baldosa (`surface=sett|paving_stones…` en OSM: calle Plaza de Armas, Merced, Compañía, Moneda frente al palacio, tramos de Morandé, Teatinos y Agustinas): siguen siendo calzada a 0,02, pero en piedra gris `#8d8a84` (`surfaces.stone_roads` → malla `StoneCarriageways`).
- Huecos del suelo: además del plano base, veredas, lotes, paseos, bandejones y sus colisiones se recortan en `ground_holes` (`add_indexed(..., holes)`); ya no se camina sobre el vacío de los pozos del CCLM. `SidewalkSystem` y `UrbanBlockSystem` tienen su propia propiedad `ground_holes`.
- Demarcación: línea de borde blanca continua en las avenidas primarias y achurado en las puntas de bandejón que no terminan dentro de un cruce.
- Límite del área jugable: los 4 muros invisibles (x = −522 / 563, z = −599 / 582, sin moverlos) tienen remate visible, una barrera de hormigón por módulos con la cara interior en la cara de la colisión y cierre de obra a franjas amarillas donde una calzada llega al borde (`_build_boundary_barrier`, mallas `LimitBarrier*`). El suelo dibujado (calzada, vereda, demarcación) termina en la barrera; la red de datos sigue para el tráfico. Geometría procedural del generador de calles: no hay asset de biblioteca para vallas. Capturas: `tools/qa/border_shots.sh` → `screenshots/borde_*.png`.
- `road_system.gd`: `get_lane_centerline` mantiene la pista dentro de la calzada (eje a no menos de 1,5 m de la solera; pista única al eje si no caben dos sentidos). Nuevas `get_carriageway_width(seg)` y `fits_two_way_lanes(seg)`.
- shapely no se instala en el Python del sistema: `python3 -m venv .venv && .venv/bin/pip install "shapely>=2.1"` y correr el script con `.venv/bin/python`.
- Alturas: asfalto 0,02; cruces 0,024; demarcación 0,034 (amarilla 0,038); veredas, paseos y bandejones 0,14; juntas, franja de paseo, lotes y tope de solera 0,145. Paseos y veredas en granito gris `#b4b0a8` / `#9c9890`.

## 2026-12-21: Plaza de Armas, U. de Chile y Torre Entel sobre OpenStreetMap

- `tools/osm/extract_barrio_civico.py` ahora tiene zonas: `civico` (ampliada a x ≥ −300 para la base de la Torre Entel, + huellas de U. de Chile y Entel) y `plaza_armas` → `data/osm/plaza_de_armas.json`.
- Kit de edificios: `classic_building` (neoclásico con galería/portal, rejas en el piso 1, balcones, balaustrada o mansarda con lucarnas) y `curtain_wall_building` (muro cortina con losas y montantes, podio de piedra, remate escalonado).
- Assets nuevos, con QA, validate y z-fighting del kit en 0:
  - `bld-catedral-santiago-01`: torres gemelas reutilizando `arch-bell-tower-01`, frontón, 3 portales y cúpula;
  - `bld-palacio-arzobispal-01`;
  - `bld-correo-central-01`: mansarda;
  - `bld-museo-historico-nacional-01`: arcada y Torre del Reloj;
  - `bld-municipalidad-santiago-01`;
  - `bld-portal-fernandez-concha-01`: galería transitable;
  - `bld-portal-bulnes-01`;
  - `bld-torre-plaza-armas-01`: muro cortina `#2d4559` en lugar de la caja azul;
  - `bld-edificio-patrimonial-01`: genérico del centro.
- `scripts/world/plaza_de_armas_builder.gd` rehecho desde OSM:
  - explanada en el polígono de la plaza recortada contra calzadas y veredas vecinas, con ejes de granito y jardineras OSM con solerilla;
  - pileta del Monumento a la Libertad Americana y Odeón en su posición OSM (costado oriente);
  - Pedro de Valdivia ecuestre y estatuas OSM, hito Km 0 (posición aproximada);
  - bancas de madera, faroles y torres de iluminación;
  - kioscos y accesos de Metro en sus 4 puntos OSM;
  - edificios perimetrales en huellas OSM.
  Arbolado desde los árboles OSM, con predominio de palmas en la plaza.
- U. de Chile: reubicada en su rectángulo OSM (antes 9,3 m corrida y 6° girada) y color ocre apagado `#cdb682`.
- Torre Entel: ancho ajustado a su huella OSM (`radius_scale` 0,78) y centrada en ella; su edificio base ya existe.
- Correcciones del Barrio Cívico tras la auditoría de stgo-f8:
  - singulares recortados contra calzadas, con medianeras;
  - recorte con margen de 0,9 m (lo que sobresalen pilastras y cornisas) y extremos redondeados;
  - suelo cívico sin pisar la vereda perimetral;
  - La Moneda más baja de tono (`#e2d8c4` / `#e9e1d1`), agua menos saturada (`#5b7d84`), bronce más claro y sin alcorques bajo los prados.
- Validador: 7 capturas nuevas (`v3_teatro_nacional`, `v4_plaza_armas_*`, `v4_uchile_alameda`, `v4_torre_entel`). `tools/qa/world_precision.sh` → **RESULTADO: OK**: 0 colisiones, 0 objetos dentro de volúmenes, 0 invasiones, 0 z-fighting en las zonas auditadas, letreros OK, manejo OK, FPS mínimo 60,2.

## 2026-12-21: Biblioteca de personajes y props completa y organizada

- Inventario: todas las fichas de personaje ya tenían asset (Roberto = `chr-player-01`). Faltaba hacer visibles y nombrar las variantes de las familias, y registrar los objetos de mano y las armas.
- Familias con variantes nombradas (`manifest.variants`) y visibles: un render por variante (`renders/vNN-<nombre>.png`) y una hoja `renders/variants.png` como preview.
  - Están `chr-frog-office-01` (10 ranas), `chr-rat-zombie-01` (10 ratas, con `weapon` y `ai`) y `chr-carabinero-01` (12).
  - Geometría sin cambios: la regresión no muestra diferencias.
- Nuevos `prop-hand-objects-01` (12 objetos de mano: maletín, cartera, lonchera, café, carpeta, cuaderno, planilla, papeles, bastón, radio, luma y carabina) y `prop-rat-weapons-01` (bate, cuchillo, fierro, piedras, botella y piedra arrojadiza).
  - Usan `character_props.gd::standalone(kind)`, la misma geometría del juego.
- Herramientas:
  - `asset_exporter.gd` dibuja las variantes. Los assets sin `VARIANT_COUNT` exportan igual que antes; se comprobó byte a byte.
  - `assetctl.py search` busca variantes y `validate` da error si `variants` no coincide con `VARIANT_COUNT`.
  - La galería (`studio.js`) tiene un panel «Variantes» y busca por variante.

## 2026-12-21: Vegetación registrada en la biblioteca

- Kit nuevo `scripts/kit/vegetation_kit.gd`: fuente única de la geometría de las 9 mallas que `VegetationSystem` armaba en línea (una función por especie, `mesh(kind)`, `material()` y `build(kind)`).
- 9 assets nuevos (0.1.0, `review`), con generadores que solo delegan al kit: `veg-plane-tree-01` (plátano oriental), `veg-quillay-01`, `veg-sweetgum-01` (liquidámbar), `veg-purple-plum-01` (ciruelo de flor), `veg-palm-02` (palma chilena de estípite recto; `veg-palm-01` es la del prototipo y no se tocó), `veg-jacaranda-01`, `veg-shrub-01`, `veg-flower-bed-01` y `veg-tree-pit-01` (alcorque).
- Misma apariencia con menos triángulos: el kit no genera los anillos coplanares de los cilindros, los triángulos degenerados de las esferas ni, en la palma, las tapas y caras de fronda ocultas. Plátano 612 → 372, palma 598 → 384; todas dentro del presupuesto de 400.
- Pendiente: `scripts/world/vegetation_system.gd` aún usa sus `_mesh_*` propias; falta pasarlo al kit (lo edita otra sesión).

## 2026-12-21: Reacciones de carabineros y ranas

- Carabineros (`carabinero_npc.gd`):
  - Solo atacan si el jugador los golpea. Nunca por cercanía, por correr ni por golpes de otros.
  - Contraatacan con un puñetazo (`punch_right`; daño 8 y empuje 4,5) mediante `take_damage` del jugador, como los mobs, sin cambiar el combate.
  - Al terminar la alerta vuelven a su puesto o ruta. Funciona en los modos `GUARD`, `PATROL` y `TRAFFIC`.
- Ranas (`office_worker.gd`; `npc_body.gd` sin cambios):
  - Al ser golpeadas huyen corriendo (`run`, 3,8 m/s) hacia el punto de su ruta de vereda más cercano que las aleje del atacante y que tenga línea recta despejada. Si se atascan, prueban otra dirección.
  - Se calman a los 4,5 s o a 14 m del atacante.
  - Las ranas a 6 m o menos también huyen (70 % del tiempo), sin contagiar a otras.
- Pruebas:
  - Sin ventana, 21 casos: los tres modos, golpe de otro, contraataque, regreso, rana que huye, vecina y lejana.
  - En el juego real: el jugador cerca sin golpear no recibe daño; tras su golpe, el carabinero contraataca y la salud baja de 100 a 92; la rana corre por la vereda. Capturas: `screenshots/carabinero_contraataque.png` y `screenshots/rana_huye.png`.

## 2026-12-21: Barrio Cívico y La Moneda sobre OpenStreetMap

- `bld-palacio-la-moneda-01` 0.2.0: rehecho con el kit de edificios sobre el rectángulo OSM (relation 394238: 103,1 × 112,1 m). Antes estaba 9 m al norte, sobre la calzada de calle Moneda.
  - Patios en su lugar real: Cañones, Naranjos (con la Pila de Meléndez y sus jardines), Camelias y Canelos.
  - Cuatro fachadas con ritmo de 5,5 m, cuerpos centrales norte (3 pisos) y sur, columnas toscanas pareadas, balaustrada con remates y la puerta de Morandé 80.
  - Paleta: estuco `#e8e0cf`, zócalo `#afa89a`, techos `#5c6168`.
  - 6 750 triángulos, 9 superficies.
- Kit nuevo `scripts/kit/building_kit.gd`: una malla por material, cajas registradas para auditar z-fighting y `civic_facade_building` sobre cualquier huella poligonal. Documentado en [docs/BUILDING_PIPELINE.md](BUILDING_PIPELINE.md).
- Assets nuevos:
  - `bld-barrio-civico-01`: genérico de huella OSM; `build_many` arma muchos en una sola malla;
  - `bld-ministerio-hacienda-01`: escalonado;
  - `bld-intendencia-santiago-01`: torreón con cúpula;
  - `bld-bancoestado-casa-matriz-01`: pilastras colosales y marquesina del Teatro Nacional Chileno (Morandé 25);
  - `bld-ministerio-obras-publicas-01`.
  QA y validate: 0 errores.
- Extractor `tools/osm/extract_barrio_civico.py` → `data/osm/barrio_civico.json`: huellas, plazas, prados, aguas y puntos reales (estatuas, mástiles, accesos, árboles).
- `scripts/world/civic_district_builder.gd` rehecho desde OSM:
  - granito en las manzanas cívicas y prados con solerilla;
  - espejos de agua con borde a 0,35 y lámina a 0,28, y piletas;
  - 14 mástiles y 6 estatuas en sus puntos OSM;
  - 10 lucarnas y 2 pozos de acceso del CCLM;
  - Óvalo Bicentenario con mástil de 61 m y San Martín ecuestre;
  - guardia de La Moneda con `chr-carabinero-guard-01` (`carabinero_npc.gd` en modo GUARD) y garitas;
  - 129 huellas OSM como edificios, recortadas contra calzadas y vecinas al construir.
  Reemplaza los 10 "Ministerio_N" genéricos de franjas azules.
- `scripts/world/spatial_occupancy.gd`:
  - huellas poligonales (`register_polygon`, que `is_free` respeta);
  - `allow_inside` en cajas;
  - auditorías `find_box_overlaps`, `find_polygon_overlaps` y `find_circle_box_overlaps`.
- `scripts/world/vegetation_system.gd`: los árboles del Barrio Cívico salen de OSM (`extra_trees`, validados contra calzada al construir), con naranjos en el Patio de los Naranjos. Se quitan las secciones de coordenadas inventadas de las plazas cívicas.
- `tools/godot/validate_world_precision.gd` + `tools/qa/world_precision.sh`:
  - colisiones entre volúmenes y objetos dentro de volúmenes;
  - huellas sobre calzada y actores con meta `ground_check`;
  - z-fighting con grilla espacial sobre BoxMesh y cajas del kit;
  - manejo por Alameda, Morandé y Teatinos con partida sin vehículos y FPS mínimo de todas las corridas;
  - 13 capturas `v3_*`.
  `tools/qa/kit_zfight.sh` audita un asset del kit.
- Resultado: 0 colisiones, 0 z-fighting, 0 invasiones en el Barrio Cívico. Fallan solo la Catedral y la Municipalidad (Plaza de Armas, siguiente tarea).
- Pendiente de la red vial (otra sesión): plano base con huecos para los pozos del CCLM y bandejón de la Alameda.

## 2026-12-21: Flota nueva de vehículos (superdeportivos, normales y eléctricos)

- 9 vehículos nuevos (`review`, v0.1.0), todos fichas del catálogo:
  - superdeportivos: `veh-lamborghini-huracan-01`, `veh-ferrari-f8-01` y `veh-audi-r8-01`;
  - normales: `veh-volkswagen-golf-01`, `veh-mazda-3-01`, `veh-hyundai-tucson-01` y `veh-chevrolet-onix-01`;
  - eléctricos: `veh-tesla-model3-01` y `veh-byd-seal-01`.
- Carrocerías nuevas en `BASE`: `supercar`, `hatchback`, `fastback` y `crossover`. Las medidas de planta son reales. Techo y asiento siguen el contrato de altura (≥ 1,45 m), por eso los superdeportivos miden 1,40 m de alto (los reales, ~1,17–1,24 m).
- Opciones nuevas del kit de vehículos, apagadas por defecto:
  - `features`: `splitter`, `diffuser`, `side_intakes`, `gt_wing`, `ev_grille` y `rear_lightbar`;
  - claves `grille` (`bars` | `intake`) y `exhausts`;
  - `paint.blade` y `paint.wing`.
  Con estas opciones apagadas los 11 vehículos previos quedan idénticos: se re-exportaron, `regress` no muestra cambios y QA da 0 errores.
- Presets nuevos en `vehicle_presets.gd`: `supercar(brand)`, `civilian(key)` y `electric(brand)`.
- `vehicle_drive_test.gd`:
  - 20 casos;
  - vuelve a presionar en cada paso de física las acciones mantenidas. Godot suelta las teclas cuando su ventana pierde el foco (por ejemplo, porque otra sesión abre Godot), y eso dejaba autos sin acelerar o sin doblar a mitad de prueba: eran las fallas intermitentes del sedán, del taxi y del R8.
- QA de los 9: 0 errores, entre 3 600 y 3 850 triángulos y 8 superficies.
- Integración en el mundo, en `scripts/world/vehicle_spawner.gd`. Copia del anterior: `scripts/legacy/vehicle_spawner_antes_flota.gd.txt`.
  - Todo se calcula contra `road_system` al construir; no hay coordenadas fijas.
  - Estacionados: junto a la solera izquierda de calles de un sentido con 2 o más pistas y 7 m o más (buses: 10 m o más). La Alameda se incluye, junto al bandejón. Quedan lejos de cruces (0,9 × ancho + medio largo + 2 m) y de pasos de cebra OSM, con las 4 esquinas de la huella sobre la calzada.
  - Ninguna huella se solapa con otra ni con `SpatialOccupancy`; cada estacionado queda registrado como caja `vehicle`.
  - Superdeportivos junto a las calles Moneda, Plaza de Armas y la Alameda.
  - Patrullas en el grupo `carabineros_parked`.
  - Tráfico IA: 13 vehículos, incluidos Golf, Mazda 3, Tucson, Onix, Tesla y BYD.
  - `spawn_all` recibe `occupancy` (opcional).
- Tráfico IA, en `scripts/world/vehicle_traffic_system.gd`. Copia del anterior: `scripts/legacy/vehicle_traffic_system_antes_flota.gd.txt`.
  - La pista se acerca al eje si el vehículo no cabe: el borde queda al menos 0,2 m dentro de la calzada.
  - No entra a calles más angostas que el vehículo + 1 m.
  - Los vehículos de más de 6 m llegan hasta el cruce antes de doblar, para que la cola no corte la esquina.
  - Cada vehículo arranca hacia el primer punto de la pista que tiene delante.

## 2026-12-21: Familia de Carabineros de Chile

- Nuevo `chr-carabinero-01` (ficha `CARABINEROS`): 12 variantes de hombres y mujeres, gordos, altos, flacos y chicos.
  - Llevan quepí verde, guerrera, chaqueta institucional o camisa verde oliva, y algunos chaleco reflectante de tránsito o chaleco táctico.
  - Llevan cinturón táctico y bototos, y algunos radio, luma o libreta.
  - Tienen entre 3 066 y 3 594 triángulos, en 2 superficies.
- Opciones nuevas del kit, apagadas por defecto:
  - `top.hoops`, `top.pouches` y `top.arm_sleeve`;
  - `gloves`;
  - `props: radio` y `baton`.
- Con `head.hat`, los mechones que nacen bajo la gorra ya no se dibujan. Afecta solo a personajes con gorra.
- La gorra y el cinturón usan menos segmentos. `chr-carabinero-guard-01` pasa de 3 770 a 3 566 triángulos.
- Comportamiento `scripts/npc/carabinero_npc.gd`, con los modos `GUARD`, `PATROL` (con `partner` camina en pareja) y `TRAFFIC`.
  - Al jugador lo miran y lo saludan.
  - Si los golpean, la guardia encara al jugador; patrulla y tránsito lo persiguen sin pasar `leash` y vuelven a su puesto. No atacan.
- Colocación en el mundo: `scripts/npc/carabinero_spawner.gd`, llamado desde `npc_spawner.gd` (reemplazo puntual; `santiago_world_manager.gd` le pasa `occupancy` y `road_system`). Pone:
  - parejas de patrulla en 3 paseos peatonales y en veredas cerca del inicio, de la Plaza de Armas y de la Alameda;
  - 3 de tránsito en esquinas;
  - 2 guardias provisorios en la Casa Central de la U. de Chile;
  - parejas junto a las patrullas estacionadas.
  Cada puesto pasa por `try_reserve_circle` y `is_on_road`, y las rutas se empujan fuera de la calzada al construir. Hoy aparecen 25 a 29 carabineros.
- `audit_world.sh --no-shots`: ningún carabinero de la familia aparece en A5. Capturas: `screenshots/carabineros_*.png`.
- QA de las dos familias de Carabineros: 0 errores. Regresión: sin cambios en los demás personajes.

## 2026-12-21: Carabinero de guardia

- Nuevo NPC `chr-carabinero-guard-01` (ficha `CARABINERO`), de la Guardia de Palacio de La Moneda, con el uniforme de invierno: quepí verde, guerrera verde oliva de cuello alto, terciado y cinturón blancos, pantalón verde, botas negras de montar y carabina con bayoneta.
- Opciones reutilizables nuevas del kit de personajes:
  - `head.hat` (`kepi` o `peaked`: gorra con visera, banda, barboquejo e insignia);
  - `top.type: tunic` (guerrera con `buttons` y `flaps`);
  - `shoes.type: riding` (bota de montar);
  - `extras: belt` (cinturón por fuera de la prenda, con hebilla);
  - `props: rifle` (carabina en descanso).
- Clip de locomoción nuevo `attention` (firme) en `anim-humanoid-locomotion-01`, agregado a `LOCO_STATES`.
- QA de todos los assets: 0 errores. Regresión: 0 cambios en los assets existentes.

## 2026-12-21: Mundo nuevo — Santiago Centro real (OpenStreetMap)

- **Reemplazo completo del mundo**: la plaza genérica anterior fue retirada de `scripts/main.gd` (respaldo recuperable en `scripts/legacy/main_plaza_legacy.gd`) y reemplazada por **Santiago Centro (Sector 01)** acotado por Santo Domingo, Alameda, San Martín y San Antonio (~905 × 901 m).
- **Datos geográficos reales**: `tools/osm/fetch_santiago_centro.py` descarga y cachea en `data/osm/santiago_centro.json` 757 segmentos viales (307 vehiculares, 194 de sentido único, paseos peatonales), 299 intersecciones, 56 conjuntos de semáforos, 273 cruces, 54 paraderos Red, 847 árboles y 66 manzanas urbanas (`© OpenStreetMap contributors`).
- **Arquitectura modular** en `scripts/world/`: `SantiagoWorldManager`, `GeographicDataImporter`, `RoadSystem`, `RoadNetworkGenerator`, `SidewalkSystem`, `IntersectionSystem`, `TrafficLightSystem`, `StreetSignSystem`, `UrbanBlockSystem` (`World → District → Block → Lot → Building` con manzanas vacías), `PedestrianNavigationSystem`, `NPCSpawner`, `VehicleSpawner` y `VehicleTrafficSystem`.
- **Integración de NPCs y vehículos existentes**: 18 ranas oficinistas y 8 ratas en veredas/paseos; 19 vehículos (buses Red rígido/eléctrico/articulado, taxis, Carabineros, sedán) entre estacionados conducibles y tráfico IA que respeta sentidos únicos y semáforos usando la física de `vehicle.gd`.
- **Palacio de La Moneda y Barrio Cívico**: `bld-palacio-la-moneda-01` remodelado desde fotos reales (techo plano con balaustrada y remates, cuerpo central de 3 pisos, ventanas con marcos, rejas y balcones con relieve, dos patios interiores visibles). Entorno en `scripts/world/civic_district_builder.gd`: Plaza de la Constitución (prados, senderos, 2 piletas, estatuas, faroles y 10 mástiles), Plaza de la Ciudadanía (espejos de agua, fuentes, césped), Bandera Bicentenario gigante en su óvalo de la Alameda, edificios del Barrio Cívico y Carabineros de guardia.
- **Shader de viento y bandera chilena**: `shaders/flag_wind.gdshader` + `scripts/world/chilean_flag.gd` con estrella blanca de 5 puntas (bandera gigante ondea más lento).
- **Precisión espacial, Plaza de Armas, U. de Chile, Torre Entel y arbolado real**:
  - `tools/osm/fetch_santiago_centro.py` calcula `sidewalk_polygon` y `lot_polygon` por ancho real de cada arista; `SidewalkSystem` usa colisiones poligonales (`ConcavePolygonShape3D`), juntas de baldosas y esquinas amarillas; `SpatialOccupancy` garantiza **0 superposiciones entre objetos** y **0 invasiones en calzada**.
  - Letreros negros de Santiago (`#181b20` con borde blanco, numeración y flecha de sentido) alineados matemáticamente al vector y `oneway` real de cada calle (`143/143 OK`).
  - `bld-palacio-la-moneda-01`: fachada sur (Alameda) remodelada con pórtico de 4 pares de columnas, Puerta de la Alameda, balcones, ático con balaustrada y Patio de los Naranjos (`0` errores QA).
  - Estudio botánico (`docs/research/SANTIAGO_URBAN_TREES.md`) y 6 especies reales en `VegetationSystem` vía `MultiMeshInstance3D` (`Plátano oriental`, `Quillay`, `Liquidámbar`, `Ciruelo Prunus`, `Palma chilena/canaria`, `Jacarandá` + arbustos, flores y alcorques, con `vertex_color_is_srgb = true`).
  - Nuevo `PlazaDeArmasBuilder` (explanada de granito, arboleda de palmas, pileta, Odeón, bancas de madera, Catedral Metropolitana, Correo Central, Museo Histórico con torre del reloj, Municipalidad y Portales) + ubicación real OSM de `bld-universidad-de-chile-01` (Alameda 1058) y `bld-entel-tower-01` (Alameda/Amunátegui). Estado detallado para continuidad en `continue.md`.
- **Verificación**: `validate_world_precision.gd` en Godot 4.3 (`components=1 [303/303]`, `superposiciones_objetos=0`, `invasiones_calzada=0`, `letreros mal_orientados=0/143`, `avg_fps=60.3`, capturas `screenshots/v2_*.png`).

## 2026-12-21: Combate ampliado, ratas con armas, pelo dinámico, objetos en uso, articulado que dobla

**Jugador y combate**
- Golpe fuerte (Q, L o clic central) y combos mixtos de hasta 4 golpes: 9 golpes nuevos (`hook`, `elbow`, `knee`, `backfist`, `roundhouse`, `hammer`, `sweep`, `shoulder_charge`, `dive_kick`), cadenas por contexto y botón, ramas según la mezcla y remates que cierran el combo (`docs/systems/COMBAT_SYSTEM.md`).
- Animaciones: idle con cambio de peso y mirada, caminar y correr con más torso, pie y mano; golpes existentes con carga, paso y recuperación.
- Gestos conectados: media vuelta al invertir la marcha (`turn_180`), mano a la manilla al subir a un vehículo (`interact`), festejo al derrotar a un enemigo (`kk_cheer`).
- Bernardo sin capucha.

**Personajes**
- Huesos dinámicos (`scripts/character/bone_dynamics.gd`, `KC.dyn`): pelo que se mueve con el personaje y choca con el cuerpo. Peinados `quiff` (Bernardo) y `flow` (Eloísa, melena larga).
- Objetos en uso (`scripts/character/prop_carry.gd`): poses de agarre y de uso por objeto. Las ranas sostienen el café, la carpeta o la planilla y los usan cada tanto; miran el reloj. Saludan al jugador (`wave`). 7 ranas en la plaza.
- Pestañeo en las tres especies (`face_blink.gd`, malla `Lids`); cierran los ojos al recibir un golpe.
- Eloísa: chaqueta motoquera con herrajes y medias rotas.

**Ratas** (`docs/systems/ENEMIES.md`)
- Armas con daño, alcance y ritmo propios: cuchillo, bate con clavos, fierro, bastón, botella, piedras que lanzan.
- Tipos: callejera, veloz, bruta (embiste y aguanta), lanzadora (mantiene distancia), saltadora, vieja (su grito enfurece a las demás). Esquivan golpes. Clips `swing`, `stab`, `throw`, `howl`, `pounce`. 6 ratas en la plaza.

**Vehículos**
- Cámara según el tamaño del vehículo (los buses se ven enteros).
- El bus articulado dobla: nodo `Trailer` con rótula, modelo cinemático y colisión que gira con él.
- Más detalle de serie (parrilla, neblineros, molduras, limpiaparabrisas, escape) y suciedad pintada por modelo (`dirt`).
- Luces de cada grupo en una malla (2 draw calls menos por vehículo); los rótulos dejan de dibujarse de lejos.

**Manejo**
- `assetctl.py drive` ahora mide 0→50 km/h, frenado, radio de giro, inclinación, reversa y ángulo del remolque contra rangos por clase; los 11 vehículos pasan (tabla en `docs/systems/VEHICLES.md`). Corregido un bug real que destapó la prueba: un vehículo estacionado se dormía y no aceleraba al subir.

**Animación externa**
- Retargeting hecho y verificado: `tools/godot/retarget_kaykit.gd` convierte clips de KayKit al rig del juego y mide el error (10,2° máximo). Asset `anim-kaykit-gestures-01` con 4 clips. `scripts/character/animation_set.gd` une clips procedurales y externos.

**Herramientas**
- Candado de Godot entre sesiones (`tools/qa/godot_lock.sh`), `tools/qa/capture.sh`, `tools/qa/check_scripts.sh`. El modo captura queda siempre encima (se pegaba si otra ventana lo tapaba).
- Skill nueva `enemy-design`; `animation-retargeting` ya no está marcada como no probada.

**Pruebas**: de 62 a 87 (H1–H11 golpes fuertes, R1–R8 ratas, G1–G5 vida de los personajes, P5b festejo).

## 2026-12-21: Casa Central de la Universidad de Chile

- Nuevo `bld-universidad-de-chile-01` (review), desde `referencias/edificios/universidad-de-chile-1…9.png`: fachada neoclásica de 72 m con tres cuerpos con frontón, balaustrada, cúpula trasera, estatua de Andrés Bello y reja. 7 272 triángulos y 10 superficies. Reutiliza `arch-arched-opening-01`.
- En el mundo: `UniversidadDeChile` en (-102, 0, 0), rotación 90°, `depth` 36, fuera del muro oeste. Captura `udch`: 86/87 PASS (falla G4 pelo, ajena); FPS promedio 371.
- No verificado: colisiones en juego (fuera del área jugable, no se puede llegar caminando).

## 2026-12-21: Torre Entel

- Nuevo `bld-entel-tower-01` (review): Torre Entel a escala real (127 m) desde tres fotos del usuario. 2 356 triángulos, 10 superficies. Pantalla LED emisiva con logo `e)` en `Label3D`.
- Rango de escala de `buildings` en `assetctl.py` y `tools/godot/asset_qa.gd`: 80 → 140 m.
- En el mundo: `TorreEntel` en (-95, 0, -95), rotación 45°, fuera del área jugable (`docs/WORLD_DESIGN.md`). Captura `entel`: 82/86 PASS; las 4 fallas (G1, G3, G4, G5) son pruebas nuevas de trabajo paralelo, no de la torre. FPS promedio 336 (antes 354 en `c2`, con otros cambios de por medio).
- La regresión muestra cambios en `chr-*` y `veh-bus-red-articulated-01` que vienen de trabajo paralelo; su línea base no se tocó.

## 2026-12-21: Look nuevo de Bernardo y Eloísa

- `chr-bernardo-01` 1.1.0: chaqueta deportiva negra cerrada (cuello alto, cierre, dos franjas blancas por manga, sin logos), bermuda de mezclilla negra ancha bajo la rodilla, calcetines blancos, zapatillas negras con puntera blanca, lentes de sol, cadena de billetera, pelo negro. Conserva `quiff`, `scale` y la cara. Referencia de estilo: `referencias/personajes/bernardo-look-2.png`.
- `chr-eloisa-01` 1.1.0: vestido tubo blanco (top strapless + minifalda ajustada), cinturón con argolla plateada y correa colgante con hueso dinámico, bototos negros; pelo `flow` castaño rojizo con flequillo recto, sin mechón azul. Referencia de estilo: `referencias/personajes/eloisa-look-2.png`.
- Kit (opciones nuevas; sus valores por defecto no cambian a nadie): `top.type` `track` (con `stand`, `stripes`, `stripe_color` y cierre en prenda cerrada) y `tube` (`strapless`); `bottom.length` (shorts con tubo propio; `fit` ensancha solo el short) y `bottom.flare`; `shoes.toe`, `shoes.socks` / `sock_height`; `glasses: sun`; extras `wallet_chain` y `ring_belt`.

## 2026-12-21: Roberto y personajes de Santiago

- Eliminados los deprecados `chr-bernardo-chibi-01`, `chr-bernardo-ia-01` y `chr-bernardo-kaykit-01` (carpetas borradas y quitados de la línea base).
- `chr-player-01` 3.0.0 (review): **Roberto**, rehecho como ficha `ROBERTO` del kit desde `referencias/personajes/roberto-*.png` (afro, ojos saltones, narigón, barba de puntos colorina). Sale de `deprecated`; la 2.1.0 queda en `versions/2.1.0/`.
- Nuevos (review): `chr-gabriel-01`, `chr-sebastian-01`, `chr-michelle-01`, `chr-salvador-01`, desde `referencias/personajes/<nombre>-1…3.png`. Solo en la galería (no jugables ni en el mundo).
- Kit (opciones nuevas, sin efecto en las fichas existentes): peinados `afro`, `slick`, `side` y claves `hair.low` / `hair.open`; `beard` (`full`, `mustache`, `stubble`); `iris`; `nose` con tamaño; lentes `thick`; extras `sash` (banda presidencial), `pearls`, `tattoo`. `KC.sweep` acepta `ring_bones` (la banda dobla con el torso).
- Segunda ronda (pedido del usuario):
  - Pelo sin pelones: la cortina de los costados sigue el cráneo fila por fila (antes la piel asomaba en sienes y nuca), se cierra hasta las sienes, lleva patillas y baja más atrás (`low`). Afecta a todos los peinados cortos, Bernardo incluido.
  - Edad: `head.age` (bolsas, surcos, patas de gallo) y `hair.temples` (canas en las patillas).
  - Corbata rehecha: hoja plana que se ensancha, punta y nudo. `top.closed` = terno abotonado.
  - Estaturas: Salvador 1,70 m, Gabriel 1,71 m, Michelle 1,56 m, Sebastián 1,66 m.
  - Salvador: mayor (age 0,85, canas, bigote entrecano, más barriga) y terno cerrado. Sebastián: camisa blanca sin corbata, con cinturón. Michelle: sin banda.
- No verificado: pruebas de juego (`--capture`), porque los personajes nuevos no están en el juego. La regresión muestra cambios en `chr-bernardo-01`, `chr-eloisa-01`, `chr-frog-office-01`, `chr-rat-zombie-01` y `veh-bus-red-articulated-01` que vienen de trabajo paralelo (pelo dinámico, agarre, animaciones), no de este cambio. Su línea base no se tocó.

## 2026-12-21: Pipeline de arte 3D (kits, biblia visual, calidad, skills)

**Sistema**
- `scripts/kit/`: kit de personajes (`character_kit`, `character_heads`, `character_props`), kit de vehículos (`vehicle_kit`), base común (`kit_common`) y catálogos de fichas (`character_catalog`, `vehicle_catalog`). Un asset de personaje o vehículo es una ficha; su generador no tiene geometría.
- `scripts/mesh/loft_mesh.gd`: color propio por anillo, grosor con forro, índice de anillo en UV2. `rig-humanoid-01`: `skinned_mesh` admite pesos mezclados por anillo (`ring_bones`): codos, rodillas y cintura doblan sin abrirse.
- Biblia visual nueva en `docs/ART_DIRECTION.md` (autorizada por el usuario) con hojas de contacto en `docs/art/`. Referencias del usuario guardadas en `referencias/`.
- Estudio técnico de KayKit: `docs/research/KAYKIT_STUDY.md`.

**Producción (todo con el pipeline)**
- Personajes 1.0.0: `chr-bernardo-01`, `chr-eloisa-01`, `chr-frog-office-01` (10 variantes), `chr-rat-zombie-01` (10 variantes). 2 200–3 500 triángulos y 1 draw call (2 en ratas).
- Vehículos: `veh-sedan-01` 1.0.0 rehecho; nuevos `veh-taxi-compact-01`, `veh-taxi-midsize-01`, `veh-taxi-old-01`, `veh-carabineros-suv-01`, `-sedan-01`, `-pickup-01`, `-camaro-01`, `veh-bus-red-01`, `veh-bus-red-electric-01`, `veh-bus-red-articulated-01`. Patentes chilenas, rótulos y recorridos (506–519) como `Label3D`.
- Conducción: `vehicle.gd` construye modelo y colisiones desde la ficha (`config.model_key`); presets `taxi(clave)`, `police(tipo)`, `bus(tipo, recorrido)`; baliza que destella y tercer eje del articulado en `vehicle_effects.gd`. Todos los vehículos están en el mundo (bordes este y oeste de la plaza).
- Animación: clips `interact`, `wave`, `turn_180` (31 en total; aún sin disparador en el juego).
- Deprecados: `chr-bernardo-ia-01`, `chr-bernardo-kaykit-01`, `chr-bernardo-chibi-01` (experimentos). `PLAYABLES` vuelve a Bernardo y Eloísa.

**Calidad**
- `assetctl.py qa` (`tools/godot/asset_qa.gd`): informe `qa.json` por asset: geometría, presupuestos, rig, pesos, clips, suelo, altura sentado, contrato de vehículos. `validate` y `approve` lo exigen.
- `assetctl.py regress` / `baseline`: regresión de medidas contra `tools/qa/baseline.json`.
- `assetctl.py drive`: conduce los 11 vehículos (reposo, aceleración, giro, frenado, reversa).
- `assetctl.py export` (ya no hace falta definir `GODOT`; termina Godot solo) y `catalog` (`docs/ASSET_CATALOG.md`).
- `tools/godot/studio.gd` + `tools/qa/studio.sh` + `tools/qa/contact_sheets.sh`: renders de inspección. Reemplazan a `character_studio.gd` (eliminado).

**Agentes y documentación**
- 16 skills nuevas en `.claude/skills/`. Reemplazan a `character-creator`, `vehicle-creator`, `animation-creator` y `asset-reviewer`.
- Documentos nuevos: `MODELING_GUIDELINES`, `CHARACTER_PIPELINE`, `VEHICLE_PIPELINE`, `ANIMATION_PIPELINE`, `MATERIALS_AND_TEXTURES`, `ASSET_QUALITY_STANDARDS`, `TESTING_GUIDELINES`, `AGENT_WORKFLOW`, `AGENT_ONBOARDING`, `ASSET_CATALOG`, `README` (índice). `AGENTS.md` reescrito.

**No verificado / pendiente**: manejo de buses y patrullas afinado a mano; fuelle del articulado (es rígido); retargeting de clips externos; desgaste y suciedad; expresiones animadas.

## 2026-12-21: Bernardo chibi
- `chr-bernardo-chibi-01` (review): Bernardo low poly de juguete (~2,5 cabezas, pose A), 2 686 triángulos, 1 material, esqueleto de `rig-humanoid-01` con proporciones propias (1,52 m; cabe sentado en el sedán). Jugable con Tab (cuarto personaje) o `-- --character=3`.
- `character_studio.gd`: encuadre manual (`--target_y`, `--dist`).

## 2026-12-21: Bernardo generado con IA y nuevas herramientas de personajes
- `chr-bernardo-ia-01` (review): Bernardo generado con Hunyuan3D-2.1 (Space gratuito) desde el boceto y preparado en Blender. ~12 000 triángulos, textura de 1024 px con la cara y el pelo del boceto proyectados, esqueleto compatible con `rig-humanoid-01` (articulaciones medidas en el modelo). Manos en el bolsillo: camina y conduce; los golpes no mueven los brazos. `chr-bernardo-01` no cambia de ID.
- `tools/blender/prepare_ia_character.py` (limpieza, escala, reducción, atlas, proyección de cara y recoloreo horneados) y `tools/blender/rig_ia_character.py` (esqueleto, pesos por distancia, brazos fijos o separados).
- `tools/godot/character_studio.gd`: estudio de capturas (fondo oscuro, base de piedra, luz principal/relleno/contorno, FOV 30), carga de GLB externos con reporte técnico y poses de animación (`--anim`, `--t`).
- `chr-bernardo-01` rehecho con mallas loft facetadas y pintadas (`scripts/mesh/loft_mesh.gd`, `mesh_kit.gd`), cara pintada en textura (`scripts/character/face_painter.gd`); 2 draw calls.
- `rig-humanoid-01`: `skinned_mesh` conserva color de vértice y UV (sin cambio visual para los demás personajes).
- Exportador: cuenta el color base de materiales estándar (`BaseMaterial3D`), no solo del shader facetado.
- Preset `cinematic`: saturación 1,0, contraste 1,06, más ambiente del cielo, sombra más suave y luz de contra fría (`rim_*` en el perfil).
- Referencias en `referencias/` (boceto, recortes, GLB generado).

## 2026-12-20: Vehículos (primera entrega: autos)
- Arquitectura en `scripts/vehicles/`: configuración y presets, controlador, física de rayos, transmisión automática, cámara, interacción, HUD, audio sintetizado y efectos. Ver `docs/systems/VEHICLES.md`.
- `veh-sedan-01` (review): sedán y taxi santiaguino, estacionados en la plaza.
- Subir y bajar con E: transición animada, asiento, búsqueda de espacio libre al bajar.
- Velocímetro, marcha, RPM, freno de mano y turbo leídos de la física real.
- Animación `drive_sit`. El giro de cámara con teclado pasa de Q/E a Z/X.
- Modo captura: 15 pruebas de vehículos (V1–V14 + V10b); `--tests=vehicles` y `--telemetry`.

## 2026-12-20: Personajes de la dirección 1 (Facetado Andino)
- `chr-bernardo-01` y `chr-eloisa-01` jugables (Tab cambia); `chr-frog-office-01` (5 variantes, NPC que camina); `chr-rat-zombie-01` (mob que persigue, golpea, muere y reaparece). `chr-player-01` deprecado.
- Vida del jugador (HUD), daño de mobs y reaparición; `scripts/npc/` (base, oficinista, rata).
- Escala de personajes en un nodo intermedio `Scale` (glTF descarta la escala de la raíz y del esqueleto).

## 2026-12-20: Movimiento ágil, combate por combos y movimiento contextual
- **Movimiento** (`player.gd`):
  - Máquina de estados con 11 estados y una tabla `INTERRUPTS` de la que salen todas las combinaciones.
  - Agacharse y caminar agachado (Ctrl/C).
  - Deslizamiento con fricción, pendiente y giro.
  - Esquiva direccional (clic derecho/K) que conserva parte del impulso.
  - Doble salto con mortal visual, coyote time y buffer de salto.
  - Impulso conservado en el aire.
  - 4 aterrizajes contextuales.
  - Inclinación procedural al acelerar y girar.
- **Combate** (`scripts/combat/`): combos de 3 golpes por ritmo con buffer, 6 contextos de ataque, medidor de flujo (LOW/FLOW/CRITICAL) con críticos por timing, cadena movimiento ↔ golpe (con tope), hitbox por consulta física (un golpe por objetivo y ataque), sacudida, hit-stop, partículas y hook de audio.
- **HUD**: medidor azul compacto con pulso de la ventana de crítico y textos de combo, cadena y crítico.
- **Animación**:
  - `CharacterAnimator` pasa a `AnimationTree` (locomoción + capa de acciones `OneShot`) y deja de decidir estados.
  - `anim-humanoid-locomotion-01` 0.2.0 (review): 23 clips.
- **Personaje**:
  - `chr-player-01` 2.1.0 (review): cuerpo atlético (torso en V, deltoides, muslos y pantorrillas).
  - `rig-humanoid-01` 0.2.0 (review): hombros más anchos (los brazos se separan 4 cm). Es compatible con las animaciones porque solo cambian posiciones de reposo.
- **Mundo**: `prop-training-dummy-01` (review), 2 en la plaza, contrato `take_hit()` para objetivos futuros.
- **Pruebas**: modo captura con 40 verificaciones de gameplay (todas PASS) y captura del HUD.
- **Correcciones durante el trabajo**:
  - El hit-stop podía dejar el juego en cámara lenta (comparación de milisegundos; ahora usa un contador).
  - El HUD tenía tamaño 0.
  - La bonificación de cadena no tenía tope.
  - `assetctl bump` decía archivar versiones que no archivaba.

## 2026-12-20: Rendimiento
- Diagnóstico: el juego está limitado por la **GPU** (~2.9 ms por cuadro), no por los draw calls (CPU de render ~0.3 ms).
- `LP.bake()`: fusión de mallas por material al instanciar (620 → 65 draw calls). Sin cambio de FPS hoy; prepara el mundo para crecer.
- Glow desactivado en `cinematic`: sin diferencia visible y +33 % de FPS (238.8 → 318.6 en las mismas condiciones).
- Modo captura: reporta el CPU y la GPU de render y los draw calls; `--perf-off=` para medir cada efecto; `--no-bake`.

## 2026-12-20: Pipeline de assets y personaje v2

### Fase 1: Auditoría
- `docs/PROJECT_AUDIT.md`: estado previo (todo procedural, sin esqueleto, sin git ni documentación).

### Fase 2: Reglas y skills
- `AGENTS.md` (reglas compartidas) y `CLAUDE.md` (importa AGENTS.md).
- 10 skills en `.claude/skills/` (Claude Code); `.agents/skills` es un symlink para Codex.

### Fase 3: Biblioteca de assets
- Los assets salen de `scripts/main.gd` y `scripts/player.gd` hacia `asset-library/<categoría>/<id>/source/generator.gd`:
  - **Edificios**: iglesia, casa, galería.
  - **Detalles arquitectónicos**: arco, cruz, torre campanario.
  - **Vegetación**: árbol, palmera, pasto.
  - **Mobiliario**: banca.
  - **Material y personaje**: el material facetado y el jugador v1.
- `main.gd` ahora solo compone. El mundo es idéntico: 0.11 % de píxeles distintos en la captura (las nubes se mueven).
- Convención: frente de los assets hacia +Z. La iglesia y la galería se reubicaron para conservar la posición final.
- `LP.v3()` y `LP.col()` leen parámetros desde JSON.

### Fase 4: Manifiestos y registro
- `manifest.json` (autoría) + `stats.json` (generado) + `registry.json/js` (agregado).
- `tools/godot/asset_exporter.tscn`: GLB, re-import de validación, previews y stats.
- `tools/asset_pipeline/assetctl.py`: search, show, where, new, bump, status, approve, deprecate, validate, registry.
- Los 12 assets existentes quedan aprobados en la versión 1.0.0, con instantánea.

### Fase 5: Santiago Asset Studio
- Galería estática en `tools/asset-studio/` con detalle, dependencias, referencias, versiones y comparación.

### Fase 6: Personaje
- `rig-humanoid-01` 0.1.0 (review): 17 huesos `SkeletonProfileHumanoid`, skinning rígido en una malla.
- `anim-humanoid-locomotion-01` 0.1.0 (review): idle, walk, run, jump, fall, land.
- `chr-player-01` 2.0.0 (review): rodillas, codos, manos, ropa con detalles, afro con más volumen, 10 superficies. La v1.0.0 queda en `versions/`.
- `scripts/character/character_animator.gd`: estados con crossfade y `speed_scale` según la velocidad.
- `player.gd`: usa el modelo v2 y el animador. El movimiento y la cámara no cambiaron.
- Modo captura: la prueba de animación en el juego genera `<tag>_anim.png` y verifica el estado esperado en 9 momentos.

### Fase 7: Validación
- Validador probado con 12 problemas sembrados; se corrigieron 3 defectos (IDs duplicados, aprobación sin preview, orden de `approve`).
- Flujo de modificación segura probado de punta a punta en una copia (`fur-bench-01` 1.0.0 → 1.1.0).
- Exportador: falla explícitamente si un generador no compila.

## 2026-12-20: Cielo
- Cielo con degradado facetado, franja dorada y halo solar; nubes de geometría (`scripts/sky/cloud_layer.gd`).

## 2026-12-20: Iluminación cinematográfica
- Renderer Mobile; perfiles de iluminación (`cinematic`, `legacy`); oclusión de contacto en el shader; modo captura con FPS. 218.9 → 364.4 FPS de promedio.

## 2026-12-20: Prototipo
- Plaza con iglesia, personaje controlable y estilo low poly facetado.
