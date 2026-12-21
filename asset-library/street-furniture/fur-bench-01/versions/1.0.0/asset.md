# Banca de ladrillo (`fur-bench-01`)

Banca de plaza simple de bloque macizo.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `size` | [ancho, alto, fondo] en m |
| `color` | Ladrillo |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/street-furniture/fur-bench-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where fur-bench-01`.

## Notas y decisiones

—

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
