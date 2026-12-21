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

## Look Santiago Centro (Día Claro): "Santiago azul sin quemar"
- **Criterio del usuario**: la luz de Santiago es azul a propósito (cielo azul profundo, luz dura de valle, sombras claramente azules). **No neutralizar el azul**; corregir solo el quemado: fachada crema al sol ≈ `#d4ccc3` (no casi blanca), vereda gris piedra ≈ `#cec6c2` (no blanca), sombra azul ≈ `#a4adb9`.
- `cinematic` (por defecto, juego y exportador): sol `#ffe2b4` a 40°, energía 1.38; ambiente cielo `#5c88d8`, energía 0.5, aporte del cielo 0.65; ACES, exposición 0.95, contraste 1.05, saturación 1.05 (más satura la ropa); contraluz 0.22; cielo cenit (0.06, 0.34, 0.78), horizonte (0.46, 0.74, 0.95); niebla `#7fb0eb` 0.00075.
- `cinematic_anterior`: el día quemado previo (sol 1.48, exposición 1.06, contraste 1.12, saturación 1.15), para volver o comparar.
- Momentos: `golden_hour` (sol 12° OSO `#ffa955`) y `atardecer_rosado` (arrebol, sol 4°, horizonte rosado). Elegir con `--lighting=<preset>`.
- Medir antes de aprobar un cambio de look: `tools/qa/audit_world.sh --no-shots --lighting-list=defecto,<preset>` saca las vistas `luz_*` de varios presets en una sola corrida; medir los mismos píxeles (fachada al sol, fachada en sombra, vereda) y comparar contra los valores de arriba.
- Ventanales de edificios modernos: `metallic = 0.88`, `roughness = 0.07` para reflejar el cielo y las nubes (con sol bajo producen un reflejo radial azul fuerte; revisar si molesta).
- Pendiente (continue.md): abanico del cenit en `shaders/sky.gdshader` y uniforms del cielo no expuestos en el perfil.
