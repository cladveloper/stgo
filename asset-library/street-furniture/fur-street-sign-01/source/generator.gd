extends RefCounted
## Letrero de esquina de Santiago Centro: poste y placas negras con borde blanco,
## nombre en mayúsculas, numeración de cuadra y flecha de sentido. La forma sale
## de scripts/kit/furniture_kit.gd; en el juego lo pone street_sign_system.gd con
## las calles reales de cada esquina.

const KF := preload("res://scripts/kit/furniture_kit.gd")

## plates: [{name, range, oneway, rot_y (grados), y}]
const DEFAULTS := {
	"plates": [
		{"name": "BANDERA", "range": "100        199", "oneway": true, "rot_y": 0.0, "y": 2.88},
		{"name": "AGUSTINAS", "range": "1000        1099", "oneway": true, "rot_y": 90.0, "y": 2.38},
	],
}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := Node3D.new()
	root.name = "StreetSign"
	var plates := []
	for pl in p.plates:
		plates.append({"text": "%s\n%s" % [pl.name, pl.range], "oneway": pl.get("oneway", true),
				"rot_y": deg_to_rad(float(pl.get("rot_y", 0.0))), "y": pl.get("y", 2.88)})
	KF.street_sign(root, plates)
	return root
