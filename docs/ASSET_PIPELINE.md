# Pipeline de assets

```
source/generator.gd ──(juego)──────────────▶ escena
        │
        └─ tools/export_assets.sh (Godot) ──▶ model.glb · preview.png · thumbnails/ · renders/ · stats.json
                                                  │  (re-importa el GLB en Godot para validarlo)
manifest.json (autor) + stats.json (generado) ──▶ assetctl.py registry ──▶ registry.json / registry.js ──▶ Asset Studio
                                                  └─ assetctl.py validate (QA)
```

Los personajes y vehículos no llevan geometría en su generador: llaman a un kit con una ficha del catálogo ([MODELING_GUIDELINES.md](MODELING_GUIDELINES.md)). Además de exportar y validar, cada asset tiene un informe de calidad (`qa.json`) y una línea base de regresión ([TESTING_GUIDELINES.md](TESTING_GUIDELINES.md)).

## Biblioteca

`asset-library/<categoría>/<id>/` con estos archivos:

| Archivo | Quién lo escribe | Contenido |
|---|---|---|
| `manifest.json` | Autor (o `assetctl.py`) | Metadatos de autoría |
| `asset.md` | Autor | Propósito, parámetros, decisiones, historial |
| `source/generator.gd` | Autor | Fuente procedural (`build(params)`) |
| `qa.json` | `assetctl.py qa` | Informe de calidad: resultado, errores, avisos y medidas (por variante) |
| `stats.json` | Exportador | Triángulos, superficies, dimensiones, AABB, colores, huesos, animaciones y resultado del re-import |
| `model.glb` | Exportador | glTF binario: sin colisiones, con StandardMaterial3D del color base |
| `preview.png`, `thumbnails/thumb-256.png`, `renders/*.png` | Exportador | Previews (iluminación `cinematic`, sin niebla) |
| `animations.tres` | Exportador (hook) | AnimationLibrary (solo animaciones) |
| `versions/<semver>/` | `assetctl.py approve/bump` | Instantánea completa de una versión aprobada |

Los assets procedurales no necesitan `model.blend`: la fuente es el generador. Un asset modelado a mano en Blender usaría `source.type: "blender"` con `model.blend` y exportaría a `model.glb` con Blender. ⚠️ Ese camino está documentado pero **aún no implementado** en el exportador.

## Manifiesto (`schema: 1`)

```json
{
	"schema": 1,
	"id": "bld-colonial-house-01",
	"name": "Casa colonial paramétrica",
	"category": "buildings",
	"description": "…",
	"status": "approved",
	"version": "1.0.0",
	"created": "2026-12-20",
	"modified": "2026-12-20",
	"source": {"type": "procedural-gdscript", "entry": "source/generator.gd", "files": ["source/generator.gd"]},
	"export": {"model": "model.glb", "preview": "preview.png", "params": {}},
	"dependencies": ["mat-lowpoly-faceted-01"],
	"systems": ["static-world", "collision"],
	"tags": ["casa", "colonial"]
}
```

- `source.files`: rutas relativas al asset o `res://…` (por ejemplo, el shader compartido).
- `export.params`: parámetros con los que se genera el preview y el GLB. `export.model: ""` significa sin GLB (materiales, animaciones).
- `variants` (familias): si el generador declara `VARIANT_COUNT > 1`, el manifiesto nombra cada variante en orden: `[{"index", "name", "title", "description"}]`, más claves propias de la familia (por ejemplo `weapon` y `ai` en las ratas). `validate` da error si la cantidad no coincide.
  - El exportador dibuja `renders/vNN-<nombre>.png` por variante y la hoja `renders/variants.png`, que pasa a ser el preview.
  - `assetctl.py search` y la galería encuentran las variantes por nombre, título y descripción.
  - Familias actuales: `chr-frog-office-01`, `chr-rat-zombie-01`, `chr-carabinero-01`, `prop-hand-objects-01` y `prop-rat-weapons-01`.
- **Sin metadatos duplicados**:
  - Polígonos, dimensiones, materiales, huesos y animaciones viven solo en `stats.json` (generado).
  - Las referencias en escenas, "usado por", las versiones y los problemas se calculan al armar el registro.

## Registro

`python3 tools/asset_pipeline/assetctl.py registry` escanea todos los manifiestos y escribe `asset-library/registry.json` (más `registry.js` para abrir la galería sin servidor). Cada entrada lleva:
- el manifiesto, `stats` y la información del GLB (leída del binario);
- `scene_refs`: cada `res://asset-library/...` encontrado en `.gd`, `.tscn` o `.tres`, con archivo y línea;
- `used_by`, `versions` e `issues` (resultado del validador).

Nunca se edita a mano.

## Estados y versiones

| Estado | Significado |
|---|---|
| `draft` | En trabajo. Puede romperse. |
| `review` | Listo para revisión (skill `visual-quality-assurance`); se puede usar en el juego para probarlo. |
| `approved` | Revisado. Su versión queda congelada en `versions/<v>/` y **no se sobrescribe**. |
| `deprecated` | No usar en contenido nuevo (`deprecated_reason`); el validador avisa si sigue en uso. |

Semver: **patch** = ajuste sin cambio visible de forma ni API; **minor** = cambio visual o parámetros nuevos compatibles; **major** = cambia la API de `build()`, la orientación, el pivote o la estructura (por ejemplo, el jugador v1 → v2 con esqueleto).

## Flujo de modificación segura

1. `assetctl.py search <texto>` / `show <id>`: localizar el ID.
2. Leer `source/` y mirar `preview.png` y `renders/`.
3. `assetctl.py where <id>`: listar todos los usos (escenas, scripts y otros assets).
4. `assetctl.py bump <id> --patch|--minor|--major`: archiva la versión aprobada en `versions/` y abre la nueva como `draft`.
5. Modificar el generador (y `asset.md`).
6. `assetctl.py export <id>` (o `tools/export_assets.sh <id>`): GLB, previews y stats. Luego `assetctl.py qa <id>`.
7. Revisar los PNG generados.
8. Compatibilidad: `assetctl.py validate <id>`, y probar en el juego cada uso de `where` (`$GODOT --path . -- --capture=<tag>`).
9. `assetctl.py status <id> review` → revisión → `assetctl.py approve <id>`: valida (con preview y exportación al día obligatorios), marca `approved`, guarda `versions/<v>/` y regenera el registro.
10. La versión anterior sigue en `versions/` y se puede comparar en la galería.

Este flujo se probó de punta a punta sobre una copia del repositorio (`fur-bench-01` 1.0.0 → 1.1.0).

## Validación (`assetctl.py validate [id…]`)

Código de salida 1 si hay errores.

| Chequeo | Nivel |
|---|---|
| Manifiesto ausente o inválido, campos faltantes, ID con formato, prefijo o carpeta incorrectos | error |
| ID duplicado | error (global) |
| Archivo fuente o entry faltante | error |
| `model.glb` faltante o inválido (magic, versión, JSON, sin mallas, primitivas sin material) | error |
| Godot no pudo re-importar el GLB o las dimensiones no coinciden con la fuente | error |
| Sin materiales | error |
| Escala fuera del rango de la categoría | error |
| Dependencia inexistente | error |
| Referencia rota `res://asset-library/...` en código | error (global) |
| `approved` sin instantánea en `versions/` | error |
| Falta `asset.md` | error si `approved`, aviso si no |
| Informe de calidad (`qa.json`) con errores | error |
| Informe de calidad ausente o desactualizado | aviso (bloquea `approve`) |
| Falta preview o thumbnails; stats ausente o desactualizado (fuente más nueva, otra versión) | aviso (bloquea `approve`) |
| Pivote: base fuera de y = 0 o centro desplazado en X/Z | aviso |
| Dependencia usada en código pero no declarada; dependencia deprecada; deprecado en uso | aviso |

Todos los chequeos se probaron sembrando cada problema en una copia del repositorio.

## Santiago Asset Studio

`tools/asset-studio/serve.sh` regenera el registro y sirve la galería en `http://localhost:8765/tools/asset-studio/`. También funciona abriendo `index.html` directo, porque lee `registry.js`. HTML, CSS y JS sin dependencias.

- Lista con miniaturas, filtro por categoría y estado, búsqueda por nombre, ID o tag, y "solo con problemas".
- Detalle: vistas renderizadas, metadatos técnicos, colores, validación del GLB, dependencias y "usado por" navegables, referencias con archivo y línea, versiones, problemas.
- Comparación de versiones con previews lado a lado y diferencias resaltadas. Enlace compartible: `#/asset/<id>/compare/<a>/<b>` (`actual` = versión en curso).

## Exportador (`tools/godot/asset_exporter.tscn`)

`$GODOT --path . res://tools/godot/asset_exporter.tscn -- --all | --asset=id1,id2`

Necesita ventana (renderiza previews; no funciona con `--headless`). Para cada asset:
1. Construye el generador y mide.
2. Exporta el GLB.
3. Lo re-importa con `GLTFDocument` y compara dimensiones.
4. Renderiza las vistas (`characters`/`animations`: front, side, back y three-quarter; el resto: three-quarter y front), más la hoja de poses si el generador define `preview_poses()`.
5. Escribe `stats.json`.

Si un generador no compila, lo reporta como error y sale con código 1.
