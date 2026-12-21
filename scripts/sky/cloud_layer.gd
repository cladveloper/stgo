extends Node3D
## Anillo de nubes low poly lejanas: racimos de esferas facetadas fusionados
## en una sola malla (1 draw call, sin sombras). Gira lento para dar vida al cielo.

const LP := preload("res://scripts/lowpoly.gd")

@export var cloud_count := 16
@export var ring_radius := 680.0
@export var drift_speed := 0.0025 # rad/s

var _color: Color


func _init(color := Color(1.0, 0.95, 0.88)) -> void:
	name = "CloudLayer"
	_color = color


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var puff := SphereMesh.new()
	puff.radial_segments = 7
	puff.rings = 4

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in cloud_count:
		var angle := TAU * i / cloud_count + rng.randf_range(-0.2, 0.2)
		var radius := ring_radius + rng.randf_range(-110.0, 140.0)
		var height := rng.randf_range(175.0, 265.0)
		var size := rng.randf_range(46.0, 78.0)
		# El eje X local de cada nube queda tangente al anillo.
		var cloud := Transform3D(Basis(Vector3.UP, -angle - PI * 0.5),
				Vector3(cos(angle) * radius, height, sin(angle) * radius))
		# Base: bultos aplanados en fila (fondo casi plano).
		var base_n := rng.randi_range(3, 5)
		for j in base_n:
			var t := j - (base_n - 1) * 0.5
			var r := size * rng.randf_range(0.8, 1.0) * (1.0 - 0.12 * absf(t))
			_add_puff(st, puff, cloud, Vector3(t * size * 0.55, 0, rng.randf_range(-0.15, 0.15) * size),
					Vector3(r, r * 0.5, r * 0.9))
		# Cuerpo: bultos más grandes y redondos encima, el central más alto.
		var top_n := base_n - 2
		for k in top_n:
			var t := k - (top_n - 1) * 0.5
			var r := size * rng.randf_range(1.0, 1.2) * (1.0 - 0.15 * absf(t))
			var x := (t * 0.6 + rng.randf_range(-0.15, 0.15)) * size
			_add_puff(st, puff, cloud, Vector3(x, r * 0.3 * (1.0 - 0.3 * absf(t)), 0), Vector3(r, r * 0.8, r * 0.9))
		# Corona en las nubes grandes.
		if base_n >= 4:
			var r := size * 0.75
			_add_puff(st, puff, cloud, Vector3(rng.randf_range(-0.2, 0.2) * size, size * 0.62, 0),
					Vector3(r, r * 0.8, r * 0.85))

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = LP.mat(_color, 0.03, 12.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_puff(st: SurfaceTool, puff: Mesh, cloud: Transform3D, offset: Vector3, puff_scale: Vector3) -> void:
	st.append_from(puff, 0, cloud * Transform3D(Basis.from_scale(puff_scale), offset))


func _process(delta: float) -> void:
	rotation.y += drift_speed * delta
