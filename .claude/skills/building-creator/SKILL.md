---
name: building-creator
description: Crear o modificar edificios y detalles arquitectónicos low poly de Santiago (prefijos bld- y arch-). Usar junto a 3d-asset-manager.
---

# building-creator

## Cuándo activar
Edificios (`bld-`), piezas reutilizables como arcos, torres, cruces, cornisas o ventanas (`arch-`), y fachadas de referencia santiaguina.

## Leer primero
`.claude/skills/3d-asset-manager/SKILL.md` (flujo común), `docs/ART_DIRECTION.md` (paleta colonial), `docs/WORLD_DESIGN.md` (escala de la plaza).

## Herramientas
Las del 3d-asset-manager. Assets reutilizables de base: `arch-arched-opening-01`, `arch-cross-01`, `arch-bell-tower-01`, `bld-colonial-house-01` (paramétrica).

## Flujo
1. Buscar en `buildings/` y `architecture-details/`. Componer con piezas `arch-` existentes; si falta una pieza que se repetirá, crearla como `arch-` aparte.
2. Silueta primero: volúmenes con `LP.box`/`LP.prism`, luego cornisas y pilastras, al final los vanos (`arch-arched-opening-01`).
3. Incluir colisión simplificada (`LP.solid_box`) por volumen principal, no por detalle.
4. Exportar, revisar el preview y validar.

## Restricciones
- Escala real: piso ≈ 3–4 m, puertas ≥ 2.4 m, iglesias hasta ~26 m con cúpulas.
- Pivote en el centro de la base; fachada principal hacia +Z.
- Vanos oscuros (`#2f3b42`) en vez de huecos reales; sin interiores.
- Objetivo de polígonos: casa < 1.5 k triángulos, edificio singular < 8 k.

## Nombres
`bld-<tipo>-<NN>` (`bld-colonial-church-01`), `arch-<pieza>-<NN>`.

## Exportación
Estándar (GLB + preview tres cuartos frontal).

## Checklist
- [ ] Reutiliza piezas `arch-` existentes
- [ ] Proporciones verificadas con el personaje (1.85 m)
- [ ] Colisión presente y simple
- [ ] Paleta de `ART_DIRECTION.md`
- [ ] Checklist del 3d-asset-manager

## Documentación
`asset.md` con dimensiones, parámetros y referencia real si la hay (edificio de Santiago).
