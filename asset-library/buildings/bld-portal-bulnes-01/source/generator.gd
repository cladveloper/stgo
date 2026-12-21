extends RefCounted
## Portal Bulnes (costado oriente de Plaza de Armas, entre Merced y Monjitas).
## Huella OSM relation 10078386 (30,8 × 54,0 m, 6 pisos, 16,8 m). Fachada
## comercial continua con galería cubierta en el piso 1 hacia la plaza (poniente,
## −X local) y pisos superiores con ventanas individuales remetidas.
## Pivote en el centro del rectángulo mínimo OSM; frente hacia +Z. Usa el estilo
## clásico del kit de edificios (bld-edificio-patrimonial-01).

const Patrimonial := preload("res://asset-library/buildings/bld-edificio-patrimonial-01/source/generator.gd")

const DEFAULTS := {
	"footprint": [[-15.42, -26.99], [-13.04, -26.99], [5.03, -26.97], [5.93, -21.58], [8.05, -16.34], [11.18, -11.73], [15.41, -8.02], [15.42, 26.99], [-10.38, 26.77], [-10.38, 23.87], [-12.9, 23.87], [-15.42, 23.87]],
	"levels": 5,
	"floor_h": 3.4,
	"bay": 4.0,
	"arcade_normals": [[-1.0, 0.0]],
	"arcade_depth": 4.5,
	"balustrade": false,
	"wall_color": "#d6c7ad",
	"trim_color": "#e7dcc6",
	"plinth_color": "#8f8a80",
}


static func build(params := {}) -> Node3D:
	var root := Patrimonial.build(DEFAULTS.merged(params, true))
	root.name = "PortalBulnes"
	return root
