extends RefCounted
## Casa Matriz BancoEstado (Alameda 1111, ex Caja Nacional de Ahorros) con el
## Teatro Nacional Chileno (Sala Antonio Varas, Morandé 25) en su base.
## Huella real de OSM (way 40221637, 103,7 × 64,8 m, manzana Alameda–Morandé–
## Bandera). Volumen neoclásico-modernista de piedra crema: zócalo oscuro,
## pilastras colosales de doble altura en el acceso de la Alameda, ritmo
## ordenado de ventanas, y marquesina iluminada del teatro sobre Morandé con
## letrero TEATRO NACIONAL CHILENO (Label3D, sin texturas).
## Pivote en el centro de la huella (centro del rectángulo mínimo de OSM),
## ejes locales alineados a ese rectángulo; frente hacia +Z. Usa el kit de
## fachada cívica de bld-barrio-civico-01 (scripts/kit/building_kit.gd).

const Civic := preload("res://asset-library/buildings/bld-barrio-civico-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[-51.64, -11.1], [-51.53, -32.39], [-33.99, -32.39], [-34.33, -17.25], [-28.73, -17.85], [-28.53, -16.15], [-27.25, -16.29], [-27.0, -13.31], [-26.84, -11.28], [-25.13, -11.47], [-25.2, -12.08], [-10.16, -13.83], [-10.0, -12.41], [38.85, -18.09], [38.93, -19.64], [39.2, -25.17], [39.5, -30.35], [40.98, -30.24], [41.17, -32.38], [47.68, -32.38], [51.86, -32.38], [51.55, -20.86], [50.55, 16.48], [47.54, 18.06], [47.73, 18.8], [47.88, 19.65], [46.96, 21.44], [47.01, 22.24], [40.73, 21.65], [40.8, 22.93], [38.14, 22.94], [35.65, 23.14], [32.98, 23.44], [29.8, 24.01], [29.66, 22.84], [23.97, 24.49], [23.52, 25.41], [-28.74, 31.3], [-35.31, 32.04], [-38.59, 31.66], [-44.49, 32.38], [-50.34, 31.47], [-51.86, 29.52]],
	"levels": 11,
	"base_h": 5.4,
	"portico": {"normal": [0.0, 1.0], "near": [0.0, 28.0], "half": 20.0, "levels": 2, "pilasters": 10},
	"marquee": {"normal": [-1.0, 0.0], "near": [-52.0, 6.0], "width": 11.0, "text": "TEATRO NACIONAL CHILENO"},
	"wall_color": "#d9d1c1",
	"trim_color": "#e4ddcf",
	"stone_color": "#cdc4b3",
	"plinth_color": "#4a4844",
}


static func build(params := {}) -> Node3D:
	var root := Civic.build(DEFAULTS.merged(params, true))
	root.name = "BancoEstado"
	return root
