extends RefCounted
## Sedán urbano. La forma sale del kit de vehículos (scripts/kit/vehicle_kit.gd) a
## partir de la ficha del catálogo (scripts/kit/vehicle_catalog.gd): medidas,
## pintura, equipamiento y rótulos se editan en la ficha, no aquí.
## Cumple el contrato de conducción: Wheel_FL/FR/RL/RR con "Spin", Headlights,
## BrakeLights; frente +Z; conductor a la izquierda (+X); sin colisiones.
## params: body_color, roof_color, taxi.

const VK := preload("res://scripts/kit/vehicle_kit.gd")
const Catalog := preload("res://scripts/kit/vehicle_catalog.gd")

const DEFAULTS := {}


static func key(p := {}) -> String:
	return "taxi_compact" if p.get("taxi", false) else "sedan"


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	return VK.build(Catalog.spec(key(p), p))
