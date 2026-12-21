extends RefCounted
## CivicDistrictBuilder: Barrio Cívico de Santiago alrededor del Palacio de
## La Moneda, construido desde los polígonos y puntos reales de OpenStreetMap
## (data/osm/barrio_civico.json, generado por tools/osm/extract_barrio_civico.py):
## - Suelo de granito de las manzanas cívicas (La Moneda + Plaza de la Ciudadanía,
##   Plaza de la Constitución) sin pisar calzadas, con los pozos del Centro
##   Cultural La Moneda (CCLM) recortados.
## - Prados con solerilla, espejos de agua y piletas en sus polígonos OSM.
## - Plaza de la Constitución: círculo central, estatuas (Portales, Frei,
##   J. Alessandri, Allende, Aguirre Cerda), 14 mástiles con banderas en sus
##   posiciones OSM, faroles y Carabineros de guardia en la puerta norte.
## - Plaza de la Ciudadanía: espejos de agua con chorros, lucarnas del CCLM a ras
##   de la explanada y los dos accesos hundidos (oeste y este) con rampas,
##   escalinatas, barandas de vidrio y vestíbulos bajo nivel.
## - Óvalo de la Bandera Bicentenario (mástil de 61 m, OSM) y estatua ecuestre de
##   San Martín en el bandejón de la Alameda.
## - Edificios del Barrio Cívico con huella OSM recortada contra las calzadas
##   (bld-barrio-civico-01) y los singulares: Hacienda, Intendencia, BancoEstado
##   + Teatro Nacional y MOP.
## Todo se registra en SpatialOccupancy. Capas Y: vereda/explanada 0.14,
## juntas 0.145, solerilla 0.18, prado 0.20, lámina de agua 0.28, borde 0.35.

const LP := preload("res://scripts/lowpoly.gd")
const BK := preload("res://scripts/kit/building_kit.gd")
const ChileanFlag := preload("res://scripts/world/chilean_flag.gd")
const CivicBuilding := preload("res://asset-library/buildings/bld-barrio-civico-01/source/generator.gd")
const Hacienda := preload("res://asset-library/buildings/bld-ministerio-hacienda-01/source/generator.gd")
const Intendencia := preload("res://asset-library/buildings/bld-intendencia-santiago-01/source/generator.gd")
const BancoEstado := preload("res://asset-library/buildings/bld-bancoestado-casa-matriz-01/source/generator.gd")
const MOP := preload("res://asset-library/buildings/bld-ministerio-obras-publicas-01/source/generator.gd")
const Guard := preload("res://asset-library/characters/chr-carabinero-guard-01/source/generator.gd")
const CarabineroNpc := preload("res://scripts/npc/carabinero_npc.gd")

const DATA_PATH := "res://data/osm/barrio_civico.json"

const Y_PAVE := 0.14
const Y_JOINT := 0.145
const Y_CURB := 0.18
const Y_GRASS := 0.20
const Y_WATER := 0.28
const Y_RIM := 0.35

const COL_GRANITE := Color("b4b0a8")
const COL_GRANITE_DARK := Color("9c9890")
const COL_CURB := Color("a9a49a")
const COL_GRASS := Color("5d8a47")
const COL_WATER := Color("5b7d84")
const COL_FOAM := Color("dceef2")
const COL_BRONZE := Color("75806c")
const COL_STONE := Color("c9c2b4")
const COL_IRON := Color("1e2126")
const COL_LAMP := Color("fff3cc")
const COL_CONCRETE := Color("a7a39b")

## Manzanas cívicas pavimentadas aquí (ids de data/osm/santiago_centro.json).
const CIVIC_BLOCKS := ["blk-stgo-003", "blk-stgo-056"]

## Huellas OSM que se construyen con asset propio: osm -> [generador, nombre].
const SINGULAR := {
	"relation/11317398": "hacienda",
	"way/112319451": "intendencia",
	"way/40221637": "bancoestado",
	"way/48862915": "mop",
}

## Accesos hundidos del CCLM. En OSM son el brazo norte de cada espejo de agua
## en "L" (ways 180644420 y 180644404), con la puerta del nivel −1 en su punta
## norte (entrance, level −1). El pozo ocupa ese brazo: centro y medidas en la
## grilla de la plaza; escalinata de sur a norte y vestíbulo vidriado al norte.
const CCLM_PITS := [
	{"name": "AccesoCCLMPoniente", "center": Vector2(-81.9, 326.3), "size": Vector2(8.2, 12.4)},
	{"name": "AccesoCCLMOriente", "center": Vector2(-0.2, 315.9), "size": Vector2(8.2, 12.8)},
]
const PIT_DEPTH := 4.2
## Tramos de baranda en las esquinas del borde de entrada (sur) del pozo.
const PIT_RAIL_STUB := 2.0
const GRID_ROT := 7.59

var data: Dictionary = {}
var trees: Array = []          # [{kind, pos: Vector3, scale}] para VegetationSystem
var skip_tree_zones: Array = [] # Rect2 donde VegetationSystem no pone árboles de calle
var guard_posts: Array = []
## Malla del bandejón de la Alameda (data/osm/santiago_centro.json →
## surfaces.medians.top: {"v": [x, z, …], "i": [...]}); la asigna el mundo.
var medians: Dictionary = {}

var _mats := {}
var _rs: RefCounted
var _occ: RefCounted


func build(world_root: Node3D, blocks: Array = [], road_system: RefCounted = null, occupancy: RefCounted = null) -> void:
	_rs = road_system
	_occ = occupancy
	if not _load():
		return
	var root := Node3D.new()
	root.name = "BarrioCivico"
	world_root.add_child(root)
	init_materials()

	var grounds := Node3D.new()
	grounds.name = "SuelosCivicos"
	root.add_child(grounds)
	var m := BK.Mesher.new()
	var lots := _civic_lots(blocks)
	_build_paving(m, grounds, lots)
	_build_grass_and_water(m, lots)
	_build_constitucion(m, root)
	_build_ciudadania(m, root)
	_build_ovalo(m, root)
	_build_bandejon(m, root)
	m.commit(grounds, "Suelos")
	_collect_trees()
	_build_buildings(root)
	_spawn_guards(root)
	_palace_flags(root)


## Para reutilizar estatuas, faroles y piletas desde otros constructores.
func setup_shared(road_system: RefCounted, occupancy: RefCounted) -> void:
	_rs = road_system
	_occ = occupancy
	init_materials()


func _load() -> bool:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		push_error("[CivicDistrictBuilder] falta %s (correr tools/osm/extract_barrio_civico.py)" % DATA_PATH)
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	data = parsed
	return true


func init_materials() -> void:
	_mats = {
		"granite": LP.mat(COL_GRANITE, 0.06, 2.6),
		"granite_dark": LP.mat(COL_GRANITE_DARK, 0.06, 2.2),
		"curb": LP.mat(COL_CURB, 0.06, 1.2),
		"grass": LP.mat(COL_GRASS, 0.10, 1.0),
		"water": BK.glass_material(COL_WATER, 0.2, 0.08),
		"foam": LP.mat(COL_FOAM, 0.04, 0.6),
		"bronze": LP.mat(COL_BRONZE, 0.08, 0.6),
		"stone": LP.mat(COL_STONE, 0.05, 1.2),
		"iron": LP.mat(COL_IRON, 0.03, 0.8),
		"lamp": LP.mat(COL_LAMP, 0.0, 0.5),
		"concrete": LP.mat(COL_CONCRETE, 0.05, 1.6),
		"glass": BK.glass_material(Color("2b3b49"), 0.45, 0.22),
		"rail_glass": BK.glass_material(Color("9fb4bd"), 0.3, 0.1),
	}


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


## Eje de la grilla cívica (≈ 7,6° respecto del norte), en XZ.
static func _axes() -> Array:
	var r := deg_to_rad(GRID_ROT)
	return [Vector2(cos(r), -sin(r)), Vector2(sin(r), cos(r))]


static func _rect(center: Vector2, size: Vector2) -> PackedVector2Array:
	var ax := _axes()
	var u: Vector2 = ax[0] * size.x * 0.5
	var v: Vector2 = ax[1] * size.y * 0.5
	var poly := PackedVector2Array([center - u - v, center + u - v, center + u + v, center - u + v])
	if BK.signed_area(poly) < 0.0:
		poly.reverse()
	return poly


# --- Suelo -------------------------------------------------------------------

func _civic_lots(blocks: Array) -> Array:
	var out := []
	for blk in blocks:
		if not CIVIC_BLOCKS.has(str(blk.get("id", ""))):
			continue
		var lot_arr: Array = blk.get("lot_polygon", [])
		var walk_arr: Array = blk.get("sidewalk_polygon", [])
		var poly := BK.to_poly(lot_arr)
		if Geometry2D.triangulate_polygon(poly).is_empty() and walk_arr.size() == lot_arr.size():
			# lot_polygon autointersectado: reconstruirlo como la envolvente de la
			# vereda retranqueada su ancho real (mediana de la distancia vereda→lote),
			# para no pisar el anillo de vereda que dibuja SidewalkSystem.
			var ds := []
			for i in lot_arr.size():
				ds.append(BK.to_poly([walk_arr[i]])[0].distance_to(BK.to_poly([lot_arr[i]])[0]))
			ds.sort()
			var ring_w: float = ds[ds.size() / 2]
			var hull := Geometry2D.convex_hull(BK.to_poly(walk_arr))
			hull.remove_at(hull.size() - 1)
			poly = BK.offset_largest(BK.to_poly(Array(hull)), -ring_w - 0.02)
		out.append(poly)
	return out


## Granito a y = 0.14 en el interior de las manzanas cívicas, con los pozos del
## CCLM recortados (unión por puente "ojo de cerradura").
func _build_paving(m: BK.Mesher, parent: Node3D, lots: Array) -> void:
	var holes := []
	for pit in CCLM_PITS:
		holes.append(_rect(pit.center, pit.size))
	var faces := PackedVector3Array()
	for lot: PackedVector2Array in lots:
		var mine := []
		for h: PackedVector2Array in holes:
			if Geometry2D.is_point_in_polygon(BK.centroid(h), lot):
				mine.append(h)
		var poly := _keyhole(lot, mine)
		m.cap(_mats.granite, poly, Y_PAVE, true)
		for i in lot.size():
			var a := lot[i]
			var b := lot[(i + 1) % lot.size()]
			var o := BK.edge_out(a, b)
			m.quad(_mats.curb, Vector3(a.x, 0.0, a.y), Vector3(b.x, 0.0, b.y), Vector3(b.x, Y_PAVE, b.y), Vector3(a.x, Y_PAVE, a.y), Vector3(o.x, 0, o.y))
		_tri_faces(faces, poly, Y_PAVE)
	if not faces.is_empty():
		var body := StaticBody3D.new()
		body.name = "SueloCivicoColision"
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		cs.shape = shape
		body.add_child(cs)
		parent.add_child(body)


func _tri_faces(faces: PackedVector3Array, poly: PackedVector2Array, y: float) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in idx:
		var p := poly[i]
		faces.append(Vector3(p.x, y, p.y))


## Une huecos interiores al contorno con un puente de ancho cero para que
## Geometry2D.triangulate_polygon pueda triangular un polígono con agujeros.
static func _keyhole(outer: PackedVector2Array, holes: Array) -> PackedVector2Array:
	var poly := outer.duplicate()
	for h_in: PackedVector2Array in holes:
		var h := h_in.duplicate()
		if BK.signed_area(h) > 0.0:
			h.reverse()  # los huecos van en sentido contrario
		var best_i := 0
		var best_j := 0
		var best_d := 1e9
		for i in poly.size():
			for j in h.size():
				var d := poly[i].distance_squared_to(h[j])
				if d < best_d:
					best_d = d
					best_i = i
					best_j = j
		var out := PackedVector2Array()
		for i in best_i + 1:
			out.append(poly[i])
		for k in h.size() + 1:
			out.append(h[(best_j + k) % h.size()])
		for i in range(best_i, poly.size()):
			out.append(poly[i])
		poly = out
	return poly


# --- Prados y agua -------------------------------------------------------------

func _clip_to(poly: PackedVector2Array, lots: Array) -> PackedVector2Array:
	for lot: PackedVector2Array in lots:
		var best := PackedVector2Array()
		var best_a := 0.0
		for part in Geometry2D.intersect_polygons(poly, lot):
			var a := absf(BK.signed_area(part))
			if a > best_a:
				best_a = a
				best = part
		if best_a > 1.0:
			return BK.to_poly(Array(best))
	return PackedVector2Array()


func _build_grass_and_water(m: BK.Mesher, lots: Array) -> void:
	var pits := []
	for pit in CCLM_PITS:
		pits.append(_rect(pit.center, pit.size + Vector2(1.2, 1.2)))
	var moneda := BK.to_poly(_feature("la_moneda").get("polygon", []))
	for g in data.get("grass", []) + data.get("gardens", []):
		var poly := _clip_to(BK.to_poly(g.polygon), lots)
		if poly.size() < 3:
			continue
		poly = BK.simplify(poly, 0.3, 4.0)
		var hit_pit := false
		for pp: PackedVector2Array in pits:
			if not Geometry2D.intersect_polygons(poly, pp).is_empty():
				hit_pit = true
		if hit_pit:
			continue
		var inner := BK.offset_miter(poly, -0.25)
		if absf(BK.signed_area(inner)) < 2.0:
			continue
		# Solerilla (anillo de piedra) y prado.
		_ring_slab(m, _mats.curb, poly, inner, Y_PAVE, Y_CURB)
		m.slab(_mats.grass, _mats.curb, inner, Y_PAVE, Y_GRASS)
	for w in data.get("water", []):
		var poly := _clip_to(BK.to_poly(w.polygon), lots)
		if poly.size() < 3:
			continue
		# La Pila de Meléndez la modela el palacio (patio interior).
		if moneda.size() > 2 and Geometry2D.is_point_in_polygon(BK.centroid(poly), moneda):
			continue
		# El brazo norte de los espejos en "L" es el pozo de acceso al CCLM.
		for pp: PackedVector2Array in pits:
			var best := PackedVector2Array()
			var best_a := 0.0
			var res := Geometry2D.clip_polygons(poly, pp)
			for part in res:
				var a := absf(BK.signed_area(part))
				if a > best_a:
					best_a = a
					best = part
			if res.size() > 0 and best_a > 1.0:
				poly = BK.to_poly(Array(best))
		poly = BK.simplify(poly, 0.3, 4.0)
		var area := absf(BK.signed_area(poly))
		if area < 60.0:
			round_fountain(m, BK.centroid(poly), sqrt(area / PI))
		else:
			_mirror_pool(m, poly)


## Anillo horizontal entre dos polígonos con los mismos vértices (outer/inner),
## con canto exterior desde y0.
func _ring_slab(m: BK.Mesher, mat: Material, outer: PackedVector2Array, inner: PackedVector2Array, y0: float, y1: float) -> void:
	var n := outer.size()
	for i in n:
		var j := (i + 1) % n
		m.quad(mat, Vector3(inner[i].x, y1, inner[i].y), Vector3(inner[j].x, y1, inner[j].y), Vector3(outer[j].x, y1, outer[j].y), Vector3(outer[i].x, y1, outer[i].y), Vector3.UP)
		var o := BK.edge_out(outer[i], outer[j])
		m.quad(mat, Vector3(outer[i].x, y0, outer[i].y), Vector3(outer[j].x, y0, outer[j].y), Vector3(outer[j].x, y1, outer[j].y), Vector3(outer[i].x, y1, outer[i].y), Vector3(o.x, 0, o.y))


## Espejo de agua: borde de granito a 0.35, lámina a 0.28 y chorros en fila.
func _mirror_pool(m: BK.Mesher, poly: PackedVector2Array) -> void:
	var inner := BK.offset_miter(poly, -0.6)
	_ring_slab(m, _mats.granite_dark, poly, inner, Y_PAVE, Y_RIM)
	# Muro interior del borde y lámina de agua.
	var n := inner.size()
	for i in n:
		var a := inner[i]
		var b := inner[(i + 1) % n]
		var o := -BK.edge_out(a, b)
		m.quad(_mats.granite_dark, Vector3(a.x, Y_WATER, a.y), Vector3(b.x, Y_WATER, b.y), Vector3(b.x, Y_RIM, b.y), Vector3(a.x, Y_RIM, a.y), Vector3(o.x, 0, o.y))
	m.cap(_mats.water, inner, Y_WATER, true)
	# Chorros a lo largo de la arista más larga.
	var best := 0
	var best_l := 0.0
	for i in n:
		var l := inner[i].distance_to(inner[(i + 1) % n])
		if l > best_l:
			best_l = l
			best = i
	var a := inner[best]
	var b := inner[(best + 1) % n]
	var into := -BK.edge_out(a, b)
	var cnt := int(best_l / 4.0)
	for k in cnt:
		var p := a.lerp(b, (float(k) + 0.5) / float(cnt)) + into * 2.2
		if Geometry2D.is_point_in_polygon(p, inner):
			m.cylinder(_mats.foam, Vector3(p.x, Y_WATER, p.y), 0.22, 0.05, 1.6, 6, false)
	if _occ:
		_occ.register_polygon("EspejoAgua", poly)


func round_fountain(m: BK.Mesher, c: Vector2, r: float) -> void:
	var base := Vector3(c.x, Y_PAVE, c.y)
	m.cylinder(_mats.granite_dark, base, r, r, Y_RIM - Y_PAVE, 12, false)
	m.ring(_mats.granite_dark, Vector3(c.x, Y_RIM, c.y), r, r - 0.45, 12)
	m.cylinder(_mats.granite_dark, Vector3(c.x, Y_WATER, c.y), r - 0.45, r - 0.45, Y_RIM - Y_WATER, 12, false)
	var water := PackedVector2Array()
	for i in 12:
		var ang := TAU * float(i) / 12.0
		water.append(c + Vector2(cos(ang), sin(ang)) * (r - 0.45))
	m.cap(_mats.water, BK.to_poly(Array(water)), Y_WATER, true)
	m.cylinder(_mats.stone, Vector3(c.x, Y_WATER, c.y), 0.5, 0.35, 1.1, 8, true)
	m.cylinder(_mats.foam, Vector3(c.x, Y_WATER + 1.1, c.y), 0.3, 0.05, 1.2, 6, false)
	if _occ:
		_occ.register_circle("PiletaCivica", c, r + 0.4)


# --- Plaza de la Constitución ---------------------------------------------------

func _build_constitucion(m: BK.Mesher, root: Node3D) -> void:
	var plaza := _feature("plaza_constitucion")
	if plaza.is_empty():
		return
	# Círculo central (placa de los Derechos Humanos en su centro, OSM).
	var circle_c := Vector2(-69.5, 103.5)
	# Anillo ancho (1,6 m) de granito oscuro: una línea de 0,6 m no se leía a
	# altura de persona.
	m.ring(_mats.granite_dark, Vector3(circle_c.x, Y_JOINT, circle_c.y), 6.8, 5.2, 32)
	m.ring(_mats.granite_dark, Vector3(circle_c.x, Y_JOINT, circle_c.y), 1.6, 1.1, 12)
	# Estatuas (OSM) sobre pedestales; la de Allende mira a La Moneda.
	for st in _points("statue"):
		var p := _v2(st.pos)
		if not Geometry2D.is_point_in_polygon(p, BK.to_poly(plaza.polygon)) and str(st.name) != "Salvador Allende Gossens":
			continue
		statue(m, root, p, str(st.name), float(st.get("height", "4.2")))
	# Mástiles con banderas chilenas (14 posiciones OSM).
	var flags := Node3D.new()
	flags.name = "MastilesConstitucion"
	root.add_child(flags)
	var k := 0
	for fp in _points("flagpole"):
		var p := _v2(fp.pos)
		if str(fp.get("name", "")) == "Bandera Bicentenario":
			continue
		var pole := ChileanFlag.build_flagpole(12.0, 3.3, 2.2, false, float(k) * 0.9)
		pole.name = "Mastil%02d" % (k + 1)
		pole.position = Vector3(p.x, Y_PAVE, p.y)
		pole.set_meta("ground_check", 0.3)
		flags.add_child(pole)
		m.cylinder(_mats.stone, Vector3(p.x, Y_PAVE, p.y), 0.45, 0.4, 0.4, 8, true)
		if _occ:
			_occ.register_circle("MastilConstitucion", p, 0.8)
		k += 1
	# Faroles ornamentales en el eje norte–sur y alrededor del círculo central.
	var ax := _axes()
	var lamp_spots := []
	for d in [-44.0, -30.0, -16.0, 16.0, 30.0, 44.0]:
		lamp_spots.append(circle_c + (ax[1] as Vector2) * d + (ax[0] as Vector2) * 3.2)
	for ang in [45.0, 135.0, 225.0, 315.0]:
		lamp_spots.append(circle_c + Vector2(cos(deg_to_rad(ang)), sin(deg_to_rad(ang))) * 8.5)
	for lp: Vector2 in lamp_spots:
		ornamental_lamp(m, root, lp, "FarolConstitucion")


func statue(m: BK.Mesher, root: Node3D, p: Vector2, statue_name: String, height: float) -> void:
	if _occ and not _occ.is_free(p, 1.6, _rs, 0.6, true):
		return
	var y := Y_PAVE
	var ped := clampf(height * 0.45, 1.8, 3.0)
	m.box(_mats.stone, Vector3(p.x, y + 0.2, p.y), Vector3(2.8, 0.4, 2.8), GRID_ROT)
	m.box(_mats.stone, Vector3(p.x, y + 0.4 + ped * 0.5, p.y), Vector3(2.0, ped, 2.0), GRID_ROT)
	m.box(_mats.stone, Vector3(p.x, y + 0.4 + ped + 0.12, p.y), Vector3(2.3, 0.24, 2.3), GRID_ROT)
	var fy := y + 0.4 + ped + 0.24
	var fh := clampf(height - ped, 2.2, 3.4)
	figure(m, Vector3(p.x, fy, p.y), fh, GRID_ROT)
	var marker := Node3D.new()
	marker.name = "Estatua_" + statue_name.replace(" ", "")
	marker.position = Vector3(p.x, y, p.y)
	marker.set_meta("ground_check", 1.4)
	root.add_child(marker)
	if _occ:
		_occ.register_circle("Estatua", p, 1.6)


## Figura humana de bronce legible a distancia: piernas separadas, abrigo
## largo, torso, hombros, brazo adelantado y cabeza. `h` = estatura.
func figure(m: BK.Mesher, base: Vector3, h: float, yaw_deg: float) -> void:
	var bs := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	var s := h / 1.8
	for lx in [-0.13, 0.13]:
		m.cylinder(_mats.bronze, base + bs * Vector3(lx * s, 0, 0), 0.09 * s, 0.11 * s, 0.85 * s, 6, false)
	m.cylinder(_mats.bronze, base + Vector3.UP * 0.55 * s, 0.34 * s, 0.22 * s, 0.55 * s, 8, false)
	m.cylinder(_mats.bronze, base + Vector3.UP * 1.1 * s, 0.22 * s, 0.25 * s, 0.38 * s, 8, false)
	m.obox(_mats.bronze, base + Vector3.UP * 1.47 * s, bs.x, bs.y, bs.z, Vector3(0.62, 0.14, 0.28) * s)
	m.obox(_mats.bronze, base + Vector3.UP * 1.25 * s + bs * Vector3(0.36, 0, 0.18) * s, bs.x, bs.y, bs.z, Vector3(0.12, 0.12, 0.55) * s)
	m.obox(_mats.bronze, base + Vector3.UP * 1.12 * s + bs * Vector3(-0.33, 0, 0), bs.x, bs.y, bs.z, Vector3(0.12, 0.6, 0.14) * s)
	m.cylinder(_mats.bronze, base + Vector3.UP * 1.54 * s, 0.07 * s, 0.07 * s, 0.1 * s, 6, false)
	m.dome(_mats.bronze, base + Vector3.UP * 1.6 * s, 0.14 * s, 8, 3, 1.6)


func ornamental_lamp(m: BK.Mesher, root: Node3D, p: Vector2, kind: String) -> void:
	if _occ:
		if not _occ.is_free(p, 0.6, _rs, 0.8, true):
			return
		_occ.register_circle(kind, p, 0.6)
	var b := Vector3(p.x, Y_PAVE, p.y)
	m.cylinder(_mats.iron, b, 0.22, 0.2, 0.6, 6, true)
	m.cylinder(_mats.iron, b + Vector3.UP * 0.6, 0.08, 0.07, 3.6, 6, false)
	m.cylinder(_mats.iron, b + Vector3.UP * 4.2, 0.12, 0.22, 0.2, 6, true)
	m.cylinder(_mats.lamp, b + Vector3.UP * 4.4, 0.2, 0.26, 0.55, 6, false)
	m.cylinder(_mats.iron, b + Vector3.UP * 4.95, 0.3, 0.0, 0.3, 6, false)
	var marker := Node3D.new()
	marker.name = kind
	marker.position = b
	marker.set_meta("ground_check", 0.4)
	root.add_child(marker)


# --- Plaza de la Ciudadanía y CCLM ------------------------------------------------

func _build_ciudadania(m: BK.Mesher, root: Node3D) -> void:
	var plaza := _feature("plaza_ciudadania")
	if plaza.is_empty():
		return
	var ax := _axes()
	var u: Vector2 = ax[0]
	var v: Vector2 = ax[1]
	# Lucarnas (tragaluces) del CCLM a ras de la explanada, entre el palacio y
	# los espejos de agua: 2 filas de 5, marco de acero y vidrio.
	var lc := Vector2(-33.0, 303.5)
	for row in 2:
		for col in 5:
			var c := lc + u * (float(col) - 2.0) * 10.5 + v * (float(row) - 0.5) * 6.0
			var outer := _rect(c, Vector2(8.6, 4.2))
			var inner := BK.offset_miter(outer, -0.25)
			_ring_slab(m, _mats.iron, outer, inner, Y_PAVE, 0.17)
			m.cap(_mats.glass, inner, 0.155, true)
			if _occ:
				_occ.register_polygon("LucarnaCCLM", outer)
	# Accesos hundidos (pozos) poniente y oriente.
	for pit in CCLM_PITS:
		_cclm_pit(m, root, pit)


func _cclm_pit(m: BK.Mesher, root: Node3D, pit: Dictionary) -> void:
	var ax := _axes()
	var u: Vector2 = ax[0]
	var v: Vector2 = ax[1]
	var c: Vector2 = pit.center
	var sz: Vector2 = pit.size
	var hx := sz.x * 0.5
	var hz := sz.y * 0.5
	var y0 := Y_PAVE
	var yb := y0 - PIT_DEPTH
	var poly := _rect(c, sz)
	# Muros de hormigón visto (mirando hacia dentro del pozo) y piso del vestíbulo.
	for i in 4:
		var a := poly[i]
		var b := poly[(i + 1) % 4]
		var into := -BK.edge_out(a, b)
		m.quad(_mats.concrete, Vector3(a.x, yb, a.y), Vector3(b.x, yb, b.y), Vector3(b.x, y0, b.y), Vector3(a.x, y0, a.y), Vector3(into.x, 0, into.y))
	m.cap(_mats.granite_dark, poly, yb, true)
	var floor_body := StaticBody3D.new()
	floor_body.name = str(pit.name) + "Piso"
	var fcs := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(sz.x, 0.4, sz.y)
	fcs.shape = fbox
	floor_body.add_child(fcs)
	floor_body.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(GRID_ROT)), Vector3(c.x, yb - 0.2, c.y))
	root.add_child(floor_body)
	# Escalinata descendente de sur a norte en todo el ancho del pozo, con
	# descanso de 3 m frente al vestíbulo.
	# 26 peldaños de 0,16 m (el jugador sube escalones de hasta ~0,17 m).
	var steps := 26
	var run := sz.y - 3.0
	var stair_body := StaticBody3D.new()
	stair_body.name = str(pit.name) + "Escalinata"
	root.add_child(stair_body)
	for st in steps:
		var t1 := hz - float(st) * run / float(steps)
		var t0 := hz - float(st + 1) * run / float(steps)
		var top := y0 - float(st + 1) * PIT_DEPTH / float(steps)
		var sc := c + v * (t0 + t1) * 0.5
		var h := top - yb
		if h > 0.02:
			m.box(_mats.granite, Vector3(sc.x, yb + h * 0.5, sc.y), Vector3(sz.x - 0.04, h, t1 - t0), GRID_ROT)
			var scs := CollisionShape3D.new()
			var sbox := BoxShape3D.new()
			sbox.size = Vector3(sz.x - 0.04, h, t1 - t0)
			scs.shape = sbox
			scs.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(GRID_ROT)), Vector3(sc.x, yb + h * 0.5, sc.y))
			stair_body.add_child(scs)
	# Vestíbulo bajo nivel: fachada de vidrio con montantes en el fondo norte,
	# mirando hacia la escalinata (sur).
	var vb_a := c - u * hx - v * hz
	var vb_b := c + u * hx - v * hz
	var vdir := (vb_b - vb_a).normalized()
	var vout := v
	m.facade_quad(_mats.glass, vb_a, vdir, vout, 0.3, sz.x - 0.3, yb, yb + 3.4, 0.08)
	for k in 5:
		var t := 0.3 + float(k) * (sz.x - 0.6) / 4.0
		m.facade_box(_mats.iron, vb_a, vdir, vout, t - 0.06, t + 0.06, yb, yb + 3.4, 0.0, 0.16)
	m.facade_box(_mats.concrete, vb_a, vdir, vout, 0.0, sz.x, yb + 3.4, y0 - 0.01, 0.0, 0.3)
	# Barandas de vidrio y acero sobre los bordes largos y el borde sur.
	for i in 4:
		var a := poly[i]
		var b := poly[(i + 1) % 4]
		var L := a.distance_to(b)
		var dir := (b - a) / L
		var into := -BK.edge_out(a, b)
		# Sin baranda en el borde del vestíbulo (norte). En la llegada de la
		# escalinata (sur) solo tramos esquineros: la entrada queda al centro.
		if (a + b).distance_to((vb_a + vb_b)) < 0.5:
			continue
		var spans := [[0.0, L]]
		if ((a + b) * 0.5).distance_to(c + v * hz) < 0.5:
			spans = [[0.0, PIT_RAIL_STUB], [L - PIT_RAIL_STUB, L]]
		for sp in spans:
			m.facade_quad(_mats.rail_glass, a, dir, into, sp[0], sp[1], y0, y0 + 1.05, 0.12)
			m.facade_box(_mats.iron, a, dir, into, sp[0], sp[1], y0 + 1.05, y0 + 1.12, 0.06, 0.18)
	if _occ:
		_occ.register_polygon(pit.name, poly)
	skip_tree_zones.append(Rect2(c - Vector2(14, 14), Vector2(28, 28)))
	# Pasamanos invisibles: el pozo no tiene colisión de suelo (se cae al
	# vestíbulo) salvo el piso; la baranda bloquea el paso por los bordes.
	var body := StaticBody3D.new()
	body.name = pit.name + "Colision"
	root.add_child(body)
	for i in 4:
		var a := poly[i]
		var b := poly[(i + 1) % 4]
		var L := a.distance_to(b)
		var dir := (b - a) / L
		var spans := [[0.0, L]]
		if ((a + b) * 0.5).distance_to(c + v * hz) < 0.5:
			spans = [[0.0, PIT_RAIL_STUB], [L - PIT_RAIL_STUB, L]]  # entrada al centro
		for sp in spans:
			var mid: Vector2 = a + dir * (float(sp[0]) + float(sp[1])) * 0.5
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(float(sp[1]) - float(sp[0]), 1.2, 0.2)
			cs.shape = bs
			cs.transform = Transform3D(Basis(Vector3.UP, -atan2(dir.y, dir.x)), Vector3(mid.x, y0 + 0.6, mid.y))
			body.add_child(cs)
	var floor_cs := CollisionShape3D.new()
	var floor_bs := BoxShape3D.new()
	floor_bs.size = Vector3(sz.x, 0.5, sz.y)
	floor_cs.shape = floor_bs
	floor_cs.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(GRID_ROT)), Vector3(c.x, yb - 0.25, c.y))
	body.add_child(floor_cs)


# --- Óvalo Bandera Bicentenario y bandejón ---------------------------------------

func _build_ovalo(m: BK.Mesher, root: Node3D) -> void:
	var ov := _feature("ovalo_bicentenario")
	if ov.is_empty():
		return
	var poly := BK.simplify(BK.to_poly(ov.polygon), 0.4, 3.0)
	# Plataforma del óvalo (cancha de granito con cantos) y prados interiores.
	m.slab(_mats.granite, _mats.curb, poly, 0.0, Y_PAVE)
	for g in data.get("grass", []):
		var gp := BK.to_poly(g.polygon)
		var inter := Geometry2D.intersect_polygons(gp, poly)
		for part in inter:
			var pp := BK.simplify(BK.to_poly(Array(part)), 0.3, 4.0)
			if absf(BK.signed_area(pp)) < 4.0:
				continue
			var inner := BK.offset_miter(pp, -0.25)
			_ring_slab(m, _mats.curb, pp, inner, Y_PAVE, Y_CURB)
			m.slab(_mats.grass, _mats.curb, inner, Y_PAVE, Y_GRASS)
	if _occ:
		_occ.register_polygon("OvaloBicentenario", poly, ["MastilBicentenario", "Estatua", "Veg_", "FarolOvalo"])
	# Mástil de 61 m (OSM) con la Bandera Bicentenario gigante (ondea lento).
	for fp in _points("flagpole"):
		if str(fp.get("name", "")) != "Bandera Bicentenario":
			continue
		var p := _v2(fp.pos)
		m.cylinder(_mats.stone, Vector3(p.x, Y_PAVE, p.y), 2.4, 2.1, 0.8, 12, true)
		var giant := ChileanFlag.build_flagpole(61.0, 18.0, 12.0, true, 0.0)
		giant.name = "BanderaBicentenario"
		giant.position = Vector3(p.x, Y_PAVE + 0.8, p.y)
		giant.set_meta("ground_check", 1.5)
		root.add_child(giant)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 2.4
		cyl.height = 6.0
		cs.shape = cyl
		body.add_child(cs)
		body.position = Vector3(p.x, 3.0, p.y)
		root.add_child(body)
		if _occ:
			_occ.register_circle("MastilBicentenario", p, 3.0)
	# Estatua ecuestre del General San Martín (OSM) en el bandejón.
	for st in _points("statue"):
		if str(st.get("statue", "")) == "equestrian":
			equestrian(m, root, _v2(st.pos))


func equestrian(m: BK.Mesher, root: Node3D, p: Vector2, yaw := 15.0, marker_name := "EstatuaSanMartin") -> void:
	if _rs and _rs.is_on_road(p, 3.0):
		return
	var y := Y_PAVE
	m.box(_mats.stone, Vector3(p.x, y + 0.25, p.y), Vector3(6.0, 0.5, 3.6), yaw)
	m.box(_mats.stone, Vector3(p.x, y + 2.0, p.y), Vector3(4.6, 3.0, 2.4), yaw)
	m.box(_mats.stone, Vector3(p.x, y + 3.65, p.y), Vector3(5.0, 0.3, 2.8), yaw)
	var by := y + 3.8
	var bs := Basis(Vector3.UP, deg_to_rad(yaw))
	# Caballo encabritado estilizado y jinete.
	m.obox(_mats.bronze, Vector3(p.x, by + 2.1, p.y), bs.x, bs.y, bs.z, Vector3(3.0, 1.2, 1.0))
	for lx in [-1.1, 1.0]:
		var lp: Vector3 = Vector3(p.x, by, p.y) + bs.x * lx
		m.obox(_mats.bronze, lp + Vector3.UP * 0.8, bs.x, bs.y, bs.z, Vector3(0.35, 1.6, 0.8))
	var neck: Vector3 = Vector3(p.x, by + 3.0, p.y) + bs.x * 1.6
	m.obox(_mats.bronze, neck, bs.x, bs.y, bs.z, Vector3(0.7, 1.6, 0.6))
	m.obox(_mats.bronze, neck + Vector3.UP * 0.8 + bs.x * 0.5, bs.x, bs.y, bs.z, Vector3(1.1, 0.5, 0.5))
	var rider: Vector3 = Vector3(p.x, by + 2.7, p.y)
	m.cylinder(_mats.bronze, rider, 0.35, 0.3, 1.3, 8, false)
	m.dome(_mats.bronze, rider + Vector3.UP * 1.35, 0.25, 8, 3, 1.8)
	var marker := Node3D.new()
	marker.name = marker_name
	marker.position = Vector3(p.x, y, p.y)
	marker.set_meta("ground_check", 2.0)
	root.add_child(marker)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 4.0, 3.6)
	cs.shape = box
	body.add_child(cs)
	body.transform = Transform3D(bs, Vector3(p.x, y + 2.0, p.y))
	root.add_child(body)
	if _occ:
		_occ.register_circle("Estatua", p, 3.4)


# --- Bandejón central de la Alameda ------------------------------------------------

## Arbolado (plátano oriental, palma chilena, quillay), bancas y luminarias
## centrales sobre la plataforma del bandejón (MedianPlatforms, y = 0.14), a
## 1,5 m como mínimo de cada borde y fuera del Óvalo Bicentenario.
func _build_bandejon(m: BK.Mesher, root: Node3D) -> void:
	var v: Array = medians.get("v", [])
	var idx: Array = medians.get("i", [])
	if v.is_empty():
		return
	var tris := []
	var bounds := Rect2(Vector2(float(v[0]), float(v[1])), Vector2.ZERO)
	var k := 0
	while k + 2 < idx.size():
		var t := PackedVector2Array()
		for q in 3:
			var vi := int(idx[k + q]) * 2
			var pt := Vector2(float(v[vi]), float(v[vi + 1]))
			t.append(pt)
			bounds = bounds.expand(pt)
		tris.append(t)
		k += 3
	var inside := func(p: Vector2) -> bool:
		for t: PackedVector2Array in tris:
			if Geometry2D.point_is_inside_triangle(p, t[0], t[1], t[2]):
				return true
		return false
	var ov := _feature("ovalo_bicentenario")
	var ov_poly := BK.offset_miter(BK.to_poly(ov.polygon), 4.0) if not ov.is_empty() else PackedVector2Array()
	var species := ["platano", "palma", "platano", "quillay"]
	var bench_mat := LP.mat(Color("9e6838"), 0.06, 0.8)
	var placed := 0
	var lamps := 0
	var benches := 0
	var x := bounds.position.x + 4.0
	var col := 0
	while x < bounds.end.x:
		var z := bounds.position.y + 2.0
		while z < bounds.end.y:
			var p := Vector2(x, z)
			z += 3.0
			if not inside.call(p):
				continue
			var ok := true
			for d in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
				if not inside.call(p + d):
					ok = false
					break
			if not ok or (ov_poly.size() > 2 and Geometry2D.is_point_in_polygon(p, ov_poly)):
				continue
			if _rs and _rs.is_on_road(p, 2.0):
				continue
			# Una sola fila útil por columna: el primer punto válido (centro del bandejón angosto).
			if col % 3 == 0:
				trees.append({"kind": species[placed % species.size()], "pos": Vector3(p.x, Y_PAVE, p.y), "scale": 1.15, "inside": ""})
				placed += 1
			elif col % 6 == 1:
				ornamental_lamp(m, root, p, "LuminariaBandejon")
				lamps += 1
			elif col % 6 == 4 and (_occ == null or _occ.is_free(p, 1.3, _rs, 1.0, true)):
				_bench(m, bench_mat, p, 15.0)
				if _occ:
					_occ.register_circle("BancaBandejon", p, 1.3)
				benches += 1
			break
		x += 4.5
		col += 1
	print("[CivicDistrictBuilder] bandejón Alameda: %d árboles, %d luminarias, %d bancas" % [placed, lamps, benches])


func _bench(m: BK.Mesher, wood: Material, p: Vector2, yaw: float) -> void:
	var bs := Basis(Vector3.UP, deg_to_rad(yaw))
	var b := Vector3(p.x, Y_PAVE, p.y)
	for sx in [-1.2, 1.2]:
		m.box(_mats.iron, b + Vector3.UP * 0.22 + bs * Vector3(sx, 0, 0), Vector3(0.12, 0.44, 0.5), yaw)
	m.box(wood, b + Vector3.UP * 0.47, Vector3(2.8, 0.08, 0.5), yaw)
	m.box(wood, b + Vector3.UP * 0.85 + bs * Vector3(0, 0, -0.24), Vector3(2.8, 0.5, 0.06), yaw)


# --- Árboles (para VegetationSystem) ----------------------------------------------

func _collect_trees() -> void:
	var moneda := _feature("la_moneda")
	var mpoly := BK.to_poly(moneda.get("polygon", [])) if not moneda.is_empty() else PackedVector2Array()
	for t in _points("tree"):
		var p := _v2(t.pos)
		var kind := "quillay"
		var sc := 1.0
		if str(t.get("genus", "")) == "Washingtonia" or str(t.get("leaf_type", "")) == "palm":
			kind = "palma"
		elif str(t.get("genus", "")) == "Platanus" or str(t.get("object:street", "")) != "":
			kind = "platano"
		elif str(t.get("genus", "")) == "Acer":
			kind = "liquidambar"
		var y := Y_PAVE
		if mpoly.size() > 2 and Geometry2D.is_point_in_polygon(p, mpoly):
			y = Y_PAVE + 0.02
			sc = 0.8
		trees.append({"kind": kind, "pos": Vector3(p.x, y, p.y), "scale": sc, "inside": "PalacioLaMoneda" if y > Y_PAVE else ""})
	# Naranjos del Patio de los Naranjos (en la grilla de sus jardines).
	var lm_c := _v2(moneda.obb.center) if not moneda.is_empty() else Vector2(-51.774, 235.498)
	var rot := deg_to_rad(187.593)
	for gx in [-1.0, 1.0]:
		for ix in 3:
			for iz in 2:
				var loc := Vector2(gx * (14.0 + float(ix) * 4.8), -21.0 + float(iz) * 5.6)
				# Local del generador -> mundo (rotación Y de Godot).
				var wx := lm_c.x + loc.x * cos(rot) + loc.y * sin(rot)
				var wz := lm_c.y - loc.x * sin(rot) + loc.y * cos(rot)
				trees.append({"kind": "quillay", "pos": Vector3(wx, Y_PAVE + 0.2, wz), "scale": 0.45, "inside": "PalacioLaMoneda"})
	# El arbolado OSM ya cubre las plazas cívicas: VegetationSystem no repite ahí.
	for key in ["plaza_constitucion", "plaza_ciudadania", "la_moneda", "ovalo_bicentenario"]:
		var f := _feature(key)
		if f.is_empty():
			continue
		var r := Rect2(_v2(f.polygon[0]), Vector2.ZERO)
		for q in f.polygon:
			r = r.expand(_v2(q))
		skip_tree_zones.append(r)


# --- Edificios ---------------------------------------------------------------------

func _build_buildings(root: Node3D) -> void:
	var civic := Node3D.new()
	civic.name = "EdificiosBarrioCivico"
	root.add_child(civic)
	# Las fachadas del kit sobresalen hasta 0,8 m de la huella (pilastras,
	# cornisas): el recorte deja 0,9 m libres hasta la calzada.
	var road_polys := _road_buffers(1.0)
	var generic := []
	var placed_polys := []
	var skipped := 0
	var singular_polys := {}
	for b in data.get("buildings", []):
		if SINGULAR.has(str(b.osm)):
			var sp := _clip_roads(BK.simplify(BK.to_poly(b.polygon)), road_polys)
			singular_polys[str(b.osm)] = sp
			placed_polys.append(sp)
	for b in data.get("buildings", []):
		var osm := str(b.osm)
		if SINGULAR.has(osm):
			continue
		# Se simplifica UNA vez antes de recortar; el kit no vuelve a simplificar
		# (así la huella construida es exactamente la registrada).
		var poly := BK.simplify(BK.to_poly(b.polygon))
		poly = _clip_roads(poly, road_polys)
		poly = _clip_roads(poly, _landmark_circles()) if poly.size() >= 3 else poly
		# Las huellas OSM vecinas se pisan a veces unos centímetros: recortar
		# contra las ya ubicadas para que ningún volumen se cruce.
		if poly.size() >= 3:
			var others := []
			for q: PackedVector2Array in placed_polys:
				others.append({"poly": BK.offset_largest(q, 0.02), "rect": _rect_of(q).grow(0.1)})
			poly = _clip_roads(poly, others)
		if poly.size() < 3 or absf(BK.signed_area(poly)) < 30.0:
			skipped += 1
			continue
		if _occ and _collides_registered(poly):
			skipped += 1
			continue
		var levels := int(b.get("levels", 0))
		if levels <= 0:
			levels = _default_levels(float(b.area), str(b.name))
		generic.append({"id": osm.replace("/", "_"), "name": str(b.name), "footprint": poly, "levels": levels, "simplify": false})
		placed_polys.append(poly)
	# Medianeras: aristas cuyo exterior inmediato cae dentro de otro edificio.
	# Singulares al final: sus medianeras dependen de todas las huellas ubicadas.
	for b in data.get("buildings", []):
		if SINGULAR.has(str(b.osm)):
			var sp: PackedVector2Array = singular_polys[str(b.osm)]
			var sres := split_party(sp, placed_polys)
			_place_singular(civic, b, SINGULAR[str(b.osm)], sres[0], sres[1])
	for it in generic:
		var res := split_party(it.footprint, placed_polys)
		it["footprint"] = res[0]
		it["party_edges"] = res[1]
	var many := CivicBuilding.build_many(generic, "EdificiosOSM", Y_PAVE)
	civic.add_child(many)
	if _occ:
		for it in generic:
			_occ.register_polygon("Edificio_" + str(it.id), it.footprint, [], BK.envelope(it.footprint, it.party_edges))
	print("[CivicDistrictBuilder] edificios OSM: %d genéricos + %d singulares (%d descartados)" % [generic.size(), SINGULAR.size(), skipped])


## Ubica un edificio singular con su huella YA recortada contra las calzadas
## (en coordenadas locales de su rectángulo OSM) y sus medianeras.
func _place_singular(parent: Node3D, b: Dictionary, key: String, world_poly: PackedVector2Array, party: Array) -> void:
	var o: Dictionary = b.obb
	var c := Vector2(float(o.center[0]), float(o.center[1]))
	var th := deg_to_rad(float(o.rot_y))
	var local := []
	for q in world_poly:
		var d := q - c
		local.append([d.x * cos(th) - d.y * sin(th), d.x * sin(th) + d.y * cos(th)])
	var params := {"footprint": local, "party_edges": party, "simplify": false}
	var node: Node3D
	match key:
		"hacienda":
			node = Hacienda.build(params)
		"intendencia":
			node = Intendencia.build(params)
		"bancoestado":
			node = BancoEstado.build(params)
		"mop":
			node = MOP.build(params)
	node.position = Vector3(float(o.center[0]), Y_PAVE, float(o.center[1]))
	node.rotation_degrees.y = float(o.rot_y)
	parent.add_child(node)
	if _occ:
		_occ.register_polygon(node.name, world_poly, [], BK.envelope(world_poly, party, 0.9))


static func _default_levels(area: float, bname: String) -> int:
	if bname.begins_with("Ministerio") or bname.begins_with("Tesorería") or bname.begins_with("Contraloría"):
		return 9
	if area > 1500.0:
		return 9
	if area > 700.0:
		return 7
	if area > 300.0:
		return 5
	return 3


## Hitos circulares registrados (Torre Entel, mástiles monumentales) como
## polígonos para recortar huellas vecinas.
func _landmark_circles() -> Array:
	var out := []
	if _occ == null:
		return out
	for c in _occ.circles:
		if float(c.radius) < 5.0:
			continue
		var poly := PackedVector2Array()
		for i in 16:
			var a := TAU * float(i) / 16.0
			# + vuelo de cornisa: la envolvente del vecino tampoco entra al círculo.
			poly.append((c.pos as Vector2) + Vector2(cos(a), sin(a)) * (float(c.radius) + 0.3 + BK.FACADE_PROTRUSION))
		out.append({"poly": poly, "rect": Rect2(c.pos, Vector2.ZERO).grow(float(c.radius) + 0.5 + BK.FACADE_PROTRUSION)})
	return out


## Polígonos de calzada (ensanchados `margin`) para recortar huellas. Con
## `pedestrian` = true suma los paseos peatonales (Ahumada, Estado, 21 de Mayo…)
## con su ancho de OSM, que tampoco pueden quedar bajo un edificio.
func _road_buffers(margin: float, pedestrian := true) -> Array:
	var out := []
	if _rs == null:
		return out
	var segs: Array = _rs.driveable_segments.duplicate()
	if pedestrian:
		for seg in _rs.pedestrian_segments:
			if str(seg.highway) == "pedestrian":
				segs.append(seg)
	for seg in segs:
		var pts: PackedVector2Array = seg.points
		for poly in Geometry2D.offset_polyline(pts, float(seg.width) * 0.5 + margin, Geometry2D.JOIN_MITER, Geometry2D.END_ROUND):
			var r := Rect2(poly[0], Vector2.ZERO)
			for p in poly:
				r = r.expand(p)
			out.append({"poly": poly, "rect": r})
	return out


func _clip_roads(poly: PackedVector2Array, roads: Array) -> PackedVector2Array:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	var cur := poly
	for rd in roads:
		if not (rd.rect as Rect2).intersects(r):
			continue
		var res := Geometry2D.clip_polygons(cur, rd.poly)
		var best := PackedVector2Array()
		var best_a := 0.0
		for part in res:
			if Geometry2D.is_polygon_clockwise(part) and res.size() > 1 and absf(BK.signed_area(part)) < best_a:
				continue
			var a := absf(BK.signed_area(part))
			if a > best_a:
				best_a = a
				best = part
		if best_a < 1.0:
			return PackedVector2Array()
		cur = BK.to_poly(Array(best))
	return cur


static func _rect_of(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	return r


func _collides_registered(poly: PackedVector2Array) -> bool:
	for c in _occ.circles:
		if Geometry2D.is_point_in_polygon(c.pos, poly):
			return true
	for b in _occ.boxes:
		if not Geometry2D.intersect_polygons(poly, _occ.box_polygon(b)).is_empty():
			for part in Geometry2D.intersect_polygons(poly, _occ.box_polygon(b)):
				if absf(BK.signed_area(part)) > 0.5:
					return true
	for pg in _occ.polygons:
		for part in Geometry2D.intersect_polygons(poly, pg.poly):
			if absf(BK.signed_area(part)) > 0.5:
				return true
	return false


## Corta las aristas donde cambia la vecindad (tramo pegado a otra huella /
## tramo libre) y devuelve [polígono, índices de aristas medianeras]. Así una
## pared medianera solo en parte tiene fachada (y voladizos) solo en su tramo
## libre. Muestreo cada 0,5 m, sonda a 0,35 m hacia afuera.
static func split_party(poly: PackedVector2Array, others: Array) -> Array:
	var me := poly
	var out := PackedVector2Array()
	var flags := []
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var L := a.distance_to(b)
		var o := BK.edge_out(a, b)
		var steps := maxi(1, int(L / 0.5))
		var prev := -1
		out.append(a)
		var cur_start := out.size() - 1
		for k in steps:
			var t := (float(k) + 0.5) / float(steps)
			# Dos sondas: pegado (0,35 m) y a dos vuelos de cornisa. Si el vecino está
			# a menos de 2 × FACADE_PROTRUSION, las cornisas de ambos se cruzarían:
			# ese tramo se trata como medianera (muro liso, sin vuelo).
			var mid := a.lerp(b, t)
			var inside := 0
			for other: PackedVector2Array in others:
				if other == me:
					continue
				if Geometry2D.is_point_in_polygon(mid + o * 0.35, other) or Geometry2D.is_point_in_polygon(mid + o * (BK.FACADE_PROTRUSION * 2.0 - 0.05), other):
					inside = 1
					break
			if prev == -1:
				prev = inside
			elif inside != prev:
				var cut := a.lerp(b, float(k) / float(steps))
				if cut.distance_to(out[out.size() - 1]) > 0.6 and cut.distance_to(b) > 0.6:
					flags.append(prev)
					out.append(cut)
				prev = inside
		flags.append(maxi(prev, 0))
	var party := []
	for i in flags.size():
		if int(flags[i]) == 1:
			party.append(i)
	return [out, party]


static func _party_edges(poly_in: PackedVector2Array, others: Array) -> Array:
	var poly := poly_in
	var out := []
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var o := BK.edge_out(a, b)
		var hits := 0
		for t in [0.25, 0.5, 0.75]:
			var q := a.lerp(b, t) + o * 0.9
			for other: PackedVector2Array in others:
				if other == poly_in:
					continue
				if Geometry2D.is_point_in_polygon(q, other):
					hits += 1
					break
		if hits >= 2:
			out.append(i)
	return out


# --- Guardia de Carabineros ----------------------------------------------------------

func _spawn_guards(root: Node3D) -> void:
	# Puerta norte de La Moneda (OSM entrance=main en (−59.4, 180.0)): dos
	# carabineros a los costados del portón, 1,6 m delante de la fachada,
	# mirando a la Plaza de la Constitución; garitas a ambos lados.
	var moneda := _feature("la_moneda")
	if moneda.is_empty():
		return
	var c := _v2(moneda.obb.center)
	var rot := deg_to_rad(187.593)
	var guards := Node3D.new()
	guards.name = "GuardiaLaMoneda"
	root.add_child(guards)
	var m := BK.Mesher.new()
	var to_world := func(loc: Vector2) -> Vector2:
		return Vector2(c.x + loc.x * cos(rot) + loc.y * sin(rot), c.y - loc.x * sin(rot) + loc.y * cos(rot))
	var face := Vector3(sin(rot), 0, cos(rot))  # +Z local del palacio en mundo (norte)
	for sx in [-1.0, 1.0]:
		var gp: Vector2 = to_world.call(Vector2(sx * 3.4, 59.6))
		if _rs and _rs.is_on_road(gp, 0.6):
			push_warning("[CivicDistrictBuilder] puesto de guardia sobre calzada: %s" % gp)
			continue
		var g := CarabineroNpc.new()
		g.name = "CarabineroGuardia%d" % (1 if sx < 0.0 else 2)
		g.mode = CarabineroNpc.Mode.GUARD
		g.setup(Guard.build(), 1.7, 0.3)
		g.look_dir = face
		g.position = Vector3(gp.x, Y_PAVE, gp.y)
		g.set_meta("ground_check", 0.3)
		guards.add_child(g)
		guard_posts.append(Vector3(gp.x, Y_PAVE, gp.y))
		if _occ:
			_occ.register_circle("GuardiaLaMoneda", gp, 0.6)
		# Garita de guardia (caseta de madera oscura con techo) a 6 m del eje.
		var kp: Vector2 = to_world.call(Vector2(sx * 9.6, 59.4))
		if _occ and not _occ.is_free(kp, 0.9, _rs, 0.6, false):
			continue
		var b := Vector3(kp.x, Y_PAVE, kp.y)
		var ry := rad_to_deg(rot)
		m.box(_mats.iron, b + Vector3.UP * 0.05, Vector3(1.2, 0.1, 1.2), ry)
		m.box(LP.mat(Color("e6e0d2"), 0.03, 1.0), b + Vector3.UP * 1.25, Vector3(1.1, 2.3, 1.1), ry)
		m.box(_mats.glass, b + Vector3.UP * 1.6 + face * 0.56, Vector3(0.7, 0.9, 0.04), ry)
		m.box(_mats.iron, b + Vector3.UP * 2.5, Vector3(1.4, 0.2, 1.4), ry)
		if _occ:
			_occ.register_circle("GaritaLaMoneda", kp, 0.9)
	m.commit(guards, "Garitas")


## Banderas chilenas sobre los frontones de los cuerpos centrales de La Moneda
## (norte: 3 pisos, cornisa 15,2 m; sur: ático, 14,2 m).
func _palace_flags(root: Node3D) -> void:
	var moneda := _feature("la_moneda")
	if moneda.is_empty():
		return
	var c := _v2(moneda.obb.center)
	var rot := deg_to_rad(187.593)
	for spec in [[57.0, 15.2 + 3.2, 0.3, "BanderaNorteMoneda"], [-57.0, 14.2 + 3.2, 1.5, "BanderaSurMoneda"]]:
		var loc := Vector2(0.0, float(spec[0]))
		var w := Vector2(c.x + loc.x * cos(rot) + loc.y * sin(rot), c.y - loc.x * sin(rot) + loc.y * cos(rot))
		var f := ChileanFlag.build_flagpole(6.5, 3.4, 2.3, false, float(spec[2]))
		f.name = spec[3]
		f.position = Vector3(w.x, 0.14 + float(spec[1]), w.y)
		root.add_child(f)
