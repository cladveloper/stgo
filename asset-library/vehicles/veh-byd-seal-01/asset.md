# BYD Seal (`veh-byd-seal-01`)

Eléctrico estilizado tipo cupé de cuatro puertas: frente liso, barra de luz trasera continua, rótulo BYD, sin escape; azul océano.

- Ficha: `Catalog.spec("ev_byd_seal")` en `scripts/kit/vehicle_catalog.gd` (la clave la devuelve `key()` del generador).
- Medidas reales de referencia: Seal: largo 4,80 m, ancho 1,88 m, alto 1,46 m, entre ejes 2,92 m. El techo y el asiento se ajustan al contrato de altura del juego (≥ 1,45 m de los pies del conductor al techo), por eso el modelo es más alto que el real.
- Contrato de conducción, parámetros de la ficha y recetas: [docs/VEHICLE_PIPELINE.md](../../../docs/VEHICLE_PIPELINE.md).
- Preset de física: `scripts/vehicles/vehicle_presets.gd`.
- Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Historial

- 0.1.0 (2026-12-21): creado con el kit de vehículos (flota nueva: superdeportivos, normales y eléctricos).
