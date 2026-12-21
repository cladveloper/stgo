# Materiales y texturas

## Regla

**Un material, color por vértice, sin texturas.** Personajes y vehículos usan `MK.painted()` (`scripts/mesh/mesh_kit.gd`): un `StandardMaterial3D` blanco, mate, con `vertex_color_use_as_albedo`. El color va en los vértices, así todo el cuerpo es **un draw call**.

| Material | Dónde | Parámetros |
|---|---|---|
| `MK.painted()` | Todo lo opaco de personajes y vehículos | rugosidad 0,9 · metal 0 · especular 0,25 · color de vértice sRGB |
| `VK.glass()` | Vidrios de autos | azul noche translúcido (alfa 0,5) · rugosidad 0,15 |
| `KC.emissive(color, energía)` | Ojos de rata, baliza | emisión del mismo color |
| Focos y luces de freno | `Headlights` / `BrakeLights` | `StandardMaterial3D` emisivo compartido por grupo (lo exige el sistema de conducción) |
| `mat-lowpoly-faceted-01` (`LP.mat`) | Entorno | Shader facetado con pinceladas en espacio mundo |

## Cómo se pinta una pieza

El loft calcula el color de cada cara:

1. **Tríada** `KC.tones(color)` → [oscuro, medio, claro]. Los colores oscuros reciben un claro más marcado para que sus facetas no se pierdan.
2. **`shade` por anillo**: 0 = oscuro, 1 = medio, 2 = claro. Convención: 0,7–0,8 en ruedos, axilas, bajo el mentón y pliegues; 1,0 normal; 1,05–1,1 en hombros y zonas altas. Es el "degradado vertical por pieza" aprendido de KayKit, hecho con vértices.
3. **Luz pintada**: `top_light` aclara las caras que miran arriba; `under_dark` oscurece las que miran abajo.
4. **`paint`**: variación aleatoria por cara (0,03 estándar; 0 en detalles planos).
5. **`cap_shade`**: tono de las tapas (bocas de manga = sombra).
6. Si los anillos traen `col` (pintura bicolor, manga + piel), ese color reemplaza a la tríada.

Perfiles listos en `KC`: `PAINT` (estándar) y `FLAT` (detalles: ojos, líneas, letreros).

## Superficies

| Superficie | Cómo se resuelve |
|---|---|
| Tela, piel, pelaje, pelo | `painted()` con `PAINT` |
| Cuero | Color oscuro (`#35313a`) + claro marcado automático |
| Pintura de auto | `painted()`; bicolor con `paint.zones` (por tramo de largo) o `paint.roof` |
| Metal, cromo | Color gris claro plano (`#c3c7cd`); no hay reflejos |
| Plástico negro (parachoques, espejos) | `VK.DARK` `#1c1e22` |
| Vidrio | Translúcido en autos; opaco `#27323c` con degradado en buses |
| Luces | Emisivas; las de freno suben de energía al frenar |
| Texto (patentes, letreros, rótulos) | `Label3D` (`VK.label`), sin sombreado |

## Texturas

No se usan. Si un asset futuro necesitara una (decisión del usuario): máximo 1024 px, una por asset, y el validador lo exige (`asset_qa.gd`). `scripts/character/face_painter.gd` (caras pintadas en textura) quedó como experimento; los assets vigentes no lo usan.

## Pendiente

Desgaste, óxido y suciedad pintados (ver "Abierto" en [ART_DIRECTION.md](ART_DIRECTION.md)). El mecanismo existe a medias: `wear` por anillo aclara las caras frontales.
