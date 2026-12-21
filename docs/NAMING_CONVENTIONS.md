# Convenciones de nombres

## IDs de assets

Formato `<prefijo>-<nombre-en-kebab>-<NN>`: minúsculas, números de 2 dígitos. La carpeta del asset se llama igual que su ID.

| Categoría (carpeta) | Prefijo | Ejemplo |
|---|---|---|
| `buildings/` | `bld-` | `bld-colonial-church-01` |
| `architecture-details/` | `arch-` | `arch-arched-opening-01` |
| `vehicles/` | `veh-` | `veh-sedan-01` |
| `characters/` | `chr-` (personajes), `rig-` (esqueletos) | `chr-player-01`, `rig-humanoid-01` |
| `vegetation/` | `veg-` | `veg-palm-01` |
| `street-furniture/` | `fur-` | `fur-bench-01` |
| `props/` | `prop-` | `prop-street-lamp-01` |
| `materials/` | `mat-` | `mat-lowpoly-faceted-01` |
| `decals/` | `dec-` | `dec-crosswalk-01` |
| `animations/` | `anim-` | `anim-humanoid-locomotion-01` |

- `NN` diferencia **variantes de diseño** (`veg-tree-round-02` es otro árbol). Los cambios de un mismo asset se manejan con versiones semver, no con un ID nuevo.
- Los nombres se describen en inglés técnico (`church`, `bench`); el campo `name` del manifiesto va en español.

## Archivos dentro de un asset

`manifest.json`, `asset.md`, `stats.json`, `model.glb`, `preview.png`, `thumbnails/thumb-256.png`, `renders/<vista>.png` (`front`, `side`, `back`, `three-quarter`, `poses`), `source/generator.gd`, `versions/<semver>/`.

## Código

- GDScript: archivos `snake_case.gd`, funciones privadas `_snake`, constantes `UPPER_SNAKE`, scripts precargados como `PascalCase` (`const Church := preload(...)`).
- Nodos raíz de assets en PascalCase descriptivo (`ColonialChurch`, `PlayerCharacter`).
- Shaders: `snake_case.gdshader`; uniforms globales `snake_case` en `[shader_globals]`.

## Huesos

Nombres de `SkeletonProfileHumanoid` de Godot: `Root`, `Hips`, `Spine`, `Chest`, `Neck`, `Head`, `{Left,Right}{UpperArm,LowerArm,Hand,UpperLeg,LowerLeg,Foot}`. El esqueleto se llama `Skeleton3D`.

## Clips de animación

Minúsculas, un verbo o estado: `idle`, `walk`, `run`, `jump`, `fall`, `wave`, `interact`.

## Vehículos

Nodos del contrato de conducción: `Wheel_FL`, `Wheel_FR`, `Wheel_RL`, `Wheel_RR` (hijo `Spin`), `WheelExtra_<n><L|R>`, `Headlights`, `BrakeLights`, `Lightbar` (`Blue_L`, `Blue_R`), `PlateFront`, `PlateRear`. Claves de catálogo en `snake_case` (`police_suv`, `bus_articulated`).

## Fichas

Claves en `snake_case` inglés (`top`, `bottom`, `shoes`, `hood`); el campo `name` en PascalCase sin tildes (es el nombre del nodo raíz).

## Estados

`draft` → `review` → `approved` → (`deprecated`).
