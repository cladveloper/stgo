# Rendimiento

Objetivo: **MacBook Air M1** (sin ventilador), renderer **Mobile**, 60 FPS con margen amplio.

## Reglas

- Sin GI en tiempo real (SDFGI/VoxelGI), sin SSAO/SSIL/SSR ni niebla volumétrica. El contacto con el suelo se simula en el shader (`contact_ao_*`).
- Sombras direccionales: 2 splits, 90 m, atlas de 2048 en Mobile.
- Cielo barato por píxel: sin bucles ni ruido iterado. Las nubes son geometría (1 draw call).
- Elementos lejanos o decorativos sin `cast_shadow`.
- Todo cambio visual global se mide con el modo captura antes y después.

## Presupuestos por asset (triángulos)

| Tipo | Presupuesto | Actual |
|---|---|---|
| Edificio singular | < 8 000 | iglesia 2 412 |
| Casa / edificio común | < 1 500 | casa 188, galería 684 |
| Árbol / palmera | < 400 | árbol 138, palmera 304 |
| Mobiliario / prop | < 300 | banca 12 |
| Personaje | ≤ 6 500 y ≤ 3 superficies | 2 200–3 500 tris, 1 superficie (2 en ratas: ojos emisivos) |
| Auto / bus | ≤ 7 000 / ≤ 10 000; ≤ 40 superficies | 3 200–4 200 / 3 600–5 400 tris; 10–13 draw calls |

Valores exactos: galería o `stats.json` de cada asset.

Presupuestos vigentes y su verificación automática: [ASSET_QUALITY_STANDARDS.md](ASSET_QUALITY_STANDARDS.md).

### Pipeline de arte (2026-12-21)

Con el kit de personajes y 11 vehículos en el mundo (modo captura, 1280×720, M1): plaza ~400 fps, personaje ~440 fps, lateral ~400 fps; promedio 415–427 fps en dos corridas (antes del cambio: ~405). Draw calls por toma: 190 / 238 / 354 (antes 114 en la plaza): cada vehículo suma 10–13. Sin regresión de FPS medible; los draw calls de vehículos son el siguiente punto a optimizar si el mundo crece (unir ruedas y luces cuando el vehículo está estacionado).

## Draw calls y fusión de mallas

`LP.bake()` fusiona cada asset por material al instanciarlo (`SurfaceTool.append_from`). Se aplica en `main.gd::_place`; `--no-bake` lo desactiva para comparar.

| | Sin fusión | Con fusión |
|---|---|---|
| Draw calls (toma de la plaza) | 620 | 65 |
| CPU de render por cuadro | 0.36 ms | 0.25 ms |
| FPS | igual (dentro del ruido) | igual |
| Construcción del mundo | ~6 ms | ~320 ms |

Hoy no da FPS, porque **el cuello de botella es la GPU**. Se mantiene porque cada asset nuevo suma 2 a 8 draw calls en vez de 15 a 110, así que escala cuando el mundo crezca. El costo de carga mide la construcción del mundo: incluye generar las mallas primitivas, que sin fusión se generan después, al dibujarlas por primera vez. El costo extra real hasta el primer cuadro es menor, pero **no está medido**.

## Dónde se va el tiempo de GPU

Medido con `--capture` y `--perf-off=<efecto>` (toma de la plaza, 1280×720, M1):

| Efecto | GPU | Decisión |
|---|---|---|
| Base (antes) | 2.88 ms | — |
| Sin sombras | −0.87 ms | Se mantienen: son parte esencial del look |
| Sin glow | −0.78 ms | **Desactivado**: no cambiaba la imagen |
| Filtro de sombras muy bajo | −0.05 ms | Sin cambio (no vale la pena) |
| Sin MSAA / niebla / ajustes de color | < 0.1 ms c/u | Sin cambio |

### Combate y movimiento contextual (2026-12-20)

Mismas condiciones de equipo, modo captura:

| | Plaza | Personaje | Lateral | Promedio | Draw calls (plaza) |
|---|---|---|---|---|---|
| Antes del combate | 418.7 | 398.9 | 397.9 | 405.2 | 65 |
| Después (corrida 1) | 425.1 | 386.0 | 402.8 | 404.6 | 114 |
| Después (corrida 2) | — | — | — | 373.8 | — |

La diferencia entre corridas es mayor que la diferencia antes/después: no hay regresión medible.

Lo que se agrega, todo liviano:
- 2 muñecos sin fusionar (se animan), el HUD (un `Control` dibujado a mano) y 1 `CPUParticles3D`.
- Una consulta de esfera física solo durante los cuadros activos de un golpe.
- El `AnimationTree` con 23 clips: CPU de render ~0.2 ms.

Diagnóstico reproducible: `$GODOT --path . -- --capture=x --perf-off=shadows,softshadow,msaa,glow,fog,ssao,adjust`. El reporte de captura incluye el CPU y la GPU de render y los draw calls por toma.

## Mediciones (modo captura, 1280×720, sin vsync, M1)

| Fecha | Configuración | Plaza | Personaje | Lateral | Promedio |
|---|---|---|---|---|---|
| 2026-12-20 | Original (Forward+, iluminación legacy) | 217.0 | 221.7 | 218.1 | 218.9 |
| 2026-12-20 | Mobile + cinematic | 380.0 | 366.4 | 347.0 | 364.4 |
| 2026-12-20 | + cielo y nubes nuevas | 367.1 | 363.4 | 335.0 | 355.2 |
| 2026-12-20 | Baseline legacy (Forward+), repetida tras muchas corridas | 177.6 | — | — | 175.1 |
| 2026-12-20 | Actual (refactor de assets + jugador v2), en el mismo estado del equipo | 262.1 | — | — | 251.4 |
| 2026-12-20 | Mismo estado; fusión de mallas, glow activo | 237.8 | 238.5 | 240.0 | 238.8 |
| 2026-12-20 | Mismo estado; fusión de mallas, **sin glow** | 323.3 | 319.0 | 313.5 | 318.6 |

⚠️ **Medición pendiente**: las dos últimas filas se tomaron después de decenas de corridas seguidas. La baseline sin cambios de código también bajó un 20 %, lo que apunta a throttling térmico. La proporción actual/baseline bajó de 1.66× a 1.43×, así que no se puede descartar una regresión de hasta ~14 % por los cambios de la fase 3 a la 6. **Repetir con el equipo frío**:

```sh
$GODOT --path . --rendering-method forward_plus -- --lighting=legacy --capture=perf-base
$GODOT --path . -- --capture=perf-now
```

Actualización: con la medición por GPU, la caída se explica por el equipo y no por el código (CPU de render ~0.25 ms, GPU ~2.9 ms sin cambios atribuibles a las fases 3–6).

Indicio en contra de una regresión: el jugador v2 usa 1 malla con 10 superficies en vez de 33 mallas, y la toma de primer plano del personaje no es más lenta que las demás.
