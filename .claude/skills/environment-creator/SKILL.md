---
name: environment-creator
description: Crear o modificar vegetación, suelo, cielo, nubes y atmósfera del mundo (prefijo veg- y sistemas en scripts/sky/). Usar junto a 3d-asset-manager.
---

# environment-creator

## Cuándo activar
Árboles, palmeras, pasto, jardineras (`veg-`), el cielo (`shaders/sky.gdshader`), las nubes (`scripts/sky/cloud_layer.gd`) y la niebla.

## Leer primero
3d-asset-manager, `docs/ART_DIRECTION.md`, `docs/LIGHTING.md` (cielo y niebla), `docs/PERFORMANCE.md`.

## Herramientas
3d-asset-manager. Para cielo y atmósfera: `$GODOT --path . -- --capture=<tag>` y revisar `screenshots/`.

## Flujo
- **Vegetación**: como cualquier asset. Esferas de pocos segmentos (6–7 radiales) para las copas, `jitter` 0.10–0.12 y `cell` ~1.0 en el follaje.
- **Cielo y nubes**: son sistemas, no assets de la biblioteca. Cambiar parámetros, capturar antes y después, comparar FPS y documentar en `docs/LIGHTING.md`.

## Restricciones
- Sin nubes volumétricas ni partículas costosas; el cielo debe ser barato por píxel (sin bucles).
- Elementos repetidos (árboles): bajo conteo de polígonos (< 400 tris); si superan ~50 instancias, considerar MultiMesh.
- Sombras: la vegetación lejana o decorativa puede desactivar `cast_shadow`.

## Nombres
`veg-<tipo>-<NN>`.

## Exportación
Estándar. El cielo no se exporta; su "preview" son las capturas del modo captura.

## Checklist
- [ ] FPS de captura antes y después (el cielo no debe bajar > 5 %)
- [ ] Colores coherentes con el golden hour
- [ ] Checklist del 3d-asset-manager

## Documentación
`docs/LIGHTING.md` (cielo y atmósfera), `asset.md` (vegetación).

## Vegetación urbana con MultiMesh (`VegetationSystem`)
- Modelar especies distintas (`palm`, `broadleaf`, `jacaranda`, `cypress`, `shrub`, `flowers`) pintadas por vértice desde `PrimitiveMesh.get_mesh_arrays()` -> `ArrayMesh` -> `MeshDataTool`.
- Instanciar siempre con `MultiMeshInstance3D` (1 draw call por especie) y filtrar cada instancia con `not road_system.is_on_road(pos, 0.9)` para no invadir calzadas ni tapar fachadas cívicas.
- Nubes (`CloudLayer`) escaladas al sector (`ring_radius = 680`, `height = 175..265 m`) y Cordillera de los Andes (`AndesCordillera`) al este (`+X`).
