extends RefCounted
## Datos de ataques y secuencias de combo por contexto de movimiento.
## Tiempos en segundos a velocidad 1 (el estado FLOW los acelera). El daño y los
## tiempos de golpe viven aquí, separados de la animación: el clip solo se ve.
##
## Campos de cada ataque:
##   anim                    clip de anim-humanoid-locomotion-01
##   length                  duración del ataque (gameplay)
##   active                  [inicio, fin] de los cuadros con hitbox activa
##   cancel                  desde aquí se puede encadenar el siguiente golpe o saltar
##   damage                  daño base
##   reach, radius, height   esfera de golpe: distancia al frente, radio, altura
##   knockback               empuje al objetivo (m/s)
##   move_factor             fracción de la velocidad de movimiento durante el ataque
##   lunge                   impulso hacia adelante (m/s) al iniciar los cuadros activos
##   vertical                impulso vertical al iniciar (m/s, 0 = sin cambio)
##   flow                    ganancia base del medidor de flujo al conectar
##   shake, hitstop          sacudida de cámara (0..1) y congelamiento (s) al conectar

const ATTACKS := {
	"punch_right": {"anim": "punch_right", "length": 0.32, "active": [0.08, 0.16], "cancel": 0.18,
		"damage": 10.0, "reach": 1.0, "radius": 0.55, "height": 1.25, "knockback": 2.0,
		"move_factor": 0.35, "lunge": 0.0, "vertical": 0.0, "flow": 6.0, "shake": 0.0, "hitstop": 0.0},
	"punch_left": {"anim": "punch_left", "length": 0.36, "active": [0.1, 0.19], "cancel": 0.2,
		"damage": 14.0, "reach": 1.0, "radius": 0.6, "height": 1.25, "knockback": 3.0,
		"move_factor": 0.35, "lunge": 0.0, "vertical": 0.0, "flow": 8.0, "shake": 0.12, "hitstop": 0.0},
	"kick": {"anim": "kick", "length": 0.5, "active": [0.17, 0.3], "cancel": 0.34,
		"damage": 22.0, "reach": 1.25, "radius": 0.7, "height": 1.0, "knockback": 6.0,
		"move_factor": 0.3, "lunge": 1.5, "vertical": 0.0, "flow": 12.0, "shake": 0.4, "hitstop": 0.07},
	"critical_strike": {"anim": "critical_strike", "length": 0.55, "active": [0.2, 0.36], "cancel": 0.42,
		"damage": 40.0, "reach": 1.1, "radius": 0.95, "height": 1.0, "knockback": 9.0,
		"move_factor": 0.25, "lunge": 2.0, "vertical": 0.0, "flow": 0.0, "shake": 0.6, "hitstop": 0.11},
	"run_punch": {"anim": "run_punch", "length": 0.4, "active": [0.1, 0.22], "cancel": 0.22,
		"damage": 12.0, "reach": 1.25, "radius": 0.6, "height": 1.2, "knockback": 4.5,
		"move_factor": 0.85, "lunge": 3.0, "vertical": 0.0, "flow": 8.0, "shake": 0.15, "hitstop": 0.0},
	"air_punch": {"anim": "air_punch", "length": 0.35, "active": [0.09, 0.2], "cancel": 0.2,
		"damage": 12.0, "reach": 1.0, "radius": 0.65, "height": 0.9, "knockback": 3.0,
		"move_factor": 1.0, "lunge": 0.0, "vertical": 0.0, "flow": 9.0, "shake": 0.1, "hitstop": 0.0},
	"slide_kick": {"anim": "slide_kick", "length": 0.4, "active": [0.1, 0.26], "cancel": 0.26,
		"damage": 16.0, "reach": 1.0, "radius": 0.75, "height": 0.35, "knockback": 5.0,
		"move_factor": 1.0, "lunge": 0.0, "vertical": 0.0, "flow": 11.0, "shake": 0.25, "hitstop": 0.0},
	"rising_uppercut": {"anim": "rising_uppercut", "length": 0.42, "active": [0.12, 0.24], "cancel": 0.26,
		"damage": 18.0, "reach": 0.9, "radius": 0.65, "height": 1.4, "knockback": 5.0,
		"move_factor": 0.4, "lunge": 0.8, "vertical": 0.0, "flow": 12.0, "shake": 0.3, "hitstop": 0.05},
	"air_spin_kick": {"anim": "air_spin_kick", "length": 0.45, "active": [0.1, 0.32], "cancel": 0.32,
		"damage": 20.0, "reach": 0.6, "radius": 1.0, "height": 0.9, "knockback": 6.0,
		"move_factor": 1.0, "lunge": 2.0, "vertical": -2.0, "flow": 12.0, "shake": 0.35, "hitstop": 0.06},
	# --- Golpes fuertes (botón "heavy") y remates ---
	# Gancho abierto: lento, de arco amplio; abre el combo pesado.
	"hook": {"anim": "hook", "length": 0.46, "active": [0.16, 0.27], "cancel": 0.3,
		"damage": 18.0, "reach": 0.95, "radius": 0.8, "height": 1.3, "knockback": 5.0,
		"move_factor": 0.3, "lunge": 0.8, "vertical": 0.0, "flow": 10.0, "shake": 0.25, "hitstop": 0.04},
	# Codazo entrando: corto y rápido, acorta la distancia.
	"elbow": {"anim": "elbow", "length": 0.36, "active": [0.1, 0.19], "cancel": 0.21,
		"damage": 15.0, "reach": 0.8, "radius": 0.6, "height": 1.3, "knockback": 3.0,
		"move_factor": 0.4, "lunge": 2.2, "vertical": 0.0, "flow": 9.0, "shake": 0.2, "hitstop": 0.0},
	# Rodillazo ascendente.
	"knee": {"anim": "knee", "length": 0.44, "active": [0.14, 0.25], "cancel": 0.28,
		"damage": 20.0, "reach": 0.85, "radius": 0.65, "height": 1.0, "knockback": 4.0,
		"move_factor": 0.3, "lunge": 1.6, "vertical": 0.0, "flow": 12.0, "shake": 0.35, "hitstop": 0.06},
	# Revés girando: golpea alrededor; castiga a quien rodea al jugador.
	"backfist": {"anim": "backfist", "length": 0.42, "active": [0.15, 0.27], "cancel": 0.29,
		"damage": 17.0, "reach": 0.5, "radius": 1.05, "height": 1.3, "knockback": 5.0,
		"move_factor": 0.4, "lunge": 0.6, "vertical": 0.0, "flow": 11.0, "shake": 0.25, "hitstop": 0.04},
	# Patada circular alta: remate del combo liviano.
	"roundhouse": {"anim": "roundhouse", "length": 0.6, "active": [0.24, 0.38], "cancel": 0.46,
		"damage": 30.0, "reach": 1.2, "radius": 0.9, "height": 1.3, "knockback": 9.0,
		"move_factor": 0.25, "lunge": 1.2, "vertical": 0.0, "flow": 14.0, "shake": 0.5, "hitstop": 0.09, "ender": true},
	# Martillo a dos manos: remate del combo pesado.
	"hammer": {"anim": "hammer", "length": 0.62, "active": [0.3, 0.42], "cancel": 0.5,
		"damage": 34.0, "reach": 1.0, "radius": 0.9, "height": 0.8, "knockback": 7.0,
		"move_factor": 0.2, "lunge": 1.0, "vertical": 0.0, "flow": 15.0, "shake": 0.7, "hitstop": 0.1, "ender": true},
	# Barrido bajo en círculo desde agachado.
	"sweep": {"anim": "sweep", "length": 0.55, "active": [0.16, 0.38], "cancel": 0.42,
		"damage": 16.0, "reach": 0.2, "radius": 1.35, "height": 0.35, "knockback": 4.5,
		"move_factor": 0.2, "lunge": 0.0, "vertical": 0.0, "flow": 12.0, "shake": 0.3, "hitstop": 0.05},
	# Embestida con el hombro a la carrera.
	"shoulder_charge": {"anim": "shoulder_charge", "length": 0.5, "active": [0.1, 0.34], "cancel": 0.36,
		"damage": 20.0, "reach": 0.9, "radius": 0.75, "height": 1.1, "knockback": 9.0,
		"move_factor": 1.0, "lunge": 4.5, "vertical": 0.0, "flow": 12.0, "shake": 0.45, "hitstop": 0.07},
	# Patada en picada desde el aire.
	"dive_kick": {"anim": "dive_kick", "length": 0.5, "active": [0.1, 0.46], "cancel": 0.46,
		"damage": 22.0, "reach": 0.8, "radius": 0.8, "height": 0.5, "knockback": 6.0,
		"move_factor": 1.0, "lunge": 4.0, "vertical": -7.0, "flow": 13.0, "shake": 0.4, "hitstop": 0.06},
}

## Campo opcional: ender = true cierra el combo (el siguiente golpe parte de 1).
##
## Contextos (se eligen al iniciar el primer golpe del combo):
##   ground: en el suelo caminando o quieto
##   run: en el suelo a velocidad de carrera
##   air: en el aire después de un salto normal (1 golpe por salto)
##   air_double: en el aire después del doble salto (1 golpe)
##   slide: deslizándose (barrida baja; el deslizamiento conserva su impulso)
##   crouch: agachado (contraataque ascendente que pone de pie y sigue el combo)
## Cadenas por contexto y botón: el golpe del paso n es CHAINS[contexto][botón][n - 1].
## "L" = golpe liviano (attack), "H" = golpe fuerte (heavy). Se pueden mezclar
## los botones en cualquier paso: cada combinación da un combo distinto.
const CHAINS := {
	"ground": {"L": ["punch_right", "punch_left", "kick", "roundhouse"], "H": ["hook", "elbow", "knee", "hammer"]},
	"run": {"L": ["run_punch", "punch_left", "kick", "roundhouse"], "H": ["shoulder_charge", "elbow", "knee", "hammer"]},
	"crouch": {"L": ["rising_uppercut", "punch_left", "kick", "roundhouse"], "H": ["sweep", "elbow", "knee", "hammer"]},
	"air": {"L": ["air_punch"], "H": ["dive_kick"]},
	"air_double": {"L": ["air_spin_kick"], "H": ["dive_kick"]},
	"slide": {"L": ["slide_kick"], "H": ["slide_kick"]},
}
## Excepciones según la historia de botones del combo (incluido el actual):
## cambiar de fuerte a liviano saca un revés girando, etc.
const BRANCHES := {
	"HL": "backfist", "LHL": "backfist", "LLHL": "backfist",
	"HHL": "roundhouse", "HLH": "knee", "LHH": "knee", "HLL": "kick",
}
## Secuencias livianas (compatibilidad y documentación).
const SEQUENCES := {
	"ground": ["punch_right", "punch_left", "kick", "roundhouse"],
	"run": ["run_punch", "punch_left", "kick", "roundhouse"],
	"air": ["air_punch"],
	"air_double": ["air_spin_kick"],
	"slide": ["slide_kick"],
	"crouch": ["rising_uppercut", "punch_left", "kick", "roundhouse"],
}
## En la carrera los golpes 2 y 3 conservan más inercia que en el suelo
## (sin acelerar de más: se aplica sobre la velocidad actual, no la aumenta).
const RUN_MOVE_FACTOR := 0.75

const CRITICAL := "critical_strike"


static func get_attack(attack_name: String) -> Dictionary:
	return ATTACKS[attack_name]


## Largo máximo del combo en un contexto.
static func chain_length(context: String) -> int:
	return CHAINS[context]["L"].size()


## Golpe que corresponde al paso `step` del combo iniciado en `context`, dada la
## historia de botones (p. ej. "LLH": dos livianos y ahora uno fuerte).
static func pick(context: String, step: int, history: String) -> String:
	var chains: Dictionary = CHAINS[context]
	if chains["L"].size() > 1 and BRANCHES.has(history):
		return BRANCHES[history]
	var button := history.substr(history.length() - 1)
	var chain: Array = chains.get(button, chains["L"])
	return chain[mini(step, chain.size()) - 1]


static func is_air(context: String) -> bool:
	return context.begins_with("air")
