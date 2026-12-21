# Muñeco de entrenamiento (`prop-training-dummy-01`)

Poste con cuerpo acolchado, brazos y cabeza. Es el objetivo de prueba del combate y la **referencia del contrato de objetivos** para NPCs y enemigos futuros.

![preview](preview.png)

## Contrato de combate

- `Hurtbox`: `Area3D` en la capa 4 "hurtbox" (`AttackHitbox.HURTBOX_LAYER`), cilindro de r 0.45 m y 1.75 m de alto. Solo es detectable (no monitorea).
- `take_hit(hit)` en el nodo raíz (`source/dummy_behavior.gd`): cuenta golpes y daño, guarda `last_hit`, emite `hit_received(hit)` y se balancea como resorte en la dirección del `knockback`.
- `StaticBody3D` (cilindro de r 0.32 m) para que el jugador no lo atraviese.

## Parámetros

| Parámetro | Descripción |
|---|---|
| `pad_color`, `band_color`, `wood_color`, `head_color` | Colores |
| `stiffness`, `damping`, `tilt_per_knockback` (`@export` del comportamiento) | Resorte del balanceo |

## Notas

- El generador marca `meta bake = false`: `LP.bake()` no lo fusiona porque el cuerpo se anima.

## Historial

- 0.1.0 (2026-12-20): creado para probar el combate. Estado `review`.
