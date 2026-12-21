extends RefCounted
## VehiclePhysics: vehículo de rayos sobre RigidBody3D, pensado para jugar.
## - Suspensión: un rayo por rueda con resorte, amortiguador y barra estabilizadora
##   (de ahí sale la transferencia de peso real al acelerar, frenar y girar).
## - Neumáticos: fuerza lateral proporcional al deslizamiento, limitada por la
##   carga × fricción. Al superar el límite el auto derrapa; el freno de mano baja
##   el agarre trasero.
## - Dirección: el ángulo máximo baja con la velocidad (responsiva a baja velocidad,
##   estable a alta) y una asistencia amortigua el trompo.
## - Tracción trasera, frenos en las cuatro ruedas, resistencia del aire y rodadura,
##   carga aerodinámica.

const GRAVITY := 9.8

var cfg: Resource
var steer := 0.0 # rad, + = izquierda
var wheels: Array = [] # Dictionary por rueda
var slip := 0.0 # deslizamiento lateral trasero promedio (m/s), para efectos y audio
var grounded := false


func _init(config: Resource) -> void:
	cfg = config
	var half_t: float = cfg.track * 0.5
	var half_b: float = cfg.wheelbase * 0.5
	for spec in [["FL", 1.0, 1.0], ["FR", -1.0, 1.0], ["RL", 1.0, -1.0], ["RR", -1.0, -1.0]]:
		wheels.append({
			"name": spec[0],
			"front": spec[2] > 0,
			# Punto de anclaje: centro de la rueda en reposo + largo de reposo hacia arriba.
			"mount": Vector3(half_t * spec[1], -cfg.wheel_drop + cfg.suspension_rest, half_b * spec[2]),
			"compression": 0.0,
			"contact": false,
			"load": 0.0,
			"distance": cfg.suspension_rest + cfg.wheel_radius,
			"lateral": 0.0,
			"longitudinal": 0.0,
		})


## cmd: drive (N), brake (0..1), handbrake (bool), steer (-1..1, + = izquierda)
func integrate(body: RigidBody3D, delta: float, cmd: Dictionary) -> void:
	var space := body.get_world_3d().direct_space_state
	var b := body.global_transform.basis
	var up := b.y.normalized()
	var fwd := b.z.normalized()
	var v := body.linear_velocity
	var speed := v.length()
	var fwd_speed := v.dot(fwd)
	var max_ms: float = cfg.max_speed_kmh / 3.6

	# Dirección con ángulo según velocidad.
	var max_angle := deg_to_rad(lerpf(cfg.max_steer_deg, cfg.high_speed_steer_deg, clampf(absf(fwd_speed) / max_ms, 0.0, 1.0)))
	var target: float = cmd.steer * max_angle * cfg.steering_sensitivity
	steer = move_toward(steer, target, cfg.steering_speed * delta)

	var length: float = cfg.suspension_rest + cfg.suspension_travel + cfg.wheel_radius
	var mass_share: float = body.mass * 0.25
	var rear_slip := 0.0
	grounded = false
	for w in wheels:
		var origin := body.to_global(w.mount)
		var q := PhysicsRayQueryParameters3D.create(origin, origin - up * length)
		q.exclude = [body.get_rid()]
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		var prev: float = w.compression
		if hit.is_empty():
			w.contact = false
			w.compression = -cfg.suspension_travel
			w.distance = length
			w.load = 0.0
			continue
		grounded = true
		w.contact = true
		var dist: float = origin.distance_to(hit.position)
		w.distance = dist
		var comp: float = cfg.suspension_rest - (dist - cfg.wheel_radius)
		w.compression = comp
		var spring: float = cfg.suspension_stiffness * comp
		var damper: float = cfg.suspension_damping * (comp - prev) / delta
		var wheel_load := clampf(spring + damper, 0.0, body.mass * GRAVITY * 1.6)
		w.load = wheel_load
		var at: Vector3 = hit.position - body.global_position
		body.apply_force(up * wheel_load, at)

		# Neumático: ejes de la rueda (las delanteras giran con la dirección).
		var wf := fwd.rotated(up, steer) if w.front else fwd
		var wl := up.cross(wf).normalized()
		var vel_at := body.linear_velocity + body.angular_velocity.cross(at)
		var lat_v := vel_at.dot(wl)
		var long_v := vel_at.dot(wf)
		w.lateral = lat_v
		w.longitudinal = long_v
		var mu: float = cfg.tire_friction * cfg.grip
		if not w.front:
			mu *= cfg.rear_grip * (cfg.drift_factor if cmd.handbrake else 1.0)
			rear_slip += absf(lat_v)
		var max_f := mu * wheel_load
		# Fuerza lateral: proporcional al deslizamiento hasta el límite de fricción.
		var lat_f := clampf(-lat_v * mass_share / delta * 0.32, -max_f, max_f)
		# Longitudinal: tracción trasera, frenos y freno de mano en las traseras.
		var long_f := 0.0
		if not w.front:
			long_f += cmd.drive * 0.5
		var brake_f: float = cfg.braking * 0.25 * cmd.brake
		if cmd.handbrake and not w.front:
			brake_f += cfg.braking * 0.35
		if brake_f > 0.0:
			long_f -= signf(long_v) * minf(brake_f, absf(long_v) * mass_share / delta)
		# Círculo de fricción: la tracción también tiene tope (con algo de margen arcade).
		long_f = clampf(long_f, -max_f * 1.3, max_f * 1.3)
		body.apply_force(wl * lat_f + wf * long_f, at)

	slip = rear_slip * 0.5
	_anti_roll(body, up)

	if grounded:
		# Resistencia del aire y rodadura, carga aerodinámica.
		body.apply_central_force(-v * speed * cfg.drag - v * cfg.rolling_resistance)
		body.apply_central_force(-up * speed * speed * cfg.downforce)
		# Asistencia de estabilidad: frena el giro que excede lo que pide la dirección.
		var expected: float = fwd_speed * tan(steer) / cfg.wheelbase
		var yaw := body.angular_velocity.dot(up)
		var assist: float = cfg.stability_assist * (0.25 if cmd.handbrake else 1.0)
		body.apply_torque(-up * (yaw - expected) * assist * body.mass * 0.9)


func _anti_roll(body: RigidBody3D, up: Vector3) -> void:
	for pair in [[0, 1], [2, 3]]:
		var l: Dictionary = wheels[pair[0]]
		var r: Dictionary = wheels[pair[1]]
		if not (l.contact and r.contact):
			continue
		var f: float = (l.compression - r.compression) * cfg.anti_roll
		body.apply_force(up * -f, body.global_transform.basis * l.mount)
		body.apply_force(up * f, body.global_transform.basis * r.mount)


## Centro de la rueda en coordenadas locales (para animar la suspensión).
func wheel_center_local(w: Dictionary) -> Vector3:
	return w.mount - Vector3(0, w.distance - cfg.wheel_radius, 0)
