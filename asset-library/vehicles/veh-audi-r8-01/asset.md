# Audi R8 (`veh-audi-r8-01`)

Superdeportivo de motor central más compacto y limpio: toma frontal ancha, sideblade gris grafito tras las puertas, luces traseras finas y escapes en las esquinas; blanco glaciar.

- Ficha: `Catalog.spec("super_audi")` en `scripts/kit/vehicle_catalog.gd` (la clave la devuelve `key()` del generador).
- Medidas reales de referencia: R8 (2.ª gen.): largo 4,43 m, ancho 1,94 m, alto 1,24 m, entre ejes 2,65 m. El techo y el asiento se ajustan al contrato de altura del juego (≥ 1,45 m de los pies del conductor al techo), por eso el modelo es más alto que el real.
- Contrato de conducción, parámetros de la ficha y recetas: [docs/VEHICLE_PIPELINE.md](../../../docs/VEHICLE_PIPELINE.md).
- Preset de física: `scripts/vehicles/vehicle_presets.gd`.
- Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Historial

- 0.1.0 (2026-12-21): creado con el kit de vehículos (flota nueva: superdeportivos, normales y eléctricos).
