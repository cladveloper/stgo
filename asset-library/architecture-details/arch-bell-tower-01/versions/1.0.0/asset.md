# Torre campanario colonial (`arch-bell-tower-01`)

Torre de 16 m con campanario de cuatro arcos, tambor, cúpula, linterna y cruz (~26 m en total). Incluye colisión del cuerpo.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `wall_color` | Muros |
| `trim_color` | Cornisas y tambor |
| `dome_color` | Cúpula y linterna |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/architecture-details/arch-bell-tower-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where arch-bell-tower-01`.

## Notas y decisiones

—

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
