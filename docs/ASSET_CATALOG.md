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
| `arch-balaustrada-01` | Balaustrada con pedestales y remates | review | 0.1.0 | 96 | 2 | 12 × 2.5 × 0.95 | pasa | mat-lowpoly-faceted-01 | — |
| `arch-bell-tower-01` | Torre campanario colonial | approved | 1.0.0 | 552 | 23 | 5.2 × 26.84 × 5.7 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01, arch-cross-01 | — |
| `arch-cross-01` | Cruz de remate | approved | 1.0.0 | 24 | 2 | 0.8 × 1.6 × 0.14 | pasa | mat-lowpoly-faceted-01 | — |
| `arch-galeria-arcos-01` | Galería de arcos (portal) de piso 1 | review | 0.1.0 | 142 | 5 | 15 × 6 × 5.14 | pasa | mat-lowpoly-faceted-01 | — |
| `arch-mansarda-lucarnas-01` | Mansarda con lucarnas | review | 0.1.0 | 126 | 4 | 16 × 7.36 × 10 | pasa | mat-lowpoly-faceted-01 | — |
| `arch-torreon-cupula-01` | Torreón esquinero con cúpula y linterna | review | 0.1.0 | 464 | 5 | 8.64 × 28.76 × 8.64 | pasa | mat-lowpoly-faceted-01 | — |
| `arch-ventana-clasica-01` | Ventana clásica con marco, balcón o reja | review | 0.1.0 | 46 | 4 | 4 × 9 × 1.02 | pasa | mat-lowpoly-faceted-01 | — |

## buildings

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `bld-arcade-gallery-01` | Edificio con galería de arcos | approved | 1.0.0 | 684 | 34 | 29 × 8.6 × 11 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01 | scripts/legacy/main_plaza_legacy.gd |
| `bld-bancoestado-casa-matriz-01` | Casa Matriz BancoEstado y Teatro Nacional Chileno | review | 0.1.0 | 4591 | 6 | 107.12 × 45.2 × 65.96 | pasa | mat-lowpoly-faceted-01, bld-barrio-civico-01 | scripts/world/civic_district_builder.gd |
| `bld-barrio-civico-01` | Edificio del Barrio Cívico (huella OSM) | review | 0.1.0 | 1118 | 6 | 43.2 × 34.1 × 31.2 | pasa | mat-lowpoly-faceted-01 | scripts/world/civic_district_builder.gd |
| `bld-catedral-santiago-01` | Catedral Metropolitana de Santiago | review | 0.1.0 | 5502 | 66 | 107.48 × 38.92 × 62.64 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01, arch-bell-tower-01, arch-cross-01 | scripts/world/plaza_de_armas_builder.gd |
| `bld-colonial-church-01` | Iglesia colonial de plaza | approved | 1.0.0 | 2412 | 111 | 26 × 26.84 × 34.2 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01, arch-cross-01, arch-bell-tower-01 | scripts/legacy/main_plaza_legacy.gd |
| `bld-colonial-house-01` | Casa colonial paramétrica | approved | 1.0.0 | 188 | 16 | 11 × 8.9 × 15 | pasa | mat-lowpoly-faceted-01 | scripts/legacy/main_plaza_legacy.gd |
| `bld-correo-central-01` | Correo Central de Santiago | review | 0.1.0 | 3749 | 6 | 33.68 × 16.72 × 58.99 | pasa | mat-lowpoly-faceted-01, bld-edificio-patrimonial-01 | scripts/world/plaza_de_armas_builder.gd |
| `bld-edificio-patrimonial-01` | Edificio patrimonial del centro (huella OSM) | review | 0.1.0 | 3906 | 6 | 33.24 × 20 × 23.24 | pasa | mat-lowpoly-faceted-01 | scripts/world/plaza_de_armas_builder.gd |
| `bld-entel-tower-01` | Torre Entel | review | 0.1.0 | 2356 | 94 | 16.54 × 127.8 × 16.54 | pasa | mat-lowpoly-faceted-01 | scripts/legacy/main_plaza_legacy.gd, scripts/world/santiago_world_manager.gd |
| `bld-intendencia-santiago-01` | Intendencia de Santiago (Gobierno Regional) | review | 0.1.0 | 1617 | 6 | 31.12 × 39.78 × 27.92 | pasa | mat-lowpoly-faceted-01, bld-barrio-civico-01 | scripts/world/civic_district_builder.gd |
| `bld-ministerio-hacienda-01` | Ministerio de Hacienda | review | 0.1.0 | 2458 | 6 | 62.13 × 48.8 × 54.9 | pasa | mat-lowpoly-faceted-01, bld-barrio-civico-01 | scripts/world/civic_district_builder.gd |
| `bld-ministerio-obras-publicas-01` | Ministerio de Obras Públicas | review | 0.1.0 | 3595 | 6 | 34.54 × 50.6 × 92.6 | pasa | mat-lowpoly-faceted-01, bld-barrio-civico-01 | scripts/world/civic_district_builder.gd |
| `bld-municipalidad-santiago-01` | Ilustre Municipalidad de Santiago | review | 0.1.0 | 4968 | 6 | 48.12 × 17.6 × 59.04 | pasa | mat-lowpoly-faceted-01, bld-edificio-patrimonial-01 | scripts/world/plaza_de_armas_builder.gd |
| `bld-museo-historico-nacional-01` | Museo Histórico Nacional (Real Audiencia) | review | 0.1.0 | 3425 | 8 | 41.31 × 26.6 × 43.2 | pasa | mat-lowpoly-faceted-01, bld-edificio-patrimonial-01 | scripts/world/plaza_de_armas_builder.gd |
| `bld-palacio-arzobispal-01` | Palacio Arzobispal de Santiago | review | 0.1.0 | 4156 | 6 | 54.22 × 13.6 × 79.68 | pasa | mat-lowpoly-faceted-01, bld-edificio-patrimonial-01 | scripts/world/plaza_de_armas_builder.gd |
| `bld-palacio-la-moneda-01` | Palacio de La Moneda | review | 0.2.0 | 6654 | 15 | 104.52 × 18.4 × 117.88 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01 | scripts/world/santiago_world_manager.gd |
| `bld-portal-bulnes-01` | Portal Bulnes | review | 0.1.0 | 4922 | 6 | 32.08 × 17 × 55.22 | pasa | mat-lowpoly-faceted-01, bld-edificio-patrimonial-01 | scripts/world/plaza_de_armas_builder.gd |
| `bld-portal-fernandez-concha-01` | Portal Fernández Concha | review | 0.1.0 | 7804 | 6 | 117.56 × 19 × 64.64 | pasa | mat-lowpoly-faceted-01, bld-edificio-patrimonial-01 | scripts/world/plaza_de_armas_builder.gd |
| `bld-torre-plaza-armas-01` | Edificio Plaza de Armas (torre) | review | 0.1.0 | 2078 | 4 | 28.49 × 61.8 × 31.58 | pasa | mat-lowpoly-faceted-01 | scripts/world/plaza_de_armas_builder.gd |
| `bld-universidad-de-chile-01` | Casa Central Universidad de Chile | review | 0.1.0 | 7768 | 454 | 88.55 × 26.6 × 60.93 | pasa | mat-lowpoly-faceted-01, arch-arched-opening-01 | scripts/legacy/main_plaza_legacy.gd, scripts/world/santiago_world_manager.gd |

## characters

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `chr-bernardo-01` | Bernardo | review | 1.1.0 | 3850 | 2 | 0.57 × 1.86 × 0.54 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/player.gd |
| `chr-carabinero-01` | Carabineros de Chile | review | 0.1.0 | 3318 | 2 | 0.56 × 1.69 × 0.6 | pasa (12 variantes) | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/npc/carabinero_spawner.gd |
| `chr-carabinero-guard-01` | Carabinero de guardia | review | 0.1.0 | 3566 | 2 | 0.57 × 1.71 × 0.61 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/world/civic_district_builder.gd |
| `chr-eloisa-01` | Eloísa | review | 1.1.0 | 3746 | 2 | 0.53 × 1.62 × 0.48 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/player.gd |
| `chr-frog-office-01` | Ranas oficinistas | review | 1.0.0 | 2416 | 2 | 0.62 × 1.61 × 0.5 | pasa (10 variantes) | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/legacy/main_plaza_legacy.gd, scripts/world/npc_spawner.gd |
| `chr-gabriel-01` | Gabriel | review | 0.2.0 | 3146 | 2 | 0.55 × 1.71 × 0.5 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | — |
| `chr-michelle-01` | Michelle | review | 0.2.0 | 3406 | 2 | 0.5 × 1.55 × 0.46 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | — |
| `chr-player-01` | Roberto | review | 3.0.0 | 3416 | 2 | 0.91 × 2.06 × 0.83 | pasa | rig-humanoid-01, anim-humanoid-locomotion-01 | — |
| `chr-rat-zombie-01` | Ratas | review | 1.0.0 | 2620 | 3 | 0.57 × 1.74 × 1.25 | pasa (10 variantes) | rig-humanoid-01, anim-humanoid-locomotion-01 | scripts/legacy/main_plaza_legacy.gd, scripts/world/npc_spawner.gd |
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
| `prop-hand-objects-01` | Objetos de mano | review | 0.1.0 | 64 | 1 | 0.11 × 0.35 × 0.38 | pasa (12 variantes) | mat-lowpoly-faceted-01 | — |
| `prop-rat-weapons-01` | Armas de las ratas | review | 0.1.0 | 158 | 1 | 0.17 × 0.59 × 0.57 | pasa (6 variantes) | mat-lowpoly-faceted-01 | — |
| `prop-training-dummy-01` | Muñeco de entrenamiento | review | 0.1.0 | 342 | 9 | 1.2 × 1.88 × 0.96 | pasa | mat-lowpoly-faceted-01 | scripts/legacy/main_plaza_legacy.gd |

## street-furniture

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `fur-bench-01` | Banca de ladrillo | approved | 1.0.0 | 12 | 1 | 2.4 × 0.5 × 0.8 | pasa | mat-lowpoly-faceted-01 | scripts/legacy/main_plaza_legacy.gd, scripts/world/street_sign_system.gd |
| `fur-bus-stop-red-01` | Paradero RED | review | 0.1.0 | 168 | 14 | 3.71 × 2.7 × 1.63 | pasa | mat-lowpoly-faceted-01 | — |
| `fur-flagpole-chile-01` | Mástil con bandera chilena | review | 0.1.0 | 244 | 4 | 2.55 × 6.66 × 0.2 | pasa | mat-lowpoly-faceted-01 | — |
| `fur-rubbish-bin-01` | Basurero de vereda | review | 0.1.0 | 12 | 1 | 0.42 × 0.85 × 0.42 | pasa | mat-lowpoly-faceted-01 | — |
| `fur-street-lamp-01` | Luminaria | review | 0.1.0 | 24 | 2 | 0.25 × 5.6 × 1.17 | pasa | mat-lowpoly-faceted-01 | — |
| `fur-street-sign-01` | Letrero de esquina | review | 0.1.0 | 96 | 7 | 2.1 × 3.1 × 2.1 | pasa | mat-lowpoly-faceted-01 | — |
| `fur-traffic-light-01` | Semáforo de Santiago | review | 0.1.0 | 276 | 16 | 3.64 × 5.48 × 0.63 | pasa | mat-lowpoly-faceted-01 | — |

## vegetation

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `veg-flower-bed-01` | Macizo de flores | review | 0.1.0 | 132 | 1 | 1.5 × 0.49 × 0.85 | pasa | — | — |
| `veg-grass-patch-01` | Jardinera de pasto | approved | 1.0.0 | 12 | 1 | 9 × 0.12 × 6 | pasa | mat-lowpoly-faceted-01 | scripts/legacy/main_plaza_legacy.gd |
| `veg-jacaranda-01` | Jacarandá | review | 0.1.0 | 284 | 1 | 4.16 × 6.85 × 4.47 | pasa | — | — |
| `veg-palm-01` | Palmera chilena | approved | 1.0.0 | 304 | 22 | 7.82 × 11.47 × 7.96 | pasa | mat-lowpoly-faceted-01 | scripts/legacy/main_plaza_legacy.gd |
| `veg-palm-02` | Palma chilena de estípite recto | review | 0.1.0 | 384 | 1 | 5.79 × 9.9 × 6.42 | pasa | — | — |
| `veg-plane-tree-01` | Plátano oriental | review | 0.1.0 | 372 | 1 | 5.34 × 9.25 × 5.29 | pasa | — | — |
| `veg-purple-plum-01` | Ciruelo de flor | review | 0.1.0 | 284 | 1 | 2.82 × 5.05 × 3.24 | pasa | — | — |
| `veg-quillay-01` | Quillay | review | 0.1.0 | 284 | 1 | 4.28 × 6.3 × 3.62 | pasa | — | — |
| `veg-shrub-01` | Arbusto ornamental | review | 0.1.0 | 120 | 1 | 1.77 × 1.44 × 1.5 | pasa | — | — |
| `veg-sweetgum-01` | Liquidámbar | review | 0.1.0 | 312 | 1 | 3.41 × 7.9 × 3.33 | pasa | — | — |
| `veg-tree-pit-01` | Alcorque (taza de árbol) | review | 0.1.0 | 12 | 1 | 1.45 × 0.04 × 1.45 | pasa | — | — |
| `veg-tree-round-01` | Árbol de copa redonda | approved | 1.0.0 | 138 | 3 | 4.15 × 6.8 × 3.98 | pasa | mat-lowpoly-faceted-01 | scripts/legacy/main_plaza_legacy.gd |

## vehicles

| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |
|---|---|---|---|---|---|---|---|---|---|
| `veh-audi-r8-01` | Audi R8 | review | 0.1.0 | 3844 | 8 | 2.24 × 1.45 × 4.54 | pasa | — | — |
| `veh-bus-red-01` | Bus Red | review | 0.1.0 | 3560 | 7 | 3.09 × 3.33 × 12.27 | pasa | — | — |
| `veh-bus-red-articulated-01` | Bus Red articulado | review | 0.1.0 | 5560 | 10 | 3.09 × 3.33 × 18.37 | pasa | — | — |
| `veh-bus-red-electric-01` | Bus Red eléctrico | review | 0.1.0 | 3624 | 7 | 3.09 × 3.45 × 12.27 | pasa | — | — |
| `veh-byd-seal-01` | BYD Seal | review | 0.1.0 | 3636 | 8 | 2.17 × 1.5 × 4.86 | pasa | — | — |
| `veh-carabineros-camaro-01` | Carabineros: Camaro | review | 0.1.0 | 4164 | 11 | 2.22 × 1.63 × 5.02 | pasa | — | — |
| `veh-carabineros-pickup-01` | Carabineros: camioneta | review | 0.1.0 | 4520 | 11 | 2.16 × 1.98 × 5.52 | pasa | — | — |
| `veh-carabineros-sedan-01` | Carabineros: sedán | review | 0.1.0 | 4356 | 11 | 2 × 1.77 × 4.56 | pasa | — | — |
| `veh-carabineros-suv-01` | Carabineros: SUV | review | 0.1.0 | 4420 | 11 | 2.34 × 2.07 × 5.36 | pasa | — | — |
| `veh-chevrolet-onix-01` | Chevrolet Onix | review | 0.1.0 | 3724 | 8 | 2.03 × 1.6 × 4.54 | pasa | — | — |
| `veh-ferrari-f8-01` | Ferrari F8 | review | 0.1.0 | 3812 | 8 | 2.28 × 1.43 × 4.72 | pasa | — | — |
| `veh-hyundai-tucson-01` | Hyundai Tucson | review | 0.1.0 | 3724 | 8 | 2.16 × 1.83 × 4.57 | pasa | — | — |
| `veh-lamborghini-huracan-01` | Lamborghini Huracán | review | 0.1.0 | 3812 | 8 | 2.24 × 1.43 × 4.63 | pasa | — | — |
| `veh-mazda-3-01` | Mazda 3 | review | 0.1.0 | 3724 | 8 | 2.1 × 1.55 × 4.74 | pasa | — | — |
| `veh-sedan-01` | Sedán urbano | review | 1.0.0 | 3916 | 8 | 2 × 1.63 × 4.44 | pasa | — | — |
| `veh-taxi-compact-01` | Taxi compacto | review | 0.1.0 | 3964 | 8 | 2 × 1.82 × 4.44 | pasa | — | — |
| `veh-taxi-midsize-01` | Taxi mediano | review | 0.1.0 | 3772 | 8 | 2.08 × 1.81 × 4.69 | pasa | — | — |
| `veh-taxi-old-01` | Taxi antiguo | review | 0.1.0 | 3964 | 8 | 1.95 × 1.79 × 4.4 | pasa | — | — |
| `veh-tesla-model3-01` | Tesla Model 3 | review | 0.1.0 | 3604 | 8 | 2.15 × 1.56 × 4.75 | pasa | — | — |
| `veh-volkswagen-golf-01` | Volkswagen Golf | review | 0.1.0 | 3724 | 8 | 2.09 × 1.55 × 4.29 | pasa | — | — |
