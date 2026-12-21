extends RefCounted
## Armas de las ratas (chr-rat-zombie-01, `weapon` en su ficha) y la piedra que
## lanzan (scripts/npc/thrown_stone.gd). La forma sale de scripts/kit/character_props.gd;
## este archivo solo elige cuál. Daño y ritmo: scripts/npc/rat_profiles.gd.
## El bastón (`cane`) está en prop-hand-objects-01. `variant` = índice en KINDS.

const Props := preload("res://scripts/kit/character_props.gd")

const KINDS := ["bat", "knife", "pipe", "stones", "bottle", "thrown_stone"]
## Cantidad de variantes (las recorren las pruebas de calidad).
const VARIANT_COUNT := 6
const DEFAULTS := {"variant": 0}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	return Props.standalone(KINDS[int(p.variant) % KINDS.size()], p)
