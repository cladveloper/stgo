#!/usr/bin/env python3
"""
Extrae del caché crudo de OSM (data/osm/santiago_centro_raw.json) los polígonos
reales del Barrio Cívico de Santiago (La Moneda, plazas, espejos de agua, prados
y huellas de edificios) en coordenadas locales del juego (x = Este, z = Sur),
con la misma proyección que tools/osm/fetch_santiago_centro.py.

Zonas (`REGIONS`):
  civico        -> data/osm/barrio_civico.json   (scripts/world/civic_district_builder.gd)
  plaza_armas   -> data/osm/plaza_de_armas.json  (scripts/world/plaza_de_armas_builder.gd)
Uso: python3 tools/osm/extract_barrio_civico.py [zona …]   (sin argumentos: todas)

Atribución: Datos geográficos © OpenStreetMap contributors (ODbL).
"""

import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RAW_PATH = ROOT / "data" / "osm" / "santiago_centro_raw.json"

ORIGIN_LAT = -33.4407
ORIGIN_LON = -70.6533
METERS_PER_DEG_LAT = 110913.0
METERS_PER_DEG_LON = 111320.0 * math.cos(math.radians(ORIGIN_LAT))

# Zonas: recuadro (local x0, x1, z0, z1), elementos singulares (OSM id -> clave
# del constructor), huellas que no se emiten como edificios y archivo de salida.
REGIONS = {
    "civico": {
        "box": (-300.0, 160.0, -32.0, 480.0),
        "features": {
            ("relation", 394238): "la_moneda",
            ("relation", 9813636): "plaza_constitucion",
            ("relation", 3898442): "plaza_ciudadania",
            ("relation", 3899757): "ovalo_bicentenario",
            ("relation", 10404880): "patio_naranjos",
            ("relation", 10404882): "patio_canones",
            ("way", 25018684): "universidad_de_chile",
            ("way", 462866500): "torre_entel",
            ("way", 819990863): "torre_entel_base",
        },
        "skip_buildings": {("relation", 394238), ("way", 462866500)},
        "out": ROOT / "data" / "osm" / "barrio_civico.json",
    },
    "plaza_armas": {
        "box": (90.0, 430.0, -500.0, -175.0),
        "features": {
            ("relation", 10272414): "plaza_armas",
            ("relation", 17172819): "catedral",
            ("relation", 15585355): "palacio_arzobispal",
            ("way", 24964133): "correo_central",
            ("relation", 10074053): "museo_historico",
            ("way", 24964134): "municipalidad",
            ("way", 1153214969): "portal_fernandez_concha",
            ("relation", 10250108): "edificio_plaza_armas",
            ("way", 293606777): "odeon",
            ("way", 1189790879): "portal_bulnes_galeria",
        },
        "skip_buildings": set(),
        "out": ROOT / "data" / "osm" / "plaza_de_armas.json",
    },
}


def to_local(lat, lon):
    return ((lon - ORIGIN_LON) * METERS_PER_DEG_LON, -(lat - ORIGIN_LAT) * METERS_PER_DEG_LAT)


def area(poly):
    a = 0.0
    for i in range(len(poly)):
        x0, z0 = poly[i]
        x1, z1 = poly[(i + 1) % len(poly)]
        a += x0 * z1 - x1 * z0
    return a * 0.5


def centroid(poly):
    xs = [p[0] for p in poly]
    zs = [p[1] for p in poly]
    return (sum(xs) / len(xs), sum(zs) / len(zs))


def min_area_rect(poly):
    best = None
    n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        ang = math.atan2(b[1] - a[1], b[0] - a[0])
        c, s = math.cos(-ang), math.sin(-ang)
        r = [(p[0] * c - p[1] * s, p[0] * s + p[1] * c) for p in poly]
        xs = [p[0] for p in r]
        ys = [p[1] for p in r]
        ar = (max(xs) - min(xs)) * (max(ys) - min(ys))
        if best is None or ar < best[0]:
            cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
            C, S = math.cos(ang), math.sin(ang)
            best = (ar, (cx * C - cy * S, cx * S + cy * C), max(xs) - min(xs), max(ys) - min(ys), ang)
    _, ctr, w, d, ang = best
    # Ángulo de rotación Y de Godot que alinea el eje local X con el lado `w`.
    rot_y = -math.degrees(ang)
    # Normalizar a (-45, 45] intercambiando lados para que el eje X quede ~Este.
    while rot_y > 45.0:
        rot_y -= 90.0
        w, d = d, w
    while rot_y <= -45.0:
        rot_y += 90.0
        w, d = d, w
    return {"center": [round(ctr[0], 3), round(ctr[1], 3)], "size": [round(w, 3), round(d, 3)], "rot_y": round(rot_y, 3)}


def clean(poly, eps=0.05):
    out = []
    for p in poly:
        if not out or math.dist(out[-1], p) > eps:
            out.append(p)
    if len(out) > 1 and math.dist(out[0], out[-1]) <= eps:
        out.pop()
    # Orientación antihoraria en (x, z) → área positiva.
    if area(out) < 0:
        out.reverse()
    return [[round(x, 3), round(z, 3)] for x, z in out]


def ring_from_ways(way_ids, ways, nodes):
    """Une ways (outer) en un anillo cerrado."""
    segs = [list(ways[w]["nodes"]) for w in way_ids if w in ways]
    if not segs:
        return []
    ring = segs.pop(0)
    while segs:
        for i, s in enumerate(segs):
            if s[0] == ring[-1]:
                ring += s[1:]
            elif s[-1] == ring[-1]:
                ring += list(reversed(s))[1:]
            elif s[-1] == ring[0]:
                ring = s[:-1] + ring
            elif s[0] == ring[0]:
                ring = list(reversed(s))[:-1] + ring
            else:
                continue
            segs.pop(i)
            break
        else:
            break
    return [nodes[n] for n in ring if n in nodes]


def main():
    import sys
    raw = json.loads(RAW_PATH.read_text())
    names = sys.argv[1:] or list(REGIONS)
    for name in names:
        extract(raw, name, REGIONS[name])


def extract(raw, region_name, region):
    BOX = region["box"]
    FEATURES = region["features"]

    def inside_box(c):
        return BOX[0] < c[0] < BOX[1] and BOX[2] < c[1] < BOX[3]

    nodes, ways, rels = {}, {}, []
    for e in raw["elements"]:
        if e["type"] == "node":
            nodes[e["id"]] = to_local(e["lat"], e["lon"])
        elif e["type"] == "way":
            ways[e["id"]] = e
        else:
            rels.append(e)

    out = {
        "attribution": "© OpenStreetMap contributors (ODbL)",
        "source": "data/osm/santiago_centro_raw.json",
        "features": {},
        "buildings": [],
        "grass": [],
        "water": [],
        "gardens": [],
    }

    def emit_feature(key, poly, tags, osm):
        poly = clean(poly)
        out["features"][key] = {"osm": osm, "name": tags.get("name", ""), "polygon": poly, "obb": min_area_rect(poly)}

    rel_polys = {}
    for r in rels:
        outer = [m["ref"] for m in r["members"] if m["type"] == "way" and m.get("role") in ("outer", "")]
        poly = ring_from_ways(outer, ways, nodes)
        if len(poly) >= 3:
            rel_polys[r["id"]] = (poly, r.get("tags", {}))
        key = FEATURES.get(("relation", r["id"]))
        if key and len(poly) >= 3:
            emit_feature(key, poly, r.get("tags", {}), "relation/%d" % r["id"])

    candidates = []
    for wid, w in ways.items():
        tg = w.get("tags", {})
        if not tg:
            continue
        poly = [nodes[n] for n in w["nodes"] if n in nodes]
        if len(poly) < 4 or w["nodes"][0] != w["nodes"][-1]:
            continue
        poly = clean(poly)
        c = centroid(poly)
        key = FEATURES.get(("way", wid))
        if key:
            emit_feature(key, poly, tg, "way/%d" % wid)
        if not inside_box(c):
            continue
        rec = {"osm": "way/%d" % wid, "polygon": poly, "obb": min_area_rect(poly), "area": round(abs(area(poly)), 1)}
        if tg.get("natural") == "water" or tg.get("amenity") == "fountain":
            rec["name"] = tg.get("name", "")
            out["water"].append(rec)
        elif tg.get("landuse") == "grass":
            out["grass"].append(rec)
        elif tg.get("leisure") == "garden":
            out["gardens"].append(rec)
        elif "building" in tg and tg.get("building") not in ("roof", "bridge") and ("way", wid) not in region["skip_buildings"]:
            rec.update(_building_meta(tg))
            candidates.append(rec)
    for rid, (poly, tg) in rel_polys.items():
        if ("relation", rid) in region["skip_buildings"] or "building" not in tg:
            continue
        poly = clean(poly)
        c = centroid(poly)
        if not inside_box(c):
            continue
        rec = {"osm": "relation/%d" % rid, "polygon": poly, "obb": min_area_rect(poly), "area": round(abs(area(poly)), 1)}
        rec.update(_building_meta(tg))
        candidates.append(rec)

    # Elementos puntuales reales: estatuas, mástiles, accesos del CCLM, cañones,
    # luminarias, bancas, árboles y accesos de estacionamientos.
    for e in raw["elements"]:
        if e["type"] != "node" or "tags" not in e:
            continue
        x, z = nodes[e["id"]]
        if not inside_box((x, z)):
            continue
        t = e["tags"]
        kind = ""
        if t.get("man_made") == "flagpole":
            kind = "flagpole"
        elif t.get("memorial") == "statue" or t.get("artwork_type") == "statue":
            kind = "statue"
        elif t.get("memorial") == "cannon":
            kind = "cannon"
        elif t.get("artwork_type") == "sculpture":
            kind = "sculpture"
        elif t.get("man_made") == "obelisk":
            kind = "obelisk"
        elif "entrance" in t:
            kind = "entrance_underground" if t.get("level") == "-1" else "entrance"
        elif t.get("amenity") == "parking_entrance":
            kind = "parking_entrance"
        elif t.get("railway") == "subway_entrance":
            kind = "subway_entrance"
        elif t.get("highway") == "street_lamp":
            kind = "street_lamp"
        elif t.get("amenity") == "bench":
            kind = "bench"
        elif t.get("natural") == "tree":
            kind = "tree"
        if not kind:
            continue
        rec = {"kind": kind, "pos": [round(x, 3), round(z, 3)], "name": t.get("name", "")}
        for k in ("height", "statue", "genus", "leaf_type", "flagpole:height", "object:street"):
            if k in t:
                rec[k] = t[k]
        out.setdefault("points", []).append(rec)

    # Descartar huellas mínimas y las que caen dentro de La Moneda.
    candidates = [b for b in candidates if b["area"] >= 30.0]
    candidates.sort(key=lambda b: -b["area"])
    out["buildings"] = candidates

    region["out"].write_text(json.dumps(out, ensure_ascii=False, indent=1))
    print("[%s] " % region_name + "%d edificios, %d prados, %d aguas, %d jardines, %d puntos, features=%s" % (
        len(out["buildings"]), len(out["grass"]), len(out["water"]), len(out["gardens"]), len(out.get("points", [])), sorted(out["features"])))


def _building_meta(tg):
    lv = tg.get("building:levels", "")
    try:
        levels = int(float(str(lv).split(";")[0]))
    except ValueError:
        levels = 0
    return {
        "name": tg.get("name", ""),
        "levels": levels,
        "street": tg.get("addr:street", ""),
        "number": tg.get("addr:housenumber", ""),
        "kind": tg.get("building", "yes"),
        "height": _num(tg.get("height", "")),
    }


def _num(v):
    try:
        return float(str(v).split(";")[0].replace("m", "").strip())
    except ValueError:
        return 0.0


if __name__ == "__main__":
    main()
