extends RefCounted
## Catedral Metropolitana de Santiago (costado poniente de Plaza de Armas,
## fachada de Joaquín Toesca hacia el oriente). Huella OSM relation 17172819
## (104,5 × 61,4 m, alto 13,75 m; torres de 44,25 m según OSM).
## - Cuerpo longitudinal por calle Catedral: 2 órdenes de 7 m con pilastras,
##   ventanas, cornisa y balaustrada.
## - Fachada oriente (+X local): dos torres campanario gemelas
##   (arch-bell-tower-01 a escala, con cruz arch-cross-01), cuerpo central con
##   pilastras pareadas, entablamento, frontón triangular y tres portales
##   arqueados (central más alto, arch-arched-opening-01) con nichos superiores,
##   y escalinata baja.
## - Cúpula trasera con tambor, linterna y cruz.
## Pivote en el centro del rectángulo mínimo OSM; la fachada principal mira a +X
## local (en el mundo, al oriente, hacia la plaza).

const LP := preload("res://scripts/lowpoly.gd")
const BK := preload("res://scripts/kit/building_kit.gd")
const Arch := preload("res://asset-library/architecture-details/arch-arched-opening-01/source/generator.gd")
const BellTower := preload("res://asset-library/architecture-details/arch-bell-tower-01/source/generator.gd")
const Cross := preload("res://asset-library/architecture-details/arch-cross-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[32.43, 4.24], [17.83, 4.25], [1.45, 4.23], [1.45, 15.08], [5.94, 15.1], [5.96, 29.4], [-4.52, 29.39], [-20.89, 29.41], [-20.89, 30.7], [-29.42, 30.7], [-29.42, 29.67], [-39.24, 29.64], [-40.5, 29.64], [-40.52, 24.83], [-40.55, 17.57], [-40.55, 12.8], [-40.54, 5.09], [-50.27, 5.11], [-52.23, 5.11], [-52.26, -30.7], [52.22, -30.7], [52.22, -29.39], [52.24, -17.44], [52.24, -7.58], [52.26, 4.24], [38.74, 4.24]],
	"wall_color": "#d8cebc",
	"trim_color": "#ede6d8",
	"plinth_color": "#96928a",
	"roof_color": "#6f6963",
	"dome_color": "#6c837c",
	"glass_color": "#2b3640",
	# Torres (OSM building:part de 44,25 m) y eje de la fachada, en local.
	"towers": [[46.6, -2.0], [46.2, -22.7]],
	"front_x": 52.2,
	"axis_z": -12.4,
	"dome_x": -22.0,
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "CatedralMetropolitana"
	# Mismos materiales que arch-bell-tower-01 (caché de LP.mat) para no sumar superficies.
	var mats := {
		"wall": LP.mat(LP.col(p.wall_color)),
		"trim": LP.mat(LP.col(p.trim_color)),
		"plinth": LP.mat(LP.col(p.plinth_color), 0.05, 1.3),
		"roof": LP.mat(LP.col(p.roof_color), 0.04, 2.2),
		"glass": LP.mat(Color("2f3b42"), 0.04),
		"iron": LP.mat(Color("2f3b42"), 0.04),
	}
	var dome_mat := LP.mat(LP.col(p.dome_color), 0.1)
	var m := BK.Mesher.new()
	var poly := BK.to_poly(p.footprint)
	var H := BK.classic_building(m, mats, poly, {"levels": 2, "floor_h": 7.0, "bay": 6.0, "balconies": false,
			"party_edges": p.get("party_edges", []), "simplify": p.get("simplify", true)})
	_front(m, mats, root, p, H)
	_dome(m, mats, dome_mat, root, p, H)
	m.commit(root, "Catedral")
	BK.solid_polygon(root, BK.simplify(poly) if bool(p.get("simplify", true)) else poly, 0.0, H)
	# Torres gemelas: arch-bell-tower-01 llevado a la escala OSM (planta ≈ 8,2 ×
	# 9,1 m, cruz a ≈ 44,5 m; OSM: 44,25 m). Escala casi uniforme (1,82 / 1,72)
	# para no achatar los vanos del campanario; el fuste (27,5 m) llega al
	# frontón y el campanario se recorta sobre la arboleda de la plaza. La
	# escala se aplica solo a la malla; la colisión es una caja propia por torre.
	for t in p.towers:
		var tower := BellTower.build({"wall_color": p.wall_color, "trim_color": p.trim_color, "dome_color": p.dome_color})
		for body in tower.find_children("*", "StaticBody3D", true, false):
			body.get_parent().remove_child(body)
			body.free()
		tower.scale = Vector3(1.82, 1.72, 1.82)
		tower.position = Vector3(float(t[0]), 0.0, float(t[1]))
		tower.rotation_degrees.y = 90.0
		root.add_child(tower)
		LP.solid_box(root, Vector3(8.2, 27.5, 9.1), Vector3(float(t[0]), 13.75, float(t[1])))
	return root


## Cuerpo central de la fachada oriente entre las torres.
static func _front(m: BK.Mesher, mats: Dictionary, root: Node3D, p: Dictionary, H: float) -> void:
	var fx: float = p.front_x
	var cz: float = p.axis_z
	var w := 16.0
	var top := 22.9
	var a := Vector2(fx, cz + w * 0.5)
	var dir := Vector2(0, -1)
	var out := Vector2(1, 0)
	# Volumen del cuerpo central (sobresale de la nave hasta 22,9 m).
	m.box(mats.wall, Vector3(fx - 3.0, top * 0.5, cz), Vector3(6.0, top, w), 0.0)
	m.facade_box(mats.plinth, a, dir, out, 0.0, w, 0.0, 1.2, 0.0, 0.5)
	m.facade_box(mats.trim, a, dir, out, -0.3, w + 0.3, H - 1.0, H, 0.0, 0.7)
	m.facade_box(mats.trim, a, dir, out, -0.3, w + 0.3, top - 0.8, top, -0.3, 0.7)
	# Pilastras pareadas de dos órdenes.
	for t in [0.7, 1.8, 4.9, 6.0, 10.0, 11.1, 14.2, 15.3]:
		m.facade_box(mats.trim, a, dir, out, t - 0.35, t + 0.35, 1.2, H - 1.0, 0.0, 0.45)
		m.facade_box(mats.trim, a, dir, out, t - 0.3, t + 0.3, H, top - 0.8, 0.0, 0.4)
	# Frontón triangular.
	m.gable(mats.trim, Vector3(fx + 0.1, top, cz), Vector3(w + 1.0, 5.2, 1.2), 90.0)
	# Escalinata baja.
	for s in 3:
		m.facade_box(mats.plinth, a, dir, out, -1.0 - float(s) * 0.2, w + 1.0 + float(s) * 0.2, 0.0, 0.45 - float(s) * 0.15, 0.0, 1.0 + float(s) * 0.7)
	# Tres portales arqueados (central más alto) y nichos superiores.
	for spec in [[8.0, 4.4, 8.6], [3.35, 2.8, 6.2], [12.65, 2.8, 6.2]]:
		var door := Arch.build({"width": spec[1], "height": spec[2], "depth": 0.3, "material": mats.glass})
		var dp := a + dir * float(spec[0]) + out * 0.45
		door.position = Vector3(dp.x, 0.0, dp.y)
		door.rotation_degrees.y = 90.0
		root.add_child(door)
		var nich := Arch.build({"width": spec[1] * 0.6, "height": 3.0, "depth": 0.2, "material": mats.glass})
		nich.position = Vector3(dp.x, H + 1.5, dp.y)
		nich.rotation_degrees.y = 90.0
		root.add_child(nich)


## Cúpula trasera sobre la nave: tambor con ventanas, casquete, linterna y cruz.
static func _dome(m: BK.Mesher, mats: Dictionary, dome_mat: Material, root: Node3D, p: Dictionary, H: float) -> void:
	var c := Vector3(float(p.dome_x), H, float(p.axis_z))
	m.box(mats.wall, c + Vector3.UP * 0.6, Vector3(13.0, 1.2, 13.0))
	m.cylinder(mats.wall, c + Vector3.UP * 1.2, 5.6, 5.6, 4.6, 12, false)
	m.cylinder(mats.trim, c + Vector3.UP * 5.8, 6.0, 6.0, 0.5, 12, false)
	for k in 12:
		var ang := TAU * (float(k) + 0.5) / 12.0
		var d := Vector3(cos(ang), 0, sin(ang))
		m.box(mats.glass, c + Vector3.UP * 3.4 + d * 5.62, Vector3(1.0, 2.2, 0.06), -rad_to_deg(atan2(d.z, d.x)) + 90.0)
	m.dome(dome_mat, c + Vector3.UP * 6.3, 5.9, 12, 4, 1.05)
	m.cylinder(mats.trim, c + Vector3.UP * 12.2, 1.0, 0.9, 2.2, 8, true)
	m.dome(dome_mat, c + Vector3.UP * 14.4, 1.1, 8, 2, 1.0)
	var cross := Cross.build({"size": 1.6})
	cross.position = c + Vector3.UP * 15.4
	root.add_child(cross)
