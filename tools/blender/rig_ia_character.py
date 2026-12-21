# Riggea un personaje preparado (prepare_ia_character.py) a rig-humanoid-01.
# Uso:
#   blender -b --python tools/blender/rig_ia_character.py -- \
#       --src .../bernardo_ia_mesh.glb --joints .../joints.json --out .../bernardo_ia_rigged.glb [--arms down|locked]
#
# joints.json (coordenadas de Godot: x = izquierda del personaje, y arriba, z frente):
#   {"pose": {hueso: [x, y, z]} articulaciones medidas en el modelo tal como viene,
#    "down": {hueso: [x, y, z]} articulaciones de los brazos en pose neutra (colgando)}
# Pasos: arma un esqueleto con los nombres/jerarquía de rig-humanoid-01 en "pose",
# pesa por distancia; --arms locked deja los brazos fijos al pecho (manos en el
# bolsillo); con --arms down separa antebrazo y mano del torso (solo las
# aristas de contacto), limpia pesos cruzados, baja los brazos a "down", aplica la
# pose como reposo, tapa el hueco del bolsillo y agrega manos low poly que usan un
# texel de piel del atlas (sin material extra). Exporta GLB con esqueleto y pesos.
import bpy, bmesh, sys, os, json, math
import numpy as np
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
A = {argv[i][2:]: argv[i + 1] for i in range(0, len(argv) - 1, 2) if argv[i].startswith("--")}
J = json.load(open(A["joints"]))
ARMS = A.get("arms", "down")
report = {}

# Jerarquía de rig-humanoid-01 (hueso, padre).
BONES = [("Root", ""), ("Hips", "Root"), ("Spine", "Hips"), ("Chest", "Spine"), ("Neck", "Chest"), ("Head", "Neck"),
	("LeftUpperArm", "Chest"), ("LeftLowerArm", "LeftUpperArm"), ("LeftHand", "LeftLowerArm"),
	("RightUpperArm", "Chest"), ("RightLowerArm", "RightUpperArm"), ("RightHand", "RightLowerArm"),
	("LeftUpperLeg", "Hips"), ("LeftLowerLeg", "LeftUpperLeg"), ("LeftFoot", "LeftLowerLeg"),
	("RightUpperLeg", "Hips"), ("RightLowerLeg", "RightUpperLeg"), ("RightFoot", "RightLowerLeg")]
CHILD = {"Hips": "Spine", "Spine": "Chest", "Chest": "Neck", "Neck": "Head",
	"LeftUpperArm": "LeftLowerArm", "LeftLowerArm": "LeftHand", "RightUpperArm": "RightLowerArm",
	"RightLowerArm": "RightHand", "LeftUpperLeg": "LeftLowerLeg", "LeftLowerLeg": "LeftFoot",
	"RightUpperLeg": "RightLowerLeg", "RightLowerLeg": "RightFoot"}


def B(p):  # Godot → Blender
	return Vector((p[0], -p[2], p[1]))


def tail_of(name, pos):
	if name in CHILD:
		return B(pos[CHILD[name]])
	head = B(pos[name])
	if name == "Root":
		return head + Vector((0, 0, 0.1))
	if name == "Head":
		return head + Vector((0, 0, 0.3))
	if name.endswith("Hand"):
		forearm = head - B(pos[name.replace("Hand", "LowerArm")])
		return head + forearm.normalized() * 0.09
	if name.endswith("Foot"):
		return head + Vector((0, -0.14, -0.05))
	return head + Vector((0, 0, 0.1))


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(A["src"]))
obj = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
for o in list(bpy.context.scene.objects):
	if o is not obj:
		bpy.data.objects.remove(o)
obj.parent = None

pos = J["pose"]
arm_data = bpy.data.armatures.new("rig")
arm = bpy.data.objects.new("rig", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for name, parent in BONES:
	eb = arm_data.edit_bones.new(name)
	eb.head = B(pos[name])
	eb.tail = tail_of(name, pos)
	if parent:
		eb.parent = arm_data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
arm_data.bones["Root"].use_deform = False

# Pesos por distancia a cada hueso (segmento cabeza→cola) con restricciones por
# zona y suavizado sobre la malla. Bone heat de Blender falla en mallas de IA
# (caras cruzadas, bordes abiertos), incluso sobre una copia voxelizada.
me = obj.data
V = np.array([v.co[:] for v in me.vertices])  # Blender: x, y (atrás), z (arriba)
segs = {}
for name, _ in BONES[1:]:
	segs[name] = (np.array(B(pos[name])[:]), np.array(tail_of(name, pos)[:]))
cx = float(pos["Hips"][0])
names = [n for n, _ in BONES[1:]]
D = np.zeros((len(V), len(names)))
for j, n in enumerate(names):
	a0, b0 = segs[n]
	ab = b0 - a0
	t = np.clip(((V - a0) @ ab) / max(ab @ ab, 1e-9), 0.0, 1.0)
	D[:, j] = np.linalg.norm(V - (a0 + t[:, None] * ab), axis=1)
z = V[:, 2]
x = V[:, 0] - cx
big = 1e3
neck_z = B(pos["Neck"]).z
hip_z = B(pos["Hips"]).z
for j, n in enumerate(names):
	if n in ("Head", "Neck"):
		D[z < neck_z - 0.05, j] += big
	if n == "Head":
		D[z < B(pos["Head"]).z - 0.03, j] += big
	if "Leg" in n or "Foot" in n:
		D[z > hip_z + 0.02, j] += big
		D[(x < -0.01) if n.startswith("Left") else (x > 0.01), j] += big
	if "Arm" in n or "Hand" in n:
		D[(x < 0.05) if n.startswith("Left") else (x > -0.05), j] += big
		D[z < B(pos[n.replace("UpperArm", "Hand").replace("LowerArm", "Hand")]).z - 0.08, j] += big
		D[D[:, j] > 0.13, j] += big  # solo cerca del recorrido del brazo
	if n in ("Hips", "Spine", "Chest"):
		D[z < B(pos["LeftLowerLeg"]).z, j] += big
W = 1.0 / np.maximum(D, 0.01) ** 4
top = np.argsort(-W, axis=1)[:, 3:]
np.put_along_axis(W, top, 0.0, axis=1)
W /= W.sum(1, keepdims=True)
adj = [[] for _ in range(len(V))]
for e in me.edges:
	adj[e.vertices[0]].append(e.vertices[1])
	adj[e.vertices[1]].append(e.vertices[0])
for _ in range(2):
	W = np.array([(W[i] * 2 + W[adj[i]].sum(0)) / (2 + len(adj[i])) if adj[i] else W[i] for i in range(len(V))])
for j, n in enumerate(names):
	vg = obj.vertex_groups.new(name=n)
	for i in np.where(W[:, j] > 0.02)[0]:
		vg.add([int(i)], float(W[i, j]), "REPLACE")
mod = obj.modifiers.new("Armature", "ARMATURE")
mod.object = arm
obj.parent = arm
groups = {g.index: g.name for g in obj.vertex_groups}
empty = [n for n in groups.values() if not any(g.group == i and g.weight > 0.01
	for v in obj.data.vertices for g in v.groups for i in [obj.vertex_groups[n].index])]
report["grupos_vacios"] = empty


def weights():
	W = np.zeros((len(obj.data.vertices), len(BONES)))
	idx = {name: i for i, (name, _) in enumerate(BONES)}
	for v in obj.data.vertices:
		for g in v.groups:
			W[v.index, idx[groups[g.group]]] = g.weight
	return W, idx


if ARMS == "locked":
	# Brazos fijos en el bolsillo: sus pesos pasan al pecho (se mueven con el
	# torso); los huesos de brazo quedan en el esqueleto pero sin vértices.
	W, idx = weights()
	chest = obj.vertex_groups["Chest"]
	arm_names = [s0 + b0 for s0 in ("Left", "Right") for b0 in ("UpperArm", "LowerArm", "Hand")]
	moved = 0
	for v in obj.data.vertices:
		wa = sum(W[v.index, idx[n]] for n in arm_names)
		if wa > 0:
			chest.add([v.index], float(min(1.0, W[v.index, idx["Chest"]] + wa)), "REPLACE")
			for n in arm_names:
				obj.vertex_groups[n].remove([v.index])
			moved += 1
	report["vertices_brazo_al_pecho"] = moved

if ARMS == "down":
	W, idx = weights()
	me = obj.data
	bm = bmesh.new()
	bm.from_mesh(me)
	bm.verts.ensure_lookup_table()
	bm.faces.ensure_lookup_table()
	torso_cols = [idx[n] for n in ("Hips", "Spine", "Chest")]
	split_edges = []
	for side in ("Left", "Right"):
		arm_cols = [idx[side + "LowerArm"], idx[side + "Hand"]]
		fore = W[:, arm_cols].sum(1)
		torso = W[:, torso_cols].sum(1)
		def face_is(f, a, b):
			return np.mean([a[v.index] for v in f.verts]) > np.mean([b[v.index] for v in f.verts])
		for e in bm.edges:
			if len(e.link_faces) != 2:
				continue
			f0, f1 = e.link_faces
			a0, a1 = face_is(f0, fore, torso), face_is(f1, fore, torso)
			if a0 != a1:
				# Solo se corta antebrazo/mano contra torso (no contra el brazo).
				other = f1 if a0 else f0
				if np.mean([torso[v.index] for v in other.verts]) > 0.4:
					split_edges.append(e)
	split_edges = list(set(split_edges))
	bmesh.ops.split_edges(bm, edges=split_edges)
	bm.to_mesh(me)
	bm.free()
	report["aristas_cortadas"] = len(split_edges)
	# Pesos limpios: lo que es antebrazo/mano no se mueve con el torso y viceversa.
	W, idx = weights()
	for side in ("Left", "Right"):
		arm_cols = [idx[side + "UpperArm"], idx[side + "LowerArm"], idx[side + "Hand"]]
		for v in me.vertices:
			fore = W[v.index, [idx[side + "LowerArm"], idx[side + "Hand"]]].sum()
			torso = W[v.index, torso_cols].sum()
			if fore > torso and fore > 0.2:
				for n in ("Hips", "Spine", "Chest"):
					obj.vertex_groups[n].remove([v.index])
			elif torso > fore and fore > 0:
				for n in (side + "LowerArm", side + "Hand"):
					obj.vertex_groups[n].remove([v.index])
	# Pose neutra: cada hueso del brazo gira para apuntar a su destino colgando.
	down = J["down"]
	bpy.context.view_layer.objects.active = arm
	bpy.ops.object.mode_set(mode="POSE")
	for side in ("Left", "Right"):
		for bone, child in ((side + "UpperArm", side + "LowerArm"), (side + "LowerArm", side + "Hand")):
			pb = arm.pose.bones[bone]
			bpy.context.view_layer.update()
			head = arm.matrix_world @ pb.head
			cur = (arm.matrix_world @ pb.tail) - head
			tgt = B(down[child]) - B(down[bone])
			rot = cur.rotation_difference(tgt).to_matrix().to_4x4()
			m = pb.matrix.copy()
			t = Matrix.Translation(head)
			pb.matrix = t @ rot @ t.inverted() @ m
			bpy.context.view_layer.update()
	bpy.ops.object.mode_set(mode="OBJECT")
	# Aplicar la pose a la malla y como reposo del esqueleto.
	bpy.context.view_layer.objects.active = obj
	mod = next(m for m in obj.modifiers if m.type == "ARMATURE")
	bpy.ops.object.modifier_apply(modifier=mod.name)
	bpy.context.view_layer.objects.active = arm
	bpy.ops.object.mode_set(mode="POSE")
	bpy.ops.pose.armature_apply(selected=False)
	bpy.ops.object.mode_set(mode="OBJECT")
	m2 = obj.modifiers.new("Armature", "ARMATURE")
	m2.object = arm
	# Tapar el hueco que dejó el antebrazo en el bolsillo.
	bpy.context.view_layer.objects.active = obj
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="DESELECT")
	bpy.ops.mesh.select_non_manifold(extend=False, use_wire=False, use_boundary=True, use_multi_face=False,
			use_non_contiguous=False, use_verts=False)
	bpy.ops.mesh.fill_holes(sides=64)
	bpy.ops.object.mode_set(mode="OBJECT")
	# Manos low poly (puño) en las muñecas, con un texel de piel del atlas.
	img = next(n.image for n in obj.active_material.node_tree.nodes if n.type == "TEX_IMAGE")
	w, h = img.size
	px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[..., :3]
	r, g, b = px[..., 0], px[..., 1], px[..., 2]
	skin = (r > 0.55) & (g > 0.38) & (b > 0.28) & (r > g) & (g > b) & (r - b > 0.12) & (r - b < 0.35)
	ys, xs = np.where(skin)
	k = len(ys) // 2
	skin_uv = ((xs[k] + 0.5) / w, (ys[k] + 0.5) / h)
	report["texel_piel"] = [round(float(skin_uv[0]), 4), round(float(skin_uv[1]), 4)]
	hand_objs = []
	for side, sgn in (("Left", 1), ("Right", -1)):
		wrist, elbow = B(down[side + "Hand"]), B(down[side + "LowerArm"])
		d = (wrist - elbow).normalized()
		bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.05, location=wrist + d * 0.045)
		hand = bpy.context.active_object
		hand.scale = (0.75, 0.9, 1.05)
		hand.rotation_mode = "QUATERNION"
		hand.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(-d)
		bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
		for l in hand.data.uv_layers.active.data:
			l.uv = skin_uv
		hand.data.materials.append(obj.active_material)
		vg = hand.vertex_groups.new(name=side + "Hand")
		vg.add([v.index for v in hand.data.vertices], 1.0, "REPLACE")
		hand_objs.append(hand)
	bpy.ops.object.select_all(action="DESELECT")
	for hnd in hand_objs:
		hnd.select_set(True)
	obj.select_set(True)
	bpy.context.view_layer.objects.active = obj
	bpy.ops.object.join()
	bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))

report["triangulos"] = sum(len(p.vertices) - 2 for p in obj.data.polygons)
report["materiales"] = len(obj.data.materials)
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(A["out"]), export_format="GLB", use_selection=True,
		export_apply=False, export_yup=True, export_skins=True, export_animations=False)
# Articulaciones finales (reposo exportado), en coordenadas de Godot.
final = {}
for bone in arm.data.bones:
	h = arm.matrix_world @ bone.head_local
	final[bone.name] = [round(h.x, 4), round(h.z, 4), round(-h.y, 4)]
report["reposo"] = final
print("REPORTE " + json.dumps(report, ensure_ascii=False))
