---
name: visual-quality-assurance
description: Revisar visualmente un asset o una familia contra la biblia visual usando renders de inspección. Usar antes de dar por terminado cualquier asset y al auditar la biblioteca.
---

# visual-quality-assurance

## Objetivo
Detectar lo que las pruebas automáticas no ven: silueta, cara, proporción, huecos, rótulos, coherencia de estilo.

## Cuándo utilizarla
- Antes de entregar un asset nuevo o modificado.
- Después de cambiar un kit.
- Auditoría de coherencia de la biblioteca.

## Archivos que puede modificar
- Ninguno del asset (solo lectura); puede regenerar `docs/art/` con `tools/qa/contact_sheets.sh`

Nunca a mano: `registry.json`, `stats.json`, `qa.json`, `model.glb`, previews, `docs/ASSET_CATALOG.md`, `docs/art/`.

## Dependencias
- Skills: `asset-regression-testing`.
- Docs: `docs/ART_DIRECTION.md`, `docs/ASSET_QUALITY_STANDARDS.md` (Revisión visual), `docs/TESTING_GUIDELINES.md` (Pruebas visuales).

## Procedimiento
1. Renderizar con `tools/qa/studio.sh`: frente, perfil (`--yaw=90`), espalda (`--yaw=200`), cara (`--view=head`); vehículos `--cam=34`, `34b`, `side`.
2. **Abrir y mirar cada imagen.** Comparar con la referencia (`referencias/`) y con las hojas de `docs/art/`.
3. Recorrer la lista de revisión visual de `docs/ASSET_QUALITY_STANDARDS.md`.
4. Personajes: poses `walk`, `punch_right`, `drive_sit`, `crouch_idle`.
5. Repetir con `--light=game` y, dentro del juego, `--capture=<tag>`.
6. Anotar cada defecto con su causa probable (tabla de errores de `docs/MODELING_GUIDELINES.md`) y corregir o reportar.
7. Si cambió un kit: `tools/qa/contact_sheets.sh` y mirar todas las hojas.

## Convenciones técnicas
- Juzgar a tamaño de juego, no solo ampliado.
- Comparar siempre contra un vecino de la misma familia.

## Restricciones
- No aprobar sin haber mirado las imágenes.
- No aprobar por 'se parece a la referencia' si rompe el estilo del juego.

## Validaciones (revisión visual)
- Silueta, estilo, proporción, color, limpieza geométrica y legibilidad, según la biblia.

Render de inspección: `tools/qa/studio.sh <salida.png> --asset=<id> [opciones]`; abrir la imagen y mirarla.

## Pruebas automatizadas
`python3 tools/asset_pipeline/assetctl.py qa <id>` y `python3 tools/asset_pipeline/assetctl.py validate <id>` deben pasar antes de la revisión visual.

Detalle de cada prueba: `docs/TESTING_GUIDELINES.md`.

## Criterios de aceptación
- Lista de revisión completa sin defectos, o defectos reportados explícitamente.
- Para pasar a `approved`: `python3 tools/asset_pipeline/assetctl.py approve <id>`.

## Ejemplos de uso
- «Revisa las ratas»: familia completa, caras, tres poses, luz de juego; informe de defectos por variante.
