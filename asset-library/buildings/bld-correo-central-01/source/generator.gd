extends RefCounted
## Correo Central de Santiago (Plaza de Armas 989, esquina norponiente con
## Puente). Huella OSM way 24964133 (32,6 × 57,9 m, alto 15,5 m). Neoclásico
## francés crema-marfil de 3 pisos con mansarda oscura con lucarnas, ventanas
## con balcón y pilastras.
## Pivote en el centro del rectángulo mínimo OSM; frente hacia +Z. Usa el estilo
## clásico del kit de edificios (bld-edificio-patrimonial-01).

const Patrimonial := preload("res://asset-library/buildings/bld-edificio-patrimonial-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[-5.49, -25.4], [5.44, -25.59], [5.39, -28.42], [15.49, -28.52], [15.54, -25.73], [16.15, -25.74], [16.28, -17.83], [16.29, -17.2], [15.56, -17.21], [15.2, -10.89], [13.75, -10.88], [13.77, -7.05], [15.22, -7.06], [15.37, 14.83], [15.9, 14.82], [15.99, 27.5], [15.99, 28.07], [15.99, 28.18], [-16.28, 28.93], [-16.28, 18.34], [-16.29, -3.07], [-16.29, -28.82], [-14.7, -28.83], [-5.5, -28.93], [-5.5, -28.29]],
	"levels": 3,
	"floor_h": 4.4,
	"bay": 4.2,
	"mansard": 3.4,
	"wall_color": "#e0d8c8",
	"trim_color": "#ebe4d6",
	"plinth_color": "#96928a",
	"roof_color": "#454c54",
}


static func build(params := {}) -> Node3D:
	var root := Patrimonial.build(DEFAULTS.merged(params, true))
	root.name = "CorreoCentral"
	return root
