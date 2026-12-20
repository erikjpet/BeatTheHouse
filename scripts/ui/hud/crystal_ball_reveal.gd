class_name CrystalBallReveal
extends Control

# Magic-8-ball reveal for the Crystal Ball.
#
# Tapping the Crystal Ball HUD chip (or Gaze from Inventory) opens this
# overlay: the ball shakes, the mist swirls, the answer triangle rises out of
# the dark with the next step on it, then the checklist unfurls below.
#
# Everything on the ball is drawn procedurally. Every frame is a pure function
# of the time since open (_t_ms) and the model: no RNG and no wall clock in the
# math, so the same answer always plays the same way. The browser preview
# (prototype/reveal.html) uses the same numbers and formulas.
#
# Host contract (foundation_main.gd owns one instance, full rect, high z):
#   reveal.configure(config_json.get("reveal", {}))   # optional, numbers only
#   reveal.open(model, reduce_motion)                 # model below
#   reveal.update_model(model)                        # tip changed while open
#   reveal.close()
#   signal closed                                     # host refocuses the room
#   signal reveal_beat(beat_id)                       # "open", "shake", "answer", "list": hook UI sounds here if any
#
# model = {
#   "ball_text": "Buy chips.",                        # tips.json "ball" field, filled
#   "rows": [{"state": "done" | "now" | "next" | "warn" | "optional", "label": "...", "step": "..."}],
#   "title": "What the glass shows",                  # optional
#   "playstyle": "Play clean and protect your bankroll.", # optional
# }

signal closed
signal reveal_beat(beat_id: String)
signal ask_again_requested

const ASK_AGAIN_LABEL := "Ask again"
const CLOSE_LABEL := "Close"
const DEFAULT_TITLE := "What the glass shows"
const MobileViewportPolicyScript := preload("res://scripts/ui/mobile_viewport_policy.gd")

# Timeline in milliseconds (mirrors data/crystal_ball/config.json reveal.timeline_ms).
var timeline := {
	"open": 180.0, "shake_start": 120.0, "shake_end": 820.0, "rise_end": 1300.0,
	"glow_end": 1500.0, "row_start": 1350.0, "row_stagger": 70.0, "row_in": 220.0,
	"close": 160.0, "reduce_motion_fade": 150.0,
}
var shake_tuning := {"amplitude_px": 14.0, "oscillations": 7.0, "decay": 4.2, "max_tilt_deg": 6.0}
var mist_tuning := {"particles": 36, "idle_turns_per_sec": 0.05, "shake_speed_mult": 3.0}

const C_GLASS_EDGE := Color("#140820")
const C_GLASS_CORE := Color("#4a1f6e")
const C_BRASS := Color("#ffb32d")
const C_BRASS_DARK := Color("#a8641a")
const C_BRASS_FOOT := Color("#5a2a18")
const C_WINDOW := Color(0.02, 0.024, 0.04, 0.9)
const C_TRI_TOP := Color("#137a82")
const C_TRI_TIP := Color("#0b3b4a")
const C_TRI_EDGE := Color("#3fd6c6")
const C_TEXT := Color("#eafffb")
const C_GLOW := Color("#00ffd5")
const MIST_COLORS := [Color(0.48, 0.24, 1.0, 0.20), Color(0.77, 0.30, 1.0, 0.16), Color(0.0, 1.0, 0.84, 0.10)]

var _model: Dictionary = {}
var _reduce_motion := false
var _open := false
var _closing := false
var _t_ms := 0.0
var _close_ms := 0.0
var _beats_sent: Dictionary = {}

# Layout (recomputed on resize).
var _orb_center := Vector2.ZERO
var _orb_radius := 128.0
var _answer_layout_key: Array = []
var _answer_layout: Dictionary = {}
var _window_clip := PackedVector2Array()
var _settled_triangle: Array[PackedVector2Array] = []
var _geometry_radius := -1.0

var _panel: PanelContainer
var _title_label: Label
var _playstyle_label: Label
var _rows_scroll: ScrollContainer
var _rows_box: VBoxContainer
var _row_slots: Array = []   # MarginContainer per row, animated in
var _ask_button: Button
var _close_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	z_index = 89
	visible = false
	set_process(false)
	_build()
	resized.connect(_layout)
	get_window().size_changed.connect(_layout)


func configure(reveal_config: Dictionary) -> void:
	var t: Dictionary = reveal_config.get("timeline_ms", {})
	for key in t.keys():
		timeline[str(key)] = float(t[key])
	var s: Dictionary = reveal_config.get("shake", {})
	for key in s.keys():
		shake_tuning[str(key)] = float(s[key])
	var m: Dictionary = reveal_config.get("mist", {})
	for key in m.keys():
		mist_tuning[str(key)] = m[key]


func open(model: Dictionary, reduce_motion: bool) -> void:
	_reduce_motion = reduce_motion
	if _open and not _closing:
		update_model(model)
		return
	_model = model.duplicate(true)
	_open = true
	_closing = false
	_t_ms = 0.0
	_beats_sent.clear()
	visible = true
	set_process(true)
	_rebuild_rows()
	_layout()
	_layout.call_deferred()
	_apply_frame()
	grab_focus()
	_beat("open")


func update_model(model: Dictionary) -> void:
	_model = model.duplicate(true)
	_rebuild_rows()
	if _open and not _closing:
		_layout.call_deferred()
		replay()


func replay() -> void:
	if not _open or _closing:
		return
	_t_ms = timeline["reduce_motion_fade"] if _reduce_motion else timeline["shake_start"]
	_beats_sent.erase("shake")
	_beats_sent.erase("answer")
	_beats_sent.erase("list")
	_apply_frame()


func _request_another_answer() -> void:
	if _open and not _closing:
		ask_again_requested.emit()


func close() -> void:
	if not _open or _closing:
		return
	_closing = true
	_close_ms = 0.0


func is_open() -> bool:
	return _open


# Read-only state for tests and the host. No pixels, no timings.
func current_snapshot() -> Dictionary:
	var rows: Array = []
	for row_value in _model.get("rows", []):
		var row: Dictionary = row_value
		rows.append({"state": str(row.get("state", "")), "label": str(row.get("label", "")), "step": str(row.get("step", ""))})
	return {
		"open": _open,
		"closing": _closing,
		"phase": _phase(),
		"ball_text": str(_model.get("ball_text", "")),
		"completion_path": str(_model.get("completion_path", "")),
		"playstyle": str(_model.get("playstyle", "")),
		"rows": rows,
		"reduce_motion": _reduce_motion,
	}


# ---------------------------------------------------------------- frame loop

func _process(delta: float) -> void:
	if not _open:
		return
	if _closing:
		_close_ms += delta * 1000.0
		var close_len: float = timeline["reduce_motion_fade"] if _reduce_motion else timeline["close"]
		if _close_ms >= close_len:
			_finish_close()
			return
	else:
		_t_ms += delta * 1000.0
	_emit_beats()
	_apply_frame()


func _apply_frame() -> void:
	var fade := _overlay_alpha()
	_panel.modulate.a = fade
	_panel.scale = Vector2.ONE * (_close_scale() if _closing and not _reduce_motion else 1.0)
	for index in _row_slots.size():
		var slot: MarginContainer = _row_slots[index]
		var u := 1.0 if _reduce_motion else ease_out(clampf((_t_ms - timeline["row_start"] - index * timeline["row_stagger"]) / timeline["row_in"], 0.0, 1.0))
		slot.modulate.a = u
		slot.add_theme_constant_override("margin_left", int(round((1.0 - u) * 12.0)))
	queue_redraw()


func _finish_close() -> void:
	_open = false
	_closing = false
	visible = false
	set_process(false)
	closed.emit()


func _overlay_alpha() -> float:
	if _reduce_motion:
		var a := clampf(_t_ms / timeline["reduce_motion_fade"], 0.0, 1.0)
		if _closing:
			a = 1.0 - clampf(_close_ms / timeline["reduce_motion_fade"], 0.0, 1.0)
		return a
	if _closing:
		return 1.0 - clampf(_close_ms / timeline["close"], 0.0, 1.0)
	return ease_out(clampf(_t_ms / timeline["open"], 0.0, 1.0))


func _close_scale() -> float:
	return 0.92 + 0.08 * (1.0 - clampf(_close_ms / timeline["close"], 0.0, 1.0))


func _phase() -> String:
	if not _open:
		return "closed"
	if _closing:
		return "closing"
	if _reduce_motion:
		return "idle"
	if _t_ms < timeline["shake_start"]:
		return "opening"
	if _t_ms < timeline["shake_end"]:
		return "shaking"
	if _t_ms < timeline["rise_end"]:
		return "rising"
	if _t_ms < timeline["row_start"] + _row_slots.size() * timeline["row_stagger"] + timeline["row_in"]:
		return "listing"
	return "idle"


func _emit_beats() -> void:
	if _closing or _reduce_motion:
		return
	if _t_ms >= timeline["shake_start"]:
		_beat("shake")
	if _t_ms >= timeline["shake_end"]:
		_beat("answer")
	if _t_ms >= timeline["row_start"]:
		_beat("list")


func _beat(beat_id: String) -> void:
	if _beats_sent.has(beat_id):
		return
	_beats_sent[beat_id] = true
	reveal_beat.emit(beat_id)


# ---------------------------------------------------------------- pure curves

static func ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


static func ease_out_back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


# Returns Vector2(dx_px, tilt_deg) for a time since open.
static func shake_at(t_ms: float, tl: Dictionary, tuning: Dictionary) -> Vector2:
	var start: float = tl["shake_start"]
	var finish: float = tl["shake_end"]
	if t_ms < start or t_ms > finish:
		return Vector2.ZERO
	var u := (t_ms - start) / (finish - start)
	var envelope := exp(-float(tuning["decay"]) * u) * (1.0 - u)
	var phase := u * float(tuning["oscillations"]) * TAU
	return Vector2(float(tuning["amplitude_px"]) * envelope * sin(phase), float(tuning["max_tilt_deg"]) * envelope * sin(phase + 0.9))


static func rise_at(t_ms: float, tl: Dictionary) -> float:
	return clampf((t_ms - tl["shake_end"]) / (tl["rise_end"] - tl["shake_end"]), 0.0, 1.0)


# Mist rotation (radians) at a time since open. It is the integral of a speed
# that ramps up while the ball shakes and settles after, so the swirl never
# jumps or runs backwards.
static func mist_turns_at(t_ms: float, tl: Dictionary, tuning: Dictionary) -> float:
	var a: float = tl["shake_start"]
	var b: float = maxf(tl["shake_end"], a + 300.0)
	var extra := 0.0
	if t_ms < a:
		extra = 0.0
	elif t_ms < a + 300.0:
		extra = pow(t_ms - a, 2.0) / 600.0
	elif t_ms < b:
		extra = 150.0 + (t_ms - a - 300.0)
	elif t_ms < b + 700.0:
		var u := t_ms - b
		extra = 150.0 + (b - a - 300.0) + u - u * u / 1400.0
	else:
		extra = 150.0 + (b - a - 300.0) + 350.0
	var per_ms := float(tuning["idle_turns_per_sec"]) * TAU / 1000.0 * 3.0
	return per_ms * (t_ms + (float(tuning["shake_speed_mult"]) - 1.0) * extra)


static func glow_at(t_ms: float, tl: Dictionary) -> float:
	if t_ms < tl["rise_end"]:
		return rise_at(t_ms, tl)
	var u := clampf((t_ms - tl["rise_end"]) / (tl["glow_end"] - tl["rise_end"]), 0.0, 1.0)
	return 1.0 - 0.4 * u


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if not _open:
		return
	var fade := _overlay_alpha()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.012, 0.03, 0.78 * fade))
	var still := _reduce_motion
	var t := _t_ms
	var wobble := Vector2.ZERO if still else shake_at(t, timeline, shake_tuning)
	var open_scale := 1.0 if still else 0.86 + 0.14 * ease_out(clampf(t / timeline["open"], 0.0, 1.0))
	if _closing and not still:
		open_scale *= _close_scale()
	var outer := Transform2D(deg_to_rad(wobble.y), Vector2(open_scale, open_scale), 0.0, _orb_center + Vector2(wobble.x, 0.0))
	var r := _orb_radius
	var alpha := fade

	draw_set_transform_matrix(outer)
	_draw_stand(r, alpha)
	_draw_glass(r, alpha)
	_draw_mist(r, t, still, alpha)
	var window_r := r * 0.62
	draw_circle(Vector2(0.0, 4.0), window_r, Color(C_WINDOW, C_WINDOW.a * alpha))
	_draw_answer(outer, r, window_r, t, still, alpha)
	draw_set_transform_matrix(outer)
	draw_arc(Vector2(0.0, 4.0), window_r, 0.0, TAU, 72, Color(0.0, 0.59, 0.65, 0.6 * alpha), 2.0)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 96, Color(0.0, 1.0, 0.84, 0.45 * alpha), 2.0)
	draw_arc(Vector2.ZERO, r - 8.0, PI * 1.05, PI * 1.45, 24, Color(1, 1, 1, 0.35 * alpha), 4.0)
	_draw_glint(Vector2(-r * 0.45, -r * 0.5), alpha)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_stand(r: float, alpha: float) -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(-62, r - 8), Vector2(62, r - 8), Vector2(80, r + 34), Vector2(-80, r + 34)]), Color(C_BRASS_DARK, alpha))
	draw_rect(Rect2(-66, r + 4, 132, 5), Color(C_BRASS, alpha))
	draw_rect(Rect2(-84, r + 34, 168, 8), Color(C_BRASS_FOOT, alpha))


func _draw_glass(r: float, alpha: float) -> void:
	# Stepped radial gradient, light from the upper left.
	for i in 12:
		var k := float(i) / 11.0
		var center := Vector2(-k * r * 0.18, -k * r * 0.22)
		draw_circle(center, r * (1.0 - k * 0.92), Color(C_GLASS_EDGE.lerp(C_GLASS_CORE, k), alpha))


func _draw_mist(r: float, t: float, still: bool, alpha: float) -> void:
	var turns := 0.0 if still else mist_turns_at(t, timeline, mist_tuning)
	for i in int(mist_tuning["particles"]):
		var a0 := float(i) * 2.39996
		var rf := 0.25 + 0.5 * _frac(float(i) * 0.618)
		var speed := 0.4 + 0.6 * _frac(float(i) * 0.37)
		var angle := a0 + turns * speed
		var pos := Vector2(cos(angle) * r * rf, sin(angle) * r * rf * 0.82)
		var blob := 7.0 + 16.0 * _frac(float(i) * 0.271)
		var color: Color = MIST_COLORS[i % MIST_COLORS.size()]
		draw_circle(pos, blob, Color(color, color.a * alpha))


func _draw_answer(outer: Transform2D, r: float, window_r: float, t: float, still: bool, alpha: float) -> void:
	var p := 1.0 if still else rise_at(t, timeline)
	if p <= 0.0:
		return
	var e := ease_out_back(p)
	var tri_scale := 0.55 + 0.45 * e
	var tri_rot := deg_to_rad((1.0 - e) * 9.0)
	var y_off := (1.0 - e) * 18.0
	var glow := 0.6 if still else glow_at(t, timeline)
	var inner := Transform2D(tri_rot, Vector2(tri_scale, tri_scale), 0.0, Vector2(0.0, 4.0 + y_off))
	var tri := _triangle(r)
	var tri_alpha := clampf(p * 1.4, 0.0, 1.0) * alpha
	# Triangle points in orb space, clipped to the window (it is cut by the porthole, like a real 8 ball).
	var local_pts := PackedVector2Array([Vector2(-tri["w"] * 0.5, tri["top"]), Vector2(tri["w"] * 0.5, tri["top"]), Vector2(0.0, tri["tip"])])
	var orb_pts := PackedVector2Array()
	for point in local_pts:
		orb_pts.append(inner * point)
	if _geometry_radius != r:
		_geometry_radius = r
		_window_clip = _circle_polygon(Vector2(0.0, 4.0), window_r - 1.0, 48)
		_settled_triangle.clear()
	var clipped := _settled_triangle
	if p < 1.0 or clipped.is_empty():
		clipped = Geometry2D.intersect_polygons(orb_pts, _window_clip)
		if p >= 1.0:
			_settled_triangle = clipped
	draw_set_transform_matrix(outer)
	for poly_value in clipped:
		var poly: PackedVector2Array = poly_value
		var colors := PackedColorArray()
		for point in poly:
			var local := inner.affine_inverse() * point
			var k := clampf((local.y - tri["top"]) / (tri["tip"] - tri["top"]), 0.0, 1.0)
			colors.append(Color(C_TRI_TOP.lerp(C_TRI_TIP, k), tri_alpha))
		draw_polygon(poly, colors)
		var outline := poly.duplicate()
		outline.append(poly[0])
		for glow_width in [10.0, 6.0]:
			draw_polyline(outline, Color(C_GLOW, 0.10 * glow * tri_alpha), glow_width)
		draw_polyline(outline, Color(C_TRI_EDGE, tri_alpha), 2.0)
	# Text, laid out to the narrowing triangle, drawn in triangle space so it rises with it.
	var text_alpha := clampf((p - 0.25) / 0.6, 0.0, 1.0) * alpha
	if text_alpha <= 0.0:
		return
	var font := get_theme_default_font()
	var answer := str(_model.get("ball_text", ""))
	var layout_key := [font, answer, r]
	if layout_key != _answer_layout_key:
		_answer_layout_key = layout_key
		_answer_layout = layout_answer(font, answer, tri, window_r, r / 128.0)
		var cached_size: int = _answer_layout["size"]
		var baseline := (font.get_ascent(cached_size) - font.get_descent(cached_size)) * 0.5
		for line: Dictionary in _answer_layout["lines"]:
			var width := font.get_string_size(line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, cached_size).x
			line["position"] = Vector2(-width * 0.5, float(line["y"]) + baseline)
	draw_set_transform_matrix(outer * inner)
	var font_size: int = _answer_layout["size"]
	for line: Dictionary in _answer_layout["lines"]:
		var text := str(line["text"])
		var pos: Vector2 = line["position"]
		for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-2, 0), Vector2(2, 0)]:
			draw_string(font, pos + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(C_GLOW, (0.18 + 0.22 * glow) * text_alpha))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(C_TEXT, text_alpha))


func _draw_glint(at: Vector2, alpha: float) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		pts.append(at + Vector2(cos(a) * 9.0, sin(a) * 5.0).rotated(-0.6))
	draw_colored_polygon(pts, Color(1, 1, 1, 0.8 * alpha))


# Triangle in window space, point down. w = top edge width, top/tip are y.
static func _triangle(r: float) -> Dictionary:
	var w := r * 1.18
	var h := w * 0.8
	return {"w": w, "h": h, "top": -0.42 * h, "tip": 0.58 * h}


static func _avail_width(tri: Dictionary, y: float, window_r: float) -> float:
	var tri_width: float = tri["w"] * (tri["tip"] - y) / tri["h"]
	var chord := 2.0 * sqrt(maxf(0.0, window_r * window_r - y * y))
	return minf(tri_width, chord) - 18.0


# Greedy word wrap into up to 3 lines whose widths follow the triangle.
# Tries big to small sizes; the last resort cuts the text with an ellipsis.
static func layout_answer(font: Font, text: String, tri: Dictionary, window_r: float, size_scale: float) -> Dictionary:
	var words := text.split(" ", false)
	for base_size in [19, 17, 15, 13]:
		var font_size := maxi(10, int(round(base_size * size_scale)))
		var line_height := font_size * 1.15
		for line_count in range(1, 4):
			var y0: float = tri["top"] + 0.30 * tri["h"] - (line_count - 1) * line_height * 0.5
			var lines: Array = []
			var word_index := 0
			var fits := true
			for i in line_count:
				var y := y0 + i * line_height
				var line := ""
				while word_index < words.size():
					var attempt := words[word_index] if line.is_empty() else line + " " + words[word_index]
					if font.get_string_size(attempt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= _avail_width(tri, y, window_r):
						line = attempt
						word_index += 1
					else:
						break
				if line.is_empty():
					fits = false
					break
				lines.append({"text": line, "y": y})
			if fits and word_index == words.size():
				return {"size": font_size, "lines": lines}
	var small := maxi(10, int(round(13 * size_scale)))
	return {"size": small, "lines": [{"text": text.substr(0, 14) + "…", "y": tri["top"] + 0.30 * tri["h"]}]}


static func _circle_polygon(center: Vector2, radius: float, steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps:
		var a := TAU * float(i) / float(steps)
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts


static func _frac(x: float) -> float:
	return x - floor(x)


# ---------------------------------------------------------------- list panel

func _build() -> void:
	_panel = FoundationWidgets.panel_container(Color(VisualStyle.DARK_2, 0.92), VisualStyle.BLUE)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, VisualStyle.spacing(2))
	_panel.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", VisualStyle.spacing(1))
	margin.add_child(stack)
	_title_label = FoundationWidgets.muted_label(DEFAULT_TITLE, VisualStyle.TYPE_CAPTION)
	_title_label.uppercase = true
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_title_label)
	_playstyle_label = FoundationWidgets.label("", VisualStyle.TYPE_BODY)
	_playstyle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_playstyle_label)
	_playstyle_label.minimum_size_changed.connect(func(): _layout.call_deferred())
	_rows_scroll = ScrollContainer.new()
	_rows_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rows_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	stack.add_child(_rows_scroll)
	_rows_box = VBoxContainer.new()
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.add_theme_constant_override("separation", VisualStyle.spacing(1))
	_rows_scroll.add_child(_rows_box)
	_rows_box.minimum_size_changed.connect(func(): _layout.call_deferred())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", VisualStyle.spacing(1))
	stack.add_child(buttons)
	_ask_button = FoundationWidgets.variant_button(ASK_AGAIN_LABEL, _request_another_answer)
	_close_button = FoundationWidgets.variant_button(CLOSE_LABEL, close, "primary")
	buttons.add_child(_ask_button)
	buttons.add_child(_close_button)


func _rebuild_rows() -> void:
	if _rows_box == null:
		return
	FoundationWidgets.clear(_rows_box)
	_row_slots.clear()
	_title_label.text = str(_model.get("title", DEFAULT_TITLE))
	_playstyle_label.text = str(_model.get("playstyle", ""))
	_playstyle_label.visible = not _playstyle_label.text.is_empty()
	_rows_scroll.scroll_vertical = 0
	for row_value in _model.get("rows", []):
		var row: Dictionary = row_value
		var state := str(row.get("state", "next"))
		var slot := MarginContainer.new()
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", VisualStyle.spacing(1))
		slot.add_child(line)
		var marker := RowMarker.new()
		marker.state = state
		marker.custom_minimum_size = Vector2(16, 18)
		line.add_child(marker)
		var text_stack := VBoxContainer.new()
		text_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_stack.add_theme_constant_override("separation", 0)
		line.add_child(text_stack)
		var label := FoundationWidgets.label(str(row.get("label", "")), VisualStyle.TYPE_SUBHEAD if state == "now" else VisualStyle.TYPE_BODY_LARGE)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		FoundationWidgets.set_control_font_color(label, _row_color(state))
		text_stack.add_child(label)
		var step := str(row.get("step", ""))
		if not step.is_empty() and state in ["now", "warn", "optional"]:
			var step_label := FoundationWidgets.label(step, VisualStyle.TYPE_BODY)
			step_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text_stack.add_child(step_label)
		_rows_box.add_child(slot)
		_row_slots.append(slot)
	var debug_text := str(_model.get("debug", ""))
	if not debug_text.is_empty():
		_rows_box.add_child(FoundationWidgets.muted_label(debug_text, VisualStyle.TYPE_MICRO))


static func _row_color(state: String) -> Color:
	match state:
		"done":
			return Color("#5f7a86")
		"now":
			return VisualStyle.TEAL
		"optional":
			return Color("#e7cc91")
		"warn":
			return VisualStyle.AMBER
		_:
			return Color("#9fb0bd")


func _layout() -> void:
	if _panel == null or not _open:
		return
	var view := size
	if view.x <= 32.0 or view.y <= 32.0:
		return
	var pixels := MobileViewportPolicyScript.presentation_size(get_window(), view)
	var beside := view.x >= 580.0 and pixels.x > pixels.y and pixels.y < 570
	var panel_width := minf(420.0, view.x * 0.51 if beside else view.x - 32.0)
	var reserved_orb_height := 0.0 if beside else minf(345.0, view.y * 0.48)
	var controls_height := _panel.get_combined_minimum_size().y - _rows_scroll.custom_minimum_size.y
	var rows_height := clampf(_rows_box.get_combined_minimum_size().y,
		0.0, maxf(0.0, view.y - reserved_orb_height - controls_height - 24.0))
	if not is_equal_approx(_rows_scroll.custom_minimum_size.y, rows_height):
		_rows_scroll.custom_minimum_size.y = rows_height
	var panel_height := controls_height + _rows_scroll.custom_minimum_size.y
	if beside:
		var orb_width := view.x - panel_width - 32.0
		_orb_radius = clampf(minf(orb_width * 0.38, (view.y - 64.0) * 0.41), 72.0, 140.0)
		_orb_center = Vector2(orb_width * 0.5 + 8.0, view.y * 0.5 - 14.0)
		_panel.position = Vector2(view.x - panel_width - 16.0, (view.y - panel_height) * 0.5)
	else:
		var orb_space := view.y - panel_height - 78.0
		_orb_radius = clampf(minf(view.x * 0.31, orb_space * 0.5), 56.0, 140.0)
		_orb_center = Vector2(view.x * 0.5, 22.0 + _orb_radius)
		var panel_top := _orb_center.y + _orb_radius + 48.0
		_panel.position = Vector2((view.x - panel_width) * 0.5, minf(panel_top, view.y - panel_height - 12.0))
	_panel.size = Vector2(panel_width, panel_height)
	_panel.pivot_offset = _panel.size * 0.5


# ---------------------------------------------------------------- input

func _gui_input(event: InputEvent) -> void:
	if not _open:
		return
	var at := Vector2.INF
	var mouse := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		at = mouse.position
	elif touch != null and touch.pressed:
		at = touch.position
	if at == Vector2.INF:
		return
	# Tapping the ball itself shakes it again; tapping the dark around it closes.
	if at.distance_to(_orb_center) <= _orb_radius:
		replay()
	else:
		close()
	accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if _open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


# Row marker: check box (done), glowing dot (now), ring (next), diamond (optional), amber triangle (warn).
class RowMarker:
	extends Control

	var state := "next"

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 10.0)
		match state:
			"done":
				draw_rect(Rect2(c - Vector2(6, 6), Vector2(12, 12)), Color("#0d2230"))
				draw_rect(Rect2(c - Vector2(6, 6), Vector2(12, 12)), Color("#0096a6"), false, 1.5)
				draw_polyline(PackedVector2Array([c + Vector2(-3, 0), c + Vector2(-1, 3), c + Vector2(4, -3)]), Color("#3fd6c6"), 2.0)
			"now":
				draw_circle(c, 9.0, Color(0.0, 1.0, 0.84, 0.18))
				draw_circle(c, 6.0, Color("#00ffd5"))
			"warn":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 6), c + Vector2(-7, 6)]), Color("#ffb32d"))
			"optional":
				draw_colored_polygon(PackedVector2Array([c + Vector2.UP * 6, c + Vector2.RIGHT * 5, c + Vector2.DOWN * 6, c + Vector2.LEFT * 5]), Color("#e7cc91"))
			_:
				draw_arc(c, 6.0, 0.0, TAU, 24, Color("#4a5677"), 1.5)
