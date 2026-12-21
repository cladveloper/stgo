# Edificio patrimonial del centro (huella OSM) (`bld-edificio-patrimonial-01`)

Edificio genérico del centro histórico sobre cualquier huella OSM (estilo clásico del kit, `BK.classic_building`).

- Zócalo de granito, imposta por piso, pilastras, ventanas con marco (rejas en el piso 1, balcones arriba), cornisa y balaustrada o mansarda con lucarnas.
- `arcade_normals`: galería (portal) en el piso 1 en las aristas con esa normal.
- 5 paletas sobrias: crema `#ddd4c3`, arena `#d6c7ad`, terracota suave `#cfb8a0`/`#c9a990`, marfil.
- `build_many()` arma todas las huellas del entorno de Plaza de Armas en una sola malla (una superficie por material y paleta).
- Base de Correo, Museo, Municipalidad, Palacio Arzobispal y los portales.

Pivote en el centro del rectángulo mínimo OSM (y = 0), frente hacia +Z; en el mundo lo ubica `scripts/world/plaza_de_armas_builder.gd` con su huella recortada contra las calzadas. Procedimiento: [docs/BUILDING_PIPELINE.md](../../../docs/BUILDING_PIPELINE.md).

## Historial

- 0.1.0 (2026-12-21): creado desde la huella OSM (`tools/osm/extract_barrio_civico.py plaza_armas`).
