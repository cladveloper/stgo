# Arquitectura

## Arranque

`main.tscn` contiene un solo nodo, `Main`, con `scripts/main.gd`. Su `_ready()` hace:

1. `_setup_input()`: registra las acciones (`move_*`, `run`, `jump`, `cam_left/right`) por código.
2. Iluminación: `LightingPresets.by_name(--lighting)` → `LightingRig.apply()`, y luego `CloudLayer`.
3. Mundo: `_build_ground()`, `_build_church()` y `_build_surroundings()` instancian assets de `asset-library/` llamando a `build(params)` de cada generador. `_place()` fusiona cada asset por material con `LP.bake()` (salvo `--no-bake`).
4. `_spawn_player()`: un `CharacterBody3D` con `scripts/player.gd`.
5. HUD o modo captura (`--capture=<tag>`).

## Módulos

| Ruta | Responsabilidad |
|---|---|
| `scripts/main.gd` | Composición del mundo (layout). No contiene geometría propia salvo el suelo y los límites. |
| `scripts/lowpoly.gd` | `LP`: materiales cacheados (`LP.mat`), primitivas, colisiones, parseo de parámetros (`v3`, `col`) y `bake()` (fusión de mallas por material). |
| `scripts/player.gd` | PlayerMovement: estados de movimiento, física con impulso, aterrizajes contextuales, cámara (pivote `top_level` + `SpringArm3D`) y sacudida. |
| `scripts/character/character_animator.gd` | AnimationTree: locomoción + capa de acciones (no decide estados). |
| `scripts/combat/*` | Combate: controlador, combos, medidor de flujo, hitbox, datos de ataques, HUD. |
| `scripts/lighting/*` | Perfil, presets y rig de iluminación ([LIGHTING.md](LIGHTING.md)). |
| `scripts/sky/cloud_layer.gd` | Nubes low poly en una sola malla. |
| `scripts/tools/capture.gd` | Modo captura: tomas fijas, FPS y prueba de animación con inputs simulados. |
| `scripts/mesh/*` | `LoftMesh` (primitiva de loft pintada por vértice) y `MK` (atajos). |
| `scripts/kit/*` | Kits y catálogos de personajes y vehículos: `character_kit`, `character_heads`, `character_props`, `character_catalog`, `vehicle_kit`, `vehicle_catalog`, `kit_common` ([MODELING_GUIDELINES.md](MODELING_GUIDELINES.md)). |
| `scripts/vehicles/*` | Conducción ([systems/VEHICLES.md](systems/VEHICLES.md)). |
| `scripts/npc/*` | NPC y mobs (base, oficinista, rata). |
| `asset-library/**/source/generator.gd` | Generadores de assets ([ASSET_PIPELINE.md](ASSET_PIPELINE.md)). |
| `tools/` | `assetctl.py` (biblioteca, exportación, QA, regresión, catálogo), `godot/` (exportador, estudio de renders, control de calidad), `qa/` (scripts y línea base), galería web. |

## Contrato de un generador

```gdscript
extends RefCounted
const DEFAULTS := {...}                       # parámetros por defecto (JSON-compatibles)
static func build(params := {}) -> Node3D     # construye el asset (geometría + colisiones)
# Opcionales para el exportador:
static func export_resources(dir) -> Array    # recursos extra (p. ej. animations.tres)
static func preview_poses() -> Array          # hoja de poses para el preview
```

Los generadores son estáticos y deterministas: el mismo `params` produce el mismo resultado en el juego, en el exportador y en la galería.

## Personaje, movimiento, animación y combate

```
Player (CharacterBody3D, scripts/player.gd)          ← PlayerMovement: máquina de estados
├─ CollisionShape3D (cápsula r 0.35; 1.8 m de pie, 1.1 m agachado/deslizando)
├─ Bernardo / Eloisa      ← chr-bernardo-01 / chr-eloisa-01 build(); rotación Y = orientación de juego
│  └─ Scale               ← estatura (glTF descarta la escala de la raíz)
│     ├─ Skeleton3D       ← rig-humanoid-01 (18 huesos, SkeletonProfileHumanoid)
│     │  └─ Body (MeshInstance3D con skin, 1 superficie)
│  └─ AnimationTree       ← CharacterAnimator (biblioteca de anim-humanoid-locomotion-01)
├─ Combat (Node)          ← PlayerCombatController (+ ComboManager, CombatFlowMeter, AttackHitbox)
│  └─ CPUParticles3D      (chispas de impacto, top_level)
└─ CamPivot (top_level) └─ SpringArm3D └─ Camera3D
CombatHUDLayer (CanvasLayer) └─ CombatHUD
```

- **Única fuente de verdad del estado**: `player.gd` decide el estado de movimiento, `PlayerCombatController` el ataque y `CharacterAnimator` solo muestra lo que le piden. No hay estados duplicados.
- **Separación de assets**: el modelo, el rig y las animaciones son tres assets distintos; `player.gd` los compone.
- **Orden por cuadro**:
  1. Input y suelo.
  2. Acciones (salto, esquiva, agacharse o deslizarse).
  3. Velocidad según el estado.
  4. `combat.physics_update()` (impulsos e hitbox).
  5. `move_and_slide()`.
  6. Animación.
- **Orientación**: los modelos miran a +Z y la orientación de juego es `_model.rotation.y`. Las acrobacias rotan el hueso `Hips`; el cuerpo físico nunca rota.

Detalle en [systems/PLAYER_MOVEMENT.md](systems/PLAYER_MOVEMENT.md), [systems/COMBAT_SYSTEM.md](systems/COMBAT_SYSTEM.md) y [systems/ANIMATION_SYSTEM.md](systems/ANIMATION_SYSTEM.md).

## Datos generados (no editar a mano)

`asset-library/*/*/stats.json`, `qa.json`, `model.glb`, `preview.png`, `thumbnails/`, `renders/`, `asset-library/registry.json` y `registry.js`, `docs/ASSET_CATALOG.md`, `docs/art/` y `screenshots/`.
