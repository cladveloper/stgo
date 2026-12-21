# Gestos retargeteados de KayKit (`anim-kaykit-gestures-01`)

Clips del paquete **KayKit : Adventurers Character Pack 1.0** de Kay Lousberg (CC0, `source/kaykit/LICENSE.txt`) convertidos al rig del juego.

| Clip | Origen | Duración | Uso en el juego |
|---|---|---|---|
| `kk_cheer` | `Cheer` | 1,67 s | El jugador festeja al derrotar a un enemigo |
| `kk_pickup` | `PickUp` | 1,30 s | Sin disparador todavía |
| `kk_use_item` | `Use_Item` | 1,60 s | Sin disparador todavía |
| `kk_sit_chair` | `Sit_Chair_Idle` | 3,60 s | Sin disparador todavía |

## Cómo se generó

`animations.tres` lo escribe `tools/godot/retarget_kaykit.gd` (ver `docs/ANIMATION_PIPELINE.md`, "Retargeting"). No se edita a mano. Verificación de la herramienta: error máximo de dirección de brazos y piernas respecto del original, **10,2°** en los cuatro clips (tolerancia 12°). Revisado además en imagen: festejo, recoger y sentado se leen como el original.

Para agregar clips: volver a correr la herramienta con la lista completa en `--clips` (el archivo se reescribe entero). El GLB trae 76 clips (`--list`).

## Límites

- Solo probado con el esqueleto de KayKit. Las manos y los pies siguen al original sin corrección de contacto: un pie puede flotar o hundirse unos centímetros.
- El GLB de origen pesa 4 MB (el 95 % son las animaciones).

## Historial

- 0.1.0 (2026-12-21): creado.
