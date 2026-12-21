#!/usr/bin/env python3
"""
Descarga, valida y procesa datos geográficos reales de OpenStreetMap
para el sector Santiago Centro acotado por:
  - Norte: Santo Domingo
  - Sur:   Av. Libertador Bernardo O'Higgins (Alameda)
  - Oeste: San Martín
  - Este:  San Antonio

Genera:
  - data/osm/santiago_centro_raw.json   (respuesta cruda cacheada de OSM)
  - data/osm/santiago_centro.json       (red vial, intersecciones, semáforos,
                                         cruces, mobiliario y manzanas en metros locales)

Atribución: Datos geográficos © OpenStreetMap contributors (ODbL).

Dependencia: shapely >= 2.1 (con GEOS >= 3.10) para calcular el suelo. No se
instala en el Python del sistema; usar un entorno virtual en la raíz del repo:

    python3 -m venv .venv && .venv/bin/pip install "shapely>=2.1"
    .venv/bin/python tools/osm/fetch_santiago_centro.py            # regenera data/osm/santiago_centro.json
    .venv/bin/python tools/osm/fetch_santiago_centro.py --out=/tmp/prueba.json   # sin tocar los datos del juego
"""

import json
import math
import os
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA_DIR = ROOT / "data" / "osm"
RAW_PATH = DATA_DIR / "santiago_centro_raw.json"
OUT_PATH = DATA_DIR / "santiago_centro.json"

# Bounding box (south, west, north, east) con margen alrededor de las 4 calles límite.
BBOX = (-33.4462, -70.6598, -33.4352, -70.6468)

# Origen local (0, 0, 0) en el centro del sector (~Morandé con Huérfanos/Agustinas).
ORIGIN_LAT = -33.4407
ORIGIN_LON = -70.6533
METERS_PER_DEG_LAT = 110913.0
METERS_PER_DEG_LON = 111320.0 * math.cos(math.radians(ORIGIN_LAT))

# Límites aproximados del sector oficial (Santo Domingo, Alameda, San Martín, San Antonio).
SECTOR_MARGIN_M = 15.0


def latlon_to_local(lat: float, lon: float) -> tuple[float, float]:
    """Convierte (lat, lon) a coordenadas locales Godot (x=Este, z=Sur)."""
    x = (lon - ORIGIN_LON) * METERS_PER_DEG_LON
    z = -(lat - ORIGIN_LAT) * METERS_PER_DEG_LAT
    return round(x, 3), round(z, 3)


def fetch_osm() -> dict:
    s, w, n, e = BBOX
    url = f"https://api.openstreetmap.org/api/0.6/map.json?bbox={w},{s},{e},{n}"
    headers = {"User-Agent": "StgoLowPolyGame/1.0 (Santiago Centro OSM Importer)"}
    print(f"[osm] Descargando {url} ...")
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=45) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    print(f"[osm] Descargados {len(data.get('elements', []))} elementos.")
    return data


def classify_road(tags: dict) -> dict:
    hw = tags.get("highway", "")
    name = tags.get("name", "")
    oneway_tag = tags.get("oneway", "no").lower()
    oneway = 0
    if oneway_tag in ("yes", "true", "1"):
        oneway = 1
    elif oneway_tag in ("-1", "reverse"):
        oneway = -1

    lanes_raw = tags.get("lanes", "")
    try:
        lanes = int(str(lanes_raw).split(";")[0])
    except ValueError:
        lanes = 0

    width_raw = tags.get("width", "")
    width = 0.0
    if width_raw:
        try:
            width = float(str(width_raw).replace("m", "").strip().split(";")[0])
        except ValueError:
            width = 0.0

    maxspeed_raw = tags.get("maxspeed", "")
    maxspeed = 0
    if maxspeed_raw:
        try:
            maxspeed = int(str(maxspeed_raw).split()[0])
        except ValueError:
            maxspeed = 0

    is_pedestrian = hw in ("pedestrian", "footway", "steps", "path", "living_street")
    is_driveable = hw in (
        "primary", "primary_link", "secondary", "secondary_link",
        "tertiary", "tertiary_link", "residential", "unclassified", "service"
    )
    # Accesos privados (patios y estacionamientos dentro de los predios): no son calle.
    access = tags.get("access", "")
    if hw == "service" and access in ("private", "no"):
        is_driveable = False

    if lanes <= 0:
        if hw in ("primary", "primary_link"):
            lanes = 3 if oneway != 0 else 4
        elif hw in ("secondary", "tertiary"):
            lanes = 2
        elif hw in ("residential", "unclassified"):
            lanes = 2 if oneway != 0 else 2
        elif hw == "service":
            lanes = 1
        else:
            lanes = 0

    width_source = "osm" if width > 0.0 else "supuesto"
    if width <= 0.0:
        if hw in ("primary", "primary_link"):
            width = max(lanes * 3.3, 10.0)
        elif hw in ("secondary", "tertiary"):
            width = max(lanes * 3.2, 7.2)
        elif hw in ("residential", "unclassified"):
            width = max(lanes * 3.1, 6.5)
        elif hw == "service":
            width = 4.2
        elif hw == "pedestrian":
            width = 11.0
        elif hw == "living_street":
            width = 7.0
        elif hw == "footway":
            width = 2.6
        else:
            width = 3.0

    if maxspeed <= 0 and is_driveable:
        maxspeed = 50 if hw in ("primary", "secondary") else 40

    return {
        "highway": hw,
        "name": name,
        "oneway": oneway,
        "lanes": lanes,
        "width": round(width, 2),
        "width_source": width_source,
        "maxspeed": maxspeed,
        "surface": tags.get("surface", "asphalt" if is_driveable else "paving_stones"),
        "sidewalk": tags.get("sidewalk", ""),
        "access": access,
        "is_pedestrian": is_pedestrian,
        "is_driveable": is_driveable,
        "bus_only": tags.get("bus", "") == "designated" or tags.get("lanes:psv", "") != "",
        "psv_lanes": tags.get("psv:lanes", "") or tags.get("bus:lanes", ""),
    }


def polygon_area(pts: list[list[float]]) -> float:
    area = 0.0
    n = len(pts)
    for i in range(n):
        x1, z1 = pts[i]
        x2, z2 = pts[(i + 1) % n]
        area += x1 * z2 - x2 * z1
    return 0.5 * area


# ---------------------------------------------------------------------------
# Limpieza de la red: vías que no están en superficie, áreas y tramos largos.
# ---------------------------------------------------------------------------

def is_underground(tags: dict) -> bool:
    """Túneles, pasos bajo edificios y vías bajo nivel (layer < 0): no se dibujan en superficie."""
    if tags.get("tunnel") in ("yes", "building_passage") or tags.get("covered") == "yes":
        return True
    try:
        return int(tags.get("layer", "0")) < 0
    except ValueError:
        return False


def is_surface_lane(rw: dict) -> bool:
    """Vía lineal con superficie propia: calzada vehicular o paseo peatonal."""
    return rw["is_driveable"] or rw["highway"] in ("pedestrian", "living_street")


def prune_disconnected(road_ways: list[dict]) -> list[dict]:
    """Deja una sola red vehicular conexa (por nodos compartidos): los retazos
    sueltos del borde del recuadro no se pueden recorrer y no se dibujan."""
    parent: dict[int, int] = {}

    def find(a: int) -> int:
        while parent.setdefault(a, a) != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    drive = [rw for rw in road_ways if rw["is_driveable"]]
    for rw in drive:
        r0 = find(rw["node_ids"][0])
        for nid in rw["node_ids"][1:]:
            parent[find(nid)] = r0
            r0 = find(r0)
    size: dict[int, int] = {}
    for rw in drive:
        root = find(rw["node_ids"][0])
        size[root] = size.get(root, 0) + 1
    if not size:
        return road_ways
    main = max(size, key=lambda k: size[k])
    dropped = [rw for rw in drive if find(rw["node_ids"][0]) != main]
    if dropped:
        print(f"[osm] Red vial: {len(dropped)} tramos vehiculares desconectados descartados "
              f"({sorted({rw['name'] or '?' for rw in dropped})}).")
    bad = {id(rw) for rw in dropped}
    return [rw for rw in road_ways if id(rw) not in bad]


PASEO_MIN_WIDTH_M = 6.0


def fit_paseo_widths(road_ways: list[dict], raw_ways: list[dict], nodes_by_id: dict) -> int:
    """OSM no trae el ancho de los paseos peatonales (se supone 11 m). Donde la
    línea de edificación queda más cerca del eje, el paseo se angosta a ese
    espacio libre (mínimo 6 m) para no meterse bajo los edificios vecinos."""
    _require_shapely()
    import shapely
    from shapely.geometry import LineString, Polygon
    buildings = []
    for w in raw_ways:
        if not w.get("tags", {}).get("building"):
            continue
        pts = [(nodes_by_id[n]["x"], nodes_by_id[n]["z"]) for n in w.get("nodes", []) if n in nodes_by_id]
        if len(pts) >= 4:
            poly = Polygon(pts).buffer(0)
            if not poly.is_empty and poly.area >= 60.0:  # sin quioscos ni casetas
                buildings.append(poly)
    if not buildings:
        return 0
    tree = shapely.STRtree(buildings)
    changed = 0
    for rw in road_ways:
        if rw["highway"] != "pedestrian" or rw["is_driveable"] or rw.get("width_source") == "osm":
            continue
        line = LineString(rw["points"])
        half = rw["width"] * 0.5
        near = [buildings[bi] for bi in tree.query(line.buffer(half)) if not buildings[bi].intersects(line)]
        if not near:
            continue
        # Espacio libre típico (percentil 20 de muestras cada 4 m): un quiosco o
        # un saliente aislado no angosta todo el paseo.
        samples = []
        n = max(2, int(line.length / 4.0))
        for k in range(n + 1):
            pt = line.interpolate(line.length * k / n)
            samples.append(min(half, min(b.distance(pt) for b in near)))
        samples.sort()
        free = samples[int(len(samples) * 0.2)]
        width = round(max(PASEO_MIN_WIDTH_M, min(rw["width"], 2.0 * free)), 1)
        if width < rw["width"] - 0.05:
            rw["width"] = width
            rw["width_source"] = "edificacion"
            changed += 1
    return changed


def _way_length(pts: list) -> float:
    return sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1))


def absorb_short_connectors(road_ways: list[dict], max_len: float = 12.0) -> int:
    """Une a su vecina cada vía corta (conector de pocos metros entre dos nodos
    de un mismo cruce) cuando continúa la misma calle de punta a punta. Así una
    calle no queda cortada en retazos que no comparten nodo con las transversales."""
    merged = 0
    changed = True
    while changed:
        changed = False
        for w in road_ways:
            if not w["is_driveable"] or not w["name"] or _way_length(w["points"]) >= max_len:
                continue
            prev = nxt = None
            for v in road_ways:
                if v is w or not v["is_driveable"] or v["name"] != w["name"] or v["oneway"] != w["oneway"]:
                    continue
                if v["node_ids"][-1] == w["node_ids"][0] and (prev is None or v["highway"] == w["highway"]):
                    prev = v
                elif v["node_ids"][0] == w["node_ids"][-1] and (nxt is None or v["highway"] == w["highway"]):
                    nxt = v
            if prev is None and nxt is None:
                continue
            if prev is not None:
                # Con vecina a ambos lados, las tres quedan como una sola vía: el
                # conector marca un cruce doble y la calle debe compartir sus dos nodos.
                prev["points"] = prev["points"] + w["points"][1:]
                prev["node_ids"] = prev["node_ids"] + w["node_ids"][1:]
                if nxt is not None and nxt is not prev:
                    prev["points"] = prev["points"] + nxt["points"][1:]
                    prev["node_ids"] = prev["node_ids"] + nxt["node_ids"][1:]
                    road_ways.remove(nxt)
            else:
                nxt["points"] = w["points"][:-1] + nxt["points"]
                nxt["node_ids"] = w["node_ids"][:-1] + nxt["node_ids"]
            road_ways.remove(w)
            merged += 1
            changed = True
            break
    return merged


def drop_service_bays(road_ways: list[dict], margin: float = 2.5) -> int:
    """Quita las vías de servicio que corren dentro o pegadas a otra calzada en
    todo su largo (bahías y pistas auxiliares): ya son parte de esa calzada."""
    def pt_seg(p, a, b):
        dx, dz = b[0] - a[0], b[1] - a[1]
        ln = dx * dx + dz * dz
        t = 0.0 if ln < 1e-9 else max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / ln))
        return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dz)

    mains = [rw for rw in road_ways if rw["is_driveable"] and rw["highway"] != "service"]
    dropped = []
    for w in road_ways:
        if not (w["is_driveable"] and w["highway"] == "service"):
            continue
        for v in mains:
            if not set(v["node_ids"]) & set(w["node_ids"]):
                continue
            reach = v["width"] * 0.5 + margin
            vp = v["points"]
            if all(min(pt_seg(p, vp[i], vp[i + 1]) for i in range(len(vp) - 1)) < reach for p in w["points"]):
                dropped.append(w)
                break
    for w in dropped:
        road_ways.remove(w)
    return len(dropped)


# Largo máximo de un tramo recto: corto cerca de los cruces (donde se calculan
# parches, detenciones y solapes entre calzadas) y más largo a media cuadra.
PIECE_NEAR_JUNCTION_M = 5.0
PIECE_MID_BLOCK_M = 20.0
JUNCTION_REACH_M = 30.0


def densify_ways(road_ways: list[dict]) -> int:
    """Subdivide los tramos largos agregando puntos intermedios con id sintético
    (negativo, único). No cambia la geometría ni la topología: los nodos OSM
    conservan su id y siguen siendo los únicos compartidos entre vías."""
    count: dict[int, int] = {}
    for rw in road_ways:
        if is_surface_lane(rw):
            for nid in set(rw["node_ids"]):
                count[nid] = count.get(nid, 0) + 1
    next_id = -1
    added = 0
    for rw in road_ways:
        if not is_surface_lane(rw):
            continue
        pts, nids = rw["points"], rw["node_ids"]
        arc = [0.0]
        for i in range(len(pts) - 1):
            arc.append(arc[-1] + math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]))
        junctions = [arc[i] for i, nid in enumerate(nids) if count.get(nid, 0) >= 2]
        new_pts, new_ids = [pts[0]], [nids[0]]
        for i in range(len(pts) - 1):
            seg_len = arc[i + 1] - arc[i]
            mid = (arc[i] + arc[i + 1]) * 0.5
            near = any(abs(mid - s) < JUNCTION_REACH_M + seg_len * 0.5 for s in junctions)
            step = PIECE_NEAR_JUNCTION_M if near else PIECE_MID_BLOCK_M
            parts = max(1, int(math.ceil(seg_len / step - 1e-6)))
            for k in range(1, parts):
                t = k / parts
                new_pts.append([round(pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t, 3),
                                round(pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t, 3)])
                new_ids.append(next_id)
                next_id -= 1
                added += 1
            new_pts.append(pts[i + 1])
            new_ids.append(nids[i + 1])
        rw["points"], rw["node_ids"] = new_pts, new_ids
    return added


def find_lane_overlaps(road_ways: list[dict]) -> list[dict]:
    """Autocontrol: pares de tramos de vías distintas más cerca que la suma de
    sus semianchos y lejos de un nodo compartido (calzadas duplicadas en
    paralelo o cruces sin nodo de intersección)."""
    lanes = [rw for rw in road_ways if is_surface_lane(rw)]
    pieces = []
    for wi, rw in enumerate(lanes):
        pts = rw["points"]
        for k in range(len(pts) - 1):
            pieces.append((tuple(pts[k]), tuple(pts[k + 1]), wi))
    grid: dict[tuple[int, int], list[int]] = {}
    for i, (a, b, _wi) in enumerate(pieces):
        for gi in range(int(min(a[0], b[0]) // 25), int(max(a[0], b[0]) // 25) + 1):
            for gj in range(int(min(a[1], b[1]) // 25), int(max(a[1], b[1]) // 25) + 1):
                grid.setdefault((gi, gj), []).append(i)
    node_sets = [set(rw["node_ids"]) for rw in lanes]
    node_pos = {}
    for rw in lanes:
        for nid, p in zip(rw["node_ids"], rw["points"]):
            node_pos[nid] = p

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    def pt_seg(p, a, b):
        dx, dz = b[0] - a[0], b[1] - a[1]
        ln = dx * dx + dz * dz
        t = 0.0 if ln < 1e-9 else max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / ln))
        return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dz)

    def seg_seg(a, b, c, d):
        if cross(c, d, a) * cross(c, d, b) < 0 and cross(a, b, c) * cross(a, b, d) < 0:
            return 0.0
        return min(pt_seg(a, c, d), pt_seg(b, c, d), pt_seg(c, a, b), pt_seg(d, a, b))

    found = {}
    checked = set()
    for idxs in grid.values():
        for x in range(len(idxs)):
            for y in range(x + 1, len(idxs)):
                i, j = idxs[x], idxs[y]
                if (i, j) in checked:
                    continue
                checked.add((i, j))
                a, b, wa = pieces[i]
                c, d, wb = pieces[j]
                if wa == wb:
                    continue
                ra, rb = lanes[wa], lanes[wb]
                lim = (ra["width"] + rb["width"]) * 0.5 - 0.3
                dist = seg_seg(a, b, c, d)
                if dist >= lim:
                    continue
                mid = ((a[0] + b[0] + c[0] + d[0]) / 4, (a[1] + b[1] + c[1] + d[1]) / 4)
                reach = max(ra["width"], rb["width"]) * 1.6 + 4
                if any(math.hypot(node_pos[n][0] - mid[0], node_pos[n][1] - mid[1]) < reach
                       for n in node_sets[wa] & node_sets[wb]):
                    continue
                va = (b[0] - a[0], b[1] - a[1])
                vb = (d[0] - c[0], d[1] - c[1])
                cosang = abs(va[0] * vb[0] + va[1] * vb[1]) / max(math.hypot(*va) * math.hypot(*vb), 1e-9)
                key = (min(wa, wb), max(wa, wb))
                if key not in found:
                    found[key] = {
                        "kind": "paralelas" if cosang > 0.94 else "cruce_sin_nodo",
                        "a": f"{ra['name'] or '?'} ({ra['highway']}, osm {ra['osm_id']})",
                        "b": f"{rb['name'] or '?'} ({rb['highway']}, osm {rb['osm_id']})",
                        "pos": [round(mid[0], 1), round(mid[1], 1)],
                        "dist": round(dist, 2),
                        "pedestrian": ra["highway"] == "pedestrian" or rb["highway"] == "pedestrian",
                    }
    return sorted(found.values(), key=lambda f: (f["kind"], f["dist"]))


# ---------------------------------------------------------------------------
# Suelo: partición plana única (calzada, cruces, veredas, lotes, paseos,
# bandejones) calculada con shapely. Ninguna superficie se apila sobre otra.
# ---------------------------------------------------------------------------

BLOCK_IDS_PATH = DATA_DIR / "santiago_centro_block_ids.json"
CIVIC_PATH = DATA_DIR / "barrio_civico.json"

SIDEWALK_WIDTH_M = 3.0        # ancho de la vereda perimetral de cada manzana
CORNER_RADIUS_M = 2.5         # radio de las esquinas de manzana (ochavo redondeado)
CURB_TOP_M = 0.25             # ancho visible de la solera
YELLOW_CORNER_M = 4.5         # solera amarilla (prohibido estacionar) junto a cada cruce
STONE_SURFACES = ("sett", "paving_stones", "cobblestone", "unhewn_cobblestone", "paved_stones", "bricks")
MEDIAN_PRIMARY_SHARE = 0.5    # fracción del borde contra avenida primaria para ser bandejón
GRID_ROT_DEG = 7.59           # giro de la cuadrícula fundacional (juntas de baldosas)
TILE_STEP_M = 2.4
PASEO_BAND_M = 1.4
# Muros límite del área jugable (mismos valores que LIMIT_* de
# scripts/world/road_network_generator.gd): el suelo dibujado termina en la cara
# exterior de la barrera, 0,45 m antes del eje del muro.
PLAY_LIMIT_MARGIN_X = 90.0
PLAY_LIMIT_MARGIN_Z = 140.0
PLAY_LIMIT_OFFSET_Z = 25.0
PLAY_LIMIT_INSET = 0.45
OUTER_SIDEWALK_M = 3.0        # vereda de las calles fuera de las manzanas del sector


def _require_shapely():
    try:
        import shapely  # noqa: F401
    except ImportError:
        raise SystemExit(
            "[osm] ERROR: falta la biblioteca 'shapely' (>= 2.1), necesaria para calcular el suelo.\n"
            "      Instalar en un entorno virtual:  python3 -m venv .venv && .venv/bin/pip install shapely\n"
            "      y correr este script con ese Python.")
    if not hasattr(shapely, "constrained_delaunay_triangles"):
        raise SystemExit("[osm] ERROR: shapely >= 2.1 con GEOS >= 3.10 requerido (constrained_delaunay_triangles).")
    return shapely


def _polys(geom) -> list:
    """Polígonos (con área) de cualquier geometría."""
    if geom is None or geom.is_empty:
        return []
    if geom.geom_type == "Polygon":
        return [geom]
    if hasattr(geom, "geoms"):
        out = []
        for g in geom.geoms:
            out.extend(_polys(g))
        return out
    return []


def _ring_xz(coords, positive: bool = True) -> list[list[float]]:
    """Anillo como lista [x, z] sin punto de cierre, sin duplicados y con giro fijo."""
    pts = []
    for x, z in coords:
        p = [round(x, 2), round(z, 2)]
        if not pts or p != pts[-1]:
            pts.append(p)
    if len(pts) > 1 and pts[0] == pts[-1]:
        pts.pop()
    if (polygon_area(pts) > 0) != positive:
        pts.reverse()
    return pts


def validate_ring(name: str, pts: list[list[float]]) -> None:
    """Falla ruidosamente si el polígono no es simple, tiene área nula o giro invertido."""
    from shapely.geometry import Polygon
    if len(pts) < 3:
        raise SystemExit(f"[osm] ERROR: polígono {name} con menos de 3 vértices.")
    poly = Polygon(pts)
    if not poly.is_valid or not poly.exterior.is_simple:
        raise SystemExit(f"[osm] ERROR: polígono {name} no es simple (se autointersecta).")
    area = polygon_area(pts)
    if area <= 1.0:
        raise SystemExit(f"[osm] ERROR: polígono {name} con área {area:.2f} m² o giro invertido.")
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        if math.hypot(a[0] - b[0], a[1] - b[1]) < 0.02:
            raise SystemExit(f"[osm] ERROR: polígono {name} con vértices repetidos.")


class _Mesh:
    """Malla indexada {v: [x, z, …], i: [a, b, c, …]} con vértices al centímetro
    (la misma grilla con que se anuda la partición: no hay triángulos que se
    den vuelta ni bordes que se monten al redondear)."""

    def __init__(self):
        self.index = {}
        self.v = []
        self.i = []

    def _vid(self, x: float, z: float) -> int:
        key = (round(x, 2), round(z, 2))
        vid = self.index.get(key)
        if vid is None:
            vid = len(self.index)
            self.index[key] = vid
            self.v.extend(key)
        return vid

    def tri(self, a, b, c) -> None:
        ia, ib, ic = self._vid(*a), self._vid(*b), self._vid(*c)
        if ia != ib and ib != ic and ia != ic:
            self.i.extend((ia, ib, ic))

    def add_polygon(self, shapely, poly) -> None:
        tris = shapely.constrained_delaunay_triangles(poly)
        for t in _polys(tris):
            c = t.exterior.coords
            self.tri(c[0], c[1], c[2])

    def data(self) -> dict:
        return {"v": self.v, "i": self.i}

    def area(self) -> float:
        total = 0.0
        v, idx = self.v, self.i
        for k in range(0, len(idx), 3):
            ax, az = v[idx[k] * 2], v[idx[k] * 2 + 1]
            bx, bz = v[idx[k + 1] * 2], v[idx[k + 1] * 2 + 1]
            cx, cz = v[idx[k + 2] * 2], v[idx[k + 2] * 2 + 1]
            total += abs((bx - ax) * (cz - az) - (cx - ax) * (bz - az)) * 0.5
        return total


def _arm_direction(pts: list, i: int, step: int, reach: float = 8.0):
    """Dirección unitaria de una vía al salir de su punto i (hacia step = ±1)."""
    j = i
    acc = 0.0
    while 0 <= j + step < len(pts) and acc < reach:
        acc += math.hypot(pts[j + step][0] - pts[j][0], pts[j + step][1] - pts[j][1])
        j += step
    dx, dz = pts[j][0] - pts[i][0], pts[j][1] - pts[i][1]
    ln = math.hypot(dx, dz)
    return None if ln < 0.5 else (dx / ln, dz / ln)


def junction_pads(drive: list[dict], carriage):
    """Parche de cada cruce: la zona donde se solapan las calzadas que llegan al
    nodo con direcciones distintas (el cajón del cruce), recortada a la calzada."""
    from shapely.geometry import Polygon
    from shapely.ops import unary_union
    arms: dict[int, list] = {}
    for rw in drive:
        pts, nids = rw["points"], rw["node_ids"]
        for i, nid in enumerate(nids):
            if nid < 0:
                continue
            for step in (-1, 1):
                if 0 <= i + step < len(pts):
                    d = _arm_direction(pts, i, step)
                    if d:
                        arms.setdefault(nid, []).append((pts[i], d, rw["width"] * 0.5))
    pads = []
    for nid, lst in arms.items():
        if len(lst) < 3:
            continue
        p = lst[0][0]
        max_h = max(h for _, _, h in lst)
        back, reach = max_h + 0.6, max_h * 3.0 + 2.0
        strips = []
        for _, d, h in lst:
            nx, nz = -d[1], d[0]
            a = (p[0] - d[0] * back, p[1] - d[1] * back)
            b = (p[0] + d[0] * reach, p[1] + d[1] * reach)
            strips.append((d, Polygon([(a[0] - nx * h, a[1] - nz * h), (a[0] + nx * h, a[1] + nz * h),
                                       (b[0] + nx * h, b[1] + nz * h), (b[0] - nx * h, b[1] - nz * h)])))
        parts = []
        for x in range(len(strips)):
            for y in range(x + 1, len(strips)):
                cosang = strips[x][0][0] * strips[y][0][0] + strips[x][0][1] * strips[y][0][1]
                if abs(cosang) < 0.906:  # más de 25° entre ambas calzadas
                    parts.append(strips[x][1].intersection(strips[y][1]))
        if parts:
            pad = unary_union(parts).intersection(carriage)
            if pad.area > 4.0:
                pads.append(pad)
    return unary_union(pads) if pads else Polygon()


def _clean(geom, eps: float = 0.02):
    """Quita astillas y huecos menores que eps y devuelve geometría válida."""
    if geom.is_empty:
        return geom
    return geom.buffer(-eps, join_style="mitre").buffer(eps, join_style="mitre").buffer(0)


def build_ground(road_ways: list[dict], pedestrian_areas: list[dict], underground_ways: list[dict],
                 crossings: list[dict], intersections: list[dict], bounds: dict) -> tuple[list[dict], dict, dict]:
    """Devuelve (manzanas con su suelo, superficies sueltas, estadísticas) y deja
    en cada intersección su parche de cruce (`pad`)."""
    shapely = _require_shapely()
    from shapely.geometry import LineString, MultiLineString, Polygon, Point, box
    from shapely.ops import unary_union, substring
    from shapely import affinity
    from shapely.geometry.polygon import orient

    def lane(rw, extra=0.0):
        return LineString(rw["points"]).buffer(rw["width"] * 0.5 + extra, quad_segs=3)

    drive = [rw for rw in road_ways if rw["is_driveable"]]
    mains = [rw for rw in drive if rw["highway"] != "service"]
    services = [rw for rw in drive if rw["highway"] == "service"]
    paseo_ways = [rw for rw in road_ways if not rw["is_driveable"] and rw["highway"] in ("pedestrian", "living_street")]

    carriage_main = unary_union([lane(rw) for rw in mains])
    carriage_service = unary_union([lane(rw) for rw in services]) if services else Polygon()
    carriage = unary_union([carriage_main, carriage_service])
    primary = unary_union([lane(rw, 0.6) for rw in mains if rw["highway"].startswith("primary")])
    # Calzadas de adoquín o baldosa (surface=sett, paving_stones…): siguen siendo
    # calzada (0.02, con tránsito), pero de piedra gris y no de asfalto.
    stone_ways = [rw for rw in drive if rw["surface"] in STONE_SURFACES]
    stone = Polygon()
    if stone_ways:
        others = [lane(rw) for rw in drive if rw["surface"] not in STONE_SURFACES]
        stone = unary_union([lane(rw) for rw in stone_ways]).difference(unary_union(others) if others else Polygon())
        stone = unary_union([p for p in _polys(_clean(stone, 0.3)) if p.area >= 20.0])

    # Paseos lineales y explanada sobre la rampa del paso bajo nivel (trinchera):
    # dividen manzanas igual que una calle, pero su superficie es peatonal.
    corridors = [lane(rw) for rw in paseo_ways]
    for uw in underground_ways:
        if uw.get("cutting") and len(uw["points"]) >= 2:
            corridors.append(LineString(uw["points"]).buffer(4.5, quad_segs=3))
    paseo = unary_union(corridors).difference(carriage) if corridors else Polygon()

    # El suelo se calcula solo hasta los muros límite: más allá no hay calle,
    # vereda ni demarcación (la red de datos sí sigue, para el tráfico).
    mid_z = (bounds["north_z"] + bounds["south_z"]) * 0.5 + PLAY_LIMIT_OFFSET_Z
    half_z = (bounds["south_z"] - bounds["north_z"]) * 0.5 + PLAY_LIMIT_MARGIN_Z - PLAY_LIMIT_INSET
    domain = box(bounds["west_x"] - PLAY_LIMIT_MARGIN_X + PLAY_LIMIT_INSET, mid_z - half_z,
                 bounds["east_x"] + PLAY_LIMIT_MARGIN_X - PLAY_LIMIT_INSET, mid_z + half_z)
    carriage_main = carriage_main.intersection(domain)
    carriage_service = carriage_service.intersection(domain)
    carriage = carriage.intersection(domain)
    primary = primary.intersection(domain)
    stone = stone.intersection(domain)
    paseo = paseo.intersection(domain)

    ovalo = Polygon()
    if CIVIC_PATH.exists():
        feats = json.loads(CIVIC_PATH.read_text(encoding="utf-8")).get("features", {})
        ov = feats.get("ovalo_bicentenario", {}).get("polygon", [])
        if len(ov) >= 3:
            ovalo = Polygon(ov).buffer(0)
    if ovalo.is_empty:
        print("[osm] AVISO: sin polígono ovalo_bicentenario (data/osm/barrio_civico.json); el bandejón no lo excluye.")

    # --- Caras entre calles (las vías de servicio no dividen manzanas) -------
    faces = [f for f in _polys(domain.difference(unary_union([carriage_main, paseo])))
             if not f.exterior.intersects(domain.exterior)]
    anchors = {}
    if BLOCK_IDS_PATH.exists():
        anchors = json.loads(BLOCK_IDS_PATH.read_text(encoding="utf-8")).get("blocks", {})
    anchor_polys = {bid: Polygon(a["boundary"]).buffer(0) for bid, a in anchors.items()}

    asphalt_parts = [carriage]
    paseo_parts = [paseo]
    median_parts = []
    block_faces = []   # (cara redondeada, cara original)
    w_x, e_x = bounds["west_x"] - 10.0, bounds["east_x"] + 10.0
    n_z, s_z = bounds["north_z"] - 10.0, bounds["south_z"] + 10.0
    rendered_faces = []   # caras con suelo propio (manzana o bandejón)
    for f in faces:
        touches_road = f.distance(carriage) < 0.05
        if f.area < 300.0:
            if not touches_road:
                paseo_parts.append(f)
            elif f.area >= 8.0:
                median_parts.append(f)
            else:
                asphalt_parts.append(f)
            continue
        rounded = f.buffer(-CORNER_RADIUS_M).buffer(CORNER_RADIUS_M, quad_segs=2).intersection(f)
        rounded = unary_union([p for p in _polys(rounded) if p.area >= 8.0])
        for bit in _polys(f.difference(rounded)):
            (paseo_parts if bit.distance(paseo) < 0.05 else asphalt_parts).append(bit)
        if rounded.is_empty:
            continue
        share = f.exterior.intersection(primary).length / max(f.exterior.length, 1e-6)
        if share >= MEDIAN_PRIMARY_SHARE:
            median_parts.append(rounded)
        else:
            block_faces.append((rounded, f))

    asphalt = unary_union(asphalt_parts).buffer(0)
    paseo = unary_union(paseo_parts).difference(asphalt).buffer(0)

    # --- Manzanas: identidad estable, vereda perimetral y lote ---------------
    used_ids = set()
    candidates = []
    for rounded, f in block_faces:
        best_id, best_ov = None, 0.0
        for bid, ap in anchor_polys.items():
            ov = f.intersection(ap).area
            if ov > best_ov:
                best_id, best_ov = bid, ov
        candidates.append([rounded, f, best_id if best_ov >= 0.3 * f.area else None, best_ov])
    # Cada id se lo queda la cara que más lo cubre.
    for bid in set(c[2] for c in candidates if c[2]):
        same = [c for c in candidates if c[2] == bid]
        keep = max(same, key=lambda c: c[3])
        for c in same:
            if c is not keep:
                c[2] = None
    next_new = max([int(b.rsplit("-", 1)[1]) for b in anchors] + [0]) + 1
    blocks = []
    block_geo = {}     # id -> (vereda+lote, lote)
    for rounded, f, bid, _ov in sorted(candidates, key=lambda c: (c[2] or "zzz", c[1].centroid.x, c[1].centroid.y)):
        outer = _clean(rounded.difference(carriage_service)) if not carriage_service.is_empty else rounded
        outer_parts = [p for p in _polys(outer) if p.area >= 8.0]
        if not outer_parts:
            continue
        lot = unary_union(outer_parts).buffer(-SIDEWALK_WIDTH_M, join_style="mitre", mitre_limit=2.0)
        lot_parts = sorted([p for p in _polys(_clean(lot).simplify(0.05)) if p.area >= 30.0], key=lambda p: -p.area)
        c = f.centroid
        in_sector = w_x <= c.x <= e_x and n_z <= c.y <= s_z
        is_block = bool(lot_parts) and lot_parts[0].area >= 200.0 and (bid is not None or (in_sector and f.area >= 500.0))
        if not is_block:
            if bid is not None or in_sector:
                median_parts.extend(outer_parts)
                rendered_faces.append(f)
            continue
        if bid is None:
            bid = f"blk-stgo-{next_new:03d}"
            next_new += 1
        used_ids.add(bid)
        rendered_faces.append(f)
        main_outer = max(outer_parts, key=lambda p: p.area)
        walk_ring = _ring_xz(main_outer.exterior.simplify(0.05).coords)
        lot_ring = _ring_xz(lot_parts[0].exterior.coords)
        validate_ring(f"{bid}.sidewalk_polygon", walk_ring)
        validate_ring(f"{bid}.lot_polygon", lot_ring)
        extra_lots = []
        for k, lp in enumerate(lot_parts[1:]):
            ring = _ring_xz(lp.exterior.coords)
            validate_ring(f"{bid}.extra_lot_polygons[{k}]", ring)
            extra_lots.append(ring)
        lot_geom = unary_union([Polygon(lot_ring)] + [Polygon(r) for r in extra_lots]).buffer(0)
        outer_geom = unary_union(outer_parts).buffer(0)
        block_geo[bid] = (outer_geom, lot_geom)
        lx = [p[0] for p in lot_ring]
        lz = [p[1] for p in lot_ring]
        rp = Polygon(lot_ring).representative_point()
        cen = Polygon(lot_ring).centroid
        if not Polygon(lot_ring).contains(cen):
            cen = rp
        blocks.append({
            "id": bid,
            "district": "santiago-centro-sector-01",
            "center": [round(cen.x, 2), round(cen.y, 2)],
            "area_m2": round(Polygon(lot_ring).area, 1),
            "dimensions": [round(max(lx) - min(lx), 2), round(max(lz) - min(lz), 2)],
            "boundary_polygon": _ring_xz(f.exterior.simplify(0.05).coords),
            "sidewalk_polygon": walk_ring,
            "lot_polygon": lot_ring,
            "extra_lot_polygons": extra_lots,
            "access_points": [
                [round((lot_ring[i][0] + lot_ring[(i + 1) % len(lot_ring)][0]) * 0.5, 2),
                 round((lot_ring[i][1] + lot_ring[(i + 1) % len(lot_ring)][1]) * 0.5, 2)]
                for i in range(len(lot_ring))
            ],
            "buildings": [],  # Vacío por requerimiento: listo para construcción futura.
        })
    lost = sorted(set(anchors) - used_ids)
    if lost:
        print(f"[osm] AVISO: {len(lost)} manzanas anteriores ya no existen como manzana "
              f"(eran caras entre contornos de áreas peatonales o bandejones): {', '.join(lost)}")
    blocks.sort(key=lambda b: b["id"])

    blocks_all = unary_union([g[0] for g in block_geo.values()]) if block_geo else Polygon()
    medians = unary_union(median_parts).difference(ovalo).difference(asphalt).buffer(0) if median_parts else Polygon()
    medians = unary_union([p for p in _polys(_clean(medians)) if p.area >= 6.0])

    # Explanadas peatonales OSM (area=yes) fuera de manzanas y bandejones: polígono real, nunca sobre calzada.
    faces_all = unary_union(rendered_faces + median_parts) if rendered_faces or median_parts else Polygon()
    if pedestrian_areas:
        areas = unary_union([Polygon(a["polygon"]).buffer(0) for a in pedestrian_areas if len(a["polygon"]) >= 3])
        extra = areas.intersection(domain).difference(unary_union([asphalt, faces_all, ovalo]))
        paseo = unary_union([paseo] + [p for p in _polys(_clean(extra, 0.3)) if p.area >= 6.0]).buffer(0)
    paseo = paseo.difference(unary_union([blocks_all, medians, ovalo])).buffer(0)
    paseo = unary_union([p for p in _polys(_clean(paseo)) if p.area >= 2.0])

    # Vereda de las calles que quedan fuera de las manzanas del sector.
    taken = unary_union([asphalt, paseo, blocks_all, medians, ovalo, faces_all])
    outer_walk = unary_union([asphalt, paseo]).buffer(OUTER_SIDEWALK_M, quad_segs=2).difference(taken).intersection(domain)
    outer_walk = unary_union([p for p in _polys(_clean(outer_walk, 0.2)) if p.area >= 4.0])

    pads = junction_pads(drive, asphalt)
    elevated = unary_union([blocks_all, medians, paseo, outer_walk]).buffer(0)
    curb_zone = asphalt.buffer(CURB_TOP_M, join_style="mitre", mitre_limit=2.0)
    yellow_zone = pads.buffer(YELLOW_CORNER_M, quad_segs=2) if not pads.is_empty else Polygon()

    # --- Partición plana: todas las fronteras anudadas a 1 cm -----------------
    lines = [asphalt.boundary, elevated.boundary, curb_zone.boundary.intersection(elevated)]
    if not stone.is_empty:
        lines.append(stone.boundary.intersection(asphalt))
    if not pads.is_empty:
        lines.append(pads.boundary)
        lines.append(yellow_zone.boundary.intersection(curb_zone.difference(asphalt)))
    for outer_geom, lot_geom in block_geo.values():
        lines.append(outer_geom.boundary)
        lines.append(lot_geom.boundary)
    for g in (medians, paseo, outer_walk):
        if not g.is_empty:
            lines.append(g.boundary)
    work = shapely.set_precision(unary_union(lines), 0.01)
    work = unary_union(work)
    cells = [c for c in _polys(shapely.polygonize([work])) if c.area > 1e-5]
    rep = shapely.point_on_surface(cells)
    px = shapely.get_x(rep)
    pz = shapely.get_y(rep)

    def inside(geom):
        if geom.is_empty:
            return [False] * len(cells)
        shapely.prepare(geom)
        return shapely.contains_xy(geom, px, pz)

    in_asphalt = inside(asphalt)
    in_pads = inside(pads)
    in_stone = inside(stone)
    in_curb = inside(curb_zone)
    in_yellow = inside(yellow_zone)
    in_med = inside(medians)
    in_paseo = inside(paseo)
    in_outer = inside(outer_walk)
    in_blocks = inside(blocks_all)
    block_tree = shapely.STRtree([g[0] for g in block_geo.values()])
    block_ids = list(block_geo.keys())

    kinds = []    # (clase, dueño)
    for k, cell in enumerate(cells):
        if in_asphalt[k]:
            kinds.append(("pad" if in_pads[k] else ("stone" if in_stone[k] else "asphalt"), ""))
            continue
        owner = None
        if in_blocks[k]:
            pt = rep[k]
            for bi in block_tree.query(pt):
                if block_geo[block_ids[bi]][0].contains(pt):
                    owner = block_ids[bi]
                    break
        if owner is not None:
            if block_geo[owner][1].contains(rep[k]):
                kinds.append(("lot", owner))
            elif in_curb[k]:
                kinds.append(("curb_yellow" if in_yellow[k] else "curb", owner))
            else:
                kinds.append(("ring", owner))
        elif in_med[k] or in_paseo[k] or in_outer[k]:
            base = "median" if in_med[k] else ("paseo" if in_paseo[k] else "outer")
            if in_curb[k]:
                kinds.append(("curb_yellow" if in_yellow[k] else "curb", base))
            else:
                kinds.append((base, base))
        else:
            kinds.append((None, ""))

    meshes: dict[tuple[str, str], _Mesh] = {}
    edge_owner: dict[tuple, list] = {}
    for k, cell in enumerate(cells):
        kind, owner = kinds[k]
        if kind is None:
            continue
        meshes.setdefault((kind, owner), _Mesh()).add_polygon(shapely, cell)
        if kind in ("asphalt", "pad", "stone"):
            continue
        oriented = orient(cell, 1.0)
        for ring in [oriented.exterior] + list(oriented.interiors):
            cs = ring.coords
            for a, b in zip(cs[:-1], cs[1:]):
                key = (a, b) if a < b else (b, a)
                edge_owner.setdefault(key, []).append((a, b, kind, owner))
    # Soleras: aristas de una celda elevada sin otra celda elevada al otro lado.
    curb_lines: dict[tuple[str, str], list] = {}
    for lst in edge_owner.values():
        if len(lst) != 1:
            continue
        a, b, kind, owner = lst[0]
        tag = "yellow" if kind == "curb_yellow" else "gray"
        curb_lines.setdefault((tag, owner), []).extend(
            (round(a[0], 2), round(a[1], 2), round(b[0], 2), round(b[1], 2)))

    # --- Juntas de baldosas sobre las veredas de manzana (y = 0.145) ----------
    cx0, cz0 = (domain.bounds[0] + domain.bounds[2]) * 0.5, (domain.bounds[1] + domain.bounds[3]) * 0.5
    half = max(domain.bounds[2] - domain.bounds[0], domain.bounds[3] - domain.bounds[1]) * 0.75
    grid = []
    n_lines = int(half * 2 / TILE_STEP_M)
    for k in range(n_lines + 1):
        o = -half + k * TILE_STEP_M
        grid.append(LineString([(cx0 - half, cz0 + o), (cx0 + half, cz0 + o)]))
        grid.append(LineString([(cx0 + o, cz0 - half), (cx0 + o, cz0 + half)]))
    grid = affinity.rotate(MultiLineString(grid), -GRID_ROT_DEG, origin=(cx0, cz0))
    joint_lines: dict[str, list] = {}
    for bid, (outer_geom, lot_geom) in block_geo.items():
        # Las juntas no tocan el lote ni la solera (comparten la capa 0.145).
        ring = outer_geom.difference(lot_geom.buffer(0.1)).difference(curb_zone.buffer(0.1))
        cut = grid.intersection(ring)
        for ln in (cut.geoms if hasattr(cut, "geoms") else [cut]):
            if ln.geom_type != "LineString" or ln.length < 0.6:
                continue
            cs = ln.coords
            joint_lines.setdefault(bid, []).extend(
                (round(cs[0][0], 2), round(cs[0][1], 2), round(cs[-1][0], 2), round(cs[-1][1], 2)))

    # --- Franja central de los paseos (diseño de pavimento, y = 0.145) --------
    band_mesh = _Mesh()
    if paseo_ways and not paseo.is_empty:
        bands = unary_union([LineString(rw["points"]).buffer(PASEO_BAND_M * 0.5, cap_style="flat") for rw in paseo_ways])
        bands = bands.intersection(paseo.buffer(-0.6))
        for p in _polys(_clean(bands, 0.05)):
            if p.area >= 1.0:
                band_mesh.add_polygon(shapely, p)

    drive_nodes = {nid for rw in drive for nid in rw["node_ids"] if nid > 0}
    paseo_nodes = {}
    for rw in paseo_ways:
        for nid in rw["node_ids"]:
            if nid in drive_nodes:
                paseo_nodes[nid] = max(paseo_nodes.get(nid, 0.0), rw["width"])
    markings = build_markings(shapely, drive, crossings, asphalt, pads, paseo_nodes, medians)

    # --- Salida ---------------------------------------------------------------
    for b in blocks:
        bid = b["id"]
        b["ground"] = {
            "sidewalk": meshes.get(("ring", bid), _Mesh()).data(),
            "lot": meshes.get(("lot", bid), _Mesh()).data(),
            "curb_top": meshes.get(("curb", bid), _Mesh()).data(),
            "curb_top_yellow": meshes.get(("curb_yellow", bid), _Mesh()).data(),
            "curb_faces": curb_lines.get(("gray", bid), []),
            "curb_faces_yellow": curb_lines.get(("yellow", bid), []),
            "joints": joint_lines.get(bid, []),
        }

    def loose(owner):
        return {
            "top": meshes.get((owner, owner), _Mesh()).data(),
            "curb_top": meshes.get(("curb", owner), _Mesh()).data(),
            "curb_top_yellow": meshes.get(("curb_yellow", owner), _Mesh()).data(),
            "curb_faces": curb_lines.get(("gray", owner), []),
            "curb_faces_yellow": curb_lines.get(("yellow", owner), []),
        }

    # Parche de cada cruce, guardado en la intersección más cercana.
    pad_meshes: dict[int, _Mesh] = {}
    for k, cell in enumerate(cells):
        if kinds[k][0] != "pad" or not intersections:
            continue
        c = cell.centroid
        near = min(range(len(intersections)),
                   key=lambda n: (intersections[n]["x"] - c.x) ** 2 + (intersections[n]["z"] - c.y) ** 2)
        pad_meshes.setdefault(near, _Mesh()).add_polygon(shapely, cell)
    for n, ix in enumerate(intersections):
        ix["pad"] = pad_meshes[n].data() if n in pad_meshes else {"v": [], "i": []}

    surfaces = {
        "heights": {"base": 0.0, "asphalt": 0.02, "intersections": 0.024, "markings": 0.034,
                    "sidewalks": 0.14, "pavement_design": 0.145},
        "asphalt": meshes.get(("asphalt", ""), _Mesh()).data(),
        "stone_roads": meshes.get(("stone", ""), _Mesh()).data(),
        "paseos": loose("paseo"),
        "paseo_bands": band_mesh.data(),
        "medians": loose("median"),
        "outer_sidewalks": loose("outer"),
        "markings": markings,
    }
    stats = {
        "asphalt_m2": round(meshes.get(("asphalt", ""), _Mesh()).area()),
        "stone_roads_m2": round(meshes.get(("stone", ""), _Mesh()).area()),
        "intersections_m2": round(meshes.get(("pad", ""), _Mesh()).area()),
        "paseos_m2": round(meshes.get(("paseo", "paseo"), _Mesh()).area()),
        "medians_m2": round(meshes.get(("median", "median"), _Mesh()).area()),
        "outer_sidewalks_m2": round(meshes.get(("outer", "outer"), _Mesh()).area()),
        "triangles": sum(len(m.i) // 3 for m in meshes.values()),
    }
    # Autocontrol: nada elevado dentro de la calzada.
    over = elevated.intersection(asphalt).area
    if over > 1.0:
        raise SystemExit(f"[osm] ERROR: {over:.1f} m² de superficie elevada sobre la calzada.")
    return blocks, surfaces, stats


def build_markings(shapely, drive: list[dict], crossings: list[dict], asphalt, pads, paseo_nodes: dict,
                   medians=None) -> dict:
    """Demarcación: pasos de cebra en los cruces peatonales OSM (perpendiculares
    a la calzada), líneas de detención antes de cada cruce, flechas, separadores
    de pista y eje doble amarillo. Nada se pinta dentro de un cruce ni sobre un
    paso de cebra, así ninguna línea se monta sobre otra."""
    from shapely.geometry import LineString, Point, Polygon
    from shapely.ops import unary_union, substring

    white: list[float] = []
    yellow: list[float] = []
    tris: list[float] = []
    shapely.prepare(asphalt)
    if not pads.is_empty:
        shapely.prepare(pads)

    def frame(line, s: float):
        """Punto, dirección de avance y derecha (x, z) de la vía en la abscisa s."""
        s = max(0.0, min(line.length, s))
        a = line.interpolate(max(0.0, s - 0.4))
        b = line.interpolate(min(line.length, s + 0.4))
        dx, dz = b.x - a.x, b.y - a.y
        ln = math.hypot(dx, dz) or 1.0
        p = line.interpolate(s)
        return (p.x, p.y), (dx / ln, dz / ln), (-dz / ln, dx / ln)

    def put(target: list, a, b, width: float) -> None:
        target.extend((round(a[0], 2), round(a[1], 2), round(b[0], 2), round(b[1], 2), width))

    ways = []
    for rw in drive:
        line = LineString(rw["points"])
        spans = []
        if not pads.is_empty:
            cut = line.intersection(pads)
            for part in (cut.geoms if hasattr(cut, "geoms") else [cut]):
                if part.geom_type == "LineString" and part.length > 0.2:
                    s_a, s_b = line.project(Point(part.coords[0])), line.project(Point(part.coords[-1]))
                    spans.append([min(s_a, s_b), max(s_a, s_b)])
        spans.sort()
        merged = []
        for sp in spans:
            if merged and sp[0] - merged[-1][1] < 1.5:
                merged[-1][1] = max(merged[-1][1], sp[1])
            else:
                merged.append(sp)
        ways.append({"rw": rw, "line": line, "pads": merged, "zebras": []})

    # 1. Pasos de cebra: en el nodo de cruce OSM, fuera del cajón del cruce.
    node_way = {}
    for w in ways:
        for i, nid in enumerate(w["rw"]["node_ids"]):
            if nid > 0 and nid not in node_way:
                node_way[nid] = (w, i)
    zebra_zones = []
    zebra_points = []
    n_zebras = 0
    # Cruces peatonales OSM (3 m de ancho) y, además, cada punto donde un paseo
    # peatonal atraviesa una calzada (cebra del ancho útil del paseo).
    wanted = [(cr["osm_id"], 1.5) for cr in crossings]
    wanted += [(nid, max(1.5, min(pw - 3.0, 8.0) * 0.5)) for nid, pw in paseo_nodes.items()]
    for node_id, half_len in wanted:
        hit = node_way.get(node_id)
        if hit is None:
            continue
        w, i = hit
        line, rw = w["line"], w["rw"]
        s = line.project(Point(rw["points"][i]))
        clear = half_len + 0.9
        for s0, s1 in w["pads"]:
            if s0 - clear < s < s1 + clear:
                s = s0 - clear if (s - s0) < (s1 - s) else s1 + clear
                break
        # En la punta de una vía (la calle sigue en otra vía) la cebra igual se
        # pinta: cada franja se acepta solo si cae completa sobre el asfalto.
        if any(abs(s - z) < half_len + zh + 3.0 for z, zh in w["zebras"]):
            continue
        if any(s0 - clear + 0.4 < s < s1 + clear - 0.4 for s0, s1 in w["pads"]):
            continue
        p, d, r = frame(line, s)
        if any(math.hypot(p[0] - q[0], p[1] - q[1]) < half_len + qh + 3.0 for q, qh in zebra_points):
            continue
        h = rw["width"] * 0.5
        n = int((2.0 * h - 0.6) // 1.0)
        if n < 2:
            continue
        stripes = []
        for k in range(n):
            t = (k - (n - 1) * 0.5) * 1.0
            c = (p[0] + r[0] * t, p[1] + r[1] * t)
            a = (c[0] - d[0] * half_len, c[1] - d[1] * half_len)
            b = (c[0] + d[0] * half_len, c[1] + d[1] * half_len)
            if shapely.contains_xy(asphalt, a[0], a[1]) and shapely.contains_xy(asphalt, b[0], b[1]):
                stripes.append((a, b))
        if len(stripes) < 2:
            continue
        for a, b in stripes:
            put(white, a, b, 0.5)
        w["zebras"].append((s, half_len))
        zebra_points.append((p, half_len))
        n_zebras += 1
        zl = half_len + 0.5
        zebra_zones.append(Polygon([
            (p[0] - d[0] * zl - r[0] * (h + 0.3), p[1] - d[1] * zl - r[1] * (h + 0.3)),
            (p[0] - d[0] * zl + r[0] * (h + 0.3), p[1] - d[1] * zl + r[1] * (h + 0.3)),
            (p[0] + d[0] * zl + r[0] * (h + 0.3), p[1] + d[1] * zl + r[1] * (h + 0.3)),
            (p[0] + d[0] * zl - r[0] * (h + 0.3), p[1] + d[1] * zl - r[1] * (h + 0.3))]))

    # 2. Líneas de detención y flechas antes de cada cruce, en el sentido del tránsito.
    n_stops = 0
    stop_zones = []
    for w in ways:
        line, rw = w["line"], w["rw"]
        h = rw["width"] * 0.5
        oneway = rw["oneway"]
        lanes = max(1, min(int(rw["lanes"]), int(rw["width"] // 2.6)))
        prev_end = 0.0
        for idx, (s0, s1) in enumerate(w["pads"]):
            next_start = w["pads"][idx + 1][0] if idx + 1 < len(w["pads"]) else line.length
            approaches = []
            if oneway >= 0 and s0 > 4.0:
                zs = [z - zh - 0.9 for z, zh in w["zebras"] if s0 - 14.0 <= z <= s0]
                approaches.append((min(zs) if zs else s0 - 0.6, 1.0, s0 - prev_end))
            if oneway <= 0 and s1 < line.length - 4.0:
                zs = [z + zh + 0.9 for z, zh in w["zebras"] if s1 <= z <= s1 + 14.0]
                approaches.append((max(zs) if zs else s1 + 0.6, -1.0, next_start - s1))
            for s_stop, sign, room in approaches:
                if s_stop < 0.5 or s_stop > line.length - 0.5:
                    continue
                p, d, r = frame(line, s_stop)
                if not pads.is_empty and shapely.contains_xy(pads, p[0], p[1]):
                    continue
                f = (d[0] * sign, d[1] * sign)
                fr = (r[0] * sign, r[1] * sign)   # derecha del sentido de marcha
                lo, hi = (-h + 0.3, h - 0.3) if oneway != 0 else (0.25, h - 0.3)
                a = (p[0] + fr[0] * lo, p[1] + fr[1] * lo)
                b = (p[0] + fr[0] * hi, p[1] + fr[1] * hi)
                if not (shapely.contains_xy(asphalt, a[0], a[1]) and shapely.contains_xy(asphalt, b[0], b[1])):
                    continue
                put(white, a, b, 0.4)
                stop_zones.append(LineString([a, b]).buffer(0.5, cap_style="flat"))
                n_stops += 1
                if oneway == 0 or room < 22.0:
                    continue
                usable = 2.0 * h * 0.92
                for lane_i in range(lanes):
                    t = (-0.5 + (lane_i + 0.5) / lanes) * usable
                    c = (p[0] + fr[0] * t - f[0] * 6.5, p[1] + fr[1] * t - f[1] * 6.5)
                    tail = (c[0] - f[0] * 1.5, c[1] - f[1] * 1.5)
                    neck = (c[0] + f[0] * 0.3, c[1] + f[1] * 0.3)
                    tip = (c[0] + f[0] * 1.5, c[1] + f[1] * 1.5)
                    put(white, tail, neck, 0.3)
                    for q in ((neck[0] - fr[0] * 0.55, neck[1] - fr[1] * 0.55),
                              (neck[0] + fr[0] * 0.55, neck[1] + fr[1] * 0.55), tip):
                        tris.extend((round(q[0], 2), round(q[1], 2)))
            prev_end = s1

    # 3. Líneas longitudinales, recortadas fuera de cruces y pasos de cebra.
    keepout = [pads.buffer(0.6)] if not pads.is_empty else []
    allowed = asphalt.buffer(-0.3).difference(unary_union(keepout + zebra_zones + stop_zones))

    def emit(target: list, geom, width: float, dash: float = 0.0, gap: float = 0.0) -> None:
        for ln in (geom.geoms if hasattr(geom, "geoms") else [geom]):
            if ln.geom_type not in ("LineString", "LinearRing") or ln.length < 1.0:
                continue
            pieces = [ln]
            if dash > 0.0:
                pieces = []
                s = 0.6
                while s + 0.8 < ln.length:
                    pieces.append(substring(ln, s, min(s + dash, ln.length)))
                    s += dash + gap
            for piece in pieces:
                cs = list(piece.coords)
                for a, b in zip(cs[:-1], cs[1:]):
                    if math.hypot(b[0] - a[0], b[1] - a[1]) > 0.05:
                        put(target, a, b, width)

    yellow_jobs = []
    white_jobs = []
    for w in ways:
        line, rw = w["line"], w["rw"]
        width = rw["width"]
        oneway = rw["oneway"]
        if rw["highway"] == "service" or width < 6.0 or line.length < 8.0:
            continue
        specs = []
        if oneway == 0:
            specs = [(0.14, yellow, 0.11, False), (-0.14, yellow, 0.11, False)]
        else:
            lanes = max(1, min(int(rw["lanes"]), int(width // 2.6)))
            flags = [x.strip() == "designated" for x in str(rw.get("psv_lanes", "")).split("|")] if rw.get("psv_lanes") else []
            usable = width * 0.92
            for sep in range(1, lanes):
                t = (-0.5 + sep / lanes) * usable * float(oneway)
                if len(flags) == lanes:
                    bus_edge = flags[sep - 1] != flags[sep]
                else:
                    bus_edge = rw["highway"].startswith("primary") and sep == lanes - 1
                # El borde de las pistas SOLO BUS va en amarillo continuo.
                specs.append((t, yellow if bus_edge else white, 0.16 if bus_edge else 0.12, not bus_edge))
        for t, target, lw, dashed in specs:
            off = line.offset_curve(t, quad_segs=2) if abs(t) > 1e-6 else line
            if off.is_empty:
                continue
            (yellow_jobs if target is yellow else white_jobs).append((off.intersection(allowed), lw, dashed))

    # Línea de borde blanca continua en las avenidas primarias (Alameda): sigue
    # el borde real de la calzada, a 0,35 m de la solera.
    primary_ways = [w for w in ways if w["rw"]["highway"].startswith("primary")]
    hatch_zones = []
    if primary_ways:
        reach = unary_union([w["line"].buffer(w["rw"]["width"] * 0.5 + 0.3, quad_segs=2) for w in primary_ways])
        edge = asphalt.buffer(-0.35, join_style="mitre").boundary.intersection(reach).intersection(allowed.buffer(0.1))
        white_jobs.append((edge, 0.12, False))
        # Achurado (zona cebreada) en la punta de cada bandejón: cuña de asfalto
        # frente a la nariz, donde las calzadas se separan o se juntan.
        for med in ([] if medians is None or medians.is_empty else
                    (list(medians.geoms) if hasattr(medians, "geoms") else [medians])):
            if med.area < 150.0 or med.distance(reach) > 0.5:
                continue
            box_c = list(med.minimum_rotated_rectangle.exterior.coords)
            e1 = (box_c[1][0] - box_c[0][0], box_c[1][1] - box_c[0][1])
            e2 = (box_c[2][0] - box_c[1][0], box_c[2][1] - box_c[1][1])
            ax = e1 if math.hypot(*e1) >= math.hypot(*e2) else e2
            ln = math.hypot(*ax) or 1.0
            ax = (ax[0] / ln, ax[1] / ln)
            lat = (-ax[1], ax[0])
            cs = list(med.exterior.coords)
            for sign in (1.0, -1.0):
                nose = max(cs, key=lambda q: (q[0] * ax[0] + q[1] * ax[1]) * sign)
                tip = (nose[0] + ax[0] * sign * 9.0, nose[1] + ax[1] * sign * 9.0)
                base = (nose[0] - ax[0] * sign * 1.0, nose[1] - ax[1] * sign * 1.0)
                wedge = Polygon([(base[0] + lat[0] * 2.6, base[1] + lat[1] * 2.6),
                                 (base[0] - lat[0] * 2.6, base[1] - lat[1] * 2.6), tip])
                zone = wedge.intersection(allowed).difference(med.buffer(0.3))
                zone = max(_polys(zone), key=lambda g: g.area, default=None)
                if zone is None or zone.area < 8.0:
                    continue
                hatch_zones.append(zone)
                white_jobs.append((zone.exterior, 0.12, False))
                diag = (ax[0] * 0.7071 + lat[0] * 0.7071, ax[1] * 0.7071 + lat[1] * 0.7071)
                perp = (-diag[1], diag[0])
                for k in range(-10, 11):
                    o = (nose[0] + perp[0] * k * 1.2, nose[1] + perp[1] * k * 1.2)
                    stroke = LineString([(o[0] - diag[0] * 14.0, o[1] - diag[1] * 14.0),
                                         (o[0] + diag[0] * 14.0, o[1] + diag[1] * 14.0)])
                    white_jobs.append((stroke.intersection(zone.buffer(-0.15)), 0.2, False))
    hatch_cover = unary_union(hatch_zones).buffer(0.2) if hatch_zones else None
    n_hatch = len(hatch_zones)

    # Las amarillas mandan: ninguna línea blanca se pinta encima de una amarilla.
    yellow_cover = unary_union([g for g, _lw, _d in yellow_jobs]).buffer(0.35) if yellow_jobs else None
    for geom, lw, dashed in yellow_jobs:
        if hatch_cover is not None:
            geom = geom.difference(hatch_cover)
        emit(yellow, geom, lw, 2.8 if dashed else 0.0, 3.6 if dashed else 0.0)
    for geom, lw, dashed in white_jobs:
        if yellow_cover is not None:
            geom = geom.difference(yellow_cover)
        if dashed and hatch_cover is not None:
            geom = geom.difference(hatch_cover)
        emit(white, geom, lw, 2.8 if dashed else 0.0, 3.6 if dashed else 0.0)

    print(f"[osm] Demarcación: {n_hatch} achurados de bandejón, {n_zebras} pasos de cebra, {n_stops} líneas de detención, "
          f"{len(white) // 5} trazos blancos, {len(yellow) // 5} amarillos, {len(tris) // 6} puntas de flecha.")
    return {"white_lines": white, "yellow_lines": yellow, "white_tris": tris}


def process(raw: dict) -> dict:
    nodes_by_id = {}
    ways = []
    poi_nodes = []

    for el in raw.get("elements", []):
        etype = el.get("type")
        if etype == "node":
            lat = el["lat"]
            lon = el["lon"]
            x, z = latlon_to_local(lat, lon)
            nodes_by_id[el["id"]] = {
                "id": el["id"],
                "lat": lat,
                "lon": lon,
                "x": x,
                "z": z,
                "tags": el.get("tags", {}),
            }
            if el.get("tags"):
                poi_nodes.append(nodes_by_id[el["id"]])
        elif etype == "way":
            ways.append(el)

    road_ways = []
    node_way_count = {}
    underground_ways = []
    pedestrian_areas = []
    bounds_ways = []  # todas las vías con nombre, antes de la limpieza: fijan los límites del sector

    for w in ways:
        tags = w.get("tags", {})
        hw = tags.get("highway", "")
        if not hw or hw in ("cycleway", "corridor", "elevator", "proposed", "construction"):
            continue
        fw_type = tags.get("footway", "")
        if hw == "footway" and fw_type == "sidewalk" and not tags.get("name"):
            continue

        meta = classify_road(tags)
        pts = []
        nids = []
        for nid in w.get("nodes", []):
            nd = nodes_by_id.get(nid)
            if nd:
                pts.append([nd["x"], nd["z"]])
                nids.append(nid)

        if len(pts) < 2:
            continue
        bounds_ways.append((meta["name"], pts))

        if is_surface_lane(meta):
            # Túneles y vías bajo nivel (Paso Bajo Nivel Bandera y su rampa, pasos
            # bajo edificios): existen bajo la superficie, no se dibujan arriba.
            if is_underground(tags):
                underground_ways.append({"osm_id": w["id"], "name": meta["name"], "highway": hw, "points": pts,
                                         "tunnel": tags.get("tunnel", ""), "layer": tags.get("layer", ""),
                                         "cutting": tags.get("cutting") == "yes"})
                continue
            # Áreas peatonales (area=yes): son polígonos (explanadas), no cintas.
            if tags.get("area") == "yes":
                if hw == "pedestrian" and len(pts) >= 4 and nids[0] == nids[-1]:
                    pedestrian_areas.append({"osm_id": w["id"], "name": meta["name"], "polygon": pts[:-1]})
                continue

        road_ways.append({
            "osm_id": w["id"],
            "node_ids": nids,
            "points": pts,
            **meta,
        })

    # PENDIENTE (a medias, desactivado): angostar los paseos a la línea de
    # edificación. Con el percentil 20 del espacio libre el autocontrol del suelo
    # falla ("superficie elevada sobre la calzada"); falta depurarlo antes de activar.
    if "--fit-paseos" in sys.argv:
        n_fit = fit_paseo_widths(road_ways, ways, nodes_by_id)
        print(f"[osm] Paseos: {n_fit} angostados a la línea de edificación.")
    n_bays = drop_service_bays(road_ways)
    n_merged = absorb_short_connectors(road_ways)
    road_ways = prune_disconnected(road_ways)
    for rw in road_ways:
        if rw["is_driveable"] or rw["highway"] == "pedestrian":
            for nid in rw["node_ids"]:
                node_way_count[nid] = node_way_count.get(nid, 0) + 1
    print(f"[osm] Red vial: {len(underground_ways)} vías bajo nivel omitidas, {len(pedestrian_areas)} áreas "
          f"peatonales como polígono, {n_bays} bahías de servicio y {n_merged} conectores cortos fusionados.")

    intersections = []
    for nid, cnt in node_way_count.items():
        if cnt >= 2:
            nd = nodes_by_id[nid]
            intersections.append({
                "osm_id": nid,
                "x": nd["x"],
                "z": nd["z"],
                "lat": nd["lat"],
                "lon": nd["lon"],
                "degree": cnt,
                "traffic_signals": nd["tags"].get("highway") == "traffic_signals",
            })

    traffic_signals = []
    crossings = []
    bus_stops = []
    street_furniture = []
    trees = []

    for nd in poi_nodes:
        tags = nd["tags"]
        hw = tags.get("highway", "")
        pt = tags.get("public_transport", "")
        am = tags.get("amenity", "")
        nat = tags.get("natural", "")

        base = {"osm_id": nd["id"], "x": nd["x"], "z": nd["z"], "lat": nd["lat"], "lon": nd["lon"]}
        if hw == "traffic_signals":
            traffic_signals.append({**base, "direction": tags.get("traffic_signals:direction", "")})
        elif hw == "crossing":
            crossings.append({**base, "crossing": tags.get("crossing", "unmarked")})
        elif hw == "bus_stop" or pt == "platform":
            bus_stops.append({**base, "name": tags.get("name", "Paradero Red"), "ref": tags.get("ref", "")})
        elif am in ("bench", "waste_basket") or hw == "street_lamp":
            street_furniture.append({**base, "kind": am or hw})
        elif nat == "tree":
            trees.append(base)

    bound_stats = {"north": [], "south": [], "west": [], "east": []}
    for way_name, way_pts in bounds_ways:
        nm = way_name.lower()
        if "santo domingo" in nm:
            bound_stats["north"].extend(p[1] for p in way_pts)
        elif "bernardo o'higgins" in nm or "alameda" in nm:
            bound_stats["south"].extend(p[1] for p in way_pts)
        elif nm == "san martín" or nm == "san martin":
            bound_stats["west"].extend(p[0] for p in way_pts)
        elif nm == "san antonio":
            bound_stats["east"].extend(p[0] for p in way_pts)

    sector_bounds = {
        "north_z": round(sum(bound_stats["north"]) / max(len(bound_stats["north"]), 1), 2),
        "south_z": round(sum(bound_stats["south"]) / max(len(bound_stats["south"]), 1), 2),
        "west_x": round(sum(bound_stats["west"]) / max(len(bound_stats["west"]), 1), 2),
        "east_x": round(sum(bound_stats["east"]) / max(len(bound_stats["east"]), 1), 2),
    }

    # Los puntos intermedios se agregan después de medir los límites del sector
    # (promedios sobre los nodos OSM) para no moverlos.
    added_points = densify_ways(road_ways)
    overlaps = [o for o in find_lane_overlaps(road_ways) if not o["pedestrian"]]
    print(f"[osm] Red vial: {added_points} puntos intermedios; {len(overlaps)} solapes de calzada sin nodo compartido.")
    for o in overlaps:
        print(f"[osm]   {o['kind']}: {o['a']} / {o['b']} en {o['pos']} (ejes a {o['dist']} m)")

    blocks, surfaces, ground_stats = build_ground(
        road_ways, pedestrian_areas, underground_ways, crossings, intersections, sector_bounds)
    print("[osm] Suelo:", json.dumps(ground_stats, ensure_ascii=False))

    return {
        "attribution": "© OpenStreetMap contributors (ODbL)",
        "sector": {
            "id": "sector-01-santiago-centro",
            "name": "Santiago Centro (Sector Fundacional)",
            "origin_lat": ORIGIN_LAT,
            "origin_lon": ORIGIN_LON,
            "bbox": list(BBOX),
            "bounds_local": sector_bounds,
        },
        "stats": {
            "ways": len(road_ways),
            "intersections": len(intersections),
            "traffic_signals": len(traffic_signals),
            "crossings": len(crossings),
            "bus_stops": len(bus_stops),
            "trees": len(trees),
            "street_furniture": len(street_furniture),
            "urban_blocks": len(blocks),
        },
        "roads": road_ways,
        "underground_ways": underground_ways,
        "pedestrian_areas": pedestrian_areas,
        "intersections": intersections,
        "traffic_signals": traffic_signals,
        "crossings": crossings,
        "bus_stops": bus_stops,
        "street_furniture": street_furniture,
        "trees": trees,
        "blocks": blocks,
        "surfaces": surfaces,
    }


def main() -> int:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    force = "--refresh" in sys.argv
    if RAW_PATH.exists() and not force:
        print(f"[osm] Usando caché local {RAW_PATH}")
        raw = json.loads(RAW_PATH.read_text(encoding="utf-8"))
    else:
        raw = fetch_osm()
        RAW_PATH.write_text(json.dumps(raw, ensure_ascii=False), encoding="utf-8")
        print(f"[osm] Guardado crudo en {RAW_PATH}")

    processed = process(raw)
    out_path = OUT_PATH
    for arg in sys.argv[1:]:
        if arg.startswith("--out="):
            out_path = Path(arg[6:])
    # Compacto: las mallas del suelo son listas largas de números.
    out_path.write_text(json.dumps(processed, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"[osm] Procesado en {out_path}")
    print("[osm] Estadísticas:", json.dumps(processed["stats"], ensure_ascii=False))
    print("[osm] Límites locales:", json.dumps(processed["sector"]["bounds_local"], ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
