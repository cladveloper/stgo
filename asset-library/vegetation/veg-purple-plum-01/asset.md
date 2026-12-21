# Ciruelo de flor (`veg-purple-plum-01`)

Ciruelo de flor: tronco delgado oscuro, 3 ramas en vaso y copa compacta de follaje púrpura-burdeo.

![preview](preview.png)

| | |
|---|---|
| Especie | Ciruelo de flor |
| Nombre científico | *Prunus cerasifera 'Pissardii'* |
| Referencia real | 5–7 m; ~4,0 % en calles y veredas ([SANTIAGO_URBAN_TREES.md](../../../docs/research/SANTIAGO_URBAN_TREES.md)) |
| Dimensiones (escala 1) | 2.82 × 5.05 × 3.24 m (ancho × alto × fondo) |
| Geometría | 284 triángulos, 1 superficie, color de vértice (sin texturas) |
| Colores | corteza `#4a3532`, follaje `#732a3e` y `#943a52` |
| Clave en el kit | `"prunus"` → `VegKit.prunus()` |

## Uso en el juego

Árbol de vereda con alcorque (lista de especies de calle de `VegetationSystem`).

`VegetationSystem` (`scripts/world/vegetation_system.gd`) lo instancia con `MultiMeshInstance3D` (1 draw call por especie), con giro aleatorio y la escala que fija cada plantación, después de reservar el lugar en `SpatialOccupancy` (nunca sobre calzada).

## Fuente única de geometría

La malla se define una sola vez en `scripts/kit/vegetation_kit.gd`. El generador de este asset no tiene geometría: solo llama al kit.

```gdscript
const VegKit := preload("res://scripts/kit/vegetation_kit.gd")
var malla: ArrayMesh = VegKit.prunus()       # para MultiMesh; material: VegKit.material()

const Asset := preload("res://asset-library/vegetation/veg-purple-plum-01/source/generator.gd")
add_child(Asset.build())                        # ejemplar suelto (Node3D con la malla)
```

`build(params)` no tiene parámetros: la escala y el giro se aplican al instanciar.

## Notas y decisiones

- Material: `StandardMaterial3D` con color de vértice (rugosidad 0,88), el mismo que ya usaba el juego para toda la vegetación; no usa `mat-lowpoly-faceted-01` (por eso no lo declara como dependencia). El campo `material` de `stats.json` lo escribe el exportador para todo asset y aquí no aplica.
- Sin colisión propia (como en el juego): el despeje lo resuelve `SpatialOccupancy` al plantar.
- Es la misma malla que `VegetationSystem` armaba en línea (mismas piezas, medidas y colores), sin los anillos intermedios coplanares de troncos y ramas ni los triángulos degenerados de los polos de las esferas. Comparada píxel a píxel con la original (renders 800 × 800, dos o más ángulos): las copas, cajas y esferas salen idénticas; en los troncos cambia una franja de pocos píxeles en el borde luz/sombra (menos del 0,15 % de la imagen), porque al quitar anillos cambia la diagonal de cada cara.

## Historial

- 0.1.0 (2026-12-21): registrado desde la malla en línea de `VegetationSystem`; geometría movida a `scripts/kit/vegetation_kit.gd`. Comparado contra la malla original con renders por pares (sin diferencias visibles). Estado `review`.
