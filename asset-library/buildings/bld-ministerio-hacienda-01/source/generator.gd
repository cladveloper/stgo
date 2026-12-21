extends RefCounted
## Ministerio de Hacienda (Teatinos 120, costado poniente de Plaza de la
## Constitución). Huella real de OSM (relation 11317398, 61,0 × 53,7 m).
## Volumen monumental escalonado crema-piedra de 11 pisos: basamento alto de
## piedra (doble altura), grilla vertical de pilastras y ventanas remetidas,
## terraza retranqueada de 2 pisos y techo plano técnico.
## Pivote en el centro de la huella (centro del rectángulo mínimo de OSM),
## ejes locales alineados a ese rectángulo; frente hacia +Z. Usa el kit de
## fachada cívica de bld-barrio-civico-01 (scripts/kit/building_kit.gd).

const Civic := preload("res://asset-library/buildings/bld-barrio-civico-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[-26.9, -13.84], [-30.48, -13.83], [-30.5, -26.85], [-13.89, -26.85], [30.43, -26.85], [30.51, 24.52], [30.21, 25.2], [29.72, 25.84], [28.66, 26.69], [28.07, 26.84], [27.44, 26.85], [-27.28, 22.51], [-27.37, 12.46], [-26.65, 12.45]],
	"levels": 9,
	"base_h": 7.6,
	"tiers": [[4.5, 2]],
	"wall_color": "#ccc5b8",
	"trim_color": "#d9d3c7",
	"stone_color": "#c2bbae",
	"plinth_color": "#8a857c",
}


static func build(params := {}) -> Node3D:
	var root := Civic.build(DEFAULTS.merged(params, true))
	root.name = "MinisterioHacienda"
	return root
