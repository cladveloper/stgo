# Plátano oriental (`veg-plane-tree-01`)

Plátano oriental: tronco alto grisáceo, 3 ramas gruesas ascendentes y gran copa abovedada verde. Árbol de sombra de veredas anchas, la Alameda y Plaza de Armas.

![preview](preview.png)

| | |
|---|---|
| Especie | Plátano oriental |
| Nombre científico | *Platanus × acerifolia / P. orientalis* |
| Referencia real | 11–14 m; ~14 % del arbolado de parques y avenidas tradicionales ([SANTIAGO_URBAN_TREES.md](../../../docs/research/SANTIAGO_URBAN_TREES.md)) |
| Dimensiones (escala 1) | 5.34 × 9.25 × 5.29 m (ancho × alto × fondo) |
| Geometría | 372 triángulos, 1 superficie, color de vértice (sin texturas) |
| Colores | corteza `#857a66`, follaje `#4b8b3b` y `#63a349` |
| Clave en el kit | `"platano"` → `VegKit.platano()` |

## Uso en el juego

Árbol de vereda con alcorque, bandejón de la Alameda (alternado con la palma) y árboles con posición OSM que entregan `CivicDistrictBuilder` y `PlazaDeArmasBuilder` en `extra_trees` (Barrio Cívico: género *Platanus* o árbol de calle; Plaza de Armas: especie por defecto).

`VegetationSystem` (`scripts/world/vegetation_system.gd`) lo instancia con `MultiMeshInstance3D` (1 draw call por especie), con giro aleatorio y la escala que fija cada plantación, después de reservar el lugar en `SpatialOccupancy` (nunca sobre calzada).

## Fuente única de geometría

La malla se define una sola vez en `scripts/kit/vegetation_kit.gd`. El generador de este asset no tiene geometría: solo llama al kit.

```gdscript
const VegKit := preload("res://scripts/kit/vegetation_kit.gd")
var malla: ArrayMesh = VegKit.platano()       # para MultiMesh; material: VegKit.material()

const Asset := preload("res://asset-library/vegetation/veg-plane-tree-01/source/generator.gd")
add_child(Asset.build())                        # ejemplar suelto (Node3D con la malla)
```

`build(params)` no tiene parámetros: la escala y el giro se aplican al instanciar.

## Notas y decisiones

- Material: `StandardMaterial3D` con color de vértice (rugosidad 0,88), el mismo que ya usaba el juego para toda la vegetación; no usa `mat-lowpoly-faceted-01` (por eso no lo declara como dependencia). El campo `material` de `stats.json` lo escribe el exportador para todo asset y aquí no aplica.
- Sin colisión propia (como en el juego): el despeje lo resuelve `SpatialOccupancy` al plantar.
- Es la misma malla que `VegetationSystem` armaba en línea (mismas piezas, medidas y colores), sin los anillos intermedios coplanares de troncos y ramas ni los triángulos degenerados de los polos de las esferas. Comparada píxel a píxel con la original (renders 800 × 800, dos o más ángulos): las copas, cajas y esferas salen idénticas; en los troncos cambia una franja de pocos píxeles en el borde luz/sombra (menos del 0,15 % de la imagen), porque al quitar anillos cambia la diagonal de cada cara.

## Historial

- 0.1.0 (2026-12-21): registrado desde la malla en línea de `VegetationSystem`; geometría movida a `scripts/kit/vegetation_kit.gd`. Comparado contra la malla original con renders por pares (sin diferencias visibles). Estado `review`.
- 0.1.0 (2026-12-21, ajuste): colores corregidos para la luz `cinematic` del juego (tronco / estípite más oscuro y cálido; floración lila-azulada menos saturada). Sin cambios de geometría.
