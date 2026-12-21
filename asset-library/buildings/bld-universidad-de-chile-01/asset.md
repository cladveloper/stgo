# Casa Central de la Universidad de Chile (`bld-universidad-de-chile-01`)

Edificio neoclásico de la Universidad de Chile en la Alameda: fachada amarilla de dos pisos, molduras blancas, tres cuerpos salientes con frontón, estatua de Andrés Bello frente a la portada y reja de fierro sobre muro bajo.

![preview](preview.png)

Referencias: `referencias/edificios/universidad-de-chile-1…9.png`. La 1 y la 2 son la fachada frontal, la 3 a la 5 son vistas aéreas (techos, torreón y contexto con la Torre Entel), la 6 y la 7 son la reja y el cuerpo extremo, y la 8 y la 9 son la vista lateral con la cúpula. Encargo pasado por la sesión stgo-0f y confirmado por el usuario el 2026-12-21.

## Dimensiones

- Planta del edificio de 72 × 56 m (`width`, `depth`). La fachada queda en z = +28 y mira a +Z. Con la reja y la estatua, el conjunto mide 76,6 × 66,9 m y 26,6 m de alto (punta de la cúpula).
- Piso 1 hasta la imposta a 6,6 m; piso 2 hasta la cornisa a 13,4 m; balaustrada hasta unos 15 m.
- Cuerpos salientes: extremos de 10 m y central de 11 m, sobresalen 0,8 m. Ático hasta 17,4 m y frontón hasta 20,4 m.
- Torreón trasero con cúpula a 9 m del fondo. Estatua a 5,5 m de la fachada. Reja a 10 m de la fachada, con un acceso central de 7 m.

7 272 triángulos y 10 superficies tras `LP.bake`. Colisiones: volumen principal, cada cuerpo saliente, el pedestal y los dos tramos de reja.

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `width`, `depth` | Planta (m). Las alas reparten vanos de unos 4,2 m |
| `wall_color`, `trim_color` | Muros amarillos y molduras blancas (el zócalo y los balaustres derivan del muro) |
| `roof_color` | Zinc de los techos |
| `door_color` | Puertas de madera |
| `iron_color` | Reja y baranda del balcón |
| `bronze_color` | Estatua |
| `dome_color` | Cúpula y figuras del escudo |
| `statue`, `fence` | Incluir la estatua y la reja (`true` por defecto) |

## Uso

```gdscript
const Universidad := preload("res://asset-library/buildings/bld-universidad-de-chile-01/source/generator.gd")
add_child(Universidad.build({}))
```

En el mundo: `scripts/main.gd::_build_surroundings`, nodo `UniversidadDeChile` en (-102, 0, 0), rotación 90°, `depth` 36, fuera del muro oeste (ver `docs/WORLD_DESIGN.md`).

## Notas y decisiones

- Reutiliza `arch-arched-opening-01` para todas las ventanas y puertas de medio punto. Los marcos blancos son un segundo arco más grande detrás.
- Fachada principal "rica" (pilastras, marcos, balaustrada); costados y fondo simples (vanos oscuros) para respetar el presupuesto.
- La balaustrada es una banda de tono más oscuro entre zócalo y pasamanos blancos, sin balaustres modelados. El escudo del cuerpo central es una placa y dos figuras simples, y el medallón es un disco (no un reloj con agujas).
- Simplificaciones: techo de cuatro aguas único y bajo (las fotos muestran varios faldones y lucarnas), sin patios interiores, sin árboles (en el mundo se usan los de `veg-`). La reja y la estatua son parte del asset (se pueden apagar); si se reutilizan en otro lugar, extraerlas como `fur-`/`prop-`.
- Aviso de QA aceptado: 64 triángulos degenerados (prismas y arcos), como en los demás edificios.

## Historial

- 0.1.0 (2026-12-21, stgo-a1): **corrección de ubicación y color** pedida por el usuario tras la auditoría (estaba 9,3 m corrida y 6° girada respecto de OSM, en mostaza saturado). Ahora el mundo la ubica en el rectángulo mínimo de OSM `way/25018684` (centro 213,768 / 427,963, rot 17,29°); planta por defecto 84 × 50 m; muros ocre apagado `#cdb682`. La reja frontal se apaga en el mundo (caía sobre la vereda) y la estatua solo aparece si su punto queda fuera de la calzada.

- 0.1.0 (2026-12-21): creado (review).
