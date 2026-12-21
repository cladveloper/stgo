extends RefCounted
## Semáforo de Santiago: poste grafito con brazo en voladizo y dos cabezas
## (Norte-Sur en la punta, Este-Oeste en el poste) con lentes rojo, ámbar y verde
## y viseras. La forma sale de scripts/kit/furniture_kit.gd; en el juego lo pone y
## anima scripts/world/traffic_light_system.gd. `ns` / `ew`: lente encendido de
## cada cabeza (r, y, g o vacío) para el preview.

const KF := preload("res://scripts/kit/furniture_kit.gd")

const DEFAULTS := {"ns": "r", "ew": "r"}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "TrafficLight"
	var lenses := KF.spawn(root, KF.traffic_light_parts())
	for head in ["ns", "ew"]:
		var k := ["r", "y", "g"].find(String(p[head]))
		if k >= 0:
			(lenses["%s_%s" % [head, p[head]]] as MeshInstance3D).material_override = KF.lens_on(k)
	return root
