extends RefCounted
## Caras pintadas: dibuja ojos, párpados, ojeras, cejas y boca en una textura
## con fondo transparente (alpha scissor sobre un parche que sigue la superficie
## de la cabeza). Coordenadas de la cara en metros: x hacia la izquierda del
## personaje (+X), y hacia arriba; `rect` = [x0, y0, x1, y1]. Los rasgos pares
## se dibujan con la misma geometría espejada en x (cara simétrica).


## Lienzo nuevo transparente.
static func canvas(size := 1024) -> Image:
	return Image.create(size, size, false, Image.FORMAT_RGBA8)


static func to_px(img: Image, rect: Array, p: Vector2) -> Vector2:
	var n := float(img.get_width())
	return Vector2((p.x - rect[0]) / (rect[2] - rect[0]) * n, (rect[3] - p.y) / (rect[3] - rect[1]) * n)


## Polígono relleno (metros). `mask` opcional: solo pinta donde la máscara es opaca.
static func poly(img: Image, rect: Array, pts: Array, col: Color, mask: Image = null) -> void:
	var px := PackedVector2Array()
	for p in pts:
		px.append(to_px(img, rect, p))
	var lo := px[0]
	var hi := px[0]
	for p in px:
		lo = lo.min(p)
		hi = hi.max(p)
	var n := img.get_width()
	for y in range(maxi(int(lo.y), 0), mini(int(hi.y) + 1, n)):
		for x in range(maxi(int(lo.x), 0), mini(int(hi.x) + 1, n)):
			if mask and mask.get_pixel(x, y).a < 0.5:
				continue
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), px):
				img.set_pixel(x, y, col)


static func ellipse_pts(c: Vector2, r: Vector2, deg := 0.0, steps := 28) -> Array:
	var pts := []
	for i in steps:
		var a := TAU * i / steps
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(deg_to_rad(deg)))
	return pts


static func ellipse(img: Image, rect: Array, c: Vector2, r: Vector2, col: Color, deg := 0.0, mask: Image = null) -> void:
	poly(img, rect, ellipse_pts(c, r, deg), col, mask)


## Trazo grueso por una polilínea; `w` = ancho en metros (o [inicio, fin]).
static func stroke(img: Image, rect: Array, pts: Array, w, col: Color) -> void:
	var outline_l := []
	var outline_r := []
	for i in pts.size():
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[mini(i + 1, pts.size() - 1)]
		var t := float(i) / maxf(pts.size() - 1, 1)
		var wi: float = lerpf(w[0], w[1], t) if w is Array else w
		var nrm := (b - a).orthogonal().normalized() * wi * 0.5
		outline_l.append(pts[i] + nrm)
		outline_r.push_front(pts[i] - nrm)
	poly(img, rect, outline_l + outline_r, col)


## Ojo almendrado caído con párpado a medio cerrar. `s` = 1 ojo izquierdo (+X),
## -1 derecho (misma forma espejada). st: size [ancho, alto], droop, lid_amount
## 0–1, iris (radio relativo), look; colores white, iris_col, pupil, lid,
## lid_skin y opcionales bag (ojera), crease (pliegue) y lower (línea inferior).
static func eye(img: Image, rect: Array, c: Vector2, s: float, st: Dictionary) -> void:
	var w: float = st.size[0] * 0.5
	var h: float = st.size[1] * 0.5
	var droop: float = st.get("droop", 0.006)
	var X := func(dx: float, dy: float) -> Vector2:
		return c + Vector2(dx * s, dy)
	var inner: Vector2 = X.call(-w, 0.0015)
	var outer: Vector2 = X.call(w, -droop)
	var almond := [inner, X.call(-0.55 * w, h * 0.8), X.call(0.1 * w, h), X.call(0.65 * w, h * 0.6), outer,
			X.call(0.55 * w, -h * 0.75), X.call(0.0, -h * 0.85), X.call(-0.6 * w, -h * 0.6)]
	if st.has("bag"):
		poly(img, rect, [X.call(-0.85 * w, -0.004), X.call(-0.2 * w, -h * 1.1), X.call(0.6 * w, -h * 1.35),
				X.call(1.05 * w, -droop - 0.006), X.call(0.6 * w, -h * 0.95), X.call(-0.2 * w, -h * 0.85)], st.bag)
	poly(img, rect, almond, st.white)
	var mask := canvas(img.get_width())
	poly(mask, rect, almond, Color.WHITE)
	var look: Vector2 = st.get("look", Vector2.ZERO)
	var ic: Vector2 = X.call(0.04 * w, -0.12 * h) + look
	var ir: float = float(st.get("iris", 0.62)) * h * 1.3
	ellipse(img, rect, ic, Vector2(ir, ir * 1.04), st.iris_col, 0.0, mask)
	ellipse(img, rect, ic, Vector2(ir * 0.48, ir * 0.5), st.pupil, 0.0, mask)
	ellipse(img, rect, ic + Vector2(ir * 0.38 * s, ir * 0.36), Vector2(ir * 0.2, ir * 0.2), Color.WHITE, 0.0, mask)
	# Párpado superior a medio cerrar: piel sobre la parte alta + línea gruesa.
	var lid_y := h * (1.0 - 2.0 * float(st.get("lid_amount", 0.4)))
	var l0: Vector2 = X.call(-w, 0.0025)
	var l1: Vector2 = X.call(-0.35 * w, lid_y + 0.0015)
	var l2: Vector2 = X.call(0.35 * w, lid_y)
	var l3: Vector2 = X.call(w * 1.02, -droop + 0.0005)
	poly(img, rect, [X.call(-w * 1.05, 0.004), X.call(-0.4 * w, h + 0.006), X.call(0.2 * w, h + 0.008), X.call(w * 1.06, -droop + 0.006),
			l3, l2, l1, l0], st.lid_skin)
	stroke(img, rect, [l0, l1, l2, l3, X.call(w * 1.12, -droop - 0.003)], [0.0035, 0.0055], st.lid)
	if st.has("crease"):
		stroke(img, rect, [X.call(-0.55 * w, h + 0.008), X.call(0.15 * w, h + 0.011), X.call(0.9 * w, -droop + 0.009)], 0.0018,
				st.crease)
	if st.has("lower"):
		stroke(img, rect, [X.call(-0.8 * w, -0.002), X.call(0.0, -h * 0.85), X.call(0.85 * w, -droop - 0.002)], 0.0014, st.lower)


## Ceja gruesa de adentro (inner) hacia afuera, más gruesa adentro.
static func brow(img: Image, rect: Array, inner: Vector2, outer: Vector2, arch: float, w: Array, col: Color) -> void:
	var mid := inner.lerp(outer, 0.45) + Vector2(0, arch)
	stroke(img, rect, [inner, mid, outer], w, col)


static func texture(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Material de cara: textura con alpha scissor, mate.
static func material(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 0.85
	m.metallic = 0.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m
