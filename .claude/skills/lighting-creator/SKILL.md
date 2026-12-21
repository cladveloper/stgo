---
name: lighting-creator
description: Ajustar iluminación, sombras, cielo, tonemapping, niebla o postproceso mediante perfiles de iluminación. Usar para cualquier cambio de look global.
---

# lighting-creator

## Cuándo activar
Cambios de hora del día, presets nuevos, sombras, ambiente, glow, niebla o color del cielo.

## Leer primero
`docs/LIGHTING.md`, `docs/ART_DIRECTION.md`, `docs/PERFORMANCE.md`.

## Herramientas
- `scripts/lighting/lighting_profile.gd` (parámetros), `lighting_presets.gd` (presets) y `lighting_rig.gd` (aplicación).
- `$GODOT --path . -- --lighting=<preset> --capture=<tag>`: screenshots y FPS.

## Flujo
1. Capturar el estado actual (`--capture=before-<tema>`).
2. Cambiar valores **en un preset**, nunca directamente en `main.gd`. Para un look nuevo, crear un preset nuevo.
3. Capturar después, mirar los 3 PNG y comparar FPS.
4. Documentar cada parámetro cambiado en `docs/LIGHTING.md` (valor y por qué).

## Restricciones
Renderer Mobile: sin SSAO, SSIL, SDFGI ni niebla volumétrica. Contacto con el suelo vía `contact_ao_*`. Sombras de 2 splits. No bajar más de 5 % de FPS sin justificarlo.

## Nombres
Presets en minúscula (`cinematic`, `legacy`, `night`).

## Exportación
No aplica; la evidencia son las capturas en `screenshots/`.

## Checklist
- [ ] Capturas antes y después revisadas
- [ ] FPS comparados
- [ ] `docs/LIGHTING.md` y `CHANGELOG.md` actualizados
- [ ] Previews de assets regenerados si cambió el preset `cinematic` (el exportador lo usa)

## Documentación
`docs/LIGHTING.md`.
