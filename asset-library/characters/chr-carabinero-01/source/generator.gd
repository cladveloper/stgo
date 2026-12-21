extends RefCounted
## Carabineros de Chile (familia). La forma sale del kit de personajes (scripts/kit/character_kit.gd) a
## partir de la ficha del catálogo (scripts/kit/character_catalog.gd): para
## cambiar ropa, colores, cara o accesorios se edita la ficha, no este archivo.
## `variant` elige la ficha (0–11).

const CK := preload("res://scripts/kit/character_kit.gd")
const CC := preload("res://scripts/kit/character_catalog.gd")
const KC := preload("res://scripts/kit/kit_common.gd")

## Cantidad de variantes (las recorren las pruebas de calidad).
const VARIANT_COUNT := 12
const DEFAULTS := {"variant": 0}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var spec: Dictionary = CC.carabinero(int(p.variant))
	var over := p.duplicate()
	over.erase("variant")
	return CK.build(KC.merge(spec, over))
