# Jardinera de pasto (`veg-grass-patch-01`)

Rectángulo bajo de pasto para jardineras de la plaza.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `size` | [ancho, alto, largo] en m |
| `color` | Pasto |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/vegetation/veg-grass-patch-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where veg-grass-patch-01`.

## Notas y decisiones

Sin colisión: se camina encima.

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
