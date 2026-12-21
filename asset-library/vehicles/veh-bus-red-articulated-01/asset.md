# Bus Red articulado (`veh-bus-red-articulated-01`)

Bus Red articulado de 18 m: dos cuerpos unidos por fuelle, tres ejes, cuatro puertas, letrero de recorrido (`route` 0–5).

- Ficha: `Catalog.spec(…)` en `scripts/kit/vehicle_catalog.gd` (la clave la devuelve `key()` del generador).
- Referencia: `referencias/vehiculos/red-bus-1…3.png`.
- Contrato de conducción, parámetros de la ficha y recetas: [docs/VEHICLE_PIPELINE.md](../../../docs/VEHICLE_PIPELINE.md).
- Preset de física: `scripts/vehicles/vehicle_presets.gd`.
- Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Historial

- 0.1.0 (2026-12-21): creado con el kit de vehículos.

## Aviso conocido

`validate` avisa «pivote descentrado en z»: es intencional. El origen está entre los dos ejes del cuerpo delantero (lo exige la física); el remolque queda hacia atrás.
