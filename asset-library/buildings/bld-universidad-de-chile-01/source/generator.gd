extends RefCounted
## Casa Central de la Universidad de Chile (Alameda): fachada neoclásica amarilla
## de dos pisos con tres cuerpos salientes con frontón (centro y extremos), alas con
## pilastras, ventanas de medio punto abajo y rectangulares arriba, balaustrada,
## techos de zinc, cúpula trasera, estatua de Andrés Bello y reja de fierro.
## Origen en el centro de la planta del edificio; fachada hacia +Z (en z = depth/2).

const LP := preload("res://scripts/lowpoly.gd")
const Arch := preload("res://asset-library/architecture-details/arch-arched-opening-01/source/generator.gd")

## Alturas (m): piso 1 hasta la imposta, piso 2 hasta la cornisa, ático de los cuerpos.
const STRING_Y := 6.6
const CORNICE_Y := 13.4
const ATTIC_Y := 17.4
## Cuerpos salientes: ancho de los extremos y del centro, y cuánto sobresalen.
const END_W := 10.0
const CENTER_W := 11.0
const PROJ := 0.8

const DEFAULTS := {
	"width": 72.0,
	"depth": 56.0,
	"wall_color": "#dcbc5c",
	"trim_color": "#ece6d4",
	"roof_color": "#b39080",
	"door_color": "#7a4a2c",
	"iron_color": "#26272b",
	"bronze_color": "#4b4a42",
	"dome_color": "#b9c0c4",
	"statue": true,
	"fence": true,
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "UniversidadDeChile"
	var w: float = p.width
	var d: float = p.depth
	var front := d * 0.5

	var m := {
		"wall": LP.mat(LP.col(p.wall_color)),
		"plinth": LP.mat(LP.col(p.wall_color).darkened(0.14)),
		"baluster": LP.mat(LP.col(p.wall_color).darkened(0.06)),
		"trim": LP.mat(LP.col(p.trim_color), 0.04),
		"roof": LP.mat(LP.col(p.roof_color)),
		"door": LP.mat(LP.col(p.door_color), 0.05, 0.8),
		"opening": LP.mat(Color("2f3b42"), 0.04),
		"iron": LP.mat(LP.col(p.iron_color), 0.03),
		"bronze": LP.mat(LP.col(p.bronze_color), 0.05),
		"dome": LP.mat(LP.col(p.dome_color), 0.05),
	}

	# Volumen principal, techo de cuatro aguas aproximado y colisión.
	LP.box(root, Vector3(w, CORNICE_Y + 0.4, d), Vector3(0, (CORNICE_Y + 0.4) * 0.5, 0), m.wall)
	LP.solid_box(root, Vector3(w, CORNICE_Y + 0.4, d), Vector3(0, (CORNICE_Y + 0.4) * 0.5, 0))
	LP.prism(root, Vector3(d - 3.0, 2.6, w - 3.0), Vector3(0, CORNICE_Y + 0.4 + 1.3, 0), m.roof,
			Vector3(0, 90, 0))
	_lantern_roofs(root, w, d, m)

	# Alas de la fachada entre los cuerpos salientes.
	var wing_x0: float = w * 0.5 - END_W
	var wing_x1 := CENTER_W * 0.5
	var wing_len := wing_x0 - wing_x1
	var bays := maxi(2, int(round(wing_len / 4.2)))
	for s in [-1, 1]:
		_facade(root, wing_len, bays, true, Vector3(s * (wing_x0 + wing_x1) * 0.5, 0, front), 0, m)

	# Costados y fondo (más simples: se ven de lejos o en escorzo).
	var side_len := d - 12.0
	for s in [-1, 1]:
		_facade(root, side_len, int(round(side_len / 5.0)), false,
				Vector3(s * w * 0.5, 0, -6.0), 90 * s, m)
	_facade(root, w, int(round(w / 6.0)), false, Vector3(0, 0, -front), 180, m)

	# Cuerpos salientes con frontón.
	for s in [-1, 1]:
		_pavilion(root, Vector3(s * (w * 0.5 - END_W * 0.5), 0, front), END_W, false, m)
		# Costado exterior del cuerpo extremo (12 m de fondo, sobresale PROJ).
		_facade(root, 12.0, 2, false, Vector3(s * w * 0.5, 0, front + PROJ - 6.0), 90 * s, m)
	_pavilion(root, Vector3(0, 0, front), CENTER_W, true, m)

	# Cúpula del torreón trasero.
	var back := Vector3(0, CORNICE_Y + 0.4, -front + 9.0)
	LP.box(root, Vector3(8, 4.5, 8), back + Vector3(0, 2.25, 0), m.wall)
	LP.box(root, Vector3(8.6, 0.5, 8.6), back + Vector3(0, 4.6, 0), m.trim)
	LP.cylinder(root, 3.0, 3.0, 2.4, 12, back + Vector3(0, 6.05, 0), m.trim)
	LP.sphere(root, 3.0, 12, 4, back + Vector3(0, 7.25, 0), m.dome, Vector3.ONE, true)
	LP.cylinder(root, 0.7, 0.8, 1.6, 8, back + Vector3(0, 11.0, 0), m.trim)
	LP.cylinder(root, 0.05, 0.9, 1.0, 8, back + Vector3(0, 12.3, 0), m.dome)

	if p.statue:
		_statue(root, Vector3(0, 0, front + 5.5), m)
	if p.fence:
		var fz := front + 10.0
		var x_end: float = w * 0.5 + 2.0
		_fence(root, -x_end, -3.5, fz, m)
		_fence(root, 3.5, x_end, fz, m)
	return root


## Fachada de un ala de `length` m con `bays` vanos, centrada en `pos` y mirando a
## +Z rotada `rot_y`. rich: pilastras, marcos blancos y balaustrada (fachada principal).
static func _facade(parent: Node3D, length: float, bays: int, rich: bool, pos: Vector3,
		rot_y: float, m: Dictionary) -> void:
	var f := Node3D.new()
	f.position = pos
	f.rotation_degrees.y = rot_y
	parent.add_child(f)
	var step := length / bays
	LP.box(f, Vector3(length, 1.0, 0.3), Vector3(0, 0.5, 0.05), m.plinth)
	LP.box(f, Vector3(length, 0.4, 0.4), Vector3(0, STRING_Y, 0.1), m.trim)
	LP.box(f, Vector3(length, 0.7, 0.8), Vector3(0, CORNICE_Y, 0.25), m.trim)
	for i in bays:
		var x := -length * 0.5 + step * (i + 0.5)
		if rich:
			_arch(f, Vector3(x, 1.0, 0.08), 2.1, 4.3, m.trim)
			_arch(f, Vector3(x, 1.2, 0.16), 1.5, 3.8, m.opening)
			LP.box(f, Vector3(2.0, 3.9, 0.12), Vector3(x, 9.8, 0.08), m.trim)
			LP.box(f, Vector3(1.4, 3.3, 0.12), Vector3(x, 9.7, 0.14), m.opening)
			LP.box(f, Vector3(2.4, 0.3, 0.45), Vector3(x, 11.9, 0.2), m.trim)
		else:
			_arch(f, Vector3(x, 1.2, 0.05), 1.5, 3.8, m.opening)
			LP.box(f, Vector3(1.4, 3.3, 0.12), Vector3(x, 9.7, 0.05), m.opening)
	if not rich:
		return
	for i in bays + 1:
		var x := -length * 0.5 + step * i
		LP.box(f, Vector3(0.6, CORNICE_Y - 0.6, 0.25), Vector3(x, (CORNICE_Y - 0.6) * 0.5 + 0.3, 0.12), m.trim)
		LP.box(f, Vector3(0.6, 1.3, 0.6), Vector3(x, CORNICE_Y + 0.95, 0.25), m.trim)
	# Balaustrada: zócalo, banda de balaustres y pasamanos.
	LP.box(f, Vector3(length, 0.3, 0.6), Vector3(0, CORNICE_Y + 0.5, 0.25), m.trim)
	LP.box(f, Vector3(length, 0.8, 0.3), Vector3(0, CORNICE_Y + 1.05, 0.25), m.baluster)
	LP.box(f, Vector3(length, 0.25, 0.6), Vector3(0, CORNICE_Y + 1.55, 0.25), m.trim)


## Cuerpo saliente con ático y frontón. center: portada principal con escudo y medallón.
static func _pavilion(parent: Node3D, pos: Vector3, w: float, center: bool, m: Dictionary) -> void:
	var depth := 12.0
	var pv := Node3D.new()
	pv.position = pos
	parent.add_child(pv)
	var zf := PROJ
	LP.box(pv, Vector3(w, ATTIC_Y, depth), Vector3(0, ATTIC_Y * 0.5, zf - depth * 0.5), m.wall)
	LP.solid_box(pv, Vector3(w, ATTIC_Y, depth), Vector3(0, ATTIC_Y * 0.5, zf - depth * 0.5))
	LP.prism(pv, Vector3(w, 3.0, depth), Vector3(0, ATTIC_Y + 1.5, zf - depth * 0.5), m.roof)
	# Zócalo, imposta, cornisa y cornisa del ático.
	LP.box(pv, Vector3(w + 0.1, 1.0, 0.3), Vector3(0, 0.5, zf + 0.05), m.plinth)
	LP.box(pv, Vector3(w + 0.4, 0.45, 0.45), Vector3(0, STRING_Y, zf + 0.1), m.trim)
	LP.box(pv, Vector3(w + 0.8, 0.7, 0.9), Vector3(0, CORNICE_Y, zf + 0.3), m.trim)
	LP.box(pv, Vector3(w + 0.6, 0.4, 0.7), Vector3(0, ATTIC_Y, zf + 0.2), m.trim)
	# Pilastras de esquina (dos pisos y ático).
	for s in [-1, 1]:
		var x: float = s * (w * 0.5 - 0.5)
		LP.box(pv, Vector3(1.0, CORNICE_Y - 0.6, 0.3), Vector3(x, (CORNICE_Y - 0.6) * 0.5 + 0.3, zf + 0.12), m.trim)
		LP.box(pv, Vector3(0.9, ATTIC_Y - CORNICE_Y, 0.3), Vector3(x, (ATTIC_Y + CORNICE_Y) * 0.5, zf + 0.12), m.trim)
	# Frontón con remates.
	LP.prism(pv, Vector3(w, 3.0, 0.6), Vector3(0, ATTIC_Y + 1.7, zf - 0.1), m.wall)
	var rake := atan2(3.0, w * 0.5)
	for s in [-1, 1]:
		LP.box(pv, Vector3(sqrt(9.0 + w * w * 0.25) + 0.6, 0.35, 0.8),
				Vector3(-s * w * 0.25, ATTIC_Y + 1.85, zf + 0.05), m.trim, Vector3(0, 0, rad_to_deg(rake) * s))
		LP.box(pv, Vector3(0.6, 0.6, 0.6), Vector3(s * (w * 0.5 + 0.1), ATTIC_Y + 0.5, zf + 0.1), m.trim)
	LP.box(pv, Vector3(0.7, 0.9, 0.7), Vector3(0, ATTIC_Y + 3.45, zf), m.trim)

	# Arco grande del ático (ventana termal en los extremos, medallón en el centro).
	_arch(pv, Vector3(0, CORNICE_Y + 0.4, zf + 0.06), 4.8, 3.3, m.trim)
	if center:
		_arch(pv, Vector3(0, CORNICE_Y + 0.4, zf + 0.12), 3.8, 2.8, m.wall)
		LP.cylinder(pv, 0.75, 0.75, 0.2, 12, Vector3(0, CORNICE_Y + 1.7, zf + 0.2), m.trim, Vector3(90, 0, 0))
		LP.cylinder(pv, 0.55, 0.55, 0.2, 12, Vector3(0, CORNICE_Y + 1.7, zf + 0.26), m.opening, Vector3(90, 0, 0))
		# Escudo con dos figuras en el tímpano.
		LP.box(pv, Vector3(1.1, 1.5, 0.3), Vector3(0, ATTIC_Y + 1.1, zf + 0.25), m.trim)
		for s in [-1, 1]:
			LP.box(pv, Vector3(0.6, 1.3, 0.5), Vector3(s * 1.1, ATTIC_Y + 0.95, zf + 0.2), m.dome)
			LP.sphere(pv, 0.25, 6, 3, Vector3(s * 1.1, ATTIC_Y + 1.8, zf + 0.2), m.dome)
	else:
		_arch(pv, Vector3(0, CORNICE_Y + 0.6, zf + 0.12), 3.6, 2.3, m.opening)

	# Ventana del segundo piso.
	LP.box(pv, Vector3(3.2, 4.8, 0.14), Vector3(0, 9.8, zf + 0.08), m.trim)
	LP.box(pv, Vector3(2.5, 4.2, 0.14), Vector3(0, 9.7, zf + 0.14), m.opening)
	LP.box(pv, Vector3(3.6, 0.35, 0.5), Vector3(0, 12.4, zf + 0.2), m.trim)
	if center:
		LP.box(pv, Vector3(3.4, 0.25, 1.0), Vector3(0, 7.55, zf + 0.5), m.trim)
		LP.box(pv, Vector3(3.4, 0.9, 0.08), Vector3(0, 8.1, zf + 0.98), m.iron)

	# Puerta: portada con abanico en el centro; puerta con arco en los extremos.
	if center:
		_arch(pv, Vector3(0, 0, zf + 0.08), 4.8, 6.4, m.trim)
		_arch(pv, Vector3(0, 0, zf + 0.14), 3.6, 5.8, m.opening)
		LP.box(pv, Vector3(3.6, 4.0, 0.14), Vector3(0, 2.0, zf + 0.2), m.door)
	else:
		_arch(pv, Vector3(0, 0, zf + 0.08), 3.2, 5.2, m.trim)
		_arch(pv, Vector3(0, 0, zf + 0.14), 2.4, 4.7, m.door)


## Techos de los cuerpos salientes vistos desde atrás: tapas para que el volumen no
## quede hueco sobre la cornisa del cuerpo principal.
static func _lantern_roofs(parent: Node3D, w: float, d: float, m: Dictionary) -> void:
	for s in [-1, 1]:
		LP.prism(parent, Vector3(9.0, 2.4, 14.0), Vector3(s * (w * 0.5 - 6.0), CORNICE_Y + 1.6, -d * 0.5 + 9.0),
				m.roof)


## Estatua sedente de Andrés Bello sobre pedestal blanco (de frente hacia +Z).
static func _statue(parent: Node3D, pos: Vector3, m: Dictionary) -> void:
	LP.box(parent, Vector3(3.4, 0.8, 3.4), pos + Vector3(0, 0.4, 0), m.trim)
	LP.box(parent, Vector3(2.2, 3.0, 2.2), pos + Vector3(0, 2.3, 0), m.trim)
	LP.box(parent, Vector3(2.7, 0.4, 2.7), pos + Vector3(0, 4.0, 0), m.trim)
	LP.solid_box(parent, Vector3(3.4, 4.2, 3.4), pos + Vector3(0, 2.1, 0))
	LP.box(parent, Vector3(1.4, 1.0, 1.3), pos + Vector3(0, 4.7, -0.1), m.bronze)
	LP.box(parent, Vector3(1.0, 1.4, 0.75), pos + Vector3(0, 5.9, -0.35), m.bronze, Vector3(-6, 0, 0))
	LP.box(parent, Vector3(1.0, 0.5, 1.1), pos + Vector3(0, 5.3, 0.35), m.bronze)
	LP.box(parent, Vector3(0.9, 1.0, 0.4), pos + Vector3(0, 4.7, 0.75), m.bronze)
	LP.sphere(parent, 0.32, 8, 4, pos + Vector3(0, 6.95, -0.3), m.bronze)


## Reja de fierro sobre muro bajo amarillo, de x0 a x1 en z.
static func _fence(parent: Node3D, x0: float, x1: float, z: float, m: Dictionary) -> void:
	var length := x1 - x0
	var cx := (x0 + x1) * 0.5
	LP.box(parent, Vector3(length, 0.7, 0.5), Vector3(cx, 0.35, z), m.plinth)
	LP.box(parent, Vector3(length, 0.1, 0.1), Vector3(cx, 0.85, z), m.iron)
	LP.box(parent, Vector3(length, 0.3, 0.08), Vector3(cx, 2.75, z), m.iron)
	var n := int(length / 0.9)
	for i in n:
		LP.box(parent, Vector3(0.07, 2.2, 0.07), Vector3(x0 + (i + 0.5) * length / n, 1.8, z), m.iron)
	var posts := maxi(1, int(round(length / 12.0)))
	for i in posts + 1:
		LP.box(parent, Vector3(0.55, 3.3, 0.55), Vector3(x0 + i * length / posts, 1.65, z), m.iron)
	LP.solid_box(parent, Vector3(length, 3.0, 0.5), Vector3(cx, 1.5, z))


static func _arch(parent: Node3D, pos: Vector3, width: float, height: float, material: Material) -> void:
	var a := Arch.build({"width": width, "height": height, "depth": 0.12, "material": material})
	a.position = pos
	parent.add_child(a)
