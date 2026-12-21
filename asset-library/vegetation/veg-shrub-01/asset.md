# Arbusto ornamental (`veg-shrub-01`)

Arbusto ornamental bajo de tres volúmenes verdes, para bordes de jardineras y prados.

![preview](preview.png)

| | |
|---|---|
| Especie | Arbusto ornamental |
| Nombre científico | *boj (Buxus sempervirens) / pittosporum (Pittosporum tobira)* |
| Referencia real | arbustos bajos de borde de jardineras y tazas ([SANTIAGO_URBAN_TREES.md](../../../docs/research/SANTIAGO_URBAN_TREES.md)) |
| Dimensiones (escala 1) | 1.77 × 1.44 × 1.5 m (ancho × alto × fondo) |
| Geometría | 120 triángulos, 1 superficie, color de vértice (sin texturas) |
| Colores | `#3d8239` y `#539e49` |
| Clave en el kit | `"shrub"` → `VegKit.shrub()` |

## Uso en el juego

Hoy sin plantaciones: `VegetationSystem` conserva la especie (`Arbustos`, sin sombra propia), pero el anillo fijo de Plaza de Armas que la usaba se retiró el 2026-12-21. Disponible para jardineras y bordes de prado.

`VegetationSystem` (`scripts/world/vegetation_system.gd`) lo instancia con `MultiMeshInstance3D` (1 draw call por especie), con giro aleatorio y la escala que fija cada plantación, después de reservar el lugar en `SpatialOccupancy` (nunca sobre calzada).

## Fuente única de geometría

La malla se define una sola vez en `scripts/kit/vegetation_kit.gd`. El generador de este asset no tiene geometría: solo llama al kit.

```gdscript
const VegKit := preload("res://scripts/kit/vegetation_kit.gd")
var malla: ArrayMesh = VegKit.shrub()       # para MultiMesh; material: VegKit.material()

const Asset := preload("res://asset-library/vegetation/veg-shrub-01/source/generator.gd")
add_child(Asset.build())                        # ejemplar suelto (Node3D con la malla)
```

`build(params)` no tiene parámetros: la escala y el giro se aplican al instanciar.

## Notas y decisiones

- Material: `StandardMaterial3D` con color de vértice (rugosidad 0,88), el mismo que ya usaba el juego para toda la vegetación; no usa `mat-lowpoly-faceted-01` (por eso no lo declara como dependencia). El campo `material` de `stats.json` lo escribe el exportador para todo asset y aquí no aplica.
- Sin colisión propia (como en el juego): el despeje lo resuelve `SpatialOccupancy` al plantar.
- Es la misma malla que `VegetationSystem` armaba en línea (mismas piezas, medidas y colores), sin los anillos intermedios coplanares de troncos y ramas ni los triángulos degenerados de los polos de las esferas. Comparada píxel a píxel con la original (renders 800 × 800, dos o más ángulos): las copas, cajas y esferas salen idénticas; en los troncos cambia una franja de pocos píxeles en el borde luz/sombra (menos del 0,15 % de la imagen), porque al quitar anillos cambia la diagonal de cada cara.
- Aviso de QA aceptado: la base queda en y = −0,24 m porque la esfera principal (radio 0,72 a y = 0,48) se hunde en el suelo, igual que en la malla original del juego; así el arbusto nace del prado sin dejar ver su parte inferior. No se cambió para no alterar cómo se ve.

## Historial

- 0.1.0 (2026-12-21): registrado desde la malla en línea de `VegetationSystem`; geometría movida a `scripts/kit/vegetation_kit.gd`. Comparado contra la malla original con renders por pares (sin diferencias visibles). Estado `review`.
