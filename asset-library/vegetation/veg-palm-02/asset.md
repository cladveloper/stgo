# Palma chilena de estípite recto (`veg-palm-02`)

Palma chilena / canaria: estípite recto y robusto en dos tramos, cogollo y 14 frondas arqueadas en dos niveles. La que dibuja el juego en Plaza de Armas y la Alameda.

![preview](preview.png)

| | |
|---|---|
| Especie | Palma chilena de estípite recto |
| Nombre científico | *Jubaea chilensis / Phoenix canariensis* |
| Referencia real | estípite de 8–13 m con 14–16 frondas; patrimonio de Plaza de Armas y la Alameda ([SANTIAGO_URBAN_TREES.md](../../../docs/research/SANTIAGO_URBAN_TREES.md)) |
| Dimensiones (escala 1) | 5.79 × 9.9 × 6.42 m (ancho × alto × fondo) |
| Geometría | 384 triángulos, 1 superficie, color de vértice (sin texturas) |
| Colores | estípite `#6e6152` (tramo alto 6 % más claro, cogollo 15 % más oscuro), frondas `#3b7d35` y `#4f9642` |
| Clave en el kit | `"palma"` → `VegKit.palma()` |

## Uso en el juego

Bandejón de la Alameda (alternada con el plátano) y árboles con posición OSM que entregan `CivicDistrictBuilder` y `PlazaDeArmasBuilder` en `extra_trees` (palmas OSM del Barrio Cívico y arboleda de Plaza de Armas, donde domina).

`VegetationSystem` (`scripts/world/vegetation_system.gd`) lo instancia con `MultiMeshInstance3D` (1 draw call por especie), con giro aleatorio y la escala que fija cada plantación, después de reservar el lugar en `SpatialOccupancy` (nunca sobre calzada).

## Fuente única de geometría

La malla se define una sola vez en `scripts/kit/vegetation_kit.gd`. El generador de este asset no tiene geometría: solo llama al kit.

```gdscript
const VegKit := preload("res://scripts/kit/vegetation_kit.gd")
var malla: ArrayMesh = VegKit.palma()       # para MultiMesh; material: VegKit.material()

const Asset := preload("res://asset-library/vegetation/veg-palm-02/source/generator.gd")
add_child(Asset.build())                        # ejemplar suelto (Node3D con la malla)
```

`build(params)` no tiene parámetros: la escala y el giro se aplican al instanciar.

## Notas y decisiones

- Material: `StandardMaterial3D` con color de vértice (rugosidad 0,88), el mismo que ya usaba el juego para toda la vegetación; no usa `mat-lowpoly-faceted-01` (por eso no lo declara como dependencia). El campo `material` de `stats.json` lo escribe el exportador para todo asset y aquí no aplica.
- Sin colisión propia (como en el juego): el despeje lo resuelve `SpatialOccupancy` al plantar.
- Es la misma malla que `VegetationSystem` armaba en línea (mismas piezas, medidas y colores), sin los anillos intermedios coplanares de troncos y ramas ni los triángulos degenerados de los polos de las esferas. Comparada píxel a píxel con la original (renders 800 × 800, dos o más ángulos): las copas, cajas y esferas salen idénticas; en los troncos cambia una franja de pocos píxeles en el borde luz/sombra (menos del 0,15 % de la imagen), porque al quitar anillos cambia la diagonal de cada cara.
- **Por qué no es `veg-palm-01`**: `veg-palm-01` es la palmera del prototipo de la plaza colonial (tronco inclinado de 8 segmentos, 14 hojas en prisma, shader facetado, 22 mallas y colisión propia); hoy solo la usa `scripts/legacy/main_plaza_legacy.gd`. Esta es otro diseño (estípite recto en dos tramos, cogollo, frondas de dos cajas en dos niveles), de una sola superficie con color de vértice para MultiMesh. Según `docs/NAMING_CONVENTIONS.md`, un diseño distinto del mismo tipo lleva otro `NN`. No se recreó ni se tocó `veg-palm-01`.
- Respecto de la malla que el juego armaba en línea se omiten las piezas ocultas: las tapas superiores de los dos tramos del estípite (quedan dentro del tramo alto y del cogollo) y la cara de arranque de cada caja de fronda (queda dentro del cogollo o de la caja anterior). 598 → 384 triángulos, sin cambio visible.

## Historial

- 0.1.0 (2026-12-21): registrado desde la malla en línea de `VegetationSystem`; geometría movida a `scripts/kit/vegetation_kit.gd`. Comparado contra la malla original con renders por pares (sin diferencias visibles). Estado `review`.
- 0.1.0 (2026-12-21, ajuste): colores corregidos para la luz `cinematic` del juego (tronco / estípite más oscuro y cálido; floración lila-azulada menos saturada). Sin cambios de geometría.
