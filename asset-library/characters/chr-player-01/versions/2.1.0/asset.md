# Jugador (`chr-player-01`)

> **v2.1.0 en `review`** (falta revisión del usuario): cuerpo atlético sobre `rig-humanoid-01` 0.2.0. La v1.0.0 (primitivas rígidas) se conserva en `versions/1.0.0/`.

### v2.1: cuerpo atlético

| Zona | v2.0 | v2.1 |
|---|---|---|
| Pecho | Radio 0.215 → 0.238 (más ancho abajo) | Radio 0.27 arriba → 0.215 abajo: **torso en V** |
| Cintura | 0.232–0.24 | 0.205–0.215 |
| Hombros | Esferas de 0.088 en x = 0.2 | **Deltoides** de 0.105 en x = 0.245 |
| Brazos | En x = 0.22 | En x = 0.26 (rig con hombros más anchos), bíceps 0.08 |
| Piernas | Muslo 0.1 | Muslo 0.112 (7 lados) + **pantorrilla** marcada |

Proporción estilizada, no de fisicoculturista: la cabeza y el afro siguen dominando la silueta. Vistas en `renders/` (front, side, back, three-quarter).

Personaje del jugador: afro negro grande, ojos ovalados, nariz grande, barba de puntos, polerón gris, jeans azules y zapatillas blancas. v1: primitivas rígidas con pivotes para animación procedural.

![preview](preview.png)

## Parámetros de `build(params)`

| Parámetro | Descripción |
|---|---|
| `skin`, `nose`, `hair`, `sweater`, `sweater_trim`, `pants`, `shoes`, `stubble` | Colores (hex). Permiten variantes (NPCs) sin tocar la geometría. |

Valores por defecto: constante `DEFAULTS` en `source/generator.gd`.

## Uso

```gdscript
const Asset := preload("res://asset-library/characters/chr-player-01/source/generator.gd")
add_child(Asset.build({}))
```

Usos actuales en escenas: ver la galería o `assetctl.py where chr-player-01`.

## Notas y decisiones

### v2 frente a v1

| | v1.0.0 | v2.0.0 |
|---|---|---|
| Estructura | ~40 `MeshInstance3D` sobre pivotes | 1 malla con skin, 10 superficies |
| Esqueleto | No | `rig-humanoid-01` (17 huesos) |
| Animación | Seno procedural en `player.gd` | Clips de `anim-humanoid-locomotion-01` + `CharacterAnimator` |
| Articulaciones | Piernas y brazos de una pieza | Rodillas, codos, manos, pies |
| Ropa | Polerón y jeans lisos | Pretina, puños, cuello y capucha; basta del jeans; zapatillas con suela y puntera |
| Silueta del afro | 1 volumen + patillas | Más bultos en nuca y corona |
| Frente | -Z (rotado en el generador) | +Z nativo |

La cara (ojos, nariz, boca, barba) mantiene exactamente las proporciones del v1: es la identidad del personaje.

Uso en el juego: `scripts/player.gd` construye el modelo y le agrega un `AnimationTree` (`CharacterAnimator`) con la biblioteca de `anim-humanoid-locomotion-01`. Ver `docs/systems/ANIMATION_SYSTEM.md`.

## Historial

- 2.1.0 (2026-12-20): cuerpo atlético. Animaciones de combate y movimiento contextual probadas en el juego (40/40). Estado `review`.
- 2.0.0 (2026-12-20): rehecho con esqueleto y skinning. Vistas front/side/back/three-quarter en `renders/`; animaciones probadas en el juego. Estado `review`: falta la aprobación del usuario.
- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`) sin cambios visuales. Aprobado por ser el contenido en producción.
