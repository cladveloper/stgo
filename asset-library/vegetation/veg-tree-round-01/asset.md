# Árbol de copa redonda (`veg-tree-round-01`)

Árbol urbano de copa esférica facetada con un segundo volumen más oscuro. 14 instancias.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `scale` | Escala visual (la colisión del tronco no escala) |
| `leaf_color` | Copa |
| `leaf_dark_color` | Copa secundaria |
| `trunk_color` | Tronco |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/vegetation/veg-tree-round-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where veg-tree-round-01`.

## Notas y decisiones

—

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
