extends SceneTree
## Auditoría de z-fighting de un generador del kit de edificios (cajas "bk_boxes").
## Uso: tools/qa/kit_zfight.sh res://asset-library/buildings/<id>/source/generator.gd

const Validator := preload("res://tools/godot/validate_world_precision.gd")


func _initialize() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gen="):
			path = a.substr(6)
	var gen: Script = load(path)
	var node: Node3D = gen.build()
	root.add_child(node)
	var boxes := []
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("bk_boxes"):
			for bb in mi.get_meta("bk_boxes"):
				boxes.append({"xf": mi.global_transform * (bb[0] as Transform3D), "size": bb[1], "name": str(mi.name), "root": "x", "no_back": bb.size() > 3 and bool(bb[3])})
	var v := Validator.new()
	var hits := 0
	for i in boxes.size():
		boxes[i]["basis"] = (boxes[i].xf as Transform3D).basis.orthonormalized()
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			var r: Dictionary = v._coplanar(boxes[i], boxes[j])
			if not r.is_empty():
				hits += 1
				if hits <= 25:
					print("[kitzf] ", r.eje, " area=", r.area, " A=", boxes[i].size, " @", (boxes[i].xf as Transform3D).origin.snapped(Vector3.ONE * 0.01), " B=", boxes[j].size, " @", (boxes[j].xf as Transform3D).origin.snapped(Vector3.ONE * 0.01))
	print("[kitzf] total=", hits, " cajas=", boxes.size())
	quit()
