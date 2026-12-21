# Pipeline de edificios

Cómo se construyen los edificios (`bld-`) de Santiago con huella real de OpenStreetMap. Estilo: [ART_DIRECTION.md](ART_DIRECTION.md); flujo de assets: [ASSET_PIPELINE.md](ASSET_PIPELINE.md); skill: `building-creator`.

## Fuente de verdad geográfica

- `data/osm/santiago_centro_raw.json` es el caché crudo de OSM (no se edita).
- `tools/osm/extract_barrio_civico.py` extrae del caché las huellas de edificios, plazas, prados, aguas y puntos (estatuas, mástiles, accesos, árboles, bancas) del Barrio Cívico a `data/osm/barrio_civico.json`, en coordenadas locales del juego (x = este, z = sur; misma proyección que `fetch_santiago_centro.py`).
- Cada huella trae su `polygon` (antihorario, área positiva) y su `obb` (centro, medidas y `rot_y` del rectángulo mínimo; `rot_y` es la rotación Y de Godot que alinea el eje X local con el lado largo más cercano al este).
- Un edificio singular se ubica con `position = obb.center` y `rotation_degrees.y = obb.rot_y`; su generador lleva la huella en coordenadas locales de ese rectángulo.

## Kit: `scripts/kit/building_kit.gd` (`BK`)

Toda la geometría de un edificio se acumula en un `BK.Mesher` y se entrega como **una sola malla con una superficie por material** (no hace falta `LP.bake`).

| Función | Uso |
|---|---|
| `Mesher.obox / box` | Caja orientada; omite cara inferior y, si se pide, la trasera |
| `Mesher.facade_box(mat, a, dir, out, t0, t1, y0, y1, d0, d1, back=false)` | Pieza apoyada en un tramo de fachada (`t` a lo largo, `d` hacia afuera); sin cara trasera salvo `back` |
| `Mesher.facade_quad` | Plano vertical (vidrio, rejas, barandas) a distancia `d` de la fachada |
| `Mesher.quad / tri` | Caras sueltas; se orientan solas hacia la normal dada |
| `Mesher.gable / cylinder / dome / ring` | Frontones, columnas, cúpulas, bordes de pileta |
| `Mesher.cap / walls / slab` | Tapas de polígono, muros extruidos, losas |
| `Mesher.commit(parent, nombre)` | Crea la `MeshInstance3D`; guarda la meta `bk_boxes` para auditar z-fighting |
| `BK.civic_facade_building(m, mats, poly, params)` | Edificio del Barrio Cívico sobre cualquier huella |
| `BK.civic_volume(...)` | Un volumen sin basamento (terrazas, cuerpos altos) |
| `BK.simplify / offset_miter / offset_largest / to_poly / edge_out` | Geometría 2D |
| `BK.solid_polygon` | Colisión: descomposición convexa de la huella extruida |
| `BK.glass_material / civic_materials` | Vidrio sobrio (`#2b3b49`, metallic 0.45, roughness 0.22) y juego cívico |

### `civic_facade_building`: parámetros

| Parámetro | Defecto | Efecto |
|---|---|---|
| `levels` | 8 | Pisos (el primero es el basamento) |
| `floor_h`, `base_h`, `bay` | 3.5 / 4.8 / 3.6 | Alto de piso, alto del piso 1, ancho de vano |
| `party_edges` | `[]` | Aristas medianeras: muro liso, sin fachada ni cornisa |
| `tiers` | `[]` | `[[retranqueo, pisos], …]` terrazas escalonadas (Hacienda) |
| `portico` | `{}` | `{normal, near, half, levels, pilasters}` pilastras colosales (BancoEstado, MOP) |
| `corner_tower` | `{}` | `{center, radius, extra}` torreón con cúpula (Intendencia) |
| `marquee` | `{}` | `{normal, near, width, text}` marquesina; el texto con `BK.marquee_label` (Label3D) |
| `door_edges`, `roof_boxes` | | Acceso sin zócalo; salas de máquinas en el techo |
| colores | `wall/trim/stone/plinth/roof/glass_color` | Paleta sobria del Barrio Cívico |

Las aristas de pórtico y marquesina se eligen por `normal` (normal exterior aproximada) y `near` (punto local cercano), no por índice: la huella se simplifica antes de construir.

### Otros estilos

- `BK.classic_building(m, mats, poly, params)`: neoclásico del centro histórico. Parámetros: `levels`, `floor_h`, `bay`, `party_edges`, `arcade_normals` (galería en el piso 1), `arcade_depth`, `balustrade`, `mansard` (alto), `balconies`, `pilasters`, colores (`BK.classic_materials`). Rejas solo en el piso 1.
- `BK.curtain_wall_building(m, mats, poly, params)`: torre de muro cortina con losas, montantes (`mullion`), podio (`podium_levels`, `podium_h`) y remate retranqueado (`crown_inset`).

### Reglas que evitan z-fighting

- Profundidades distintas para piezas que se cruzan: pilar 0,34–0,46; antepecho 0,24; zócalo/dintel 0,40; imposta 0,55; cornisa 0,60; pilastra colosal 0,80.
- Las bandas horizontales terminan 1 cm (`BAND_EPS`) antes que los pilares de esquina.
- Las piezas pegadas al muro no tienen cara trasera.
- Se audita con `tools/qa/kit_zfight.sh <id>…` (cajas del kit de un asset) y en el mundo con `tools/qa/world_precision.sh` (métrica `zfighting`).

## Assets del Barrio Cívico

| Asset | Qué es |
|---|---|
| `bld-palacio-la-moneda-01` | La Moneda con planta y patios de OSM (kit) |
| `bld-barrio-civico-01` | Edificio genérico de huella OSM; `build_many()` arma muchos en una malla |
| `bld-ministerio-hacienda-01` | Escalonado, basamento alto |
| `bld-intendencia-santiago-01` | Torreón esquinero con cúpula (Moneda con Morandé) |
| `bld-bancoestado-casa-matriz-01` | Pilastras colosales a la Alameda, zócalo oscuro, marquesina del Teatro Nacional Chileno |
| `bld-ministerio-obras-publicas-01` | Fachada larga a Morandé con cuerpo central alto |
| `bld-edificio-patrimonial-01` | Genérico neoclásico del centro (estilo clásico); base de los de Plaza de Armas |
| `bld-catedral-santiago-01`, `bld-palacio-arzobispal-01`, `bld-correo-central-01`, `bld-museo-historico-nacional-01`, `bld-municipalidad-santiago-01`, `bld-portal-fernandez-concha-01`, `bld-portal-bulnes-01`, `bld-torre-plaza-armas-01` | Plaza de Armas (`scripts/world/plaza_de_armas_builder.gd`, `data/osm/plaza_de_armas.json`) |

## En el mundo

`scripts/world/civic_district_builder.gd` lee `barrio_civico.json`, ubica los singulares, recorta las demás huellas contra las calzadas (`RoadSystem`, margen 0,4 m) y contra las ya ubicadas, detecta medianeras y registra cada huella en `SpatialOccupancy.register_polygon`. Capas Y: vereda/explanada 0,14; juntas 0,145; solerilla 0,18; prado 0,20; lámina de agua 0,28; borde de agua 0,35.

Para un edificio nuevo con huella OSM: agregarlo al extractor si está fuera del recuadro, crear el asset con `assetctl new`, generador = `Civic.build(DEFAULTS)` con su huella local y rasgos, y agregarlo a `SINGULAR` en el constructor del barrio.
