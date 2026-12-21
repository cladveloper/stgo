extends RefCounted
## Kit de vegetación: fuente única de la geometría de las especies que dibuja
## VegetationSystem (scripts/world/vegetation_system.gd) y que la biblioteca
## registra como assets `veg-` (docs/research/SANTIAGO_URBAN_TREES.md).
##
## Cada especie es UNA malla de una superficie, pintada por color de vértice,
## pensada para instanciarse con MultiMeshInstance3D (1 draw call por especie).
## Origen en el centro de la base (y = 0). Sin colisión: el despeje lo resuelve
## SpatialOccupancy al plantar.
##
##   const VegKit := preload("res://scripts/kit/vegetation_kit.gd")
##   VegKit.mesh("platano")      # ArrayMesh de la especie
##   VegKit.platano()            # lo mismo, por nombre
##   VegKit.material()           # material compartido (color de vértice)
##   VegKit.build("platano")     # Node3D listo (generadores de la biblioteca)
##
## Las mallas son las mismas que VegetationSystem armaba en línea, sin los
## triángulos que sobran: anillos intermedios coplanares de troncos y ramas,
## triángulos degenerados de los polos de las esferas y, en la palma, las tapas
## y caras de fronda que quedan dentro de otra pieza. Así todas entran en el
## presupuesto de vegetación (≤ 400 triángulos, docs/ASSET_QUALITY_STANDARDS.md).
## Única diferencia medible con la malla original: una franja de pocos píxeles
## en el borde luz/sombra de los troncos (cambia la diagonal de las caras).

const COL_PLATANO_BARK := Color("857a66")
const COL_PLATANO_LEAF_A := Color("4b8b3b")
const COL_PLATANO_LEAF_B := Color("63a349")

const COL_QUILLAY_BARK := Color("594433")
const COL_QUILLAY_LEAF_A := Color("2f6b36")
const COL_QUILLAY_LEAF_B := Color("3e7f43")

const COL_LIQUID_BARK := Color("69513e")
const COL_LIQUID_LEAF_A := Color("4e993e")
const COL_LIQUID_LEAF_B := Color("c98d2e")

const COL_PRUNUS_BARK := Color("4a3532")
const COL_PRUNUS_LEAF_A := Color("732a3e")
const COL_PRUNUS_LEAF_B := Color("943a52")

const COL_PALM_TRUNK := Color("6e6152")
const COL_PALM_FROND_A := Color("3b7d35")
const COL_PALM_FROND_B := Color("4f9642")

const COL_JAC_BARK := Color("6b5645")
const COL_JAC_LEAF_A := Color("8278b4")
const COL_JAC_LEAF_B := Color("a096cc")

const COL_SHRUB := Color("3d8239")
const COL_SHRUB_LIGHT := Color("539e49")
const COL_ALCORQUE := Color("4e4338")
const COL_FLOWER_RED := Color("db3948")
const COL_FLOWER_YELLOW := Color("f0c435")
const COL_FLOWER_PINK := Color("d959a3")

## Clave de especie (la que usa VegetationSystem) → asset de la biblioteca y
## nombre del nodo (el mismo del MultiMeshInstance3D en el juego).
const SPECIES := {
	"platano": {"asset": "veg-plane-tree-01", "node": "PlatanoOriental"},
	"quillay": {"asset": "veg-quillay-01", "node": "Quillay"},
	"liquidambar": {"asset": "veg-sweetgum-01", "node": "Liquidambar"},
	"prunus": {"asset": "veg-purple-plum-01", "node": "CirueloPrunus"},
	"palma": {"asset": "veg-palm-02", "node": "PalmaChilena"},
	"jacaranda": {"asset": "veg-jacaranda-01", "node": "Jacaranda"},
	"shrub": {"asset": "veg-shrub-01", "node": "Arbustos"},
	"flowers": {"asset": "veg-flower-bed-01", "node": "Flores"},
	"alcorque": {"asset": "veg-tree-pit-01", "node": "Alcorques"},
}

static var _material: StandardMaterial3D


## Material compartido por toda la vegetación: color de vértice, mate.
static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.88
		_material.metallic = 0.0
	return _material


## Malla de una especie por su clave (ver SPECIES). null si la clave no existe.
static func mesh(kind: String) -> ArrayMesh:
	match kind:
		"platano":
			return platano()
		"quillay":
			return quillay()
		"liquidambar":
			return liquidambar()
		"prunus":
			return prunus()
		"palma":
			return palma()
		"jacaranda":
			return jacaranda()
		"shrub":
			return shrub()
		"flowers":
			return flowers()
		"alcorque":
			return alcorque()
	push_error("VegetationKit: especie desconocida '%s'" % kind)
	return null


## Nodo con la malla y el material de una especie (para los generadores de la
## biblioteca y para plantar ejemplares sueltos sin MultiMesh).
static func build(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = String(SPECIES.get(kind, {}).get("node", "Vegetation"))
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh(kind)
	mi.material_override = material()
	root.add_child(mi)
	return root


# --- Especies -------------------------------------------------------------------

## Plátano oriental: tronco alto grisáceo, 3 ramas gruesas ascendentes y gran copa abovedada.
static func platano() -> ArrayMesh:
	var st := _begin()
	_cyl(st, 0.30, 0.48, 3.6, 6, Vector3(0, 1.8, 0), Basis.IDENTITY, COL_PLATANO_BARK)
	for i in 3:
		var ang := float(i) * TAU / 3.0 + 0.3
		var b := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, 0.48)
		_cyl(st, 0.14, 0.24, 2.6, 5, Vector3(0, 3.3, 0) + b * Vector3(0, 1.2, 0), b, COL_PLATANO_BARK)
		var tip := Vector3(0, 3.3, 0) + b * Vector3(0, 2.5, 0)
		_sphere(st, 1.85, 7, 4, tip, COL_PLATANO_LEAF_A if i % 2 == 0 else COL_PLATANO_LEAF_B)
	_sphere(st, 2.25, 8, 4, Vector3(0, 6.4, 0), COL_PLATANO_LEAF_B)
	_sphere(st, 1.65, 7, 4, Vector3(0.4, 7.6, -0.3), COL_PLATANO_LEAF_A)
	return st.commit()


## Quillay nativo: tronco oscuro bifurcado, copa siempreverde densa irregular.
static func quillay() -> ArrayMesh:
	var st := _begin()
	_cyl(st, 0.22, 0.36, 2.2, 6, Vector3(0, 1.1, 0), Basis.IDENTITY, COL_QUILLAY_BARK)
	for i in 3:
		var ang := float(i) * TAU / 3.0
		var b := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, 0.38)
		_cyl(st, 0.11, 0.18, 1.8, 5, Vector3(0, 2.0, 0) + b * Vector3(0, 0.85, 0), b, COL_QUILLAY_BARK)
	_sphere(st, 1.65, 7, 4, Vector3(0, 3.8, 0), COL_QUILLAY_LEAF_A)
	_sphere(st, 1.35, 6, 4, Vector3(1.1, 3.3, 0.5), COL_QUILLAY_LEAF_B)
	_sphere(st, 1.30, 6, 4, Vector3(-1.0, 3.5, -0.6), COL_QUILLAY_LEAF_A)
	_sphere(st, 1.20, 6, 4, Vector3(0.2, 5.1, -0.2), COL_QUILLAY_LEAF_B)
	return st.commit()


## Liquidámbar: tronco recto y copa piramidal-ovalada estratificada con toques ámbar.
static func liquidambar() -> ArrayMesh:
	var st := _begin()
	# Conos muy ahusados: conservan los 4 anillos de la malla original; con uno solo
	# el sombreado marca las diagonales de las caras.
	_cyl(st, 0.18, 0.30, 2.8, 6, Vector3(0, 1.4, 0), Basis.IDENTITY, COL_LIQUID_BARK, true, 4)
	_cyl(st, 0.65, 1.75, 2.4, 7, Vector3(0, 3.5, 0), Basis.IDENTITY, COL_LIQUID_LEAF_A, true, 4)
	_cyl(st, 0.45, 1.35, 2.3, 7, Vector3(0, 5.3, 0), Basis.IDENTITY, COL_LIQUID_LEAF_A.lerp(COL_LIQUID_LEAF_B, 0.35), true, 4)
	_cyl(st, 0.12, 0.85, 2.0, 6, Vector3(0, 6.9, 0), Basis.IDENTITY, COL_LIQUID_LEAF_B, true, 4)
	return st.commit()


## Ciruelo de flor (Prunus): tronco delgado oscuro, ramas en vaso y copa burdeo.
static func prunus() -> ArrayMesh:
	var st := _begin()
	_cyl(st, 0.14, 0.22, 2.0, 6, Vector3(0, 1.0, 0), Basis.IDENTITY, COL_PRUNUS_BARK)
	for i in 3:
		var ang := float(i) * TAU / 3.0 + 0.5
		var b := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, 0.5)
		_cyl(st, 0.08, 0.12, 1.4, 5, Vector3(0, 1.8, 0) + b * Vector3(0, 0.65, 0), b, COL_PRUNUS_BARK)
		_sphere(st, 1.05, 6, 4, Vector3(0, 1.8, 0) + b * Vector3(0, 1.5, 0), COL_PRUNUS_LEAF_A if i % 2 == 0 else COL_PRUNUS_LEAF_B)
	_sphere(st, 1.25, 7, 4, Vector3(0, 3.8, 0), COL_PRUNUS_LEAF_B)
	return st.commit()


## Palma chilena / canaria: estípite robusto anillado + 14 frondas pinnadas arqueadas en 2 niveles.
static func palma() -> ArrayMesh:
	var st := _begin()
	# Tapas superiores fuera: la del tramo bajo queda dentro del tramo alto y la
	# del tramo alto, dentro del cogollo.
	_cyl(st, 0.34, 0.52, 4.4, 8, Vector3(0, 2.2, 0), Basis.IDENTITY, COL_PALM_TRUNK, false)
	_cyl(st, 0.28, 0.36, 4.8, 8, Vector3(0, 6.6, 0), Basis.IDENTITY, COL_PALM_TRUNK.lightened(0.06), false)
	_sphere(st, 0.55, 7, 4, Vector3(0, 9.0, 0), COL_PALM_TRUNK.darkened(0.15))
	# Nivel superior (6 frondas ascendentes) + nivel inferior (8 frondas arqueadas).
	# Cada fronda son dos cajas; la cara de arranque de cada una (−Z local) queda
	# dentro del cogollo o del primer tramo y no se genera.
	for tier in [0, 1]:
		var cnt := 6 if tier == 0 else 8
		var pitch1 := -0.35 if tier == 0 else 0.20
		var pitch2 := 0.35 if tier == 0 else 0.82
		var y0 := 9.25 if tier == 0 else 8.95
		for i in cnt:
			var ang := float(i) * TAU / float(cnt) + float(tier) * 0.4
			var b1 := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, pitch1)
			var mid := Vector3(0, y0, 0) + b1 * Vector3(0, 0, 1.6)
			_box(st, Vector3(0.58, 0.14, 1.7), Vector3(0, y0, 0) + b1 * Vector3(0, 0, 0.85), b1, COL_PALM_FROND_B if tier == 0 else COL_PALM_FROND_A, Vector3(0, 0, -1))
			var b2 := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, pitch2)
			_box(st, Vector3(0.46, 0.10, 1.8), mid + b2 * Vector3(0, 0, 0.9), b2, COL_PALM_FROND_A if i % 2 == 0 else COL_PALM_FROND_B, Vector3(0, 0, -1))
	return st.commit()


## Jacarandá: ramas abiertas y copa violácea extendida.
static func jacaranda() -> ArrayMesh:
	var st := _begin()
	_cyl(st, 0.22, 0.34, 2.9, 6, Vector3(0, 1.45, 0), Basis.IDENTITY, COL_JAC_BARK)
	for i in 3:
		var ang := float(i) * TAU / 3.0 + 0.2
		var b := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, 0.55)
		_cyl(st, 0.11, 0.17, 2.0, 5, Vector3(0, 2.7, 0) + b * Vector3(0, 0.95, 0), b, COL_JAC_BARK)
		_sphere(st, 1.45, 6, 4, Vector3(0, 2.7, 0) + b * Vector3(0, 2.0, 0), COL_JAC_LEAF_A if i % 2 == 0 else COL_JAC_LEAF_B)
	_sphere(st, 1.65, 7, 4, Vector3(0, 5.2, 0), COL_JAC_LEAF_B)
	return st.commit()


## Arbusto ornamental bajo (boj / pittosporum): tres volúmenes.
static func shrub() -> ArrayMesh:
	var st := _begin()
	_sphere(st, 0.72, 6, 4, Vector3(0, 0.48, 0), COL_SHRUB)
	_sphere(st, 0.54, 6, 3, Vector3(0.45, 0.38, 0.24), COL_SHRUB_LIGHT)
	_sphere(st, 0.50, 6, 3, Vector3(-0.42, 0.36, -0.22), COL_SHRUB)
	return st.commit()


## Macizo de flores: cama verde con cuatro matas (rojo, amarillo, rosado, rojo).
static func flowers() -> ArrayMesh:
	var st := _begin()
	_box(st, Vector3(1.5, 0.22, 0.85), Vector3(0, 0.11, 0), Basis.IDENTITY, COL_SHRUB)
	var cols := [COL_FLOWER_RED, COL_FLOWER_YELLOW, COL_FLOWER_PINK, COL_FLOWER_RED]
	for i in 4:
		_sphere(st, 0.19, 5, 3, Vector3(-0.48 + float(i) * 0.32, 0.30, (0.12 if i % 2 == 0 else -0.12)), cols[i])
	return st.commit()


## Alcorque (taza de árbol): placa de tierra vegetal al pie de los árboles de vereda.
static func alcorque() -> ArrayMesh:
	var st := _begin()
	_box(st, Vector3(1.45, 0.04, 1.45), Vector3(0, 0.02, 0), Basis.IDENTITY, COL_ALCORQUE)
	return st.commit()


# --- Primitivas pintadas ----------------------------------------------------------

static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _sphere(st: SurfaceTool, r: float, segs: int, rings: int, pos: Vector3, col: Color) -> void:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = segs
	sm.rings = rings
	_append(st, sm, Transform3D(Basis.IDENTITY, pos), col)


## Tronco o cono. `cap_top` = false cuando la tapa queda dentro de otra pieza.
## `rings`: anillos intermedios (0 en troncos; 4, como CylinderMesh, en conos de copa).
static func _cyl(st: SurfaceTool, top_r: float, bot_r: float, h: float, segs: int, pos: Vector3, b: Basis, col: Color,
		cap_top := true, rings := 0) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = rings
	cm.cap_top = cap_top
	_append(st, cm, Transform3D(b, pos), col)


## Caja. `skip` (normal local) omite esa cara cuando queda dentro de otra pieza.
static func _box(st: SurfaceTool, sz: Vector3, pos: Vector3, b: Basis, col: Color, skip := Vector3.ZERO) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	_append(st, bm, Transform3D(b, pos), col, skip)


## Agrega una primitiva transformada y pintada de un color, triángulo a triángulo
## (normales de la primitiva). Descarta los triángulos degenerados (polos de las
## esferas) y los de la cara `skip`.
static func _append(st: SurfaceTool, m: PrimitiveMesh, xf: Transform3D, col: Color, skip := Vector3.ZERO) -> void:
	var arr := m.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for t in range(0, idx.size(), 3):
		var a := verts[idx[t]]
		var b := verts[idx[t + 1]]
		var c := verts[idx[t + 2]]
		if (b - a).cross(c - a).length_squared() < 1e-12:
			continue
		if skip != Vector3.ZERO and normals[idx[t]].dot(skip) > 0.99 and normals[idx[t + 1]].dot(skip) > 0.99 \
				and normals[idx[t + 2]].dot(skip) > 0.99:
			continue
		for k in 3:
			var vi := idx[t + k]
			st.set_color(col)
			st.set_normal((xf.basis * normals[vi]).normalized())
			st.add_vertex(xf * verts[vi])
