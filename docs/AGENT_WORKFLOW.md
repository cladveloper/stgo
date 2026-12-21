# Flujo de trabajo para agentes

Cómo recibir un pedido de arte y entregarlo terminado. Si eres nuevo en el repositorio, empieza por [AGENT_ONBOARDING.md](AGENT_ONBOARDING.md).

## De pedido a skill

| Pedido | Skill principal | Además |
|---|---|---|
| "Crea un nuevo personaje" | `character-modeling` | `asset-integration`, `visual-quality-assurance` |
| "Agrega cinco variaciones de ranas" | `character-variation` | `asset-regression-testing` |
| "Cambia el uniforme / la ropa de un personaje" | `character-variation` | — |
| "Mejora las expresiones de las ratas" | `anthropomorphic-species` | `asset-regression-testing` (afecta a toda la familia) |
| "Agrega una especie" | `anthropomorphic-species` | `character-rigging` |
| "Los codos se deforman mal" / cambios al esqueleto | `character-rigging` | `character-animation` |
| "Agrega una animación de interacción" | `character-animation` | `asset-integration` |
| "Agrega un enemigo / un arma / que las ratas hagan X" | `enemy-design` | `character-variation`, `character-animation` |
| "Que el pelo / la capa / la correa se mueva" | `character-modeling` (hueso `KC.dyn`) | `character-rigging` |
| "Que el personaje use lo que lleva en la mano" | `character-variation` (poses `HOLDS`) | `character-animation` |
| "Usa esta animación de Mixamo / KayKit" | `animation-retargeting` | `character-animation` |
| "Crea un nuevo vehículo policial" | `vehicle-variation` (carrocería existente) o `vehicle-modeling` (carrocería nueva) | `vehicle-rigging` |
| "Modifica las proporciones de todos los vehículos" | `vehicle-modeling` | `vehicle-rigging`, `asset-regression-testing` |
| "Que se abran las puertas" / luces / baliza | `vehicle-animation` | `vehicle-rigging` |
| "Otro color / material / acabado" | `material-creation` | — |
| "Ponle una textura / un logo" | `texture-pipeline` | `material-creation` |
| "Va lento" / "baja los polígonos" | `asset-optimization` | — |
| "Ponlo en el juego" | `asset-integration` | `world-builder` |
| "Revisa si quedó bien" | `visual-quality-assurance` | `asset-regression-testing` |

Las skills viven en `.claude/skills/<nombre>/SKILL.md` (los demás agentes las leen vía `.agents/skills/`). Toda tarea de assets usa además `3d-asset-manager` (buscar, registrar, versionar). Entorno: `building-creator`, `environment-creator`, `prop-creator`, `lighting-creator`, `world-builder`.

## Ciclo de trabajo

1. **Entender**: leer el pedido, la referencia (`referencias/`) y la sección pertinente de [ART_DIRECTION.md](ART_DIRECTION.md).
2. **Buscar**: `assetctl.py search <texto>`. ¿Existe? ¿Es una variante? ¿Qué lo usa (`where <id>`)?
3. **Decidir el nivel del cambio**:
   - ficha (un asset) → editar el catálogo;
   - kit (una capacidad nueva para todos) → editar el kit;
   - sistema (rig, animación, conducción) → leer su doc en `docs/systems/` antes.
4. **Versionar** si el asset está `approved`: `assetctl.py bump <id> --minor`.
5. **Implementar** en pasos chicos; después de cada uno, render en el estudio y **mirar**.
6. **Probar**: según la tabla de [TESTING_GUIDELINES.md](TESTING_GUIDELINES.md).
7. **Documentar**: `asset.md` del asset, el doc del pipeline si cambió un procedimiento, `CHANGELOG.md`, `assetctl.py catalog`.
8. **Entregar**: resumen con qué cambió, qué pruebas pasaron (con números), dónde mirar (rutas de imágenes) y qué quedó pendiente o sin verificar.

## Reglas

1. No destruir lo que funciona: las pruebas de juego (`tools/qa/capture.sh`) deben seguir pasando.
2. No duplicar sistemas: hay **un** kit de personajes, **un** kit de vehículos, **un** rig, **una** biblioteca de clips.
3. Un asset nuevo es una ficha; la geometría nueva va al kit como opción reutilizable.
4. Los assets `approved` no se sobrescriben: `bump`.
5. No editar a mano lo generado: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.
6. No cambiar [ART_DIRECTION.md](ART_DIRECTION.md) sin autorización del usuario.
7. No declarar que algo funciona sin haberlo probado; decir explícitamente lo que no se verificó.
8. Sin dependencias nuevas ni servicios externos sin autorización. Páginas y galerías: HTML local, no publicadas.
9. Una sola instancia de Godot a la vez.
10. Las referencias son material de consulta, no un molde: se traducen al lenguaje del juego.

## Dónde está cada cosa

| Necesito… | Está en… |
|---|---|
| Cambiar cómo se ve **un** personaje o vehículo | `scripts/kit/character_catalog.gd`, `scripts/kit/vehicle_catalog.gd` |
| Agregar una prenda, peinado, rasgo, accesorio | `scripts/kit/character_kit.gd`, `character_heads.gd`, `character_props.gd` |
| Agregar un equipamiento de vehículo | `scripts/kit/vehicle_kit.gd` |
| Cambiar la física de un vehículo | `scripts/vehicles/vehicle_presets.gd` |
| Agregar o cambiar una animación | `asset-library/animations/anim-humanoid-locomotion-01/source/generator.gd` |
| Poner algo en el mundo | `scripts/main.gd` |
| Agregar un chequeo de calidad | `tools/godot/asset_qa.gd` |
| Ver todos los assets | [ASSET_CATALOG.md](ASSET_CATALOG.md), `tools/asset-studio/serve.sh` |
