class_name CrystalBallChip
extends Button

# Top-bar chip for the Crystal Ball: ball icon + the now step.
# foundation_hud_bar.gd adds it after the time chip while the ball is carried.
# Pressing it opens CrystalBallReveal (the host connects `pressed`).
# When the step changes the icon pops and a teal ring spreads (450 ms).
# The first tip after a run starts or loads does not pulse.

const ICON_PATH := "res://assets/art/items/crystal_ball.png"
const PULSE_MS := 450.0
const RING_COLOR := Color("#00ffd5")

var _icon_rect: TextureRect
var _label: Label
var _tip := ""
var _pulse_ms := -1.0
var _reduce_motion := false
var _icon_only := false


func _ready() -> void:
	flat = false
	focus_mode = Control.FOCUS_ALL
	tooltip_text = "Crystal Ball: tap for your list."
	accessibility_name = "Crystal Ball"
	custom_minimum_size = Vector2(VisualStyle.TOUCH_TARGET, VisualStyle.TOUCH_TARGET)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("normal", VisualStyle.pixel_box(Color("#0d1b26"), Color("#2e6f72"), VisualStyle.BORDER_HAIRLINE))
	add_theme_stylebox_override("hover", VisualStyle.pixel_box(Color("#0d1b26"), Color("#3fd6c6"), VisualStyle.BORDER_HAIRLINE))
	add_theme_stylebox_override("pressed", VisualStyle.pixel_box(Color("#10283a"), Color("#3fd6c6"), VisualStyle.BORDER_HAIRLINE))
	add_theme_stylebox_override("focus", VisualStyle.pixel_box(Color(0, 0, 0, 0), Color("#00ffd5"), VisualStyle.BORDER_HAIRLINE))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", VisualStyle.spacing(1))
	add_child(row)
	_icon_rect = TextureRect.new()
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_rect.texture = load(ICON_PATH) if ResourceLoader.exists(ICON_PATH) else null
	_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon_rect.custom_minimum_size = Vector2(22, 22)
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	row.add_child(_icon_rect)
	_label = FoundationWidgets.label("", VisualStyle.TYPE_BODY)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.max_lines_visible = 2
	_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label.clip_text = true
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.size_flags_vertical = Control.SIZE_FILL
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	FoundationWidgets.set_control_font_color(_label, Color("#e8fffb"))
	row.add_child(_label)


func set_reduce_motion(enabled: bool) -> void:
	_reduce_motion = enabled
	if enabled and _pulse_ms >= 0.0:
		_pulse_ms = -1.0
		_icon_rect.scale = Vector2.ONE
		queue_redraw()


# icon_only: narrow screens show just the ball; the step lives in the reveal.
func set_icon_only(enabled: bool) -> void:
	_icon_only = enabled
	if _label != null:
		_label.visible = not enabled


# Update only when the step text changes. pulse=false for the first tip.
func set_tip(text: String, pulse: bool) -> void:
	if text == _tip:
		return
	_tip = text
	_label.text = text
	tooltip_text = "Crystal Ball: %s" % text if not text.is_empty() else "Crystal Ball: tap for your list."
	if pulse and not _reduce_motion:
		_pulse_ms = 0.0
		queue_redraw()


func current_snapshot() -> Dictionary:
	return {"tip": _tip, "icon_only": _icon_only, "pulsing": _pulse_ms >= 0.0}


func _process(delta: float) -> void:
	if _pulse_ms < 0.0:
		return
	_pulse_ms += delta * 1000.0
	var u := clampf(_pulse_ms / PULSE_MS, 0.0, 1.0)
	var pop := 1.0 + 0.15 * sin(u * PI)
	_icon_rect.pivot_offset = _icon_rect.size * 0.5
	_icon_rect.scale = Vector2(pop, pop)
	if u >= 1.0:
		_pulse_ms = -1.0
		_icon_rect.scale = Vector2.ONE
	queue_redraw()


func _draw() -> void:
	if _pulse_ms < 0.0 or _icon_rect == null:
		return
	var u := clampf(_pulse_ms / PULSE_MS, 0.0, 1.0)
	var center := _icon_rect.position + _icon_rect.size * 0.5
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color(RING_COLOR, 0.65 * (1.0 - u)), false, 1.5)
	draw_arc(center, 3.0 + 19.0 * u, 0.0, TAU, 32, Color(RING_COLOR, 0.85 * (1.0 - u)), 2.0)
