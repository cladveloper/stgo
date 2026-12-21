# Jugador (`chr-player-01`)

Personaje del jugador: afro negro grande, ojos ovalados, nariz grande, barba de puntos, polerón gris, jeans azules y zapatillas blancas. v1: primitivas rígidas con pivotes para animación procedural.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| — | Sin parámetros |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/characters/chr-player-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where chr-player-01`.

## Notas y decisiones

v1.0.0 conserva el modelo original del prototipo (sin esqueleto).

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
