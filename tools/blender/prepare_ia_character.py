# Prepara un personaje generado por IA (GLB de Hunyuan3D) para el juego.
# Uso (Blender 4.x/5.x, sin interfaz):
#   blender -b --python tools/blender/prepare_ia_character.py -- \
#       --src referencias/bernardo_ia.glb --ref referencias/bernardo_recorte.png \
#       --out asset-library/characters/chr-bernardo-ia-01/source/bernardo_ia_mesh.glb \
#       --height 2.0 --tris 12000 --tex 1024 [--preview carpeta]
#
# Pasos: quita la losa del suelo y fragmentos sueltos; escala a --height con los
# pies en z = 0 y el cuerpo centrado; reduce a ~--tris triángulos; hornea una
# textura nueva de --tex px que (a) proyecta la cara y el pelo del boceto
# alineados por la capucha, (b) lleva el rojo del polerón al tono del boceto,
# (c) deja zapatillas gris carbón y pantalón negro, en un atlas nuevo con más
# resolución para la cabeza; material mate (metal 0, rugosidad 0,85). Exporta un GLB estático (sin
# esqueleto; el rig lo arma Godot).
import bpy, bmesh, sys, os, json, math
import numpy as np
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
A = {argv[i][2:]: argv[i + 1] for i in range(0, len(argv) - 1, 2) if argv[i].startswith("--")}
SRC, REF, OUT = A["src"], A["ref"], A["out"]
HEIGHT, TRIS, TEX = float(A.get("height", 2.0)), int(A.get("tris", 12000)), int(A.get("tex", 1024))
PREVIEW = A.get("preview")
report = {}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(SRC))
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
obj = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = obj.data
report["tris_original"] = sum(len(p.vertices) - 2 for p in me.polygons)

# --- 1. Losa y fragmentos ----------------------------------------------------
bm = bmesh.new()
bm.from_mesh(me)
zmin = min(v.co.z for v in bm.verts)
slab = [v for v in bm.verts if v.co.z < zmin + 0.04]
bmesh.ops.delete(bm, geom=slab, context="VERTS")
# El importador separa vértices en las costuras de UV: se fusionan antes de
# buscar fragmentos sueltos (si no, cada isla de UV parece una pieza aparte).
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
# Componentes conexas: se borran solo las piezas realmente sueltas (≤ 30 vértices).
bm.verts.ensure_lookup_table()
seen, comps = set(), []
for v in bm.verts:
    if v.index in seen:
        continue
    stack, comp = [v], []
    seen.add(v.index)
    while stack:
        cur = stack.pop()
        comp.append(cur)
        for e in cur.link_edges:
            o2 = e.other_vert(cur)
            if o2.index not in seen:
                seen.add(o2.index)
                stack.append(o2)
    comps.append(comp)
small = [v for c in comps if len(c) <= 30 for v in c]
bmesh.ops.delete(bm, geom=small, context="VERTS")
report["componentes"] = len(comps)
report["vertices_sueltos_borrados"] = len(small)
bm.to_mesh(me)
bm.free()

# --- 2. Escala, pies en z = 0, centrado ---------------------------------------
co = np.array([v.co[:] for v in me.vertices])
lo, hi = co.min(0), co.max(0)
k = HEIGHT / (hi[2] - lo[2])
cx, cy = (lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2
for v in me.vertices:
    v.co = Vector(((v.co.x - cx) * k, (v.co.y - cy) * k, (v.co.z - lo[2]) * k))
me.update()
co = np.array([v.co[:] for v in me.vertices])
report["dimensiones_m"] = [round(float(x), 3) for x in (co.max(0) - co.min(0))]

# --- 2b. Reducción (antes del atlas y del horneado: si se reduce después, cada
# triángulo nuevo estira la textura horneada y los rasgos quedan escalonados) ---
tris_now = sum(len(p.vertices) - 2 for p in me.polygons)
dec = obj.modifiers.new("Decimate", "DECIMATE")
dec.ratio = min(1.0, TRIS / tris_now)
dec.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier=dec.name)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.quads_convert_to_tris()
bpy.ops.object.mode_set(mode="OBJECT")
report["tris_final"] = len(me.polygons)
# El GLB de Hunyuan no trae normales y queda facetado: en una cara densa cada
# triángulo recibe luz distinta. Sombreado suave por ángulo (aristas > 40° siguen marcadas).
for o in bpy.context.scene.objects:
    o.select_set(o == obj)
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))

# --- 3. Atlas de UV nuevo (antes de crear atributos: Blender 5.2 se cae si se
# entra a modo edición con un atributo de color de punto) ----------------------
MAIN_UV = me.uv_layers.active.name
# Atlas nuevo: Smart UV Project y las islas de cabeza/capucha al doble de escala
# antes de empaquetar (la cara recibe ~4× más píxeles que en el atlas original).
atlas = me.uv_layers.new(name="atlas")
me.uv_layers.active = me.uv_layers["atlas"]
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
bpy.ops.object.mode_set(mode="OBJECT")
head_cut = float(co[:, 2].max()) - HEIGHT * 0.3
atlas = me.uv_layers["atlas"]
for poly in me.polygons:
    if poly.center.z > head_cut:
        for li in poly.loop_indices:
            atlas.data[li].uv = atlas.data[li].uv * 2.0
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.pack_islands(rotate=True, margin=0.004)
bpy.ops.object.mode_set(mode="OBJECT")
me.uv_layers["atlas"].active_render = True
me.uv_layers.active = me.uv_layers[MAIN_UV]

# --- 4. Muestreo de colores por vértice (textura original) -------------------
mat = obj.active_material
nodes = mat.node_tree.nodes
orig_img = next(n.image for n in nodes if n.type == "TEX_IMAGE" and n.image and n.image.size[0] > 0
        and any(l.to_socket.name == "Base Color" for l in n.outputs[0].links))
W, H = orig_img.size
px = np.array(orig_img.pixels[:], dtype=np.float32).reshape(H, W, 4)
uv = me.uv_layers[MAIN_UV].data
vcol = np.zeros((len(me.vertices), 3))
cnt = np.zeros(len(me.vertices))
for poly in me.polygons:
    for li in poly.loop_indices:
        u, v = uv[li].uv
        x = min(max(int(u * W), 0), W - 1)
        y = min(max(int(v * H), 0), H - 1)
        vi = me.loops[li].vertex_index
        vcol[vi] += px[y, x, :3]
        cnt[vi] += 1
vcol /= np.maximum(cnt, 1)[:, None]
co = np.array([v.co[:] for v in me.vertices])
nrm = np.array([v.normal[:] for v in me.vertices])


def is_red(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    return (r > 0.25) & (r > g * 1.8) & (r > b * 1.6)


# --- 5. Alineación boceto ↔ modelo por la capucha (vista frontal, desde -Y) --
ref_img = bpy.data.images.load(os.path.abspath(REF))
RW, RH = ref_img.size
ref = np.array(ref_img.pixels[:], dtype=np.float32).reshape(RH, RW, 4)[::-1, :, :3]  # filas de arriba a abajo
ref_red = is_red(ref)
rows = np.where(ref_red.sum(1) > 3)[0]
r_top = rows.min()
r_band = ref_red[r_top: r_top + int(RH * 0.2)]
r_cols = np.where(r_band.sum(0) > 2)[0]
r_cx, r_w = (r_cols.min() + r_cols.max()) / 2, r_cols.max() - r_cols.min()
red_v = is_red(vcol)
z_top = co[:, 2].max()
head = co[:, 2] > z_top - HEIGHT * 0.2
m_hood = co[red_v & head]
m_cx, m_w = (m_hood[:, 0].min() + m_hood[:, 0].max()) / 2, m_hood[:, 0].max() - m_hood[:, 0].min()
s = m_w / r_w  # metros por píxel del boceto
report["alineacion"] = {"capucha_boceto_px": int(r_w), "capucha_modelo_m": round(float(m_w), 3), "m_por_px": round(float(s), 5)}
proj_x = r_cx + (co[:, 0] - m_cx) / s
proj_y = r_top + (z_top - co[:, 2]) / s
# Máscara de cara y pelo: cabeza, no roja, mirando al frente (-Y); se suaviza.
mask = (co[:, 2] > z_top - HEIGHT * 0.26) & (~red_v) & (nrm[:, 1] < -0.1)
pi = np.clip(proj_y.astype(int), 0, RH - 1)
pj = np.clip(proj_x.astype(int), 0, RW - 1)
mask &= ~ref_red[pi, pj]
m = mask.astype(np.float32)
adj = [[] for _ in range(len(me.vertices))]
for e in me.edges:
    a0, b0 = e.vertices
    adj[a0].append(b0)
    adj[b0].append(a0)
for _ in range(3):
    m = np.array([(m[i] + sum(m[j] for j in adj[i])) / (1 + len(adj[i])) for i in range(len(m))])
m = np.clip((m - 0.25) / 0.5, 0.0, 1.0)
report["vertices_cara"] = int((m > 0.5).sum())
proj_uv = me.uv_layers.new(name="proj")
for li, loop in enumerate(me.loops):
    vi = loop.vertex_index
    proj_uv.data[li].uv = (proj_x[vi] / RW, 1.0 - proj_y[vi] / RH)
fm = me.color_attributes.new("facemask", "FLOAT_COLOR", "POINT")
for i, val in enumerate(m):
    fm.data[i].color = (val, val, val, 1.0)
me.uv_layers.active = me.uv_layers["atlas"]


# --- 6. Color objetivo: polerón del boceto vs. polerón del modelo -------------
def hsv(c):
    mx, mn = c.max(-1), c.min(-1)
    return mx, np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)

ref_body = ref[int(RH * 0.3): int(RH * 0.55)]
rb = ref_body[is_red(ref_body)]
# .pixels de una imagen de 8 bits está en sRGB; el shader trabaja en lineal (≈ ^2,2).
# El boceto ya trae la luz pintada: el albedo se baja para que, iluminado, se vea igual.
target = (np.median(rb, 0) ** 2.2) * 0.5
target = target * 0.8 + float(target @ np.array([0.2126, 0.7152, 0.0722])) * 0.2  # algo menos saturado
model_lin = np.median(vcol[red_v], 0) ** 2.2
model_lum = float(model_lin @ np.array([0.2126, 0.7152, 0.0722]))
report["rojo_boceto"] = [round(float(x), 3) for x in np.median(rb, 0)]
report["rojo_modelo"] = [round(float(x), 3) for x in np.median(vcol[red_v], 0)]
hem_z = float(np.percentile(co[red_v][:, 2], 1))
report["poleron"] = {"carmesi_lineal": [round(float(x), 4) for x in target], "lum_modelo": round(model_lum, 4),
        "ruedo_z": round(hem_z, 3)}

# --- 7. Horneado de la textura nueva ------------------------------------------
new_img = bpy.data.images.new("albedo", TEX, TEX)
nt = mat.node_tree
for n in list(nt.nodes):
    if n.type == "TEX_IMAGE" and n.image is orig_img:
        tex = n
    elif n.type != "OUTPUT_MATERIAL":
        nt.nodes.remove(n)
out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
L = nt.links
N = nt.nodes.new
uvn = N("ShaderNodeUVMap"); uvn.uv_map = MAIN_UV
L.new(uvn.outputs["UV"], tex.inputs["Vector"])
c0 = tex.outputs["Color"]
# Máscara de rojo: hue cerca de 0, saturación y valor suficientes.
sep = N("ShaderNodeSeparateColor"); sep.mode = "HSV"; L.new(c0, sep.inputs["Color"])
def math(op, a, b=None, clamp=False):
    n = N("ShaderNodeMath"); n.operation = op; n.use_clamp = clamp
    if isinstance(a, float): n.inputs[0].default_value = a
    else: L.new(a, n.inputs[0])
    if b is not None:
        if isinstance(b, float): n.inputs[1].default_value = b
        else: L.new(b, n.inputs[1])
    return n.outputs[0]
hue_lo = math("LESS_THAN", sep.outputs[0], 0.06)
hue_hi = math("GREATER_THAN", sep.outputs[0], 0.94)
hue_ok = math("MAXIMUM", hue_lo, hue_hi)
sat_ok = math("GREATER_THAN", sep.outputs[1], 0.5)
val_ok = math("GREATER_THAN", sep.outputs[2], 0.12)
geo = N("ShaderNodeNewGeometry")
sepz = N("ShaderNodeSeparateXYZ"); L.new(geo.outputs["Position"], sepz.inputs[0])
above = math("GREATER_THAN", sepz.outputs[2], hem_z - 0.02)
red_m = math("MULTIPLY", math("MULTIPLY", hue_ok, sat_ok), math("MULTIPLY", val_ok, above))
# Carmesí del boceto × luminancia relativa del texel (conserva sombreado y pliegues).
lum0 = N("ShaderNodeRGBToBW"); L.new(c0, lum0.inputs[0])
ratio = math("DIVIDE", lum0.outputs[0], model_lum)
scl = N("ShaderNodeVectorMath"); scl.operation = "SCALE"
scl.inputs[0].default_value = (float(target[0]), float(target[1]), float(target[2]))
L.new(ratio, scl.inputs["Scale"])
mix_red = N("ShaderNodeMix"); mix_red.data_type = "RGBA"
L.new(red_m, mix_red.inputs[0]); L.new(c0, mix_red.inputs[6]); L.new(scl.outputs[0], mix_red.inputs[7])
# Pantalón y zapatillas (bajo el ruedo): gris carbón / negro desaturado.
below = math("LESS_THAN", sepz.outputs[2], hem_z)
not_red = math("SUBTRACT", 1.0, red_m)
legs_m = math("MULTIPLY", below, not_red)
bw = N("ShaderNodeRGBToBW"); L.new(mix_red.outputs[2], bw.inputs[0])
shoe_m = math("LESS_THAN", sepz.outputs[2], 0.2 * HEIGHT / 2.0)
dark = math("MULTIPLY", bw.outputs[0], 0.62)
shoes_dark = math("MULTIPLY", bw.outputs[0], 0.38)
leg_val = N("ShaderNodeMix"); leg_val.data_type = "FLOAT"
L.new(shoe_m, leg_val.inputs[0]); L.new(dark, leg_val.inputs[2]); L.new(shoes_dark, leg_val.inputs[3])
leg_rgb = N("ShaderNodeCombineColor")
for i, kc in enumerate([0.96, 0.97, 1.0]):
    L.new(math("MULTIPLY", leg_val.outputs[0], kc), leg_rgb.inputs[i])
mix_legs = N("ShaderNodeMix"); mix_legs.data_type = "RGBA"
L.new(legs_m, mix_legs.inputs[0]); L.new(mix_red.outputs[2], mix_legs.inputs[6]); L.new(leg_rgb.outputs[0], mix_legs.inputs[7])
# Cara y pelo proyectados desde el boceto.
puv = N("ShaderNodeUVMap"); puv.uv_map = "proj"
rtex = N("ShaderNodeTexImage"); rtex.image = ref_img; rtex.extension = "EXTEND"
L.new(puv.outputs["UV"], rtex.inputs["Vector"])
att = N("ShaderNodeAttribute"); att.attribute_name = "facemask"
mix_face = N("ShaderNodeMix"); mix_face.data_type = "RGBA"
L.new(att.outputs["Fac"], mix_face.inputs[0]); L.new(mix_legs.outputs[2], mix_face.inputs[6]); L.new(rtex.outputs["Color"], mix_face.inputs[7])
emi = N("ShaderNodeEmission"); L.new(mix_face.outputs[2], emi.inputs["Color"])
L.new(emi.outputs[0], out.inputs["Surface"])
target = N("ShaderNodeTexImage"); target.image = new_img
nt.nodes.active = target
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 1
scene.cycles.device = "CPU"
scene.render.bake.margin = 8
for o in bpy.context.scene.objects:
    o.select_set(o == obj)
bpy.context.view_layer.objects.active = obj
bpy.ops.object.bake(type="EMIT")
tex_path = os.path.splitext(os.path.abspath(OUT))[0] + "_albedo.png"
new_img.filepath_raw = tex_path
new_img.file_format = "PNG"
new_img.save()

# --- 9. Material final mate y exportación -------------------------------------
for n in list(nt.nodes):
    if n.type != "OUTPUT_MATERIAL":
        nt.nodes.remove(n)
bsdf = N("ShaderNodeBsdfPrincipled")
bsdf.inputs["Metallic"].default_value = 0.0
bsdf.inputs["Roughness"].default_value = 0.85
final_tex = N("ShaderNodeTexImage"); final_tex.image = new_img
L.new(final_tex.outputs["Color"], bsdf.inputs["Base Color"])
L.new(bsdf.outputs[0], out.inputs["Surface"])
mat.name = "bernardo_ia"
me.uv_layers.remove(me.uv_layers["proj"])
me.uv_layers.remove(me.uv_layers[MAIN_UV])
me.uv_layers["atlas"].name = "UVMap"
me.color_attributes.remove(me.color_attributes["facemask"])
os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", use_selection=True,
        export_apply=True, export_yup=True, export_normals=True, export_texcoords=True, export_materials="EXPORT")
report["textura"] = f"{TEX}x{TEX}"
report["salida"] = OUT
print("REPORTE " + json.dumps(report, ensure_ascii=False))
