# Tesla Model 3 (`veh-tesla-model3-01`)

Eléctrico fastback muy limpio: frente cerrado sin parrilla, techo panorámico oscuro, sin escape; blanco perla con llantas aero oscuras.

- Ficha: `Catalog.spec("ev_tesla_model3")` en `scripts/kit/vehicle_catalog.gd` (la clave la devuelve `key()` del generador).
- Medidas reales de referencia: Model 3: largo 4,69 m, ancho 1,85 m, alto 1,44 m, entre ejes 2,88 m. El techo y el asiento se ajustan al contrato de altura del juego (≥ 1,45 m de los pies del conductor al techo), por eso el modelo es más alto que el real.
- Contrato de conducción, parámetros de la ficha y recetas: [docs/VEHICLE_PIPELINE.md](../../../docs/VEHICLE_PIPELINE.md).
- Preset de física: `scripts/vehicles/vehicle_presets.gd`.
- Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Historial

- 0.1.0 (2026-12-21): creado con el kit de vehículos (flota nueva: superdeportivos, normales y eléctricos).
