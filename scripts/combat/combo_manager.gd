extends RefCounted
## ComboManager: decide qué paso del combo toca según el ritmo de los clics.
## Lógica pura y determinista (sin nodos ni tiempo real), fácil de probar.
##
## - Un clic queda en buffer `buffer_time` segundos: si llega durante un ataque,
##   se ejecuta al alcanzar el punto de cancelación de ese ataque.
## - Después de terminar un ataque hay `window` segundos para encadenar el
##   siguiente; si no llega un clic a tiempo, el combo vuelve al paso 1.
## - El combo no pasa de `max_steps` (ni del largo de la secuencia del contexto).
## - Cada clic lleva su botón ("L" o "H"); `history` guarda los del combo en curso
##   y AttackLibrary.pick() elige el golpe según esa historia.

var window := 0.45
var buffer_time := 0.3
var max_steps := 4

## Paso del último ataque iniciado (0 = sin combo).
var step := 0
## Contexto fijado por el primer golpe del combo (ver AttackLibrary.SEQUENCES).
var context := ""

## Botones del combo en curso, uno por paso ("L" liviano, "H" fuerte).
var history := ""

var _buffer := 0.0
var _button := "L"
var _attacking := false
var _since_end := 0.0


func press(button := "L") -> void:
	_buffer = buffer_time
	_button = button


## Botón del clic en buffer.
func buffered_button() -> String:
	return _button


func has_buffered() -> bool:
	return _buffer > 0.0


## Paso que corresponde al próximo ataque, dado el contexto actual.
## Reinicia si la ventana venció, si se completó la secuencia o si el contexto
## cambió de suelo a aire (o al revés).
func next_step(current_context: String, sequence_length: int) -> int:
	if step == 0 or (not _attacking and _since_end > window):
		return 1
	if _is_air(current_context) != _is_air(context) or current_context.ends_with("double") != context.ends_with("double"):
		return 1
	if step >= mini(max_steps, sequence_length):
		return 1
	return step + 1


func start(new_step: int, current_context: String) -> void:
	if new_step == 1:
		context = current_context
		history = ""
	history += _button
	step = new_step
	_buffer = 0.0
	_attacking = true
	_since_end = 0.0


func finish() -> void:
	_attacking = false
	_since_end = 0.0


func reset() -> void:
	step = 0
	context = ""
	history = ""
	_attacking = false
	_buffer = 0.0


func update(delta: float) -> void:
	_buffer -= delta
	if not _attacking:
		_since_end += delta
		if _since_end > window and step != 0:
			step = 0


func _is_air(c: String) -> bool:
	return c.begins_with("air")
