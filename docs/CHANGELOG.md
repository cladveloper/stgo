# Changelog

## 2026-12-21: Combate ampliado, ratas con armas, pelo dinámico, objetos en uso, articulado que dobla

**Jugador y combate**
- Golpe fuerte (Q, L o clic central) y combos mixtos de hasta 4 golpes: 9 golpes nuevos (`hook`, `elbow`, `knee`, `backfist`, `roundhouse`, `hammer`, `sweep`, `shoulder_charge`, `dive_kick`), cadenas por contexto y botón, ramas según la mezcla y remates que cierran el combo (`docs/systems/COMBAT_SYSTEM.md`).
- Animaciones: idle con cambio de peso y mirada, caminar y correr con más torso, pie y mano; golpes existentes con carga, paso y recuperación.
- Gestos conectados: media vuelta al invertir la marcha (`turn_180`), mano a la manilla al subir a un vehículo (`interact`), festejo al derrotar a un enemigo (`kk_cheer`).
- Bernardo sin capucha.

**Personajes**
- Huesos dinámicos (`scripts/character/bone_dynamics.gd`, `KC.dyn`): pelo que se mueve con el personaje y choca con el cuerpo. Peinados `quiff` (Bernardo) y `flow` (Eloísa, melena larga).
- Objetos en uso (`scripts/character/prop_carry.gd`): poses de agarre y de uso por objeto. Las ranas sostienen el café, la carpeta o la planilla y los usan cada tanto; miran el reloj. Saludan al jugador (`wave`). 7 ranas en la plaza.
- Pestañeo en las tres especies (`face_blink.gd`, malla `Lids`); cierran los ojos al recibir un golpe.
- Eloísa: chaqueta motoquera con herrajes y medias rotas.

**Ratas** (`docs/systems/ENEMIES.md`)
- Armas con daño, alcance y ritmo propios: cuchillo, bate con clavos, fierro, bastón, botella, piedras que lanzan.
- Tipos: callejera, veloz, bruta (embiste y aguanta), lanzadora (mantiene distancia), saltadora, vieja (su grito enfurece a las demás). Esquivan golpes. Clips `swing`, `stab`, `throw`, `howl`, `pounce`. 6 ratas en la plaza.

**Vehículos**
- Cámara según el tamaño del vehículo (los buses se ven enteros).
- El bus articulado dobla: nodo `Trailer` con rótula, modelo cinemático y colisión que gira con él.
- Más detalle de serie (parrilla, neblineros, molduras, limpiaparabrisas, escape) y suciedad pintada por modelo (`dirt`).
- Luces de cada grupo en una malla (2 draw calls menos por vehículo); los rótulos dejan de dibujarse de lejos.

**Manejo**
- `assetctl.py drive` ahora mide 0→50 km/h, frenado, radio de giro, inclinación, reversa y ángulo del remolque contra rangos por clase; los 11 vehículos pasan (tabla en `docs/systems/VEHICLES.md`). Corregido un bug real que destapó la prueba: un vehículo estacionado se dormía y no aceleraba al subir.

**Animación externa**
- Retargeting hecho y verificado: `tools/godot/retarget_kaykit.gd` convierte clips de KayKit al rig del juego y mide el error (10,2° máximo). Asset `anim-kaykit-gestures-01` con 4 clips. `scripts/character/animation_set.gd` une clips procedurales y externos.

**Herramientas**
- Candado de Godot entre sesiones (`tools/qa/godot_lock.sh`), `tools/qa/capture.sh`, `tools/qa/check_scripts.sh`. El modo captura queda siempre encima (se pegaba si otra ventana lo tapaba).
- Skill nueva `enemy-design`; `animation-retargeting` ya no está marcada como no probada.

**Pruebas**: de 62 a 87 (H1–H11 golpes fuertes, R1–R8 ratas, G1–G5 vida de los personajes, P5b festejo).

## 2026-12-21: Casa Central de la Universidad de Chile

- Nuevo `bld-universidad-de-chile-01` (review), desde `referencias/edificios/universidad-de-chile-1…9.png`: fachada neoclásica de 72 m con tres cuerpos con frontón, balaustrada, cúpula trasera, estatua de Andrés Bello y reja. 7 272 triángulos y 10 superficies. Reutiliza `arch-arched-opening-01`.
- En el mundo: `UniversidadDeChile` en (-102, 0, 0), rotación 90°, `depth` 36, fuera del muro oeste. Captura `udch`: 86/87 PASS (falla G4 pelo, ajena); FPS promedio 371.
- No verificado: colisiones en juego (fuera del área jugable, no se puede llegar caminando).

## 2026-12-21: Torre Entel

- Nuevo `bld-entel-tower-01` (review): Torre Entel a escala real (127 m) desde tres fotos del usuario. 2 356 triángulos, 10 superficies. Pantalla LED emisiva con logo `e)` en `Label3D`.
- Rango de escala de `buildings` en `assetctl.py` y `tools/godot/asset_qa.gd`: 80 → 140 m.
- En el mundo: `TorreEntel` en (-95, 0, -95), rotación 45°, fuera del área jugable (`docs/WORLD_DESIGN.md`). Captura `entel`: 82/86 PASS; las 4 fallas (G1, G3, G4, G5) son pruebas nuevas de trabajo paralelo, no de la torre. FPS promedio 336 (antes 354 en `c2`, con otros cambios de por medio).
- La regresión muestra cambios en `chr-*` y `veh-bus-red-articulated-01` que vienen de trabajo paralelo; su línea base no se tocó.

## 2026-12-21: Look nuevo de Bernardo y Eloísa

- `chr-bernardo-01` 1.1.0: chaqueta deportiva negra cerrada (cuello alto, cierre, dos franjas blancas por manga, sin logos), bermuda de mezclilla negra ancha bajo la rodilla, calcetines blancos, zapatillas negras con puntera blanca, lentes de sol, cadena de billetera, pelo negro. Conserva `quiff`, `scale` y la cara. Referencia de estilo: `referencias/personajes/bernardo-look-2.png`.
- `chr-eloisa-01` 1.1.0: vestido tubo blanco (top strapless + minifalda ajustada), cinturón con argolla plateada y correa colgante con hueso dinámico, bototos negros; pelo `flow` castaño rojizo con flequillo recto, sin mechón azul. Referencia de estilo: `referencias/personajes/eloisa-look-2.png`.
- Kit (opciones nuevas; sus valores por defecto no cambian a nadie): `top.type` `track` (con `stand`, `stripes`, `stripe_color` y cierre en prenda cerrada) y `tube` (`strapless`); `bottom.length` (shorts con tubo propio; `fit` ensancha solo el short) y `bottom.flare`; `shoes.toe`, `shoes.socks` / `sock_height`; `glasses: sun`; extras `wallet_chain` y `ring_belt`.

## 2026-12-21: Roberto y personajes de Santiago

- Eliminados los deprecados `chr-bernardo-chibi-01`, `chr-bernardo-ia-01` y `chr-bernardo-kaykit-01` (carpetas borradas y quitados de la línea base).
- `chr-player-01` 3.0.0 (review): **Roberto**, rehecho como ficha `ROBERTO` del kit desde `referencias/personajes/roberto-*.png` (afro, ojos saltones, narigón, barba de puntos colorina). Sale de `deprecated`; la 2.1.0 queda en `versions/2.1.0/`.
- Nuevos (review): `chr-gabriel-01`, `chr-sebastian-01`, `chr-michelle-01`, `chr-salvador-01`, desde `referencias/personajes/<nombre>-1…3.png`. Solo en la galería (no jugables ni en el mundo).
- Kit (opciones nuevas, sin efecto en las fichas existentes): peinados `afro`, `slick`, `side` y claves `hair.low` / `hair.open`; `beard` (`full`, `mustache`, `stubble`); `iris`; `nose` con tamaño; lentes `thick`; extras `sash` (banda presidencial), `pearls`, `tattoo`. `KC.sweep` acepta `ring_bones` (la banda dobla con el torso).
- Segunda ronda (pedido del usuario):
  - Pelo sin pelones: la cortina de los costados sigue el cráneo fila por fila (antes la piel asomaba en sienes y nuca), se cierra hasta las sienes, lleva patillas y baja más atrás (`low`). Afecta a todos los peinados cortos, Bernardo incluido.
  - Edad: `head.age` (bolsas, surcos, patas de gallo) y `hair.temples` (canas en las patillas).
  - Corbata rehecha: hoja plana que se ensancha, punta y nudo. `top.closed` = terno abotonado.
  - Estaturas: Salvador 1,70 m, Gabriel 1,71 m, Michelle 1,56 m, Sebastián 1,66 m.
  - Salvador: mayor (age 0,85, canas, bigote entrecano, más barriga) y terno cerrado. Sebastián: camisa blanca sin corbata, con cinturón. Michelle: sin banda.
- No verificado: pruebas de juego (`--capture`), porque los personajes nuevos no están en el juego. La regresión muestra cambios en `chr-bernardo-01`, `chr-eloisa-01`, `chr-frog-office-01`, `chr-rat-zombie-01` y `veh-bus-red-articulated-01` que vienen de trabajo paralelo (pelo dinámico, agarre, animaciones), no de este cambio. Su línea base no se tocó.

## 2026-12-21: Pipeline de arte 3D (kits, biblia visual, calidad, skills)

**Sistema**
- `scripts/kit/`: kit de personajes (`character_kit`, `character_heads`, `character_props`), kit de vehículos (`vehicle_kit`), base común (`kit_common`) y catálogos de fichas (`character_catalog`, `vehicle_catalog`). Un asset de personaje o vehículo es una ficha; su generador no tiene geometría.
- `scripts/mesh/loft_mesh.gd`: color propio por anillo, grosor con forro, índice de anillo en UV2. `rig-humanoid-01`: `skinned_mesh` admite pesos mezclados por anillo (`ring_bones`): codos, rodillas y cintura doblan sin abrirse.
- Biblia visual nueva en `docs/ART_DIRECTION.md` (autorizada por el usuario) con hojas de contacto en `docs/art/`. Referencias del usuario guardadas en `referencias/`.
- Estudio técnico de KayKit: `docs/research/KAYKIT_STUDY.md`.

**Producción (todo con el pipeline)**
- Personajes 1.0.0: `chr-bernardo-01`, `chr-eloisa-01`, `chr-frog-office-01` (10 variantes), `chr-rat-zombie-01` (10 variantes). 2 200–3 500 triángulos y 1 draw call (2 en ratas).
- Vehículos: `veh-sedan-01` 1.0.0 rehecho; nuevos `veh-taxi-compact-01`, `veh-taxi-midsize-01`, `veh-taxi-old-01`, `veh-carabineros-suv-01`, `-sedan-01`, `-pickup-01`, `-camaro-01`, `veh-bus-red-01`, `veh-bus-red-electric-01`, `veh-bus-red-articulated-01`. Patentes chilenas, rótulos y recorridos (506–519) como `Label3D`.
- Conducción: `vehicle.gd` construye modelo y colisiones desde la ficha (`config.model_key`); presets `taxi(clave)`, `police(tipo)`, `bus(tipo, recorrido)`; baliza que destella y tercer eje del articulado en `vehicle_effects.gd`. Todos los vehículos están en el mundo (bordes este y oeste de la plaza).
- Animación: clips `interact`, `wave`, `turn_180` (31 en total; aún sin disparador en el juego).
- Deprecados: `chr-bernardo-ia-01`, `chr-bernardo-kaykit-01`, `chr-bernardo-chibi-01` (experimentos). `PLAYABLES` vuelve a Bernardo y Eloísa.

**Calidad**
- `assetctl.py qa` (`tools/godot/asset_qa.gd`): informe `qa.json` por asset: geometría, presupuestos, rig, pesos, clips, suelo, altura sentado, contrato de vehículos. `validate` y `approve` lo exigen.
- `assetctl.py regress` / `baseline`: regresión de medidas contra `tools/qa/baseline.json`.
- `assetctl.py drive`: conduce los 11 vehículos (reposo, aceleración, giro, frenado, reversa).
- `assetctl.py export` (ya no hace falta definir `GODOT`; termina Godot solo) y `catalog` (`docs/ASSET_CATALOG.md`).
- `tools/godot/studio.gd` + `tools/qa/studio.sh` + `tools/qa/contact_sheets.sh`: renders de inspección. Reemplazan a `character_studio.gd` (eliminado).

**Agentes y documentación**
- 16 skills nuevas en `.claude/skills/`. Reemplazan a `character-creator`, `vehicle-creator`, `animation-creator` y `asset-reviewer`.
- Documentos nuevos: `MODELING_GUIDELINES`, `CHARACTER_PIPELINE`, `VEHICLE_PIPELINE`, `ANIMATION_PIPELINE`, `MATERIALS_AND_TEXTURES`, `ASSET_QUALITY_STANDARDS`, `TESTING_GUIDELINES`, `AGENT_WORKFLOW`, `AGENT_ONBOARDING`, `ASSET_CATALOG`, `README` (índice). `AGENTS.md` reescrito.

**No verificado / pendiente**: manejo de buses y patrullas afinado a mano; fuelle del articulado (es rígido); retargeting de clips externos; desgaste y suciedad; expresiones animadas.

## 2026-12-21: Bernardo chibi
- `chr-bernardo-chibi-01` (review): Bernardo low poly de juguete (~2,5 cabezas, pose A), 2 686 triángulos, 1 material, esqueleto de `rig-humanoid-01` con proporciones propias (1,52 m; cabe sentado en el sedán). Jugable con Tab (cuarto personaje) o `-- --character=3`.
- `character_studio.gd`: encuadre manual (`--target_y`, `--dist`).

## 2026-12-21: Bernardo generado con IA y nuevas herramientas de personajes
- `chr-bernardo-ia-01` (review): Bernardo generado con Hunyuan3D-2.1 (Space gratuito) desde el boceto y preparado en Blender. ~12 000 triángulos, textura de 1024 px con la cara y el pelo del boceto proyectados, esqueleto compatible con `rig-humanoid-01` (articulaciones medidas en el modelo). Manos en el bolsillo: camina y conduce; los golpes no mueven los brazos. `chr-bernardo-01` no cambia de ID.
- `tools/blender/prepare_ia_character.py` (limpieza, escala, reducción, atlas, proyección de cara y recoloreo horneados) y `tools/blender/rig_ia_character.py` (esqueleto, pesos por distancia, brazos fijos o separados).
- `tools/godot/character_studio.gd`: estudio de capturas (fondo oscuro, base de piedra, luz principal/relleno/contorno, FOV 30), carga de GLB externos con reporte técnico y poses de animación (`--anim`, `--t`).
- `chr-bernardo-01` rehecho con mallas loft facetadas y pintadas (`scripts/mesh/loft_mesh.gd`, `mesh_kit.gd`), cara pintada en textura (`scripts/character/face_painter.gd`); 2 draw calls.
- `rig-humanoid-01`: `skinned_mesh` conserva color de vértice y UV (sin cambio visual para los demás personajes).
- Exportador: cuenta el color base de materiales estándar (`BaseMaterial3D`), no solo del shader facetado.
- Preset `cinematic`: saturación 1,0, contraste 1,06, más ambiente del cielo, sombra más suave y luz de contra fría (`rim_*` en el perfil).
- Referencias en `referencias/` (boceto, recortes, GLB generado).

## 2026-12-20: Vehículos (primera entrega: autos)
- Arquitectura en `scripts/vehicles/`: configuración y presets, controlador, física de rayos, transmisión automática, cámara, interacción, HUD, audio sintetizado y efectos. Ver `docs/systems/VEHICLES.md`.
- `veh-sedan-01` (review): sedán y taxi santiaguino, estacionados en la plaza.
- Subir y bajar con E: transición animada, asiento, búsqueda de espacio libre al bajar.
- Velocímetro, marcha, RPM, freno de mano y turbo leídos de la física real.
- Animación `drive_sit`. El giro de cámara con teclado pasa de Q/E a Z/X.
- Modo captura: 15 pruebas de vehículos (V1–V14 + V10b); `--tests=vehicles` y `--telemetry`.

## 2026-12-20: Personajes de la dirección 1 (Facetado Andino)
- `chr-bernardo-01` y `chr-eloisa-01` jugables (Tab cambia); `chr-frog-office-01` (5 variantes, NPC que camina); `chr-rat-zombie-01` (mob que persigue, golpea, muere y reaparece). `chr-player-01` deprecado.
- Vida del jugador (HUD), daño de mobs y reaparición; `scripts/npc/` (base, oficinista, rata).
- Escala de personajes en un nodo intermedio `Scale` (glTF descarta la escala de la raíz y del esqueleto).

## 2026-12-20: Movimiento ágil, combate por combos y movimiento contextual
- **Movimiento** (`player.gd`):
  - Máquina de estados con 11 estados y una tabla `INTERRUPTS` de la que salen todas las combinaciones.
  - Agacharse y caminar agachado (Ctrl/C).
  - Deslizamiento con fricción, pendiente y giro.
  - Esquiva direccional (clic derecho/K) que conserva parte del impulso.
  - Doble salto con mortal visual, coyote time y buffer de salto.
  - Impulso conservado en el aire.
  - 4 aterrizajes contextuales.
  - Inclinación procedural al acelerar y girar.
- **Combate** (`scripts/combat/`): combos de 3 golpes por ritmo con buffer, 6 contextos de ataque, medidor de flujo (LOW/FLOW/CRITICAL) con críticos por timing, cadena movimiento ↔ golpe (con tope), hitbox por consulta física (un golpe por objetivo y ataque), sacudida, hit-stop, partículas y hook de audio.
- **HUD**: medidor azul compacto con pulso de la ventana de crítico y textos de combo, cadena y crítico.
- **Animación**:
  - `CharacterAnimator` pasa a `AnimationTree` (locomoción + capa de acciones `OneShot`) y deja de decidir estados.
  - `anim-humanoid-locomotion-01` 0.2.0 (review): 23 clips.
- **Personaje**:
  - `chr-player-01` 2.1.0 (review): cuerpo atlético (torso en V, deltoides, muslos y pantorrillas).
  - `rig-humanoid-01` 0.2.0 (review): hombros más anchos (los brazos se separan 4 cm). Es compatible con las animaciones porque solo cambian posiciones de reposo.
- **Mundo**: `prop-training-dummy-01` (review), 2 en la plaza, contrato `take_hit()` para objetivos futuros.
- **Pruebas**: modo captura con 40 verificaciones de gameplay (todas PASS) y captura del HUD.
- **Correcciones durante el trabajo**:
  - El hit-stop podía dejar el juego en cámara lenta (comparación de milisegundos; ahora usa un contador).
  - El HUD tenía tamaño 0.
  - La bonificación de cadena no tenía tope.
  - `assetctl bump` decía archivar versiones que no archivaba.

## 2026-12-20: Rendimiento
- Diagnóstico: el juego está limitado por la **GPU** (~2.9 ms por cuadro), no por los draw calls (CPU de render ~0.3 ms).
- `LP.bake()`: fusión de mallas por material al instanciar (620 → 65 draw calls). Sin cambio de FPS hoy; prepara el mundo para crecer.
- Glow desactivado en `cinematic`: sin diferencia visible y +33 % de FPS (238.8 → 318.6 en las mismas condiciones).
- Modo captura: reporta el CPU y la GPU de render y los draw calls; `--perf-off=` para medir cada efecto; `--no-bake`.

## 2026-12-20: Pipeline de assets y personaje v2

### Fase 1: Auditoría
- `docs/PROJECT_AUDIT.md`: estado previo (todo procedural, sin esqueleto, sin git ni documentación).

### Fase 2: Reglas y skills
- `AGENTS.md` (reglas compartidas) y `CLAUDE.md` (importa AGENTS.md).
- 10 skills en `.claude/skills/` (Claude Code); `.agents/skills` es un symlink para Codex.

### Fase 3: Biblioteca de assets
- Los assets salen de `scripts/main.gd` y `scripts/player.gd` hacia `asset-library/<categoría>/<id>/source/generator.gd`:
  - **Edificios**: iglesia, casa, galería.
  - **Detalles arquitectónicos**: arco, cruz, torre campanario.
  - **Vegetación**: árbol, palmera, pasto.
  - **Mobiliario**: banca.
  - **Material y personaje**: el material facetado y el jugador v1.
- `main.gd` ahora solo compone. El mundo es idéntico: 0.11 % de píxeles distintos en la captura (las nubes se mueven).
- Convención: frente de los assets hacia +Z. La iglesia y la galería se reubicaron para conservar la posición final.
- `LP.v3()` y `LP.col()` leen parámetros desde JSON.

### Fase 4: Manifiestos y registro
- `manifest.json` (autoría) + `stats.json` (generado) + `registry.json/js` (agregado).
- `tools/godot/asset_exporter.tscn`: GLB, re-import de validación, previews y stats.
- `tools/asset_pipeline/assetctl.py`: search, show, where, new, bump, status, approve, deprecate, validate, registry.
- Los 12 assets existentes quedan aprobados en la versión 1.0.0, con instantánea.

### Fase 5: Santiago Asset Studio
- Galería estática en `tools/asset-studio/` con detalle, dependencias, referencias, versiones y comparación.

### Fase 6: Personaje
- `rig-humanoid-01` 0.1.0 (review): 17 huesos `SkeletonProfileHumanoid`, skinning rígido en una malla.
- `anim-humanoid-locomotion-01` 0.1.0 (review): idle, walk, run, jump, fall, land.
- `chr-player-01` 2.0.0 (review): rodillas, codos, manos, ropa con detalles, afro con más volumen, 10 superficies. La v1.0.0 queda en `versions/`.
- `scripts/character/character_animator.gd`: estados con crossfade y `speed_scale` según la velocidad.
- `player.gd`: usa el modelo v2 y el animador. El movimiento y la cámara no cambiaron.
- Modo captura: la prueba de animación en el juego genera `<tag>_anim.png` y verifica el estado esperado en 9 momentos.

### Fase 7: Validación
- Validador probado con 12 problemas sembrados; se corrigieron 3 defectos (IDs duplicados, aprobación sin preview, orden de `approve`).
- Flujo de modificación segura probado de punta a punta en una copia (`fur-bench-01` 1.0.0 → 1.1.0).
- Exportador: falla explícitamente si un generador no compila.

## 2026-12-20: Cielo
- Cielo con degradado facetado, franja dorada y halo solar; nubes de geometría (`scripts/sky/cloud_layer.gd`).

## 2026-12-20: Iluminación cinematográfica
- Renderer Mobile; perfiles de iluminación (`cinematic`, `legacy`); oclusión de contacto en el shader; modo captura con FPS. 218.9 → 364.4 FPS de promedio.

## 2026-12-20: Prototipo
- Plaza con iglesia, personaje controlable y estilo low poly facetado.
