extends RefCounted
## Gestos retargeteados de KayKit (CC0) al rig del juego. Este asset no genera
## nada por código: `animations.tres` sale de tools/godot/retarget_kaykit.gd a
## partir de source/kaykit/Mage.glb. Para agregar o rehacer clips, ver asset.md.

const Rig := preload("res://asset-library/characters/rig-humanoid-01/source/generator.gd")
const LIBRARY := "res://asset-library/animations/anim-kaykit-gestures-01/animations.tres"


static func build_library() -> AnimationLibrary:
	return load(LIBRARY)


## Maniquí del rig con los clips cargados (preview).
static func build(_params := {}) -> Node3D:
	var root := Rig.build()
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	root.add_child(player)
	player.add_animation_library("", build_library())
	return root


static func preview_poses() -> Array:
	return [["kk_cheer", 0.4], ["kk_cheer", 0.9], ["kk_pickup", 0.5], ["kk_use_item", 0.6], ["kk_sit_chair", 0.5]]
