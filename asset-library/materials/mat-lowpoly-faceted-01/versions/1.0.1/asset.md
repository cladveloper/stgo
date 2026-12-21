# Material low poly facetado (`mat-lowpoly-faceted-01`)

Material único del mundo: normal plana por triángulo, variación de tono por triángulos en espacio mundo y oclusión de contacto. Se obtiene con LP.mat(color, jitter, cell).

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `albedo` | Color base |
| `jitter` | Variación por triángulo del patrón (0.03 personajes, 0.07 muros, 0.12 follaje) |
| `face_jitter` | Variación por cara de la malla |
| `cell_size` | Tamaño en metros de los triángulos del patrón |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/materials/mat-lowpoly-faceted-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where mat-lowpoly-faceted-01`.

## Notas y decisiones

Es el único material del proyecto. El exportador lo convierte a StandardMaterial3D con el mismo color al escribir GLB (glTF no soporta el shader).

## Historial

- 1.0.1 (2026-12-20): `scripts/lowpoly.gd` agrega `LP.bake()` (fusión de mallas). El material no cambia.
- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
