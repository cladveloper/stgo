# Quillay (`veg-quillay-01`)

Quillay nativo: tronco oscuro que se abre en 3 ramas y copa siempreverde densa e irregular de cuatro volúmenes.

![preview](preview.png)

| | |
|---|---|
| Especie | Quillay |
| Nombre científico | *Quillaja saponaria* |
| Referencia real | 7–10 m; especie nativa n.º 1 (~13,8 % en parques urbanos) ([SANTIAGO_URBAN_TREES.md](../../../docs/research/SANTIAGO_URBAN_TREES.md)) |
| Dimensiones (escala 1) | 4.28 × 6.3 × 3.62 m (ancho × alto × fondo) |
| Geometría | 284 triángulos, 1 superficie, color de vértice (sin texturas) |
| Colores | corteza `#594433`, follaje `#2f6b36` y `#3e7f43` |
| Clave en el kit | `"quillay"` → `VegKit.quillay()` |

## Uso en el juego

Árbol de vereda con alcorque y árboles con posición OSM que entregan `CivicDistrictBuilder` y `PlazaDeArmasBuilder` en `extra_trees` (especie por defecto del Barrio Cívico; a escala 0,45 hace de naranjo en el Patio de los Naranjos de La Moneda; parte de la arboleda de Plaza de Armas).

`VegetationSystem` (`scripts/world/vegetation_system.gd`) lo instancia con `MultiMeshInstance3D` (1 draw call por especie), con giro aleatorio y la escala que fija cada plantación, después de reservar el lugar en `SpatialOccupancy` (nunca sobre calzada).

## Fuente única de geometría

La malla se define una sola vez en `scripts/kit/vegetation_kit.gd`. El generador de este asset no tiene geometría: solo llama al kit.

```gdscript
const VegKit := preload("res://scripts/kit/vegetation_kit.gd")
var malla: ArrayMesh = VegKit.quillay()       # para MultiMesh; material: VegKit.material()

const Asset := preload("res://asset-library/vegetation/veg-quillay-01/source/generator.gd")
add_child(Asset.build())                        # ejemplar suelto (Node3D con la malla)
```

`build(params)` no tiene parámetros: la escala y el giro se aplican al instanciar.

## Notas y decisiones

- Material: `StandardMaterial3D` con color de vértice (rugosidad 0,88), el mismo que ya usaba el juego para toda la vegetación; no usa `mat-lowpoly-faceted-01` (por eso no lo declara como dependencia). El campo `material` de `stats.json` lo escribe el exportador para todo asset y aquí no aplica.
- Sin colisión propia (como en el juego): el despeje lo resuelve `SpatialOccupancy` al plantar.
- Es la misma malla que `VegetationSystem` armaba en línea (mismas piezas, medidas y colores), sin los anillos intermedios coplanares de troncos y ramas ni los triángulos degenerados de los polos de las esferas. Comparada píxel a píxel con la original (renders 800 × 800, dos o más ángulos): las copas, cajas y esferas salen idénticas; en los troncos cambia una franja de pocos píxeles en el borde luz/sombra (menos del 0,15 % de la imagen), porque al quitar anillos cambia la diagonal de cada cara.

## Historial

- 0.1.0 (2026-12-21): registrado desde la malla en línea de `VegetationSystem`; geometría movida a `scripts/kit/vegetation_kit.gd`. Comparado contra la malla original con renders por pares (sin diferencias visibles). Estado `review`.
