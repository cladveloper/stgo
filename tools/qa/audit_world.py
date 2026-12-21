#!/usr/bin/env python3
"""Auditoría independiente del mundo de Santiago Centro (agente verificador).

Analiza el volcado de tools/godot/audit_world.gd (geometría REAL de la escena,
no los registros de SpatialOccupancy) contra el OSM crudo
(data/osm/santiago_centro_raw.json). No usa los extractores ni los validadores
de los agentes constructores, para que nadie se califique a sí mismo.

Uso: python3 tools/qa/audit_world.py <audit_dump.json> [--json salida.json]
Comprobaciones:
  1. Jerarquía de alturas de la capa de suelo y z-fighting entre superficies
     horizontales distintas (Δy < 4 mm con colores distintos, área > 0.5 m²).
  2. Red vial: calzadas que se superponen sin compartir nodo (duplicadas o
     cruces sin intersección), componentes conexas, extremos sueltos.
  3. Volúmenes (edificios, mobiliario), puntos (semáforos, letreros, paraderos)
     y árboles sobre calzada vehicular.
  4. Edificios de la escena contra polígonos de edificios OSM: IoU, desfase de
     centro, ángulo, % de huella sobre calzada y solapes entre edificios.
  5. Manzanas sin suelo, superficies elevadas sobre la calzada, túneles y
     áreas OSM dibujados como vías, y actores (vehículos, personajes).
Termina con una prueba de aceptación PASA/FALLA por hallazgo (C1–C4, A1–A5)
y "[audit] RESULTADO: PASA|FALLA …" (código de salida 1 si algo falla).
"""
import json
import math
import sys
from collections import defaultdict

ROOT = __file__.rsplit("/tools/", 1)[0]
RAW = ROOT + "/data/osm/santiago_centro_raw.json"
LAT0, LON0 = -33.4407, -70.6533
MLAT = 110913.0
MLON = 111320.0 * math.cos(math.radians(LAT0))

# Jerarquía exigida por el usuario (m): nombre -> (min, max).
SPEC_Y = [
	("suelo", 0.0, 0.0), ("asfalto", 0.02, 0.02), ("intersecciones", 0.024, 0.024),
	("demarcaciones", 0.034, 0.034), ("veredas/explanadas", 0.14, 0.14), ("juntas", 0.145, 0.145),
	("prados", 0.18, 0.22), ("lámina de agua", 0.28, 0.28), ("borde espejo de agua", 0.35, 0.35),
]
ZF_DY = 0.004       # separación vertical bajo la cual dos planos parpadean a distancia
ZF_MIN_AREA = 0.5   # m² (celdas de 0.5 m)
CELL = 0.5
# Grupos de la escena que no son edificios.
NON_BUILDING = ("RoadNetwork", "Sidewalks", "Intersections", "District_", "SantiagoVegetation",
	"TrafficLightSystem", "SantiagoUrbanDetails", "AndesCordillera", "Cordillera")


def local(lat, lon):
	return ((lon - LON0) * MLON, -(lat - LAT0) * MLAT)


# ---------------------------------------------------------------- geometría 2D
def seg_dist(p, a, b):
	ax, az = a; bx, bz = b; px, pz = p
	dx, dz = bx - ax, bz - az
	L = dx * dx + dz * dz
	t = 0.0 if L < 1e-9 else max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / L))
	cx, cz = ax + t * dx, az + t * dz
	return math.hypot(px - cx, pz - cz)


def _cross(o, a, b):
	return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])


def segs_intersect(a, b, c, d):
	d1, d2 = _cross(c, d, a), _cross(c, d, b)
	d3, d4 = _cross(a, b, c), _cross(a, b, d)
	return (d1 * d2 < 0) and (d3 * d4 < 0)


def segseg_dist(a, b, c, d):
	if segs_intersect(a, b, c, d):
		return 0.0
	return min(seg_dist(a, c, d), seg_dist(b, c, d), seg_dist(c, a, b), seg_dist(d, a, b))


def hull(pts):
	pts = sorted(set(pts))
	if len(pts) < 3:
		return pts
	lo, up = [], []
	for p in pts:
		while len(lo) >= 2 and _cross(lo[-2], lo[-1], p) <= 0:
			lo.pop()
		lo.append(p)
	for p in reversed(pts):
		while len(up) >= 2 and _cross(up[-2], up[-1], p) <= 0:
			up.pop()
		up.append(p)
	return lo[:-1] + up[:-1]


def poly_area(poly):
	s = 0.0
	for i in range(len(poly)):
		x0, z0 = poly[i]; x1, z1 = poly[(i + 1) % len(poly)]
		s += x0 * z1 - x1 * z0
	return abs(s) * 0.5


def centroid(poly):
	a = cx = cz = 0.0
	for i in range(len(poly)):
		x0, z0 = poly[i]; x1, z1 = poly[(i + 1) % len(poly)]
		f = x0 * z1 - x1 * z0
		a += f; cx += (x0 + x1) * f; cz += (z0 + z1) * f
	if abs(a) < 1e-9:
		return (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))
	return (cx / (3 * a), cz / (3 * a))


def min_rect(poly):
	"""Rectángulo de área mínima: (largo, ancho, ángulo del lado largo en grados [0,180))."""
	h = hull(poly)
	best = None
	for i in range(len(h)):
		x0, z0 = h[i]; x1, z1 = h[(i + 1) % len(h)]
		ang = math.atan2(z1 - z0, x1 - x0)
		c, s = math.cos(ang), math.sin(ang)
		us = [p[0] * c + p[1] * s for p in h]
		vs = [-p[0] * s + p[1] * c for p in h]
		w, d = max(us) - min(us), max(vs) - min(vs)
		if best is None or w * d < best[0]:
			a = math.degrees(ang) if w >= d else math.degrees(ang) + 90.0
			best = (w * d, max(w, d), min(w, d), a % 180.0)
	return best[1:] if best else (0, 0, 0)


def pip(x, z, poly):
	inside = False
	n = len(poly)
	j = n - 1
	for i in range(n):
		xi, zi = poly[i]; xj, zj = poly[j]
		if (zi > z) != (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi + 1e-12) + xi:
			inside = not inside
		j = i
	return inside


def raster(poly, cell=1.0):
	xs = [p[0] for p in poly]; zs = [p[1] for p in poly]
	out = set()
	i0, i1 = int(math.floor(min(xs) / cell)), int(math.ceil(max(xs) / cell))
	j0, j1 = int(math.floor(min(zs) / cell)), int(math.ceil(max(zs) / cell))
	for i in range(i0, i1 + 1):
		for j in range(j0, j1 + 1):
			if pip((i + 0.5) * cell, (j + 0.5) * cell, poly):
				out.add((i, j))
	return out


def raster_tri(t, cell):
	ax, az, bx, bz, cx, cz = t[:6]
	i0, i1 = int(math.floor(min(ax, bx, cx) / cell)), int(math.floor(max(ax, bx, cx) / cell))
	j0, j1 = int(math.floor(min(az, bz, cz) / cell)), int(math.floor(max(az, bz, cz) / cell))
	den = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz)
	if abs(den) < 1e-9:
		return
	for i in range(i0, i1 + 1):
		px = (i + 0.5) * cell
		for j in range(j0, j1 + 1):
			pz = (j + 0.5) * cell
			l1 = ((bz - cz) * (px - cx) + (cx - bx) * (pz - cz)) / den
			l2 = ((cz - az) * (px - cx) + (ax - cx) * (pz - cz)) / den
			if l1 >= -1e-6 and l2 >= -1e-6 and 1 - l1 - l2 >= -1e-6:
				yield (i, j)


# ------------------------------------------------------------------- red vial
class RoadIndex:
	def __init__(self, roads, driveable_only=True):
		self.pieces = []
		self.grid = defaultdict(list)
		for r in roads:
			if driveable_only and not r["driveable"]:
				continue
			pts = r["points"]
			for k in range(len(pts) - 1):
				idx = len(self.pieces)
				self.pieces.append((tuple(pts[k]), tuple(pts[k + 1]), r["width"] * 0.5, r))
				xs = (pts[k][0], pts[k + 1][0]); zs = (pts[k][1], pts[k + 1][1])
				for gi in range(int(min(xs) // 20) - 1, int(max(xs) // 20) + 2):
					for gj in range(int(min(zs) // 20) - 1, int(max(zs) // 20) + 2):
						self.grid[(gi, gj)].append(idx)

	def signed(self, x, z):
		best, br = 1e9, None
		for idx in self.grid.get((int(x // 20), int(z // 20)), ()):
			a, b, hw, r = self.pieces[idx]
			d = seg_dist((x, z), a, b) - hw
			if d < best:
				best, br = d, r
		return best, br


def audit_roads(roads, rep):
	dr = [r for r in roads if r["driveable"]]
	# Componentes conexas por nodos OSM compartidos (independiente de RoadSystem).
	n2r = defaultdict(set)
	for r in dr:
		for n in r["node_ids"]:
			n2r[n].add(r["id"])
	adj = defaultdict(set)
	for ids in n2r.values():
		for a in ids:
			adj[a] |= ids - {a}
	seen, comps = set(), []
	for r in dr:
		if r["id"] in seen:
			continue
		stack, comp = [r["id"]], []
		seen.add(r["id"])
		while stack:
			u = stack.pop(); comp.append(u)
			for v in adj[u]:
				if v not in seen:
					seen.add(v); stack.append(v)
		comps.append(comp)
	comps.sort(key=len, reverse=True)
	byid = {r["id"]: r for r in roads}
	rep["red_vial"] = {
		"tramos_conducibles": len(dr),
		"tramos_totales": len(roads),
		"componentes": len(comps),
		"componentes_menores": [[byid[i]["name"] for i in c] for c in comps[1:]],
	}
	# Superposición de calzadas sin nodo compartido: duplicadas o cruces sin intersección.
	pieces = []
	for r in roads:
		if not (r["driveable"] or r["highway"] in ("pedestrian", "living_street")):
			continue
		pts = r["points"]
		for k in range(len(pts) - 1):
			pieces.append((tuple(pts[k]), tuple(pts[k + 1]), r))
	grid = defaultdict(list)
	for i, (a, b, r) in enumerate(pieces):
		for gi in range(int(min(a[0], b[0]) // 25), int(max(a[0], b[0]) // 25) + 1):
			for gj in range(int(min(a[1], b[1]) // 25), int(max(a[1], b[1]) // 25) + 1):
				grid[(gi, gj)].append(i)
	nodes_of = {r["id"]: set(r["node_ids"]) for r in roads}
	pts_of_node = {}
	for r in roads:
		for n, p in zip(r["node_ids"], r["points"]):
			pts_of_node[n] = tuple(p)
	found = {}
	checked = set()
	for cell, idxs in grid.items():
		for x in range(len(idxs)):
			for y in range(x + 1, len(idxs)):
				i, j = idxs[x], idxs[y]
				if (i, j) in checked:
					continue
				checked.add((i, j))
				a, b, ra = pieces[i]; c, d, rb = pieces[j]
				if ra["id"] == rb["id"]:
					continue
				lim = (ra["width"] + rb["width"]) * 0.5 - 0.3
				dist = segseg_dist(a, b, c, d)
				if dist >= lim:
					continue
				shared = nodes_of[ra["id"]] & nodes_of[rb["id"]]
				mid = ((a[0] + b[0] + c[0] + d[0]) / 4, (a[1] + b[1] + c[1] + d[1]) / 4)
				# Contacto esperable alrededor de un nodo compartido (radio = ancho mayor).
				near_shared = any(math.hypot(pts_of_node[n][0] - mid[0], pts_of_node[n][1] - mid[1]) < max(ra["width"], rb["width"]) * 1.6 + 4 for n in shared if n in pts_of_node)
				if near_shared:
					continue
				# Paralelismo: duplicada si los tramos van casi paralelos.
				va = (b[0] - a[0], b[1] - a[1]); vb = (d[0] - c[0], d[1] - c[1])
				la, lb = math.hypot(*va), math.hypot(*vb)
				cosang = abs(va[0] * vb[0] + va[1] * vb[1]) / max(la * lb, 1e-9)
				kind = "paralelas_superpuestas" if cosang > 0.94 else "cruce_sin_nodo"
				key = (min(ra["id"], rb["id"]), max(ra["id"], rb["id"]))
				if key not in found:
					found[key] = {"tipo": kind, "a": "%s (%s, %s m, osm %s)" % (ra["name"] or "?", ra["highway"], ra["width"], ra["osm_id"]),
						"b": "%s (%s, %s m, osm %s)" % (rb["name"] or "?", rb["highway"], rb["width"], rb["osm_id"]),
						"pos": [round(mid[0], 1), round(mid[1], 1)], "dist_ejes": round(dist, 2), "limite": round(lim, 2)}
	rep["calzadas_superpuestas"] = sorted(found.values(), key=lambda f: (f["tipo"], f["dist_ejes"]))


# ------------------------------------------------------------------ superficies
def audit_ground(dump, rep):
	levels = defaultdict(float)   # (y, color, path) -> área
	cells = defaultdict(list)     # celda -> [(y, sid)]
	surf = []
	culled = []
	for g in dump["ground"]:
		up = [t for t in g["tris"] if t[7] == 1]
		down = [t for t in g["tris"] if t[7] == -1]
		# Malla procedural (ArrayMesh) cuyas caras superiores quedaron con el orden
		# de vértices invertido: el renderer las descarta (cull_back) y no se ven
		# desde arriba. Se reportan y se analizan igual, como si se vieran.
		procedural = not any(k in g["path"] for k in ("@MeshInstance3D@",)) or g["path"].endswith("Baked")
		if down and procedural and g["path"].split("/")[0] in ("RoadNetwork", "Intersections", "Sidewalks", "District_SantiagoCentro"):
			area = sum(abs((t[2] - t[0]) * (t[5] - t[1]) - (t[4] - t[0]) * (t[3] - t[1])) * 0.5 for t in down)
			if area > 1.0:
				culled.append({"nodo": g["path"], "color": g["color"], "y": sorted({t[6] for t in down}), "area_invisible_m2": round(area),
					"area_visible_m2": round(sum(abs((t[2] - t[0]) * (t[5] - t[1]) - (t[4] - t[0]) * (t[3] - t[1])) * 0.5 for t in up)),
					"ejemplo": [round((down[0][0] + down[0][2] + down[0][4]) / 3, 1), round((down[0][1] + down[0][3] + down[0][5]) / 3, 1)]})
				up = up + [t[:7] + [1] for t in down]
		if not up:
			continue
		# El plano base del mundo (y = 0, enorme) se trata aparte.
		if g["path"].startswith("RoadNetwork/") and all(abs(t[6]) < 1e-4 for t in up) and len(up) <= 4:
			rep["plano_base"] = g["path"]
			continue
		sid = len(surf)
		surf.append(g)
		for t in up:
			a = abs((t[2] - t[0]) * (t[5] - t[1]) - (t[4] - t[0]) * (t[3] - t[1])) * 0.5
			levels[(round(t[6], 4), g["color"], g["path"].split("/")[0] + "/" + g["path"].split("/")[-1])] += a
			for c in raster_tri(t, CELL):
				cells[c].append((t[6], sid))
	# Jerarquía de alturas.
	tab = []
	for (y, col, path), area in sorted(levels.items()):
		if area < 2.0:
			continue
		spec = [n for n, lo, hi in SPEC_Y if lo - 1e-4 <= y <= hi + 1e-4]
		tab.append({"y": y, "color": col, "nodo": path, "area_m2": round(area), "nivel_spec": spec[0] if spec else "—"})
	rep["alturas_suelo"] = tab
	# Z-fighting: pares de superficies distintas a < ZF_DY con colores distintos.
	pairs = defaultdict(lambda: [0, None])
	for c, lst in cells.items():
		if len(lst) < 2:
			continue
		lst = sorted(set(lst))
		for x in range(len(lst)):
			for y in range(x + 1, len(lst)):
				(ya, sa), (yb, sb) = lst[x], lst[y]
				if sa == sb or abs(ya - yb) >= ZF_DY:
					continue
				ga, gb = surf[sa], surf[sb]
				if ga["color"] == gb["color"]:
					continue
				key = tuple(sorted([(ga["path"], ga["color"], ya), (gb["path"], gb["color"], yb)]))
				pairs[key][0] += 1
				if pairs[key][1] is None:
					pairs[key][1] = [round((c[0] + 0.5) * CELL, 1), round((c[1] + 0.5) * CELL, 1)]
	zf = []
	for key, (n, pos) in pairs.items():
		area = n * CELL * CELL
		if area < ZF_MIN_AREA:
			continue
		(pa, ca, ya), (pb, cb, yb) = key
		zf.append({"a": "%s #%s y=%.4f" % (pa, ca, ya), "b": "%s #%s y=%.4f" % (pb, cb, yb),
			"dy_mm": round(abs(ya - yb) * 1000, 1), "area_m2": area, "ejemplo": pos})
	zf.sort(key=lambda z: (z["dy_mm"], -z["area_m2"]))
	rep["zfighting_suelo"] = zf
	rep["superficies_invisibles_desde_arriba"] = culled
	return cells, surf


# ------------------------------------------------------------------- edificios
def group_key(path):
	"""Edificio = nodo padre de la malla (sin la malla), con un máximo de 3 niveles."""
	parts = path.split("/")
	if len(parts) > 1:
		parts = parts[:-1]
	return "/".join(parts[:3])


def load_osm_buildings():
	d = json.load(open(RAW))
	nodes = {e["id"]: local(e["lat"], e["lon"]) for e in d["elements"] if e["type"] == "node"}
	ways = {e["id"]: e for e in d["elements"] if e["type"] == "way"}
	out = []
	for e in d["elements"]:
		t = e.get("tags", {})
		if not (t.get("building") or t.get("building:part") or (t.get("height") and t.get("name"))):
			continue
		rings = []
		holes = []
		if e["type"] == "way":
			rings = [[nodes[n] for n in e["nodes"] if n in nodes]]
		elif e["type"] == "relation":
			holes = [[nodes[n] for n in ways[m["ref"]]["nodes"] if n in nodes] for m in e.get("members", [])
				if m["type"] == "way" and m.get("role") == "inner" and m["ref"] in ways]
			holes = [h[:-1] if h and h[0] == h[-1] else h for h in holes if len(h) >= 4]
			segs = [[nodes[n] for n in ways[m["ref"]]["nodes"] if n in nodes] for m in e.get("members", [])
				if m["type"] == "way" and m.get("role") == "outer" and m["ref"] in ways]
			# Encadenar tramos en anillos.
			while segs:
				ring = segs.pop(0)
				changed = True
				while changed and ring[0] != ring[-1]:
					changed = False
					for k, s in enumerate(segs):
						if s[0] == ring[-1]:
							ring += s[1:]; segs.pop(k); changed = True; break
						if s[-1] == ring[-1]:
							ring += s[-2::-1]; segs.pop(k); changed = True; break
				rings.append(ring)
		for ring in rings:
			if len(ring) >= 4:
				out.append({"id": "%s/%s" % (e["type"], e["id"]), "name": t.get("name", ""), "poly": ring[:-1] if ring[0] == ring[-1] else ring, "holes": holes,
					"height": t.get("height") or (t.get("building:levels") and "%s pisos" % t["building:levels"]) or ""})
	return out


def _components(cells):
	"""Componentes 4-conexas de un conjunto de celdas."""
	left = set(cells)
	out = []
	while left:
		seed = left.pop()
		comp = {seed}
		stack = [seed]
		while stack:
			i, j = stack.pop()
			for n in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
				if n in left:
					left.remove(n)
					comp.add(n)
					stack.append(n)
		out.append(comp)
	return out


def _cells_hull(cells):
	pts = []
	for i, j in cells:
		pts += [(i, j), (i + 1, j), (i, j + 1), (i + 1, j + 1)]
	return hull(pts)


def audit_buildings(dump, ridx, rep):
	"""Huella de cada edificio = techos visibles (caras horizontales > 2 m) o, si no
	hay, envolventes de sus mallas. Los grupos que fusionan varios edificios en
	una malla se separan en componentes conexas. Cada componente se compara con
	la unión de los edificios OSM que caen mayormente dentro de ella."""
	groups = defaultdict(lambda: {"vols": [], "ymax": 0.0, "ymin": 1e9})
	for v in dump["volumes"]:
		k = group_key(v["path"])
		if k.startswith(NON_BUILDING) or "Skeleton3D" in v["path"]:
			continue
		g = groups[k]
		g["vols"].append(v)
		g["ymax"] = max(g["ymax"], v["aabb"][4])
		g["ymin"] = min(g["ymin"], v["aabb"][1])
	osm = load_osm_buildings()
	for ob in osm:
		xs = [p[0] for p in ob["poly"]]; zs = [p[1] for p in ob["poly"]]
		ob["bbox"] = (min(xs), min(zs), max(xs), max(zs))
		ob["_cells"] = None
	res = []
	foot_cells = {}
	for k, g in groups.items():
		if g["ymax"] - max(g["ymin"], 0.0) < 5.0:
			continue  # no es edificio (bancas, piletas, mobiliario)
		cells = set()
		for v in g["vols"]:
			for t in v.get("roofs", []):
				cells |= set(raster_tri(t, 1.0))
		if not cells:
			for v in g["vols"]:
				if v["aabb"][4] < 2.5 or len(v["foot"]) < 3:
					continue
				h = hull([tuple(p) for p in v["foot"]])
				if len(h) >= 3 and poly_area(h) > 1.0:
					cells |= raster(h)
		comps = [c for c in _components(cells) if len(c) >= 20]
		for n, comp in enumerate(comps):
			name = k if len(comps) == 1 else "%s#%d" % (k, n + 1)
			foot_cells[name] = comp
			hh = _cells_hull(comp)
			cx = sum(c[0] + 0.5 for c in comp) / len(comp)
			cz = sum(c[1] + 0.5 for c in comp) / len(comp)
			L, W, ang = min_rect(hh)
			on_road = [c for c in comp if ridx.signed(c[0] + 0.5, c[1] + 0.5)[0] < 0.0]
			road_names = sorted({ridx.signed(c[0] + 0.5, c[1] + 0.5)[1]["name"] for c in on_road})
			bx0, bz0 = min(p[0] for p in hh) - 5, min(p[1] for p in hh) - 5
			bx1, bz1 = max(p[0] for p in hh) + 5, max(p[1] for p in hh) + 5
			matched, covered = [], set()
			for ob in osm:
				x0, z0, x1, z1 = ob["bbox"]
				if x1 < bx0 or x0 > bx1 or z1 < bz0 or z0 > bz1:
					continue
				if ob["_cells"] is None:
					ob["_cells"] = raster(ob["poly"])
					for h in ob.get("holes", []):
						ob["_cells"] -= raster(h)
				inter = comp & ob["_cells"]
				covered |= inter
				if ob["_cells"] and len(inter) >= 0.5 * len(ob["_cells"]):
					matched.append(ob)
			if not matched:
				best = max((ob for ob in osm if ob["_cells"]), key=lambda ob: len(comp & ob["_cells"]), default=None)
				if best is not None and comp & best["_cells"]:
					matched = [best]
			row = {"grupo": name, "altura_m": round(g["ymax"], 1), "centro": [round(cx, 1), round(cz, 1)],
				"rect_LxW": [round(L, 1), round(W, 1)], "angulo": round(ang, 1), "huella_m2": len(comp),
				"pct_dentro_de_algún_edificio_osm": round(100 * len(covered) / len(comp)),
				"pct_sobre_calzada": round(100 * len(on_road) / len(comp), 1), "calzadas": road_names}
			if matched:
				ucells = set().union(*[ob["_cells"] for ob in matched])
				upts = [p for ob in matched for p in ob["poly"]]
				ocx = sum(c[0] + 0.5 for c in ucells) / len(ucells)
				ocz = sum(c[1] + 0.5 for c in ucells) / len(ucells)
				oL, oW, oang = min_rect(upts) if len(matched) == 1 else min_rect(_cells_hull(ucells))
				da = abs(((ang - oang) + 90) % 180 - 90)
				names = [ob["name"] for ob in matched if ob["name"]]
				row["osm"] = {"id": ",".join(ob["id"] for ob in matched[:6]) + ("…" if len(matched) > 6 else ""),
					"n_edificios": len(matched), "nombre": "; ".join(names[:3]), "altura": matched[0]["height"],
					"centro": [round(ocx, 1), round(ocz, 1)], "rect_LxW": [round(oL, 1), round(oW, 1)], "angulo": round(oang, 1),
					"iou": round(len(comp & ucells) / len(comp | ucells), 2),
					"desfase_centro_m": round(math.hypot(cx - ocx, cz - ocz), 1), "dif_angulo": round(da, 1)}
			res.append(row)
	res.sort(key=lambda r: r["grupo"])
	rep["edificios"] = res
	ks = list(foot_cells)
	ov = []
	for i in range(len(ks)):
		for j in range(i + 1, len(ks)):
			inter = foot_cells[ks[i]] & foot_cells[ks[j]]
			if len(inter) >= 2:
				c = next(iter(inter))
				ov.append({"a": ks[i], "b": ks[j], "area_m2": len(inter), "ejemplo": [c[0] + 0.5, c[1] + 0.5]})
	rep["solapes_edificios"] = sorted(ov, key=lambda o: -o["area_m2"])


def audit_props(dump, ridx, rep):
	hits = defaultdict(list)
	for p in dump["points"]:
		d, r = ridx.signed(p["pos"][0], p["pos"][2])
		if d < 0.0:
			hits[p["group"]].append({"nombre": p["name"], "pos": [round(p["pos"][0], 1), round(p["pos"][2], 1)], "dentro_m": round(-d, 2), "calle": r["name"]})
	for mm in dump["multimesh"]:
		for q in mm["positions"]:
			d, r = ridx.signed(q[0], q[2])
			if d < 0.0:
				hits["multimesh:" + mm["path"]].append({"pos": [q[0], q[2]], "dentro_m": round(-d, 2), "calle": r["name"]})
	# Volúmenes bajos (mobiliario, zócalos, bordes) cuya huella cae en calzada.
	for v in dump["volumes"]:
		k = group_key(v["path"])
		if k.startswith(("RoadNetwork", "Sidewalks", "Intersections", "District_", "AndesCordillera", "SantiagoVegetation")):
			continue
		if v["aabb"][1] > 3.0:
			continue  # voladizo en altura (brazos de semáforo, letreros colgantes)
		pts = v["foot"] or []
		bad = [p for p in pts if ridx.signed(p[0], p[1])[0] < -0.05]
		if bad:
			d, r = ridx.signed(bad[0][0], bad[0][1])
			hits["volumen:" + k].append({"malla": v["path"], "pos": [round(bad[0][0], 1), round(bad[0][1], 1)], "dentro_m": round(-d, 2), "calle": r["name"], "puntos": len(bad)})
	rep["invasiones_calzada"] = {k: {"n": len(v), "muestras": v[:6]} for k, v in sorted(hits.items())}


SECTOR_PATH = ROOT + "/data/osm/santiago_centro.json"
SECTOR_MARGIN = 20.0


def in_sector(p, bounds):
	return (bounds["west_x"] - SECTOR_MARGIN <= p[0] <= bounds["east_x"] + SECTOR_MARGIN
		and bounds["north_z"] - SECTOR_MARGIN <= p[1] <= bounds["south_z"] + SECTOR_MARGIN)


def selfintersects(p):
	n = len(p)
	for i in range(n):
		for j in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			if segs_intersect(p[i], p[(i + 1) % n], p[j], p[(j + 1) % n]):
				return True
	return False


def audit_blocks(sector, cells, surf, rep):
	"""C2: cada manzana debe quedar cubierta (>= 90 %) por alguna superficie
	elevada visible (lote, plaza, explanada) y sus polígonos no deben autointersectarse."""
	elevated = set()
	for c, lst in cells.items():
		if any(y > 0.1 for y, sid in lst):
			elevated.add(c)
	out = []
	for b in sector["blocks"]:
		lot = [tuple(p) for p in b.get("lot_polygon", [])]
		walk = [tuple(p) for p in b.get("sidewalk_polygon", [])]
		if len(lot) < 3:
			out.append({"manzana": b["id"], "problema": "sin lot_polygon"})
			continue
		rc = raster(lot, CELL)
		cov = len(rc & elevated) / max(1, len(rc))
		probs = []
		if cov < 0.9:
			probs.append("suelo %.0f%%" % (cov * 100))
		if selfintersects(lot):
			probs.append("lot_polygon autointersectado")
		if len(walk) >= 3 and selfintersects(walk):
			probs.append("sidewalk_polygon autointersectado")
		if probs:
			out.append({"manzana": b["id"], "centro": [round(b["center"][0]), round(b["center"][1])], "problema": ", ".join(probs)})
	rep["manzanas"] = {"total": len(sector["blocks"]), "con_problemas": out}


def audit_elevated_on_road(dump, cells, surf, ridx, bounds, rep):
	"""C4: superficie elevada (y > 0.1: paseo, vereda, lote, plaza) encima de una
	calzada vehicular, lejos de los cruces (> 1.2 × ancho de la calzada del nodo)."""
	node_pos = defaultdict(list)
	for r in dump["roads"]:
		for n, p in zip(r["node_ids"], r["points"]):
			node_pos[n].append((tuple(p), r["width"], r["driveable"]))
	junctions = []
	for n, lst in node_pos.items():
		if len(lst) >= 2 and any(d for _, _, d in lst):
			junctions.append((lst[0][0], max(w for _, w, _ in lst)))
	jgrid = defaultdict(list)
	for (x, z), w in junctions:
		jgrid[(int(x // 30), int(z // 30))].append((x, z, w))
	hits = defaultdict(lambda: [0, None])
	for c, lst in cells.items():
		x, z = (c[0] + 0.5) * CELL, (c[1] + 0.5) * CELL
		if not in_sector((x, z), bounds):
			continue
		top = [sid for y, sid in lst if y > 0.1]
		if not top:
			continue
		d, r = ridx.signed(x, z)
		if d > -0.5:
			continue
		near = False
		for gi in (int(x // 30) - 1, int(x // 30), int(x // 30) + 1):
			for gj in (int(z // 30) - 1, int(z // 30), int(z // 30) + 1):
				for jx, jz, w in jgrid.get((gi, gj), ()):
					if math.hypot(x - jx, z - jz) < w * 1.2:
						near = True
		if near:
			continue
		key = (surf[top[0]]["path"], r["name"])
		hits[key][0] += 1
		if hits[key][1] is None:
			hits[key][1] = [round(x, 1), round(z, 1)]
	rep["superficies_sobre_calzada"] = sorted([{"superficie": k[0], "calle": k[1], "area_m2": n * CELL * CELL, "ejemplo": pos}
		for k, (n, pos) in hits.items() if n * CELL * CELL >= 2.0], key=lambda h: -h["area_m2"])


def audit_tunnels(dump, rep):
	"""A1: vías OSM con tunnel=yes, layer<0 o area=yes dibujadas como calzada o paseo."""
	d = json.load(open(RAW))
	bad = {}
	for e in d["elements"]:
		if e["type"] != "way":
			continue
		t = e.get("tags", {})
		reason = []
		if t.get("tunnel") in ("yes", "building_passage") or t.get("covered") == "yes":
			reason.append("tunnel=" + t.get("tunnel", t.get("covered", "")))
		try:
			if int(t.get("layer", "0")) < 0:
				reason.append("layer=" + t["layer"])
		except ValueError:
			pass
		if t.get("area") == "yes":
			reason.append("area=yes")
		if reason:
			bad[e["id"]] = ",".join(reason)
	out = []
	for r in dump["roads"]:
		if r["osm_id"] in bad and (r["driveable"] or r["highway"] in ("pedestrian", "living_street")):
			out.append({"osm": r["osm_id"], "nombre": r["name"], "highway": r["highway"], "motivo": bad[r["osm_id"]], "pos": r["points"][len(r["points"]) // 2]})
	rep["vias_no_superficiales_dibujadas"] = out


def audit_actors(dump, ridx, rep):
	"""A5: vehículos estacionados fuera de la calzada o en cruces, vehículos de
	tráfico fuera de la calzada y personajes sobre la calzada (fuera de un cruce)."""
	node_pos = defaultdict(list)
	for r in dump["roads"]:
		if r["driveable"]:
			for n, p in zip(r["node_ids"], r["points"]):
				node_pos[n].append((tuple(p), r["width"]))
	junctions = [(lst[0][0], max(w for _, w in lst)) for lst in node_pos.values() if len(lst) >= 2]
	out = []
	for a in dump.get("actors", []):
		if a["name"] in ("Player", "Jugador") or "Player" in a["path"]:
			continue
		x, z = a["pos"][0], a["pos"][2]
		d, r = ridx.signed(x, z)
		jd = min((math.hypot(x - jx, z - jz) - w * 0.7 for (jx, jz), w in junctions), default=99)
		prob = None
		if a["kind"] == "vehicle":
			corners = [tuple(c) for c in a.get("corners", [])]
			off = [c for c in corners if ridx.signed(*c)[0] > 0.2]
			if d > 0.0:
				prob = "vehículo fuera de la calzada (%.1f m)" % d
			elif off:
				prob = "vehículo con %d esquinas fuera de la calzada (vereda)" % len(off)
			elif not a["ai"] and jd < 0.0:
				prob = "estacionado dentro de un cruce"
		else:
			if d < -0.3 and jd > 0.0:
				prob = "personaje sobre la calzada (%.1f m adentro)" % -d
		if prob:
			out.append({"actor": a["path"], "pos": [round(x, 1), round(z, 1)], "calle": r["name"] if r else "", "problema": prob})
	rep["actores"] = {"total": len(dump.get("actors", [])), "problemas": out}


STEP_MAX = 0.16      # escalón máximo que un personaje debe poder subir sin trabarse
WALL_MIN = 0.6       # sobre esto es un muro/obstáculo intencional (borde de pileta, zócalo)


def audit_walkability(dump, cells, surf, rep):
	"""A6: transitabilidad. (1) Escalones de colisión entre 0.16 y 0.6 m en suelo
	bajo; (2) colisión invisible: suelo de colisión > 5 cm sobre la superficie
	visible más alta de esa celda; (3) caminantes de prueba que se traban."""
	import base64, array
	hm = dump.get("heightmap")
	out = {"escalones": [], "colision_invisible": [], "caminantes": [], "trabados": []}
	if hm:
		h = array.array("f"); h.frombytes(base64.b64decode(hm["h"]))
		ids = array.array("i"); ids.frombytes(base64.b64decode(hm["ids"]))
		nx, nz, x0, z0 = hm["nx"], hm["nz"], hm["x0"], hm["z0"]
		names = hm["colliders"]
		# Superficie visible más alta por celda de 1 m (capa de suelo < 1.2 m).
		vis = {}
		for c, lst in cells.items():
			key = (int(math.floor((c[0] + 0.5) * CELL)), int(math.floor((c[1] + 0.5) * CELL)))
			y = max(y for y, sid in lst)
			if y > vis.get(key, -1):
				vis[key] = y
		steps = defaultdict(lambda: [0, None, 0.0])
		for iz in range(nz):
			for ix in range(nx):
				k = iz * nx + ix
				a = h[k]
				if a < -5 or a > 1.0:
					continue
				for jx, jz in ((ix + 1, iz), (ix, iz + 1)):
					if jx >= nx or jz >= nz:
						continue
					b = h[jz * nx + jx]
					if b < -5 or b > 1.0:
						continue
					dy = abs(a - b)
					if STEP_MAX < dy < WALL_MIN:
						hi = k if a > b else jz * nx + jx
						key = names[ids[hi]] if ids[hi] >= 0 else "?"
						e = steps[(key, round(min(a, b), 2), round(max(a, b), 2))]
						e[0] += 1
						e[2] = max(e[2], dy)
						if e[1] is None:
							e[1] = [round(x0 + ix + 1, 1), round(z0 + iz + 1, 1)]
				# Colisión invisible: tope de colisión sobre lo visible.
				wx, wz = int(math.floor(x0 + ix + 0.5)), int(math.floor(z0 + iz + 0.5))
				v = vis.get((wx, wz), 0.0)
				if a - v > 0.05 and ids[k] >= 0 and "SantiagoCentroWorld" in names[ids[k]]:
					key = names[ids[k]]
					e = steps.setdefault(("__invisible__", key), [0, [wx + 0.5, wz + 0.5], 0.0])
					e[0] += 1
					e[2] = max(e[2], a - v)
		for k, (n, pos, dy) in steps.items():
			if k[0] == "__invisible__":
				if n >= 2:
					out["colision_invisible"].append({"cuerpo": k[1], "m2": n, "sobre_visible_m": round(dy, 2), "ejemplo": pos})
			elif n >= 2:
				out["escalones"].append({"cuerpo_alto": k[0], "de_y": k[1], "a_y": k[2], "largo_m": n, "max_dy": round(dy, 2), "ejemplo": pos})
		out["escalones"].sort(key=lambda e: -e["largo_m"])
		out["colision_invisible"].sort(key=lambda e: -e["m2"])
	walk = dump.get("walk", [])
	for w in walk:
		st = w.get("trabado")
		if not st:
			continue
		contra = st.get("contra", "")
		py, ny = st.get("punto_y"), st.get("normal_y")
		foot = st["pos"][1]
		# Trabado por un borde bajo (trampa) o por un muro/actor (esperable).
		low = py is not None and (py - foot) < 0.5
		actor = any(t in contra for t in ("Oficinista", "Rata", "Carabinero", "Sedan", "Taxi", "Bus", "Trafico", "Camaro", "Suv", "Camioneta", "veh"))
		kind = "actor" if actor else ("borde_bajo" if low else "muro")
		out["trabados"].append({"ruta": w["ruta"], "tipo": w["tipo"], "pos": st["pos"], "contra": contra, "punto_y": py, "normal_y": ny, "clase": kind})
	out["caminantes"] = {"total": len(walk), "llegaron": sum(1 for w in walk if w["llego"]),
		"trabados": len(out["trabados"]), "en_borde_bajo": sum(1 for t in out["trabados"] if t["clase"] == "borde_bajo")}
	rep["transitabilidad"] = out


# Umbrales de aceptación de edificios contra OSM.
BLD_MAX_OFFSET = 2.0
BLD_MIN_IOU = 0.75
BLD_MAX_ANGLE = 3.0


def verdicts(rep, bounds):
	"""Resumen PASA/FALLA por hallazgo de la auditoría base (C1–C4, A1–A5)."""
	v = []
	def add(code, name, ok, detail):
		v.append({"id": code, "nombre": name, "resultado": "PASA" if ok else "FALLA", "detalle": detail})
	inv = rep["superficies_invisibles_desde_arriba"]
	add("C1", "superficies de suelo visibles desde arriba", not inv,
		"%d mallas, %d m² invisibles" % (len(inv), sum(c["area_invisible_m2"] for c in inv)))
	mz = rep["manzanas"]["con_problemas"]
	add("C2", "manzanas con suelo y polígonos válidos", not mz, "%d/%d manzanas con problemas" % (len(mz), rep["manzanas"]["total"]))
	zf = rep["zfighting_suelo"]
	add("C3", "sin z-fighting en la capa de suelo (Δy < 4 mm)", not zf, "%d pares, %.0f m²" % (len(zf), sum(z["area_m2"] for z in zf)))
	so = rep["superficies_sobre_calzada"]
	add("C4", "nada elevado sobre la calzada fuera de cruces", not so, "%d casos, %.0f m²" % (len(so), sum(x["area_m2"] for x in so)))
	# A1b/A1c: solo pares calzada–calzada (los paseos van en C4/A1a).
	sup = [x for x in rep["calzadas_superpuestas"] if in_sector(x["pos"], bounds)
		and "(pedestrian," not in x["a"] and "(pedestrian," not in x["b"]]
	tun = rep["vias_no_superficiales_dibujadas"]
	par = [x for x in sup if x["tipo"] == "paralelas_superpuestas"]
	crs = [x for x in sup if x["tipo"] == "cruce_sin_nodo"]
	add("A1a", "sin túneles ni áreas dibujados como vías", not tun, "%d vías" % len(tun))
	add("A1b", "sin calzadas duplicadas en paralelo", not par, "%d pares en el sector" % len(par))
	add("A1c", "todo cruce de calzadas tiene nodo de intersección", not crs, "%d cruces sin nodo en el sector" % len(crs))
	add("A1d", "red vial conexa", rep["red_vial"]["componentes"] == 1, "%d componentes" % rep["red_vial"]["componentes"])
	bad_y = [h for h in rep["alturas_spec"] if not h["ok"]]
	add("A2", "jerarquía de alturas Y", not bad_y, "; ".join("%s=%s (pide %s)" % (h["capa"], h["medido"], h["pide"]) for h in bad_y) or "ok")
	bb = []
	for e in rep["edificios"]:
		o = e.get("osm")
		if not o:
			continue
		probs = []
		if o["desfase_centro_m"] > BLD_MAX_OFFSET:
			probs.append("desfase %.1f m" % o["desfase_centro_m"])
		if o["iou"] < BLD_MIN_IOU:
			probs.append("IoU %.2f" % o["iou"])
		if o["dif_angulo"] > BLD_MAX_ANGLE:
			probs.append("ángulo %.1f°" % o["dif_angulo"])
		if e["pct_sobre_calzada"] > 0:
			probs.append("%.1f%% sobre calzada" % e["pct_sobre_calzada"])
		if probs:
			bb.append("%s: %s" % (e["grupo"].split("/")[-1], ", ".join(probs)))
	add("A3", "edificios en su huella OSM (≤ %.0f m, IoU ≥ %.2f, ≤ %.0f°, 0 %% calzada)" % (BLD_MAX_OFFSET, BLD_MIN_IOU, BLD_MAX_ANGLE),
		not bb and not rep["solapes_edificios"], "%d edificios fuera; %d solapes. %s" % (len(bb), len(rep["solapes_edificios"]), " | ".join(bb)))
	ic = rep["invasiones_calzada"]
	add("A4", "volúmenes, props, árboles y personas fuera de la calzada", not ic, ", ".join("%s=%d" % (k, x["n"]) for k, x in ic.items()) or "0")
	tr = rep.get("transitabilidad", {})
	low = [t for t in tr.get("trabados", []) if t["clase"] == "borde_bajo"]
	add("A6", "transitable: sin escalones de 0.16–0.6 m, sin colisión invisible, caminantes sin trabarse en bordes bajos",
		not tr.get("escalones") and not tr.get("colision_invisible") and not low,
		"%d bordes con escalón, %d colisiones invisibles, %d caminantes trabados en borde bajo (de %d)" % (
			len(tr.get("escalones", [])), len(tr.get("colision_invisible", [])), len(low), tr.get("caminantes", {}).get("total", 0)))
	ac = rep["actores"]["problemas"]
	add("A5", "vehículos y personajes bien ubicados", not ac, "%d de %d actores con problemas" % (len(ac), rep["actores"]["total"]))
	return v


def check_spec_heights(dump, rep):
	"""A2: alturas de cada capa (por nombre de malla o, en plazas, por color)."""
	ys = defaultdict(set)
	for g in dump["ground"]:
		# Caras hacia arriba; en las mallas de suelo invertidas (C1), también las otras.
		tris = [t for t in g["tris"] if t[7] == 1] or ([] if "@MeshInstance3D@" in g["path"] or g["path"].endswith("Baked") else g["tris"])
		top = [t[6] for t in tris]
		if not top:
			continue
		name = g["path"]
		col = g["color"]
		rgb = tuple(int(col[i:i + 2], 16) for i in (0, 2, 4)) if len(col) == 6 else (0, 0, 0)
		if name.endswith(("AsphaltRoads", "PrimaryRoads")):
			ys["asfalto"].update(top)
		elif name.endswith("IntersectionPads"):
			ys["intersecciones"].update(top)
		elif name.endswith(("MarkingsWhite", "MarkingsYellow")):
			ys["demarcaciones"].update(top)
		elif name.endswith("SidewalkMeshes"):
			ys["veredas"].update(top)
		elif name.endswith("SidewalkTileJoints"):
			ys["juntas"].update(top)
		elif (name.split("/")[0] in ("PlazaDeArmasSector", "BarrioCivico") or "Plaza" in name) and "Edificio" not in name:
			if rgb[1] > rgb[0] + 20 and rgb[1] > rgb[2] + 10:
				ys["prados"].add(max(top))
			elif rgb[2] > rgb[0] + 40:
				# Solo espejos de agua (> 200 m²); las piletas elevadas no cuentan.
				area = sum(abs((t[2] - t[0]) * (t[5] - t[1]) - (t[4] - t[0]) * (t[3] - t[1])) * 0.5 for t in tris if t[6] == max(top))
				if area > 200:
					ys["lámina de agua"].add(max(top))
			else:
				area = sum(abs((t[2] - t[0]) * (t[5] - t[1]) - (t[4] - t[0]) * (t[3] - t[1])) * 0.5 for t in tris if t[6] == max(top))
				if area > 2000:
					ys["explanadas"].add(max(top))
	spec = {"asfalto": (0.02, 0.02), "intersecciones": (0.024, 0.024), "demarcaciones": (0.034, 0.038),
		"veredas": (0.14, 0.14), "juntas": (0.145, 0.145), "explanadas": (0.14, 0.14),
		"prados": (0.18, 0.22), "lámina de agua": (0.28, 0.28)}
	out = []
	for capa, (lo, hi) in spec.items():
		got = sorted(round(y, 4) for y in ys.get(capa, ()))
		ok = bool(got) and all(lo - 1e-4 <= y <= hi + 1e-4 for y in got)
		if not got:
			ok = True  # capa ausente: no se evalúa
		out.append({"capa": capa, "medido": got[:6], "pide": "%s–%s" % (lo, hi) if lo != hi else str(lo), "ok": ok})
	rep["alturas_spec"] = out


def main():
	dump = json.load(open(sys.argv[1]))
	rep = {}
	ridx = RoadIndex(dump["roads"])
	sector = json.load(open(SECTOR_PATH))
	bounds = sector["sector"]["bounds_local"]
	audit_roads(dump["roads"], rep)
	cells, surf = audit_ground(dump, rep)
	check_spec_heights(dump, rep)
	audit_blocks(sector, cells, surf, rep)
	audit_elevated_on_road(dump, cells, surf, ridx, bounds, rep)
	audit_tunnels(dump, rep)
	audit_buildings(dump, ridx, rep)
	audit_props(dump, ridx, rep)
	audit_actors(dump, ridx, rep)
	audit_walkability(dump, cells, surf, rep)
	rep["fps"] = dump.get("fps", {})
	rep["veredictos"] = verdicts(rep, bounds)
	out = sys.argv[sys.argv.index("--json") + 1] if "--json" in sys.argv else sys.argv[1].replace(".json", "_report.json")
	json.dump(rep, open(out, "w"), ensure_ascii=False, indent=1)
	# Resumen.
	print("[audit] red vial: %d tramos conducibles, %d componentes; superpuestas=%d" % (
		rep["red_vial"]["tramos_conducibles"], rep["red_vial"]["componentes"], len(rep["calzadas_superpuestas"])))
	print("[audit] z-fighting suelo: %d pares (%.0f m²)" % (len(rep["zfighting_suelo"]), sum(z["area_m2"] for z in rep["zfighting_suelo"])))
	print("[audit] superficies de suelo invisibles (caras invertidas): " + ", ".join("%s=%d m²" % (c["nodo"], c["area_invisible_m2"]) for c in rep["superficies_invisibles_desde_arriba"]))
	print("[audit] edificios: %d, solapes=%d, sobre calzada=%d" % (len(rep["edificios"]), len(rep["solapes_edificios"]),
		sum(1 for e in rep["edificios"] if e["pct_sobre_calzada"] > 0)))
	print("[audit] invasiones calzada: " + ", ".join("%s=%d" % (k, v["n"]) for k, v in rep["invasiones_calzada"].items()))
	print("[audit] informe ", out)
	if rep["fps"]:
		print("[audit] fps: " + ", ".join("%s=%.1f (dc %d, prim %d)" % (k, v["fps"], v["draw_calls"], v["primitivas"]) for k, v in rep["fps"]["vistas"].items()))
	print("[audit] ---- prueba de aceptación ----")
	for x in rep["veredictos"]:
		print("[audit] %-4s %-5s %s — %s" % (x["id"], x["resultado"], x["nombre"], x["detalle"][:400]))
	fails = [x["id"] for x in rep["veredictos"] if x["resultado"] == "FALLA"]
	# Sin vehículos el mundo no cargó completo (kit roto o a medio escribir): no cuenta.
	if not any(a["kind"] == "vehicle" for a in dump.get("actors", [])):
		print("[audit] RESULTADO: INVÁLIDA (el mundo cargó sin vehículos; repetir la corrida)")
		return 3
	print("[audit] RESULTADO: " + ("PASA" if not fails else "FALLA " + " ".join(fails)))
	return 1 if fails else 0


if __name__ == "__main__":
	sys.exit(main())
