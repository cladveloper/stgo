# Casa colonial paramétrica (`bld-colonial-house-01`)

Volumen con techo de tejas a dos aguas y ventanas en las cuatro caras. Tamaño y color paramétricos; 6 instancias en la plaza.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `size` | [ancho, alto, largo] en m |
| `color` | Muros |
| `roof_color` | Techo |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/buildings/bld-colonial-house-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where bld-colonial-house-01`.

## Notas y decisiones

—

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
