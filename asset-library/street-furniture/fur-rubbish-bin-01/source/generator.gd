extends RefCounted
## Basurero verde de vereda. La forma sale de scripts/kit/furniture_kit.gd; en el
## juego street_sign_system.gd los funde todos en una malla (KF.append).

const KF := preload("res://scripts/kit/furniture_kit.gd")

const DEFAULTS := {}


static func build(_params := {}) -> Node3D:
	var root := Node3D.new()
	root.name = "RubbishBin"
	KF.spawn(root, KF.rubbish_bin_parts())
	return root
