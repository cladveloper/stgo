extends RefCounted
## Edificio del Barrio Cívico de Santiago con huella real (polígono OSM).
## Lenguaje común de los ministerios de los años 30–40 alrededor de La Moneda:
## zócalo de granito y pilares de piedra en el piso 1, imposta, grilla de
## pilastras y antepechos crema-piedra con ventanas individuales remetidas de
## vidrio gris azulado, banda de ático, cornisa y techo plano técnico.
## Pivote en el centro de la base (y = 0); frente hacia +Z (la huella por defecto
## es un rectángulo; en el mundo cada edificio recibe su polígono OSM).
## La geometría vive en scripts/kit/building_kit.gd (`civic_facade_building`).

const LP := preload("res://scripts/lowpoly.gd")
const BK := preload("res://scripts/kit/building_kit.gd")

const DEFAULTS := {
	"footprint": [[-21.0, -15.0], [21.0, -15.0], [21.0, 15.0], [-21.0, 15.0]],
	"levels": 8,
	"floor_h": 3.5,
	"base_h": 4.8,
	"bay": 3.6,
	"wall_color": "#d6d0c4",
	"trim_color": "#ddd7cb",
	"stone_color": "#ccc5b8",
	"plinth_color": "#8f8a82",
	"roof_color": "#79726a",
	"glass_color": "#2b3b49",
}

## Paletas sobrias de hormigón y piedra del Barrio Cívico (alternadas por edificio).
const PALETTES := [
	{"wall_color": "#d6d0c4", "trim_color": "#ddd7cb", "stone_color": "#ccc5b8"},
	{"wall_color": "#ccc5b8", "trim_color": "#d9d3c7", "stone_color": "#c2bbae"},
	{"wall_color": "#ddd7cb", "trim_color": "#e6e1d6", "stone_color": "#cfc8bb"},
	{"wall_color": "#d2c9b8", "trim_color": "#ded7c9", "stone_color": "#c4bcae"},
]


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "EdificioBarrioCivico"
	var m := BK.Mesher.new()
	var mats := BK.civic_materials(p)
	var poly := BK.to_poly(p.footprint)
	var h := BK.civic_facade_building(m, mats, poly, p)
	m.commit(root, "Edificio")
	BK.solid_polygon(root, BK.simplify(poly), 0.0, h)
	if p.has("marquee") and not (p.marquee as Dictionary).is_empty():
		BK.marquee_label(root, poly, p.marquee)
	return root


## Construye muchos edificios (huellas en coordenadas de mundo) en UNA malla
## compartida: `items` = [{"footprint": [[x, z], …], "levels": n, …}, …].
## Devuelve el nodo raíz con la malla y una colisión por edificio.
static func build_many(items: Array, root_name := "EdificiosBarrioCivico", y0 := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = root_name
	var m := BK.Mesher.new()
	m.xf = Transform3D(Basis.IDENTITY, Vector3(0, y0, 0))
	var mats_cache := {}
	var i := 0
	for it in items:
		var p := DEFAULTS.merged(PALETTES[i % PALETTES.size()], true).merged(it, true)
		var key := "%s|%s|%s" % [p.wall_color, p.trim_color, p.stone_color]
		if not mats_cache.has(key):
			mats_cache[key] = BK.civic_materials(p)
		var poly := BK.to_poly(p.footprint)
		var h := BK.civic_facade_building(m, mats_cache[key], poly, p)
		var cpoly := BK.simplify(poly) if bool(p.get("simplify", true)) else poly
		var body := BK.solid_polygon(root, cpoly, y0, y0 + h, "Colision_%s" % str(it.get("id", i)))
		body.set_meta("building_name", str(it.get("name", "")))
		i += 1
	m.commit(root, "Edificios")
	return root
