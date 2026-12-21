extends RefCounted
## Edificio patrimonial / comercial del centro histórico de Santiago sobre una
## huella real (polígono OSM): neoclásico de 2 a 9 pisos con zócalo de granito,
## imposta por piso, pilastras, ventanas individuales con marco y balcón o reja,
## cornisa y balaustrada o mansarda; galería (portal) opcional en el piso 1.
## Pivote en el centro de la base; frente hacia +Z. Geometría en
## scripts/kit/building_kit.gd (`classic_building`).

const LP := preload("res://scripts/lowpoly.gd")
const BK := preload("res://scripts/kit/building_kit.gd")

const DEFAULTS := {
	"footprint": [[-16.0, -11.0], [16.0, -11.0], [16.0, 11.0], [-16.0, 11.0]],
	"levels": 5,
	"floor_h": 3.6,
	"bay": 4.0,
}

## Paletas sobrias del centro: crema, arena, marfil y terracota suave. Cada una
## con su alto de zócalo, para que dos vecinos nunca queden coplanares.
const PALETTES := [
	{"wall_color": "#ddd4c3", "trim_color": "#ece5d7", "plinth_color": "#96928a", "plinth_h": 0.9},
	{"wall_color": "#d6c7ad", "trim_color": "#e7dcc6", "plinth_color": "#8f8a80", "plinth_h": 0.98},
	{"wall_color": "#cfb8a0", "trim_color": "#e3d6c3", "plinth_color": "#8a847b", "plinth_h": 1.06},
	{"wall_color": "#d2c3a6", "trim_color": "#e4d9c3", "plinth_color": "#928d84", "plinth_h": 0.86},
	{"wall_color": "#c9a990", "trim_color": "#e0d2bf", "plinth_color": "#8c867d", "plinth_h": 1.12},
]


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(PALETTES[0], true).merged(params, true)
	var root := Node3D.new()
	root.name = "EdificioPatrimonial"
	var m := BK.Mesher.new()
	var poly := BK.to_poly(p.footprint)
	var h := BK.classic_building(m, BK.classic_materials(p), poly, p)
	m.commit(root, "Edificio")
	BK.solid_polygon(root, BK.simplify(poly) if bool(p.get("simplify", true)) else poly, 0.0, h)
	return root


## Muchos edificios (huellas en coordenadas de mundo) en UNA malla.
## `items` = [{"footprint", "levels", "floor_h", "arcade_normals", "party_edges", …}].
static func build_many(items: Array, root_name := "EdificiosPatrimoniales", y0 := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = root_name
	var m := BK.Mesher.new()
	m.xf = Transform3D(Basis.IDENTITY, Vector3(0, y0, 0))
	var cache := {}
	var i := 0
	for it in items:
		var p := DEFAULTS.merged(PALETTES[i % PALETTES.size()], true).merged(it, true)
		var key := "%s|%s" % [p.wall_color, p.trim_color]
		if not cache.has(key):
			cache[key] = BK.classic_materials(p)
		var poly := BK.to_poly(p.footprint)
		var h := BK.classic_building(m, cache[key], poly, p)
		var cpoly := BK.simplify(poly) if bool(p.get("simplify", true)) else poly
		BK.solid_polygon(root, cpoly, y0, y0 + h, "Colision_%s" % str(it.get("id", i)))
		i += 1
	m.commit(root, "Edificios")
	return root
