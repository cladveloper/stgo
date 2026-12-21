extends RefCounted
## Palacio Arzobispal de Santiago (Plaza de Armas 444, esquina Compañía, al sur
## de la Catedral). Huella OSM relation 15585355 (53,0 × 78,4 m). Fachada
## neoclásica de 2 pisos haciendo juego con la Catedral: piedra clara, balcones,
## cornisa y balaustrada con remates.
## Pivote en el centro del rectángulo mínimo OSM; frente hacia +Z. Usa el estilo
## clásico del kit de edificios (bld-edificio-patrimonial-01).

const Patrimonial := preload("res://asset-library/buildings/bld-edificio-patrimonial-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[-26.49, 39.17], [-26.49, 38.94], [-26.49, -3.51], [-20.15, -3.5], [-20.15, -14.09], [-20.15, -28.38], [-8.25, -28.38], [-8.24, -39.22], [6.36, -39.21], [6.35, -7.55], [12.65, -7.54], [16.13, -7.54], [16.13, -6.57], [26.17, -6.56], [26.16, 0.64], [25.66, 0.65], [25.65, 6.21], [26.37, 6.21], [26.36, 23.69], [25.63, 23.69], [25.63, 28.73], [26.49, 28.74], [26.49, 36.74], [25.49, 36.74], [25.48, 35.98], [24.65, 35.98], [24.65, 36.83], [22.24, 39.22], [18.94, 39.21]],
	"levels": 2,
	"floor_h": 5.8,
	"bay": 5.0,
	"wall_color": "#d8cebc",
	"trim_color": "#ede6d8",
	"plinth_color": "#96928a",
}


static func build(params := {}) -> Node3D:
	var root := Patrimonial.build(DEFAULTS.merged(params, true))
	root.name = "PalacioArzobispal"
	return root
