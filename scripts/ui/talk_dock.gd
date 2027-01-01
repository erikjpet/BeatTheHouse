class_name TalkDock
extends Control

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

signal choice_requested(event_id: String, choice_id: String)
signal occupied_rect_changed(rect: Rect2)
signal conversation_active_changed(active: bool)
signal body_reveal_completed

const COLLAPSED_SIZE := Vector2(420, 58)
const EXPANDED_PANEL_WIDTH := 400.0
const SINGLE_CHOICE_PANEL_WIDTH := 360.0
const EXPANDED_PANEL_BASE_HEIGHT := 160.0
const EXPANDED_PANEL_EXTRA_BODY_LINE_HEIGHT := 23.0
const SMALL_SCREEN_PANEL_WIDTH := 176.0
const SMALL_SCREEN_PORTRAIT_SIZE := Vector2(64, 128)
const EXPANDED_PORTRAIT_SIZE := Vector2(170, 250)
const VIEWPORT_MARGIN := Vector2(18, 18)
const LAYOUT_SIDE_HYSTERESIS := 12.0
const CHOICE_TEXT_HORIZONTAL_PADDING := 24.0
const CHOICE_TEXT_VERTICAL_PADDING := 10.0
const CHOICE_ICON_FOOTPRINT := 34.0
const CHOICE_LINE_SPACING := 3.0
const MAX_CHOICES := 4
const IGNORE_PENALTY_HEAT := 5
const NEUTRAL_CLOSE_CHOICE_ID := "__close_dialogue_without_effect"
const PRESENTATION_Z_INDEX := 100
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")


class PortraitModel:
	extends Control

	const PortraitTableGameVisualsScript := preload("res://scripts/games/table_game_visuals.gd")
	const Wardrobe := preload("res://scripts/ui/character_wardrobe.gd")
	const ANIMATION_REDRAW_INTERVAL := 1.0 / 60.0

	var speaker: Dictionary = {}
	var speaker_key := ""
	var animation_clock := 0.0
	var animation_redraw_elapsed := 0.0
	var animation_redraw_count := 0
	var animation_active := false
	var reduce_motion := false
	var ink := PaintLayers.new()

	func _ready() -> void:
		set_process(false)

	func set_speaker(next_speaker: Dictionary) -> void:
		var key := JSON.stringify(next_speaker)
		if key == speaker_key:
			return
		speaker_key = key
		speaker = next_speaker.duplicate(true)
		queue_redraw()

	func set_animation_active(active: bool) -> void:
		animation_active = active and not reduce_motion
		set_process(animation_active)
		if animation_active:
			queue_redraw()

	func set_reduce_motion(enabled: bool) -> void:
		reduce_motion = enabled
		set_animation_active(animation_active and not reduce_motion)
		queue_redraw()

	func _process(delta: float) -> void:
		if not animation_active:
			return
		animation_clock = fposmod(animation_clock + delta, 120.0)
		animation_redraw_elapsed += delta
		if animation_redraw_elapsed + 0.0001 < ANIMATION_REDRAW_INTERVAL:
			return
		animation_redraw_elapsed = fposmod(maxf(animation_redraw_elapsed - ANIMATION_REDRAW_INTERVAL, 0.0), ANIMATION_REDRAW_INTERVAL)
		animation_redraw_count += 1
		queue_redraw()

	func _draw() -> void:
		ink.begin(self, Rect2(Vector2.ZERO, size))
		if TalkDock.is_matchbook_speaker(speaker):
			_draw_matchbook()
			ink.finish()
			return
		if speaker.get("delivery") == "phone":
			_draw_phone()
			ink.finish()
			return
		if speaker.get("delivery") == "note":
			_draw_note()
			ink.finish()
			return
		var portrait_count := clampi(int(speaker.get("portrait_count", 1)), 1, 3)
		if portrait_count > 1:
			_draw_speaker_group(portrait_count)
		elif str(speaker.get("presentation", "")) == "faceless_silhouette":
			_draw_faceless_silhouette()
		else:
			_draw_visible_speaker()
		ink.finish()

	func _draw_phone() -> void:
		var unit := minf(size.x / 56.0, size.y / 84.0)
		var tilt := 0.0 if reduce_motion else sin(animation_clock * 2.0) * 0.025
		ink.draw_set_transform(size * 0.5, 0.08 + tilt, Vector2.ONE * unit)
		ink.draw_rect(Rect2(-21, -36, 42, 74), Color("#161322"))
		ink.draw_rect(Rect2(-19, -34, 38, 70), Color("#58516a"))
		ink.draw_rect(Rect2(-17, -32, 34, 66), Color("#20202f"))
		ink.draw_rect(Rect2(-7, -30, 14, 2), Color("#9291a8"))
		ink.draw_rect(Rect2(-15, -25, 30, 29), Color("#083a41"))
		for i in 9:
			var h := 3.0 + absf(sin(i * 1.7 + animation_clock * 4.0)) * (11.0 - absf(i - 4))
			ink.draw_rect(Rect2(-13 + i * 3, -10 - h * 0.5, 2, h), Color("#6df4bf"))
		for i in 12:
			ink.draw_rect(Rect2(-13 + (i % 3) * 9, 9 + floori(i / 3.0) * 6, 7, 4), Color("#baafb6"))
		ink.draw_set_transform(Vector2.ZERO)


	func _draw_note() -> void:
		var unit := minf(size.x / 58.0, size.y / 84.0)
		var tilt := 0.0 if reduce_motion else sin(animation_clock * 1.6) * 0.012
		ink.draw_set_transform(size * 0.5, -0.09 + tilt, Vector2.ONE * unit)
		ink.draw_rect(Rect2(-21, -28, 46, 62), Color("#221a28"))
		ink.draw_rect(Rect2(-23, -31, 46, 62), Color("#ffe6b6"))
		ink.draw_rect(Rect2(-8, -36, 16, 9), Color("#c5a776"))
		ink.draw_rect(Rect2(-18, -19, 28, 3), Color("#a53f42"))
		for i in 6:
			ink.draw_rect(Rect2(-18, -10 + i * 5, [34, 32, 24, 35, 28, 16][i], 1.5), Color("#514052"))
		ink.draw_rect(Rect2(2, 22, 15, 2), Color("#a53f42"))
		ink.draw_set_transform(Vector2.ZERO)


	# Rourke is elsewhere. Show what he sent, open, with one match missing.
	func _draw_matchbook() -> void:
		var unit := minf(size.x / 56.0, size.y / 84.0)
		var sway := 0.0 if reduce_motion else sin(animation_clock * 1.7)
		var center := Vector2(size.x * 0.5, size.y - (36.0 - sway * 0.8) * unit)
		ink.draw_set_transform(center, -0.07 + sway * 0.012, Vector2.ONE * unit)
		var outline := Color("#17151f")
		var red := Color("#a3222f")
		var gold := Color("#d9ab4e")
		ink.draw_rect(Rect2(-21, -43, 42, 74), outline)
		ink.draw_rect(Rect2(-19, -41, 38, 70), red)
		ink.draw_rect(Rect2(-19, -41, 38, 33), Color("#f1e3c4"))
		ink.draw_rect(Rect2(-19, -10, 38, 2), Color("#cfad7c"))
		ink.draw_rect(Rect2(-18, -8, 36, 17), Color("#39232a"))
		for line in 4:
			ink.draw_rect(Rect2(-14, -35 + line * 6, [27, 24, 28, 9][line], 1.5), Color("#4a3b45"))
		for stick in 6:
			var x := -15.0 + stick * 5.4
			if stick == 4:
				ink.draw_rect(Rect2(x, 6, 3, 4), Color("#dcc08c"))
				continue
			ink.draw_rect(Rect2(x, -7, 3, 20), Color("#dcc08c"))
			ink.draw_rect(Rect2(x - 0.5, -7, 4, 5), Color("#df4140"))
			ink.draw_rect(Rect2(x, -7, 2, 1), Color("#ff9870"))
		ink.draw_rect(Rect2(-19, 9, 38, 20), red)
		ink.draw_rect(Rect2(-19, 9, 38, 2), Color("#cf3b46"))
		ink.draw_rect(Rect2(-19, 24, 38, 3), Color("#3a2a30"))
		ink.draw_colored_polygon(PackedVector2Array([
			Vector2(-7, 21), Vector2(-8, 13), Vector2(-3.5, 17), Vector2(0, 12),
			Vector2(3.5, 17), Vector2(8, 13), Vector2(7, 21),
		]), gold)
		ink.draw_rect(Rect2(-4, 25, 8, 1), Color("#c0afa1"))
		ink.draw_set_transform(Vector2.ZERO)

	func _draw_visible_speaker() -> void:
		var members: Array = speaker.get("members", []) if typeof(speaker.get("members", [])) == TYPE_ARRAY else []
		var member: Dictionary = members[0] if not members.is_empty() and typeof(members[0]) == TYPE_DICTIONARY else {}
		var style := _visible_style(animation_clock, member)
		var character_scale := clampf(minf(size.x / 98.0, size.y / 150.0) * 0.92, 0.92, 2.6)
		character_scale *= _member_scale(member)
		var speech_bob := sin(animation_clock * 3.1) * 1.15 * character_scale
		PortraitTableGameVisualsScript._draw_table_character(ink, style, Vector2(size.x * 0.5, size.y + 18.0 + speech_bob), character_scale, animation_clock)

	func _draw_speaker_group(portrait_count: int) -> void:
		var faceless := str(speaker.get("presentation", "")) == "faceless_silhouette"
		var members: Array = speaker.get("members", []) if typeof(speaker.get("members", [])) == TYPE_ARRAY else []
		var base_scale := clampf(minf(size.x / 98.0, size.y / 150.0) * 0.68, 0.82, 1.9)
		var back_scale := base_scale * 0.82
		if portrait_count >= 2:
			var left_member: Dictionary = members[1] if members.size() > 1 and typeof(members[1]) == TYPE_DICTIONARY else {}
			_draw_group_member(Vector2(size.x * 0.31, size.y + 8.0), back_scale * _member_scale(left_member), animation_clock + 0.7, faceless, left_member)
		if portrait_count >= 3:
			var right_member: Dictionary = members[2] if members.size() > 2 and typeof(members[2]) == TYPE_DICTIONARY else {}
			_draw_group_member(Vector2(size.x * 0.69, size.y + 8.0), back_scale * _member_scale(right_member), animation_clock + 1.4, faceless, right_member)
		var lead_member: Dictionary = members[0] if not members.is_empty() and typeof(members[0]) == TYPE_DICTIONARY else {}
		_draw_group_member(Vector2(size.x * 0.5, size.y + 20.0), base_scale * _member_scale(lead_member), animation_clock, faceless, lead_member)

	func _draw_group_member(anchor: Vector2, character_scale: float, phase: float, faceless: bool, member: Dictionary = {}) -> void:
		var idle_bob := 0.0 if reduce_motion else sin(phase * 2.1) * 1.2 * character_scale
		var style := _faceless_style(phase) if faceless else _visible_style(phase, member)
		PortraitTableGameVisualsScript._draw_table_character(
			ink,
			style,
			anchor + Vector2(0.0, idle_bob),
			character_scale,
			phase
		)

	func _draw_faceless_silhouette() -> void:
		var character_scale := clampf(minf(size.x / 98.0, size.y / 150.0) * 0.92, 0.92, 2.6)
		var idle_bob := 0.0 if reduce_motion else sin(animation_clock * 2.1) * 1.2 * character_scale
		PortraitTableGameVisualsScript._draw_table_character(ink, _faceless_style(animation_clock), Vector2(size.x * 0.5, size.y + 18.0 + idle_bob), character_scale, animation_clock)

	func _faceless_style(phase: float) -> Dictionary:
		var shadow := VisualStyle.color("shadow")
		return {
			"name": "",
			"skin": shadow,
			"hair": shadow,
			"jacket": shadow,
			"accent": VisualStyle.role("disabled"),
			"role": str(speaker.get("role", "stranger")),
			"pose": "watching" if fposmod(phase, 2.8) > 1.9 else "speaking",
			"eye_offset": 0.0,
			"blink": false,
			"holding_card": false,
			"silhouette": str(speaker.get("silhouette", "featureless")),
			"faceless": true,
		}

	func _visible_style(phase: float, member: Dictionary = {}) -> Dictionary:
		var cycle := fposmod(phase, 4.2) / 4.2
		var model: Dictionary = member.get("model", {}) if typeof(member.get("model", {})) == TYPE_DICTIONARY else {}
		return {
			"name": "",
			"identity": Wardrobe.identity(member, speaker),
			"skin": _model_color(model, "skin_color", VisualStyle.PORTRAIT_SKIN),
			"hair": _model_color(model, "hair_color", _speaker_color("hair_color", VisualStyle.SHADOW)),
			"jacket": _model_color(model, "jacket_color", _speaker_color("jacket_color", VisualStyle.BLUE)),
			"accent": _model_color(model, "accent_color", VisualStyle.CYAN_2),
			"role": str(member.get("role", speaker.get("role", "staff"))),
			"pose": "watching" if fposmod(phase, 2.8) > 1.9 else "speaking",
			"eye_offset": sin(phase * 0.72) * 0.55,
			"blink": cycle > 0.92 and cycle < 0.975,
			"holding_card": false,
			"silhouette": str(model.get("silhouette", speaker.get("silhouette", "coat"))),
			"pattern": str(model.get("pattern", "")),
			"pattern_color": Color.from_string(str(model.get("pattern_color", "")), Color("#c9973f")),
		}

	func _speaker_color(field: String, fallback: Color) -> Color:
		var text := str(speaker.get(field, "")).strip_edges()
		if text.is_empty():
			return fallback
		return Color(text)

	func _model_color(model: Dictionary, field: String, fallback: Color) -> Color:
		var text := str(model.get(field, "")).strip_edges()
		return Color(text) if not text.is_empty() else fallback

	func _member_scale(member: Dictionary) -> float:
		var model: Dictionary = member.get("model", {}) if typeof(member.get("model", {})) == TYPE_DICTIONARY else {}
		return clampf(float(model.get("scale", 1.0)), 0.75, 1.25)


class ResponseIcon:
	extends Control

	const ICON_SIZE := Vector2(26, 26)

	var kind := "talk"

	func _init(icon_kind: String = "talk") -> void:
		kind = icon_kind
		custom_minimum_size = ICON_SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := size * 0.5
		var color := _icon_color()
		draw_circle(center, 11.0, Color(color, 0.15))
		draw_arc(center, 10.0, 0.0, TAU, 20, color, 1.5, true)
		match kind:
			"leave":
				draw_line(center + Vector2(-5, 0), center + Vector2(5, 0), color, 2.0)
				draw_line(center + Vector2(2, -4), center + Vector2(6, 0), color, 2.0)
				draw_line(center + Vector2(2, 4), center + Vector2(6, 0), color, 2.0)
			"route":
				draw_line(center + Vector2(-6, 5), center + Vector2(-2, -4), color, 2.0)
				draw_line(center + Vector2(-2, -4), center + Vector2(5, 3), color, 2.0)
				draw_circle(center + Vector2(-6, 5), 2.0, color)
				draw_circle(center + Vector2(5, 3), 2.0, color)
			"cash_gain", "cash_cost":
				draw_line(center + Vector2(-4, -5), center + Vector2(3, -5), color, 1.5)
				draw_line(center + Vector2(-4, -5), center + Vector2(-4, 0), color, 1.5)
				draw_line(center + Vector2(-4, 0), center + Vector2(3, 0), color, 1.5)
				draw_line(center + Vector2(3, 0), center + Vector2(3, 5), color, 1.5)
				draw_line(center + Vector2(3, 5), center + Vector2(-4, 5), color, 1.5)
				draw_line(center + Vector2(-1, -7), center + Vector2(-1, 7), color, 1.0)
				draw_line(center + Vector2(4, -5), center + Vector2(4, 4), color, 1.5)
				draw_line(center + Vector2(1, -2 if kind == "cash_gain" else 4), center + Vector2(7, -2 if kind == "cash_gain" else 4), color, 1.5)
			"heat_up", "heat_down":
				var direction := -1.0 if kind == "heat_up" else 1.0
				draw_line(center + Vector2(0, 6 * direction), center + Vector2(0, -5 * direction), color, 2.0)
				draw_line(center + Vector2(-4, -1 * direction), center + Vector2(0, -5 * direction), color, 2.0)
				draw_line(center + Vector2(4, -1 * direction), center + Vector2(0, -5 * direction), color, 2.0)
			"uncertain":
				draw_arc(center + Vector2(0, -2), 5.0, PI, TAU, 10, color, 1.8, true)
				draw_line(center + Vector2(5, -2), center + Vector2(0, 3), color, 1.8)
				draw_line(center + Vector2(0, 3), center + Vector2(0, 5), color, 1.8)
				draw_circle(center + Vector2(0, 8), 1.2, color)
			"luck":
				draw_line(center + Vector2(-7, 0), center + Vector2(7, 0), color, 2.0)
				draw_line(center + Vector2(0, -7), center + Vector2(0, 7), color, 2.0)
				draw_line(center + Vector2(-4, -4), center + Vector2(4, 4), color, 1.0)
				draw_line(center + Vector2(4, -4), center + Vector2(-4, 4), color, 1.0)
			"item":
				draw_rect(Rect2(center + Vector2(-6, -4), Vector2(12, 9)), Color(color, 0.35), true)
				draw_rect(Rect2(center + Vector2(-6, -4), Vector2(12, 9)), color, false, 1.5)
				draw_line(center + Vector2(-2, -4), center + Vector2(-2, -7), color, 1.5)
				draw_line(center + Vector2(-2, -7), center + Vector2(3, -7), color, 1.5)
				draw_line(center + Vector2(3, -7), center + Vector2(3, -4), color, 1.5)
			_:
				draw_circle(center + Vector2(-4, -1), 1.5, color)
				draw_circle(center + Vector2(0, -1), 1.5, color)
				draw_circle(center + Vector2(4, -1), 1.5, color)

	func _icon_color() -> Color:
		match kind:
			"cash_gain", "heat_down", "luck":
				return VisualStyle.CYAN
			"cash_cost", "heat_up":
				return VisualStyle.PINK_2
			"uncertain":
				return VisualStyle.YELLOW
			_:
				return VisualStyle.SOFT
var entry: Dictionary = {}
var _reserve_inputs: Array = []
var _reserved_rect := Rect2()
var option: Dictionary = {}:
	set(value):
		option = value
		# Includes restored conversations and changes to a live quote.
		_reserve_inputs.clear()
var queue_count: int = 0
var expanded := false
var armed_choice_id := ""
var reduce_motion := false
var small_screen_mode := false
var conversation_active := false
var full_body_text := ""
var reveal_elapsed := 0.0
var typewriter_active := false
var last_occupied_rect := Rect2()
var avoid_global_rect := Rect2()
var protected_global_rects: Array[Rect2] = []
var reserved_body_line_count := 1
var reserved_choice_grid_height := 0.0
var locked_layout_side := "left"
var locked_layout_vertical := "bottom"
var layout_boundary_key := ""
var layout_side_change_count := 0
var layout_position_change_count := 0
var entry_open_input_frame := -1
var attention_tweens: Array[Tween] = []

var panel: PanelContainer
var stack: VBoxContainer
var collapsed_button: Button
var collapse_button: Button
var header_row: HBoxContainer
var portrait_panel: Control
var portrait_model: PortraitModel
var speaker_name_plate: PanelContainer
var speaker_label: Label
var summary_label: Label
var body_label: Label
var sell_quote_row: HBoxContainer
var sell_quote_amount: Label
var sell_quote_change: Label
var sell_quote_delta := 0
var package_terms_scroll: ScrollContainer
var package_terms_content: VBoxContainer
var package_terms_label: Label
var choice_list: GridContainer
var urgency_bar: ProgressBar
var badge_label: Label
var urgency_label: Label
var outside_press := Control.new()
var outside_click := preload("res://scripts/ui/table_click.gd").new()
var vendor_controls_key := ""
var rendered_response_icon_kinds: Array[String] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = PRESENTATION_Z_INDEX
	visible = false
	_build()
	_position_panel()
	set_process(false)


func _process(delta: float) -> void:
	if not typewriter_active or body_label == null:
		set_process(false)
		return
	reveal_elapsed += delta * VisualStyle.TYPEWRITER_CHARACTERS_PER_SECOND
	body_label.visible_characters = mini(full_body_text.length(), maxi(1, int(floor(reveal_elapsed))))
	if body_label.visible_characters >= full_body_text.length():
		_complete_body_reveal()


func _input(event: InputEvent) -> void:
	var canceled_touch := event is InputEventScreenTouch and (event as InputEventScreenTouch).canceled
	var canceled_mouse := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).canceled
	if not canceled_touch and not canceled_mouse:
		return
	if package_terms_scroll == null or not package_terms_scroll.is_visible_in_tree():
		return
	for response in choice_list.get_children():
		for child in response.get_children():
			if child is Button:
				child.set_meta("package_touch_cancelled", true)


func _outside_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		outside_click.completed(event)
		return
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	outside_press.accept_event()
	var outside := not occupied_global_rect().has_point(outside_press.get_global_transform()*event.position)
	if outside_click.completed(event,"back" if outside else ""):
		var choice := str(option.get("background_choice",""))
		if not choice.is_empty(): choice_requested.emit(str(option.id),choice)


func set_entry(next_entry: Dictionary, next_option: Dictionary, next_queue_count: int) -> void:
	var normalized_queue_count := maxi(0, next_queue_count)
	if visible and normalized_queue_count == queue_count and next_entry == entry and next_option == option:
		return
	var same_offer_page: bool = visible and next_option.get("id","")=="vince_swap_offer" and option.get("id","")=="vince_swap_offer" and _offer_page(next_entry)==_offer_page(entry)
	var previous_sell_price := int(option.get("sell_price", 0))
	var next_sell_price := int(next_option.get("sell_price", 0))
	var same_sell_quote := same_offer_page and previous_sell_price > 0 and next_sell_price > 0
	var quote_only_refresh: bool = same_sell_quote and next_entry == entry and next_queue_count == queue_count \
		and next_option.get("summary") == option.get("summary")
	if not same_sell_quote:
		sell_quote_delta = 0
	elif next_sell_price != previous_sell_price:
		sell_quote_delta = next_sell_price - previous_sell_price
	entry = next_entry.duplicate(true)
	option = next_option.duplicate(true)
	if quote_only_refresh:
		_render_sell_quote()
		_render_choices()
		_position_panel()
		return
	outside_press.visible = not str(option.get("background_choice","")).is_empty()
	queue_count = normalized_queue_count
	if entry.is_empty() or option.is_empty():
		clear_entry()
		return
	expanded = true
	armed_choice_id = ""
	if not same_offer_page: entry_open_input_frame = Engine.get_process_frames()
	visible = true
	conversation_active = true
	# Pal controls tutorial clock suspension.
	conversation_active_changed.emit(true)
	_render()
	_play_attention_animation()


func _offer_page(offer: Dictionary) -> Array:
	var c: Dictionary = offer.get("context",{})
	return [c.get("id",""),c.get("side",""),c.get("page",""),c.get("pile",[]),c.get("offer_style","")]


func clear_entry() -> void:
	sell_quote_delta = 0
	vendor_controls_key = ""
	outside_click.reset()
	entry = {}
	option = {}
	queue_count = 0
	expanded = false
	armed_choice_id = ""
	entry_open_input_frame = -1
	visible = false
	if conversation_active:
		conversation_active = false
		conversation_active_changed.emit(false)
	if portrait_model != null:
		portrait_model.set_animation_active(false)
	if choice_list != null:
		FoundationWidgets.clear(choice_list)
	full_body_text = ""
	if package_terms_scroll != null:
		package_terms_scroll.visible = false
		package_terms_scroll.scroll_vertical = 0
		package_terms_label.text = ""
	typewriter_active = false
	set_process(false)
	_notify_occupied_rect_changed()


func handle_hotkey(event: InputEvent) -> bool:
	if not visible or not expanded:
		return false
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return false
	var index := -1
	match key_event.keycode:
		KEY_1:
			index = 0
		KEY_2:
			index = 1
		KEY_3:
			index = 2
		KEY_4:
			index = 3
		_:
			return false
	var choices := _choices()
	if index < 0 or index >= choices.size():
		return false
	var choice: Dictionary = choices[index]
	_choose(str(choice.get("id", "")), choice)
	return true


func current_snapshot() -> Dictionary:
	var timing: Dictionary = entry.get("timing", {}) if typeof(entry.get("timing", {})) == TYPE_DICTIONARY else {}
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var portrait_speaker: Dictionary = portrait_model.speaker if portrait_model != null else {}
	var portrait_members: Array = portrait_speaker.get("members", []) if typeof(portrait_speaker.get("members", [])) == TYPE_ARRAY else []
	var character_ids: Array = []
	var character_names: Array = []
	var choice_ids: Array = []
	for choice_value in _choices():
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice_id := str((choice_value as Dictionary).get("id", "")).strip_edges()
		if not choice_id.is_empty():
			choice_ids.append(choice_id)
	for member_value in portrait_members:
		if typeof(member_value) != TYPE_DICTIONARY:
			continue
		var member: Dictionary = member_value
		character_ids.append(str(member.get("character_id", "")))
		character_names.append(str(member.get("display_name", "")))
	return {
		"visible": visible,
		"expanded": expanded,
		"event_id": str(entry.get("event_id", "")),
		"speaker": _speaker_name(),
		"speaker_text": speaker_label.text if speaker_label != null else "",
		"speaker_label_visible": speaker_label != null and speaker_label.is_visible_in_tree(),
		"summary": str(option.get("summary", "")),
		"queue_count": queue_count,
		"choice_count": _choices().size(),
		"choice_ids": choice_ids,
		"choice_button_height": _rendered_choice_button_height(),
		"ignore_penalty_heat": maxi(0, int(context.get("ignore_penalty_heat", IGNORE_PENALTY_HEAT))),
		"anchored_bottom_left": locked_layout_side == "left",
		"anchored_bottom": _layout_is_bottom_anchored(),
		"portrait_outer_edge": _portrait_is_on_outer_edge(),
		"presentation": "environment_overlay",
		"z_index": z_index,
		"choice_effects_visible": false,
		"response_icon_kinds": rendered_response_icon_kinds.duplicate(),
		"portrait_animation_active": portrait_model.animation_active if portrait_model != null else false,
		"portrait_animation_redraw_count": portrait_model.animation_redraw_count if portrait_model != null else 0,
		"portrait_renderer": "animated_character_model",
		"portrait_presentation": str(portrait_model.speaker.get("presentation", "")) if portrait_model != null else "",
		"portrait_count": clampi(int(portrait_model.speaker.get("portrait_count", 1)), 1, 3) if portrait_model != null else 0,
		"character_pool_id": str(portrait_speaker.get("character_pool_id", "")),
		"character_ids": character_ids,
		"character_names": character_names,
		"speaking_character_id": str(portrait_speaker.get("speaking_character_id", "")),
		"speaking_character_name": str(portrait_speaker.get("speaking_character_name", "")),
		"speaking_character_title": str(portrait_speaker.get("speaking_character_title", "")),
		"voice_line_key": str(portrait_speaker.get("voice_line_key", "")),
		"voice_line": str(portrait_speaker.get("voice_line", "")),
		"character_encounter": (portrait_speaker.get("encounter", {}) as Dictionary).duplicate(true) if typeof(portrait_speaker.get("encounter", {})) == TYPE_DICTIONARY else {},
		"name_plate": speaker_name_plate != null,
		"topic": summary_label.text if summary_label != null else "",
		"topic_visible": summary_label != null and summary_label.is_visible_in_tree(),
		"typewriter_active": typewriter_active,
		"visible_characters": body_label.visible_characters if body_label != null else -1,
		"body_character_count": full_body_text.length(),
		"body_line_count": body_label.get_line_count() if body_label != null else 0,
		"body_visible_line_count": body_label.get_visible_line_count() if body_label != null else 0,
		"body_text_clipped": body_label != null and body_label.get_line_count() > body_label.get_visible_line_count(),
		"package_terms_visible": package_terms_scroll != null and package_terms_scroll.is_visible_in_tree(),
		"package_terms_text": package_terms_label.text if package_terms_label != null else "",
		"package_terms_scroll": package_terms_scroll.scroll_vertical if package_terms_scroll != null else 0,
		"package_terms_rect": package_terms_scroll.get_global_rect() if package_terms_scroll != null else Rect2(),
		"urgency_bar_visible": urgency_bar != null and urgency_bar.is_visible_in_tree(),
		"click_to_skip": true,
		"reduce_motion": reduce_motion,
		"timing": timing.duplicate(true),
		"panel_rect": panel.get_global_rect() if panel != null else Rect2(),
		"portrait_rect": portrait_panel.get_global_rect() if portrait_panel != null and portrait_panel.visible else Rect2(),
		"occupied_rect": occupied_global_rect(),
		"environment_reserved_rect": environment_reserved_global_rect(),
		"avoid_rect": avoid_global_rect,
		"layout_side": locked_layout_side,
		"layout_vertical": locked_layout_vertical,
		"layout_boundary_key": layout_boundary_key,
		"layout_side_change_count": layout_side_change_count,
		"layout_position_change_count": layout_position_change_count,
		"screen_rect": get_global_rect(),
	}


# Preserve the attention tween across lifecycle changes.
func attention_tween_lifecycle_snapshot() -> Array:
	_prune_attention_tweens()
	return attention_tweens.duplicate()


func restore_attention_tween_lifecycle_snapshot(snapshot: Array) -> void:
	_prune_attention_tweens()
	for tween in attention_tweens:
		if tween != null and tween.is_valid() and not snapshot.has(tween):
			tween.kill()
	attention_tweens.clear()
	for tween_value in snapshot:
		if tween_value is Tween and (tween_value as Tween).is_valid():
			attention_tweens.append(tween_value as Tween)


func _prune_attention_tweens() -> void:
	for index in range(attention_tweens.size() - 1, -1, -1):
		var tween := attention_tweens[index]
		if tween == null or not tween.is_valid():
			attention_tweens.remove_at(index)


func occupied_global_rect() -> Rect2:
	if not visible or panel == null:
		return Rect2()
	var occupied := panel.get_global_rect()
	if expanded and portrait_panel != null and portrait_panel.visible:
		occupied = occupied.merge(portrait_panel.get_global_rect())
	return occupied


func environment_reserved_global_rect() -> Rect2:
	if not is_inside_tree():
		return Rect2()
	# The map and coach ask for the same reservation as the camera moves.
	# Rourke and package offers also depend on live child minimum sizes.
	var inputs := [size, small_screen_mode, locked_layout_side, expanded,
		armed_choice_id, reserved_choice_grid_height, reserved_body_line_count]
	if inputs != _reserve_inputs:
		var layout := _expanded_layout_rects(true)
		_reserved_rect = layout.portrait_rect.merge(layout.panel_rect)
		_reserve_inputs = inputs if not _is_rourke_message() and _package_offer_terms().is_empty() else []
	return _local_rect_global_aabb(_reserved_rect)


func set_reduce_motion(enabled: bool) -> void:
	reduce_motion = enabled
	if reduce_motion:
		_complete_body_reveal()
		_settle_attention_animation()
	if portrait_model != null:
		portrait_model.set_reduce_motion(enabled)
		portrait_model.set_animation_active(visible and expanded)


func set_avoid_global_rect(next_rect: Rect2, boundary_key: String = "", focus_x_hint: float = -1.0, next_protected_rects: Array = []) -> void:
	var clean_boundary_key := boundary_key.strip_edges()
	var clean_protected: Array[Rect2] = []
	for rect_value in next_protected_rects:
		if rect_value is Rect2 and (rect_value as Rect2).has_area():
			clean_protected.append(rect_value as Rect2)
	var protected_changed := clean_protected != protected_global_rects
	var boundary_changed := clean_boundary_key.is_empty() or clean_boundary_key != layout_boundary_key or protected_changed
	avoid_global_rect = next_rect
	protected_global_rects = clean_protected
	if not boundary_changed:
		return
	if not clean_boundary_key.is_empty():
		layout_boundary_key = clean_boundary_key
	var placement := _best_protected_layout(_side_for_new_boundary(next_rect, focus_x_hint))
	var next_side := str(placement.get("side", locked_layout_side))
	var next_vertical := "bottom"
	if next_side != locked_layout_side or next_vertical != locked_layout_vertical:
		if next_side != locked_layout_side:
			layout_side_change_count += 1
		locked_layout_side = next_side
		locked_layout_vertical = next_vertical
		_position_panel()


func _best_protected_layout(preferred_side: String) -> Dictionary:
	var other_side := "right" if preferred_side == "left" else "left"
	var candidates := [
		{"side": preferred_side, "vertical": "bottom"},
		{"side": other_side, "vertical": "bottom"},
	]
	var best: Dictionary = candidates[0]
	var best_score := INF
	var best_focus_overlap := INF
	var best_side_penalty := 2
	for candidate_value in candidates:
		var candidate: Dictionary = candidate_value
		var layout := _expanded_layout_rects_for(str(candidate.get("side", "left")), str(candidate.get("vertical", "bottom")), true)
		var footprint := _local_rect_global_aabb((layout.get("portrait_rect", Rect2()) as Rect2).merge(layout.get("panel_rect", Rect2()) as Rect2))
		var focus_overlap := 0.0
		if avoid_global_rect.has_area() and footprint.intersects(avoid_global_rect):
			focus_overlap = footprint.intersection(avoid_global_rect).get_area()
		var score := 0.0
		for protected_rect in protected_global_rects:
			if footprint.intersects(protected_rect):
				score += footprint.intersection(protected_rect).get_area()
		var side_penalty := 0 if str(candidate.get("side", "left")) == preferred_side else 1
		var better := score < best_score
		if avoid_global_rect.has_area():
			better = focus_overlap < best_focus_overlap \
				or (is_equal_approx(focus_overlap, best_focus_overlap) and side_penalty < best_side_penalty) \
				or (is_equal_approx(focus_overlap, best_focus_overlap) and side_penalty == best_side_penalty and score < best_score)
		if better:
			best_focus_overlap = focus_overlap
			best_side_penalty = side_penalty
			best_score = score
			best = candidate
			if not avoid_global_rect.has_area() and is_zero_approx(score):
				break
	return best


func _local_rect_global_aabb(local_rect: Rect2) -> Rect2:
	var canvas_transform := get_global_transform()
	var points := [
		canvas_transform * local_rect.position,
		canvas_transform * Vector2(local_rect.end.x, local_rect.position.y),
		canvas_transform * Vector2(local_rect.position.x, local_rect.end.y),
		canvas_transform * local_rect.end,
	]
	var minimum: Vector2 = points[0]
	var maximum: Vector2 = points[0]
	for point_value in points:
		var point: Vector2 = point_value
		minimum.x = minf(minimum.x, point.x)
		minimum.y = minf(minimum.y, point.y)
		maximum.x = maxf(maximum.x, point.x)
		maximum.y = maxf(maximum.y, point.y)
	return Rect2(minimum, maximum - minimum)


func set_small_screen_mode(enabled: bool) -> void:
	if small_screen_mode == enabled:
		return
	small_screen_mode = enabled
	if collapsed_button != null:
		collapsed_button.custom_minimum_size.y = SmallScreenPolicyScript.control_height(FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT, enabled)
	if collapse_button != null:
		collapse_button.custom_minimum_size.y = SmallScreenPolicyScript.control_height(VisualStyle.TALK_CHOICE_HEIGHT, enabled)
	_render_choices()
	_reconsider_current_placement()
	_position_panel()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		if choice_list != null and expanded:
			_render_choices()
		_reconsider_current_placement()
		_position_panel()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		call_deferred("_notify_occupied_rect_changed")


func _build() -> void:
	add_child(outside_press)
	outside_press.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outside_press.hide()
	outside_press.gui_input.connect(_outside_pressed)
	panel = PanelContainer.new()
	var frame := Marquee.notice(Marquee.GOLD)
	frame.border_width_top = 1
	frame.content_margin_left = 10
	frame.content_margin_right = 10
	frame.content_margin_top = 6
	frame.content_margin_bottom = 8
	frame.shadow_size = 7
	frame.shadow_color = Color(Color.BLACK, 0.45)
	panel.add_theme_stylebox_override("panel", frame)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.clip_contents = true
	add_child(panel)

	var panel_content := Control.new()
	panel_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(panel_content)

	stack = VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", VisualStyle.SPACE_2)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_content.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.minimum_size_changed.connect(_fit_wrapped_message)

	collapsed_button = FoundationWidgets.button("", Callable(self, "_toggle_expanded"))
	collapsed_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	collapsed_button.custom_minimum_size = Vector2(VisualStyle.FLEXIBLE_SIZE, FoundationWidgets.MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	stack.add_child(collapsed_button)

	header_row = HBoxContainer.new()
	header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_theme_constant_override("separation", VisualStyle.SPACE_5)
	header_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_child(header_row)

	portrait_panel = Control.new()
	portrait_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait_panel)
	portrait_model = PortraitModel.new()
	portrait_model.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_panel.add_child(portrait_model)
	portrait_model.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait_model.set_reduce_motion(reduce_motion)

	var header_text := VBoxContainer.new()
	header_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_text.add_theme_constant_override("separation", VisualStyle.SPACE_1)
	header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(header_text)

	speaker_name_plate = PanelContainer.new()
	speaker_name_plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	speaker_name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speaker_name_plate.custom_minimum_size.y = VisualStyle.TALK_CHOICE_HEIGHT
	header_text.add_child(speaker_name_plate)
	speaker_label = FoundationWidgets.label("", VisualStyle.TYPE_HEADING)
	speaker_label.custom_minimum_size = Vector2(VisualStyle.FLEXIBLE_SIZE, VisualStyle.TALK_CHOICE_HEIGHT)
	speaker_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	speaker_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speaker_label.max_lines_visible = 1
	speaker_label.clip_text = false
	speaker_label.add_theme_font_override("font", Marquee.DISPLAY)
	FoundationWidgets.set_control_font_color(speaker_label, Marquee.GOLD)
	speaker_name_plate.add_child(speaker_label)
	speaker_label.resized.connect(_fit_speaker_name)

	summary_label = FoundationWidgets.muted_label("", VisualStyle.TYPE_SMALL)
	summary_label.max_lines_visible = 1
	summary_label.clip_text = true
	header_text.add_child(summary_label)

	urgency_label = FoundationWidgets.label("", VisualStyle.TYPE_CAPTION)
	urgency_label.max_lines_visible = 1
	urgency_label.clip_text = true
	FoundationWidgets.set_control_font_color(urgency_label, VisualStyle.PINK_2)
	header_text.add_child(urgency_label)

	badge_label = FoundationWidgets.muted_label("", VisualStyle.TYPE_SMALL)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge_label.custom_minimum_size = Vector2(VisualStyle.TALK_BADGE_WIDTH, VisualStyle.FLEXIBLE_SIZE)
	header_row.add_child(badge_label)

	collapse_button = FoundationWidgets.button("Close", Callable(self, "_request_neutral_close"))
	Marquee.tab(collapse_button, Marquee.ICE, 13)
	collapse_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	collapse_button.tooltip_text = "End this conversation. No effect."
	collapse_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	collapse_button.custom_minimum_size = Vector2(VisualStyle.TALK_COLLAPSE_WIDTH, VisualStyle.TALK_CHOICE_HEIGHT)
	header_row.add_child(collapse_button)

	body_label = FoundationWidgets.label("", VisualStyle.TYPE_BODY_LARGE)
	body_label.max_lines_visible = 4
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	body_label.mouse_filter = Control.MOUSE_FILTER_STOP
	body_label.gui_input.connect(Callable(self, "_on_body_gui_input"))
	stack.add_child(body_label)

	sell_quote_row = HBoxContainer.new()
	sell_quote_row.add_theme_constant_override("separation", VisualStyle.SPACE_3)
	sell_quote_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sell_quote_row.hide()
	stack.add_child(sell_quote_row)
	sell_quote_amount = FoundationWidgets.label("", VisualStyle.TYPE_BODY_LARGE)
	sell_quote_change = FoundationWidgets.label("", VisualStyle.TYPE_SMALL)
	sell_quote_amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	sell_quote_change.autowrap_mode = TextServer.AUTOWRAP_OFF
	sell_quote_amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sell_quote_change.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sell_quote_row.add_child(sell_quote_amount)
	sell_quote_row.add_child(sell_quote_change)
	package_terms_scroll = ScrollContainer.new()
	package_terms_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	package_terms_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	package_terms_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	package_terms_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	package_terms_scroll.clip_contents = true
	package_terms_scroll.visible = false
	stack.add_child(package_terms_scroll)
	package_terms_content = VBoxContainer.new()
	package_terms_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	package_terms_content.add_theme_constant_override("separation", VisualStyle.SPACE_2)
	package_terms_scroll.add_child(package_terms_content)
	package_terms_label = FoundationWidgets.label("", VisualStyle.TYPE_SMALL)
	package_terms_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	package_terms_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	package_terms_label.max_lines_visible = -1
	package_terms_label.clip_text = false
	package_terms_label.mouse_filter = Control.MOUSE_FILTER_PASS
	package_terms_content.add_child(package_terms_label)

	urgency_bar = ProgressBar.new()
	urgency_bar.min_value = 0.0
	urgency_bar.max_value = 1.0
	urgency_bar.value = 1.0
	urgency_bar.show_percentage = false
	urgency_bar.custom_minimum_size = Vector2(VisualStyle.FLEXIBLE_SIZE, VisualStyle.TALK_URGENCY_HEIGHT)
	urgency_bar.visible = false
	stack.add_child(urgency_bar)

	choice_list = GridContainer.new()
	choice_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice_list.columns = 2
	choice_list.add_theme_constant_override("h_separation", VisualStyle.SPACE_3)
	choice_list.add_theme_constant_override("v_separation", VisualStyle.SPACE_2)
	choice_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_list.size_flags_vertical = Control.SIZE_SHRINK_END
	stack.add_child(choice_list)


func _render() -> void:
	if panel == null:
		return
	var speaker_name := _speaker_name()
	var summary := str(option.get("summary", "")).strip_edges()
	var delivery := _delivery()
	if _is_matchbook() or delivery == "note":
		collapsed_button.text = "Note from %s" % speaker_name
	elif delivery == "phone":
		collapsed_button.text = "Call from %s" % speaker_name
	else:
		collapsed_button.text = "Talk to %s - %s" % [
			speaker_name if not speaker_name.is_empty() else "Someone",
			summary.left(52) if not summary.is_empty() else str(option.get("display_name", "Talk")),
		]
	if queue_count > 1:
		collapsed_button.text += "  +%d" % (queue_count - 1)
	_fit_speaker_name()
	summary_label.text = str(option.get("display_name", "Talk"))
	summary_label.visible = expanded
	var timing: Dictionary = entry.get("timing", {}) if typeof(entry.get("timing", {})) == TYPE_DICTIONARY else {}
	urgency_label.text = _urgency_text(timing)
	badge_label.text = "+%d" % maxi(0, queue_count - 1) if queue_count > 1 else ""
	badge_label.visible = queue_count > 1
	if portrait_model != null:
		var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
		var portrait := speaker.duplicate(false)
		portrait["delivery"] = delivery
		portrait_model.set_speaker(portrait)
	if bool(timing.get("expires", false)):
		var duration := maxi(1, int(timing.get("duration_actions", 1)))
		urgency_bar.value = clampf(float(int(timing.get("remaining_actions", duration))) / float(duration), 0.0, 1.0)
	urgency_bar.visible = false
	portrait_panel.visible = expanded
	collapsed_button.visible = not expanded
	header_row.visible = expanded
	urgency_label.visible = expanded and bool(timing.get("expires", false))
	choice_list.visible = expanded
	portrait_model.set_animation_active(expanded)
	_render_sell_quote()
	_render_choices()
	panel.custom_minimum_size = Vector2.ZERO
	_position_panel()
	call_deferred("_position_panel")


func _render_sell_quote() -> void:
	var price := int(option.get("sell_price", 0))
	sell_quote_row.visible = expanded and price > 0
	if not sell_quote_row.visible:
		return
	sell_quote_amount.text = "$%d" % price
	sell_quote_change.text = "" if sell_quote_delta == 0 else "%s$%d" % ["+" if sell_quote_delta > 0 else "-", absi(sell_quote_delta)]
	FoundationWidgets.set_control_font_color(sell_quote_change, Color("#82ed91") if sell_quote_delta > 0 else Color("#ff7777"))


func _begin_body_reveal(text_value: String) -> void:
	if text_value == full_body_text and (typewriter_active or body_label.visible_characters == -1):
		return
	full_body_text = text_value
	reserved_body_line_count = _estimated_body_line_count(EXPANDED_PANEL_WIDTH)
	reveal_elapsed = 0.0
	body_label.text = full_body_text
	body_label.mouse_filter = Control.MOUSE_FILTER_STOP
	if reduce_motion or full_body_text.is_empty():
		_complete_body_reveal()
		return
	body_label.visible_characters = mini(1, full_body_text.length())
	typewriter_active = true
	set_process(true)


func _complete_body_reveal() -> void:
	var was_revealing := typewriter_active
	typewriter_active = false
	set_process(false)
	if body_label != null:
		body_label.visible_characters = -1
		body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if was_revealing:
		body_reveal_completed.emit()


func _on_body_gui_input(event: InputEvent) -> void:
	if not typewriter_active:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_complete_body_reveal()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_complete_body_reveal()
		get_viewport().set_input_as_handled()


func _render_choices() -> void:
	var vendor: bool = option.get("id","")=="vince_swap_offer"
	var owner := get_viewport().gui_get_focus_owner()
	var restore := str(owner.get_meta("choice_id","")) if vendor and owner and choice_list.is_ancestor_of(owner) else ""
	var responses: Array[Button] = []
	if vendor:
		var key := JSON.stringify([_offer_page(entry),_choices(),expanded,armed_choice_id,size.x,_compact_layout_enabled()])
		if key==vendor_controls_key: return
		vendor_controls_key = key
		for old in choice_list.get_children():
			choice_list.remove_child(old)
			old.queue_free()
	else:
		vendor_controls_key = ""
		FoundationWidgets.clear(choice_list)
	rendered_response_icon_kinds.clear()
	_render_package_terms()
	if not expanded:
		return
	var choices := _choices()
	choice_list.columns = _choice_column_count(choices.size())
	var anticipated_panel_width := _choice_layout_panel_width(choices.size())
	for choice in choices:
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		var choice_data: Dictionary = choice
		var choice_id := str(choice_data.get("id", ""))
		if choice_id.is_empty():
			continue
		var label := _choice_display_label(choice_data)
		var enabled := bool(choice_data.get("enabled", true))
		var disabled_reason := str(choice_data.get("disabled_reason", "")).strip_edges()
		if not enabled and not disabled_reason.is_empty():
			label = "%s\n%s" % [label, disabled_reason]
		if _choice_requires_confirm(choice_data) and armed_choice_id == choice_id:
			label = "Confirm: %s" % label
		var response := HBoxContainer.new()
		response.add_theme_constant_override("separation", VisualStyle.SPACE_2)
		response.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		response.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var icon_kinds := _response_icon_kinds(choice_data)
		for icon_kind in icon_kinds:
			var response_icon := ResponseIcon.new(icon_kind)
			response_icon.tooltip_text = _response_icon_description(icon_kind)
			response.add_child(response_icon)
			rendered_response_icon_kinds.append(icon_kind)
		var button := FoundationWidgets.button(label, Callable(self, "_on_choice_pressed").bind(choice_id))
		button.set_meta("event_id", str(entry.get("event_id", "")).strip_edges())
		button.set_meta("choice_id", choice_id)
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE if vendor else BaseButton.ACTION_MODE_BUTTON_PRESS
		if not _package_offer_terms().is_empty():
			button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
			button.mouse_filter = Control.MOUSE_FILTER_PASS
			button.pressed.disconnect(Callable(self, "_on_choice_pressed").bind(choice_id))
			button.pressed.connect(Callable(self, "_on_package_choice_released").bind(choice_id, button))
			button.button_down.connect(Callable(self, "_capture_package_choice_press").bind(button))
		var size_label := label
		if _choice_has_package_terms(choice_data) and _choice_requires_confirm(choice_data) and armed_choice_id != choice_id:
			size_label = "Confirm: %s" % label
		button.custom_minimum_size = Vector2(
			VisualStyle.FLEXIBLE_SIZE,
			_choice_button_minimum_height(size_label, icon_kinds.size(), anticipated_panel_width, choice_list.columns)
		)
		var advance := choices.size() == 1 and choice_id == "continue" and icon_kinds.is_empty()
		var points := 14 if advance else VisualStyle.TYPE_SMALL
		Marquee.tab(button, Marquee.MINT, points, "play" if advance else "")
		FoundationWidgets.set_control_font_size(button, points)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.clip_text = false
		button.disabled = not enabled
		button.tooltip_text = disabled_reason if not enabled else _response_icon_descriptions(icon_kinds)
		response.add_child(button)
		choice_list.add_child(response)
		if vendor and enabled: responses.append(button)
	for i in responses.size():
		var button := responses[i]
		button.focus_next = button.get_path_to(responses[(i+1)%responses.size()])
		button.focus_previous = button.get_path_to(responses[posmod(i-1,responses.size())])
		button.focus_neighbor_left = button.focus_previous
		button.focus_neighbor_right = button.focus_next
		var stride := mini(choice_list.columns,maxi(1,responses.size()-1))
		button.focus_neighbor_top = button.get_path_to(responses[posmod(i-stride,responses.size())])
		button.focus_neighbor_bottom = button.get_path_to(responses[(i+stride)%responses.size()])
	if not restore.is_empty(): focus_vendor_response(restore)
	var reserve_width := SMALL_SCREEN_PANEL_WIDTH if _compact_layout_enabled() else EXPANDED_PANEL_WIDTH
	var reserve_columns := 1 if _compact_layout_enabled() else 2
	reserved_choice_grid_height = maxf(
		reserved_choice_grid_height,
		_estimated_choice_grid_height(reserve_width, reserve_columns, true)
	)


func _choice_column_count(choice_count: int) -> int:
	if _compact_layout_enabled():
		return 1
	return maxi(1, mini(2, choice_count))


func _choice_layout_panel_width(choice_count: int) -> float:
	var compact_layout := _compact_layout_enabled()
	var portrait_width := _portrait_size().x
	var desired_width := SMALL_SCREEN_PANEL_WIDTH if compact_layout else (EXPANDED_PANEL_WIDTH if choice_count > 1 else SINGLE_CHOICE_PANEL_WIDTH)
	if not _package_offer_terms().is_empty() or _is_rourke_message():
		desired_width = EXPANDED_PANEL_WIDTH
	var minimum_panel_width := 160.0 if compact_layout else 280.0
	var panel_available_width := maxf(minimum_panel_width, size.x - portrait_width - VIEWPORT_MARGIN.x * 2.0 + _portrait_overlap())
	return minf(desired_width, panel_available_width)


func _choice_button_minimum_height(label: String, icon_count: int, panel_width: float, columns: int) -> float:
	var clean_columns := maxi(1, columns)
	var grid_width := maxf(80.0, panel_width - VisualStyle.SPACE_4 * 2.0)
	var response_width := (grid_width - float(clean_columns - 1) * VisualStyle.SPACE_3) / float(clean_columns)
	var text_width := maxf(36.0, response_width - float(maxi(0, icon_count)) * CHOICE_ICON_FOOTPRINT - CHOICE_TEXT_HORIZONTAL_PADDING)
	var line_count := _estimated_choice_line_count(label, text_width)
	var wrapped_height := CHOICE_TEXT_VERTICAL_PADDING * 2.0
	wrapped_height += float(line_count) * float(VisualStyle.TYPE_SMALL)
	wrapped_height += float(maxi(0, line_count - 1)) * CHOICE_LINE_SPACING
	return maxf(SmallScreenPolicyScript.control_height(44, small_screen_mode), wrapped_height)


func _estimated_choice_line_count(label: String, available_width: float) -> int:
	var average_character_width := maxf(6.0, float(VisualStyle.TYPE_SMALL) * 0.54)
	var available_characters := maxi(1, int(floor(available_width / average_character_width)))
	var line_count := 1
	var line_characters := 0
	for word_value in label.strip_edges().split(" ", false):
		var word_characters := maxi(1, str(word_value).length())
		if line_characters > 0 and line_characters + 1 + word_characters > available_characters:
			line_count += 1
			line_characters = 0
		while word_characters > available_characters:
			line_count += 1
			word_characters -= available_characters
		line_characters = word_characters if line_characters == 0 else line_characters + 1 + word_characters
	return maxi(1, line_count)


func _estimated_choice_grid_height(panel_width: float, columns: int, reserve_maximum_capacity: bool) -> float:
	var choices := _choices()
	var clean_columns := maxi(1, columns)
	var choice_count := MAX_CHOICES if reserve_maximum_capacity else choices.size()
	var choice_rows := maxi(1, ceili(float(maxi(1, choice_count)) / float(clean_columns)))
	var grid_height := float(maxi(0, choice_rows - 1)) * VisualStyle.SPACE_2
	for row in range(choice_rows):
		var row_height := SmallScreenPolicyScript.control_height(VisualStyle.TALK_CHOICE_HEIGHT, small_screen_mode)
		for column in range(clean_columns):
			var choice_index := row * clean_columns + column
			if choice_index >= choices.size():
				continue
			var choice_value: Variant = choices[choice_index]
			if typeof(choice_value) != TYPE_DICTIONARY:
				continue
			var choice_data: Dictionary = choice_value
			var label := _choice_display_label(choice_data)
			var enabled := bool(choice_data.get("enabled", true))
			var disabled_reason := str(choice_data.get("disabled_reason", "")).strip_edges()
			if not enabled and not disabled_reason.is_empty():
				label = "%s\n%s" % [label, disabled_reason]
			if _choice_requires_confirm(choice_data) and (armed_choice_id == str(choice_data.get("id", "")) or _choice_has_package_terms(choice_data)):
				label = "Confirm: %s" % label
			row_height = maxf(row_height, _choice_button_minimum_height(label, _response_icon_kinds(choice_data).size(), panel_width, clean_columns))
		grid_height += row_height
	return grid_height


func focus_vendor_response(preferred := "") -> void:
	if not is_visible_in_tree() or option.get("id","")!="vince_swap_offer": return
	var first: Button
	for response in choice_list.get_children():
		for control in response.get_children():
			if not control is Button or control.disabled: continue
			if first==null: first = control
			if control.get_meta("choice_id","")==preferred:
				control.grab_focus()
				return
	if first: first.grab_focus()


func _rendered_choice_button_height() -> float:
	if choice_list == null:
		return 0.0
	var maximum_height := 0.0
	for response_value in choice_list.get_children():
		if not response_value is Control:
			continue
		for child_value in (response_value as Control).get_children():
			if child_value is Button:
				maximum_height = maxf(maximum_height, (child_value as Button).size.y)
	return maximum_height


func _response_icon_kinds(choice: Dictionary) -> Array[String]:
	var kinds: Array[String] = []
	var choice_text := "%s %s %s" % [
		str(choice.get("id", "")),
		str(choice.get("label", "")),
		str(choice.get("consequence_summary", "")),
	]
	var lowered := choice_text.to_lower()
	if lowered.contains("leave") or lowered.contains("pass") or lowered.contains("done") or lowered.contains("end conversation") or lowered.contains("event closes"):
		_append_icon_kind(kinds, "leave")
	_collect_response_effect_icons(choice.get("effects", {}), kinds)
	_collect_response_effect_icons(choice.get("consequences", {}), kinds)
	if lowered.contains("heat +") or lowered.contains("attention rises"):
		_append_icon_kind(kinds, "heat_up")
	if lowered.contains("heat -") or lowered.contains("attention falls"):
		_append_icon_kind(kinds, "heat_down")
	if lowered.contains("route") or lowered.contains("shortcut"):
		_append_icon_kind(kinds, "route")
	if lowered.contains("risk") or bool(choice.get("requires_confirm", false)):
		_append_icon_kind(kinds, "uncertain")
	if kinds.size() > 2:
		kinds.resize(2)
	return kinds


func _collect_response_effect_icons(value: Variant, kinds: Array[String]) -> void:
	if typeof(value) == TYPE_DICTIONARY:
		var effects: Dictionary = value
		for key_variant in effects.keys():
			var key := str(key_variant).to_lower()
			var effect_value: Variant = effects.get(key_variant)
			if key == "bankroll_delta" and (typeof(effect_value) == TYPE_INT or typeof(effect_value) == TYPE_FLOAT):
				_append_icon_kind(kinds, "cash_gain" if float(effect_value) > 0.0 else "cash_cost")
			elif key == "suspicion_delta" and (typeof(effect_value) == TYPE_INT or typeof(effect_value) == TYPE_FLOAT):
				_append_icon_kind(kinds, "heat_up" if float(effect_value) > 0.0 else "heat_down")
			elif key.contains("unlock_travel") or key.contains("route"):
				_append_icon_kind(kinds, "route")
			elif key.contains("chance") or key.contains("check") or key.contains("random"):
				_append_icon_kind(kinds, "uncertain")
			elif key.contains("luck"):
				_append_icon_kind(kinds, "luck")
			elif key.contains("item") or key.contains("inventory") or key.contains("gear"):
				_append_icon_kind(kinds, "item")
			if typeof(effect_value) == TYPE_DICTIONARY or typeof(effect_value) == TYPE_ARRAY:
				_collect_response_effect_icons(effect_value, kinds)
	elif typeof(value) == TYPE_ARRAY:
		for nested_value in value:
			_collect_response_effect_icons(nested_value, kinds)


func _append_icon_kind(kinds: Array[String], kind: String) -> void:
	if not kinds.has(kind):
		kinds.append(kind)


func _response_icon_descriptions(kinds: Array[String]) -> String:
	var descriptions: PackedStringArray = []
	for kind in kinds:
		descriptions.append(_response_icon_description(kind))
	return ", ".join(descriptions)


func _response_icon_description(kind: String) -> String:
	match kind:
		"leave":
			return "Leave the conversation"
		"route":
			return "May open a route"
		"cash_gain":
			return "May gain cash"
		"cash_cost":
			return "Costs cash"
		"heat_up":
			return "May draw attention"
		"heat_down":
			return "May lower attention"
		"uncertain":
			return "Uncertain outcome"
		"luck":
			return "May affect luck"
		"item":
			return "May involve gear"
		_:
			return "Conversation response"


func _choice_display_label(choice: Dictionary) -> String:
	var label := str(choice.get("label", choice.get("id", "Choose"))).strip_edges()
	match label.to_lower():
		"done":
			return "End conversation"
		"move on":
			return "Leave"
	return label


func _choices() -> Array:
	var source: Variant = option.get("choices", [])
	if typeof(source) != TYPE_ARRAY:
		return []
	return (source as Array).slice(0, MAX_CHOICES)


func _toggle_expanded() -> void:
	if expanded and _entry_open_input_guard_active():
		return
	expanded = not expanded
	armed_choice_id = ""
	_render()


func _request_neutral_close() -> void:
	if _entry_open_input_guard_active() or entry.is_empty():
		return
	choice_requested.emit(str(entry.get("event_id", "")), NEUTRAL_CLOSE_CHOICE_ID)


func _on_choice_pressed(choice_id: String) -> void:
	if _entry_open_input_guard_active():
		return
	var choice := _choice_by_id(choice_id)
	_choose(choice_id, choice)


func _entry_open_input_guard_active() -> bool:
	return entry_open_input_frame >= 0 and Engine.get_process_frames() <= entry_open_input_frame


func _capture_package_choice_press(button: Button) -> void:
	button.set_meta("package_entry_press_blocked", _entry_open_input_guard_active())
	button.set_meta("package_touch_cancelled", false)


func _on_package_choice_released(choice_id: String, button: Button) -> void:
	if bool(button.get_meta("package_entry_press_blocked", false)) or bool(button.get_meta("package_touch_cancelled", false)):
		return
	_on_choice_pressed(choice_id)


func _choose(choice_id: String, choice: Dictionary) -> void:
	if choice_id.is_empty():
		return
	if not bool(choice.get("enabled", true)):
		return
	if _choice_requires_confirm(choice) and armed_choice_id != choice_id:
		armed_choice_id = choice_id
		_render_choices()
		_position_panel()
		call_deferred("_position_panel")
		return
	choice_requested.emit(str(entry.get("event_id", "")), choice_id)


func _choice_by_id(choice_id: String) -> Dictionary:
	for choice in _choices():
		if typeof(choice) == TYPE_DICTIONARY and str((choice as Dictionary).get("id", "")) == choice_id:
			return (choice as Dictionary).duplicate(true)
	return {}


func _choice_requires_confirm(choice: Dictionary) -> bool:
	if bool(choice.get("requires_confirm", false)):
		return true
	var summary := str(choice.get("consequence_summary", "")).to_lower()
	return summary.find("debt") >= 0 or summary.find("heat +") >= 0 or summary.find("barred") >= 0


func _urgency_text(timing: Dictionary) -> String:
	if bool(timing.get("expires", false)):
		var remaining := maxi(0, int(timing.get("remaining_actions", timing.get("duration_actions", 0))))
		return "Respond soon - %d action%s left." % [remaining, "" if remaining == 1 else "s"]
	return "Choose what to say or do."


# Resolve on display so older saved conversations use the same framing.
# Table patrons and clerks already have a visible portrait at the table.
func _delivery() -> String:
	var speaker: Dictionary = entry.get("speaker", {})
	if speaker.get("environment_actor", true) or is_matchbook_speaker(speaker):
		return ""
	var event_id := str(entry.get("event_id", ""))
	if event_id == "family_loan" or event_id.begins_with("crew_contact_") or event_id in ["recruitment_rook_signpost", "recruitment_lucky"]:
		return "phone"
	if event_id in ["chain06_sal_estate_item", "chain06_nico_weekly_door", "chain06_nico_what_it_covers", "chain06_trio_rent_payoff", "scenario_storm_stranger"]:
		return "note"
	return ""


func _speaker_name() -> String:
	var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
	var name := str(speaker.get("name", "")).strip_edges()
	if not name.is_empty():
		return name
	if str(speaker.get("presentation", "")) == "faceless_silhouette":
		return "Unknown"
	var role := str(speaker.get("role", "stranger")).strip_edges()
	return role.replace("_", " ").capitalize()


func _speaker_display_name() -> String:
	var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
	if speaker.get("role") == "pit_boss":
		return _speaker_name()
	var character_name := str(speaker.get("speaking_character_name", "")).strip_edges()
	var character_title := str(speaker.get("speaking_character_title", "")).strip_edges()
	if not character_name.is_empty():
		return "%s - %s" % [character_name, character_title] if not character_title.is_empty() else character_name
	var speaker_name := _speaker_name()
	return speaker_name if not speaker_name.is_empty() else "Unknown"


# The plate is narrow. Long names take two smaller lines, and a very long one
# drops everything but the name.
func _fit_speaker_name() -> void:
	var title := _speaker_display_name()
	match _delivery():
		"phone": title = "On the phone · %s" % _speaker_name()
		"note": title = "Note from %s" % _speaker_name()
	var room := speaker_label.size.x
	var font := speaker_label.get_theme_font("font")
	# Keep the player's text size.
	var base: float = speaker_label.get_meta(FoundationWidgets.ACCESSIBILITY_BASE_FONT_META, VisualStyle.TYPE_HEADING)
	var scale := speaker_label.get_theme_font_size("font_size") / base
	var wide := func(words: String, step: int) -> bool:
		return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(step * scale)).x > room
	var step := VisualStyle.TYPE_HEADING
	if room > 0.0 and wide.call(title, step):
		step = VisualStyle.TYPE_SMALL
		var small := roundi(step * scale)
		if font.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, room, small).y > font.get_height(small) * 2.5:
			title = _speaker_display_name().get_slice(" - ", 0)
		if Array(title.split(" ")).any(wide.bind(step)):
			step = VisualStyle.TYPE_MICRO
	FoundationWidgets.set_control_font_size(speaker_label, step)
	speaker_label.add_theme_font_size_override("font_size", roundi(step * scale))
	speaker_label.max_lines_visible = 1 if step == VisualStyle.TYPE_HEADING else 2
	speaker_label.text = title


static func is_matchbook_speaker(speaker: Dictionary) -> bool:
	return str(speaker.get("voice_line_key", "")).begins_with("matchbook_")


func _is_matchbook() -> bool:
	return is_matchbook_speaker(entry.get("speaker", {}))


func _is_rourke_message() -> bool:
	return _is_matchbook() or entry.get("event_id") == "pit_boss_heat_warning"


func _fit_wrapped_message() -> void:
	# The message and responses finish wrapping once the dock has its width.
	if expanded and (_is_rourke_message() or choice_list.get_child_count() == 1):
		_position_panel()


func _position_panel() -> void:
	if panel == null:
		return
	locked_layout_vertical = "bottom"
	if body_label != null:
		body_label.max_lines_visible = 10 if _compact_layout_enabled() or _is_matchbook() else 4
	var previous_panel_rect := Rect2(panel.position, panel.size)
	var previous_portrait_rect := Rect2(portrait_panel.position, portrait_panel.size) if portrait_panel != null else Rect2()
	var available_size := Vector2(
		maxf(280.0, size.x - VIEWPORT_MARGIN.x * 2.0),
		maxf(44.0, size.y - VIEWPORT_MARGIN.y * 2.0)
	)
	if not expanded:
		var collapsed_size := Vector2(
			minf(COLLAPSED_SIZE.x, available_size.x),
			minf(COLLAPSED_SIZE.y, available_size.y)
		)
		panel.size = collapsed_size
		var collapsed_x := VIEWPORT_MARGIN.x if locked_layout_side == "left" else maxf(VIEWPORT_MARGIN.x, size.x - collapsed_size.x - VIEWPORT_MARGIN.x)
		var collapsed_y := maxf(VIEWPORT_MARGIN.y, size.y - collapsed_size.y - VIEWPORT_MARGIN.y)
		panel.position = Vector2(collapsed_x, collapsed_y)
		_record_layout_position_change(previous_panel_rect, previous_portrait_rect)
		_notify_occupied_rect_changed()
		return
	var layout := _expanded_layout_rects(false)
	var next_portrait_rect: Rect2 = layout.get("portrait_rect", Rect2())
	var next_panel_rect: Rect2 = layout.get("panel_rect", Rect2())
	portrait_panel.position = next_portrait_rect.position
	portrait_panel.size = next_portrait_rect.size
	panel.position = next_panel_rect.position
	panel.size = next_panel_rect.size
	if package_terms_scroll != null and package_terms_scroll.visible:
		package_terms_scroll.custom_minimum_size.y = float(layout.get("package_terms_height", 0.0))
	_record_layout_position_change(previous_panel_rect, previous_portrait_rect)
	_notify_occupied_rect_changed()


func _expanded_layout_rects(reserve_maximum_capacity: bool) -> Dictionary:
	return _expanded_layout_rects_for(locked_layout_side, "bottom", reserve_maximum_capacity)


func _portrait_overlap() -> float:
	return 0.0 if _is_matchbook() else 12.0


func _portrait_size() -> Vector2:
	if _compact_layout_enabled():
		return Vector2(112, 168) if _is_matchbook() else SMALL_SCREEN_PORTRAIT_SIZE
	return Vector2(
		minf(EXPANDED_PORTRAIT_SIZE.x, maxf(150.0, size.x * 0.18)),
		minf(EXPANDED_PORTRAIT_SIZE.y, maxf(190.0, size.y * 0.44))
	)


func _expanded_layout_rects_for(side: String, _vertical: String, reserve_maximum_capacity: bool) -> Dictionary:
	var compact_layout := _compact_layout_enabled()
	var available_size := Vector2(
		maxf(280.0, size.x - VIEWPORT_MARGIN.x * 2.0),
		maxf(44.0, size.y - VIEWPORT_MARGIN.y * 2.0)
	)
	var portrait_size := _portrait_size()
	var choice_count := MAX_CHOICES if reserve_maximum_capacity else _choices().size()
	var has_package_terms := not _package_offer_terms().is_empty()
	var overlap := _portrait_overlap()
	var portrait_x := VIEWPORT_MARGIN.x + overlap
	if side == "right":
		portrait_x = maxf(VIEWPORT_MARGIN.x, size.x - portrait_size.x - VIEWPORT_MARGIN.x - overlap)
	var portrait_y := maxf(VIEWPORT_MARGIN.y, size.y - portrait_size.y - VIEWPORT_MARGIN.y)
	var portrait_rect := Rect2(
		Vector2(portrait_x, portrait_y),
		portrait_size
	)
	var panel_width := _choice_layout_panel_width(choice_count)
	var choice_columns := (1 if compact_layout else 2) if reserve_maximum_capacity else _choice_column_count(choice_count)
	var desired_height := EXPANDED_PANEL_BASE_HEIGHT
	var choice_grid_height := _estimated_choice_grid_height(panel_width, choice_columns, reserve_maximum_capacity)
	if reserve_maximum_capacity:
		choice_grid_height = maxf(choice_grid_height, reserved_choice_grid_height)
	desired_height += maxf(0.0, choice_grid_height - VisualStyle.TALK_CHOICE_HEIGHT)
	var body_line_count := reserved_body_line_count if reserve_maximum_capacity else _estimated_body_line_count(panel_width)
	desired_height += float(maxi(0, body_line_count - 2)) * EXPANDED_PANEL_EXTRA_BODY_LINE_HEIGHT
	if expanded and _is_rourke_message():
		var margins := panel.get_theme_stylebox("panel").get_minimum_size()
		desired_height = maxf(desired_height, stack.get_combined_minimum_size().y + margins.y)
	if int(option.get("sell_price", 0)) > 0:
		desired_height += EXPANDED_PANEL_EXTRA_BODY_LINE_HEIGHT
	elif expanded and choice_count == 1 and not has_package_terms and not _is_rourke_message():
		var inset := panel.get_theme_stylebox("panel").get_minimum_size()
		if is_equal_approx(stack.size.x, panel_width - inset.x):
			desired_height = stack.get_combined_minimum_size().y + inset.y
	var terms_height := 0.0
	if has_package_terms:
		var header_height := maxf(64.0, header_row.get_combined_minimum_size().y)
		var chrome_height := header_height + VisualStyle.SPACE_2 + VisualStyle.SPACE_4 * 2.0
		terms_height = maxf(SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT, minf(360.0, available_size.y - chrome_height))
		desired_height = chrome_height + terms_height
	var panel_size := Vector2(panel_width, minf(desired_height, available_size.y))
	var panel_left := portrait_rect.position.x + portrait_size.x - overlap
	if side == "right":
		panel_left = portrait_rect.position.x - panel_size.x + overlap
	panel_left = clampf(panel_left, VIEWPORT_MARGIN.x, maxf(VIEWPORT_MARGIN.x, size.x - panel_size.x - VIEWPORT_MARGIN.x))
	var panel_y := maxf(VIEWPORT_MARGIN.y, size.y - panel_size.y - VIEWPORT_MARGIN.y)
	var panel_rect := Rect2(Vector2(panel_left, panel_y), panel_size)
	return {
		"portrait_rect": portrait_rect,
		"panel_rect": panel_rect,
		"side": side,
		"package_terms_height": terms_height,
	}


func _choice_has_package_terms(choice: Dictionary) -> bool:
	return typeof(choice.get("package_offer_terms")) == TYPE_STRING and not str(choice.package_offer_terms).strip_edges().is_empty()


func _package_offer_terms() -> String:
	var parts := PackedStringArray()
	for choice_value in _choices():
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choice_value
		if _choice_has_package_terms(choice):
			parts.append("%s\n%s" % [_choice_display_label(choice), str(choice.package_offer_terms).strip_edges()])
	return "\n\n".join(parts)


func _render_package_terms() -> void:
	if package_terms_scroll == null:
		return
	var terms := _package_offer_terms()
	var summary := str(option.get("summary", "")).strip_edges()
	_begin_body_reveal(summary)
	body_label.visible = expanded and terms.is_empty()
	package_terms_scroll.visible = expanded and not terms.is_empty()
	var choice_parent: Node = stack if terms.is_empty() else package_terms_content
	if choice_list != null and choice_list.get_parent() != choice_parent:
		choice_list.reparent(choice_parent, false)
	if terms.is_empty():
		package_terms_label.text = ""
		package_terms_scroll.custom_minimum_size.y = 0.0
		return
	_complete_body_reveal()
	var text := "%s\n\nPackage terms\n%s" % [summary, terms] if not summary.is_empty() else "Package terms\n%s" % terms
	if text != package_terms_label.text:
		package_terms_label.text = text
		package_terms_scroll.scroll_vertical = 0


func _reconsider_current_placement() -> void:
	var placement := _best_protected_layout(_side_for_new_boundary(avoid_global_rect))
	var next_side := str(placement.get("side", locked_layout_side))
	if next_side != locked_layout_side:
		layout_side_change_count += 1
	locked_layout_side = next_side
	locked_layout_vertical = "bottom"


func _estimated_body_line_count(panel_width: float) -> int:
	if full_body_text.strip_edges().is_empty():
		return 1
	var usable_width := maxf(120.0, panel_width - 36.0)
	var average_character_width := maxf(7.0, float(VisualStyle.TYPE_BODY_LARGE) * 0.53)
	var characters_per_line := maxi(14, int(floor(usable_width / average_character_width)))
	return clampi(ceili(float(full_body_text.length()) / float(characters_per_line)), 1, 10)


func _compact_layout_enabled() -> bool:
	return small_screen_mode or size.x <= 720.0


func _side_for_new_boundary(focus_rect: Rect2, focus_x_hint: float = -1.0) -> String:
	if not focus_rect.has_area() and focus_x_hint < 0.0:
		return locked_layout_side
	var midpoint := global_position.x + size.x * 0.5
	var focus_x := focus_x_hint if focus_x_hint >= 0.0 else focus_rect.get_center().x
	if focus_rect.has_area():
		focus_x = maxf(focus_x, focus_rect.end.x)
	if locked_layout_side == "left" and focus_x < midpoint - LAYOUT_SIDE_HYSTERESIS:
		return "right"
	if locked_layout_side == "right" and focus_x > midpoint + LAYOUT_SIDE_HYSTERESIS:
		return "left"
	return locked_layout_side


func _record_layout_position_change(previous_panel_rect: Rect2, previous_portrait_rect: Rect2) -> void:
	var next_panel_rect := Rect2(panel.position, panel.size)
	var next_portrait_rect := Rect2(portrait_panel.position, portrait_panel.size) if portrait_panel != null else Rect2()
	if not next_panel_rect.is_equal_approx(previous_panel_rect) or not next_portrait_rect.is_equal_approx(previous_portrait_rect):
		layout_position_change_count += 1


func _layout_is_bottom_anchored() -> bool:
	if panel == null:
		return false
	if locked_layout_vertical != "bottom":
		return false
	var screen_bottom := global_position.y + size.y - VIEWPORT_MARGIN.y
	return absf(panel.get_global_rect().end.y - screen_bottom) <= 1.0


func _portrait_is_on_outer_edge() -> bool:
	if portrait_panel == null or not portrait_panel.visible:
		return true
	var portrait_rect := portrait_panel.get_global_rect()
	var left_edge := global_position.x + VIEWPORT_MARGIN.x + _portrait_overlap()
	var right_edge := global_position.x + size.x - VIEWPORT_MARGIN.x - _portrait_overlap()
	return absf(portrait_rect.position.x - left_edge) <= 1.0 if locked_layout_side == "left" else absf(portrait_rect.end.x - right_edge) <= 1.0


func _notify_occupied_rect_changed() -> void:
	if not is_inside_tree():
		return
	var next_rect := occupied_global_rect()
	if next_rect.is_equal_approx(last_occupied_rect):
		return
	last_occupied_rect = next_rect
	occupied_rect_changed.emit(next_rect)


func _play_attention_animation() -> void:
	if panel == null:
		return
	if reduce_motion:
		_settle_attention_animation()
		return
	panel.modulate = Color(1.0, 1.0, 1.0, 0.88)
	var tween := create_tween()
	attention_tweens.append(tween)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "modulate", Color.WHITE, 0.12)
	if portrait_model != null:
		portrait_model.pivot_offset = portrait_model.size * 0.5
		portrait_model.scale = Vector2(1.04, 1.04)
		tween.parallel().tween_property(portrait_model, "scale", Vector2.ONE, 0.18)


func _settle_attention_animation() -> void:
	_prune_attention_tweens()
	for tween in attention_tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	attention_tweens.clear()
	if panel != null:
		panel.modulate = Color.WHITE
	if portrait_model != null:
		portrait_model.scale = Vector2.ONE
