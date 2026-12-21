# Edificio Plaza de Armas (torre) (`bld-torre-plaza-armas-01`)

Edificio Plaza de Armas (Catedral con Bandera). Huella OSM `relation/10250108` (27,7 × 30,7 m; 21 pisos, 58,8 m en OSM). Reemplaza la caja azul lisa de 68,7 m.

- Muro cortina `#2d4559` (metallic 0,65, roughness 0,14) con grilla real: losas por piso y montantes cada 1,6 m, pilastras de esquina.
- Podio comercial de piedra de 2 pisos con vitrinas; remate escalonado retranqueado 3 m.
- Kit: `BK.curtain_wall_building`.

Pivote en el centro del rectángulo mínimo OSM (y = 0), frente hacia +Z; en el mundo lo ubica `scripts/world/plaza_de_armas_builder.gd` con su huella recortada contra las calzadas. Procedimiento: [docs/BUILDING_PIPELINE.md](../../../docs/BUILDING_PIPELINE.md).

## Historial

- 0.1.0 (2026-12-21): creado desde la huella OSM (`tools/osm/extract_barrio_civico.py plaza_armas`).
