extends RefCounted
## Portal Fernández Concha (costado sur de Plaza de Armas, entre Paseo Ahumada
## y Paseo Estado). Huella OSM way 1153214969 (116,3 × 64,8 m, 6 pisos,
## 16,8 m). Ocre-piedra cálido con galería comercial de arcos transitable en el
## piso 1 hacia la plaza (norte, −Z local), balcones rítmicos y cornisa.
## Pivote en el centro del rectángulo mínimo OSM; frente hacia +Z. Usa el estilo
## clásico del kit de edificios (bld-edificio-patrimonial-01).

const BK := preload("res://scripts/kit/building_kit.gd")
const Patrimonial := preload("res://asset-library/buildings/bld-edificio-patrimonial-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[-58.16, -0.53], [-58.16, -22.89], [-58.16, -24.77], [-54.77, -24.77], [-54.77, -31.02], [-47.73, -31.03], [-47.73, -31.68], [-41.36, -31.67], [-41.36, -31.02], [-33.54, -31.01], [-33.55, -30.38], [-12.73, -30.37], [-12.73, -31.53], [-11.48, -31.53], [-11.47, -32.38], [8.63, -32.37], [11.38, -32.37], [11.38, -31.52], [12.84, -31.51], [12.84, -30.59], [32.13, -30.58], [32.13, -30.97], [40.14, -30.97], [40.14, -31.76], [45.2, -31.76], [45.21, -30.96], [52.7, -30.95], [52.7, -25.35], [58.16, -25.35], [58.16, -23.43], [58.16, 1.84], [57.29, 1.85], [45.67, 1.83], [45.68, -3.48], [34.72, -3.49], [34.73, -7.49], [22.07, -7.5], [20.96, -7.5], [20.96, -12.02], [19.23, -12.02], [19.22, -11.35], [14.98, -11.35], [14.98, -12.05], [8.96, -12.06], [-0.45, -12.06], [-0.45, 28.52], [-5.77, 28.51], [-5.78, 32.38], [-21.39, 32.37], [-21.4, 21.66], [-22.56, 21.66], [-22.57, -12.08], [-35.21, -12.09], [-35.22, -11.39], [-39.57, -11.39], [-40.58, -11.4], [-40.58, -12.09], [-42.45, -12.1], [-42.45, -0.52], [-57.12, -0.54]],
	"levels": 5,
	"floor_h": 3.4,
	"bay": 5.5,
	"balconies": false,
	"pilasters": false,
	"arcade_normals": [[0.0, -1.0]],
	"arcade_depth": 5.0,
	"wall_color": "#d4c3a3",
	"trim_color": "#e6dac4",
	"plinth_color": "#8f8a80",
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	# Huella OSM de 60 vértices: se simplifica más (aristas ≥ 3 m, quiebres ≥ 12°)
	# para respetar el presupuesto de 8 000 triángulos.
	if bool(p.get("simplify", true)):
		p["footprint"] = Array(BK.simplify(BK.to_poly(p.footprint), 3.0, 12.0))
	p["simplify"] = false
	var root := Patrimonial.build(p)
	root.name = "PortalFernandezConcha"
	return root
