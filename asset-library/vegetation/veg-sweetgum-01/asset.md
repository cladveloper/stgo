# Liquidámbar (`veg-sweetgum-01`)

Liquidámbar: tronco recto y copa piramidal de tres estratos cónicos que pasan de verde a ámbar otoñal.

![preview](preview.png)

| | |
|---|---|
| Especie | Liquidámbar |
| Nombre científico | *Liquidambar styraciflua* |
| Referencia real | 9–12 m; ~6,3 %, de las especies de mayor crecimiento en alineación de calles ([SANTIAGO_URBAN_TREES.md](../../../docs/research/SANTIAGO_URBAN_TREES.md)) |
| Dimensiones (escala 1) | 3.41 × 7.9 × 3.33 m (ancho × alto × fondo) |
| Geometría | 312 triángulos, 1 superficie, color de vértice (sin texturas) |
| Colores | corteza `#69513e`, follaje `#4e993e` → `#c98d2e` |
| Clave en el kit | `"liquidambar"` → `VegKit.liquidambar()` |

## Uso en el juego

Árbol de vereda con alcorque (la especie más repetida en la lista de calle) y árboles con posición OSM que entregan `CivicDistrictBuilder` y `PlazaDeArmasBuilder` en `extra_trees` (Barrio Cívico: género *Acer*).

`VegetationSystem` (`scripts/world/vegetation_system.gd`) lo instancia con `MultiMeshInstance3D` (1 draw call por especie), con giro aleatorio y la escala que fija cada plantación, después de reservar el lugar en `SpatialOccupancy` (nunca sobre calzada).

## Fuente única de geometría

La malla se define una sola vez en `scripts/kit/vegetation_kit.gd`. El generador de este asset no tiene geometría: solo llama al kit.

```gdscript
const VegKit := preload("res://scripts/kit/vegetation_kit.gd")
var malla: ArrayMesh = VegKit.liquidambar()       # para MultiMesh; material: VegKit.material()

const Asset := preload("res://asset-library/vegetation/veg-sweetgum-01/source/generator.gd")
add_child(Asset.build())                        # ejemplar suelto (Node3D con la malla)
```

`build(params)` no tiene parámetros: la escala y el giro se aplican al instanciar.

## Notas y decisiones

- Material: `StandardMaterial3D` con color de vértice (rugosidad 0,88), el mismo que ya usaba el juego para toda la vegetación; no usa `mat-lowpoly-faceted-01` (por eso no lo declara como dependencia). El campo `material` de `stats.json` lo escribe el exportador para todo asset y aquí no aplica.
- Sin colisión propia (como en el juego): el despeje lo resuelve `SpatialOccupancy` al plantar.
- Es la misma malla que `VegetationSystem` armaba en línea (mismas piezas, medidas y colores), sin los anillos intermedios coplanares de troncos y ramas ni los triángulos degenerados de los polos de las esferas. Comparada píxel a píxel con la original (renders 800 × 800, dos o más ángulos): las copas, cajas y esferas salen idénticas; en los troncos cambia una franja de pocos píxeles en el borde luz/sombra (menos del 0,15 % de la imagen), porque al quitar anillos cambia la diagonal de cada cara.
- Excepción: este árbol conserva los 4 anillos intermedios de la malla original en tronco y conos; sin ellos el sombreado de los conos marcaba las diagonales.

## Historial

- 0.1.0 (2026-12-21): registrado desde la malla en línea de `VegetationSystem`; geometría movida a `scripts/kit/vegetation_kit.gd`. Comparado contra la malla original con renders por pares (sin diferencias visibles). Estado `review`.
