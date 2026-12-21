# Vano con arco de medio punto (`arch-arched-opening-01`)

Puerta/ventana/arco: rectángulo más medio cilindro. Se usa en la iglesia, la torre campanario y la galería.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `width` | Ancho (m) |
| `height` | Alto total hasta la clave (m) |
| `depth` | Espesor (m) |
| `color` | Color si no se pasa material |
| `material` | Material compartido (solo en código) |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/architecture-details/arch-arched-opening-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where arch-arched-opening-01`.

## Notas y decisiones

Sin hueco real: el vano oscuro sobresale la mitad de su espesor de la fachada.

## Historial

- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
