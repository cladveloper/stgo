# Diseño del mundo — Santiago Centro (Sector 01)

El mundo activo del juego (`main.tscn` → `scripts/main.gd`) es una reconstrucción geográficamente fiel de **Santiago Centro, Chile**, acotada por:

- **Norte**: Santo Domingo (`z ≈ -484 m`)
- **Sur**: Av. Libertador Bernardo O'Higgins / Alameda (`z ≈ +417 m`)
- **Oeste**: San Martín (`x ≈ -432 m`)
- **Este**: San Antonio (`x ≈ +473 m`)

Origen local `(0, 0, 0)` en lat `-33.4407`, lon `-70.6533` (+X = Este, +Z = Sur, Y arriba en metros).

## Datos geográficos y atribución

- Fuente primaria: **OpenStreetMap** (`© OpenStreetMap contributors`, licencia ODbL).
- Descarga y caché local: `tools/osm/fetch_santiago_centro.py` → `data/osm/santiago_centro_raw.json` y `data/osm/santiago_centro.json`. El juego lee exclusivamente el JSON cacheado local (sin dependencias de red en tiempo de ejecución).
- Regenerar: `python3 tools/osm/fetch_santiago_centro.py` (con `--refresh` vuelve a descargar; `--out=<ruta>` escribe en otro archivo para probar). Requiere `shapely` ≥ 2.1, que no se instala en el Python del sistema: crear un entorno virtual en la raíz del repo con `python3 -m venv .venv && .venv/bin/pip install "shapely>=2.1"` y correr `.venv/bin/python tools/osm/fetch_santiago_centro.py`. Sin shapely el script aborta con ese mismo mensaje.
- **Aproximaciones documentadas**: cuando OSM omite `width`, `lanes` o `maxspeed` en un segmento, `fetch_santiago_centro.py` asigna valores estándar chilenos según la clasificación `highway` (p. ej. `primary` ≥ 10 m, `residential` ≥ 6.5 m, paseos `pedestrian` 11 m, velocidad máxima urbana 40–50 km/h). Los semáforos cercanos (< 18 m) se agrupan por intersección en fases coordinadas Norte-Sur / Este-Oeste.

## Arquitectura modular (`scripts/world/`)

| Módulo | Responsabilidad |
|---|---|
| `santiago_world_manager.gd` | Orquestador del mundo, spawn del jugador (Paseo Ahumada) y ciclo de actores. |
| `geographic_data_importer.gd` | Carga `data/osm/santiago_centro.json` y convierte WGS84 ↔ coordenadas locales. |
| `road_system.gd` | Grafo vial con metadatos por segmento (nombre, sentido único, pistas, ancho, velocidad). |
| `road_network_generator.gd` | Plano base (con huecos parametrizables), asfalto, paseos, bandejones, veredas exteriores, soleras y demarcación, desde `surfaces` del JSON. Utilidades de malla compartidas. |
| `intersection_system.gd` | Índice de intersecciones y parche (cajón) de cada cruce, desde `intersections[].pad`. |
| `sidewalk_system.gd` | Vereda perimetral de cada manzana (`y = 0.14 m`), soleras, juntas y colisión, desde `blocks[].ground`. |
| `urban_block_system.gd` | Jerarquía `World -> District -> Block -> Lot -> Building` y suelo de los lotes vacíos. |
| `traffic_light_system.gd` | 56 controladores de semáforos estilo Santiago con fases dinámicas. |
| `street_sign_system.gd` | Placas verdes de calle, paraderos RED Metropolitana, luminarias, basureros, bancas y arbolado OSM. |
| `pedestrian_navigation_system.gd` | Rutas peatonales sobre veredas y paseos (Ahumada, Estado, Bandera, Huérfanos). |
| `npc_spawner.gd` | Instancia ranas oficinistas (`chr-frog-office-01`) y ratas (`chr-rat-zombie-01`) en veredas. |
| `vehicle_spawner.gd` | Instancia vehículos existentes estacionados y en tráfico activo. |
| `vehicle_traffic_system.gd` | Conducción IA sobre `vehicle.gd` respetando sentidos únicos, semáforos y distancia. |
| `civic_district_builder.gd` | Barrio Cívico desde `data/osm/barrio_civico.json`: suelos, prados, aguas, monumentos, mástiles, CCLM, Óvalo Bicentenario, guardia de La Moneda y edificios con huella OSM. |
| `spatial_occupancy.gd` | Registro único de ocupación: círculos (objetos), cajas orientadas y huellas poligonales; auditorías de solapes. |

## Red vial y suelo

El suelo no se arma apilando cintas: `tools/osm/fetch_santiago_centro.py` calcula una **partición plana** (cada punto del suelo pertenece a una sola superficie) y el juego solo la dibuja.

1. **Limpieza de la red.** Fuera: túneles, pasos bajo edificios y vías con `layer < 0` (`underground_ways`), áreas peatonales (`pedestrian_areas`, polígonos), accesos privados, bahías de servicio pegadas a una calle y retazos desconectados. Los conectores de menos de 12 m se funden con su calle. Los tramos se subdividen (≤ 5 m junto a los cruces, ≤ 20 m a media cuadra) con nodos sintéticos de id negativo. La red debe quedar en 1 componente y el script lista cualquier par de calzadas solapadas sin nodo compartido.
2. **Calzada** = unión de las vías vehiculares ensanchadas a su ancho. Las de adoquín o baldosa (`surface=sett`, `paving_stones`…) se dibujan en piedra gris (`surfaces.stone_roads`), al mismo nivel que el asfalto. **Paseos** = vías `pedestrian`/`living_street` y la explanada sobre la rampa del paso bajo nivel, menos la calzada.
3. **Manzanas** = lo que queda entre calzadas y paseos (las vías de servicio no dividen manzanas, pero se recortan de su suelo). Esquinas redondeadas (2,5 m), vereda perimetral de 3 m y lote interior. Los id se conservan con `data/osm/santiago_centro_block_ids.json`.
4. **Bandejones** = caras con más de la mitad de su borde contra una avenida primaria (Alameda) e islas chicas; se excluye el polígono `ovalo_bicentenario` de `data/osm/barrio_civico.json`, que pavimenta el constructor cívico. Fuera de las manzanas, cada calle lleva una vereda de 3 m y las áreas peatonales OSM se pavimentan como polígono.
5. **Cruces** = zona donde se solapan las calzadas que llegan a un nodo con direcciones distintas (cajón del cruce).
6. **Partición**: todas las fronteras se anudan a 1 cm y cada celda se clasifica y triangula. Las soleras son las aristas entre una celda elevada y una que no lo es.
7. **Demarcación**: pasos de cebra en los nodos `highway=crossing` y donde un paseo cruza una calzada (perpendiculares a la calzada, fuera del cajón), línea de borde blanca en avenidas primarias, achurado en las puntas de bandejón, detención antes de cada cruce, flechas por pista, separadores, eje doble amarillo y borde amarillo de pistas SOLO BUS; las líneas se cortan en cruces, cebras y detenciones.
8. **Validación en el script**: polígonos simples, con área y giro fijo; nada elevado sobre la calzada. Si falla, aborta.

Jerarquía de alturas (m): suelo base 0,00 · asfalto 0,02 · cruces 0,024 · demarcación 0,034 (amarilla 0,038) · veredas, paseos, bandejones y explanadas 0,14 · juntas, franja de paseo, lotes vacíos y tope de solera 0,145 · prados 0,18–0,22. Dos superficies de distinto color nunca comparten nivel y borde a la vez, y ninguna se monta sobre otra de su capa.

Huecos del suelo: `ground_holes` (lista de `{center, size, rot_deg, depth}`; por defecto los 2 pozos del CCLM) en `RoadNetworkGenerator`, `SidewalkSystem` y `UrbanBlockSystem`. El plano base, veredas, lotes, paseos, bandejones y sus colisiones se recortan ahí; las paredes y el fondo los construye quien usa el hueco.

Límite del área jugable: 4 muros de colisión a 90 m (este/oeste) y 140 m (norte/sur, corridos 25 m al sur) de los límites del sector. Su remate visible es una barrera de hormigón por módulos en todo el perímetro, con cierre de obra a franjas donde llega una calzada (`RoadNetworkGenerator._build_boundary_barrier`). El suelo se calcula solo hasta la barrera (`PLAY_LIMIT_*` en el script = `LIMIT_*` en el generador: cambiar ambos a la vez). Revisión visual: `tools/qa/border_shots.sh`.

Pistas: `RoadSystem.get_lane_centerline` deja el eje de cada pista a no menos de 1,5 m de la solera; si no caben dos sentidos (vías de 4,2 m) hay una pista única al eje. `get_carriageway_width(seg)` y `fits_two_way_lanes(seg)` exponen el ancho.

Formato aditivo del JSON: `roads[].access`, `roads[].psv_lanes`, `underground_ways`, `pedestrian_areas`, `intersections[].pad`, `blocks[].ground`, `blocks[].extra_lot_polygons`, `surfaces`. Las mallas son `{v: [x, z, …], i: [a, b, c, …]}`.

## Barrio Cívico (La Moneda, plazas y ministerios)

Fuente: `tools/osm/extract_barrio_civico.py` → `data/osm/barrio_civico.json` (huellas, plazas, prados, aguas y puntos reales: estatuas, mástiles, accesos, árboles). Procedimiento de edificios: [BUILDING_PIPELINE.md](BUILDING_PIPELINE.md).

| Elemento | Fuente y ubicación |
|---|---|
| Palacio de La Moneda (`bld-palacio-la-moneda-01`) | Rectángulo mínimo de OSM relation 394238: centro (−51,774; 235,498), 103,1 × 112,1 m, rot 187,593° (frente al norte). Huella registrada como caja. |
| Plaza de la Constitución | Manzana `blk-stgo-056`: granito a 0,14, prados OSM con solerilla (0,18/0,20), círculo central en la placa de DD.HH. (−69,5; 103,5), 2 piletas OSM, estatuas OSM (Portales, Frei, J. Alessandri, Aguirre Cerda; Allende en la esquina Moneda/Morandé), 14 mástiles en sus puntos OSM, faroles en el eje. |
| Guardia de La Moneda | 2 `chr-carabinero-guard-01` (modo GUARD) a ±3,4 m del portón norte, 1,9 m delante del cuerpo central, y 2 garitas; fuera de calzada. |
| Plaza de la Ciudadanía | Manzana `blk-stgo-003`: espejos de agua OSM (borde 0,35, lámina 0,28, chorros), prados OSM, 10 lucarnas del CCLM y 2 pozos de acceso (brazo norte de cada espejo en "L", puertas del nivel −1 de OSM): escalinata, rampa, vestíbulo vidriado, barandas. |
| Óvalo Bicentenario | Polígono OSM (relation 3899757) a 0,14 con sus prados; mástil de 61 m en el punto OSM (−22,1; 428,5). Estatua ecuestre de San Martín (−98,7; 450,2). |
| Edificios | 129 huellas OSM del recuadro x −262…160, z −32…480: Hacienda, Intendencia, BancoEstado + Teatro Nacional y MOP con asset propio; el resto con `bld-barrio-civico-01` en una sola malla. Cada huella se recorta contra las calzadas (+0,4 m) y contra las vecinas, y se registra como polígono. |

Capas Y: calzada 0,02; vereda/explanada 0,14; juntas y anillos 0,145; solerilla 0,18; prado 0,20; lámina de agua 0,28; borde 0,35.

## Plaza de Armas

Fuente: `tools/osm/extract_barrio_civico.py plaza_armas` → `data/osm/plaza_de_armas.json`; constructor `scripts/world/plaza_de_armas_builder.gd`.

| Elemento | Fuente y ubicación |
|---|---|
| Explanada | Polígono OSM relation 10272414 recortado contra calzadas y veredas vecinas; granito 0,14, ejes 0,145; jardineras OSM con solerilla (0,18/0,20). |
| Hitos | Pileta del Monumento a la Libertad Americana (OSM, Ø 9,6 m); Odeón (OSM way 293606777, costado oriente); Pedro de Valdivia ecuestre y estatuas OSM; hito Km 0 (posición aproximada, frente a la Catedral). |
| Mobiliario | Bancas de madera `#9e6838` y faroles en sus puntos OSM; 4 torres de iluminación y 2 kioscos (posiciones de diseño, validadas en SpatialOccupancy); 4 accesos de Metro en sus puntos OSM (solo los fuera de calzada). |
| Edificios | Catedral, Palacio Arzobispal, Correo, Museo Histórico (Real Audiencia), Municipalidad, Portal Fernández Concha, Portal Bulnes y Edificio Plaza de Armas con asset propio; el resto de las huellas OSM del recuadro x 90…430, z −500…−175 con `bld-edificio-patrimonial-01`. |

U. de Chile y Torre Entel se ubican en `santiago_world_manager._build_landmarks()` sobre sus huellas OSM (way 25018684 y way 462866500).

## Validación

- `tools/qa/world_precision.sh` (`tools/godot/validate_world_precision.gd`): conectividad, solapes de objetos, colisiones entre volúmenes (cajas y huellas), objetos dentro de volúmenes, invasiones de calzada (objetos, cajas, huellas muestreadas y actores con meta `ground_check`), z-fighting (BoxMesh y cajas del kit con grilla espacial), letreros, manejo por Alameda, Morandé y Teatinos con FPS, y capturas `screenshots/v3_*.png`. Termina en `RESULTADO: OK|FALLA`.
- `tools/qa/kit_zfight.sh <id>…`: z-fighting dentro de un asset del kit de edificios.

## Respaldo histórico

La escena genérica anterior de la plaza se conserva como respaldo recuperable en `scripts/legacy/main_plaza_legacy.gd`.
