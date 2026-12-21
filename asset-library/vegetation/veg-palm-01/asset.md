# Palmera chilena (`veg-palm-01`)

Palmera de tronco segmentado inclinado y 14 hojas en prisma, como las de la Plaza de Armas.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `trunk_color` | Tronco |
| `leaf_color` | Hojas claras |
| `leaf_dark_color` | Hojas oscuras |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/vegetation/veg-palm-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where veg-palm-01`.

## Notas y decisiones

—

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
