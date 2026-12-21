# Santiago Open World

Juego low poly en tercera persona ambientado en Santiago de Chile, hecho en **Godot 4.3** (renderer Mobile) y pensado para correr fluido en una MacBook Air M1. Nombre técnico en `project.godot`: `Stgo Low Poly`.

## Estado actual (prototipo)

- Una plaza colonial con una iglesia de dos torres, casas, un edificio con galería, palmeras, árboles, jardineras y bancas.
- El jugador camina, corre, se agacha, se desliza, esquiva, salta y hace doble salto con mortal. Las combinaciones salen de reglas por estado, no de secuencias programadas ([systems/PLAYER_MOVEMENT.md](systems/PLAYER_MOVEMENT.md)).
- Combate por clics: combos de 3 golpes por ritmo, ataques según el movimiento (corriendo, en el aire, tras el doble salto, deslizándose, agachado), medidor de flujo con críticos por timing y cadenas movimiento ↔ golpe ([systems/COMBAT_SYSTEM.md](systems/COMBAT_SYSTEM.md)). Dos muñecos de entrenamiento en la plaza.
- Personajes hechos con un kit compartido: Bernardo y Eloísa (jugables), 10 ranas oficinistas y 10 ratas. Vehículos conducibles: sedán, 3 taxis, 4 patrullas de Carabineros (SUV, sedán, camioneta, Camaro) y 3 buses Red (12 m, eléctrico, articulado).
- La cámara es orbital, con un SpringArm que evita atravesar muros.
- Iluminación golden hour con cielo estilizado y nubes low poly.
- Biblioteca de assets versionada (`asset-library/`) con exportación a GLB, previews, validación y una galería local (Santiago Asset Studio).

## Cómo correr

```sh
export GODOT=/ruta/a/Godot.app/Contents/MacOS/Godot   # Godot 4.3
$GODOT --path .                                      # jugar
$GODOT --path . -- --lighting=legacy                 # iluminación original
$GODOT --path . -- --capture=<tag>                   # screenshots, FPS y prueba de animación
```

Controles:

| Acción | Tecla |
|---|---|
| Moverse / correr | WASD / Shift |
| Saltar (dos veces: mortal) | Espacio |
| Agacharse (corriendo: deslizarse) | Ctrl o C |
| Golpe liviano (combos de hasta 4) | Clic izquierdo o J |
| Golpe fuerte (se mezcla con el liviano) | Q, L o clic central |
| Esquivar | Clic derecho o K |
| Cambiar de personaje | Tab |
| Subir / bajar de un auto | E |
| Conducir | W/S acelerar y frenar o reversa, A/D girar, Espacio freno de mano, Shift turbo |
| Cámara | Mouse (el primer clic lo captura; Esc lo libera), Z/X, rueda |

## Mapa de la documentación

Índice completo: [README.md](README.md). Agentes: [AGENT_ONBOARDING.md](AGENT_ONBOARDING.md).

| Documento | Contenido |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | Escenas, scripts, flujo de arranque, personaje y animación |
| [systems/PLAYER_MOVEMENT.md](systems/PLAYER_MOVEMENT.md) | Estados de movimiento, interrupciones, impulso, aterrizajes, parámetros |
| [systems/COMBAT_SYSTEM.md](systems/COMBAT_SYSTEM.md) | Combos, ataques contextuales, medidor de flujo, críticos, hitboxes, HUD |
| [systems/ANIMATION_SYSTEM.md](systems/ANIMATION_SYSTEM.md) | Rig, clips, AnimationTree, mezclas |
| [systems/VEHICLES.md](systems/VEHICLES.md) | Vehículos: subir y bajar, física, transmisión, HUD, cámara, audio, pruebas |
| [ART_DIRECTION.md](ART_DIRECTION.md) | Biblia visual |
| [CHARACTER_PIPELINE.md](CHARACTER_PIPELINE.md), [VEHICLE_PIPELINE.md](VEHICLE_PIPELINE.md), [ANIMATION_PIPELINE.md](ANIMATION_PIPELINE.md) | Cómo se crean personajes, vehículos y animaciones |
| [ASSET_QUALITY_STANDARDS.md](ASSET_QUALITY_STANDARDS.md), [TESTING_GUIDELINES.md](TESTING_GUIDELINES.md) | Calidad y pruebas |
| [WORLD_DESIGN.md](WORLD_DESIGN.md) | Layout de la plaza e instancias |
| [LIGHTING.md](LIGHTING.md) | Perfiles de iluminación, cielo y nubes |
| [PERFORMANCE.md](PERFORMANCE.md) | Presupuestos, mediciones y reglas |
| [ASSET_PIPELINE.md](ASSET_PIPELINE.md) | Biblioteca, manifiestos, exportación, versiones, validación, galería |
| [NAMING_CONVENTIONS.md](NAMING_CONVENTIONS.md) | IDs, archivos, nodos, huesos |
| [CHANGELOG.md](CHANGELOG.md) | Historial de cambios |
| [PROJECT_AUDIT.md](PROJECT_AUDIT.md) | Auditoría inicial (estado previo al pipeline) |
| `../AGENTS.md`, `../CLAUDE.md` | Reglas para agentes de IA y skills |

## Decisiones globales

- **Contenido procedural en GDScript**, no archivos `.blend`: el generador es la fuente de verdad, se versiona como texto y se renderiza igual en el juego y en el preview. Los GLB son una exportación derivada, útil para otras herramientas. Blender está disponible para assets futuros que requieran modelado manual (ver `ASSET_PIPELINE.md`).
- **Entorno** con el shader facetado (`LP.mat`); **personajes y vehículos** con kits dirigidos por fichas y pintura por color de vértice (un draw call por cuerpo).
- **Sin `class_name`**: los scripts se referencian con `preload` en constantes, porque el juego se ejecuta sin pasar por el editor.
