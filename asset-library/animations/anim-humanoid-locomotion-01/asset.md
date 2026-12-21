# Locomoción y combate humanoide (`anim-humanoid-locomotion-01`)

Set de 23 clips para `rig-humanoid-01`. Se exporta como `AnimationLibrary` en `animations.tres`. El preview es una hoja de 9 poses sobre el maniquí del rig.

![preview](preview.png)

Listado completo, duraciones, cómo se generan y cómo se mezclan: [`docs/systems/ANIMATION_SYSTEM.md`](../../../docs/systems/ANIMATION_SYSTEM.md).

## Decisiones

- **Poses clave en código**, no clips importados: se versionan como texto y se ajustan por parámetro. Las bases compartidas (`GUARD`, `AIR`, `CROUCH`, `SLIDE`) mantienen coherente el estilo de lucha.
- **Mismas pistas en todos los clips**: crossfades sin huesos colgados.
- **Rotaciones grandes en `Hips`**: el mortal, la voltereta y los giros no afectan al controlador.
- **Alturas de cadera calculadas** con el largo de los huesos: los pies no atraviesan el suelo agachado ni deslizándose.
- **Compatibles con retarget**: los nombres de huesos son los de `SkeletonProfileHumanoid`.

## Historial

- 0.2.0 (2026-12-20):
  - Run más atlético (agachado, torso adelante, rodillas y codos a 85°) y jump con impulso.
  - Clips nuevos: double_jump_flip, landing_light/landing_heavy (land → landing), crouch_idle/walk, slide y dodge_roll, más 10 clips de combate.
  - Probado en el juego (40/40).
  - Estado `review`.
- 0.1.0 (2026-12-20): creado con 6 clips de locomoción.
