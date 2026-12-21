# Volkswagen Golf (`veh-volkswagen-golf-01`)

Hatchback compacto: trasera corta con luneta casi vertical, postura sólida; gris plata.

- Ficha: `Catalog.spec("car_vw_golf")` en `scripts/kit/vehicle_catalog.gd` (la clave la devuelve `key()` del generador).
- Medidas reales de referencia: Golf Mk8: largo 4,28 m, ancho 1,79 m, alto 1,46 m, entre ejes 2,64 m. El techo y el asiento se ajustan al contrato de altura del juego (≥ 1,45 m de los pies del conductor al techo), por eso el modelo es más alto que el real.
- Contrato de conducción, parámetros de la ficha y recetas: [docs/VEHICLE_PIPELINE.md](../../../docs/VEHICLE_PIPELINE.md).
- Preset de física: `scripts/vehicles/vehicle_presets.gd`.
- Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Historial

- 0.1.0 (2026-12-21): creado con el kit de vehículos (flota nueva: superdeportivos, normales y eléctricos).
