---
name: 3d-asset-manager
description: Buscar, registrar, versionar, aprobar o deprecar assets 3D en asset-library/ del proyecto Santiago Open World. Usar antes de crear o modificar cualquier asset, y junto a cualquier skill *-creator.
---

# 3d-asset-manager

Base común de todas las skills de creación. Las skills `*-creator` solo agregan lo específico de su categoría.

## Cuándo activar
- Cualquier tarea que cree, modifique, mueva, apruebe o depreque un asset.
- Preguntas del tipo "¿tenemos un X?" o "¿dónde se usa Y?".

## Leer primero
`docs/ASSET_PIPELINE.md` (flujo y manifiesto), `docs/NAMING_CONVENTIONS.md`, `docs/ART_DIRECTION.md`.

## Herramientas
- `python3 tools/asset_pipeline/assetctl.py search|show|where|new|bump|status|approve|deprecate|registry|validate|export|qa|regress|baseline|catalog`
- `assetctl.py export [<id>…]` (o `tools/export_assets.sh`): corre Godot y genera `model.glb`, `preview.png`, `thumbnails/`, `renders/` y `stats.json`.
- `assetctl.py qa [<id>…]`: control de calidad → `qa.json`. `tools/qa/studio.sh`: render de inspección.
- Galería: `tools/asset-studio/serve.sh`.

## Flujo
1. **Buscar**: `assetctl.py search <término>`. Si existe algo parecido, reutilizarlo con parámetros o crear una variante (`-02`), no un asset paralelo.
2. **Crear**: `assetctl.py new <categoría> <id> --name "..."`. Genera la carpeta, `manifest.json`, `asset.md` y `source/generator.gd` de plantilla.
3. **Implementar** el generador: `static func build(params := {}) -> Node3D`. Personajes y vehículos: una ficha en el catálogo y `Kit.build(ficha)` (skills `character-modeling`, `vehicle-modeling`). Entorno y props: `scripts/lowpoly.gd` (`LP.mat`, `LP.box`, …).
4. **Exportar**: `tools/export_assets.sh <id>`, y luego **mirar** `preview.png` y `renders/*.png`.
5. **Validar**: `assetctl.py qa <id>`, `validate <id>`, `regress` y `baseline <id>`.
6. **Documentar**: `asset.md` (propósito, parámetros, decisiones) y `docs/CHANGELOG.md`.
7. **Registrar**: `assetctl.py registry`.

### Modificar un asset existente
`assetctl.py where <id>` → leer el generador y el preview → `assetctl.py bump <id> --minor|--major` (guarda la versión aprobada en `versions/`) → cambiar → exportar → validar la compatibilidad con cada uso listado por `where` → `approve`.

## Restricciones técnicas
Metros, Y arriba, frente hacia +Z, pivote en el centro de la base. Entorno: material `mat-lowpoly-faceted-01` (`LP.mat`). Personajes y vehículos: `MK.painted()` con color de vértice (`docs/MATERIALS_AND_TEXTURES.md`). Sin texturas. Las colisiones son `StaticBody3D` dentro del generador; el exportador las excluye del GLB.

## Nombres
`<prefijo>-<nombre>-<NN>`. Prefijos y categorías en `docs/NAMING_CONVENTIONS.md`. Carpeta = ID.

## Exportación
`model.glb` (glTF binario, materiales convertidos a StandardMaterial3D con el color base), `preview.png` 512 px, `thumbnails/thumb-256.png`. Lo genera siempre el exportador; nunca a mano.

## Checklist
- [ ] Buscado antes de crear; reutilización justificada en `asset.md`
- [ ] ID único, prefijo correcto, carpeta = ID
- [ ] `manifest.json` completo (sin tocar `stats`)
- [ ] Exportado; preview revisado visualmente
- [ ] `qa` y `validate` sin errores; `regress` sin cambios inesperados
- [ ] Versión anterior preservada si estaba `approved`
- [ ] Docs y CHANGELOG actualizados; registro regenerado

## Documentación
`asset.md` del asset, `docs/CHANGELOG.md`, `assetctl.py catalog`, y `docs/WORLD_DESIGN.md` si cambia el mundo.
