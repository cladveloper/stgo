extends RefCounted
## Paradero RED Metropolitana: refugio (estructura gris, techo con franja roja,
## vidrio trasero y lateral, banca) y tótem de parada con cabezal rojo y
## recorridos; sin `roof`, solo el tótem. Frente hacia +Z (la calle). La forma
## sale de scripts/kit/furniture_kit.gd; en el juego lo pone street_sign_system.gd.

const KF := preload("res://scripts/kit/furniture_kit.gd")

const DEFAULTS := {"roof": true, "routes": "506 · 516"}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "BusStopRed"
	KF.spawn(root, KF.bus_stop_parts(bool(p.roof)))
	KF.bus_stop_labels(root, String(p.routes))
	return root
