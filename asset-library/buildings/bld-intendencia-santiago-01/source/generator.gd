extends RefCounted
## Intendencia de Santiago / Gobierno Regional Metropolitano (ex edificio del
## Diario Ilustrado, Morandé 93, esquina nororiente de Moneda con Morandé).
## Huella real de OSM (way 112319451, 29,9 × 26,7 m, esquina ochavada).
## Fachada neoclásica de 6 pisos color piedra con torreón esquinero cilíndrico
## rematado en cúpula y linterna, visible desde Plaza de la Constitución.
## Pivote en el centro de la huella (centro del rectángulo mínimo de OSM),
## ejes locales alineados a ese rectángulo; frente hacia +Z. Usa el kit de
## fachada cívica de bld-barrio-civico-01 (scripts/kit/building_kit.gd).

const Civic := preload("res://asset-library/buildings/bld-barrio-civico-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[14.94, -13.36], [14.95, -0.07], [14.96, 13.36], [-14.94, 13.35], [-14.96, -10.29], [-11.98, -13.36]],
	"levels": 6,
	"base_h": 5.2,
	"corner_tower": {"center": [-10.83, -9.25], "radius": 3.6, "extra": 7.4},
	"roof_boxes": false,
	"wall_color": "#ddd4c3",
	"trim_color": "#ede7da",
	"stone_color": "#d2c8b5",
	"plinth_color": "#96928a",
	"roof_color": "#6f6963",
}


static func build(params := {}) -> Node3D:
	var root := Civic.build(DEFAULTS.merged(params, true))
	root.name = "Intendencia"
	return root
