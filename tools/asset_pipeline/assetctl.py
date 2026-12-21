#!/usr/bin/env python3
"""Herramienta de la biblioteca de assets de Santiago Open World.

Sin dependencias externas (Python 3.9+). Comandos:

  search <texto>            busca por ID, nombre, tags y descripción
  show <id>                 manifiesto + stats + usos
  where <id>                dónde se usa (escenas, scripts y otros assets)
  new <categoría> <id> --name "Nombre"
                            crea la carpeta con manifest, asset.md y generador de plantilla
  bump <id> --patch|--minor|--major
                            guarda la versión aprobada en versions/ y abre una nueva (draft)
  status <id> <draft|review>
  approve <id>              valida, marca approved y guarda la instantánea en versions/<v>/
  deprecate <id> --reason "..."
  validate [id ...]         QA (código de salida 1 si hay errores)
  registry                  regenera asset-library/registry.json y registry.js
"""

import argparse
import datetime as dt
import json
import os
import re
import shutil
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LIBRARY = ROOT / "asset-library"
REGISTRY_JSON = LIBRARY / "registry.json"
REGISTRY_JS = LIBRARY / "registry.js"

CATEGORIES = {
    "buildings": ["bld"],
    "vehicles": ["veh"],
    "characters": ["chr", "rig"],
    "vegetation": ["veg"],
    "street-furniture": ["fur"],
    "props": ["prop"],
    "architecture-details": ["arch"],
    "materials": ["mat"],
    "decals": ["dec"],
    "animations": ["anim"],
}
STATUSES = ["draft", "review", "approved", "deprecated"]
REQUIRED = ["schema", "id", "name", "category", "description", "status", "version",
            "created", "modified", "source", "export", "dependencies", "systems"]
ID_RE = re.compile(r"^[a-z]+(-[a-z0-9]+)*-\d{2}$")
SEMVER_RE = re.compile(r"^\d+\.\d+\.\d+$")
# Rango plausible de la mayor dimensión (m) por categoría: detecta escalas erróneas.
SCALE_RANGE = {
    "buildings": (2.0, 140.0),
    "architecture-details": (0.2, 40.0),
    "vegetation": (0.05, 30.0),
    "street-furniture": (0.2, 8.0),
    "props": (0.05, 5.0),
    "characters": (1.2, 2.6),
    "animations": (1.2, 2.6),
    "vehicles": (1.0, 20.0),
}
# Categorías cuyos assets necesitan informe de calidad para aprobarse.
QA_CATEGORIES = ("characters", "vehicles", "props", "buildings", "architecture-details", "vegetation", "street-furniture")
BASELINE = ROOT / "tools" / "qa" / "baseline.json"
SNAPSHOT_FILES = ["manifest.json", "asset.md", "stats.json", "model.glb", "preview.png", "animations.tres"]
SNAPSHOT_DIRS = ["source", "renders", "thumbnails"]
REF_RE = re.compile(r"res://asset-library/([a-z0-9-]+)/([a-z0-9-]+)/")
CODE_GLOBS = ["**/*.gd", "**/*.tscn", "**/*.tres"]
SKIP_DIRS = {".godot", ".git", "versions", "node_modules"}


def today():
    return dt.date.today().isoformat()


def read_json(path):
    try:
        return json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return None


def write_json(path, data):
    Path(path).write_text(json.dumps(data, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")


# --- Descubrimiento -----------------------------------------------------------

def asset_dirs():
    for cat_dir in sorted(p for p in LIBRARY.iterdir() if p.is_dir()):
        for d in sorted(p for p in cat_dir.iterdir() if p.is_dir()):
            yield d


def load_assets():
    assets = []
    for d in asset_dirs():
        m = read_json(d / "manifest.json")
        assets.append({"dir": d, "manifest": m, "stats": read_json(d / "stats.json")})
    return assets


def find(assets, asset_id):
    for a in assets:
        if a["manifest"] and a["manifest"].get("id") == asset_id:
            return a
    sys.exit(f"No existe el asset '{asset_id}'. Probar: assetctl.py search <texto>")


def rel(path):
    return Path(path).relative_to(ROOT).as_posix()


def source_path(asset_dir, f):
    return ROOT / f[len("res://"):] if f.startswith("res://") else asset_dir / f


def code_files():
    for pattern in CODE_GLOBS:
        for p in ROOT.glob(pattern):
            if not SKIP_DIRS.intersection(p.relative_to(ROOT).parts):
                yield p


def scan_references():
    """{ruta_asset: [{file, line, from_asset}]} para todo res://asset-library/... en código."""
    refs = {}
    for f in code_files():
        try:
            lines = f.read_text(encoding="utf-8").splitlines()
        except (OSError, UnicodeDecodeError):
            continue
        r = rel(f)
        owner = None
        if r.startswith("asset-library/"):
            parts = r.split("/")
            owner = parts[2] if len(parts) > 2 else None
        for n, line in enumerate(lines, 1):
            for cat, aid in REF_RE.findall(line):
                refs.setdefault(f"{cat}/{aid}", []).append({"file": r, "line": n, "from_asset": owner})
    return refs


def list_versions(asset_dir):
    out = []
    vdir = asset_dir / "versions"
    if vdir.is_dir():
        for v in sorted((p for p in vdir.iterdir() if p.is_dir()), key=lambda p: semver_key(p.name)):
            m = read_json(v / "manifest.json") or {}
            out.append({
                "version": v.name,
                "status": m.get("status"),
                "modified": m.get("modified"),
                "preview": rel(v / "preview.png") if (v / "preview.png").exists() else None,
                "stats": read_json(v / "stats.json"),
                "manifest": m,
            })
    return out


def semver_key(v):
    try:
        return tuple(int(x) for x in v.split("."))
    except ValueError:
        return (0, 0, 0)


# --- GLB ------------------------------------------------------------------------

def inspect_glb(path):
    """Lee el encabezado y el JSON de un .glb. Devuelve (info, errores)."""
    errors = []
    try:
        data = Path(path).read_bytes()
    except OSError as e:
        return None, [f"no se pudo leer: {e}"]
    if len(data) < 20:
        return None, ["archivo demasiado corto"]
    magic, version, length = struct.unpack("<4sII", data[:12])
    if magic != b"glTF":
        return None, ["no es GLB (magic != glTF)"]
    if version != 2:
        errors.append(f"versión glTF {version} (se espera 2)")
    if length != len(data):
        errors.append(f"longitud declarada {length} != real {len(data)}")
    chunk_len, chunk_type = struct.unpack("<I4s", data[12:20])
    if chunk_type != b"JSON":
        return None, errors + ["primer chunk no es JSON"]
    try:
        gltf = json.loads(data[20:20 + chunk_len])
    except json.JSONDecodeError:
        return None, errors + ["JSON interno corrupto"]
    meshes = gltf.get("meshes", [])
    accessors = gltf.get("accessors", [])
    tris = 0
    prims_without_material = 0
    for mesh in meshes:
        for prim in mesh.get("primitives", []):
            if prim.get("mode", 4) == 4:
                acc = prim.get("indices", prim.get("attributes", {}).get("POSITION"))
                if acc is not None and acc < len(accessors):
                    tris += accessors[acc].get("count", 0) // 3
            if "material" not in prim:
                prims_without_material += 1
    if not meshes:
        errors.append("sin mallas")
    if prims_without_material:
        errors.append(f"{prims_without_material} primitivas sin material")
    info = {
        "bytes": len(data),
        "meshes": len(meshes),
        "materials": len(gltf.get("materials", [])),
        "triangles": tris,
        "skins": len(gltf.get("skins", [])),
        "animations": len(gltf.get("animations", [])),
        "nodes": len(gltf.get("nodes", [])),
    }
    return info, errors


# --- Validación -----------------------------------------------------------------

def validate(assets, refs, only=None):
    """{id_o_ruta: {"errors": [...], "warnings": [...]}} y lista de problemas globales."""
    results = {}
    global_issues = []
    ids = {}
    known_paths = set()
    for a in assets:
        m = a["manifest"]
        key = m.get("id") if m else rel(a["dir"])
        if m and m.get("id"):
            ids.setdefault(m["id"], []).append(rel(a["dir"]))
            known_paths.add(f"{a['dir'].parent.name}/{a['dir'].name}")
    for aid, dirs in ids.items():
        if len(dirs) > 1:
            global_issues.append(f"ID duplicado '{aid}' en {', '.join(dirs)}")

    # Referencias rotas en código.
    for path, uses in refs.items():
        if path not in known_paths and not (LIBRARY / path).is_dir():
            for u in uses:
                global_issues.append(f"referencia rota a asset-library/{path} en {u['file']}:{u['line']}")

    by_id = {a["manifest"]["id"]: a for a in assets if a["manifest"] and a["manifest"].get("id")}
    for a in assets:
        m, d, st = a["manifest"], a["dir"], a["stats"]
        # Con IDs duplicados se informa por ruta para no pisar resultados.
        key = m.get("id") if m and len(ids.get(m.get("id"), [])) == 1 else rel(d)
        if only and key not in only and (m or {}).get("id") not in only:
            continue
        err, warn = [], []
        results[key] = {"errors": err, "warnings": warn}
        if m is None:
            err.append("manifest.json ausente o JSON inválido")
            continue
        missing = [f for f in REQUIRED if f not in m]
        if missing:
            err.append("campos faltantes en manifest: " + ", ".join(missing))
        aid = m.get("id", "")
        cat = m.get("category", "")
        if aid != d.name:
            err.append(f"el ID '{aid}' no coincide con la carpeta '{d.name}'")
        if not ID_RE.match(aid):
            err.append(f"ID '{aid}' no cumple <prefijo>-<nombre>-<NN>")
        if cat not in CATEGORIES:
            err.append(f"categoría desconocida '{cat}'")
        else:
            if d.parent.name != cat:
                err.append(f"está en '{d.parent.name}/' pero su categoría es '{cat}'")
            if aid.split("-")[0] not in CATEGORIES[cat]:
                err.append(f"prefijo '{aid.split('-')[0]}' no válido para {cat} ({'/'.join(CATEGORIES[cat])})")
        if m.get("status") not in STATUSES:
            err.append(f"status inválido '{m.get('status')}'")
        if not SEMVER_RE.match(str(m.get("version", ""))):
            err.append(f"versión '{m.get('version')}' no es semver")

        # Fuentes.
        src = m.get("source", {})
        files = src.get("files", [])
        if not files:
            err.append("source.files vacío")
        for f in files:
            if not source_path(d, f).exists():
                err.append(f"archivo fuente faltante: {f}")
        entry = d / src.get("entry", "")
        if src.get("type") == "procedural-gdscript" and not entry.is_file():
            err.append(f"entry '{src.get('entry')}' no existe")

        # Variantes: familias con VARIANT_COUNT en el generador deben nombrar
        # cada variante en manifest.variants (índice, nombre, título, descripción).
        if entry.is_file():
            vc = re.search(r"^const VARIANT_COUNT\s*:?=\s*(\d+)", entry.read_text(encoding="utf-8"), re.M)
            n_named = len(m.get("variants", []))
            if vc and int(vc.group(1)) > 1 and n_named != int(vc.group(1)):
                err.append(f"VARIANT_COUNT = {vc.group(1)} pero manifest.variants nombra {n_named}")

        # Documentación.
        if not (d / "asset.md").exists():
            (err if m.get("status") == "approved" else warn).append("falta asset.md")

        # Exportación.
        exp = m.get("export", {})
        model = exp.get("model")
        if model:
            glb = d / model
            if not glb.exists():
                err.append(f"falta el modelo exportado {model} (correr tools/export_assets.sh {aid})")
            else:
                info, glb_errors = inspect_glb(glb)
                err.extend(f"GLB inválido: {e}" for e in glb_errors)
                if st and info and st.get("triangles") and info["triangles"] < 0.9 * st["triangles"]:
                    warn.append(f"GLB con {info['triangles']} triángulos vs {st['triangles']} del generador")
        preview = exp.get("preview", "preview.png")
        if not (d / preview).exists():
            warn.append("falta preview.png")
        if not list((d / "thumbnails").glob("*.png")):
            warn.append("faltan thumbnails")

        # Stats generados por Godot.
        if not st:
            warn.append("falta stats.json (asset nunca exportado)")
        else:
            if st.get("version") != m.get("version"):
                warn.append(f"stats.json es de la versión {st.get('version')}; re-exportar")
            newest_src = max((source_path(d, f).stat().st_mtime for f in files if source_path(d, f).exists()), default=0)
            if (d / "stats.json").stat().st_mtime < newest_src:
                warn.append("la fuente es más nueva que la exportación; re-exportar")
            gi = st.get("godot_import")
            if model and gi is not None and not gi.get("ok"):
                err.append(f"Godot no pudo re-importar el GLB: {gi}")
            if model and st.get("colors") == []:
                err.append("sin materiales (ninguna superficie con color)")
            dims = st.get("dimensions")
            if dims and cat in SCALE_RANGE:
                lo, hi = SCALE_RANGE[cat]
                ref = dims[1] if cat in ("characters", "animations") else max(dims)
                if not lo <= ref <= hi:
                    err.append(f"escala sospechosa: {ref} m fuera de [{lo}, {hi}] para {cat}")
            mn, mx = st.get("aabb_min"), st.get("aabb_max")
            if mn and mx and cat not in ("materials",):
                if abs(mn[1]) > 0.06:
                    warn.append(f"pivote: la base está en y = {mn[1]} (se espera 0)")
                for axis, name in ((0, "x"), (2, "z")):
                    center = (mn[axis] + mx[axis]) / 2
                    if abs(center) > 0.15 * (mx[axis] - mn[axis]) + 0.15:
                        warn.append(f"pivote descentrado en {name}: centro en {center:.2f} m")

        # Informe de calidad (tools/godot/asset_qa.gd → qa.json).
        qa = read_json(d / "qa.json") if (d / "qa.json").exists() else None
        needs_qa = cat in QA_CATEGORIES and not aid.startswith("rig-") and m.get("status") != "deprecated"
        if qa:
            err.extend(f"calidad: {e}" for e in qa.get("errors", []))
            newest = max((source_path(d, f).stat().st_mtime for f in files if source_path(d, f).exists()), default=0)
            if qa.get("version") != m.get("version") or (d / "qa.json").stat().st_mtime < newest:
                warn.append("informe de calidad desactualizado; correr: assetctl.py qa " + aid)
        elif needs_qa:
            warn.append("falta el informe de calidad (qa.json); correr: assetctl.py qa " + aid)

        # Dependencias.
        for dep in m.get("dependencies", []):
            if dep not in by_id:
                err.append(f"dependencia inexistente: {dep}")
            elif by_id[dep]["manifest"].get("status") == "deprecated":
                warn.append(f"depende de un asset deprecado: {dep}")
        my_path = f"{cat}/{aid}"
        for path, uses in refs.items():
            for u in uses:
                if u["from_asset"] == aid and path != my_path:
                    dep_id = path.split("/")[1]
                    if dep_id not in m.get("dependencies", []):
                        warn.append(f"usa {dep_id} ({u['file']}:{u['line']}) sin declararlo en dependencies")
        if m.get("status") == "deprecated" and any(u["from_asset"] != aid for u in refs.get(my_path, [])):
            warn.append("está deprecado pero sigue en uso")

        # Versiones.
        if m.get("status") == "approved" and not (d / "versions" / str(m.get("version"))).is_dir():
            err.append(f"approved sin instantánea en versions/{m.get('version')}/ (correr assetctl.py approve)")
    return results, global_issues


# --- Registro --------------------------------------------------------------------

def build_registry(assets, refs):
    results, global_issues = validate(assets, refs)
    entries = []
    used_by = {}
    for a in assets:
        m = a["manifest"]
        if m:
            for dep in m.get("dependencies", []):
                used_by.setdefault(dep, []).append(m["id"])
    for a in assets:
        m, d = a["manifest"], a["dir"]
        if not m:
            continue
        path = f"{m.get('category')}/{m.get('id')}"
        uses = [u for u in refs.get(path, []) if u["from_asset"] != m.get("id")]
        exp = m.get("export", {})
        model = d / exp["model"] if exp.get("model") else None
        glb_info = inspect_glb(model)[0] if model and model.exists() else None
        entries.append({
            **m,
            "path": rel(d),
            "files": {
                "model": rel(model) if model and model.exists() else None,
                "preview": rel(d / "preview.png") if (d / "preview.png").exists() else None,
                "thumbnail": rel(d / "thumbnails/thumb-256.png") if (d / "thumbnails/thumb-256.png").exists() else None,
                "renders": [rel(p) for p in sorted((d / "renders").glob("*.png"))] if (d / "renders").is_dir() else [],
                "doc": rel(d / "asset.md") if (d / "asset.md").exists() else None,
                "sources": [f if f.startswith("res://") else rel(d / f) for f in m.get("source", {}).get("files", [])],
            },
            "stats": a["stats"],
            "glb": glb_info,
            "scene_refs": uses,
            "used_by": sorted(set(used_by.get(m["id"], []))),
            "versions": list_versions(d),
            "issues": results.get(m["id"], {"errors": [], "warnings": []}),
        })
    return {
        "generated_at": dt.datetime.now().isoformat(timespec="seconds"),
        "generator": "tools/asset_pipeline/assetctl.py",
        "categories": list(CATEGORIES),
        "statuses": STATUSES,
        "global_issues": global_issues,
        "assets": entries,
    }


def cmd_registry(_args):
    assets = load_assets()
    reg = build_registry(assets, scan_references())
    write_json(REGISTRY_JSON, reg)
    REGISTRY_JS.write_text(
        "// Generado por tools/asset_pipeline/assetctl.py registry. NO EDITAR.\n"
        "window.ASSET_REGISTRY = " + json.dumps(reg, ensure_ascii=False) + ";\n", encoding="utf-8")
    n_err = sum(len(e["issues"]["errors"]) for e in reg["assets"]) + len(reg["global_issues"])
    print(f"registro: {len(reg['assets'])} assets, {n_err} errores -> {rel(REGISTRY_JSON)}, {rel(REGISTRY_JS)}")


# --- Comandos ------------------------------------------------------------------

def cmd_validate(args):
    assets = load_assets()
    results, global_issues = validate(assets, scan_references(), set(args.ids) or None)
    n_err = n_warn = 0
    for g in global_issues:
        print(f"ERROR  (global) {g}")
        n_err += 1
    for key, r in sorted(results.items()):
        for e in r["errors"]:
            print(f"ERROR  {key}: {e}")
        for w in r["warnings"]:
            print(f"aviso  {key}: {w}")
        n_err += len(r["errors"])
        n_warn += len(r["warnings"])
        if not r["errors"] and not r["warnings"]:
            print(f"ok     {key}")
    print(f"\n{len(results)} assets, {n_err} errores, {n_warn} avisos")
    return 1 if n_err else 0


def cmd_search(args):
    q = args.text.lower()
    for a in load_assets():
        m = a["manifest"] or {}
        hay = " ".join([m.get("id", ""), m.get("name", ""), m.get("description", ""), " ".join(m.get("tags", []))]).lower()
        if q in hay:
            print(f"{m['id']:32} {m.get('status', ''):10} v{m.get('version', ''):8} {m.get('name', '')}")
        # Variantes de una familia: se encuentran por nombre, título o descripción.
        for v in m.get("variants", []):
            vh = " ".join(str(v.get(k, "")) for k in ("name", "title", "description")).lower()
            if q in vh and q not in hay:
                print(f"{m['id'] + ' #' + str(v.get('index')):32} {'variante':10} {'':9} {v.get('title', '')} ({v.get('name', '')})")


def cmd_show(args):
    a = find(load_assets(), args.id)
    print(json.dumps({"manifest": a["manifest"], "stats": a["stats"]}, ensure_ascii=False, indent=2))
    cmd_where(args)


def cmd_where(args):
    assets = load_assets()
    a = find(assets, args.id)
    path = f"{a['manifest']['category']}/{args.id}"
    uses = [u for u in scan_references().get(path, []) if u["from_asset"] != args.id]
    deps_of = [b["manifest"]["id"] for b in assets if b["manifest"] and args.id in b["manifest"].get("dependencies", [])]
    print(f"Usos de {args.id}:")
    for u in uses:
        print(f"  {u['file']}:{u['line']}" + (f"  (asset {u['from_asset']})" if u["from_asset"] else ""))
    if not uses:
        print("  (sin referencias en código)")
    if deps_of:
        print("Declarado como dependencia por: " + ", ".join(deps_of))


TEMPLATE_GEN = '''extends RefCounted
## {name}. Origen en el centro de la base; frente hacia +Z.

const LP := preload("res://scripts/lowpoly.gd")

const DEFAULTS := {{
	"color": "#cccccc",
}}


static func build(params := {{}}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "{node}"
	LP.box(root, Vector3(1, 1, 1), Vector3(0, 0.5, 0), LP.mat(LP.col(p.color)))
	return root
'''


def cmd_new(args):
    cat, aid = args.category, args.id
    if cat not in CATEGORIES:
        sys.exit(f"Categoría inválida. Opciones: {', '.join(CATEGORIES)}")
    if not ID_RE.match(aid) or aid.split("-")[0] not in CATEGORIES[cat]:
        sys.exit(f"ID inválido: usar {'/'.join(CATEGORIES[cat])}-<nombre>-<NN>")
    if any(m and m.get("id") == aid for m in (a["manifest"] for a in load_assets())):
        sys.exit(f"Ya existe {aid}")
    d = LIBRARY / cat / aid
    (d / "source").mkdir(parents=True)
    node = "".join(w.capitalize() for w in aid.split("-")[1:-1])
    (d / "source/generator.gd").write_text(TEMPLATE_GEN.format(name=args.name, node=node), encoding="utf-8")
    write_json(d / "manifest.json", {
        "schema": 1, "id": aid, "name": args.name, "category": cat, "description": "",
        "status": "draft", "version": "0.1.0", "created": today(), "modified": today(),
        "source": {"type": "procedural-gdscript", "entry": "source/generator.gd", "files": ["source/generator.gd"]},
        "export": {"model": "model.glb", "preview": "preview.png", "params": {}},
        "dependencies": ["mat-lowpoly-faceted-01"], "systems": [], "tags": [],
    })
    (d / "asset.md").write_text(f"# {args.name} (`{aid}`)\n\nDescripción pendiente.\n\n"
                                f"## Historial\n\n- 0.1.0 ({today()}): creado.\n", encoding="utf-8")
    print(f"Creado {rel(d)}. Siguiente: implementar source/generator.gd y correr tools/export_assets.sh {aid}")


def snapshot(a, force=False):
    d, m = a["dir"], a["manifest"]
    target = d / "versions" / m["version"]
    if target.exists():
        if not force:
            sys.exit(f"versions/{m['version']}/ ya existe: una versión aprobada no se sobrescribe (usar bump)")
        shutil.rmtree(target)
    target.mkdir(parents=True)
    # El editor de Godot no debe importar ni escanear versiones archivadas.
    (d / "versions" / ".gdignore").touch()
    for f in SNAPSHOT_FILES:
        if (d / f).exists():
            shutil.copy2(d / f, target / f)
    for sub in SNAPSHOT_DIRS:
        if (d / sub).is_dir():
            shutil.copytree(d / sub, target / sub)
    print(f"instantánea guardada en {rel(target)}")


def cmd_bump(args):
    a = find(load_assets(), args.id)
    m = a["manifest"]
    archived = m["status"] == "approved"
    if archived and not (a["dir"] / "versions" / m["version"]).exists():
        snapshot(a)
    major, minor, patch = semver_key(m["version"])
    if args.major:
        new = f"{major + 1}.0.0"
    elif args.minor:
        new = f"{major}.{minor + 1}.0"
    else:
        new = f"{major}.{minor}.{patch + 1}"
    m.update(version=new, status="draft", modified=today())
    write_json(a["dir"] / "manifest.json", m)
    note = ("La versión aprobada queda en versions/." if archived
            else f"La versión anterior no estaba aprobada: no se archiva (registrar el cambio en asset.md).")
    print(f"{args.id}: {'.'.join(map(str, (major, minor, patch)))} -> {new} (draft). {note} Usos a revisar:")
    cmd_where(args)


def cmd_status(args):
    a = find(load_assets(), args.id)
    if args.status not in ("draft", "review"):
        sys.exit("Usar approve / deprecate para esos estados")
    a["manifest"].update(status=args.status, modified=today())
    write_json(a["dir"] / "manifest.json", a["manifest"])
    print(f"{args.id}: {args.status}")


# Avisos que también bloquean la aprobación (previews y exportación al día).
APPROVAL_BLOCKERS = ("falta preview", "faltan thumbnails", "falta stats.json", "re-exportar", "informe de calidad")


def cmd_approve(args):
    assets = load_assets()
    a = find(assets, args.id)
    target = a["dir"] / "versions" / a["manifest"]["version"]
    if target.exists():
        print(f"versions/{a['manifest']['version']}/ ya existe: una versión aprobada no se sobrescribe. "
              f"Usar: assetctl.py bump {args.id} --patch|--minor|--major")
        return 1
    results, global_issues = validate(assets, scan_references(), {args.id})
    r = results.get(args.id, {"errors": [], "warnings": []})
    errs = r["errors"] + [g for g in global_issues if args.id in g]
    errs += [w for w in r["warnings"] if any(b in w for b in APPROVAL_BLOCKERS)]
    # La falta de instantánea es justamente lo que approve resuelve.
    errs = [e for e in errs if "sin instantánea" not in e]
    if errs:
        print("No se puede aprobar:\n  " + "\n  ".join(errs))
        return 1
    a["manifest"].update(status="approved", modified=today())
    write_json(a["dir"] / "manifest.json", a["manifest"])
    snapshot(a)
    cmd_registry(args)
    return 0


def cmd_deprecate(args):
    a = find(load_assets(), args.id)
    a["manifest"].update(status="deprecated", modified=today(), deprecated_reason=args.reason)
    write_json(a["dir"] / "manifest.json", a["manifest"])
    print(f"{args.id}: deprecated")
    cmd_where(args)


def godot_bin():
    g = os.environ.get("GODOT") or str(Path.home() / "Applications/Godot_4.3.app/Contents/MacOS/Godot")
    if not Path(g).exists():
        sys.exit("No se encontró Godot. Definir GODOT=/ruta/a/Godot (Godot 4.3).")
    return g


def run_godot(godot_args, done_marker, timeout=600):
    """Corre Godot con ventana y lo termina cuando aparece `done_marker` en la salida
    (Godot a veces no sale solo tras renderizar). Devuelve las líneas de salida."""
    import subprocess, tempfile, time
    # Candado compartido con tools/qa/godot_lock.sh: una sola instancia de Godot a la vez.
    # La espera es por orden de llegada (turnos en stgo-godot.queue, igual que godot_lock.sh).
    lock = Path(os.environ.get("TMPDIR", "/tmp")) / "stgo-godot.lock"
    queue = Path(os.environ.get("TMPDIR", "/tmp")) / "stgo-godot.queue"
    queue.mkdir(exist_ok=True)
    ticket = queue / f"{int(time.time())}-{os.getpid():07d}"
    try:
        while True:
            for t in queue.iterdir():
                try:
                    os.kill(int(t.name.rsplit("-", 1)[1]), 0)
                except (OSError, ValueError, IndexError):
                    t.unlink(missing_ok=True)
            ticket.touch()
            if min(t.name for t in queue.iterdir()) == ticket.name:
                try:
                    lock.mkdir()
                    break
                except FileExistsError:
                    try:
                        if time.time() - lock.stat().st_mtime > 1200:
                            lock.rmdir()
                    except OSError:
                        pass
            time.sleep(2)
    finally:
        ticket.unlink(missing_ok=True)
    try:
        return _run_godot_locked(godot_args, done_marker, timeout)
    finally:
        try:
            lock.rmdir()
        except OSError:
            pass


def _run_godot_locked(godot_args, done_marker, timeout):
    import subprocess, tempfile, time
    with tempfile.NamedTemporaryFile("w+", suffix=".log", delete=False) as log:
        proc = subprocess.Popen([godot_bin(), "--path", str(ROOT), *godot_args], stdout=log, stderr=subprocess.STDOUT)
        start = time.time()
        text = ""
        while time.time() - start < timeout:
            time.sleep(1.0)
            text = Path(log.name).read_text(errors="replace")
            if done_marker in text or proc.poll() is not None:
                break
        if proc.poll() is None:
            proc.terminate()
        text = Path(log.name).read_text(errors="replace")
    os.unlink(log.name)
    return [re.sub(r"\x1b\[[0-9;]*m", "", l) for l in text.splitlines()]


def cmd_export(args):
    """Exporta GLB, previews y stats con Godot y regenera el registro."""
    target = ["--all"] if not args.ids else ["--asset=" + ",".join(args.ids)]
    lines = run_godot(["res://tools/godot/asset_exporter.tscn", "--", *target], "assets procesados", timeout=1200)
    shown = [l for l in lines if l.startswith("[exporter]") or "SCRIPT ERROR" in l or "Parse Error" in l]
    print("\n".join(shown))
    cmd_registry(args)
    done = [l for l in shown if "assets procesados" in l]
    return 0 if done and ", 0 errores" in done[-1] else 1


def cmd_drive(_args):
    """Conduce cada vehículo del catálogo: reposo, aceleración, giro, frenado y reversa."""
    lines = run_godot(["--script", "tools/godot/vehicle_drive_test.gd"], "vehículos probados")
    shown = [l for l in lines if l.startswith("[drive]") or l.strip().startswith("ERROR ") or "SCRIPT ERROR" in l or "Parse Error" in l]
    print("\n".join(shown))
    done = [l for l in shown if "vehículos probados" in l]
    return 0 if done and ", 0 con fallas" in done[-1] else 1


def cmd_qa(args):
    """Corre el control de calidad en Godot y escribe qa.json en cada asset."""
    target = ["--all"] if not args.ids else ["--asset=" + ",".join(args.ids)]
    lines = run_godot(["--script", "tools/godot/asset_qa.gd", "--", *target], "assets revisados")
    shown = [l for l in lines if l.startswith("[qa]") or l.strip().startswith(("ERROR ", "aviso ")) or "SCRIPT ERROR" in l or "Parse Error" in l]
    print("\n".join(shown))
    summary = [l for l in shown if "assets revisados" in l]
    if not summary:
        print("El control de calidad no terminó (revisar errores de script).")
        return 1
    return 0 if ", 0 con errores" in summary[-1] else 1


def fingerprint(a):
    """Medidas estables de un asset para las pruebas de regresión."""
    st = a.get("stats") or {}
    qa = read_json(a["dir"] / "qa.json") if (a["dir"] / "qa.json").exists() else {}
    met = qa.get("metrics", {})
    variants = met.get("variants", [met] if met else [])
    fp = {"version": a["manifest"].get("version"), "triangles": st.get("triangles"), "surfaces": st.get("surfaces"),
          "dimensions": st.get("dimensions"), "bones": len(st.get("bones", [])) or None}
    if variants:
        fp["variants"] = [{k: v.get(k) for k in ("triangles", "surfaces", "dimensions", "height", "seated_height", "track", "wheelbase")
                           if v.get(k) is not None} for v in variants]
    return fp


def cmd_baseline(args):
    """Guarda la línea base (medidas actuales) para las pruebas de regresión."""
    assets = [a for a in load_assets() if a["manifest"].get("status") != "deprecated"]
    data = read_json(BASELINE) if BASELINE.exists() else {}
    for a in assets:
        if not args.ids or a["manifest"]["id"] in args.ids:
            data[a["manifest"]["id"]] = fingerprint(a)
    BASELINE.parent.mkdir(parents=True, exist_ok=True)
    write_json(BASELINE, dict(sorted(data.items())))
    print(f"línea base: {len(data)} assets -> {rel(BASELINE)}")


def diff_values(name, old, new, out):
    if old is None or new is None:
        if old != new:
            out.append(f"{name}: {old} -> {new}")
    elif isinstance(old, list) and isinstance(new, list) and all(isinstance(x, (int, float)) for x in old + new):
        if len(old) != len(new) or any(abs(o - n) > max(0.03, 0.02 * abs(o)) for o, n in zip(old, new)):
            out.append(f"{name}: {old} -> {new}")
    elif name == "triangles":
        if abs(old - new) > 0.05 * max(old, 1):
            out.append(f"triángulos: {old} -> {new} ({(new - old) / max(old, 1):+.0%})")
    elif isinstance(old, float) or isinstance(new, float):
        if abs(old - new) > max(0.02, 0.02 * abs(old)):
            out.append(f"{name}: {old} -> {new}")
    elif old != new:
        out.append(f"{name}: {old} -> {new}")


def cmd_regress(args):
    """Compara las medidas actuales con la línea base. Código 1 si algo cambió sin
    que se haya actualizado la línea base (assetctl.py baseline <id>)."""
    if not BASELINE.exists():
        print("No hay línea base. Crear con: assetctl.py baseline")
        return 1
    base = read_json(BASELINE)
    current = {a["manifest"]["id"]: a for a in load_assets()}
    failed = 0
    for aid, old in base.items():
        if args.ids and aid not in args.ids:
            continue
        a = current.get(aid)
        if a is None or a["manifest"].get("status") == "deprecated":
            print(f"CAMBIO {aid}: ya no existe o fue deprecado (quitar de la línea base con: assetctl.py baseline --prune)")
            failed += 1
            continue
        new = fingerprint(a)
        diffs = []
        for k in ("triangles", "surfaces", "dimensions", "bones"):
            diff_values(k, old.get(k), new.get(k), diffs)
        ov, nv = old.get("variants", []), new.get("variants", [])
        if len(ov) != len(nv):
            diffs.append(f"variantes: {len(ov)} -> {len(nv)}")
        for i, (o, n) in enumerate(zip(ov, nv)):
            for k in sorted(set(o) | set(n)):
                diff_values(f"variante {i} {k}" if len(ov) > 1 else k, o.get(k), n.get(k), diffs)
        if diffs:
            failed += 1
            print(f"CAMBIO {aid}:\n  " + "\n  ".join(diffs))
    new_ids = sorted(set(i for i, a in current.items() if a["manifest"].get("status") != "deprecated") - set(base))
    for aid in new_ids:
        print(f"nuevo  {aid}: sin línea base (agregar con: assetctl.py baseline {aid})")
    print(f"regresión: {len(base)} assets comparados, {failed} con cambios")
    return 1 if failed else 0


def cmd_catalog(_args):
    """Escribe docs/ASSET_CATALOG.md a partir de los manifiestos, stats e informes."""
    assets = load_assets()
    refs = scan_references()
    lines = ["# Catálogo de assets", "",
             "Generado con `python3 tools/asset_pipeline/assetctl.py catalog`. **No editar a mano.**",
             "Galería con imágenes: `tools/asset-studio/serve.sh`. Hojas de contacto: `docs/art/`.", ""]
    by_cat = {}
    for a in assets:
        by_cat.setdefault(a["manifest"]["category"], []).append(a)
    for cat in sorted(by_cat):
        lines += [f"## {cat}", "", "| ID | Nombre | Estado | Versión | Triángulos | Draw calls | Tamaño (m) | Calidad | Depende de | Usado en |", "|---|---|---|---|---|---|---|---|---|---|"]
        for a in sorted(by_cat[cat], key=lambda x: x["manifest"]["id"]):
            m, st = a["manifest"], a.get("stats") or {}
            qa = read_json(a["dir"] / "qa.json") if (a["dir"] / "qa.json").exists() else None
            met = (qa or {}).get("metrics", {})
            nvar = len(met.get("variants", []))
            quality = "—" if qa is None else ("pasa" if qa.get("result") == "pass" else "FALLA")
            if nvar:
                quality += f" ({nvar} variantes)"
            used = sorted({u["file"] for u in refs.get(f"{cat}/{m['id']}", []) if not u.get("from_asset")})
            dims = st.get("dimensions")
            lines.append(f"| `{m['id']}` | {m['name']} | {m['status']} | {m['version']} | {st.get('triangles', '—')} | {st.get('surfaces', '—')} | "
                         f"{' × '.join(str(d) for d in dims) if dims else '—'} | {quality} | {', '.join(m.get('dependencies', [])) or '—'} | {', '.join(used) or '—'} |")
        lines.append("")
    (ROOT / "docs" / "ASSET_CATALOG.md").write_text("\n".join(lines), encoding="utf-8")
    print(f"catálogo: {len(assets)} assets -> docs/ASSET_CATALOG.md")


def cmd_baseline_prune(args):
    base = read_json(BASELINE)
    live = {a["manifest"]["id"] for a in load_assets() if a["manifest"].get("status") != "deprecated"}
    write_json(BASELINE, {k: v for k, v in sorted(base.items()) if k in live})


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("search"); s.add_argument("text"); s.set_defaults(fn=cmd_search)
    s = sub.add_parser("show"); s.add_argument("id"); s.set_defaults(fn=cmd_show)
    s = sub.add_parser("where"); s.add_argument("id"); s.set_defaults(fn=cmd_where)
    s = sub.add_parser("new"); s.add_argument("category"); s.add_argument("id"); s.add_argument("--name", required=True)
    s.set_defaults(fn=cmd_new)
    s = sub.add_parser("bump"); s.add_argument("id")
    g = s.add_mutually_exclusive_group(); g.add_argument("--major", action="store_true"); g.add_argument("--minor", action="store_true")
    g.add_argument("--patch", action="store_true"); s.set_defaults(fn=cmd_bump)
    s = sub.add_parser("status"); s.add_argument("id"); s.add_argument("status"); s.set_defaults(fn=cmd_status)
    s = sub.add_parser("approve"); s.add_argument("id"); s.set_defaults(fn=cmd_approve)
    s = sub.add_parser("deprecate"); s.add_argument("id"); s.add_argument("--reason", required=True)
    s.set_defaults(fn=cmd_deprecate)
    s = sub.add_parser("validate"); s.add_argument("ids", nargs="*"); s.set_defaults(fn=cmd_validate)
    s = sub.add_parser("registry"); s.set_defaults(fn=cmd_registry)
    s = sub.add_parser("catalog", help="escribir docs/ASSET_CATALOG.md"); s.set_defaults(fn=cmd_catalog)
    s = sub.add_parser("export", help="GLB + previews + stats (Godot)"); s.add_argument("ids", nargs="*"); s.set_defaults(fn=cmd_export)
    s = sub.add_parser("drive", help="prueba de conducción de todos los vehículos"); s.set_defaults(fn=cmd_drive)
    s = sub.add_parser("qa", help="control de calidad en Godot (escribe qa.json)"); s.add_argument("ids", nargs="*"); s.set_defaults(fn=cmd_qa)
    s = sub.add_parser("baseline", help="guardar la línea base de regresión"); s.add_argument("ids", nargs="*")
    s.add_argument("--prune", action="store_true"); s.set_defaults(fn=lambda a: cmd_baseline_prune(a) if a.prune else cmd_baseline(a))
    s = sub.add_parser("regress", help="comparar con la línea base"); s.add_argument("ids", nargs="*"); s.set_defaults(fn=cmd_regress)
    args = p.parse_args()
    sys.exit(args.fn(args) or 0)


if __name__ == "__main__":
    main()
