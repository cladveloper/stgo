extends RefCounted
## PlazaDeArmasBuilder: Plaza de Armas de Santiago y sus edificios perimetrales
## desde los polígonos y puntos reales de OpenStreetMap
## (data/osm/plaza_de_armas.json, generado por tools/osm/extract_barrio_civico.py):
## - Explanada de granito en el polígono de la plaza (relation 10272414) recortada
##   contra calzadas y veredas vecinas, jardineras circulares OSM con solerilla.
## - Pileta del Monumento a la Libertad Americana (OSM), Odeón abovedado (OSM),
##   Pedro de Valdivia ecuestre y estatuas OSM, hito Kilómetro Cero, bancas
##   corridas de madera (puntos OSM), torres de iluminación, faroles OSM, kioscos
##   y accesos de Metro Plaza de Armas (puntos OSM).
## - Edificios con asset propio: Catedral, Palacio Arzobispal, Correo Central,
##   Museo Histórico Nacional, Municipalidad, Portal Fernández Concha, Portal
##   Bulnes y Edificio Plaza de Armas; el resto de las huellas OSM del entorno con
##   bld-edificio-patrimonial-01 en una sola malla.
## Todo se registra en SpatialOccupancy. Capas Y: explanada 0.14, juntas 0.145,
## solerilla 0.18, jardinera 0.20, agua 0.28, borde 0.35.

const LP := preload("res://scripts/lowpoly.gd")
const BK := preload("res://scripts/kit/building_kit.gd")
const ChileanFlag := preload("res://scripts/world/chilean_flag.gd")
const CivicDistrictBuilder := preload("res://scripts/world/civic_district_builder.gd")
const Patrimonial := preload("res://asset-library/buildings/bld-edificio-patrimonial-01/source/generator.gd")
const Catedral := preload("res://asset-library/buildings/bld-catedral-santiago-01/source/generator.gd")
const Arzobispal := preload("res://asset-library/buildings/bld-palacio-arzobispal-01/source/generator.gd")
const Correo := preload("res://asset-library/buildings/bld-correo-central-01/source/generator.gd")
const Museo := preload("res://asset-library/buildings/bld-museo-historico-nacional-01/source/generator.gd")
const Municipalidad := preload("res://asset-library/buildings/bld-municipalidad-santiago-01/source/generator.gd")
const PortalFC := preload("res://asset-library/buildings/bld-portal-fernandez-concha-01/source/generator.gd")
const PortalBulnes := preload("res://asset-library/buildings/bld-portal-bulnes-01/source/generator.gd")
const TorrePA := preload("res://asset-library/buildings/bld-torre-plaza-armas-01/source/generator.gd")

const DATA_PATH := "res://data/osm/plaza_de_armas.json"
const Y_PAVE := 0.14
const Y_JOINT := 0.145
const Y_CURB := 0.18
const Y_GRASS := 0.20
const GRID_ROT := 7.0

## Huella OSM (feature o edificio) -> generador con asset propio.
const SINGULAR := {
	"catedral": Catedral,
	"palacio_arzobispal": Arzobispal,
	"correo_central": Correo,
	"museo_historico": Museo,
	"municipalidad": Municipalidad,
	"portal_fernandez_concha": PortalFC,
	"edificio_plaza_armas": TorrePA,
	"relation/10078386": PortalBulnes,
}
## Edificios OSM del recuadro que corresponden a features singulares.
const SINGULAR_OSM := ["relation/17172819", "relation/15585355", "way/24964133", "relation/10074053",
	"way/24964134", "way/1153214969", "relation/10250108", "relation/10078386"]

var data: Dictionary = {}
var trees: Array = []
var skip_tree_zones: Array = []
var _civ: CivicDistrictBuilder
var _rs: RefCounted
var _occ: RefCounted
var _mats := {}


func build(world_root: Node3D, blocks: Array = [], road_system: RefCounted = null, occupancy: RefCounted = null) -> void:
	_rs = road_system
	_occ = occupancy
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		push_error("[PlazaDeArmasBuilder] falta %s" % DATA_PATH)
		return
	data = JSON.parse_string(f.get_as_text())
	_civ = CivicDistrictBuilder.new()
	_civ.setup_shared(road_system, occupancy)
	_mats = {
		"granite": LP.mat(Color("b4b0a8"), 0.06, 2.6),
		"granite_dark": LP.mat(Color("96928a"), 0.06, 2.2),
		"curb": LP.mat(Color("a9a49a"), 0.06, 1.2),
		"grass": LP.mat(Color("5d8a47"), 0.10, 1.0),
		"wood": LP.mat(Color("9e6838"), 0.06, 0.8),
		"iron": LP.mat(Color("1e2126"), 0.03, 0.8),
		"lamp": LP.mat(Color("fff3cc"), 0.0, 0.5),
		"bronze": LP.mat(Color("6e6c58"), 0.08, 0.6),
		"stone": LP.mat(Color("d8cebc"), 0.05, 1.2),
		"metro_red": LP.mat(Color("b8312f"), 0.03, 1.0),
		"kiosk": LP.mat(Color("2f5a46"), 0.04, 1.0),
		"dome": LP.mat(Color("cfc8b8"), 0.04, 1.2),
	}
	var root := Node3D.new()
	root.name = "PlazaDeArmas"
	world_root.add_child(root)
	var m := BK.Mesher.new()
	var plaza := _paving(m, root, blocks)
	_jardineras(m, plaza)
	_monuments(m, root, plaza)
	_furniture(m, root, plaza)
	m.commit(root, "PlazaSuelosYMobiliario")
	_collect_trees(plaza)
	_buildings(root)


func _feature(key: String) -> Dictionary:
	return (data.get("features", {}) as Dictionary).get(key, {})


func _points(kind: String) -> Array:
	var out := []
	for p in data.get("points", []):
		if p.kind == kind:
			out.append(p)
	return out


static func _v2(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


# --- Explanada -----------------------------------------------------------------

## Pavimento de granito: polígono OSM de la plaza menos calzadas y menos las
## veredas que ya dibuja SidewalkSystem en las manzanas vecinas.
func _paving(m: BK.Mesher, root: Node3D, blocks: Array) -> PackedVector2Array:
	var f := _feature("plaza_armas")
	var poly := BK.simplify(BK.to_poly(f.polygon), 0.3, 3.0)
	poly = _civ._clip_roads(poly, _civ._road_buffers(0.05, false))
	# Paseos peatonales que rodean la plaza (calle "Plaza de Armas", 21 de Mayo…):
	# solo los que pasan por fuera del polígono; los que la cruzan son la plaza.
	var ped := []
	for seg in _rs.pedestrian_segments if _rs else []:
		if str(seg.highway) != "pedestrian":
			continue
		var pts: PackedVector2Array = seg.points
		var mid := pts[pts.size() / 2]
		if Geometry2D.is_point_in_polygon(mid, poly) and _dist_to_poly(mid, poly) > 6.0:
			continue
		for bp in Geometry2D.offset_polyline(pts, float(seg.width) * 0.5, Geometry2D.JOIN_MITER, Geometry2D.END_ROUND):
			ped.append({"poly": bp, "rect": _rect_of(bp)})
	poly = _civ._clip_roads(poly, ped)
	for blk in blocks:
		var walk: Array = blk.get("sidewalk_polygon", [])
		if walk.size() < 3:
			continue
		var c: Array = blk.get("center", [0, 0])
		# La manzana de la plaza no tiene vereda genérica (zona excluida).
		if Geometry2D.is_point_in_polygon(Vector2(float(c[0]), float(c[1])), poly):
			continue
		var wp := BK.to_poly(walk)
		var hull := Geometry2D.convex_hull(wp)
		hull.remove_at(hull.size() - 1)
		poly = _civ._clip_roads(poly, [{"poly": hull, "rect": Rect2(hull[0], Vector2.ZERO).expand(hull[2]).grow(200.0)}])
	if poly.size() < 3:
		return poly
	m.cap(_mats.granite, poly, Y_PAVE, true)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var o := BK.edge_out(a, b)
		m.quad(_mats.curb, Vector3(a.x, 0.0, a.y), Vector3(b.x, 0.0, b.y), Vector3(b.x, Y_PAVE, b.y), Vector3(a.x, Y_PAVE, a.y), Vector3(o.x, 0, o.y))
	# Ejes de granito oscuro (juntas, 0.145) en cruz por el centro de la plaza.
	var c := Vector2(257.4, -320.2)
	var r := deg_to_rad(GRID_ROT)
	var u := Vector2(cos(r), -sin(r))
	var v := Vector2(sin(r), cos(r))
	for axis: Vector2 in [u, v]:
		var side := Vector2(-axis.y, axis.x)
		for t in [-1.0, 1.0]:
			var p0: Vector2 = c + axis * 6.5 * t
			var p1: Vector2 = c + axis * 52.0 * t
			var band := PackedVector2Array([p0 - side * 1.2, p1 - side * 1.2, p1 + side * 1.2, p0 + side * 1.2])
			if BK.signed_area(band) < 0.0:
				band.reverse()
			var clipped := _clip_inside(band, poly)
			if clipped.size() >= 3:
				m.cap(_mats.granite_dark, clipped, Y_JOINT, true)
	var faces := PackedVector3Array()
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in idx:
		faces.append(Vector3(poly[i].x, Y_PAVE, poly[i].y))
	var body := StaticBody3D.new()
	body.name = "ExplanadaColision"
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	cs.shape = shape
	body.add_child(cs)
	root.add_child(body)
	skip_tree_zones.append(_rect_of(poly))
	return poly


static func _rect_of(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	return r


static func _clip_inside(poly: PackedVector2Array, area: PackedVector2Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_a := 0.0
	for part in Geometry2D.intersect_polygons(poly, area):
		var a := absf(BK.signed_area(part))
		if a > best_a:
			best_a = a
			best = part
	return BK.to_poly(Array(best)) if best_a > 0.5 else PackedVector2Array()


## Jardineras circulares de OSM con solerilla de piedra.
func _jardineras(m: BK.Mesher, plaza: PackedVector2Array) -> void:
	for g in data.get("grass", []):
		var poly := _clip_inside(BK.to_poly(g.polygon), plaza)
		if poly.size() < 3:
			continue
		poly = BK.simplify(poly, 0.2, 4.0)
		var inner := BK.offset_miter(poly, -0.3)
		if absf(BK.signed_area(inner)) < 1.0:
			continue
		_civ._ring_slab(m, _mats.curb, poly, inner, Y_PAVE, Y_CURB)
		m.slab(_mats.grass, _mats.curb, inner, Y_PAVE, Y_GRASS)
		if _occ:
			_occ.register_polygon("Jardinera", poly, ["Veg_"])


# --- Hitos -----------------------------------------------------------------------

func _monuments(m: BK.Mesher, root: Node3D, plaza: PackedVector2Array) -> void:
	# Monumento a la Libertad Americana: pileta OSM de 9,6 m con fuente escalonada.
	for w in data.get("water", []):
		var c := BK.centroid(BK.to_poly(w.polygon))
		if not Geometry2D.is_point_in_polygon(c, plaza):
			continue
		var r := sqrt(absf(float(w.area)) / PI)
		_civ.round_fountain(m, c, r + 0.5)
		var b := Vector3(c.x, 0.28, c.y)
		m.cylinder(_mats.stone, b, 2.2, 2.4, 0.8, 8, true)
		m.cylinder(_mats.stone, b + Vector3.UP * 0.8, 1.2, 1.4, 1.2, 8, true)
		m.cylinder(_mats.stone, b + Vector3.UP * 2.0, 0.55, 0.7, 3.4, 8, true)
		m.cylinder(_mats.stone, b + Vector3.UP * 5.4, 0.8, 0.6, 0.3, 8, true)
		# Figura alegórica de la Libertad sobre la columna.
		_civ.figure(m, b + Vector3.UP * 5.7, 2.6, GRID_ROT + 90.0)
	# Odeón abovedado (OSM way 293606777, Ø 14,7 m): plataforma, 8 columnas y cúpula.
	var od := _feature("odeon")
	if not od.is_empty():
		var c := _v2(od.obb.center)
		var R := 7.0
		var b := Vector3(c.x, Y_PAVE, c.y)
		m.cylinder(_mats.stone, b, R, R, 1.1, 16, true)
		for k in 8:
			var ang := TAU * float(k) / 8.0
			var d := Vector3(cos(ang), 0, sin(ang)) * (R - 0.8)
			m.cylinder(_mats.stone, b + Vector3.UP * 1.1 + d, 0.28, 0.32, 4.4, 8, false)
		m.cylinder(_mats.stone, b + Vector3.UP * 5.5, R - 0.2, R - 0.2, 0.6, 16, false)
		m.ring(_mats.stone, b + Vector3.UP * 6.1, R - 0.2, R - 1.0, 16)
		m.dome(_mats.dome, b + Vector3.UP * 6.1, R - 0.6, 16, 4, 0.55)
		m.cylinder(_mats.bronze, b + Vector3.UP * (6.1 + (R - 0.6) * 0.55), 0.3, 0.0, 1.2, 6, false)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = R
		cyl.height = 1.1
		cs.shape = cyl
		body.add_child(cs)
		body.position = b + Vector3.UP * 0.55
		root.add_child(body)
		if _occ:
			_occ.register_circle("Odeon", c, R + 0.3)
	# Estatuas OSM (Pedro de Valdivia ecuestre, Apóstol Santiago, cardenales).
	for st in _points("statue"):
		var p := _v2(st.pos)
		if str(st.get("statue", "")) == "equestrian":
			_civ.equestrian(m, root, p, GRID_ROT + 90.0, "EstatuaPedroDeValdivia")
		else:
			_civ.statue(m, root, p, str(st.name), 4.0)
	# Hito Kilómetro Cero a ras de piso (placa de bronce, aproximado frente a la Catedral).
	var km0 := Vector2(206.0, -322.0)
	if Geometry2D.is_point_in_polygon(km0, plaza):
		m.ring(_mats.bronze, Vector3(km0.x, Y_JOINT, km0.y), 1.0, 0.1, 12)


# --- Mobiliario ---------------------------------------------------------------------

func _furniture(m: BK.Mesher, root: Node3D, plaza: PackedVector2Array) -> void:
	# Bancas corridas de madera en los puntos OSM, orientadas a la grilla.
	for bp in _points("bench"):
		var p := _v2(bp.pos)
		if not Geometry2D.is_point_in_polygon(p, plaza):
			continue
		if _occ and not _occ.is_free(p, 1.2, _rs, 0.6, true):
			continue
		var b := Vector3(p.x, Y_PAVE, p.y)
		for sx in [-1.4, 1.4]:
			m.box(_mats.iron, b + Vector3.UP * 0.22 + Basis(Vector3.UP, deg_to_rad(GRID_ROT)) * Vector3(sx, 0, 0), Vector3(0.12, 0.44, 0.5), GRID_ROT)
		m.box(_mats.wood, b + Vector3.UP * 0.47, Vector3(3.2, 0.08, 0.5), GRID_ROT)
		m.box(_mats.wood, b + Vector3.UP * 0.85 + Basis(Vector3.UP, deg_to_rad(GRID_ROT)) * Vector3(0, 0, -0.24), Vector3(3.2, 0.5, 0.06), GRID_ROT)
		if _occ:
			_occ.register_circle("BancaPlaza", p, 1.2)
	# Faroles OSM.
	for lp in _points("street_lamp"):
		var p := _v2(lp.pos)
		if Geometry2D.is_point_in_polygon(p, plaza):
			_civ.ornamental_lamp(m, root, p, "FarolPlazaArmas")
	# Torres de iluminación con focos múltiples en los cuatro cuadrantes.
	var c := Vector2(257.4, -320.2)
	for q in [Vector2(-30, -30), Vector2(30, -30), Vector2(-30, 30), Vector2(30, 30)]:
		var p: Vector2 = c + (q as Vector2).rotated(-deg_to_rad(GRID_ROT))
		if not Geometry2D.is_point_in_polygon(p, plaza):
			continue
		if _occ:
			if not _occ.is_free(p, 0.8, _rs, 1.0, true):
				continue
			_occ.register_circle("TorreIluminacion", p, 0.8)
		var b := Vector3(p.x, Y_PAVE, p.y)
		m.cylinder(_mats.iron, b, 0.35, 0.3, 0.5, 8, true)
		m.cylinder(_mats.iron, b + Vector3.UP * 0.5, 0.16, 0.12, 13.0, 8, false)
		m.box(_mats.iron, b + Vector3.UP * 13.6, Vector3(2.6, 0.18, 0.18), GRID_ROT)
		for k in 4:
			var off := Basis(Vector3.UP, deg_to_rad(GRID_ROT)) * Vector3(-1.05 + float(k) * 0.7, 0, 0)
			m.box(_mats.lamp, b + Vector3.UP * 13.95 + off, Vector3(0.5, 0.5, 0.25), GRID_ROT)
		var mk := Node3D.new()
		mk.name = "TorreIluminacion"
		mk.position = b
		mk.set_meta("ground_check", 0.4)
		root.add_child(mk)
	# Kioscos tradicionales (verde oscuro) junto al borde sur.
	for p: Vector2 in [c + Vector2(-38, 40).rotated(-deg_to_rad(GRID_ROT)), c + Vector2(38, 40).rotated(-deg_to_rad(GRID_ROT))]:
		if not Geometry2D.is_point_in_polygon(p, plaza):
			continue
		if _occ:
			if not _occ.is_free(p, 1.8, _rs, 1.0, true):
				continue
			_occ.register_circle("Kiosco", p, 1.8)
		var b := Vector3(p.x, Y_PAVE, p.y)
		m.box(_mats.kiosk, b + Vector3.UP * 1.25, Vector3(2.4, 2.5, 1.8), GRID_ROT)
		m.box(_mats.lamp, b + Vector3.UP * 1.4 + Basis(Vector3.UP, deg_to_rad(GRID_ROT)) * Vector3(0, 0, 0.92), Vector3(1.8, 1.0, 0.04), GRID_ROT)
		m.box(_mats.kiosk, b + Vector3.UP * 2.65, Vector3(3.0, 0.3, 2.4), GRID_ROT)
	# Accesos de Metro Plaza de Armas (puntos OSM), fuera de calzada.
	for sp in _points("subway_entrance"):
		var p := _v2(sp.pos)
		if _rs and _rs.is_on_road(p, 2.2):
			continue
		if _occ:
			if not _occ.is_free(p, 2.0, _rs, 0.8, true):
				continue
			_occ.register_circle("AccesoMetro", p, 2.0)
		_metro_entrance(m, root, p, str(sp.name))


## Boca de Metro: caja de escalera con barandas, cubierta y tótem rojo con
## letrero (el descenso se insinúa con el vano oscuro; el plano base no tiene huecos).
func _metro_entrance(m: BK.Mesher, root: Node3D, p: Vector2, sname: String) -> void:
	var bs := Basis(Vector3.UP, deg_to_rad(GRID_ROT))
	var b := Vector3(p.x, Y_PAVE, p.y)
	m.box(_mats.granite_dark, b + Vector3.UP * 0.03, Vector3(2.6, 0.06, 4.0), GRID_ROT)
	m.box(_mats.iron, b + Vector3.UP * 0.07, Vector3(2.0, 0.02, 3.4), GRID_ROT)
	for sx in [-1.25, 1.25]:
		m.box(_mats.iron, b + Vector3.UP * 0.55 + bs * Vector3(sx, 0, 0), Vector3(0.08, 1.0, 4.0), GRID_ROT)
	m.box(_mats.iron, b + Vector3.UP * 0.55 + bs * Vector3(0, 0, -1.9), Vector3(2.42, 1.0, 0.08), GRID_ROT)
	m.box(_mats.metro_red, b + Vector3.UP * 1.4 + bs * Vector3(1.6, 0, 1.6), Vector3(0.4, 2.8, 0.4), GRID_ROT)
	var lbl := Label3D.new()
	lbl.name = "Metro_" + sname.replace(" ", "")
	lbl.text = "METRO\n" + sname
	lbl.font_size = 48
	lbl.pixel_size = 0.006
	lbl.modulate = Color("f2f2f2")
	lbl.outline_modulate = Color("b8312f")
	lbl.outline_size = 10
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.position = b + Vector3.UP * 3.1 + bs * Vector3(1.6, 0, 1.6)
	lbl.set_meta("ground_check", 0.3)
	root.add_child(lbl)


# --- Árboles (para VegetationSystem) -----------------------------------------------

func _collect_trees(plaza: PackedVector2Array) -> void:
	# 1. Árboles OSM del entorno (veredas y plaza).
	var i := 0
	for t in _points("tree"):
		var p := _v2(t.pos)
		var kind := "platano"
		if str(t.get("leaf_type", "")) == "palm" or str(t.get("genus", "")) in ["Phoenix", "Jubaea", "Washingtonia"]:
			kind = "palma"
		elif plaza.size() > 2 and Geometry2D.is_point_in_polygon(p, plaza):
			kind = ["palma", "platano", "palma", "jacaranda", "platano", "quillay"][i % 6]
		trees.append({"kind": kind, "pos": Vector3(p.x, Y_PAVE, p.y), "scale": 1.25 if kind == "platano" else 1.15, "inside": ""})
		i += 1
	if plaza.size() < 3:
		return
	# 2. Arboleda densa (pedido del usuario: "bosque urbano" donde las copas tapan
	#    los edificios): grilla de 6 m con desfase, palmas chilenas/canarias altas,
	#    plátanos orientales grandes, jacarandás y quillayes. Quedan libres la
	#    explanada norte (plaza dura frente a Correo, Museo y Municipalidad), los
	#    ejes peatonales en cruz, la pileta, el Odeón y los monumentos (los que ya
	#    están registrados en SpatialOccupancy los evita VegetationSystem).
	var c := Vector2(257.4, -320.2)
	var r := deg_to_rad(GRID_ROT)
	var u := Vector2(cos(r), -sin(r))
	var v := Vector2(sin(r), cos(r))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	var species := ["palma", "platano", "palma", "jacaranda", "platano", "quillay", "palma", "platano"]
	var k := 0
	var lu := -60.0
	while lu <= 60.0:
		var lv := -60.0
		var row := int(round((lu + 60.0) / 6.0))
		while lv <= 60.0:
			var ju := lu + rng.randf_range(-1.2, 1.2)
			var jv := lv + (3.0 if row % 2 == 1 else 0.0) + rng.randf_range(-1.2, 1.2)
			var p := c + u * ju + v * jv
			lv += 6.0
			if not Geometry2D.is_point_in_polygon(p, plaza):
				continue
			if jv < -27.0:
				continue  # explanada norte abierta
			if absf(ju) < 5.0 or absf(jv) < 5.0:
				continue  # ejes peatonales en cruz (10 m, legibles desde arriba)
			if Vector2(absf(ju) - 38.0, jv - 40.0).length() < 6.0:
				continue  # claros de los kioscos
			if p.distance_to(Vector2(260.0, -318.2)) < 11.0 or p.distance_to(Vector2(302.0, -323.7)) < 11.5:
				continue  # claros de la pileta y del Odeón (legibles desde arriba)
			if _dist_to_poly(p, plaza) < 3.0:
				continue  # borde de la plaza (veredas y paseos)
			var kind: String = species[k % species.size()]
			var sc := rng.randf_range(1.25, 1.55) if kind == "platano" else rng.randf_range(1.1, 1.4)
			trees.append({"kind": kind, "pos": Vector3(p.x, Y_PAVE, p.y), "scale": sc, "inside": ""})
			k += 1
		lu += 6.0
	# 3. Arbustos y flores en las jardineras OSM y al pie de la arboleda.
	for g in data.get("grass", []):
		var gp := BK.to_poly(g.polygon)
		var gc := BK.centroid(gp)
		if not Geometry2D.is_point_in_polygon(gc, plaza):
			continue
		var gr := sqrt(absf(BK.signed_area(gp)) / PI)
		trees.append({"kind": "flowers", "pos": Vector3(gc.x, Y_GRASS, gc.y), "scale": 1.1, "inside": "jardinera"})
		var n := clampi(int(gr * 1.2), 2, 8)
		for q in n:
			var ang := TAU * float(q) / float(n)
			var pp := gc + Vector2(cos(ang), sin(ang)) * gr * 0.6
			trees.append({"kind": "shrub" if q % 2 == 0 else "flowers", "pos": Vector3(pp.x, Y_GRASS, pp.y), "scale": 1.0, "inside": "jardinera"})
	print("[PlazaDeArmasBuilder] árboles propuestos: %d (incluye arbustos y flores)" % trees.size())


static func _dist_to_poly(p: Vector2, poly: PackedVector2Array) -> float:
	var best := 1e9
	for i in poly.size():
		var cp := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
		best = minf(best, p.distance_to(cp))
	return best


# --- Edificios ---------------------------------------------------------------------

func _buildings(root: Node3D) -> void:
	var node := Node3D.new()
	node.name = "EdificiosPlazaDeArmas"
	root.add_child(node)
	var roads := _civ._road_buffers(1.0)
	var placed := []
	var singles := []
	var feats: Dictionary = data.get("features", {})
	# 1. Singulares (features OSM + Portal Bulnes por id de edificio).
	for key in SINGULAR:
		var poly := PackedVector2Array()
		var obb: Dictionary = {}
		if feats.has(key):
			poly = BK.simplify(BK.to_poly(feats[key].polygon))
			obb = feats[key].obb
		else:
			for b in data.get("buildings", []):
				if str(b.osm) == key:
					poly = BK.simplify(BK.to_poly(b.polygon))
					obb = b.obb
		if poly.size() < 3:
			continue
		if key == "portal_fernandez_concha":
			# Misma simplificación que su generador (60 vértices → aristas ≥ 3 m),
			# para que la huella registrada sea exactamente la construida.
			poly = BK.simplify(poly, 3.0, 12.0)
		poly = _civ._clip_roads(poly, roads)
		if poly.size() < 3:
			continue
		singles.append([key, poly, obb])
		placed.append(poly)
	# 2. Resto de huellas OSM con el edificio patrimonial genérico.
	var items := []
	for b in data.get("buildings", []):
		if SINGULAR_OSM.has(str(b.osm)):
			continue
		var poly := BK.simplify(BK.to_poly(b.polygon))
		poly = _civ._clip_roads(poly, roads)
		if poly.size() >= 3:
			var others := []
			for q: PackedVector2Array in placed:
				others.append({"poly": BK.offset_largest(q, 0.02), "rect": _rect_of(q).grow(0.1)})
			poly = _civ._clip_roads(poly, others)
		if poly.size() < 3 or absf(BK.signed_area(poly)) < 30.0:
			continue
		if _occ and _civ._collides_registered(poly):
			continue
		var h := float(b.get("height", 0.0))
		var lv := int(b.get("levels", 0))
		if lv <= 0:
			lv = maxi(2, int(round(h / 3.4))) if h > 0.0 else 5
		var item := {"id": str(b.osm).replace("/", "_"), "footprint": poly, "levels": lv, "floor_h": maxf(3.0, h / float(lv)) if h > 0.0 else 3.4, "simplify": false}
		if str(b.get("kind", "")) == "church":
			# Iglesia (Parroquia del Sagrario, junto a la Catedral): dos órdenes
			# altos sin balcones, para que no se lea como un edificio de oficinas.
			item["levels"] = 2
			item["floor_h"] = maxf(4.5, h * 0.5)
			item["balconies"] = false
		items.append(item)
		placed.append(poly)
	for sg in singles:
		var sres := CivicDistrictBuilder.split_party(sg[1], placed)
		_place_singular(node, sg[0], sres[0], sg[2], sres[1])
	for it in items:
		var res := CivicDistrictBuilder.split_party(it.footprint, placed)
		it["footprint"] = res[0]
		it["party_edges"] = res[1]
	node.add_child(Patrimonial.build_many(items, "EdificiosPatrimoniales", Y_PAVE))
	if _occ:
		for it in items:
			_occ.register_polygon("Edificio_" + str(it.id), it.footprint, [], BK.envelope(it.footprint, it.party_edges))
	print("[PlazaDeArmasBuilder] edificios: %d singulares + %d patrimoniales" % [singles.size(), items.size()])


func _place_singular(parent: Node3D, key: String, world_poly: PackedVector2Array, obb: Dictionary, party: Array) -> void:
	var c := _v2(obb.center)
	var th := deg_to_rad(float(obb.rot_y))
	var local := []
	for q in world_poly:
		var d := q - c
		local.append([d.x * cos(th) - d.y * sin(th), d.x * sin(th) + d.y * cos(th)])
	var gen: Script = SINGULAR[key]
	var node: Node3D = gen.build({"footprint": local, "party_edges": party, "simplify": false})
	node.position = Vector3(c.x, Y_PAVE, c.y)
	node.rotation_degrees.y = float(obb.rot_y)
	parent.add_child(node)
	if _occ:
		_occ.register_polygon(node.name, world_poly, [], BK.envelope(world_poly, party))
	if key == "municipalidad":
		# Bandera chilena sobre el centro de la fachada a la plaza (sur, +Z local).
		var zmax := -1e9
		for q in local:
			zmax = maxf(zmax, float(q[1]))
		var f := ChileanFlag.build_flagpole(6.0, 3.2, 2.1, false, 0.7)
		f.name = "BanderaMunicipalidad"
		f.position = Vector3(0.0, 15.6 + 1.3, zmax - 1.0)
		node.add_child(f)
