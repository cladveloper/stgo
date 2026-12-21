extends RefCounted
## Perfiles de las ratas: qué arma llevan y cómo pelean. Cada rata del catálogo
## (scripts/kit/character_catalog.gd) declara "weapon" y "ai"; aquí están los
## números. Para una rata nueva basta elegir un arma y un tipo; para un arma o
## un tipo nuevo, una entrada más en estas tablas (ver docs/systems/ENEMIES.md).

## Armas. clip = animación del golpe; hit_time = instante del impacto (s);
## duration = largo del golpe; range = alcance (m); cooldown = pausa entre golpes.
const WEAPONS := {
	"": {"label": "garras", "clip": "claw_swipe", "damage": 12.0, "knockback": 4.5, "range": 1.3, "hit_time": 0.36, "duration": 0.65, "cooldown": 1.5},
	"knife": {"label": "cuchillo", "clip": "stab", "damage": 16.0, "knockback": 2.5, "range": 1.35, "hit_time": 0.2, "duration": 0.42, "cooldown": 1.0},
	"bat": {"label": "bate con clavos", "clip": "swing", "damage": 24.0, "knockback": 8.0, "range": 1.7, "hit_time": 0.43, "duration": 0.78, "cooldown": 2.0},
	"pipe": {"label": "fierro", "clip": "swing", "damage": 20.0, "knockback": 6.5, "range": 1.6, "hit_time": 0.43, "duration": 0.78, "cooldown": 1.8},
	"cane": {"label": "bastón", "clip": "swing", "damage": 10.0, "knockback": 3.5, "range": 1.6, "hit_time": 0.43, "duration": 0.78, "cooldown": 2.2},
	"bottle": {"label": "botella", "clip": "swing", "damage": 15.0, "knockback": 4.0, "range": 1.4, "hit_time": 0.43, "duration": 0.78, "cooldown": 1.6},
	# Piedras: de cerca araña; de lejos las lanza (ver thrower y throw_*).
	"stones": {"label": "piedras", "clip": "claw_swipe", "damage": 10.0, "knockback": 3.5, "range": 1.2, "hit_time": 0.36, "duration": 0.65, "cooldown": 1.6,
		"throw_damage": 9.0, "throw_range": [4.0, 13.0], "throw_cooldown": 2.6},
}

## Tipos. health y speed multiplican la base; dodge = probabilidad de esquivar un
## golpe del jugador; armor = no se interrumpe ni retrocede al recibir golpes.
## special: charge (embestida), pounce (salto), rally (grito que enfurece a las
## demás), keep_away (mantiene distancia y lanza).
const ARCHETYPES := {
	"balanced": {"label": "callejera", "health": 1.0, "speed": 1.0, "dodge": 0.2, "armor": false, "special": ""},
	"runner": {"label": "veloz", "health": 0.7, "speed": 1.9, "dodge": 0.4, "armor": false, "special": "", "cooldown": 0.7, "damage": 0.75},
	"brute": {"label": "bruta", "health": 2.2, "speed": 0.85, "dodge": 0.0, "armor": true, "special": "charge", "damage": 1.15},
	"thrower": {"label": "lanzadora", "health": 0.8, "speed": 1.0, "dodge": 0.15, "armor": false, "special": "keep_away"},
	"leaper": {"label": "saltadora", "health": 0.9, "speed": 1.15, "dodge": 0.25, "armor": false, "special": "pounce"},
	"elder": {"label": "vieja", "health": 1.2, "speed": 0.75, "dodge": 0.0, "armor": false, "special": "rally"},
}


static func weapon(key: String) -> Dictionary:
	return WEAPONS.get(key, WEAPONS[""])


static func archetype(key: String) -> Dictionary:
	return ARCHETYPES.get(key, ARCHETYPES.balanced)
