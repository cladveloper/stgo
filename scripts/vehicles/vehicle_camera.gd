extends Node3D
## VehicleCamera: tercera persona detrás del vehículo, pensada para transmitir
## velocidad sin estorbar:
## - seguimiento suave con retraso (cinematográfico);
## - distancia y FOV que crecen con la velocidad;
## - retroceso al acelerar (la cámara se queda atrás un instante);
## - vibración sutil sobre 90 km/h y sacudida en los choques;
## - órbita horizontal con el mouse que vuelve sola detrás del auto;
## - SpringArm3D para no atravesar edificios.

## Distancias y altura: se toman de la configuración del vehículo al activarse
## (cam_* en vehicle_config.gd), así un bus se ve entero y un auto de cerca.
var min_distance := 5.0
var max_distance := 7.4
var height := 1.3
@export var base_fov := 64.0
@export var max_fov := 80.0
@export var follow_lag := 4.0
@export var mouse_sensitivity := 0.004
## Segundos sin mover el mouse antes de volver detrás del auto.
@export var recenter_delay := 1.2

var vehicle: RigidBody3D
var camera: Camera3D
var active := false

var _spring: SpringArm3D
var _yaw := 0.0
var _yaw_offset := 0.0
var _pitch_offset := 0.0
var _idle := 0.0
var _trauma := 0.0
var _prev_speed := 0.0
var _accel_push := 0.0


func setup(v: RigidBody3D) -> void:
	vehicle = v
	top_level = true
	_spring = SpringArm3D.new()
	_spring.margin = 0.25
	var probe := SphereShape3D.new()
	probe.radius = 0.3
	_spring.shape = probe
	_spring.add_excluded_object(vehicle.get_rid())
	add_child(_spring)
	camera = Camera3D.new()
	camera.fov = base_fov
	_spring.add_child(camera)
	vehicle.impact.connect(func(strength): add_shake(clampf(strength / 14.0, 0.15, 0.8)))


func activate() -> void:
	active = true
	_yaw = _heading() + PI
	_yaw_offset = 0.0
	var cfg: Resource = vehicle.config
	min_distance = cfg.cam_min_distance
	max_distance = cfg.cam_max_distance
	height = cfg.cam_height
	global_position = _target()
	camera.make_current()


func deactivate() -> void:
	active = false


func add_shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if active and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw_offset -= event.relative.x * mouse_sensitivity
		_pitch_offset = clampf(_pitch_offset - event.relative.y * mouse_sensitivity, -0.5, 0.35)
		_idle = 0.0


## Punto que mira la cámara: centro de la carrocería, a la altura configurada.
func _target() -> Vector3:
	return vehicle.global_position + vehicle.global_transform.basis.z * vehicle.config.cam_target_z + Vector3.UP * height


func _heading() -> float:
	var f := vehicle.global_transform.basis.z
	return atan2(f.x, f.z)


func _process(delta: float) -> void:
	if not active:
		return
	var kmh: float = vehicle.speed_kmh()
	var ratio := clampf(kmh / vehicle.max_speed_kmh(), 0.0, 1.0)
	# Volver detrás del auto si el jugador suelta el mouse.
	_idle += delta
	if _idle > recenter_delay:
		_yaw_offset = lerp_angle(_yaw_offset, 0.0, 1.0 - exp(-2.5 * delta))
		_pitch_offset = lerpf(_pitch_offset, 0.0, 1.0 - exp(-2.5 * delta))
	_yaw = lerp_angle(_yaw, _heading() + PI, 1.0 - exp(-follow_lag * delta))
	# Aceleración: la cámara se queda atrás al acelerar y se acerca al frenar.
	var accel := (kmh - _prev_speed) / maxf(delta, 0.001) / 3.6
	_prev_speed = kmh
	_accel_push = lerpf(_accel_push, clampf(accel * 0.06, -0.4, 0.6), 1.0 - exp(-3.0 * delta))
	_spring.spring_length = lerpf(min_distance, max_distance, ratio) + _accel_push
	camera.fov = lerpf(base_fov, max_fov, pow(ratio, 1.4))

	global_position = global_position.lerp(_target(), 1.0 - exp(-12.0 * delta))
	rotation = Vector3(-0.16 - 0.06 * (1.0 - ratio) + vehicle.config.cam_pitch + _pitch_offset, _yaw + _yaw_offset, 0)

	# Vibración: choques (trauma) + zumbido sutil sobre 90 km/h.
	_trauma = maxf(_trauma - delta * 1.8, 0.0)
	var t := Time.get_ticks_msec() / 1000.0
	var hum := clampf((kmh - 90.0) / 60.0, 0.0, 1.0) * 0.012
	var amp := _trauma * _trauma * 0.35 + hum
	camera.h_offset = amp * sin(t * 41.0)
	camera.v_offset = amp * sin(t * 33.0 + 1.7)
