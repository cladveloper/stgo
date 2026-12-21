# Rig humanoide low poly (`rig-humanoid-01`)

Esqueleto compartido por todos los personajes humanoides, más las utilidades para construir mallas con skinning a partir de primitivas.

![preview](preview.png)

## Huesos (17)

Nombres de `SkeletonProfileHumanoid` de Godot, para poder hacer retarget de animaciones externas.

```
Root
└─ Hips (0, 0.92, 0)
   ├─ Spine (1.04) ─ Chest (1.22)
   │   ├─ Neck (1.46) ─ Head (1.53)
   │   ├─ LeftUpperArm (0.25, 1.39) ─ LeftLowerArm (0.27, 1.11) ─ LeftHand (0.285, 0.87)
   │   └─ RightUpperArm (-0.25, 1.39) ─ RightLowerArm ─ RightHand
   ├─ LeftUpperLeg (0.11, 0.88) ─ LeftLowerLeg (0.48) ─ LeftFoot (0.09)
   └─ RightUpperLeg (-0.11, 0.88) ─ RightLowerLeg ─ RightFoot
```

- Pose de reposo: de pie, brazos colgando, todas las rotaciones de reposo en identidad (los ejes locales de cada hueso coinciden con los del modelo).
- El personaje mira a **+Z**; su izquierda es **+X**.
- Convenciones de rotación (las usan las animaciones): X negativo = pierna o brazo hacia adelante; X positivo en `LowerLeg` = flexión de rodilla; Z positivo en `LeftUpperArm` = abrir el brazo hacia afuera.

## API (`source/generator.gd`)

| Función | Uso |
|---|---|
| `build_skeleton()` | `Skeleton3D` nuevo, con las poses de reposo. |
| `part(mesh, bone, pos, material, scale)` | Describe una pieza rígida en coordenadas del modelo en reposo. |
| `skinned_mesh(skeleton, parts)` | Fusiona las piezas en una `MeshInstance3D` con skin (pesos 100 % a un hueso) y una superficie por material. |
| `cyl()`, `sph()`, `box()` | Primitivas low poly. |
| `build()` | Maniquí gris con articulaciones marcadas (preview). |

## Decisiones

- **Skinning rígido**: cada pieza low poly sigue a un solo hueso. Mantiene el facetado sin deformaciones raras y permite fusionar todo en una malla con pocos draw calls.
- Sin huesos de hombro, dedos ni pies con punta: no se necesitan para la locomoción y reducen el costo de animar. Si se agregan, subir la versión mayor (rompe las animaciones).

## Historial

- 0.2.0 (2026-12-20): hombros 4 cm más anchos para el torso atlético de `chr-player-01` 2.1. Solo cambian posiciones de reposo, así que las animaciones (rotaciones) siguen siendo compatibles. Estado `review`.
- 0.1.0 (2026-12-20): creado para el jugador v2.
