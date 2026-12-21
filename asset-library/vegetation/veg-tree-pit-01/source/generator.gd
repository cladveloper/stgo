extends RefCounted
## Alcorque (taza de árbol) (`veg-tree-pit-01`). La geometría vive en el kit de vegetación
## (scripts/kit/vegetation_kit.gd, especie "alcorque"): es la misma malla que
## VegetationSystem instancia con MultiMesh. Origen en el centro de la base.

const VegKit := preload("res://scripts/kit/vegetation_kit.gd")


static func build(_params := {}) -> Node3D:
	return VegKit.build("alcorque")
