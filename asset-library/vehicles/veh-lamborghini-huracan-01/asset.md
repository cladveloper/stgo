# Lamborghini Huracán (`veh-lamborghini-huracan-01`)

Superdeportivo de motor central en cuña muy ancha y baja: nariz afilada, cabina adelantada, tomas laterales, splitter, difusor con escapes centrales; verde lima con techo negro.

- Ficha: `Catalog.spec("super_lambo")` en `scripts/kit/vehicle_catalog.gd` (la clave la devuelve `key()` del generador).
- Medidas reales de referencia: Huracán EVO: largo 4,52 m, ancho 1,93 m, alto 1,17 m, entre ejes 2,62 m, llanta 20". El techo y el asiento se ajustan al contrato de altura del juego (≥ 1,45 m de los pies del conductor al techo), por eso el modelo es más alto que el real.
- Contrato de conducción, parámetros de la ficha y recetas: [docs/VEHICLE_PIPELINE.md](../../../docs/VEHICLE_PIPELINE.md).
- Preset de física: `scripts/vehicles/vehicle_presets.gd`.
- Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Historial

- 0.1.0 (2026-12-21): creado con el kit de vehículos (flota nueva: superdeportivos, normales y eléctricos).
