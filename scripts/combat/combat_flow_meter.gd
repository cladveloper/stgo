extends RefCounted
## CombatFlowMeter: ritmo y precisión del combate (no es vida).
##
## - Sube al conectar golpes; más por paso de combo, por el remate del combo
##   y por cadenas de movimiento + ataque (ver PlayerCombatController).
## - Tras `decay_delay` s sin conectar, decae a `decay_rate` por segundo.
## - Estados: LOW (< flow_threshold), FLOW, CRITICAL (>= critical_threshold).
## - En CRITICAL, cada golpe conectado abre una ventana de crítico entre
##   `critical_open` y `critical_close` s después del impacto. Un ataque que
##   EMPIEZA dentro de esa ventana es crítico. Nunca es automático ni aleatorio.

enum State { LOW, FLOW, CRITICAL }

var min_value := 0.0
var max_value := 100.0
var flow_threshold := 40.0
var critical_threshold := 85.0
var combo_step_bonus := 0.25 # +25 % de ganancia por cada paso después del primero
var finisher_bonus := 10.0
var chain_bonus := 4.0 # por eslabón de la cadena de flujo
var decay_delay := 1.6
var decay_rate := 14.0
var critical_open := 0.15
var critical_close := 0.45

var value := 0.0
var _since_hit := 999.0


func get_state() -> State:
	if value >= critical_threshold:
		return State.CRITICAL
	if value >= flow_threshold:
		return State.FLOW
	return State.LOW


## Registra un golpe conectado. Devuelve cuánto subió el medidor.
func register_hit(base_gain: float, step: int, finisher: bool, chain: int) -> float:
	var gain := base_gain * (1.0 + combo_step_bonus * maxi(step - 1, 0))
	if finisher:
		gain += finisher_bonus
	gain += chain_bonus * chain
	var before := value
	value = clampf(value + gain, min_value, max_value)
	_since_hit = 0.0
	return value - before


func critical_window_open() -> bool:
	return get_state() == State.CRITICAL and _since_hit >= critical_open and _since_hit <= critical_close


## 0..1 dentro de la ventana (para el pulso del HUD); -1 si no está abierta.
func critical_window_progress() -> float:
	if not critical_window_open():
		return -1.0
	return (_since_hit - critical_open) / (critical_close - critical_open)


## El crítico gasta el medidor hasta el umbral de FLOW.
func consume_critical() -> void:
	value = flow_threshold
	_since_hit = 999.0


func update(delta: float) -> void:
	_since_hit += delta
	if _since_hit > decay_delay:
		value = maxf(value - decay_rate * delta, min_value)


func ratio() -> float:
	return (value - min_value) / (max_value - min_value)
