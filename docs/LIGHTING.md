# Iluminación

La iluminación vive en tres scripts reutilizables:

| Archivo | Rol |
|---|---|
| `scripts/lighting/lighting_profile.gd` | Recurso con todos los parámetros (sol, sombras, cielo, ambiente, tonemap, glow, niebla, oclusión). |
| `scripts/lighting/lighting_presets.gd` | Presets: `cinematic` (golden hour, por defecto) y `legacy` (iluminación original, para comparar). |
| `scripts/lighting/lighting_rig.gd` | Nodo que crea sol + WorldEnvironment + cielo y aplica un perfil con `apply(perfil)`. |

Cambiar de preset sin tocar código: `Godot --path . -- --lighting=legacy`.

## Renderer

`project.godot` usa el renderer **Mobile**, que en M1 corre más rápido que Forward+. Implicancias:

- No hay SSAO, SSIL, SDFGI ni niebla volumétrica. Ninguno se usa.
- El contacto con el suelo se simula en el shader (`contact_ao_*`, ver abajo).
- El atlas de sombras direccionales usa 2048 px en Mobile (`directional_shadow/size.mobile`).

## Parámetros del preset `cinematic`

### Sol (DirectionalLight3D)
| Parámetro | Valor | Por qué |
|---|---|---|
| `sun_color` | `#ffcf8f` | Luz cálida de tarde. |
| `sun_energy` | 1.2 | Luz directa fuerte frente a un ambiente más bajo, para que las caras se distingan. |
| `sun_elevation_deg` | 27° | Sol bajo, sombras largas sobre la plaza. |
| `sun_azimuth_deg` | 62° | Luz rasante de costado sobre la fachada; las sombras cruzan la plaza en diagonal. |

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
| `sky_zenith_color` (perfil) | (0.17, 0.45, 0.85) | Azul profundo pero suave arriba (más cian que violeta: ACES vira el azul hacia lavanda). |
| `mid_color` (shader) | (0.45, 0.70, 0.90) | Celeste intermedio. |
| `sky_horizon_color` (perfil) | (0.72, 0.88, 0.92) | Cian pálido en el horizonte. |
| `golden_color` / `golden_strength` | (1.0, 0.80, 0.52) / 0.55 | Tinte dorado en el horizonte, más fuerte del lado del sol. |
| `sun_glow` | 0.35 | Halo alrededor del sol (usa `LIGHT0_DIRECTION`, sigue al DirectionalLight). |
| `sky_facets` / `sky_jitter` | 9 / 0.025 | Triángulos grandes con variación muy sutil. |

### Nubes (`scripts/sky/cloud_layer.gd`)
Siete cúmulos low poly en un anillo a ~190 m, entre 45 y 85 m de altura. Cada nube tiene una base de esferas aplanadas, bultos más grandes encima y, en las grandes, una corona. Todas las esferas (7×4 segmentos) se fusionan en **una sola malla**: 1 draw call, sin proyectar sombras. Usan el shader low poly, así que las ilumina el mismo sol: lado iluminado blanco cálido, lado en sombra azul lavanda. La niebla les da profundidad. El anillo gira a 0.004 rad/s.

| Parámetro | Valor |
|---|---|
| `cloud_count` | 7 |
| `ring_radius` | 190 m |
| `drift_speed` | 0.004 rad/s |
| Color | `sky_cloud_color` del perfil: (1.0, 0.95, 0.88) |

### Ambiente
| Parámetro | Valor | Por qué |
|---|---|---|
| `ambient_source` | Sky | La luz indirecta toma el color del cielo. |
| `ambient_color` | `#6a8bd0` | Azul que se mezcla con el cielo: sombras azuladas. |
| `ambient_sky_contribution` | 0.3 | 30 % cielo, 70 % azul fijo. |
| `ambient_energy` | 0.55 | Sombras legibles sin quedar negras. |

### Tonemap y color
| Parámetro | Valor | Por qué |
|---|---|---|
| `tonemap_mode` | ACES | Contraste y saturación más fílmicos. |
| `tonemap_exposure` | 1.05 | Compensa que ACES oscurece. |
| `tonemap_white` | 6.0 | Las luces altas no se queman. |
| `saturation` / `contrast` | 1.18 / 1.1 | Colores más ricos. |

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
| `fog_density` | 0.0025 | Profundidad en las casas lejanas. |
| `fog_color` | `#b9c9e0` | Azul pálido atmosférico. |
| `fog_aerial_perspective` | 0.15 | Mezcla con el color del cielo según la distancia. |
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
