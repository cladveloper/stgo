extends SceneTree
## Capturas a altura de persona de los muros límite del área jugable (barrera
## visible del perímetro), para revisar que el borde no se vea como "nada".
## Uso: tools/qa/border_shots.sh   →   screenshots/borde_*.png, "[borde] fin".

## Nombre, cámara, punto mirado. Los muros están en x = −522 / 563 y z = −599 / 582.
const SHOTS := [
	["borde_oeste_agustinas", Vector3(-503.0, 1.7, 98.0), Vector3(-522.0, 1.0, 95.0)],
	["borde_norte_morande", Vector3(-94.0, 1.7, -581.0), Vector3(-96.0, 1.0, -599.0)],
	["borde_este_alameda", Vector3(536.0, 1.7, 263.0), Vector3(563.0, 1.0, 258.0)],
	["borde_sur_lord_cochrane", Vector3(-185.0, 1.7, 563.0), Vector3(-187.0, 1.0, 582.0)],
	["borde_oeste_sin_calle", Vector3(-508.0, 1.7, 150.0), Vector3(-521.0, 0.6, 185.0)],
	["borde_esquina_noroeste_alto", Vector3(-490.0, 14.0, -560.0), Vector3(-522.0, 0.0, -599.0)],
]


func _initialize() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var cam := Camera3D.new()
	cam.far = 3200.0
	main.add_child(cam)
	for s in SHOTS:
		var hidden: Array = []
		for n in root.find_children("*", "CanvasLayer", true, false):
			if n.visible:
				n.visible = false
				hidden.append(n)
		cam.look_at_from_position(s[1], s[2])
		# El jugador y los autos toman la cámara con make_current(): se reafirma.
		for i in 6:
			cam.current = true
			await process_frame
		var ok := root.get_camera_3d() == cam
		var img := root.get_texture().get_image()
		for n in hidden:
			n.visible = true
		if not ok:
			push_error("[borde] captura INVÁLIDA %s: otra cámara quedó activa" % s[0])
			continue
		img.save_png(ProjectSettings.globalize_path("res://screenshots/%s.png" % s[0]))
		print("[borde] saved screenshots/%s.png" % s[0])
	print("[borde] fin")
	quit(0)
