# Iluminación

La iluminación vive en tres scripts reutilizables:

| Archivo | Rol |
|---|---|
| `scripts/lighting/lighting_profile.gd` | Recurso con todos los parámetros (sol, sombras, cielo, ambiente, tonemap, glow, niebla, oclusión). |
| `scripts/lighting/lighting_presets.gd` | Presets: `cinematic` (día "Santiago azul sin quemar", por defecto; lo usan el juego y el exportador), `cinematic_anterior` (día previo, quemado, para volver), `golden_hour`, `atardecer_rosado` y `legacy` (iluminación original). |
| `scripts/lighting/lighting_rig.gd` | Nodo que crea sol + WorldEnvironment + cielo y aplica un perfil con `apply(perfil)`. |

Cambiar de preset sin tocar código: `Godot --path . -- --lighting=golden_hour` (o `atardecer_rosado`, `cinematic_anterior`, `legacy`).

## Criterio: Santiago es azul, pero sin blanco quemado

Decisión del usuario (2026-12-21): la luz de Santiago es **bien azul** y eso es identidad, no un defecto. El cielo azul profundo, la luz dura de valle y las sombras claramente azules se conservan. Lo que no se acepta es lo que destruye los materiales:

- Una fachada crema al sol debe leerse crema (albedo `#e8e0cf` → en pantalla ≈ `#d4ccc3`), nunca casi blanca.
- Una vereda o explanada gris piedra (`#b4afa7`) debe verse gris piedra (≈ `#cec6c2`), no blanca.
- La saturación global va casi neutra (1.05): con 1.15–1.18 la ropa y la pintura se ven chillonas. El azul lo aportan el cielo y el ambiente, no la saturación.

Medición con `tools/qa/audit_world.sh --lighting-list=defecto,cinematic_anterior` y el lado a lado `screenshots/luz_antes_despues.png`:

| Superficie | `cinematic_anterior` | `cinematic` |
|---|---|---|
| Fachada crema al sol (La Moneda sur) | `#e0dcd8` | `#d4ccc3` |
| Fachada en sombra (La Moneda norte) | `#b4bfce` | `#a4adb9` (sigue azul, B−R ≈ +21) |
| Explanada gris al sol | `#dfdddd` | `#cec6c2` |
| Fachada al sol (calle Teatinos) | `#dddad7` | `#d1c9c1` |

Momentos seleccionables (`screenshots/luz_perfiles_stgo.png`): `golden_hour` (sol de tarde a 12° desde el OSO, dorado `#ffa955`, sombras largas azuladas, cordillera durazno) y `atardecer_rosado` (arrebol: sol a 4°, horizonte rosado, cenit azul violáceo, cordillera rosada, ambiente violáceo).

Pendiente, anotado en `continue.md`: el "abanico" del cenit del shader del cielo (facetado en azimut/elevación; se propone proyección estereográfica) y los uniforms del cielo que el perfil no expone (`mid_color`, `golden_color`, `golden_strength`, `sun_glow`), necesarios para un arrebol más amplio.

## Renderer

`project.godot` usa el renderer **Mobile**, que en M1 corre más rápido que Forward+. Implicancias:

- No hay SSAO, SSIL, SDFGI ni niebla volumétrica. Ninguno se usa.
- El contacto con el suelo se simula en el shader (`contact_ao_*`, ver abajo).
- El atlas de sombras direccionales usa 2048 px en Mobile (`directional_shadow/size.mobile`).

## Parámetros del preset `cinematic`

### Sol (DirectionalLight3D)
| Parámetro | Valor | Por qué |
|---|---|---|
| `sun_color` | `#ffe2b4` | Sol cálido: devuelve la calidez a las fachadas crema frente al ambiente azul. |
| `sun_energy` | 1.38 | Luz dura de valle sin quemar (1.48 quemaba suelos y techos). |
| `sun_elevation_deg` | 40° | Día claro; con 42° y 1.48 lo horizontal recibía 1.8 veces la luz del preset anterior a 27°. |
| `sun_azimuth_deg` | 65° | Luz de costado; las sombras cruzan las plazas en diagonal. |

### Sombras
| Parámetro | Valor | Por qué |
|---|---|---|
| `shadow_mode` | 2 splits | La mitad de pasadas de sombra que 4 splits; con 90 m alcanza. |
| `shadow_max_distance` | 90 m | Cubre la plaza; más lejos la niebla tapa. |
| `shadow_blur` | 1.5 | Bordes suaves sin costo extra (solo agranda el kernel del filtro). |
| `shadow_filter_quality` | 2 (Soft Low) | Filtrado moderado; subir a 3 si sobra rendimiento. |
| `shadow_bias` / `shadow_normal_bias` | 0.03 / 1.0 | Valores por defecto; sin acné en las caras planas. |

### Cielo (`shaders/sky.gdshader`)
Degradado en tres tramos (horizonte → medio → cenit), evaluado por triángulo para mantener el facetado. Encima van una franja dorada hacia el sol, el halo y el disco solar. No usa bucles ni ruido, así que es barato por píxel.

| Parámetro | Valor | Por qué |
|---|---|---|
| `sky_zenith_color` (perfil) | (0.06, 0.34, 0.78) | Azul profundo santiaguino (intencional). |
| `mid_color` (shader) | (0.45, 0.70, 0.90) | Celeste intermedio. |
| `sky_horizon_color` (perfil) | (0.46, 0.74, 0.95) | Celeste claro en el horizonte. |
| `golden_color` / `golden_strength` | (1.0, 0.80, 0.52) / 0.55 | Tinte dorado en el horizonte, más fuerte del lado del sol. |
| `sun_glow` | 0.35 | Halo alrededor del sol (usa `LIGHT0_DIRECTION`, sigue al DirectionalLight). |
| `sky_facets` / `sky_jitter` | 9 / 0.025 | Triángulos grandes con variación muy sutil. |

### Nubes (`scripts/sky/cloud_layer.gd`)
Dieciséis cúmulos low poly en un anillo a ~680 m, entre 175 y 265 m de altura. Cada nube tiene una base de esferas aplanadas, bultos más grandes encima y, en las grandes, una corona. Todas las esferas (7×4 segmentos) se fusionan en **una sola malla**: 1 draw call, sin proyectar sombras. Usan el shader low poly, así que las ilumina el mismo sol: lado iluminado blanco cálido, lado en sombra azul lavanda. La niebla les da profundidad. El anillo gira a 0.004 rad/s.

| Parámetro | Valor |
|---|---|
| `cloud_count` | 16 |
| `ring_radius` | 680 m |
| `drift_speed` | 0.0025 rad/s |
| Color | `sky_cloud_color` del perfil: (1.0, 0.99, 0.97) |

### Ambiente
| Parámetro | Valor | Por qué |
|---|---|---|
| `ambient_source` | Sky | La luz indirecta toma el color del cielo. |
| `ambient_color` | `#5c88d8` | Azul que se mezcla con el cielo: sombras azules (intencional). |
| `ambient_sky_contribution` | 0.65 | 65 % cielo, 35 % azul fijo. |
| `ambient_energy` | 0.5 | Sombras azules legibles; con 0.68 lavaban las fachadas en sombra. |

### Tonemap y color
| Parámetro | Valor | Por qué |
|---|---|---|
| `tonemap_mode` | ACES | Contraste y saturación más fílmicos. |
| `tonemap_exposure` | 0.95 | Con 1.06 las caras al sol llegaban casi a blanco. |
| `tonemap_white` | 6.0 | Las luces altas no se queman. |
| `saturation` / `contrast` | 1.05 / 1.05 | Casi neutros: 1.15 / 1.12 volvían chillona la ropa y empujaban las luces a blanco. |

### Glow
**Desactivado** (`glow_enabled = false`). Con estos valores no se notaba: diferencia media de 0.06/255 en la captura de la plaza. En cambio costaba ~0.75 ms de GPU por cuadro, un 25 % del total (medido con `--perf-off=glow`). Los valores quedan en el preset por si se reactiva para un look más brillante.

| Parámetro | Valor | Por qué |
|---|---|---|
| `glow_intensity` / `glow_strength` | 0.15 / 0.9 | Muy sutil. |
| `glow_hdr_threshold` | 1.3 | Solo brillan las caras más iluminadas por el sol. |
| `glow_bloom` | 0 | Sin velo general que lave la imagen. |
| Blend | Soft light | No aclara las zonas medias. |

### Niebla
| Parámetro | Valor | Por qué |
|---|---|---|
| `fog_density` | 0.00075 | Neblina azul leve que recorta la cordillera sin lavar la ciudad. |
| `fog_color` | `#7fb0eb` | Azul atmosférico. |
| `fog_aerial_perspective` | 0.25 | Mezcla con el color del cielo según la distancia. |
| `fog_sky_affect` | 0 | El cielo no se niebla. |

### Oclusión de contacto (shader)
Variables globales de shader definidas en `project.godot` (`[shader_globals]`) y usadas en `shaders/lowpoly.gdshader`.

| Parámetro | Valor | Por qué |
|---|---|---|
| `contact_ao_strength` | 0.45 | Oscurece hasta 45 % las caras verticales cerca del suelo. |
| `contact_ao_height` | 1.6 m | Altura del degradado. |

Afecta la luz ambiente y un 35 % la luz directa (`AO_LIGHT_AFFECT`). No agrega draw calls ni pasadas de render.

## Captura y medición de FPS

```sh
# Antes: iluminación original con Forward+
Godot --path . --rendering-method forward_plus -- --lighting=legacy --capture=before
# Después: cinematic con Mobile (renderer del proyecto)
Godot --path . -- --capture=after
```

Cada corrida desactiva vsync y recorre 3 tomas fijas (90 frames de calentamiento y 300 medidos por toma). Guarda `screenshots/<tag>_<toma>.png` y `screenshots/<tag>_fps.txt`.
