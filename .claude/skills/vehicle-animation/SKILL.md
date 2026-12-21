---
name: vehicle-animation
description: Animar partes de vehículos (ruedas, dirección, suspensión, luces, baliza, puertas, humo) desde el estado físico. Usar para efectos y movimiento de vehículos.
---

# vehicle-animation

## Objetivo
Dar vida a los vehículos con animación procedural ligada a la física, sin clips.

## Cuándo utilizarla
- Nueva parte móvil o luminosa.
- Ajustar giro de ruedas, destello de baliza, luces de freno, humo.

## Archivos que puede modificar
- `scripts/vehicles/vehicle_effects.gd`
- `scripts/kit/vehicle_kit.gd` (nodo con nombre fijo para la parte nueva)
- `tools/godot/asset_qa.gd` (chequeo del nodo nuevo)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `vehicle-rigging`.
- Docs: `docs/VEHICLE_PIPELINE.md` (Animación de vehículos), `docs/systems/VEHICLES.md`.

## Procedimiento
1. Definir de qué dato físico depende (velocidad, dirección, freno, conductor, choque).
2. Crear en el kit un nodo propio con nombre fijo y pivote en su eje de giro (bisagra de puerta, eje de limpiaparabrisas).
3. En `vehicle_effects.gd`: ubicarlo en `setup()` (tolerar que no exista) y moverlo en `update(delta)`.
4. Agregar a `asset_qa.gd` el chequeo del nodo y a la tabla del contrato.
5. Probar conduciendo y con las pruebas de vehículos.

## Convenciones técnicas
- Todo sale del estado físico real; nada de valores simulados.
- Materiales emisivos: cambiar `emission_energy_multiplier`, no reemplazar el material.

## Restricciones
- No usar `AnimationPlayer` para partes ligadas a la física.
- No romper los vehículos que no tengan la parte nueva.

## Validaciones (revisión visual)
- El movimiento corresponde a lo que hace el vehículo (no gira parado, no frena sin luz).

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa` · `$GODOT --path . -- --capture=<tag> --tests=vehicles`.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- Funciona en todos los vehículos que la tienen y no afecta a los demás.
- Documentado en el contrato.

## Ejemplos de uso
- «Que el remolque doble»: ya existe (`_update_trailer` en `vehicle_effects.gd`, nodo `Trailer`); la prueba `assetctl.py drive` mide su ángulo.
- «Que la baliza gire»: rotar `Lightbar/Blue_*` o alternar energía (hoy alterna).
- «Abrir la puerta al subir»: nodo `Door_FL` con pivote en la bisagra, animado desde `vehicle_interaction.gd`.
