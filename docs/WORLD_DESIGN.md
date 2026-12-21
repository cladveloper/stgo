# Diseño del mundo

## Coordenadas

Metros, Y arriba. La fachada de la iglesia está en z = 0 y mira a +Z (hacia la plaza). Área jugable de ±70 m en X y Z (muros invisibles). Suelo de 240 × 240 m. Anillo de nubes a ~190 m.

```
                  -Z (detrás de la iglesia)
        casas (-8,-58) (14,-58)    árboles z=-48
                 ┌──────────┐
   casa (-33,-14)│  IGLESIA │ palmera (14,-34)
   casa (-36, 2) │ nave 30 m│            árbol (22,-8)
                 └──fachada─┘ z=0 (escalinata hasta z=4)
   casa (-34,18)  palmera(-15,12)         ┌ galería ┐
   árboles x=-20                árboles   │ x=34    │
   z=6..36         plaza        x=20      │ z=-4..24│
   casa (-24,44)   jugador (0,26)          └─────────┘
                  +Z
```

## Instancias (en `scripts/main.gd`)

| Asset | Instancias | Posiciones |
|---|---|---|
| `bld-colonial-church-01` | 1 | (0, 0, -13), con la fachada en z = 0 |
| `bld-colonial-house-01` | 6 | (-34,18), (-36,2), (-33,-14), (-24,44), (-8,-58), (14,-58), con tamaño y color propios |
| `bld-arcade-gallery-01` | 1 | (34, 0, 10), rotación -90° (galería hacia la plaza) |
| `bld-universidad-de-chile-01` | 1 | (-102, 0, 0), rotación 90°, `depth` 36 (fachada hacia la plaza, +X). Fuera del muro oeste: la reja queda en x = -71,5 y el fondo en x = -120 (borde del suelo); asoma sobre las casas del lado oeste |
| `bld-entel-tower-01` | 1 | (-95, 0, -95), rotación 45° (pantalla hacia la plaza). Fuera del área jugable: hito de 127 m que se ve detrás de la iglesia, a la izquierda |
| `veg-palm-01` | 2 | (-15, 12), (14, -34) |
| `veg-tree-round-01` | 14 | Hileras x = ±20 (z 6–40), fila z = -48, (-22,-12), (22,-8) |
| `veg-grass-patch-01` | 6 | (-17,16), (17,30), (-26,34), (22,-20), (-20,-26), (0,-42) |
| `fur-bench-01` | 3 | (10,22), (-9,28), (26,40) |
| `prop-training-dummy-01` | 2 | (5, 0, 30) y (-5, 0, 31), mirando a la plaza; no se fusionan (se animan al recibir golpes) |
| `chr-player-01` | 1 | Spawn en (0, 0.1, 26), mirando a la iglesia |

## Personajes y vehículos (`_spawn_npcs`, `_spawn_vehicles`)

- 5 ranas oficinistas (variantes `FROG_VARIANTS` = 0, 6, 2, 9, 4) caminando por los costados de la plaza.
- 4 ratas (`RAT_VARIANTS` = 0, 6, 3, 9) en sus guaridas (`RAT_HOMES`).
- Sedán (8.5, 15) y taxi compacto (-9, 19) en la plaza.
- Borde este (x = 62, mirando a la plaza): taxi mediano, taxi antiguo y las 4 patrullas de Carabineros.
- Borde oeste (x = -63): buses Red 506, 516 eléctrico y 508 articulado, en fila.
- **Franja libre**: z = 58 de x = -60 a +60 (recta de las pruebas de conducción) y el eje fachada ↔ entrada de la plaza.

## Reglas de layout

- Corredor caminable de ≥ 4 m alrededor de la iglesia (las torres llegan a x = ±12.5; los árboles más cercanos están en x = ±20).
- La escalinata tiene una rampa de colisión invisible: el jugador sube sin saltar.
- Los elementos repetidos (árboles) rotan según su posición para no verse clonados.

## Pendiente / ideas

- Calles que salgan de la plaza; edificios reconocibles de Santiago (Catedral, Correo Central, Municipalidad).
- NPCs caminando (pueden reutilizar `rig-humanoid-01`, las animaciones y variantes de color de `chr-player-01`).
