# Auditoría inicial del proyecto

Fecha: 2026-12-20. Estado del repositorio **antes** de construir el pipeline de assets.

## Resumen

- Proyecto Godot **4.3**, renderer **Mobile**, nombre en `project.godot`: `Stgo Low Poly`. El brief lo llama "Santiago Open World"; el nombre técnico no se cambió.
- **Todo el contenido 3D es procedural**: no hay archivos `.glb`, `.blend`, `.obj`, texturas ni imágenes en el proyecto. La geometría se arma con primitivas de Godot (`BoxMesh`, `CylinderMesh`, `SphereMesh`, `PrismMesh`, `PlaneMesh`) en GDScript al iniciar la escena.
- No es un repositorio git. No hay versionado.
- No había documentación salvo `docs/LIGHTING.md`.

## Escenas

| Archivo | Contenido |
|---|---|
| `main.tscn` | Un solo nodo `Main` (Node3D) con `scripts/main.gd`. Todo lo demás se crea por código. |

## Scripts

| Archivo | Líneas | Rol |
|---|---|---|
| `scripts/main.gd` | 359 | Arma el mundo: input, iluminación, suelo, iglesia, casas, arcada, árboles, palmeras, bancas, jugador, HUD, modo captura. |
| `scripts/player.gd` | 219 | `CharacterBody3D`: modelo del personaje (primitivas), cámara en tercera persona con `SpringArm3D`, movimiento, animación procedural. |
| `scripts/lowpoly.gd` | 81 | Helpers estáticos: materiales cacheados y creación de primitivas/colisiones. |
| `scripts/lighting/lighting_profile.gd` | 65 | Recurso con todos los parámetros de iluminación. |
| `scripts/lighting/lighting_presets.gd` | 76 | Presets `cinematic` (por defecto) y `legacy`. |
| `scripts/lighting/lighting_rig.gd` | 77 | Crea sol + WorldEnvironment + cielo y aplica un perfil. |
| `scripts/sky/cloud_layer.gd` | 68 | Anillo de nubes low poly fusionadas en una malla. |
| `scripts/tools/capture.gd` | 59 | Modo captura: tomas fijas, FPS y screenshots (`-- --capture=<tag>`). |

## Shaders (materiales)

| Archivo | Rol |
|---|---|
| `shaders/lowpoly.gdshader` | Material único de todo el mundo: normal plana por derivadas, variación de tono por triángulos en espacio mundo, oclusión de contacto vía uniforms globales. Parámetros: `albedo`, `jitter`, `face_jitter`, `cell_size`. |
| `shaders/sky.gdshader` | Cielo: degradado facetado, franja dorada, halo y disco solar. |

## Assets existentes (todos procedurales, en `scripts/main.gd`)

| Asset | Función actual | Instancias | Reutilizable |
|---|---|---|---|
| Iglesia colonial (fachada, nave, frontón, puertas, escalinata) | `_build_church` | 1 | Sí, pero mezclada con helpers |
| Torre campanario | `_tower` | 2 | Sí |
| Vano con arco | `_arch` | ~40 | Sí (detalle arquitectónico) |
| Cruz | `_cross` | 3 | Sí |
| Casa colonial paramétrica (tamaño, color) | `_house` | 6 | Sí |
| Edificio con arcada | `_arcade` | 1 | Sí |
| Árbol redondo | `_tree` | 14 | Sí |
| Palmera | `_palm` | 2 | Sí |
| Banca | inline en `_build_surroundings` | 3 | Sí |
| Jardinera de pasto | inline en `_build_ground` | 6 | Sí |
| Personaje jugador | `player.gd::_build_model` | 1 | No: mezclado con el controlador |
| Nubes | `cloud_layer.gd` | 1 capa | Sistema de cielo, no asset |

## Personaje y animación

- El modelo son ~40 `MeshInstance3D` sueltos (primitivas) colgando de nodos pivote (`_leg_l`, `_arm_r`, …). **No hay esqueleto**, ni `Skeleton3D`, ni `AnimationPlayer`.
- Las piernas y los brazos son piezas rígidas de un solo segmento: no hay rodillas ni codos.
- La animación es procedural en `_animate()`: seno sobre la rotación de piernas y brazos, rebote y respiración. Hay una pose fija de salto. No hay caída ni aterrizaje diferenciados, y los cambios de pose son instantáneos.
- El controlador (`_physics_process`) está separado de la animación y funciona bien: movimiento relativo a la cámara, correr, saltar, giro suave del modelo hacia la dirección de movimiento.

## Convenciones de nombres actuales

- Archivos GDScript: `snake_case.gd`. Shaders: `snake_case.gdshader`.
- Funciones privadas con `_prefijo`. Constantes `UPPER_SNAKE` (`COL_WALL`, …).
- Scripts referenciados por `preload` en constantes `PascalCase` (`LightingRig`, `PlayerScript`), sin `class_name`: el proyecto se ejecuta sin pasar por el editor, y la caché de clases globales solo la genera el editor.
- Comentarios y textos en español.

## Herramientas externas

- **Godot 4.3**: no está instalado en el sistema. Solo existe una copia descargada en la carpeta temporal de la sesión de Claude Code. ⚠️ Hay que instalarlo de forma permanente.
- **Blender**: instalado (`/opt/homebrew/bin/blender`), sin uso en el proyecto.
- **Python 3.14** y **Node**: disponibles.
- Flujo de generación existente: solo el modo captura de screenshots/FPS. No había exportación de modelos ni previews por asset.

## Documentación faltante (antes de este trabajo)

Faltaba todo salvo `docs/LIGHTING.md`: visión del proyecto, arquitectura, dirección de arte, diseño del mundo, rendimiento, pipeline de assets, convenciones, changelog y reglas para agentes de IA.

## Riesgos detectados

1. **Sin git**: un cambio no se puede revertir. Se recomienda `git init` antes de seguir iterando.
2. **Godot temporal**: el binario puede desaparecer al limpiarse la carpeta temporal.
3. **`main.gd` monolítico**: los assets no se pueden previsualizar ni exportar por separado. Se resuelve en la fase 3 moviendo cada generador a su carpeta de asset.

---

# Auditoría del pipeline de arte (2026-12-21)

Diagnóstico previo a construir los kits de personajes y vehículos. El resultado está en [CHANGELOG.md](CHANGELOG.md) (entrada "Pipeline de arte 3D").

## Lo que había

| Área | Estado encontrado |
|---|---|
| Biblioteca | `asset-library/` con manifiestos, exportación a GLB, previews, validación, versiones y galería. Sólida; se conserva. |
| Personajes | 4 assets vigentes (Bernardo, Eloísa, ranas, ratas) cada uno con su propio generador de 100–340 líneas, técnicas distintas (primitivas apiladas, lofts suaves, lofts facetados) y 3 versiones experimentales de Bernardo (IA, chibi, KayKit). Sin componentes compartidos más allá de `body_parts.gd`. |
| Vehículos | Un solo modelo (`veh-sedan-01`, cajas) usado por sedán y taxi. `vehicle.gd` lo tenía fijo en el código junto con sus cajas de colisión. Taxis, buses y Carabineros pedidos y no hechos. |
| Animación | 28 clips procedurales sobre un rig de 18 huesos; AnimationTree con locomoción + acciones. Funciona; se conserva. |
| Conducción | Física, transmisión, cámara, HUD y audio con 15 pruebas. Funciona; se conserva. |
| Skills | 10 skills cortas; las de personajes, vehículos y animación describían un flujo ya superado (p. ej. "la biblioteca no tiene vehículos"). |
| Pruebas | 62 pruebas de juego por inputs simulados y `assetctl.py validate`. Ninguna prueba del contenido de los assets (rig, pesos, contrato de vehículos, presupuestos) ni de regresión. |
| Documentación | 14 documentos; dirección de arte de 48 líneas centrada en la plaza colonial; sin guías de pipeline ni onboarding. |
| Referencias | Las imágenes del usuario estaban solo en una carpeta temporal de la sesión. |

## Deudas técnicas e inconsistencias

1. Cada personaje se modelaba desde cero: sin escala, proporciones ni calidad comunes entre especies.
2. Skinning 100 % rígido: codos y rodillas se abrían.
3. Presupuestos documentados (personaje < 3 000 triángulos, ≤ 10 superficies) que algunos assets no cumplían y nada verificaba.
4. Modelo y física del vehículo podían desalinearse (medidas duplicadas en el generador, el preset y `vehicle.gd`).
5. Herramientas de render duplicadas (un script en el repositorio y otro temporal).
6. `export_assets.sh` exigía la variable `GODOT` y Godot a veces no termina solo tras renderizar (cuelgues).
7. Sin control de versiones (git): se dejó un respaldo en `~/Development/stgo-respaldos/`.

## Plan ejecutado

1. Investigación de KayKit con mediciones → [research/KAYKIT_STUDY.md](research/KAYKIT_STUDY.md).
2. Biblia visual → [ART_DIRECTION.md](ART_DIRECTION.md).
3. Infraestructura: loft con color por anillo y pesos por anillo; `scripts/kit/` (kits y catálogos); estudio de renders; control de calidad; regresión; 16 skills; documentación.
4. Producción con el pipeline: 2 protagonistas, 10 ranas, 10 ratas, 3 taxis, 4 patrullas, 3 buses, sedán.
5. Validación: QA, validación de biblioteca, regresión, conducción de los 11 vehículos y 62 pruebas de juego.
