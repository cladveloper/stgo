extends RefCounted
## Conjunto de animaciones de los personajes: los clips procedurales de
## anim-humanoid-locomotion-01 más los clips externos retargeteados (hoy, los
## gestos de KayKit). Lo usan el CharacterAnimator, el estudio de renders y el
## control de calidad, así todos ven exactamente los mismos clips.

const Locomotion := preload("res://asset-library/animations/anim-humanoid-locomotion-01/source/generator.gd")
## Bibliotecas extra (.tres) generadas con tools/godot/retarget_kaykit.gd.
const EXTRA := ["res://asset-library/animations/anim-kaykit-gestures-01/animations.tres"]
## Clips que no se registran en el juego (ninguno por ahora).
const SKIP := []

static var _library: AnimationLibrary
static var _extra_names: Array = []


static func library() -> AnimationLibrary:
	if _library == null:
		_library = Locomotion.build_library()
		for path in EXTRA:
			if not ResourceLoader.exists(path):
				continue
			var lib: AnimationLibrary = load(path)
			for clip in lib.get_animation_list():
				if clip in SKIP:
					continue
				_library.add_animation(clip, lib.get_animation(clip))
				_extra_names.append(String(clip))
	return _library


## Nombres de los clips externos (el animador los registra como acciones).
static func extra_actions() -> Array:
	library()
	return _extra_names
