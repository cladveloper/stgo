extends RefCounted
## Catálogo de vehículos: una ficha por modelo, con medidas reales (m).
## Los generadores de asset-library/vehicles/* y los presets de conducción
## (scripts/vehicles/vehicle_presets.gd) leen de aquí, así el modelo y la física
## nunca se desalinean. Para un vehículo nuevo: agregar una ficha y un asset
## que llame a `VK.build(Catalog.spec("clave"))`. Ver docs/VEHICLE_PIPELINE.md.

const VK := preload("res://scripts/kit/vehicle_kit.gd")
const KC := preload("res://scripts/kit/kit_common.gd")

const GREEN := "#1f5a33" # verde institucional de Carabineros
const WHITE := "#ecece8"
const RED := "#c4222b" # rojo de los buses Red
const TAXI_BLACK := "#1d1d20"
const TAXI_YELLOW := "#f2c318"

## Recorridos de los buses Red (servicio → letrero).
const ROUTES := [["506", "PEÑALOLÉN"], ["508", "PUDAHUEL"], ["509", "ÑUÑOA"], ["516", "ALAMEDA"], ["518", "PROVIDENCIA"], ["519", "STGO CENTRO"]]

const BASE := {
	"sedan_compact": {"name": "SedanCompacto", "width": 1.7, "wheel_radius": 0.3, "wheelbase": 2.57, "track": 1.46, "front_overhang": 0.86, "rear_overhang": 0.94,
		"bumper_y": 0.54, "hood_front_y": 0.8, "hood_rear_y": 0.95, "belt_y": 0.99, "deck_y": 1.0, "roof_y": 1.6,
		"ws_base_z": 0.78, "roof_front_z": 0.15, "roof_rear_z": -0.92, "rw_base_z": -1.6, "roof_width": 0.78, "seat": [0.36, 0.27, -0.2]},
	"sedan_midsize": {"name": "SedanMediano", "width": 1.78, "wheel_radius": 0.32, "wheelbase": 2.7, "track": 1.53, "front_overhang": 0.94, "rear_overhang": 0.98,
		"bumper_y": 0.55, "hood_front_y": 0.8, "hood_rear_y": 0.96, "belt_y": 1.0, "deck_y": 1.02, "roof_y": 1.59,
		"ws_base_z": 0.85, "roof_front_z": 0.12, "roof_rear_z": -0.95, "rw_base_z": -1.72, "roof_width": 0.76, "boxy": 4.0, "rim": "alloy",
		"seat": [0.38, 0.27, -0.2], "headlight": [0.62, 0.72, 0.36, 0.09], "taillight": [0.6, 0.8, 0.34, 0.1]},
	"sedan_old": {"name": "SedanAntiguo", "width": 1.65, "wheel_radius": 0.29, "wheelbase": 2.43, "track": 1.42, "front_overhang": 0.9, "rear_overhang": 1.0,
		"bumper_y": 0.52, "hood_front_y": 0.84, "hood_rear_y": 0.9, "belt_y": 0.94, "deck_y": 0.94, "roof_y": 1.57,
		"ws_base_z": 0.62, "roof_front_z": 0.22, "roof_rear_z": -0.78, "rw_base_z": -1.25, "roof_width": 0.84, "boxy": 6.0, "rim": "steel", "rim_color": "#8d9197", "dirt": 0.75,
		"seat": [0.35, 0.25, -0.18], "headlight": [0.66, 0.7, 0.26, 0.14], "taillight": [0.66, 0.74, 0.26, 0.14]},
	"suv": {"name": "Suv", "width": 2.04, "wheel_radius": 0.4, "wheelbase": 2.95, "track": 1.74, "front_overhang": 1.02, "rear_overhang": 1.2, "clearance": 0.3,
		"bumper_y": 0.72, "hood_front_y": 1.12, "hood_rear_y": 1.22, "belt_y": 1.25, "deck_y": 1.25, "roof_y": 1.89,
		"ws_base_z": 0.88, "roof_front_z": 0.4, "roof_rear_z": -2.5, "rw_base_z": -2.6, "roof_width": 0.86, "boxy": 6.0, "rim": "steel", "rim_color": "#17181b",
		"tire_width": 0.3, "seat": [0.44, 0.5, 0.0], "features": ["third_window", "flares", "steps"], "headlight": [0.64, 0.98, 0.4, 0.16], "taillight": [0.84, 1.25, 0.12, 0.4]},
	"pickup": {"name": "Camioneta", "width": 1.86, "wheel_radius": 0.39, "wheelbase": 3.08, "track": 1.56, "front_overhang": 0.98, "rear_overhang": 1.27, "clearance": 0.3,
		"bumper_y": 0.7, "hood_front_y": 1.06, "hood_rear_y": 1.16, "belt_y": 1.2, "deck_y": 1.2, "roof_y": 1.8,
		"ws_base_z": 0.92, "roof_front_z": 0.42, "roof_rear_z": -0.92, "rw_base_z": -1.0, "roof_width": 0.84, "boxy": 6.0, "rim": "steel", "rim_color": "#17181b",
		"tire_width": 0.3, "dirt": 0.5, "seat": [0.42, 0.46, 0.0], "features": ["bed", "rollbar", "flares", "steps"], "headlight": [0.64, 0.95, 0.4, 0.14],
		"taillight": [0.88, 1.0, 0.1, 0.34]},
	"coupe": {"name": "Cupe", "width": 1.92, "wheel_radius": 0.36, "wheelbase": 2.85, "track": 1.62, "front_overhang": 0.98, "rear_overhang": 1.0, "clearance": 0.16,
		"bumper_y": 0.52, "hood_front_y": 0.82, "hood_rear_y": 0.95, "belt_y": 0.98, "deck_y": 1.0, "roof_y": 1.45,
		"ws_base_z": 0.5, "roof_front_z": -0.2, "roof_rear_z": -0.95, "rw_base_z": -1.85, "roof_width": 0.74, "boxy": 4.5, "rim": "alloy", "rim_color": "#8f939a",
		"tire_width": 0.3, "doors": 2, "seat": [0.42, 0.12, -0.55], "features": ["spoiler", "hood_scoop"], "headlight": [0.66, 0.74, 0.3, 0.08],
		"taillight": [0.62, 0.84, 0.36, 0.09]},
	# Superdeportivo de motor central: cabina adelantada, capó corto en cuña y cubierta
	# del motor larga. Techo a 1,40 m (real ~1,17) y asiento bajo por el contrato de altura.
	"supercar": {"name": "Superdeportivo", "width": 1.94, "wheel_radius": 0.34, "wheelbase": 2.62, "track": 1.66, "front_overhang": 1.02, "rear_overhang": 0.88,
		"clearance": 0.13, "bumper_y": 0.36, "hood_front_y": 0.5, "hood_rear_y": 0.82, "belt_y": 0.92, "deck_y": 0.92, "roof_y": 1.4,
		"ws_base_z": 0.72, "roof_front_z": -0.08, "roof_rear_z": -0.62, "rw_base_z": -1.35, "roof_width": 0.7, "boxy": 6.0, "rim": "alloy", "rim_color": "#2a2c30",
		"tire_width": 0.3, "doors": 2, "dirt": 0.0, "grille": "intake", "exhausts": [-0.12, 0.12], "seat": [0.4, 0.08, -0.35],
		"features": ["splitter", "diffuser", "side_intakes"], "headlight": [0.66, 0.4, 0.34, 0.05], "taillight": [0.66, 0.72, 0.3, 0.05]},
	# Hatchback (tipo Golf): trasera corta y luneta casi vertical.
	"hatchback": {"name": "Hatchback", "width": 1.79, "wheel_radius": 0.32, "wheelbase": 2.64, "track": 1.55, "front_overhang": 0.88, "rear_overhang": 0.7,
		"bumper_y": 0.55, "hood_front_y": 0.8, "hood_rear_y": 0.95, "belt_y": 0.98, "deck_y": 0.98, "roof_y": 1.52,
		"ws_base_z": 0.82, "roof_front_z": 0.1, "roof_rear_z": -1.52, "rw_base_z": -1.68, "roof_width": 0.8, "boxy": 5.0, "rim": "alloy",
		"seat": [0.37, 0.2, -0.2], "headlight": [0.64, 0.78, 0.34, 0.08], "taillight": [0.7, 0.9, 0.26, 0.1]},
	# Fastback (sedán de techo largo que cae hasta la cola): Mazda 3, Tesla, BYD.
	"fastback": {"name": "Fastback", "width": 1.8, "wheel_radius": 0.33, "wheelbase": 2.73, "track": 1.57, "front_overhang": 0.95, "rear_overhang": 0.99,
		"bumper_y": 0.53, "hood_front_y": 0.74, "hood_rear_y": 0.92, "belt_y": 0.97, "deck_y": 0.98, "roof_y": 1.52,
		"ws_base_z": 0.95, "roof_front_z": 0.12, "roof_rear_z": -0.75, "rw_base_z": -1.85, "roof_width": 0.74, "boxy": 4.0, "rim": "alloy", "rim_color": "#2c2e33",
		"seat": [0.38, 0.2, -0.25], "headlight": [0.64, 0.7, 0.34, 0.06], "taillight": [0.64, 0.84, 0.3, 0.07]},
	# Crossover / SUV urbano: más compacto y bajo que el SUV de Carabineros.
	"crossover": {"name": "Crossover", "width": 1.865, "wheel_radius": 0.39, "wheelbase": 2.68, "track": 1.6, "front_overhang": 0.9, "rear_overhang": 0.92, "clearance": 0.22,
		"bumper_y": 0.72, "hood_front_y": 1.04, "hood_rear_y": 1.14, "belt_y": 1.18, "deck_y": 1.18, "roof_y": 1.8,
		"ws_base_z": 0.8, "roof_front_z": 0.26, "roof_rear_z": -1.62, "rw_base_z": -1.98, "roof_width": 0.8, "boxy": 5.0, "rim": "alloy", "rim_color": "#3a3d42",
		"tire_width": 0.27, "seat": [0.4, 0.44, -0.1], "features": ["flares"], "headlight": [0.66, 0.96, 0.36, 0.05], "taillight": [0.7, 1.08, 0.26, 0.06]},
	"bus": {"name": "Bus", "kind": "bus", "width": 2.55, "wheel_radius": 0.5, "wheelbase": 6.0, "track": 2.26, "front_overhang": 2.7, "rear_overhang": 3.3, "clearance": 0.3,
		"belt_y": 1.42, "roof_y": 3.05, "bumper_y": 0.75, "rim": "bus", "rim_color": "#b6bac0", "tire_width": 0.34, "seat": [0.72, 0.75, 4.6],
		"dirt": 0.35, "paint": {"body": RED, "roof": WHITE}, "door_z": [4.6, 0.5, -4.2], "roof_pods": [[-1.0, 3.2, 0.22]], "plate": "LZ·RB·86", "plate_y": 0.55, "plate_rear_y": 0.95,
		"headlight": [0.7, 0.92, 0.42, 0.14], "taillight": [0.86, 1.25, 0.14, 0.42]},
}


static func keys() -> Array:
	return ["sedan", "taxi_compact", "taxi_midsize", "taxi_old", "police_suv", "police_sedan", "police_pickup", "police_camaro",
			"bus_rigid", "bus_electric", "bus_articulated", "super_lambo", "super_ferrari", "super_audi", "car_vw_golf", "car_mazda3",
			"car_hyundai_tucson", "car_chevrolet_onix", "ev_tesla_model3", "ev_byd_seal"]


static func spec(key: String, params := {}) -> Dictionary:
	var s := {}
	match key:
		"sedan":
			s = KC.merge(BASE.sedan_compact, {"name": "Sedan", "paint": {"body": "#2f6f8f"}})
		"taxi_compact":
			s = _taxi(BASE.sedan_compact, "TaxiCompacto", "BJ·DY·42")
		"taxi_midsize":
			s = _taxi(BASE.sedan_midsize, "TaxiMediano", "FK·RT·18")
		"taxi_old":
			s = _taxi(BASE.sedan_old, "TaxiAntiguo", "XA·58·21")
			s.paint["stripe"] = TAXI_YELLOW
		"police_suv":
			s = _police(BASE.suv, "CarabinerosSuv", "RP-4820")
		"police_sedan":
			s = _police(KC.merge(BASE.sedan_compact, {"rim": "steel", "rim_color": "#17181b"}), "CarabinerosSedan", "RP-2914")
		"police_pickup":
			s = _police(BASE.pickup, "CarabinerosCamioneta", "AP-5712")
		"police_camaro":
			s = _police(BASE.coupe, "CarabinerosCamaro", "RP-1310")
		"bus_rigid":
			s = _bus(BASE.bus, "BusRed", int(params.get("route", 0)))
		"bus_electric":
			s = _bus(KC.merge(BASE.bus, {"roof_pods": [[2.4, 2.6, 0.34], [-1.2, 3.6, 0.3], [-4.2, 1.6, 0.26]], "plate": "LZ·EV·24"}), "BusRedElectrico",
					int(params.get("route", 3)))
			s.labels.append(["ELÉCTRICO", "left", [0, 1.05, -5.3], 0.16, WHITE])
			s.labels.append(["ELÉCTRICO", "right", [0, 1.05, -5.3], 0.16, WHITE])
		"bus_articulated":
			var art := KC.merge(BASE.bus, {"rear_overhang": 9.4, "sections": [[-12.4, -5.0], [-4.1, 5.7]], "extra_axles": [-9.6], "door_z": [4.6, 0.3, -6.6, -10.6],
					"roof_pods": [[-0.5, 3.2, 0.22], [-8.6, 2.8, 0.22]], "plate": "LZ·RB·15"})
			s = _bus(art, "BusRedArticulado", int(params.get("route", 1)))
		# Superdeportivos (Huracán, F8, R8): medidas reales de planta; ver BASE.supercar.
		"super_lambo":
			s = KC.merge(BASE.supercar, {"name": "LamborghiniHuracan", "plate": "SV·LP·26", "paint": {"body": "#63c728", "roof": "#16171a", "mirror": "#16171a"}})
		"super_ferrari":
			s = KC.merge(BASE.supercar, {"name": "FerrariF8", "plate": "FR·RS·88", "width": 1.98, "wheelbase": 2.65, "track": 1.68, "front_overhang": 1.06, "rear_overhang": 0.9,
					"bumper_y": 0.38, "hood_front_y": 0.52, "hood_rear_y": 0.8, "belt_y": 0.92, "deck_y": 0.94, "ws_base_z": 0.78, "roof_front_z": -0.1, "roof_rear_z": -0.7, "rw_base_z": -1.3,
					"roof_width": 0.72, "boxy": 3.0, "rim_color": "#a9adb3", "exhausts": [-0.09, 0.09], "headlight": [0.68, 0.43, 0.28, 0.06], "taillight": [0.62, 0.76, 0.16, 0.1],
					"paint": {"body": "#c91822", "mirror": "#c91822"}})
		"super_audi":
			s = KC.merge(BASE.supercar, {"name": "AudiR8", "plate": "RT·DZ·08", "width": 1.94, "wheelbase": 2.65, "track": 1.64, "front_overhang": 0.98, "rear_overhang": 0.8,
					"bumper_y": 0.42, "hood_front_y": 0.58, "hood_rear_y": 0.84, "belt_y": 0.94, "deck_y": 0.96, "roof_y": 1.42, "ws_base_z": 0.8, "roof_front_z": -0.1,
					"roof_rear_z": -0.85, "rw_base_z": -1.45, "roof_width": 0.7, "boxy": 4.8, "rim_color": "#8f939a", "exhausts": [-0.72, 0.72],
					"headlight": [0.66, 0.5, 0.34, 0.06], "taillight": [0.66, 0.8, 0.32, 0.04], "paint": {"body": "#eceee8", "blade": "#2a2d33", "mirror": "#2a2d33"}})
		# Autos normales de las calles de Santiago.
		"car_vw_golf":
			s = KC.merge(BASE.hatchback, {"name": "VolkswagenGolf", "plate": "GL·WX·47", "paint": {"body": "#9aa2ab"}})
		"car_mazda3":
			s = KC.merge(BASE.fastback, {"name": "Mazda3", "plate": "PZ·MK·31", "ws_base_z": 1.0, "roof_rear_z": -0.8, "rw_base_z": -1.62, "deck_y": 1.0,
					"paint": {"body": "#a81c28"}})
		"car_hyundai_tucson":
			s = KC.merge(BASE.crossover, {"name": "HyundaiTucson", "plate": "TC·HY·64", "paint": {"body": "#4f555e"}})
		"car_chevrolet_onix":
			s = KC.merge(BASE.sedan_compact, {"name": "ChevroletOnix", "plate": "JB·CX·52", "width": 1.73, "wheelbase": 2.6, "track": 1.49, "front_overhang": 0.87,
					"rear_overhang": 1.0, "belt_y": 1.0, "deck_y": 1.03, "roof_y": 1.57, "ws_base_z": 0.8, "roof_front_z": 0.12, "roof_rear_z": -0.9, "rw_base_z": -1.55,
					"seat": [0.36, 0.25, -0.2], "rim": "alloy", "headlight": [0.64, 0.76, 0.34, 0.08], "taillight": [0.64, 0.86, 0.3, 0.08], "paint": {"body": "#e8eae6"}})
		# Eléctricos: frente cerrado y sin escape ("ev_grille").
		"ev_tesla_model3":
			s = KC.merge(BASE.fastback, {"name": "TeslaModel3", "plate": "KT·SL·33", "width": 1.85, "wheelbase": 2.875, "track": 1.58, "front_overhang": 0.86,
					"rear_overhang": 0.96, "bumper_y": 0.54, "hood_front_y": 0.76, "hood_rear_y": 0.9, "belt_y": 0.96, "roof_y": 1.53, "ws_base_z": 1.0, "roof_front_z": 0.4,
					"roof_rear_z": -1.0, "rw_base_z": -1.95, "roof_width": 0.8, "boxy": 3.0, "rim_color": "#3a3d42", "dirt": 0.05, "seat": [0.38, 0.21, -0.2],
					"headlight": [0.66, 0.7, 0.3, 0.06], "taillight": [0.66, 0.86, 0.3, 0.07], "features": ["ev_grille"],
					"paint": {"body": "#f0f2f0", "roof": "#1a1d22"}})
		"ev_byd_seal":
			s = KC.merge(BASE.fastback, {"name": "BydSeal", "plate": "BY·DS·19", "width": 1.875, "wheelbase": 2.92, "track": 1.6, "front_overhang": 0.92,
					"rear_overhang": 0.96, "bumper_y": 0.5, "hood_front_y": 0.66, "hood_rear_y": 0.88, "belt_y": 0.95, "deck_y": 0.96, "roof_y": 1.47, "ws_base_z": 1.0,
					"roof_front_z": 0.15, "roof_rear_z": -0.62, "rw_base_z": -2.08, "boxy": 4.2, "rim_color": "#3a3d42", "dirt": 0.05, "seat": [0.38, 0.16, -0.25],
					"headlight": [0.68, 0.62, 0.28, 0.05], "taillight": [0.7, 0.86, 0.24, 0.06], "features": ["ev_grille", "rear_lightbar"],
					"paint": {"body": "#4d88a8"}})
			s["labels"] = [["BYD", "back", [0, 0.74, VK.z_rear(VK.spec_of(s)) + 0.03], 0.07, "#e4e8ec"]]
		_:
			s = BASE.sedan_compact.duplicate(true)
	for k in ["body_color", "roof_color"]:
		if params.has(k):
			s["paint"] = s.get("paint", {}).duplicate()
			s.paint["body" if k == "body_color" else "roof"] = params[k]
	return s


static func _taxi(base: Dictionary, n: String, plate: String) -> Dictionary:
	var s := KC.merge(base, {"name": n, "plate": plate, "paint": {"body": TAXI_BLACK, "roof": TAXI_YELLOW}})
	s["features"] = s.get("features", []) + ["taxi_sign"]
	return s


## Patrulla: verde con puertas y techo blancos, baliza, defensa, escudo y rótulos.
static func _police(base: Dictionary, n: String, unit: String) -> Dictionary:
	var d := VK.spec_of(base)
	var z_a: float = float(d.rw_base_z) + (0.55 if float(d.roof_rear_z) - float(d.rw_base_z) > 0.12 else 0.9)
	if "bed" in d.features:
		z_a = float(d.rw_base_z) - 0.1
	var z_b: float = float(d.ws_base_z) - 0.06
	var s := KC.merge(base, {"name": n, "plate": unit, "paint": {"body": GREEN, "roof": WHITE, "zones": [[z_a, z_b, WHITE]], "mirror": GREEN}})
	s["features"] = s.get("features", []) + ["lightbar", "bullbar"]
	var belt: float = d.belt_y
	var mid := (z_a + z_b) * 0.5
	var low: float = (belt + float(d.clearance)) * 0.5 + 0.02
	s["labels"] = [["CARABINEROS DE CHILE", "left", [0, low, mid], 0.085, GREEN], ["CARABINEROS DE CHILE", "right", [0, low, mid], 0.085, GREEN],
			["133", "left", [0, belt - 0.14, VK.z_rear(d) + 0.45], 0.13, WHITE], ["133", "right", [0, belt - 0.14, VK.z_rear(d) + 0.45], 0.13, WHITE],
			[unit, "top", [0, float(d.roof_y) + 0.032, (float(d.roof_rear_z) + float(d.roof_front_z)) * 0.5 - 0.3], 0.2, GREEN]]
	s["shield"] = [mid + 0.2, low + 0.24]
	return s


static func _bus(base: Dictionary, n: String, route: int) -> Dictionary:
	var d := VK.spec_of(base)
	var r: Array = ROUTES[route % ROUTES.size()]
	var sign_text := "%s %s" % [r[0], r[1]]
	var zf := VK.z_front(d)
	var s := KC.merge(base, {"name": n})
	s["route"] = r[0]
	s["labels"] = [[sign_text, "front", [0, float(d.roof_y) - 0.32, zf + 0.034], 0.19, "#ffb43a"], ["Red", "front", [-0.7, 0.86, zf + 0.04], 0.17, WHITE],
			["Red", "left", [0, 0.95, 1.6], 0.3, WHITE], ["Red", "right", [0, 0.95, 2.4], 0.3, WHITE], [r[0], "back", [0.7, float(d.roof_y) - 0.3, VK.z_rear(d) - 0.03], 0.2, "#ffb43a"]]
	return s
