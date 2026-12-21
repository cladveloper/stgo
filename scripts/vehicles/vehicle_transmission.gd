extends RefCounted
## VehicleTransmission: caja automática arcade. Las RPM salen de la velocidad
## real de las ruedas y la marcha; el torque sigue una curva simple; los cambios
## son automáticos según RPM, con un breve corte de tracción (se siente el cambio).
## gear: -1 = R, 0 = N, 1..n = marchas.

signal shifted(gear: int, up: bool)

var cfg: Resource
var gear := 0
var rpm := 900.0
var _shift_timer := 0.0


func _init(config: Resource) -> void:
	cfg = config
	rpm = cfg.idle_rpm


func gear_label() -> String:
	if gear < 0:
		return "R"
	if gear == 0:
		return "N"
	return str(gear)


func is_shifting() -> bool:
	return _shift_timer > 0.0


func ratio() -> float:
	if gear < 0:
		return cfg.reverse_ratio
	if gear == 0:
		return 0.0
	return cfg.gear_ratios[gear - 1]


## Devuelve la fuerza motriz en las ruedas (N, con signo: + adelante).
## forward_speed: m/s sobre el eje del auto; throttle 0..1; reverse: el jugador pide reversa.
func update(delta: float, forward_speed: float, throttle: float, reverse: bool) -> float:
	_shift_timer -= delta
	var gears: int = cfg.gear_ratios.size()
	# Selección de marcha.
	if reverse:
		if forward_speed < 1.5:
			gear = -1
	elif throttle > 0.05:
		if gear <= 0 and forward_speed > -1.0:
			gear = 1
	elif absf(forward_speed) < 0.3:
		gear = 0

	# RPM: con marcha, atadas a las ruedas; en neutro, suben libres con el acelerador.
	var wheel_rpm: float = absf(forward_speed) / (TAU * cfg.wheel_radius) * 60.0
	var target: float = cfg.idle_rpm
	if gear != 0:
		target = maxf(cfg.idle_rpm, wheel_rpm * ratio() * cfg.final_drive)
		# Patinando en primera arrancando, el motor sube algo más que las ruedas.
		if gear == 1 and throttle > 0.0:
			target = maxf(target, cfg.idle_rpm + throttle * 1800.0)
	else:
		target = cfg.idle_rpm + throttle * (cfg.redline_rpm - cfg.idle_rpm) * 0.6
	rpm = lerpf(rpm, minf(target, cfg.redline_rpm * 1.02), 1.0 - exp(-14.0 * delta))

	# Cambios automáticos.
	if gear >= 1 and _shift_timer <= 0.0:
		if rpm > cfg.shift_up_rpm and gear < gears and throttle > 0.1:
			gear += 1
			_shift_timer = cfg.shift_time
			shifted.emit(gear, true)
		elif rpm < cfg.shift_down_rpm and gear > 1:
			gear -= 1
			_shift_timer = cfg.shift_time * 0.5
			shifted.emit(gear, false)

	if gear == 0 or throttle <= 0.0:
		return 0.0
	var speed_kmh := absf(forward_speed) * 3.6
	if gear > 0 and speed_kmh >= cfg.max_speed_kmh:
		return 0.0
	if gear < 0 and speed_kmh >= 28.0:
		return 0.0
	var force: float = torque(rpm) * throttle * ratio() * cfg.final_drive / cfg.wheel_radius * 0.85 * cfg.acceleration
	if is_shifting():
		force *= 0.15
	return force if gear > 0 else -force


## Curva de torque: sube desde ralentí, máximo hacia el 65 % del rango, cae al corte.
func torque(at_rpm: float) -> float:
	var u := clampf((at_rpm - cfg.idle_rpm) / (cfg.redline_rpm - cfg.idle_rpm), 0.0, 1.05)
	if u >= 1.0:
		return cfg.engine_torque * 0.2
	return cfg.engine_torque * (0.62 + 0.38 * sin(u * PI * 0.78))


func rpm_ratio() -> float:
	return clampf((rpm - cfg.idle_rpm) / (cfg.redline_rpm - cfg.idle_rpm), 0.0, 1.0)
