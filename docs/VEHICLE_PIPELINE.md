# Pipeline de vehículos

Cómo crear, variar y modificar vehículos. Estilo: [ART_DIRECTION.md](ART_DIRECTION.md). Sistema de conducción: [systems/VEHICLES.md](systems/VEHICLES.md).

## Piezas del sistema

| Archivo | Qué contiene |
|---|---|
| `scripts/kit/vehicle_kit.gd` (`VK`) | Carrocería, cabina, ruedas, luces, baliza, defensa, pickup, alerón, señalética, buses |
| `scripts/kit/vehicle_catalog.gd` | **Las fichas**: `BASE` (carrocerías: sedanes, SUV, camioneta, cupé, superdeportivo, hatchback, fastback, crossover, bus) + `spec(clave)` (taxi, patrulla, bus, superdeportivos, autos civiles, eléctricos) |
| `scripts/vehicles/vehicle_presets.gd` | Física por modelo; **lee la geometría de la ficha** |
| `asset-library/vehicles/veh-*/source/generator.gd` | `VK.build(Catalog.spec(clave))` + `key()` |

Modelo, colisiones y física salen de la **misma ficha**: ruedas, asiento y cajas de colisión no se pueden desalinear.

## La ficha (medidas reales, en metros)

```gdscript
"sedan_old": {"name": "SedanAntiguo", "width": 1.65, "wheel_radius": 0.29, "wheelbase": 2.43, "track": 1.42,
    "front_overhang": 0.9, "rear_overhang": 1.0,
    "bumper_y": 0.52, "hood_front_y": 0.84, "hood_rear_y": 0.9, "belt_y": 0.94, "deck_y": 0.94, "roof_y": 1.57,
    "ws_base_z": 0.62, "roof_front_z": 0.22, "roof_rear_z": -0.78, "rw_base_z": -1.25, "roof_width": 0.84,
    "boxy": 6.0, "rim": "steel", "seat": [0.35, 0.25, -0.18]}
```

| Grupo | Claves |
|---|---|
| Planta | `width`, `wheelbase`, `track`, `front_overhang`, `rear_overhang` (largo = suma), `clearance` |
| Perfil | `bumper_y`, `hood_front_y`, `hood_rear_y`, `belt_y` (cintura), `deck_y` (maleta), `roof_y` |
| Cabina (z) | `ws_base_z` (base del parabrisas), `roof_front_z`, `roof_rear_z`, `rw_base_z` (base de la luneta), `roof_width` |
| Forma | `boxy` (4 = redondeado, 6 = cuadrado), `doors` (2 o 4) |
| Ruedas | `wheel_radius`, `tire_width`, `rim` (`hubcap`, `steel`, `alloy`, `bus`), `rim_color`, `extra_axles` |
| Pintura | `paint {body, roof, zones [[z0, z1, color]], stripe, trim, mirror, blade, wing}` (`blade`: panel lateral de contraste con `side_intakes`; `wing`: color del alerón GT) |
| Equipamiento | `features`: `taxi_sign`, `lightbar`, `bullbar`, `bed`, `rollbar`, `spoiler`, `hood_scoop`, `flares`, `steps`, `third_window`; deportivos: `splitter` (labio delantero), `diffuser` (difusor con aletas; los escapes salen de él), `side_intakes` (tomas laterales tras las puertas), `gt_wing` (alerón alto sobre dos soportes); eléctricos: `ev_grille` (frente liso, sin parrilla, neblineros ni escape), `rear_lightbar` (barra trasera continua, dentro de `BrakeLights`: sigue siendo un draw call) |
| Frente y escape | `grille`: `bars` (parrilla con barras, por defecto) o `intake` (toma ancha oscura); `exhausts`: x relativo al semiancho de cada tubo (por defecto `[-0.55]`) |
| Interior | `seat [x, alto del cojín, z]` (x > 0: conductor a la izquierda) |
| Señalética | `plate`, `labels [[texto, cara, [x, y, z], alto, color]]`, `shield` |
| Luces | `headlight`, `taillight`: `[x relativo, y, ancho, alto]` |
| Buses | `kind: "bus"`, `sections`, `door_z`, `roof_pods`, `window_pitch`, `route` |
| Suciedad | `dirt` 0–1: mugre pintada en la parte baja (0,15 por defecto; taxi antiguo 0,75; camioneta 0,5; buses 0,35) |

## Contrato con el sistema de conducción

`asset_qa.gd` lo verifica en cada vehículo:

| Elemento | Requisito |
|---|---|
| Origen | Suelo, centro entre ejes; frente +Z; conductor en +X |
| Ruedas | `Wheel_FL`, `Wheel_FR`, `Wheel_RL`, `Wheel_RR` hijos directos de la raíz, en (±track/2, radio, ±wheelbase/2); cada una con hijo `Spin` que contiene la malla, centrada en el eje y redonda en el plano YZ |
| Ejes extra | `WheelExtra_<n><L/R>` (solo giran; sin física) |
| Luces | `Headlights` y `BrakeLights`: hijos `MeshInstance3D` con **un** `StandardMaterial3D` emisivo compartido en `material_override` |
| Baliza | `Lightbar` con hijos `Blue_L` / `Blue_R` (destellan con conductor) |
| Colisiones | Ninguna en el modelo; `vehicle.gd` las crea con `VK.collision_boxes(ficha)` |
| Altura | ≥ 1,45 m entre los pies del conductor (0,14 m bajo el cojín) y el techo |
| Patentes | `PlateFront` y `PlateRear` (`Label3D`) |
| Articulado | Nodo `Trailer` con origen en la rótula (`VK.joint_z`), que contiene `TrailerBody`, sus ruedas `WheelExtra_*`, sus rótulos y `BrakeLights`. `VK.collision_boxes` devuelve una caja aparte para el remolque (tercer elemento = z de la rótula) |
| Cámara | `cam_min_distance`, `cam_max_distance`, `cam_height`, `cam_target_z`, `cam_pitch` en la configuración; `from_catalog()` los calcula para vehículos de más de 6 m |

## Recetas

### Crear un vehículo nuevo
1. Buscar medidas reales del modelo (largo, ancho, alto, distancia entre ejes, trocha, radio de rueda).
2. Si es una carrocería nueva: ficha en `BASE`. Si es una versión de una existente (otro taxi, otra patrulla): una clave en `spec()` que la combine con `_taxi`, `_police` o `_bus`.
3. Agregar la clave a `keys()`.
4. `assetctl.py new vehicles veh-<tipo>-01 --name "…"`; generador como los existentes (con `key()`).
5. Preset de física en `vehicle_presets.gd` (`from_catalog(clave, nombre, masa)` + ajustes).
6. Render: `tools/qa/studio.sh /tmp/v.png --asset=<id> --cam=34 --bg=light`, y `--cam=34b`, `--cam=side`. **Mirar.**
7. `assetctl.py export <id>` → `qa <id>` → `validate` → `baseline <id>`.
8. Para verlo en el mundo: `spawn_vehicle(VehiclePresets.<x>(), posición, giro, nombre)` en `scripts/main.gd::_spawn_vehicles`. La franja z = 58 debe quedar libre (recta de las pruebas).

### Crear una variación (color, equipamiento, rótulos)
Nueva clave en `spec()` sobre la misma carrocería: `KC.merge(BASE.x, {"paint": …, "plate": …})` y sumar `features`. No se crea carrocería nueva.

### Cambiar proporciones de todos los vehículos
Editar `BASE` (o `DEFAULTS` en `vehicle_kit.gd` para un cambio global). Los presets leen de ahí, así la física sigue alineada. Después: `export` de todos, `qa`, y las pruebas de conducción (`--capture=x`).

### Agregar un equipamiento (p. ej. portaequipaje)
Una rama `if "roof_rack" in feats:` en `_car_details` de `vehicle_kit.gd`, documentada en la tabla de arriba.

## Animación de vehículos

No hay clips: todo es procedural en `scripts/vehicles/vehicle_effects.gd` a partir del estado físico. Ruedas (`Spin` gira en X; `Wheel_*` gira en Y con la dirección y sube/baja con la suspensión), luces de freno (energía emisiva), baliza (destello alterno), humo de neumáticos. Para animar algo nuevo (puertas, limpiaparabrisas): un nodo con nombre fijo en el kit + su lógica en `vehicle_effects.gd` + un chequeo en `asset_qa.gd`.

Además: el **remolque del articulado** gira en su rótula como un acoplado (modelo cinemático en `_update_trailer`: lo arrastra la velocidad lateral de la rótula; tope ±43°) y su caja de colisión gira con él.

Detalle de serie de todos los autos (en `_car_details`): parrilla con barras y emblema, toma inferior, neblineros, marco de focos, limpiaparabrisas, moldura de cintura, labio de pasos de rueda, línea de maleta y escape.

## Pendiente

- **Estilo 2026 experimental, apagado, pendiente de revisión con el usuario.** Clave `modern` de la ficha, por defecto `false`. Prototipo del Tesla Model 3: [screenshots/vehiculo_2026_antes_despues.png](../screenshots/vehiculo_2026_antes_despues.png).
  - Qué hace: carrocería suave con barniz, cabina en cápsula negra, llantas de perfil bajo y LED finos. Incluye además `front_lightbar` y `smooth` en `MK.facet`, también apagados por defecto.
  - Reparos ya anotados: la cabina se lee como un bloque negro, sin división entre parabrisas, ventanas y pilares, y el capó del Model 3 queda largo y plano.
- `veh-carabineros-pickup-01`: 24 triángulos degenerados. Un borde de zona de pintura cae justo sobre una estación de la carrocería (`rw_base_z - 0.1`), lo que deja un anillo de largo cero. Se corrige al tocar ese vehículo.

- Motos y bicicletas.
- Interiores de bus (asientos, pasamanos): hoy los vidrios son opacos.
