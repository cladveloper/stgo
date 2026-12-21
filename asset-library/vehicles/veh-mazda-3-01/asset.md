# Mazda 3 (`veh-mazda-3-01`)

Sedán fastback bajo y estilizado: capó largo, techo que cae suave hasta la cola; Soul Red con llantas oscuras.

- Ficha: `Catalog.spec("car_mazda3")` en `scripts/kit/vehicle_catalog.gd` (la clave la devuelve `key()` del generador).
- Medidas reales de referencia: Mazda 3 sedán (4.ª gen.): largo 4,66 m, ancho 1,80 m, alto 1,44 m, entre ejes 2,73 m. El techo y el asiento se ajustan al contrato de altura del juego (≥ 1,45 m de los pies del conductor al techo), por eso el modelo es más alto que el real.
- Contrato de conducción, parámetros de la ficha y recetas: [docs/VEHICLE_PIPELINE.md](../../../docs/VEHICLE_PIPELINE.md).
- Preset de física: `scripts/vehicles/vehicle_presets.gd`.
- Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Historial

- 0.1.0 (2026-12-21): creado con el kit de vehículos (flota nueva: superdeportivos, normales y eléctricos).
