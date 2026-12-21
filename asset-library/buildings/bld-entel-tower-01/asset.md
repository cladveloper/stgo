# Torre Entel (`bld-entel-tower-01`)

Torre de telecomunicaciones Entel (Santiago, 1974; Alameda con Amunátegui), a escala real: 127 m con el mástil. Hito visible desde todo el mundo de juego.

![preview](preview.png)

Referencias: tres fotos entregadas por el usuario el 2026-12-21 (vista de calle, vista desde la Alameda, vista aérea al atardecer con la pantalla encendida). Las proporciones se midieron sobre la vista desde la Alameda tomando el diámetro del fuste como unidad.

## Dimensiones

| Parte | Altura (m) | Radio (m) |
|---|---|---|
| Basamento con acceso (+Z) | 0–0,6 | 8,1 |
| Fuste de hormigón (leve ahusamiento) | 0,6–72 | 5,3 → 5,1 |
| Copa (cono invertido + anillo con franja azul) | 72–79,6 | 10 |
| Tambor oscuro con pantalla LED emisiva y logo `e)` (Label3D, frente y atrás) | 79,6–90,2 | 8,5 |
| Balcón · banda de vidrio azul · balcón | 90,2–98 | 10,6 / 9 / 10,4 |
| Tambor de antenas con franja de ventanas · balcón | 98–106,9 | 8 / 9 |
| Tambor superior y remate | 106,9–115 | 5,8 |
| Mástil reticulado, antena y baliza roja | 115–127,8 | 1,5 → 0,1 |

2 356 triángulos, 10 superficies tras `LP.bake`, 2 `Label3D`. Colisión: basamento y fuste (`LP.solid_box`); la cabeza queda fuera del alcance del jugador.

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `concrete_color` | Fuste y remate |
| `trim_color` | Copa, losas, tambores claros, basamento |
| `rail_color` | Barandas y antenas parabólicas |
| `band_color` | Franja azul de la copa |
| `glass_color` | Banda de vidrio |
| `drum_color` | Tambor de la pantalla |
| `screen_color` | Pantalla LED (emisiva) |
| `logo_text`, `logo_color` | Texto de la pantalla (`""` para apagarlo) |
| `mast_color` | Mástil |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const EntelTower := preload("res://asset-library/buildings/bld-entel-tower-01/source/generator.gd")
add_child(EntelTower.build({}))
```

En el mundo: `scripts/main.gd::_build_surroundings`, nodo `TorreEntel` en (-95, 0, -95) con rotación 45°, fuera del área jugable (ver `docs/WORLD_DESIGN.md`).

## Notas y decisiones

- Escala real (127 m): supera el rango previo de la categoría (80 m); el rango de `buildings` en `assetctl.py` y `tools/godot/asset_qa.gd` se subió a 140 m.
- Es el primer edificio contemporáneo: la biblia lista el "entorno urbano contemporáneo" como abierto; este asset lo pidió el usuario explícitamente. Usa el mismo material facetado del entorno (`LP.mat`) y los emisivos de la regla "solo brillan vidrios y emisivos".
- El logo es texto (`Label3D`), no una imagen de marca. No se modelaron la escultura temporal de la foto ni el entorno de oficinas.
- Aviso de QA aceptado: 12 triángulos degenerados (polos de la esfera de la baliza).
- Sin piezas `arch-` reutilizables aplicables (son coloniales); los helpers `_drum`, `_balcony` y `_dishes` son locales. Si aparece otra torre de antenas, extraer `_balcony`/`_dishes` como `arch-`.

## Historial

- 0.1.0 (2026-12-21, stgo-a1): **ancho ajustado a la huella OSM** `way/462866500` (Ø 16,6 m; antes 26 % más ancha): parámetro `radius_scale` = 0,78 que escala X/Z de mallas y colisiones sin tocar alturas. El mundo la ubica en el centro OSM (−257,963; 438,192) y su edificio base (`way/819990863`) ahora existe como edificio del Barrio Cívico.

- 0.1.0 (2026-12-21): creado (review).
