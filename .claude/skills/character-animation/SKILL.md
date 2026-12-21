---
name: character-animation
description: Crear o modificar animaciones de personajes (clips procedurales del rig humanoide) y conectarlas al juego. Usar para 'agrega una animación de…', gestos, interacciones, ajustes de caminar o golpes.
---

# character-animation

## Objetivo
Agregar o mejorar clips expresivos y legibles en la biblioteca compartida, sin romper la mezcla.

## Cuándo utilizarla
- Clip nuevo (gesto, interacción, reacción, transición).
- Ajustar un clip existente.
- No usar para importar animaciones externas (→ `animation-retargeting`).

## Archivos que puede modificar
- `asset-library/animations/anim-humanoid-locomotion-01/source/generator.gd`
- `scripts/character/character_animator.gd` (`LOCO_STATES`, `ACTIONS`, `XFADE_INTO`)
- `scripts/character/prop_carry.gd`, `bone_dynamics.gd`, `face_blink.gd` (capas procedurales: agarre y uso de objetos, pelo, pestañeo)
- El sistema que dispara el clip (`scripts/player.gd`, `scripts/npc/*`, `scripts/vehicles/vehicle_interaction.gd`)

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `3d-asset-manager`, `asset-integration`.
- Docs: `docs/ANIMATION_PIPELINE.md`, `docs/systems/ANIMATION_SYSTEM.md`.

## Procedimiento
1. Definir fases y tiempos: anticipación → acción → sostén → recuperación (reglas en `docs/ANIMATION_PIPELINE.md`, Lenguaje de movimiento).
2. Agregar `[nombre, duración, loop, keys]` a `CLIPS` y su rama en `_pose()` con `_keys()`; reutilizar `GUARD`, `AIR`, `CROUCH`, `SLIDE`.
3. Registrar en `ACTIONS` (un disparo) o `LOCO_STATES` (estado).
4. Render en 3 o 4 instantes y en dos personajes distintos (`--anim=<clip> --t=<s>`). Mirar silueta y contacto con el suelo.
5. `python3 tools/asset_pipeline/assetctl.py export anim-humanoid-locomotion-01` (hoja de poses) y `python3 tools/asset_pipeline/assetctl.py qa`.
6. Conectar el disparo en el sistema que decide; no decidir estados en el animador.
7. Pruebas de juego. Documentar el clip en ambos documentos de animación.

## Convenciones técnicas
- Poses en grados por hueso + `hips_offset`; `{}` = reposo.
- Todos los clips tienen las mismas pistas.
- Nombres en minúscula, verbo o estado (`wave`, `interact`).
- Rotaciones grandes en `Hips`.

## Restricciones
- No crear animaciones por personaje ni geometría en un clip.
- Lo que depende de lo que el personaje lleva (sorbo de café, leer) no es un clip: es una pose de uso en `HOLDS` (`scripts/kit/character_props.gd`).
- No mover el cuerpo físico desde un clip.
- No cambiar duraciones de clips de combate sin revisar `scripts/combat/attack_library.gd` (ventanas de golpe).

## Validaciones (revisión visual)
- Se lee la intención en la pose extrema a contraluz.
- Sin deslizamiento de pies evidente ni partes bajo el suelo.
- Entra y sale sin salto desde idle, caminar y correr.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa` (reproduce todos los clips en todos los personajes) · `$GODOT --path . -- --capture=<tag>`.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- Clip en la biblioteca, registrado y documentado.
- QA y pruebas de juego pasan.
- Si se pidió en el juego: se dispara desde su sistema y se ve en una captura.

## Ejemplos de uso
- «Agrega una animación de interacción»: `interact` ya existe; conectarla con `animator.play_action("interact")` al presionar E.
- «Que las ranas saluden»: `wave` desde `office_worker.gd` al pasar cerca del jugador.
