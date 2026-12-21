# Catálogo de assets

Generado con `python3 tools/asset_pipeline/assetctl.py catalog`. **No editar a mano.**
Galería con imágenes: `tools/asset-studio/serve.sh`. Hojas de contacto: `docs/art/`.

## animations

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `anim-humanoid-locomotion-01` | Locomoción y combate humanoide | review | 0.2.0 | 1116 | 2 | 0.65 × 1.87 × 0.34 | — | rig-humanoid-01 | scripts/character/animation_set.gd, scripts/player.gd, tools/godot/asset_qa.gd |
| `anim-kaykit-gestures-01` | Gestos retargeteados de KayKit | review | 0.1.0 | 1116 | 2 | 0.65 × 1.87 × 0.34 | — | rig-humanoid-01 | scripts/character/animation_set.gd, tools/godot/retarget_kaykit.gd |

## architecture-details

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `arch-arched-opening-01` | Vano con arco de medio punto | approved | 1.0.0 | 52 | 2 | 1.4 × 3.6 × 0.25 | pasa | mat-lowpoly-faceted-01 | — |
| `arch-bell-tower-01` | Torre campanario colonial | approved | 1.0.0 | 552 | 23 | 5.2 × 26.84 × 5.7 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01, arch-cross-01 | — |
| `arch-cross-01` | Cruz de remate | approved | 1.0.0 | 24 | 2 | 0.8 × 1.6 × 0.14 | pasa | mat-lowpoly-faceted-01 | — |

## buildings

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `bld-arcade-gallery-01` | Edificio con galería de arcos | approved | 1.0.0 | 684 | 34 | 29 × 8.6 × 11 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01 | scripts/main.gd |
| `bld-colonial-church-01` | Iglesia colonial de plaza | approved | 1.0.0 | 2412 | 111 | 26 × 26.84 × 34.2 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01, arch-cross-01, arch-bell-tower-01 | scripts/main.gd |
| `bld-colonial-house-01` | Casa colonial paramétrica | approved | 1.0.0 | 188 | 16 | 11 × 8.9 × 15 | pasa | mat-lowpoly-faceted-01 | scripts/main.gd |
| `bld-entel-tower-01` | Torre Entel | review | 0.1.0 | 2356 | 94 | 21.2 × 127.8 × 21.2 | pasa | mat-lowpoly-faceted-01 | scripts/main.gd |
| `bld-universidad-de-chile-01` | Casa Central Universidad de Chile | review | 0.1.0 | 7272 | 422 | 76.55 × 26.6 × 66.93 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01 | scripts/main.gd |

## characters

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `chr-bernardo-01` | Bernardo | review | 1.1.0 | 3850 | 2 | 0.57 × 1.86 × 0.54 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/player.gd |
| `chr-eloisa-01` | Eloísa | review | 1.1.0 | 3746 | 2 | 0.53 × 1.62 × 0.48 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/player.gd |
| `chr-frog-office-01` | Ranas oficinistas | review | 1.0.0 | 2416 | 2 | 0.62 × 1.61 × 0.5 | pasa (10 variantes) | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/main.gd |
| `chr-gabriel-01` | Gabriel | review | 0.2.0 | 3146 | 2 | 0.55 × 1.71 × 0.5 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | — |
| `chr-michelle-01` | Michelle | review | 0.2.0 | 3406 | 2 | 0.5 × 1.55 × 0.46 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | — |
| `chr-player-01` | Roberto | review | 3.0.0 | 3416 | 2 | 0.91 × 2.06 × 0.83 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | — |
| `chr-rat-zombie-01` | Ratas | review | 1.0.0 | 2620 | 3 | 0.57 × 1.74 × 1.25 | pasa (10 variantes) | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/main.gd |
| `chr-salvador-01` | Salvador | review | 0.2.0 | 3918 | 2 | 0.54 × 1.71 × 0.48 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | — |
| `chr-sebastian-01` | Sebastián | review | 0.2.0 | 2962 | 2 | 0.54 × 1.66 × 0.49 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | — |
| `rig-humanoid-01` | Rig humanoide low poly | review | 0.2.0 | 1116 | 2 | 0.65 × 1.87 × 0.34 | — | mat-lowpoly-faceted-01 | scripts/character/body_parts.gd, scripts/kit/character_kit.gd, tools/godot/asset_qa.gd, tools/godot/retarget_kaykit.gd |

## materials

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `mat-lowpoly-faceted-01` | Material low poly facetado | approved | 1.0.1 | 116 | 3 | 3.95 × 1.2 × 1.5 | — | — | — |

## props

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `prop-training-dummy-01` | Muñeco de entrenamiento | review | 0.1.0 | 342 | 9 | 1.2 × 1.88 × 0.96 | pasa | mat-lowpoly-faceted-01 | scripts/main.gd |

## street-furniture

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `fur-bench-01` | Banca de ladrillo | approved | 1.0.0 | 12 | 1 | 2.4 × 0.5 × 0.8 | pasa | mat-lowpoly-faceted-01 | scripts/main.gd |

## vegetation

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `veg-grass-patch-01` | Jardinera de pasto | approved | 1.0.0 | 12 | 1 | 9 × 0.12 × 6 | pasa | mat-lowpoly-faceted-01 | scripts/main.gd |
| `veg-palm-01` | Palmera chilena | approved | 1.0.0 | 304 | 22 | 7.82 × 11.47 × 7.96 | pasa | mat-lowpoly-faceted-01 | scripts/main.gd |
| `veg-tree-round-01` | Árbol de copa redonda | approved | 1.0.0 | 138 | 3 | 4.15 × 6.8 × 3.98 | pasa | mat-lowpoly-faceted-01 | scripts/main.gd |

## vehicles

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `veh-bus-red-01` | Bus Red | review | 0.1.0 | 3560 | 7 | 3.09 × 3.33 × 12.27 | pasa | — | — |
| `veh-bus-red-articulated-01` | Bus Red articulado | review | 0.1.0 | 5560 | 10 | 3.09 × 3.33 × 18.37 | pasa | — | — |
| `veh-bus-red-electric-01` | Bus Red eléctrico | review | 0.1.0 | 3624 | 7 | 3.09 × 3.45 × 12.27 | pasa | — | — |
| `veh-carabineros-camaro-01` | Carabineros: Camaro | review | 0.1.0 | 4164 | 11 | 2.22 × 1.63 × 5.02 | pasa | — | — |
| `veh-carabineros-pickup-01` | Carabineros: camioneta | review | 0.1.0 | 4520 | 11 | 2.16 × 1.98 × 5.52 | pasa | — | — |
| `veh-carabineros-sedan-01` | Carabineros: sedán | review | 0.1.0 | 4356 | 11 | 2 × 1.77 × 4.56 | pasa | — | — |
| `veh-carabineros-suv-01` | Carabineros: SUV | review | 0.1.0 | 4420 | 11 | 2.34 × 2.07 × 5.36 | pasa | — | — |
| `veh-sedan-01` | Sedán urbano | review | 1.0.0 | 3916 | 8 | 2 × 1.63 × 4.44 | pasa | — | — |
| `veh-taxi-compact-01` | Taxi compacto | review | 0.1.0 | 3964 | 8 | 2 × 1.82 × 4.44 | pasa | — | — |
| `veh-taxi-midsize-01` | Taxi mediano | review | 0.1.0 | 3772 | 8 | 2.08 × 1.81 × 4.69 | pasa | — | — |
| `veh-taxi-old-01` | Taxi antiguo | review | 0.1.0 | 3964 | 8 | 1.95 × 1.79 × 4.4 | pasa | — | — |
