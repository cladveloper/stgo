extends RefCounted
## StreetSignSystem: señalética auténtica de Santiago Centro y mobiliario urbano:
## - Letreros de calle negros/grafito (#181b20) con marco blanco, nombre en
##   mayúsculas, numeración de cuadra y flecha direccional blanca alineados al
##   vector REAL y sentido legal (oneway) de cada calle.
## - Paraderos RED Metropolitana (#d62828), luminarias y basureros validados
##   contra SpatialOccupancy para cero superposiciones y cero invasiones.

const LP := preload("res://scripts/lowpoly.gd")
const Bench := preload("res://asset-library/street-furniture/fur-bench-01/source/generator.gd")
## Geometría de letreros, paraderos, luminarias y basureros: scripts/kit/furniture_kit.gd
## (fur-street-sign-01, fur-bus-stop-red-01, fur-street-lamp-01, fur-rubbish-bin-01).
const KF := preload("res://scripts/kit/furniture_kit.gd")

const COL_SIGN_BLACK := Color("181b20")
const COL_SIGN_BORDER := Color("eceee8")
const COL_RED_TOTEM := Color("d62828")
const COL_POLE_DARK := Color("22252b")
const COL_BIN_GREEN := Color("2d6a4f")

var placed_signs_meta: Array = []


func build(parent: Node3D, importer: RefCounted, road_system: RefCounted, intersections: Array, occupancy: RefCounted) -> void:
	placed_signs_meta.clear()
	var root := Node3D.new()
	root.name = "SantiagoUrbanDetails"
	parent.add_child(root)

	_build_street_name_signs(root, road_system, intersections, importer, occupancy)
	_build_bus_stops(root, importer.bus_stops, importer, road_system, occupancy)
	_build_streetlights_and_furniture(root, importer.blocks, importer, road_system, occupancy)


func _build_street_name_signs(root: Node3D, road_system: RefCounted, intersections: Array, importer: RefCounted, occupancy: RefCounted) -> void:
	var signs_node := Node3D.new()
	signs_node.name = "StreetNameSigns"
	root.add_child(signs_node)

	for ix in intersections:
		var pos: Vector3 = ix.position
		if not importer.is_inside_sector(pos, 15.0):
			continue
		var p2 := Vector2(pos.x, pos.z)
		var seg_ids: Array = ix.segment_ids
		# Recolectar calles únicas con su vector real de orientación y sentido de tránsito.
		var streets: Array = []
		var seen: Dictionary = {}
		for sid in seg_ids:
			var seg: Dictionary = road_system.segments[sid]
			var raw_name: String = seg.name
			if raw_name.is_empty():
				continue
			var clean := _short_street_name(raw_name)
			if seen.has(clean):
				continue
			var flow := _street_flow_at(seg, p2)
			if flow.length_squared() < 0.01:
				continue
			seen[clean] = true
			streets.append({
				"name": clean,
				"flow": flow,
				"oneway": int(seg.oneway),
				"num_range": _block_numbers(p2, flow),
			})

		if streets.size() < 2:
			continue
		# Filtrar a 2 calles casi ortogonales para el poste de esquina.
		var chosen: Array = [streets[0]]
		for k in range(1, streets.size()):
			var f0: Vector2 = streets[0].flow
			var fk: Vector2 = streets[k].flow
			if absf(f0.dot(fk)) < 0.75:
				chosen.append(streets[k])
				break

		# Ubicar el poste estrictamente en la vereda de la esquina usando SpatialOccupancy.
		var corner_cand := p2 + Vector2(-ix.width * 0.5 - 1.6, -ix.width * 0.5 - 1.6)
		var reserved: Variant = occupancy.try_reserve_circle("StreetSign", corner_cand, 1.4, road_system, 1.0, true, 5.0)
		if reserved == null:
			continue
		var c2: Vector2 = reserved
		var holder := Node3D.new()
		holder.position = Vector3(c2.x, 0.14, c2.y)
		signs_node.add_child(holder)
		var plates := []
		for idx in chosen.size():
			var st_info: Dictionary = chosen[idx]
			var flow: Vector2 = st_info.flow
			# En Godot Y-up: rot_y = atan2(-flow.y, flow.x) alinea el eje +X local
			# exactamente con el vector 2D (flow.x, flow.y) de la calle y su sentido real.
			var ry := atan2(-flow.y, flow.x)
			plates.append({"text": "%s\n%s" % [st_info.name, st_info.num_range], "oneway": st_info.oneway != 0, "rot_y": ry,
					"y": 2.88 if idx == 0 else 2.38})
			placed_signs_meta.append({
				"name": st_info.name,
				"pos": c2,
				"flow": flow,
				"rot_y": ry,
			})
		KF.street_sign(holder, plates)


func _street_flow_at(seg: Dictionary, p2: Vector2) -> Vector2:
	var pts: PackedVector2Array = seg.points
	if pts.size() < 2:
		return Vector2.ZERO
	var best_i := 0
	var best_d := 1e9
	for i in pts.size() - 1:
		var cp := Geometry2D.get_closest_point_to_segment(p2, pts[i], pts[i + 1])
		var d := p2.distance_to(cp)
		if d < best_d:
			best_d = d
			best_i = i
	var dir := (pts[best_i + 1] - pts[best_i]).normalized()
	if int(seg.oneway) == -1:
		dir = -dir
	return dir


func _short_street_name(raw: String) -> String:
	var low := raw.to_lower()
	if "bernardo o'higgins" in low or "bernardo o’higgins" in low:
		return "ALAMEDA B. O'HIGGINS"
	if "manuel rodríguez" in low:
		return "AV. MANUEL RODRIGUEZ"
	if "presidente bulnes" in low:
		return "PASEO BULNES"
	if "compañía" in low:
		return "COMPANIA"
	return raw.to_upper().left(20)


func _block_numbers(p2: Vector2, flow: Vector2) -> String:
	var base := int(absf(p2.x * flow.x + p2.y * flow.y) * 2.5)
	var hundred := (int(base / 100) * 100) + 100
	return "%d        %d" % [hundred, hundred + 99]


func _build_bus_stops(root: Node3D, stops: Array, importer: RefCounted, road_system: RefCounted, occupancy: RefCounted) -> void:
	var stops_node := Node3D.new()
	stops_node.name = "RedBusStops"
	root.add_child(stops_node)

	var count := 0
	for bs in stops:
		var raw_p := Vector2(float(bs.get("x", 0.0)), float(bs.get("z", 0.0)))
		if not importer.is_inside_sector(Vector3(raw_p.x, 0.0, raw_p.y), 25.0):
			continue
		# Sobre la franja de vereda, junto a la solera más cercana, mirando a la calle.
		var curb := _nearest_curb(raw_p, importer.blocks, road_system)
		if curb.is_empty():
			continue
		var want_roof := count % 2 == 0 and float(curb.width) >= 2.4
		var spot: Dictionary = {}
		for roof in ([true, false] if want_roof else [false]):
			spot = _fit_stop(curb, roof, road_system, occupancy)
			if not spot.is_empty():
				break
		if spot.is_empty():
			continue
		var node := Node3D.new()
		node.name = "Paradero_%d" % count
		node.position = Vector3(spot.pos.x, 0.14, spot.pos.y)
		node.rotation.y = spot.rot
		stops_node.add_child(node)
		KF.spawn(node, KF.bus_stop_parts(spot.roof))
		KF.bus_stop_labels(node, "506 · 516")
		count += 1


## Solera más cercana a `p` entre las veredas de las manzanas: punto en el borde
## de la vereda con calzada al lado (no el borde hacia una plaza o paseo),
## tangente, normal hacia la manzana y ancho de la vereda (hasta el lote).
func _nearest_curb(p: Vector2, blocks: Array, road_system: RefCounted) -> Dictionary:
	var best := {}
	var best_d := 30.0
	for blk in blocks:
		var walk: Array = blk.get("sidewalk_polygon", [])
		if walk.size() < 3:
			continue
		var poly := PackedVector2Array()
		for q in walk:
			poly.append(Vector2(float(q[0]), float(q[1])))
		for k in poly.size():
			var a := poly[k]
			var b := poly[(k + 1) % poly.size()]
			if a.distance_to(b) < 3.5:
				continue
			var cp := Geometry2D.get_closest_point_to_segment(p, a, b)
			# Lejos de las esquinas: el paradero necesita un tramo recto.
			if cp.distance_to(a) < 1.8 or cp.distance_to(b) < 1.8:
				cp = a.lerp(b, clampf(a.distance_to(cp) / a.distance_to(b), 1.8 / a.distance_to(b), 1.0 - 1.8 / a.distance_to(b)))
			var d := p.distance_to(cp)
			if d < best_d and road_system.signed_distance_to_road(cp) < 1.0:
				var t := (b - a).normalized()
				var n := Vector2(-t.y, t.x)
				var center := Vector2(float(blk.center[0]), float(blk.center[1]))
				if n.dot(center - cp) < 0.0:
					n = -n
				best_d = d
				best = {"pos": cp, "t": t, "n": n, "width": _width_to_lot(cp, n, blk)}
	return best


func _width_to_lot(cp: Vector2, n: Vector2, blk: Dictionary) -> float:
	var lot: Array = blk.get("lot_polygon", [])
	var w := INF
	for k in lot.size():
		var a := Vector2(float(lot[k][0]), float(lot[k][1]))
		var b := Vector2(float(lot[(k + 1) % lot.size()][0]), float(lot[(k + 1) % lot.size()][1]))
		var hit: Variant = Geometry2D.segment_intersects_segment(cp, cp + n * 12.0, a, b)
		if hit != null:
			w = minf(w, cp.distance_to(hit))
	return w if w < INF else 3.0 # sin lote al frente: vereda ancha (plaza, paseo)


## Ubica el paradero sobre la vereda (con o sin refugio), corriéndolo a lo largo
## de la solera si choca. Devuelve {pos, rot, roof} o {} si no cabe.
func _fit_stop(curb: Dictionary, roof: bool, road_system: RefCounted, occupancy: RefCounted) -> Dictionary:
	var t: Vector2 = curb.t
	var n: Vector2 = curb.n
	var rot := atan2(-n.x, -n.y) # +Z local hacia la calle (-n)
	# Refugio: centro a 1,3 m de la solera (frente a 0,5 m). Solo tótem: el tótem
	# (x = 1,85 y z = 0,45 locales) a 0,6 m de la solera.
	var depth := 1.3 if roof else 0.6
	var size := Vector2(3.4, 1.7) if roof else Vector2(0.6, 0.3)
	for shift in [0.0, 1.5, -1.5, 3.0, -3.0]:
		var c: Vector2 = curb.pos + t * shift + n * depth
		var box_c := c
		if not roof:
			c -= Vector2(1.85, 0.45).rotated(-rot) # el nodo se corre para que el tótem quede en el punto
		var ok: bool = not road_system.is_on_road(box_c, size.y * 0.5 + 0.25)
		for sx in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				var corner: Vector2 = box_c + t * size.x * sx + n * size.y * sz
				if road_system.is_on_road(corner, 0.25) or not occupancy.is_free(corner, 0.15, null, 0.0, true):
					ok = false
		if ok and occupancy.is_free(box_c, 0.6, null, 0.0, true):
			occupancy.register_box("BusStop", box_c, size, rad_to_deg(rot))
			return {"pos": c, "rot": rot, "roof": roof}
	return {}


func _build_streetlights_and_furniture(root: Node3D, blocks: Array, importer: RefCounted, road_system: RefCounted, occupancy: RefCounted) -> void:
	var furn_node := Node3D.new()
	furn_node.name = "StreetFurniture"
	root.add_child(furn_node)

	# Luminarias y basureros van en un lote: una malla por material.
	var batch := {}

	for b_idx in blocks.size():
		var blk: Dictionary = blocks[b_idx]
		var walk: Array = blk.get("sidewalk_polygon", [])
		var center_arr: Array = blk.get("center", [0.0, 0.0])
		if walk.size() < 3:
			continue
		var c := Vector2(float(center_arr[0]), float(center_arr[1]))
		for c_idx in mini(walk.size(), 2):
			var wp := Vector2(float(walk[c_idx][0]), float(walk[c_idx][1]))
			var in_dir := (c - wp).normalized()
			var cand := wp + in_dir * 0.9
			if not importer.is_inside_sector(Vector3(cand.x, 0.0, cand.y), 10.0):
				continue
			var res: Variant = occupancy.try_reserve_circle("Streetlight", cand, 1.5, road_system, 1.0, true, 3.5)
			if res == null:
				continue
			var l2: Vector2 = res
			var lamp_pos := Vector3(l2.x, 0.14, l2.y)
			# El brazo apunta a la calle (-in_dir).
			KF.append(batch, KF.street_lamp_parts(), Transform3D(Basis(Vector3.UP, atan2(-in_dir.x, -in_dir.y)), lamp_pos))

			if (b_idx + c_idx) % 2 == 0:
				var bin_cand := l2 + Vector2(-in_dir.y, in_dir.x) * 2.2
				var b_res: Variant = occupancy.try_reserve_circle("RubbishBin", bin_cand, 0.9, road_system, 0.9, true, 2.5)
				if b_res != null:
					var b2: Vector2 = b_res
					KF.append(batch, KF.rubbish_bin_parts(), Transform3D(Basis.IDENTITY, Vector3(b2.x, 0.14, b2.y)))

	for p in [Vector2(228.0, -40.0), Vector2(236.0, 50.0), Vector2(246.0, -140.0)]:
		var res: Variant = occupancy.try_reserve_circle("Bench", p, 1.6, road_system, 1.2, true, 3.0)
		if res != null:
			var b2: Vector2 = res
			var bench := Bench.build()
			LP.bake(bench)
			bench.position = Vector3(b2.x, 0.14, b2.y)
			furn_node.add_child(bench)

	KF.commit(batch, furn_node, {"lamp_pole": "Streetlights", "bin": "RubbishBins"})


func _add_sign_label(parent: Node3D, txt: String, pos: Vector3, rot_y_deg := 0.0, font_sz := 24) -> void:
	KF.label(parent, txt, pos, rot_y_deg, font_sz)
