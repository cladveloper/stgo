# Catedral Metropolitana de Santiago (`bld-catedral-santiago-01`)

Catedral Metropolitana de Santiago, costado poniente de Plaza de Armas. Huella OSM `relation/17172819` (104,5 × 61,4 m, alto 13,75 m; torres de 44,25 m según sus `building:part`).

- Nave por calle Catedral: estilo clásico del kit (2 órdenes de 7 m, pilastras, cornisa y balaustrada), piedra `#d8cebc`, molduras `#ede6d8`.
- Fachada oriente (+X local, hacia la plaza): dos torres `arch-bell-tower-01` ×(1,82; 1,72; 1,82) (fuste de 27,5 m a la altura del frontón, campanario por encima, cruz a ≈ 44,5 m; antes ×1,45 vertical, que las dejaba en 37,6 m y achataba los vanos) en las posiciones OSM de las torres, cuerpo central de 22,9 m con 4 pares de pilastras, entablamento, frontón triangular, tres portales arqueados `arch-arched-opening-01` (central de 6,4 m) con nichos y escalinata baja.
- Cúpula trasera con tambor de 12 ventanas, casquete cobre verdoso `#6c837c`, linterna y `arch-cross-01`.
- Comparte materiales con el campanario (caché de `LP.mat`) para quedar en pocas superficies.

Pivote en el centro del rectángulo mínimo OSM (y = 0), frente hacia +Z; en el mundo lo ubica `scripts/world/plaza_de_armas_builder.gd` con su huella recortada contra las calzadas. Procedimiento: [docs/BUILDING_PIPELINE.md](../../../docs/BUILDING_PIPELINE.md).

## Historial

- 0.1.0 (2026-12-21): creado desde la huella OSM (`tools/osm/extract_barrio_civico.py plaza_armas`).
