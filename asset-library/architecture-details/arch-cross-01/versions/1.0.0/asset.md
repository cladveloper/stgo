# Cruz de remate (`arch-cross-01`)

Cruz metálica para torres y frontones.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `size` | Escala uniforme (1 = 1.6 m de alto) |
| `color` | Color del metal |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/architecture-details/arch-cross-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where arch-cross-01`.

## Notas y decisiones

—

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
