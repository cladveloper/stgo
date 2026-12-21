extends RefCounted
## Luminaria de vereda: poste cuadrado grafito con brazo hacia +Z (la calle).
## La forma sale de scripts/kit/furniture_kit.gd; en el juego street_sign_system.gd
## las funde todas en una malla (KF.append).

const KF := preload("res://scripts/kit/furniture_kit.gd")

const DEFAULTS := {}


static func build(_params := {}) -> Node3D:
	var root := Node3D.new()
	root.name = "StreetLamp"
	KF.spawn(root, KF.street_lamp_parts())
	return root
