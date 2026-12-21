# Iglesia colonial de plaza (`bld-colonial-church-01`)

Iglesia de fachada neoclásica amarilla con dos torres campanario, inspirada en las iglesias del centro de Santiago. Nave de 30 m caminable alrededor, escalinata con rampa de colisión.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `wall_color` | Muros |
| `trim_color` | Cornisas, marcos, escalinata |
| `pilaster_color` | Pilastras |
| `roof_color` | Techo de tejas |
| `door_color` | Puertas |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/buildings/bld-colonial-church-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where bld-colonial-church-01`.

## Notas y decisiones

La fachada está a FACADE_Z = 13 m del origen (centro de la planta). En main.gd se ubica en z = -13 para que la fachada quede en z = 0.

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
