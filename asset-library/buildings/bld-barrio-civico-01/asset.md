# Edificio del Barrio Cívico (huella OSM) (`bld-barrio-civico-01`)

Edificio genérico del Barrio Cívico de Santiago (ministerios y oficinas de los años 30–50 alrededor de La Moneda) construido sobre la **huella real de OpenStreetMap** de cada edificio.

## Lenguaje
- Piso 1: zócalo de granito oscuro, pilares de piedra, dintel e imposta.
- Pisos superiores: pilastras continuas y antepechos crema-piedra con **ventanas individuales remetidas** de vidrio gris azulado sobrio (`#2b3b49`, metallic 0.45, roughness 0.22); nunca franjas azules.
- Banda de ático, cornisa saliente y techo plano gris con sala de máquinas.
- Medianeras (`party_edges`) como muro liso sin fachada.

## Parámetros
`footprint` (polígono XZ), `levels`, `floor_h` (3,5), `base_h` (4,8), `bay` (3,6), `party_edges`, `tiers`, `portico`, `corner_tower`, `marquee`, `roof_boxes`, colores `wall/trim/stone/plinth/roof/glass_color`. Detalle en [docs/BUILDING_PIPELINE.md](../../../docs/BUILDING_PIPELINE.md).

## Uso en el mundo
`scripts/world/civic_district_builder.gd` llama `build_many()` con todas las huellas OSM del Barrio Cívico (recortadas contra calzadas y entre sí) en **una sola malla** (una superficie por material y paleta) + una colisión convexa por edificio.

## Medidas del preview
Huella por defecto 42 × 30 m, 8 pisos (≈ 34 m). ≈ 1 400 triángulos, 6 superficies.

## Reutilización
Geometría en `scripts/kit/building_kit.gd` (`civic_facade_building`); la usan también Hacienda, Intendencia, BancoEstado y MOP.

## Historial

- 0.1.0 (2026-12-21): creado desde la huella OSM (`tools/osm/extract_barrio_civico.py`).
