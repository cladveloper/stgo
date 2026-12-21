# Edificio con galería de arcos (`bld-arcade-gallery-01`)

Edificio de dos aguas con portal de pilares y arcos abierto hacia el frente (+Z), como los portales de la Plaza de Armas.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `length` | Largo de la galería (m) |
| `wall_color` | Muros |
| `roof_color` | Techo |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/buildings/bld-arcade-gallery-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where bld-arcade-gallery-01`.

## Notas y decisiones

Modelado originalmente con la galería hacia -X; el generador lo gira 90° para cumplir la convención +Z. En main.gd se instancia con rotación -90°.

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
