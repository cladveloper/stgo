extends RefCounted
## Bandera chilena con mástil: cuartel azul con estrella blanca, franjas blanca y
## roja, con shader de viento. La forma sale de scripts/world/chilean_flag.gd
## (build_flagpole), que usan civic_district_builder.gd y plaza_de_armas_builder.gd.
## `giant` = Bandera Bicentenario (mástil grueso, ondeo lento).

const ChileanFlag := preload("res://scripts/world/chilean_flag.gd")

const DEFAULTS := {"pole_height": 6.5, "flag_w": 2.4, "flag_h": 1.6, "giant": false, "phase": 0.0}


static func build(params := {}) -> Node3D:
	var p := DEFAULTS.merged(params, true)
	var root := ChileanFlag.build_flagpole(float(p.pole_height), float(p.flag_w), float(p.flag_h), bool(p.giant), float(p.phase))
	root.name = "ChileanFlagpole"
	return root
