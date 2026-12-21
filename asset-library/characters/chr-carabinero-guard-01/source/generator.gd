extends RefCounted
## Carabinero de guardia (Guardia de Palacio, La Moneda). La forma sale del kit de personajes (scripts/kit/character_kit.gd) a
## partir de la ficha del catálogo (scripts/kit/character_catalog.gd): para
## cambiar ropa, colores, cara o accesorios se edita la ficha, no este archivo.
## `params` pisa cualquier clave de la ficha (p. ej. scale).

const CK := preload("res://scripts/kit/character_kit.gd")
const CC := preload("res://scripts/kit/character_catalog.gd")
const KC := preload("res://scripts/kit/kit_common.gd")

const DEFAULTS := {}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var spec: Dictionary = CC.CARABINERO
	var over := p.duplicate()
	over.erase("variant")
	return CK.build(KC.merge(spec, over))
