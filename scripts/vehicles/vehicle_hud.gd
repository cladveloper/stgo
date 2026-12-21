extends Control
## VehicleHUD: tablero de conducción (abajo a la derecha). Todo se lee del estado
## físico real del vehículo cada cuadro; no hay valores simulados.
## Velocímetro de 270° con aguja y número digital, marcha (R/N/1–5), arco de RPM con
## zona roja, velocidad máxima, freno de mano, turbo y nombre del vehículo.
## Aparece al subir y desaparece al bajar (fundido).

const COL_BG := Color(0.04, 0.06, 0.09, 0.62)
const COL_DIM := Color(1, 1, 1, 0.16)
const COL_TEXT := Color(1, 1, 1, 0.94)
const COL_MUTED := Color(1, 1, 1, 0.55)
const COL_ACCENT := Color("5fd0ff")
const COL_HOT := Color("ff8a3d")
const COL_RED := Color("ff4d4d")
const START := 135.0 # grados (abajo a la izquierda)
const SWEEP := 270.0
const RADIUS := 96.0

var vehicle: RigidBody3D = null
## Último valor dibujado (km/h, entero): las pruebas lo comparan con la física.
var displayed_kmh := 0
var _target_alpha := 0.0
var _alpha := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func show_for(v: RigidBody3D) -> void:
	vehicle = v
	visible = true
	_target_alpha = 1.0


func hide_hud() -> void:
	_target_alpha = 0.0


func is_shown() -> bool:
	return visible and _target_alpha > 0.5


func _process(delta: float) -> void:
	_alpha = move_toward(_alpha, _target_alpha, delta * 4.0)
	modulate.a = _alpha
	if _alpha <= 0.0 and _target_alpha <= 0.0:
		visible = false
	if visible and vehicle:
		queue_redraw()


func _gauge_max() -> float:
	return ceilf(vehicle.max_speed_kmh() * 1.12 / 20.0) * 20.0


func _angle(ratio: float) -> float:
	return deg_to_rad(START + SWEEP * clampf(ratio, 0.0, 1.0))


func _draw() -> void:
	if vehicle == null:
		return
	var font := get_theme_default_font()
	var c := size - Vector2(160, 150)
	var kmh: float = vehicle.speed_kmh()
	displayed_kmh = roundi(kmh)
	var gmax := _gauge_max()
	var ratio := kmh / gmax

	draw_circle(c, RADIUS + 26, COL_BG)
	# Arco de fondo y arco de velocidad.
	draw_arc(c, RADIUS, _angle(0), _angle(1), 64, COL_DIM, 6.0, true)
	var hot := clampf((kmh / vehicle.max_speed_kmh() - 0.75) / 0.25, 0.0, 1.0)
	if ratio > 0.002:
		draw_arc(c, RADIUS, _angle(0), _angle(ratio), 64, COL_ACCENT.lerp(COL_HOT, hot), 6.0, true)
	# Marcas cada 20 km/h, números cada 40.
	var step := 20.0
	var v := 0.0
	while v <= gmax + 0.1:
		var a := _angle(v / gmax)
		var dir := Vector2(cos(a), sin(a))
		var major := int(v) % 40 == 0
		draw_line(c + dir * (RADIUS - (14.0 if major else 9.0)), c + dir * (RADIUS - 4.0), COL_TEXT if major else COL_MUTED, 2.0 if major else 1.0, true)
		if major:
			var label := str(int(v))
			var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(font, c + dir * (RADIUS - 28.0) - Vector2(tw * 0.5, -4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_MUTED)
		v += step
	# Arco de RPM (interior), con zona roja.
	var rpm_ratio: float = vehicle.transmission.rpm_ratio()
	var segs := 24
	var redline_from := 0.85
	for i in segs:
		var u0 := float(i) / segs
		var u1 := float(i + 1) / segs - 0.012
		var lit := u0 < rpm_ratio
		var col := COL_RED if u0 >= redline_from else (COL_HOT if u0 >= 0.65 else Color(1, 1, 1, 0.8))
		draw_arc(c, RADIUS - 40.0, _angle(u0), _angle(u1), 4, col if lit else Color(col, 0.13), 5.0, true)
	# Aguja.
	var na := _angle(ratio)
	draw_line(c - Vector2(cos(na), sin(na)) * 10.0, c + Vector2(cos(na), sin(na)) * (RADIUS - 8.0), COL_HOT, 3.0, true)
	draw_circle(c, 6.0, COL_TEXT)
	# Velocidad digital.
	var speed_text := str(displayed_kmh)
	var sw := font.get_string_size(speed_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	draw_string(font, c + Vector2(-sw * 0.5, 44), speed_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, COL_TEXT)
	draw_string(font, c + Vector2(-14, 60), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_MUTED)
	# Marcha.
	var gear: String = vehicle.transmission.gear_label()
	var box := Rect2(c + Vector2(-16, -48), Vector2(32, 30))
	draw_rect(box, Color(0, 0, 0, 0.35))
	draw_rect(box, COL_HOT if vehicle.transmission.is_shifting() else COL_DIM, false, 1.5)
	var gw := font.get_string_size(gear, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string(font, box.position + Vector2(16 - gw * 0.5, 24), gear, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, COL_TEXT)
	# Nombre, velocidad máxima, freno de mano y turbo.
	var top := c + Vector2(-RADIUS - 20, -RADIUS - 40)
	draw_string(font, top, vehicle.display_name().to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_TEXT)
	draw_string(font, top + Vector2(0, 16), "MÁX %d km/h" % int(vehicle.max_speed_kmh()), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_MUTED)
	if vehicle.handbrake:
		draw_string(font, c + Vector2(-RADIUS - 18, RADIUS + 10), "(P) FRENO DE MANO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_RED)
	var turbo: float = vehicle.turbo_ratio()
	var tb := Rect2(c + Vector2(RADIUS - 70, RADIUS + 2), Vector2(70, 5))
	draw_rect(tb, COL_DIM)
	draw_rect(Rect2(tb.position, Vector2(tb.size.x * turbo, tb.size.y)), COL_HOT if vehicle.turbo_active else COL_ACCENT)
	draw_string(font, tb.position + Vector2(0, 16), "TURBO · SHIFT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_MUTED)
