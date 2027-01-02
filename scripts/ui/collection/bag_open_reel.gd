class_name BagOpenReel
extends Control

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

const Counter := preload("res://scripts/ui/home/counter.gd")
const ItemIconArt := preload("res://scripts/ui/collection/item_icon_art.gd")


const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

signal close_requested

const PANEL_SIZE := Vector2(932, 550)
const PANEL_MARGIN := 12.0
const REEL_HEIGHT := 132.0

var _texture_provider: Callable = Callable()
var _model: Dictionary = {}
var _sequence: Array = []
var _contents: Array = []
var _texture_cache: Dictionary = {}
var _name_sizes: Dictionary = {}
var _elapsed_sec := 0.0
var _spin_complete := true
var _small_screen_mode := false
var _reduced_motion := false
var _panel_rect := Rect2()
var _reel_rect := Rect2()
var _showcase_rect := Rect2()
var _button: Counter.Tab
var _focus_scope: ModalFocusScope
var _reveal := 1.0


func _init() -> void:
	_build()


func configure(texture_provider: Callable, focus_scope: ModalFocusScope = null) -> void:
	_texture_provider = texture_provider
	_focus_scope = focus_scope


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_TRANSLATION_CHANGED:
		_name_sizes.clear()


func open(model: Dictionary) -> void:
	_name_sizes.clear()
	_model = model.duplicate(true)
	# The reel already owns the snapshot. Both lists only read its cards.
	_sequence = JsonCoerceScript._dictionary_array(_model.get("sequence", []), false)
	_contents = JsonCoerceScript._dictionary_array(_model.get("contents", []), false)
	_reduced_motion = bool(_model.get("reduce_motion", false))
	_elapsed_sec = float(_model.get("spin_duration_sec", 0.0)) if _reduced_motion else 0.0
	_spin_complete = _reduced_motion or float(_model.get("spin_duration_sec", 0.0)) <= 0.0
	_reveal = 1.0
	_warm_texture_cache()
	visible = true
	move_to_front()
	if _focus_scope != null:
		_focus_scope.push_scope(self, _button)
	else:
		_button.grab_focus()
	_update_button()
	_position_button()
	set_process(not _spin_complete)
	queue_redraw()


func close() -> void:
	if visible and _focus_scope != null:
		_focus_scope.pop_scope(self)
	visible = false
	_model = {}
	_texture_cache.clear()
	_name_sizes.clear()
	_sequence = []
	_contents = []
	_elapsed_sec = 0.0
	_spin_complete = true
	set_process(false)
	queue_redraw()


func set_small_screen_mode(enabled: bool) -> void:
	_small_screen_mode = enabled
	_position_button()
	queue_redraw()


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	if visible and enabled:
		finish_spin()


func finish_spin() -> void:
	if not _spin_complete and not _reduced_motion and is_inside_tree():
		create_tween().tween_method(_stamp, 0.0, 1.0, 0.46)
	_elapsed_sec = float(_model.get("spin_duration_sec", 0.0))
	_spin_complete = true
	set_process(false)
	_update_button()
	queue_redraw()


func _stamp(progress: float) -> void:
	_reveal = progress
	queue_redraw()


func _build() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_button = Counter.tab("Skip", _on_button_pressed, 1)
	_button.custom_minimum_size = Vector2(128, FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	add_child(_button)


func _process(delta: float) -> void:
	if _spin_complete or not visible:
		return
	_elapsed_sec += maxf(0.0, delta)
	if _elapsed_sec >= float(_model.get("spin_duration_sec", 0.0)):
		finish_spin()
	else:
		queue_redraw()


func _draw() -> void:
	if not visible or _model.is_empty():
		return
	_update_rects()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.68), true)
	Counter.Decision.draw_mat(self, _panel_rect)
	_draw_header()
	_draw_reel()
	_draw_result()
	_draw_showcase()
	_position_button()


func _draw_header() -> void:
	var title := str(_model.get("bag_display_name", "Collection bag"))
	draw_string(Counter.DISPLAY, _panel_rect.position + Vector2(26, 50), title, HORIZONTAL_ALIGNMENT_LEFT, _panel_rect.size.x - 196, 25, Counter.CREAM)
	if _spin_complete:
		var destination := "Stored at Home" if str(_model.get("product", "")).is_empty() else "Added to your collection"
		_draw_label(destination, _panel_rect.position + Vector2(27, 70), 14, Marquee.MINT)


func _draw_reel() -> void:
	draw_rect(_reel_rect, Marquee.NIGHT)
	draw_rect(_reel_rect.grow(-3), Counter.EDGE, false, 1)
	var progress := _spin_progress()
	var ease := 1.0 - pow(1.0 - progress, 3.0)
	var start_offset := _reel_rect.size.x * 1.22
	var offset := (1.0 - ease) * start_offset
	var card_width := 118.0
	var card_gap := float(_model.get("card_gap", BagOpenReelViewModel.CARD_GAP))
	var step := card_width + card_gap
	var landing_index := int(_model.get("landing_index", BagOpenReelViewModel.LANDING_INDEX))
	var center_x := _reel_rect.get_center().x
	for index in range(_sequence.size()):
		var x := center_x + (float(index - landing_index) * step) + offset - card_width * 0.5
		if x > _reel_rect.end.x - card_width - 4 or x < _reel_rect.position.x + 4:
			continue
		var rect := Rect2(Vector2(x, _reel_rect.position.y + 12.0), Vector2(card_width, _reel_rect.size.y - 24.0))
		_draw_item_card(_sequence[index] as Dictionary, rect, bool((_sequence[index] as Dictionary).get("landing", false)) and _spin_complete)
	# Brass pointers frame the winner without covering its art.
	for side in [-1, 1]:
		var y := _reel_rect.position.y if side == -1 else _reel_rect.end.y
		var point := Vector2(center_x, y)
		draw_colored_polygon(PackedVector2Array([point + Vector2(-12, 6 * side), point + Vector2(12, 6 * side), point - Vector2(0, 13 * side)]), Counter.GOLD)


func _draw_result() -> void:
	var area := Rect2(_panel_rect.position + Vector2(24, 244), Vector2(_panel_rect.size.x - 48, 74))
	area.position.y -= 7 * sin(PI * _reveal)
	draw_rect(area, Counter.PAPER)
	draw_rect(area.grow(-4), Counter.EDGE, false, 1)
	var stamp := Rect2(area.position + Vector2(12, 12), Vector2(124, 50))
	var dye := Counter.Ticket.GREEN if _spin_complete else Counter.Ticket.WINE
	draw_rect(stamp, dye)
	draw_rect(stamp.grow(-3), Counter.GOLD, false, 1)
	draw_string(Counter.DISPLAY, stamp.position + Vector2(0, 31), "Received" if _spin_complete else "Opening", HORIZONTAL_ALIGNMENT_CENTER, stamp.size.x, 18, Counter.CREAM)
	var title := str(_model.get("won_display_name", "Collection item")) if _spin_complete else "Breaking the seal…"
	var detail := str(_model.get("product_summary", ""))
	if detail.is_empty():
		detail = "%s  ·  %s" % [str(_model.get("won_rarity", "")).capitalize(), str(_model.get("won_condition", "")).capitalize()]
	var width := area.size.x - 170
	draw_string(Counter.DISPLAY, area.position + Vector2(154, 34), title, HORIZONTAL_ALIGNMENT_LEFT, width, 21, Counter.INK)
	draw_string(get_theme_default_font(), area.position + Vector2(155, 56), detail if _spin_complete else "Skip to see what’s inside.", HORIZONTAL_ALIGNMENT_LEFT, width, 14, Counter.INK)


func _draw_showcase() -> void:
	_draw_label(str(_model.get("contents_label", "Possible rewards")), _showcase_rect.position + Vector2(0, -12), 15, Counter.CREAM)
	draw_rect(_showcase_rect, Marquee.NIGHT, true)
	if _contents.is_empty():
		return
	var available := _showcase_rect.grow(-6)
	var columns := mini(_contents.size(), maxi(1, floori(available.size.x / 118)))
	var rows := ceili(float(_contents.size()) / columns)
	if available.size.y / rows < 90:
		columns = ceili(float(_contents.size()) / maxi(1, floori(available.size.y / 86)))
		rows = ceili(float(_contents.size()) / columns)
	var step := Vector2(minf(202, available.size.x / columns), minf(156, available.size.y / rows)).floor()
	var start := (available.get_center() - step * Vector2(columns, rows) * 0.5).floor()
	for index in _contents.size():
		var origin := start + Vector2(index % columns, index / columns) * step
		_draw_item_card(_contents[index], Rect2(origin, step).grow(-4), false, 13 if step.x >= 130 else 10)


func _draw_item_card(card: Dictionary, rect: Rect2, selected: bool, name_font_size: int = 9) -> void:
	var outline: Color = card.get("outline_color", VisualStyle.color("soft", VisualStyle.SOFT))
	var fill := Marquee.DECK
	if selected:
		fill = Counter.Ticket.BLUE.lerp(outline, 0.2)
	draw_rect(rect, fill, true)
	draw_rect(rect, Counter.CREAM if selected else Counter.EDGE, false, 2.0 if selected else 1.0)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4)), outline)
	if selected:
		draw_rect(rect.grow(-4), Counter.GOLD, false, 1)
	var texture := _texture(_card_icon_path(card))
	var side := minf(rect.size.x * 0.65, rect.size.y * 0.43)
	var icon_rect := Rect2(rect.position + Vector2((rect.size.x - side) * 0.5, 8.0), Vector2.ONE * side)
	if texture != null:
		draw_texture_rect(texture, icon_rect, false)
	else:
		draw_rect(icon_rect, Color(outline.r, outline.g, outline.b, 0.20), true)
		_draw_label(str(card.get("display_name", "?")).left(2).to_upper(), icon_rect.position + Vector2(5, icon_rect.size.y * 0.60), 14, outline)
	var tier := str(card.get("tier", "")).to_upper()
	var baseline := icon_rect.end.y + 11
	var point := 11 if rect.size.x > 122 else 9
	draw_string(get_theme_default_font(), Vector2(rect.position.x, baseline), tier, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, point, Color(outline).lerp(Counter.CREAM, 0.5))
	var title := str(card.get("display_name", "Item"))
	var width := rect.size.x - 8
	var font := get_theme_default_font()
	var height := rect.end.y - baseline - 4
	var key := [font, title, width, height, name_font_size]
	var fitted: int = _name_sizes.get(key, 0)
	if fitted == 0:
		fitted = name_font_size
		while fitted > 8 and font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, width, fitted).y > height:
			fitted -= 1
		_name_sizes[key] = fitted
	draw_multiline_string(font, Vector2(rect.position.x + 4, baseline + font.get_ascent(fitted) + 2), title, HORIZONTAL_ALIGNMENT_CENTER, width, fitted, 2, Counter.CREAM)


func _update_rects() -> void:
	var available := Vector2(maxf(1.0, size.x - PANEL_MARGIN * 2.0), maxf(1.0, size.y - PANEL_MARGIN * 2.0))
	var panel_size := Vector2(minf(PANEL_SIZE.x, available.x), minf(PANEL_SIZE.y, available.y))
	_panel_rect = Rect2((size - panel_size) * 0.5, panel_size)
	_reel_rect = Rect2(_panel_rect.position + Vector2(24, 92), Vector2(_panel_rect.size.x - 48, REEL_HEIGHT))
	_showcase_rect = Rect2(_panel_rect.position + Vector2(24, 358), Vector2(_panel_rect.size.x - 48, maxf(132.0, _panel_rect.end.y - (_panel_rect.position.y + 358) - 24.0)))


func _position_button() -> void:
	if _button == null:
		return
	_update_rects()
	_button.position = _panel_rect.position + Vector2(_panel_rect.size.x - 154.0, 24.0)
	_button.size = Vector2(128.0, FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT)


func _spin_progress() -> float:
	var duration := float(_model.get("spin_duration_sec", 0.0))
	if _spin_complete or duration <= 0.0:
		return 1.0
	return clampf(_elapsed_sec / duration, 0.0, 1.0)


func _on_button_pressed() -> void:
	if not _spin_complete:
		finish_spin()
	else:
		close_requested.emit()


func _gui_input(event: InputEvent) -> void:
	if not visible or _spin_complete or not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		finish_spin()
		accept_event()


func _update_button() -> void:
	if _button != null:
		_button.text = "Continue" if _spin_complete else "Skip"
		_button.accessibility_name = _button.text


func _card_icon_path(card: Dictionary) -> String:
	return ItemIconArt.path(str(card.get("asset_path", "")))


func _warm_texture_cache() -> void:
	_texture_cache.clear()
	for card_value in _sequence:
		var path := _card_icon_path(card_value)
		if not path.is_empty() and not _texture_cache.has(path):
			_texture_cache[path] = _texture(path)
	for card_value in _contents:
		var path := _card_icon_path(card_value)
		if not path.is_empty() and not _texture_cache.has(path):
			_texture_cache[path] = _texture(path)


func _texture(path: String) -> Texture2D:
	var clean_path := path.strip_edges()
	if clean_path.is_empty():
		return null
	if _texture_cache.has(clean_path):
		return _texture_cache[clean_path] as Texture2D
	if _texture_provider.is_valid():
		var provided: Variant = _texture_provider.call(clean_path)
		return provided as Texture2D if provided is Texture2D else null
	var loaded: Variant = load(clean_path)
	return loaded as Texture2D if loaded is Texture2D else null


func _draw_label(text: String, pos: Vector2, font_size: int, color: Color) -> void:
	draw_string(get_theme_default_font(), pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.70))
	draw_string(get_theme_default_font(), pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
