extends RefCounted
## Ilustre Municipalidad de Santiago (esquina nororiente de Plaza de Armas con
## 21 de Mayo). Huella OSM way 24964134 (46,9 × 58,4 m, alto 16 m). Neoclásico
## solemne de 3 pisos color piedra-marfil: zócalo de piedra, pilastras, balcones
## corridos, cornisa y balaustrada (la bandera la pone el mundo).
## Pivote en el centro del rectángulo mínimo OSM; frente hacia +Z. Usa el estilo
## clásico del kit de edificios (bld-edificio-patrimonial-01).

const Patrimonial := preload("res://asset-library/buildings/bld-edificio-patrimonial-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[-22.99, 27.68], [-22.93, 20.66], [-21.83, 20.67], [-21.74, 11.86], [-21.35, 11.87], [-21.34, 10.25], [-20.45, 10.26], [-20.36, 1.11], [-16.62, 1.11], [-16.57, -3.67], [-20.31, -3.67], [-23.43, -3.66], [-23.44, -11.34], [-15.22, -11.34], [-12.58, -11.35], [12.3, -11.36], [12.34, -12.9], [12.77, -28.08], [12.8, -29.18], [23.44, -28.87], [21.82, 28.61], [10.88, 28.61], [10.88, 29.18], [-10.93, 29.18], [-10.93, 28.61], [-23.0, 28.62]],
	"levels": 3,
	"floor_h": 5.2,
	"bay": 4.6,
	"wall_color": "#ddd5c6",
	"trim_color": "#ebe5d9",
	"plinth_color": "#96928a",
}


static func build(params := {}) -> Node3D:
	var root := Patrimonial.build(DEFAULTS.merged(params, true))
	root.name = "Municipalidad"
	return root
