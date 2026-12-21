extends Control
## CombatHUD: medidor de flujo azul compacto (abajo a la izquierda), estado
## LOW/FLOW/CRÍTICO, pulso de la ventana de crítico y texto de combo/cadena.
## Un solo Control dibujado a mano: sin nodos extra ni texturas.

const CombatFlowMeter := preload("res://scripts/combat/combat_flow_meter.gd")

const BAR_SIZE := Vector2(220, 9)
const MARGIN := Vector2(18, 22)
const COL_BG := Color(0.05, 0.07, 0.1, 0.55)
const COL_FILL := Color("3d8bff")
const COL_FILL_FLOW := Color("5fb2ff")
const COL_FILL_CRIT := Color("8fe0ff")
const COL_TEXT := Color(1, 1, 1, 0.92)
const COL_SHADOW := Color(0, 0, 0, 0.6)

var combat: Node # PlayerCombatController

var _popup := ""
var _popup_time := 0.0
var _popup_color := Color.WHITE
var _shown := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat.attack_started.connect(_on_attack_started)
	combat.attack_hit.connect(_on_attack_hit)


func _process(delta: float) -> void:
	_popup_time = maxf(_popup_time - delta / maxf(Engine.time_scale, 0.01), 0.0)
	_shown = lerpf(_shown, combat.meter.ratio(), 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _on_attack_started(attack_name: String, step: int, _context: String, critical: bool) -> void:
	if critical:
		_show("¡CRÍTICO!", COL_FILL_CRIT)
	elif step >= 2:
		_show("COMBO x%d" % step, COL_TEXT)


func _on_attack_hit(_target: Node, hit: Dictionary) -> void:
	if combat.chain >= 2 and not hit.critical:
		_show("CADENA x%d" % combat.chain, COL_FILL_FLOW)


func _show(text: String, color: Color) -> void:
	_popup = text
	_popup_color = color
	_popup_time = 0.9


func _draw() -> void:
	var font := get_theme_default_font()
	var meter = combat.meter
	var origin := Vector2(MARGIN.x, size.y - MARGIN.y - BAR_SIZE.y)
	var state: int = meter.get_state()
	var window: float = meter.critical_window_progress()

	# Vida y nombre del personaje.
	var player = combat._player
	var hp_origin := origin + Vector2(0, -44)
	var hp_ratio: float = player.health / player.max_health
	_text(font, hp_origin + Vector2(0, -7), player.get_character_name().to_upper(), 12, COL_TEXT)
	draw_rect(Rect2(hp_origin - Vector2(2, 2), Vector2(160, 7) + Vector2(4, 4)), COL_BG)
	draw_rect(Rect2(hp_origin, Vector2(160 * hp_ratio, 7)), Color("e8665a") if hp_ratio < 0.35 else Color("f2efe6"))

	# Etiqueta y estado.
	var label := "FLOW"
	var state_text: String = ["", "FLOW", "CRÍTICO"][state]
	_text(font, origin + Vector2(0, -7), label, 12, COL_TEXT)
	if state_text != "":
		_text(font, origin + Vector2(42, -7), state_text, 12, COL_FILL_CRIT if state == CombatFlowMeter.State.CRITICAL else COL_FILL_FLOW)

	# Barra.
	draw_rect(Rect2(origin - Vector2(2, 2), BAR_SIZE + Vector2(4, 4)), COL_BG)
	var fill_col: Color = [COL_FILL, COL_FILL_FLOW, COL_FILL_CRIT][state]
	draw_rect(Rect2(origin, Vector2(BAR_SIZE.x * _shown, BAR_SIZE.y)), fill_col)

	# Marcas de umbral y sección crítica.
	var span: float = meter.max_value - meter.min_value
	var x_flow: float = BAR_SIZE.x * (meter.flow_threshold - meter.min_value) / span
	var x_crit: float = BAR_SIZE.x * (meter.critical_threshold - meter.min_value) / span
	draw_line(origin + Vector2(x_flow, -1), origin + Vector2(x_flow, BAR_SIZE.y + 1), Color(1, 1, 1, 0.35), 1.0)
	var crit_rect := Rect2(origin + Vector2(x_crit, 0), Vector2(BAR_SIZE.x - x_crit, BAR_SIZE.y))
	draw_rect(crit_rect, Color(COL_FILL_CRIT, 0.6), false, 1.0)

	# Ventana de crítico abierta: la sección parpadea y se ilumina.
	if window >= 0.0:
		var pulse := 0.55 + 0.45 * sin(window * PI)
		draw_rect(crit_rect.grow(2.0), Color(1, 1, 1, pulse), false, 2.0)
		draw_rect(crit_rect, Color(COL_FILL_CRIT, 0.5 * pulse))
		_text(font, origin + Vector2(BAR_SIZE.x + 8, BAR_SIZE.y), "¡YA!", 12, Color(1, 1, 1, pulse))

	# Texto de combo, cadena o crítico.
	if _popup_time > 0.0:
		var a := clampf(_popup_time / 0.3, 0.0, 1.0)
		_text(font, origin + Vector2(0, -74), _popup, 16, Color(_popup_color, a))


func _text(font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(COL_SHADOW, color.a * 0.6))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
