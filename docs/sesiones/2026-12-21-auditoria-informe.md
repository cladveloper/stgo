# Auditoría base del mundo — Santiago Centro (2026-12-21 12:30)

Auditor: agente verificador. Herramientas propias e independientes de SpatialOccupancy y de los extractores:
`tools/godot/audit_world.gd` (vuelca la geometría real de la escena) + `tools/qa/audit_world.py` (la compara con `data/osm/santiago_centro_raw.json`), lanzadas con `tools/qa/audit_world.sh`.
Datos: `screenshots/audit_dump.json`, informe completo `screenshots/audit_dump_report.json`, capturas `screenshots/audit_*.png`.
Estado auditado: escena tal como estaba a las 12:25, con el Barrio Cívico a medio rehacer por stgo-a1. Lo que es de stgo-a1 va marcado [a1, en curso].

## Críticos (se ven mal en cualquier captura)

C1. **Calzadas, demarcaciones, cruces y paseos peatonales invisibles desde arriba.** Todas las cintas generadas con SurfaceTool tienen el orden de vértices invertido: Godot las descarta (cull_back) y lo que se ve es el plano base gris azulado (y = 0).
- Mallas invisibles: `RoadNetwork/AsphaltRoads` (162 451 m²), `PrimaryRoads` (55 038), `PedestrianPaseos` (139 518), `PaseoCenterBands` (18 007), `MarkingsWhite` (7 808; solo se ven las puntas de flecha), `MarkingsYellow` (1 486), `Intersections/IntersectionPads` (20 714), `SidewalkTileJoints` (3 416) y parte de `SidewalkMeshes` (1 570).
- Código: `_add_quad_up` en `scripts/world/road_network_generator.gd` y `_add_oct_pad` en `intersection_system.gd`. Las juntas usan `_thin_strip_up` en `sidewalk_system.gd`.
- Evidencia: `audit_cruce_bandera_huerfanos.png`, `audit_cenital_cuadras.png`, `audit_entel_aerea.png` (sin asfalto, sin líneas, sin pasos de cebra). También se ve en la captura de stgo-a1 `v3_manejo_alameda.png`.
- **Ojo:** al invertir el orden aparecerán de golpe los z-fighting de C3 y los paseos fantasma de C4. Hay que corregir los tres juntos.

C2. **41 de 66 manzanas sin suelo** (se ve el plano base). Su `lot_polygon` se autointersecta, así que `Geometry2D.triangulate_polygon` devuelve vacío en `urban_block_system.gd`. Además, 18 `sidewalk_polygon` se autointersectan, lo que deja huecos de vereda y probablemente sin colisión (en `sidewalk_system.gd`, `_append_polygon_collision` usa el mismo triangulador).
- Lista: `blk-stgo-001, 002, 004, 005, 006, 007, 008, 011, 013, 014, 016, 017, 018, 019, 020, 022, 023, 025, 028, 032, 033, 036, 037, 038, 039, 040, 041, 042, 043, 045, 049, 050, 051, 052, 053, 055, 057, 059, 063, 064, 065`.
- Origen: el desplazamiento por arista de `tools/osm/fetch_santiago_centro.py`.
- Evidencia: `audit_cenital_centro.png`, con las manzanas oscuras.
- No verificado en juego: que el jugador se hunda 14 cm en esas veredas.

C3. **Z-fighting garantizado en la capa de suelo.** Son pares de superficies con colores distintos y separación vertical menor a 4 mm. Hoy se ven: lotes, soleras y veredas. Los demás están latentes: aparecen al corregir C1.
- 0 mm, coplanares:
  - `AsphaltRoads` y `PrimaryRoads`, ambos a 0.020 (2 232 m²), donde Alameda y San Antonio se juntan con calles secundarias.
  - `EmptyUrbanLots` 0.143 = `CurbMeshes` y `YellowCornerCurbs` 0.143 (92 m²). Ejemplo: (208, −244).
  - `MarkingsWhite` = `MarkingsYellow` a 0.034 (14 m²): líneas que se cruzan en las intersecciones.
- 1 mm: `PedestrianPaseos` 0.141 sobre `SidewalkMeshes` 0.140 (7 529 m²). Juntas 0.144 contra soleras y lotes 0.143.
- 2 mm: `IntersectionPads` 0.022 sobre el asfalto 0.020 (20 650 m²). Lotes 0.143 contra paseos 0.141 (2 253 m²).
- 3 mm: soleras 0.143 contra vereda 0.140 (4 897 m²). Lotes 0.143 contra vereda 0.140 (1 248 m²): el lote se monta sobre la vereda.

C4. **Paseos peatonales falsos sobre la Alameda.** Las áreas peatonales OSM (`area=yes`, p. ej. way 1152787883 de 97 nodos y 1152778938) se convierten en cintas lineales de 11 m. Al corregir C1 taparán de beige parte de la calzada de la Alameda, Morandé y Teatinos.
- En el sector hay 14 casos de calzada y paseo superpuestos, y 43 cruces sin nodo entre calzada y paseo.
- Ejemplos: (138, 356), (−121, 424), (29, 379).
- Origen: `fetch_santiago_centro.py` y `road_network_generator.gd`.

## Altos

A1. **Red vial: túneles dibujados en superficie y calzadas duplicadas** (175 superposiciones sin nodo compartido dentro del sector).
- "Paso Bajo Nivel Bandera" (way 28968030, `tunnel=yes`, `layer=-1`) y Bandera way 441462666 (`layer=-1`) se dibujan encima de la Alameda y de Bandera en (147, 355) y (142, 299). Hay que filtrar `tunnel`/`layer<0`.
- 28 pares de calzadas paralelas superpuestas. Ejemplos: Morandé 443083829 con 1190329634 en (−53, −231); Teatinos 443083832 con 664052973 en (−118, 206); Moneda 664052974 con 1354756647 en (−141, 180); Amunátegui 146983131 con 1190121285 en (−241, 303).
- Efecto: demarcaciones duplicadas (doble eje amarillo, flechas dobles). Podría explicar que el auto de prueba no avance en Morandé (no verificado).
- 63 cruces entre calzadas sin nodo compartido. Ejemplos: Matías Cousiño con Agustinas en (295, 18); Amanda Labarca con Valentín Letelier en (−198, 281). Ahí no hay parche de intersección ni semáforo posible.
- Conectividad (mi propio cálculo por nodos OSM): 1 componente, 303 tramos conducibles. OK.

A2. **Jerarquía de alturas Y** (exigida contra medida):

| Capa | Exigido | Medido |
|---|---|---|
| intersecciones | 0.024 | 0.022 |
| juntas | 0.145 | 0.144 |
| soleras | — | 0.143 |
| lotes vacíos | — | 0.143 |
| paseos | — | 0.141, con banda central a 0.145 |
| explanadas (Plaza de Armas, Barrio Cívico) | 0.14 | 0.16 |
| prados del Barrio Cívico [a1, en curso] | 0.18–0.22 | 0.24–0.25 |
| lámina del espejo de agua [a1, en curso] | 0.28 | 0.37, **sobre** el borde de 0.35 |

Asfalto 0.020, demarcaciones 0.034 y veredas 0.140 cumplen.

A3. **Edificios contra OSM** (huella real de las mallas contra polígonos OSM; IoU = intersección sobre unión):

| Edificio | Desfase | IoU | Δ ángulo | Observación |
|---|---|---|---|---|
| Palacio de La Moneda [a1, en curso] | 9.0 m al norte | 0.82 | 0.1° | Invade la calzada Moneda en 3.8 % de su huella, hasta 3 m (de x = −58 a −8, z ≈ 163–168). Confirma de forma independiente lo que dijo stgo-a1. |
| Casa Central U. de Chile | 9.3 m | 0.67 | 6.3° | Escena: centro (212.5, 419.1), 76.6 × 60.9 m. OSM way 25018684: (216.3, 427.6), 87.9 × 51.2 m. Demasiado corta y profunda; la fachada norte avanza unos 10 m hacia la Alameda. |
| Torre Entel | 0.2 m | 0.62 | 6° | Huella de 21 m contra 16.6 m en OSM (way 462866500): la base es 26 % más ancha. Queda aislada sobre el plano base, sin vereda ni manzana porque está fuera de `bounds_local` (`audit_entel_aerea.png`). |
| Catedral | 34 m | — | — | Escena: centro (152.6, −308.1), 63 × 45 m. OSM relation 17172819: (127.3, −331.2), 104.5 × 61.4 m. Desplazada y al 45 % del área. |
| Correo Central | 10.9 m | 0.56 | — | |
| Museo Histórico (Real Audiencia) | 11.7 m | 0.45 | — | |
| Municipalidad | 9 m | — | 90° | Dimensiones intercambiadas. Invade 1.4 m la calle peatonal Plaza de Armas en (273, −386). |
| Portal Fernández Concha | — | — | — | OSM way 1153214969: (269.2, −229.1), 116 × 65 m. Escena: (268, −214), 97 × 33 m. |
| Portal Bulnes | 25 m | 0.19 | — | |
| Torre de vidrio | 10 m | 0.39 | — | Mide 68.7 m de alto contra 28 m en OSM: casi 2.5 veces. |
| Ministerios genéricos del Barrio Cívico [a1, en curso] | 11–45 m | 0.11–0.45 | — | Ministerio_1 invade 2.8 m la Alameda en (74–76, 368–370). Ministerio_8 invade 3.4 m Amunátegui en (−250, 257). |

Solapes entre huellas de edificios distintos: 0.

A4. **Personas sobre la calzada** [a1, en curso]: `BarrioCivico/CarabineroGuardia1/2` en (−64.2, 169.5) y (−56.8, 169.5) están 2–3 m dentro de la calzada de calle Moneda.

## Medios

M1. **Paleta.** Contra ART_DIRECTION y lo pedido (sobria, sin azul chillón):
- Franjas de ventanas azul saturado (#3a6ea5 y similares) en los edificios de Plaza de Armas y en los ministerios genéricos.
- Torre de vidrio entera azul (`audit_pa_aerea.png`, `v3_manejo_alameda.png`).
- U. de Chile en mostaza #bda24f, más saturada que el crema ocre real (`audit_uchile_alameda.png`).
- Paseos #c4bba9, al borde del "pavimento arena" prohibido. Cuando se vean (C1), revisar contra piedra o granito gris.

M2. **Corona de la Torre Entel azul brillante.** Es la marca real; decisión de arte que queda al usuario.

M3. **Tinte azul general** en el suelo y las fachadas a la sombra en todas las capturas (perfil de iluminación). No es de esta auditoría; lo dejo anotado.

## Bajos

B1. La cámara `audit_uchile_alameda` (z = 392) queda pegada a la fachada: confirma que la U. de Chile avanza hacia la Alameda.

B2. Una palma con su alcorque en (175.6, 396.2) queda dentro de la envolvente de la U. de Chile.

B3. Mobiliario, semáforos, letreros, paraderos y árboles: 0 sobre calzada (comprobado con mi índice vial, no con `RoadSystem`).

## Verificado y no verificado

- Verificado con herramientas propias: C1–C4, A1–A4, B3, y las capturas abiertas y revisadas.
- No verificado:
  - Colisión real de las veredas en las 18 manzanas con polígono roto.
  - FPS.
  - Causa de que el auto no avance en Morandé.
  - Que los letreros estén bien orientados (no lo medí aparte).
- Reejecución del validador de stgo-a1 (`tools/qa/world_precision.sh --no-shots`): ver `screenshots/audit_world_precision_run.txt`.

## Reejecución del validador de stgo-a1 (12:33)

`tools/qa/world_precision.sh --no-shots` → `RESULTADO: FALLA ["invasiones_calzada","zfighting","manejo_Morandé"]`. Coincide con lo que reportó stgo-a1:
- 5 invasiones de calzada: Moneda, Ministerio_1, Ministerio_8, Catedral y Municipalidad.
- 166 z-fighting en el Barrio Cívico.
- Morandé: el auto avanza 0.5 m.
- Conectividad 1, letreros 143 con 0 mal orientados.

Puntos ciegos del validador, para que no se califique a sí mismo:
1. `fps_min_manejo` descarta la corrida que falla: Morandé midió **45.2 FPS** y no entra al mínimo.
2. El z-fighting solo mira BoxMesh bajo `BarrioCivico`. No ve la capa de suelo (C3) ni las caras invertidas (C1).
3. Las invasiones y colisiones entre volúmenes solo revisan las cajas que el propio constructor registra en SpatialOccupancy. Lo que no se registra o se registra mal no se ve. Ejemplo: los carabineros sobre la calle Moneda (A4) no aparecen.
4. No compara nada contra el OSM crudo (posición, tamaño ni ángulo de los edificios).

## Para la reconstrucción de Plaza de Armas (stgo-a1, segunda tarea)

Debe respetar:
- Las calles peatonales del perímetro, que hoy se pisan con la Municipalidad.
- Las manzanas 014, 016, 017, 033, 040–043, 050 y 052, todas sin suelo por C2.
- Las cotas: explanada a 0.14, no 0.16.
- La Catedral según OSM (centro (127, −331), 104 × 61 m).
- El Portal Fernández Concha según OSM (centro (269, −229), 116 × 65 m).

## Prueba de aceptación repetible (12:40)

`tools/qa/audit_world.sh [--no-shots]` termina con un PASA/FALLA por hallazgo y `[audit] RESULTADO: …`. El código de salida es 1 si algo falla. Estado base:

```
C1 FALLA 9 mallas, 410 008 m² invisibles      A1b FALLA 29 pares de calzadas duplicadas
C2 FALLA 46/66 manzanas con problemas          A1c FALLA 69 cruces sin nodo
C3 FALLA 24 pares, 45 116 m² de z-fighting     A1d PASA  red conexa
C4 FALLA 19 casos, 5 206 m² sobre calzada      A2  FALLA intersecciones 0.022, juntas 0.144, explanadas 0.16, prados 0.24–0.25, lámina 0.37
A1a FALLA 48 vías túnel/área dibujadas         A3  FALLA 20 edificios fuera de su huella OSM (≤ 2 m, IoU ≥ 0.75, ≤ 3°)
A4 FALLA La Moneda, Ministerio_1 y _8, Municipalidad y carabineros sobre la calzada
A5 FALLA 2 de 27 actores: Oficinista16 3.2 m dentro de Bandera (137, 262); Rata4 0.5 m dentro de Compañía de Jesús (−442, −173)
```

En esta corrida no hubo vehículos: `scripts/kit/vehicle_kit.gd` estaba a medio escribir por stgo-b0 a las 12:34 (error de parseo), así que A5 aún no evalúa vehículos.

---

# Re-auditoría: hito La Moneda y Barrio Cívico (stgo-a1), 13:05

Corrida válida: 19 vehículos, sin errores de script. Capturas en `screenshots/audit_civ_*.png`.

**Mejora en el analizador:** ahora toma la huella de cada edificio desde sus techos (caras horizontales sobre 2 m). Los edificios fusionados en una malla (`EdificiosOSM`) se separan en componentes conexas, que se comparan con la unión de los polígonos OSM que contienen. También descuenta los patios internos de OSM (anillos `inner`).

## Verificado y aceptado

- **La Moneda:** centro (−52.1, 232.8) contra OSM (−52.0, 232.9): desfase 0.2 m, IoU 0.88, Δ ángulo 0.0°, 0 % sobre calzada. **PASA.**
- **Edificios singulares:**

| Edificio | Desfase | IoU | Δ ángulo | Resultado |
|---|---|---|---|---|
| Ministerio de Hacienda | 0.1 m | 0.96 | 0.2° | PASA |
| MOP | 0.1 m | 0.92 | 0.3° | PASA |
| BancoEstado + Teatro Nacional | 0.2 m | 0.95 | 0.0° | PASA |
| Intendencia | 0.1 m | 0.93 | 0.1° | **FALLA**: 0.8 % sobre Morandé, hasta 0.58 m, en (5.8, 195.7) |

- **Las 22 manzanas de `EdificiosOSM`:** IoU entre 0.75 y 0.96 y desfase ≤ 0.8 m, salvo dos:
  - #7: desfase 2.9 m.
  - #22, en (−237, 434): Δ ángulo 9.2°.
- **Recorte contra calzadas:** no deformó huellas junto a las calzadas duplicadas de Morandé, Teatinos y Moneda (IoU ≥ 0.92 allí). Quedan astillas de 0.1–0.15 m sobre Amanda Labarca, Amunátegui y Pasaje Nueva Amunátegui (0.4 % de la huella en #4, #13 y #17).
- **Guardias:** fuera de la calzada (A4 ya no los reporta).
- **Alturas del Barrio Cívico (A2):** prados 0.20, lámina de agua 0.28, explanada 0.14. **PASA.**
- **Z-fighting del Barrio Cívico en la capa de suelo:** solo queda uno. `SuelosCivicos` a 0.140 es coplanar con `Sidewalks/SidewalkMeshes` a 0.140 (532 m², ejemplo (−120.8, 161.8)). Es suelo duplicado: las veredas genéricas siguen generándose bajo una manzana cívica. Como los colores son casi iguales (#b4b0a8 / #b4afa7), el parpadeo casi no se nota.
- **Su "z-fighting 0 en el mundo" es falso:** el C3 del mundo sigue (26 pares, 46 067 m²). Su validador no mira la capa de suelo. Esa parte no es de su obra.

## Pendientes en la obra de a1

1. **Solapes entre huellas.** Medidos en grilla de 1 m, así que inflan los bordes: tómalos como cota superior.
   - MOP con #12: 35 m² en (35.5, 210.5).
   - BancoEstado con #12: 28 m² en (118.5, 287.5).
   - BancoEstado con MOP: 22 m² en (34.5, 297.5).
   - Torre Entel con #22: 16 m² en (−249.5, 435.5). **Nuevo:** un edificio OSM se monta sobre la base de la Torre Entel.
   - Intendencia con #12: 15 m².
   - MOP con #20: 13 m².
2. **Pozos del CCLM:** el plano base (y = 0, `PlaneMesh` de `RoadNetwork`) tapa el fondo. Desde arriba se ve un rectángulo gris azulado plano con dos barandas; no se lee como pozo ni como escalinata (`audit_civ_cclm_pozo_poniente.png`).
3. **Manzanas cívicas sin suelo entre edificios:** se ve el plano base en los patios y pasajes de `blk-stgo-002` (12 % de suelo), 018 (2 %), 019 (3 %), 022 (20 %), 023, 025 (3 %) y 056. El origen es C2, pero se ven dentro de su barrio (`audit_civ_cenital.png`).
4. **Alcorques bajo los prados:** el alcorque café asoma cortado bajo el borde del prado en Teatinos/Hacienda (`audit_civ_hacienda_teatinos.png`).

## Dirección de arte

**Se ve profesional:**
- La silueta de La Moneda, norte y sur: cuerpo central, pilastras, balcones, bandera.
- Las lucarnas del CCLM.
- La masa del BancoEstado.
- El ritmo de las manzanas del barrio en la vista aérea.
- Las ventanas en navy oscuro (#2b3b49): **ya no hay azul chillón** en los ministerios.

**No se ve profesional:**
- Todo lo que depende de C1: calles sin asfalto ni líneas alrededor del barrio. Es el mayor problema visual.
- Los pozos del CCLM.
- Los espejos de agua: lámina cian plana y saturada (#3f7d8f, saturación 0.56), sin borde visible desde lejos.
- La estatua de San Martín: una mancha negra sin lectura.
- Fachadas que se ven casi blancas. Los albedos cumplen la paleta (crema/piedra, L 72–87, saturación ≤ 0.12); es la exposición del perfil de luz más un tinte azul en las sombras, ajeno a a1. Aun así, La Moneda #f2ece0 (L 91) es el tono más cercano a blanco quemado: conviene bajarla a L ≤ 85.

## Re-auditoría tras la pausa (2026-12-21, ~20:15) — screenshots/audit_run_reanudacion2.txt

Herramienta: capturas arregladas (`_capture`: reafirma cámara, oculta HUD, verifica cámara activa; el .sh marca INVÁLIDA si hay capturas idénticas). 36 capturas, todas distintas, sin HUD.

| Chequeo | Resultado | Detalle |
|---|---|---|
| C1–C4 | PASA | 0 invisibles, 0/58 manzanas, 0 z-fighting, 0 elevados |
| A1a–d | PASA | 215 tramos, 1 componente |
| A2 | PASA | |
| A3 | FALLA (menor) | OSM#11 2.2 m; OSM#15 3.3°; OSM#22 IoU 0.74 / 9.2°; Patrimoniales#11 5.7°; 5 solapes de cornisa (17/9/6/5/3 m²) — sin cambios |
| A4 | PASA | |
| A5 | PASA* | solo SuperdeportivoSpawn (excepción) |
| A6 | FALLA (menor) | borde oriente del pozo CCLM x 1..5, z 322 (hasta 0.48 m); 10 rutas terminan en muros límite invisibles (x −523, x 561/564, z −597) |
| FPS | 60 en las 4 vistas | dc 1422–3443 |
| Solera bus 5°/30 | sin trabarse | +0.06 m, no cruza, mantiene 32 km/h |

## Auditoría FINAL (2026-12-21, 20:11–20:20) — audit_run_borde.txt + audit_world_precision_final.txt

| Chequeo | Resultado | Detalle |
|---|---|---|
| C1–C4, A1a–d, A2, A4 | PASA | 215 tramos, 1 componente, 0 z-fighting |
| A3 | FALLA (menor) | mismos 4 edificios (OSM#11 2.2 m, #15 3.3°, #22 IoU 0.74/9.2°, Patrimoniales#11 5.7°); solapes 4 (antes 5): Torre PdA 6, MOP 4, Catedral 3, Portal 2 m²; Entel resuelto |
| A5 | PASA* | solo SuperdeportivoSpawn (excepción) |
| A6 | FALLA | escalones 0.16–0.48 m siguen en pozo CCLM oriente (x 0..4, z 322) y poniente (x −78..−80, z 332); 0 colisión invisible; 0 trabados en borde bajo |
| Borde | PASA | 10 casos chocan con barrera; cara visible = colisión en la base (retira 0.15 m arriba); 16/39 cruces con franjas confirmadas en malla, 23 sin evidencia por tope de muestra |
| FPS | 59.5–60 (4 vistas); manejo mín 58.6 | world_precision RESULTADO: OK |
