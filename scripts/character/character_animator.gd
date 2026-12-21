extends RefCounted
## Controlador de animación (PlayerAnimationController) para personajes con
## rig-humanoid-01. NO decide estados: el controlador de movimiento (player.gd)
## es la única fuente de verdad y le indica qué clip de locomoción mostrar y a
## qué velocidad; este script solo mezcla.
##
## AnimationTree (BlendTree):
##   state (Transition, xfade) ─ move_speed (TimeScale) ─┐
##                                                       shot (OneShot) ─ output
##   action (Transition) ─ action_speed (TimeScale) ─────┘
## - state: clips de locomoción (LOCO_STATES).
## - shot: ataques y reacciones de cuerpo completo, con fundido de entrada y
##   salida, encima de la locomoción. La locomoción sigue corriendo debajo, así
##   que al terminar un golpe se vuelve sin saltos al estado actual.

const AnimationSet := preload("res://scripts/character/animation_set.gd")

const LOCO_STATES := ["idle", "walk", "run", "jump", "double_jump_flip", "fall",
		"landing_light", "landing", "landing_heavy", "crouch_idle", "crouch_walk", "slide", "dodge_roll",
		"zombie_idle", "zombie_walk", "death", "drive_sit", "pounce", "attention"]
const ACTIONS := ["punch_right", "punch_left", "kick", "critical_strike", "hit_reaction",
		"run_punch", "air_punch", "air_spin_kick", "slide_kick", "rising_uppercut", "claw_swipe",
		"hook", "elbow", "knee", "backfist", "roundhouse", "hammer", "sweep", "shoulder_charge", "dive_kick",
		"swing", "stab", "throw", "howl",
		"interact", "wave", "turn_180"]
## Crossfade por defecto entre clips de locomoción (s).
const XFADE := 0.16
## Crossfades específicos de entrada a un clip (entradas bruscas o suaves).
const XFADE_INTO := {"pounce": 0.08, "drive_sit": 0.3, "slide": 0.1, "dodge_roll": 0.06, "landing_light": 0.08, "landing_heavy": 0.06,
		"double_jump_flip": 0.08, "jump": 0.08, "crouch_idle": 0.14, "run": 0.2}
const ACTION_FADE_IN := 0.05
const ACTION_FADE_OUT := 0.12

## Clip de locomoción actual.
var state := ""
var action := ""

var _tree: AnimationTree
var _loco: AnimationNodeTransition

## La biblioteca se genera una vez y la comparten todos los personajes.
static var _library: AnimationLibrary


## model_root: nodo que contiene el Skeleton3D (el AnimationTree se agrega como hijo).
func _init(model_root: Node3D) -> void:
	_tree = AnimationTree.new()
	_tree.name = "AnimationTree"
	if _library == null:
		_library = AnimationSet.library() # clips procedurales + retargeteados
	_tree.add_animation_library("", _library)
	_tree.tree_root = _build_graph()
	model_root.add_child(_tree)
	# Las pistas apuntan a "Skeleton3D:Hueso" desde el padre del esqueleto
	# (el modelo puede tener un nodo de escala intermedio).
	var skel := model_root.find_child("Skeleton3D", true, false)
	if skel and skel.get_parent() != model_root:
		_tree.root_node = NodePath("../" + str(model_root.get_path_to(skel.get_parent())))
	_tree.active = true
	set_locomotion("idle", 1.0)


func _build_graph() -> AnimationNodeBlendTree:
	var bt := AnimationNodeBlendTree.new()
	var loco := AnimationNodeTransition.new()
	loco.xfade_time = XFADE
	_loco = loco
	bt.add_node("state", loco)
	for i in LOCO_STATES.size():
		loco.add_input(LOCO_STATES[i])
		bt.add_node("a_" + LOCO_STATES[i], _anim_node(LOCO_STATES[i]))
		bt.connect_node("state", i, "a_" + LOCO_STATES[i])
	bt.add_node("move_speed", AnimationNodeTimeScale.new())
	bt.connect_node("move_speed", 0, "state")

	var pick := AnimationNodeTransition.new()
	pick.xfade_time = 0.04
	bt.add_node("action", pick)
	var actions: Array = ACTIONS + AnimationSet.extra_actions()
	for i in actions.size():
		pick.add_input(actions[i])
		bt.add_node("x_" + actions[i], _anim_node(actions[i]))
		bt.connect_node("action", i, "x_" + actions[i])
	bt.add_node("action_speed", AnimationNodeTimeScale.new())
	bt.connect_node("action_speed", 0, "action")

	var shot := AnimationNodeOneShot.new()
	shot.fadein_time = ACTION_FADE_IN
	shot.fadeout_time = ACTION_FADE_OUT
	bt.add_node("shot", shot)
	bt.connect_node("shot", 0, "move_speed")
	bt.connect_node("shot", 1, "action_speed")
	bt.connect_node("output", 0, "shot")
	return bt


func _anim_node(clip: String) -> AnimationNodeAnimation:
	var n := AnimationNodeAnimation.new()
	n.animation = clip
	return n


## Muestra un clip de locomoción (con crossfade si cambia) a la velocidad dada.
func set_locomotion(clip: String, speed_scale: float) -> void:
	if clip != state:
		_loco.xfade_time = XFADE_INTO.get(clip, XFADE)
		state = clip
		_tree.set("parameters/state/transition_request", clip)
	_tree.set("parameters/move_speed/scale", speed_scale)
	if not action.is_empty() and not is_action_playing():
		action = ""


func clip_length(clip: String) -> float:
	return _tree.get_animation(clip).length


## Reproduce una acción (golpe, reacción) encima de la locomoción.
## speed escala la velocidad del clip (estado FLOW del combate: más rápido).
func play_action(clip: String, speed := 1.0) -> void:
	_tree.set("parameters/action/transition_request", clip)
	_tree.set("parameters/action_speed/scale", speed)
	_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	action = clip


## Corta la acción con fundido (cancelar un golpe con un salto, aterrizar).
func cancel_action() -> void:
	if is_action_playing():
		_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	action = ""


func is_action_playing() -> bool:
	return _tree.get("parameters/shot/active")
