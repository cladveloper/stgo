extends Node
## Pestañeo: muestra un instante la malla "Lids" (párpados cerrados) del
## personaje. Cada personaje parpadea a su ritmo; `squint(s)` cierra los ojos un
## momento (al recibir un golpe). Lo instala character_kit.gd.

var lids: MeshInstance3D
var _next := 2.0
var _closed := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = hash(str(get_path()))
	_next = _rng.randf_range(0.8, 4.0)


func squint(seconds := 0.3) -> void:
	_closed = maxf(_closed, seconds)


func _process(delta: float) -> void:
	if lids == null:
		return
	_closed -= delta
	_next -= delta
	if _next <= 0.0:
		_closed = 0.11
		# A veces un pestañeo doble.
		_next = 0.28 if _rng.randf() < 0.18 else _rng.randf_range(2.2, 6.0)
	lids.visible = _closed > 0.0
