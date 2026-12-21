extends RefCounted
## Objetos de mano de los personajes (ranas, carabineros, protagonistas). La forma
## sale de scripts/kit/character_props.gd (la misma que se ve en la mano, en su
## pose de agarre); este archivo solo elige cuál. `variant` = índice en KINDS.

const Props := preload("res://scripts/kit/character_props.gd")

const KINDS := ["briefcase", "handbag", "lunchbox", "coffee", "folder", "notebook", "clipboard", "papers", "cane", "radio", "baton", "rifle"]
## Cantidad de variantes (las recorren las pruebas de calidad).
const VARIANT_COUNT := 12
const DEFAULTS := {"variant": 0}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	return Props.standalone(KINDS[int(p.variant) % KINDS.size()], p)
