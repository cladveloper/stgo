extends Resource
## VehicleConfiguration: todos los parámetros de un vehículo. Cada categoría
## (auto, moto, bus) usa la misma base con valores propios; ver presets abajo.

@export var display_name := "Sedán"
@export var category := "car" # car | motorcycle | bus

@export_group("Motor y transmisión")
@export var max_speed_kmh := 150.0
## Multiplicador general de la fuerza motriz.
@export var acceleration := 1.0
## Torque máximo del motor (Nm), en la mitad alta de las RPM.
@export var engine_torque := 260.0
@export var idle_rpm := 900.0
@export var redline_rpm := 6800.0
@export var shift_up_rpm := 6000.0
@export var shift_down_rpm := 2500.0
@export var gear_ratios := PackedFloat32Array([3.8, 2.45, 1.72, 1.3, 1.0])
@export var reverse_ratio := 3.1
@export var final_drive := 3.5
## Segundos sin tracción durante un cambio (pequeño tirón).
@export var shift_time := 0.2
## Shift: fuerza extra mientras dure la carga del turbo.
@export var turbo_multiplier := 1.4
@export var turbo_capacity := 3.0
@export var turbo_regen := 0.35

@export_group("Frenos y dirección")
## Fuerza de frenado total (N).
@export var braking := 11000.0
## Ángulo máximo de las ruedas a baja velocidad (grados).
@export var max_steer_deg := 34.0
## Ángulo máximo a velocidad máxima: la dirección se estabiliza al ir rápido.
@export var high_speed_steer_deg := 7.0
@export var steering_sensitivity := 1.0
## Rapidez con que las ruedas alcanzan el ángulo pedido (rad/s).
@export var steering_speed := 3.2
## Asistencia: amortigua el giro sobre sí mismo cuando el auto desliza (0..1).
@export var stability_assist := 0.55

@export_group("Neumáticos")
## Agarre lateral (multiplicador del límite de fricción).
@export var grip := 1.0
## Coeficiente de fricción del neumático (veces la carga).
@export var tire_friction := 1.25
## Agarre trasero con freno de mano: < 1 permite derrapar.
@export var drift_factor := 0.35
## Agarre trasero relativo al delantero (< 1 = más derrape en curvas fuertes).
@export var rear_grip := 0.92

@export_group("Masa y suspensión")
@export var mass := 1250.0
@export var suspension_rest := 0.3
@export var suspension_travel := 0.2
@export var suspension_stiffness := 52000.0
@export var suspension_damping := 4500.0
## Barra estabilizadora: reparte la compresión entre izquierda y derecha.
@export var anti_roll := 9000.0
## Centro de masa bajo el chasis (estabilidad).
@export var center_of_mass_y := -0.25

@export_group("Aerodinámica")
@export var drag := 0.42
@export var rolling_resistance := 14.0
## Fuerza hacia abajo ∝ v² para estabilidad a alta velocidad.
@export var downforce := 1.2

@export_group("Geometría")
@export var wheel_radius := 0.33
@export var wheelbase := 2.6
@export var track := 1.55
## Altura del centro de las ruedas bajo el origen del cuerpo.
@export var wheel_drop := 0.2
## Asiento del conductor (posición de los pies del personaje, local).
@export var seat := Vector3(0.38, -0.5, -0.32)
## Punto de la puerta del conductor (local, a nivel del suelo).
@export var door := Vector3(1.35, -0.53, -0.1)

@export_group("Cámara")
## Distancia de la cámara detenido y a velocidad máxima, altura del punto que
## mira, desplazamiento de ese punto a lo largo del vehículo e inclinación
## extra hacia abajo (rad). from_catalog() las calcula según el tamaño.
@export var cam_min_distance := 5.0
@export var cam_max_distance := 7.4
@export var cam_height := 1.3
@export var cam_target_z := 0.0
@export var cam_pitch := 0.0

@export_group("Modelo")
## Clave de la ficha en scripts/kit/vehicle_catalog.gd (medidas, pintura, equipamiento).
@export var model_key := "sedan"
## Parámetros extra para la ficha (p. ej. {"route": 2} en buses).
@export var model_params := {}
