# Macizo de flores (`veg-flower-bed-01`)

Macizo de flores: cama verde baja con cuatro matas roja, amarilla, rosada y roja.

![preview](preview.png)

| | |
|---|---|
| Especie | Macizo de flores |
| Nombre científico | *cardenales (Pelargonium), rayito de sol (Lampranthus) y lavanda (Lavandula)* |
| Referencia real | macizos de los prados de Plaza de la Constitución y Plaza de Armas ([SANTIAGO_URBAN_TREES.md](../../../docs/research/SANTIAGO_URBAN_TREES.md)) |
| Dimensiones (escala 1) | 1.5 × 0.49 × 0.85 m (ancho × alto × fondo) |
| Geometría | 132 triángulos, 1 superficie, color de vértice (sin texturas) |
| Colores | cama `#3d8239`; flores `#db3948`, `#f0c435`, `#d959a3` |
| Clave en el kit | `"flowers"` → `VegKit.flowers()` |

## Uso en el juego

Hoy sin plantaciones: `VegetationSystem` conserva la especie (`Flores`, sin sombra propia), pero el anillo fijo de Plaza de Armas que la usaba se retiró el 2026-12-21. Disponible para prados y jardineras.

`VegetationSystem` (`scripts/world/vegetation_system.gd`) lo instancia con `MultiMeshInstance3D` (1 draw call por especie), con giro aleatorio y la escala que fija cada plantación, después de reservar el lugar en `SpatialOccupancy` (nunca sobre calzada).

## Fuente única de geometría

La malla se define una sola vez en `scripts/kit/vegetation_kit.gd`. El generador de este asset no tiene geometría: solo llama al kit.

```gdscript
const VegKit := preload("res://scripts/kit/vegetation_kit.gd")
var malla: ArrayMesh = VegKit.flowers()       # para MultiMesh; material: VegKit.material()

const Asset := preload("res://asset-library/vegetation/veg-flower-bed-01/source/generator.gd")
add_child(Asset.build())                        # ejemplar suelto (Node3D con la malla)
```

`build(params)` no tiene parámetros: la escala y el giro se aplican al instanciar.

## Notas y decisiones

- Material: `StandardMaterial3D` con color de vértice (rugosidad 0,88), el mismo que ya usaba el juego para toda la vegetación; no usa `mat-lowpoly-faceted-01` (por eso no lo declara como dependencia). El campo `material` de `stats.json` lo escribe el exportador para todo asset y aquí no aplica.
- Sin colisión propia (como en el juego): el despeje lo resuelve `SpatialOccupancy` al plantar.
- Es la misma malla que `VegetationSystem` armaba en línea (mismas piezas, medidas y colores), sin los anillos intermedios coplanares de troncos y ramas ni los triángulos degenerados de los polos de las esferas. Comparada píxel a píxel con la original (renders 800 × 800, dos o más ángulos): las copas, cajas y esferas salen idénticas; en los troncos cambia una franja de pocos píxeles en el borde luz/sombra (menos del 0,15 % de la imagen), porque al quitar anillos cambia la diagonal de cada cara.

## Historial

- 0.1.0 (2026-12-21): registrado desde la malla en línea de `VegetationSystem`; geometría movida a `scripts/kit/vegetation_kit.gd`. Comparado contra la malla original con renders por pares (sin diferencias visibles). Estado `review`.
