extends RefCounted
## Presets de vehículos: física y manejo por modelo. La geometría (ruedas,
## asiento, puerta) se lee de la ficha del catálogo (scripts/kit/vehicle_catalog.gd)
## para que el modelo y la física nunca se desalineen. Para un vehículo nuevo:
## una ficha en el catálogo + un preset aquí (ver docs/VEHICLE_PIPELINE.md).

const Config := preload("res://scripts/vehicles/vehicle_config.gd")
const VK := preload("res://scripts/kit/vehicle_kit.gd")
const Catalog := preload("res://scripts/kit/vehicle_catalog.gd")

## Los pies del conductor van DRIVER_FEET_BELOW_SEAT bajo el cojín del asiento
## (seat[1] de la ficha). Contrato de altura (lo verifica asset_qa.gd): un
## personaje sentado mide a lo más 1,45 m desde sus pies y todo vehículo deja
## al menos 1,45 m entre los pies del conductor y el techo.
const DRIVER_FEET_BELOW_SEAT := 0.14


## Config con la geometría de la ficha `key` y la masa indicada. La suspensión,
## los frenos y la barra estabilizadora escalan con la masa respecto del sedán.
static func from_catalog(key: String, display_name: String, mass := 1250.0, params := {}) -> Resource:
	var c := Config.new()
	var s := VK.spec_of(Catalog.spec(key, params))
	c.display_name = display_name
	c.model_key = key
	c.model_params = params
	c.wheel_radius = s.wheel_radius
	c.wheelbase = s.wheelbase
	c.track = s.track
	c.mass = mass
	var k := mass / 1250.0
	c.suspension_stiffness = 52000.0 * k
	c.suspension_damping = 4500.0 * k
	c.anti_roll = 9000.0 * k
	c.braking = 11000.0 * k
	# Cámara: los vehículos largos y altos (buses) se miran desde más lejos y más
	# arriba, apuntando al centro de la carrocería y no al centro entre ejes.
	var zf := VK.z_front(s)
	var zr := VK.z_rear(s)
	var length := zf - zr
	if length > 6.0:
		c.cam_min_distance = 5.0 + (length - 5.5) * 0.95
		c.cam_max_distance = c.cam_min_distance * 1.3
		c.cam_height = 1.3 + maxf(float(s.roof_y) - 1.9, 0.0) * 1.9
		c.cam_target_z = (zf + zr) * 0.5
		c.cam_pitch = -0.07
	var body_y: float = c.wheel_drop + c.wheel_radius
	var seat: Array = s.seat
	c.seat = Vector3(seat[0], float(seat[1]) - DRIVER_FEET_BELOW_SEAT - body_y, seat[2])
	c.door = Vector3(float(s.width) * 0.5 + 0.5, -body_y, seat[2])
	return c


## Sedán urbano: el vehículo de referencia de calidad.
static func sedan() -> Resource:
	return from_catalog("sedan", "Sedán Andino")


## Taxi santiaguino: negro con techo amarillo; algo más pesado, más suave y con
## menos punta (y un turbo más corto).
static func taxi(key := "taxi_compact", display_name := "Taxi Santiago") -> Resource:
	var c := from_catalog(key, display_name, 1380.0)
	c.max_speed_kmh = 135.0
	c.engine_torque = 240.0
	c.braking = 10500.0
	c.max_steer_deg = 32.0
	c.drift_factor = 0.42
	c.suspension_stiffness = 48000.0
	c.suspension_damping = 4800.0
	c.turbo_capacity = 2.0
	return c


## Patrullas de Carabineros: sedan | suv | pickup | camaro.
static func police(kind := "sedan") -> Resource:
	match kind:
		"suv":
			var c := from_catalog("police_suv", "Carabineros SUV", 2500.0)
			c.engine_torque = 520.0
			c.max_speed_kmh = 170.0
			c.max_steer_deg = 30.0
			c.center_of_mass_y = -0.15
			return c
		"pickup":
			var c := from_catalog("police_pickup", "Carabineros Camioneta", 2150.0)
			c.engine_torque = 430.0
			c.max_speed_kmh = 160.0
			c.max_steer_deg = 30.0
			c.rear_grip = 0.86
			c.center_of_mass_y = -0.15
			return c
		"camaro":
			var c := from_catalog("police_camaro", "Carabineros Camaro", 1700.0)
			c.engine_torque = 560.0
			c.max_speed_kmh = 230.0
			c.redline_rpm = 7200.0
			c.shift_up_rpm = 6500.0
			c.tire_friction = 1.4
			c.downforce = 2.0
			c.turbo_multiplier = 1.5
			return c
	var c := from_catalog("police_sedan", "Carabineros Sedán", 1350.0)
	c.engine_torque = 300.0
	c.max_speed_kmh = 175.0
	return c


## Buses Red: rigid | electric | articulated. Pesados, lentos para arrancar y
## frenar, giro amplio. `route` 0–5 elige el letrero (506 … 519).
static func bus(kind := "rigid", route := 0) -> Resource:
	var keys := {"rigid": ["bus_rigid", "Bus Red", 12500.0], "electric": ["bus_electric", "Bus Red Eléctrico", 13500.0],
			"articulated": ["bus_articulated", "Bus Red Articulado", 17500.0]}
	var d: Array = keys.get(kind, keys.rigid)
	var c := from_catalog(d[0], d[1], d[2], {"route": route})
	c.category = "bus"
	c.max_speed_kmh = 85.0
	# Torque por tipo: el eléctrico sale más rápido; el articulado necesita más
	# para mover sus 17,5 t (rangos objetivo en tools/godot/vehicle_drive_test.gd).
	c.engine_torque = {"rigid": 1500.0, "electric": 1900.0, "articulated": 2100.0}.get(kind, 1500.0)
	c.redline_rpm = 3200.0
	c.shift_up_rpm = 2700.0
	c.shift_down_rpm = 1300.0
	c.idle_rpm = 600.0
	c.final_drive = 5.6
	c.shift_time = 0.35 if kind != "electric" else 0.1
	c.braking = 95000.0
	c.max_steer_deg = 38.0
	c.high_speed_steer_deg = 9.0
	c.steering_speed = 1.6
	c.stability_assist = 0.8
	c.drift_factor = 0.8
	c.turbo_multiplier = 1.0
	c.suspension_rest = 0.34
	c.center_of_mass_y = -0.3
	c.drag = 2.4
	c.rolling_resistance = 120.0
	return c


## Superdeportivos: lambo | ferrari | audi. Livianos, mucho torque, tope alto,
## neumáticos anchos, carga aerodinámica y centro de masa bajo.
static func supercar(brand := "lambo") -> Resource:
	var d: Array = {"lambo": ["super_lambo", "Lamborghini Huracán", 1420.0, 600.0, 285.0, 8500.0],
			"ferrari": ["super_ferrari", "Ferrari F8", 1435.0, 630.0, 295.0, 8200.0],
			"audi": ["super_audi", "Audi R8", 1500.0, 580.0, 260.0, 8400.0]}.get(brand, ["super_lambo", "Lamborghini Huracán", 1420.0, 600.0, 285.0, 8500.0])
	var c := from_catalog(d[0], d[1], d[2])
	c.engine_torque = d[3]
	c.max_speed_kmh = d[4]
	c.redline_rpm = d[5]
	c.shift_up_rpm = d[5] - 600.0
	c.shift_time = 0.12
	# Relación final larga: con 600+ N·m una corta patina y sale demasiado brusca.
	c.final_drive = 3.0
	c.tire_friction = 1.55
	c.downforce = 3.2
	c.center_of_mass_y = -0.18
	c.suspension_stiffness *= 1.25
	c.suspension_damping *= 1.2
	c.anti_roll *= 1.4
	c.braking = 15000.0
	c.max_steer_deg = 32.0
	c.turbo_multiplier = 1.5
	return c


## Autos normales de Santiago: car_vw_golf | car_mazda3 | car_hyundai_tucson | car_chevrolet_onix.
## Manejo ágil y equilibrado.
static func civilian(key := "car_vw_golf") -> Resource:
	var d: Array = {"car_vw_golf": ["Volkswagen Golf", 1300.0, 300.0, 180.0], "car_mazda3": ["Mazda 3", 1350.0, 280.0, 185.0],
			"car_hyundai_tucson": ["Hyundai Tucson", 1550.0, 340.0, 170.0], "car_chevrolet_onix": ["Chevrolet Onix", 1200.0, 250.0, 155.0]}.get(key, ["Volkswagen Golf", 1300.0, 300.0, 180.0])
	var c := from_catalog(key, d[0], d[1])
	c.engine_torque = d[2]
	c.max_speed_kmh = d[3]
	if key == "car_hyundai_tucson":
		c.max_steer_deg = 32.0
		c.center_of_mass_y = -0.2
	return c


## Eléctricos: tesla | byd. Pesados por la batería (centro de masa muy bajo),
## torque inmediato y sin cambios perceptibles.
static func electric(brand := "tesla") -> Resource:
	var d: Array = {"tesla": ["ev_tesla_model3", "Tesla Model 3", 1850.0, 540.0, 225.0], "byd": ["ev_byd_seal", "BYD Seal", 1950.0, 500.0, 210.0]}.get(brand,
			["ev_tesla_model3", "Tesla Model 3", 1850.0, 540.0, 225.0])
	var c := from_catalog(d[0], d[1], d[2])
	c.engine_torque = d[3]
	c.max_speed_kmh = d[4]
	c.shift_time = 0.08
	c.center_of_mass_y = -0.24
	c.tire_friction = 1.35
	return c
