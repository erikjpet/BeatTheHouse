extends RefCounted
## Selected object information, actions and card layout.

const Counter := preload("res://scripts/ui/home/counter.gd")
const RoomObjects := preload("res://scripts/ui/pixel_scene/room_objects.gd")
const RoomObjectGuide := preload("res://scripts/ui/rooms/room_object_guide.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const AttributeBadgeRowScript := preload("res://scripts/ui/attribute_badge_row.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")
const WIDTH := 326.0
const ITEM_WIDTH := 286.0
const MIN_WIDTH := 148.0
const MIN_HEIGHT := 58.0
const LINE_HEIGHT := 12.0
const MAX_LINES := 6
const INFO_TEXT_CACHE_LIMIT := 128
const INFO_PHRASE_REPLACEMENTS := {
	"clean-play odds": "clean odds",
	"better odds": "odds",
	"risky-play heat": "risky heat",
	"loss cushion": "loss cut",
	"win payout": "win pay",
	"story changes": "story",
}
const INFO_TEXT_REPLACEMENTS := {
	"Buy this item.": "Useful shop item.",
	"Double-click to sell gear.": "Double-click to sell.",
	"Double-click this machine to enter.": "Double-click to enter.",
	"Double-click to review this response.": "Double-click to review.",
	"Choose where to go next. Double-click to travel.": "Double-click to travel.",
	"Needs more bankroll before it can be used.": "Needs more bankroll.",
	"Merchant sales.": "Sell items.",
}
const MAX_CHARS := 52
const ITEM_MAX_CHARS := 44
const DESCRIPTION_MAX_CHARS := 52
const GAP := 8.0
const PADDING_X := RoomObjectGuide.INFO_PADDING
const BODY_Y := 31.0
const BADGE_RAISE := 5.0
const ACTION_HEIGHT := 16.0
const ACTION_GAP := 5.0
const INLINE_ACTION_HEIGHT := 19.0
const INLINE_ACTION_DETAIL_HEIGHT := 11.0
const INLINE_ACTION_DETAIL_LINE_HEIGHT := 10.0
const INLINE_ACTION_DETAIL_MAX_LINES := 4
const INLINE_ACTION_GAP := 5.0
const INLINE_ACTION_MAX := 8
const BOTTOM_PADDING := 8.0
const ANIMATION_SPEED := 14.0
const REVEAL_SECONDS := 0.18
const REVEAL_OFFSET := 4.0
const RECT_SNAP_EPSILON := 0.25

var canvas: PixelSceneCanvas
var ink: PaintLayers
var _compact_info_text_cache: Dictionary = {}
var _wrapped_info_line_cache: Dictionary = {}
var _last_drawn_card: Dictionary = {}
var _closing_card: Dictionary = {}
var _closing_card_started := 0.0
var _reveal_elapsed := REVEAL_SECONDS
var _badge_hit_entries: Array = []
var _badge_hover_text := ""
var _badge_hover_local_position := Vector2.ZERO
var _action_index := 0
## The text and size of the open card, kept until something they show changes.
var _measured_from := 0
var _measured_lines: Array = []
var _measured_size := Vector2.ZERO


func _init(target: PixelSceneCanvas) -> void:
	canvas = target
	ink = target.ink


func selection_changed() -> void:
	_action_index = 0
	_badge_hit_entries.clear()
	_badge_hover_text = ""
	_reveal_elapsed = 0.0 if not canvas.reduce_motion and not canvas.selected_object_id.is_empty() else REVEAL_SECONDS
	canvas.info_card_animating = _reveal_elapsed < REVEAL_SECONDS


func clear_draw_history() -> void:
	_last_drawn_card = {}
	_closing_card = {}


func begin_frame() -> void:
	_badge_hit_entries = []


func draw() -> void:
	var info := selection()
	if not _last_drawn_card.is_empty() and _last_drawn_card.info.object_id != info.get("object_id", ""):
		_closing_card = _last_drawn_card
		_closing_card_started = canvas.flicker
		_last_drawn_card = {}
	if not _closing_card.is_empty():
		var remaining := 1.0 - smoothstep(0.0, REVEAL_SECONDS, canvas.flicker - _closing_card_started)
		if canvas.reduce_motion or remaining <= 0.0:
			_closing_card = {}
		else:
			_draw_room_info_card(_closing_card.info, _closing_card.rect, _closing_card.opacity * remaining, _closing_card.transform, false)
	if not info.is_empty():
		var rect := animated_rect(info)
		var opacity := reveal_opacity()
		var reveal := reveal_transform(info, rect)
		_last_drawn_card = {"info": info, "rect": rect, "opacity": opacity, "transform": reveal}
		_draw_room_info_card(info, rect, opacity, reveal, true)


func _draw_room_info_card(info: Dictionary, card: Rect2, opacity: float, reveal: Transform2D, current: bool) -> void:
	var object_data: Dictionary = info.get("object", {})
	var expanded := bool(info.get("expanded", false))
	var object_type := str(object_data.get("type", "item"))
	var interaction_type := str(object_data.get("interaction_type", object_type))
	if reveal != Transform2D.IDENTITY:
		var base_scale := canvas.board_base_axes
		var scale := base_scale * canvas.camera_zoom
		var board_transform := Transform2D(0.0, scale, 0.0, canvas.board_base_offset + canvas.camera_offset)
		ink.draw_set_transform_matrix(board_transform * reveal)
	var title := str(info.get("title", "")).strip_edges()
	var lines: Array = info.get("lines", [])
	var font := canvas.get_theme_default_font()
	var type_text := _player_facing_object_type(interaction_type)
	var home := canvas.environment_id in ["apartment", "motel_room", "back_alley", "house", "pawn_shop"]
	var accent := Counter.GOLD
	if home:
		_home_header(card, title, type_text, is_actionable(object_data), opacity)
	else:
		accent = RoomObjectGuide.draw_info_header(ink, card, title, type_text,
			_object_info_type_width(type_text, font), is_actionable(object_data), opacity, canvas._fit_draw_text)
	var y := card.position.y + BODY_Y
	if lines.is_empty():
		lines = [_fallback_object_description(object_data)]
	var badges := RoomObjects.array_view(object_data.get("attribute_badges", []))
	if expanded and not badges.is_empty():
		var badge_entries := _selected_info_badge_entries_for_rect(object_data, card, y)
		var row_rect := AttributeBadgeRowScript.draw_canvas(ink, badges, Vector2(card.position.x + PADDING_X, y - BADGE_RAISE), card.size.x - PADDING_X * 2.0, 16, opacity)
		for badge: Dictionary in badge_entries:
			var badge_rect: Rect2 = badge.get("rect", Rect2())
			badge["rect"] = reveal * badge_rect
		if current:
			_badge_hit_entries = badge_entries
		y += row_rect.size.y + 4.0
	var action_area_height := _selected_info_action_area_height(object_data, card.size.x - PADDING_X * 2.0) if expanded else 0.0
	var body_bottom := card.end.y - BOTTOM_PADDING
	if action_area_height > 0.0:
		body_bottom -= ACTION_GAP + action_area_height
	for line in lines:
		if y > body_bottom:
			break
		ink.draw_string(font, Vector2(card.position.x + PADDING_X, y), canvas._fit_draw_text(str(line), font, 9, card.size.x - PADDING_X * 2.0), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - PADDING_X * 2.0, 9, Color(Counter.CREAM if home else VisualStyle.SOFT, VisualStyle.SOFT.a * opacity))
		y += LINE_HEIGHT
	if _selected_info_has_action_button(object_data):
		var mouse_board_position := reveal.affine_inverse() * canvas._local_to_board_position(canvas.get_local_mouse_position())
		for entry in action_entries_for_rect(info, card):
			var button_rect: Rect2 = entry.get("button_rect", Rect2())
			if button_rect.size.x <= 0.0 or button_rect.size.y <= 0.0:
				continue
			var detail_rect: Rect2 = entry.get("detail_rect", Rect2())
			var hovered := current and button_rect.has_point(mouse_board_position)
			var selected := bool(entry.get("selected", false))
			var is_inline := bool(entry.get("inline", false))
			var label := canvas._fit_draw_text(str(entry.get("label", "")), font, 11 if is_inline else 9, button_rect.size.x - 8.0)
			if home:
				var fill := Counter.Ticket.BLUE if selected else Counter.Ticket.GREEN
				ink.draw_rect(button_rect, Color(fill.lightened(0.2) if hovered else fill, opacity))
				ink.draw_rect(button_rect, Color(Counter.CREAM if hovered or selected else Counter.GOLD, opacity), false, 1)
				ink.draw_string(font, button_rect.position + Vector2(0, 13 if is_inline else 12), label, HORIZONTAL_ALIGNMENT_CENTER, button_rect.size.x, 11 if is_inline else 9, Color(Counter.CREAM, opacity))
			else:
				RoomObjectGuide.draw_info_action(ink, button_rect, label, accent, hovered, selected, is_inline, opacity)
			var detail := str(entry.get("detail", "")).strip_edges()
			if not detail.is_empty() and detail_rect.size.x > 0.0 and detail_rect.size.y > 0.0:
				ink.draw_multiline_string(font, detail_rect.position + Vector2(0.0, 9.0), detail, HORIZONTAL_ALIGNMENT_CENTER, detail_rect.size.x, 8, INLINE_ACTION_DETAIL_MAX_LINES, Color(VisualStyle.SOFT.r, VisualStyle.SOFT.g, VisualStyle.SOFT.b, 0.86 * opacity), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	if reveal != Transform2D.IDENTITY:
		canvas._scale_canvas()
	if current:
		_draw_selected_info_badge_hover_text(font, opacity)


func _home_header(card: Rect2, title: String, kind: String, enabled: bool, opacity: float) -> void:
	var width := _object_info_type_width(kind, canvas.get_theme_default_font())
	var available := maxf(20, card.size.x - width - 3 * PADDING_X - 9)
	ink.draw_rect(Rect2(card.position + Vector2(2, 3), card.size), Color("#100e12", opacity * 0.55))
	ink.draw_rect(card, Color(Counter.FELT, opacity))
	ink.draw_rect(Rect2(card.position, Vector2(card.size.x, 18)), Color(Counter.PAPER, opacity))
	ink.draw_rect(card, Color(Counter.GOLD, opacity), false, 1)
	var heading := canvas._fit_draw_text(title, Counter.DISPLAY, 11, available)
	ink.draw_string(Counter.DISPLAY, card.position + Vector2(PADDING_X, 13), heading, HORIZONTAL_ALIGNMENT_LEFT, available, 11, Color(Counter.INK, opacity))
	var tag := Vector2(card.end.x - width - PADDING_X, card.position.y + 12)
	ink.draw_circle(tag - Vector2(6, 3), 3, Color(Counter.Ticket.GREEN if enabled else Counter.Ticket.WINE, opacity))
	ink.draw_string(canvas.get_theme_default_font(), tag, kind, HORIZONTAL_ALIGNMENT_RIGHT, width, 8, Color(Counter.INK, opacity))


func _draw_selected_info_badge_hover_text(font: Font, opacity: float) -> void:
	var text := _badge_hover_text.strip_edges()
	if text.is_empty():
		return
	var mouse_board_position := canvas._local_to_board_position(_badge_hover_local_position)
	var text_width := minf(176.0, maxf(58.0, canvas._draw_text_width(text, font, 9) + 10.0))
	var rect := Rect2(mouse_board_position + Vector2(10.0, 10.0), Vector2(text_width, 18.0))
	if rect.end.x > canvas.room_board_size.x - 4.0:
		rect.position.x = maxf(4.0, canvas.room_board_size.x - 4.0 - rect.size.x)
	if rect.end.y > VisualStyle.ENVIRONMENT_BOARD_SIZE.y - 4.0:
		rect.position.y = maxf(4.0, mouse_board_position.y - rect.size.y - 10.0)
	ink.draw_rect(rect, Color(0.0, 0.0, 0.0, 0.90 * opacity))
	ink.draw_rect(rect, Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.86 * opacity), false, 1.0)
	ink.draw_string(font, rect.position + Vector2(5.0, 12.5), canvas._fit_draw_text(text, font, 9, rect.size.x - 10.0), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 10.0, 9, Color(VisualStyle.WHITE, VisualStyle.WHITE.a * opacity))


func advance(delta: float) -> void:
	var info := selection()
	if info.is_empty():
		_reveal_elapsed = REVEAL_SECONDS
		canvas.info_card_visual_rect = Rect2()
		canvas.info_card_visual_object_id = ""
		canvas.info_card_animating = false
		return
	var object_id := str(info.get("object_id", ""))
	var target_rect: Rect2 = info.get("rect", Rect2())
	if target_rect.size.x <= 0.0 or target_rect.size.y <= 0.0:
		return
	_reveal_elapsed = minf(REVEAL_SECONDS, _reveal_elapsed + delta)
	var revealing := _reveal_elapsed < REVEAL_SECONDS
	if canvas.info_card_visual_object_id != object_id or canvas.info_card_visual_rect.size.x <= 0.0 or canvas.info_card_visual_rect.size.y <= 0.0:
		canvas.info_card_visual_object_id = object_id
		canvas.info_card_visual_rect = target_rect
		canvas.info_card_animating = revealing
		return
	var weight := canvas._camera_lerp_weight(delta, ANIMATION_SPEED)
	canvas.info_card_visual_rect = _lerp_rect(canvas.info_card_visual_rect, target_rect, weight)
	if _rect_nearly_equal(canvas.info_card_visual_rect, target_rect, RECT_SNAP_EPSILON):
		canvas.info_card_visual_rect = target_rect
		canvas.info_card_animating = revealing
	else:
		canvas.info_card_animating = true


func snap_to_target() -> void:
	_reveal_elapsed = REVEAL_SECONDS
	var info := selection()
	if info.is_empty():
		canvas.info_card_visual_rect = Rect2()
		canvas.info_card_visual_object_id = ""
		canvas.info_card_animating = false
		return
	canvas.info_card_visual_object_id = str(info.get("object_id", ""))
	var rect_value: Variant = info.get("rect", Rect2())
	canvas.info_card_visual_rect = rect_value if typeof(rect_value) == TYPE_RECT2 else Rect2()
	canvas.info_card_animating = false


func animated_rect(info: Dictionary) -> Rect2:
	var target_rect: Rect2 = info.get("rect", Rect2())
	var object_id := str(info.get("object_id", ""))
	if object_id.is_empty() or object_id != canvas.info_card_visual_object_id:
		return target_rect
	if canvas.info_card_visual_rect.size.x <= 0.0 or canvas.info_card_visual_rect.size.y <= 0.0:
		return target_rect
	return canvas.info_card_visual_rect


func reveal_opacity() -> float:
	if canvas.reduce_motion:
		return 1.0
	return smoothstep(0.0, 1.0, _reveal_elapsed / REVEAL_SECONDS)


func reveal_transform(info: Dictionary, card: Rect2) -> Transform2D:
	var opacity := reveal_opacity()
	if opacity >= 1.0:
		return Transform2D.IDENTITY
	var object_rect: Rect2 = info.get("object_rect", Rect2())
	var toward_object := (object_rect.get_center() - card.get_center()).limit_length(REVEAL_OFFSET)
	return Transform2D(0.0, toward_object * (1.0 - opacity))


func _lerp_rect(from_rect: Rect2, to_rect: Rect2, weight: float) -> Rect2:
	return Rect2(
		from_rect.position.lerp(to_rect.position, weight),
		from_rect.size.lerp(to_rect.size, weight)
	)


func _rect_nearly_equal(a: Rect2, b: Rect2, epsilon: float) -> bool:
	if a.position.distance_squared_to(b.position) > epsilon * epsilon:
		return false
	return a.size.distance_squared_to(b.size) <= epsilon * epsilon


func warm_layout_cache(object_data: Dictionary) -> void:
	var title := str(object_data.get("label", "")).strip_edges()
	var lines := body_lines(object_data)
	if title.is_empty() and lines.is_empty():
		return
	var object_rect := canvas._natural_model_rect_for_object(object_data)
	if object_rect.size.x <= 0.0 or object_rect.size.y <= 0.0:
		return
	measure(title, lines, str(object_data.get("type", "item")), _card_bounds(), object_data)


func snapshot() -> Dictionary:
	var info := selection()
	if info.is_empty():
		return {"visible": false}
	var object_data: Dictionary = info.get("object", {})
	var expanded := bool(info.get("expanded", false))
	var action_entries := _action_entries_from_info(info)
	var action_button_rect := _selected_info_action_button_rect_from_entries(action_entries)
	var visual_rect := animated_rect(info)
	return {
		"visible": true,
		"object_id": str(info.get("object_id", "")),
		"title": str(info.get("title", "")),
		"lines": JsonCoerceScript._copy_array(info.get("lines", [])),
		"expanded": expanded,
		"interaction_available": is_actionable(object_data),
		"interaction_status": _object_info_interaction_status(object_data),
		"interaction_icon": "action" if is_actionable(object_data) else "view_only",
		"rect": canvas._rect_to_snapshot(info.get("rect", Rect2())),
		"visual_rect": canvas._rect_to_snapshot(reveal_transform(info, visual_rect) * visual_rect),
		"animating": canvas.info_card_animating,
		"object_rect": canvas._rect_to_snapshot(info.get("object_rect", Rect2())),
		"visible_board_rect": canvas._rect_to_snapshot(canvas._visible_board_rect()),
		"max_line_chars": maxi(MAX_CHARS, DESCRIPTION_MAX_CHARS),
		"action_available": _selected_info_has_action_button(object_data),
		"action_label": action_label(object_data),
		"action_button_rect": canvas._rect_to_snapshot(action_button_rect),
		"actions": _selected_info_action_snapshot_list(action_entries),
		"attribute_badges": JsonCoerceScript._copy_array(object_data.get("attribute_badges", [])) if expanded else [],
		"badge_hit_entries": _selected_info_badge_snapshot_list(_selected_info_badge_entries_for_rect(object_data, visual_rect, visual_rect.position.y + BODY_Y)) if expanded else [],
		"body_text_start_y": _selected_info_body_text_start_y(object_data, visual_rect, expanded),
	}


func selection() -> Dictionary:
	var object_id := canvas.selected_object_id
	if object_id.is_empty():
		return {}
	var object_data := canvas._scene_object(object_id)
	if object_data.is_empty() or not canvas._scene_object_cues_visible(object_data):
		return {}
	var title := str(object_data.get("label", "")).strip_edges()
	var expanded := true
	var bounds := _card_bounds()
	var shown := hash([object_data, bounds.size, canvas.small_screen_mode, canvas.get_theme_default_font()])
	if shown != _measured_from:
		_measured_from = shown
		_measured_lines = body_lines(object_data)
		_measured_size = measure(title, _measured_lines, str(object_data.get("type", "item")), bounds, object_data, expanded)
	var lines := _measured_lines
	if title.is_empty() and lines.is_empty():
		return {}
	var object_rect := canvas._natural_model_rect_for_object(object_data)
	return {
		"object": object_data,
		"object_id": object_id,
		"title": title,
		"lines": lines,
		"expanded": expanded,
		"rect": rect_for_visible(object_rect, _measured_size, bounds),
		"object_rect": object_rect,
	}


func is_actionable(object_data: Dictionary) -> bool:
	if object_data.has("guide_action"):
		return not str(object_data.guide_action).is_empty()
	return not str(canvas._room_guide(object_data).hint).is_empty()


func _object_info_interaction_status(object_data: Dictionary) -> String:
	return "Interactive" if is_actionable(object_data) else "View only"


func body_lines(object_data: Dictionary) -> Array:
	var lines: Array = []
	var object_type := str(object_data.get("type", "info"))
	var max_chars := _object_info_line_chars(object_type)
	var reason := str(object_data.get("disabled_reason", "")).strip_edges()
	if not reason.is_empty() and not is_actionable(object_data):
		_append_wrapped_info_lines(lines, reason, max_chars, 2)
	var identity := str(object_data.get("identity_summary", "")).strip_edges()
	if not identity.is_empty():
		_append_wrapped_info_lines(lines, identity, max_chars, 1)
	var description := str(object_data.get("description", "")).strip_edges()
	if description.is_empty():
		description = _fallback_object_description(object_data)
	if not description.is_empty():
		_append_wrapped_info_lines(lines, description, max_chars, 2)
	var status := str(object_data.get("status_summary", "")).strip_edges()
	if not status.is_empty():
		_append_wrapped_info_lines(lines, status, max_chars, 1)
	var cost := str(object_data.get("cost_summary", "")).strip_edges()
	if not cost.is_empty():
		_append_wrapped_info_lines(lines, cost, max_chars, 1)
	var addition_count := maxi(0, int(object_data.get("addition_count", 0)))
	if addition_count > 0:
		_append_wrapped_info_lines(lines, "+%d addition%s" % [addition_count, "" if addition_count == 1 else "s"], max_chars, 1)
	var classification := str(object_data.get("classification_summary", "")).strip_edges()
	if not classification.is_empty():
		_append_wrapped_info_lines(lines, "Discovery: %s" % classification.capitalize(), max_chars, 1)
	var risk := str(object_data.get("risk_summary", "")).strip_edges()
	if not risk.is_empty():
		_append_wrapped_info_lines(lines, "Risk: %s" % risk if not risk.begins_with("Risk:") else risk, max_chars, 3 if object_type == "game" else 1)
	var action := str(object_data.get("action_summary", "")).strip_edges()
	if str(object_data.get("interaction_type", object_type)) == "event" and action == description:
		action = ""
	if is_actionable(object_data) and not action.is_empty():
		_append_wrapped_info_lines(lines, action, max_chars, 1)
	var capped: Array = []
	for index in range(mini(lines.size(), MAX_LINES)):
		capped.append(lines[index])
	return capped


func _fallback_object_description(object_data: Dictionary) -> String:
	match str(object_data.get("type", "info")):
		"game":
			return "A playable table or machine."
		"event":
			return "Something is happening here."
		"item":
			return "Useful gear or a quick edge."
		"drink":
			return "A drink service."
		"travel":
			return "A route to another place."
		"service":
			return "A service counter."
		"shopkeeper":
			return "A merchant watching the counter."
		"lender":
			return "Fast cash with strings attached."
		"character":
			return "Someone waiting to talk."
		_:
			return str(object_data.get("action_summary", "")).strip_edges()


func _player_facing_object_type(object_type: String) -> String:
	match object_type:
		"game":
			return "Game"
		"event":
			return "Event"
		"item":
			return "Item"
		"drink":
			return "Drink"
		"travel":
			return "Travel"
		"service":
			return "Service"
		"shopkeeper":
			return "Shopkeeper"
		"lender":
			return "Lender"
		"character":
			return "Character"
		"home_tenure":
			return "Home"
		"home_sleep":
			return "Rest"
		"home_console":
			return "Practice"
		"home_storage":
			return "Storage"
		"home_container":
			return "Container"
		"meta_bag":
			return "Bag"
		"meta_upgrade":
			return "Upgrade"
		"meta_trade_up":
			return "Trade-Up"
		"meta_pawn_counter":
			return "Pawn"
		_:
			return "Info"


func _fit_info_line(text: String, max_chars: int = MAX_CHARS) -> String:
	var one_line := _compact_info_text(text)
	while one_line.find("  ") != -1:
		one_line = one_line.replace("  ", " ")
	if one_line.length() <= max_chars:
		return one_line
	return one_line.left(max_chars).strip_edges()


func _append_wrapped_info_lines(lines: Array, text: String, max_chars: int, max_lines: int) -> void:
	var limit := mini(max_lines, MAX_LINES - lines.size())
	if limit <= 0:
		return
	var key := "%d:%d:%s" % [max_chars, limit, text]
	if not _wrapped_info_line_cache.has(key):
		if _wrapped_info_line_cache.size() >= 256:
			_wrapped_info_line_cache.clear()
		_wrapped_info_line_cache[key] = _wrap_info_lines(text, max_chars, limit)
	lines.append_array(_wrapped_info_line_cache[key])


func _wrap_info_lines(text: String, max_chars: int, max_lines: int) -> Array[String]:
	var lines: Array[String] = []
	var compact := _compact_info_text(text)
	while compact.find("  ") != -1:
		compact = compact.replace("  ", " ")
	var current := ""
	for word in compact.split(" ", false):
		var candidate := word if current.is_empty() else "%s %s" % [current, word]
		if candidate.length() <= max_chars or current.is_empty():
			current = _fit_info_line(candidate, max_chars)
			continue
		lines.append(current)
		if lines.size() == max_lines:
			return lines
		current = _fit_info_line(word, max_chars)
	if not current.is_empty():
		lines.append(current)
	return lines


func _object_info_line_chars(object_type: String) -> int:
	match object_type:
		"item", "drink":
			return ITEM_MAX_CHARS
	return MAX_CHARS


func _selected_info_has_action_button(object_data: Dictionary) -> bool:
	if not _selected_info_inline_actions(object_data).is_empty():
		return true
	return _selected_info_has_single_action_button(object_data)


func _selected_info_has_single_action_button(object_data: Dictionary) -> bool:
	if canvas.selected_object_id.is_empty() or object_data.is_empty():
		return false
	if str(object_data.get("id", "")) != canvas.selected_object_id:
		return false
	var authored_actions := RoomObjects.array_view(object_data.get("available_actions", []))
	var visible_actions := _selected_info_available_actions(object_data)
	if not authored_actions.is_empty() and visible_actions.is_empty():
		return false
	if not str(object_data.get("confirm_action_id", "")).strip_edges().is_empty():
		return true
	return not visible_actions.is_empty()


func action_is_visible(action_data: Dictionary) -> bool:
	return bool(action_data.get("visible", true)) \
		and bool(action_data.get("presentation_visible", true)) \
		and not bool(action_data.get("hidden", false)) \
		and not bool(action_data.get("hidden_only", false))


func _selected_info_available_actions(object_data: Dictionary) -> Array:
	var result: Array = []
	for action_value in RoomObjects.array_view(object_data.get("available_actions", [])):
		if typeof(action_value) != TYPE_DICTIONARY:
			continue
		var action_data: Dictionary = action_value
		if action_is_visible(action_data):
			result.append(action_data)
	return result


func _selected_info_inline_actions(object_data: Dictionary) -> Array:
	if canvas.selected_object_id.is_empty() or object_data.is_empty():
		return []
	if str(object_data.get("id", "")) != canvas.selected_object_id:
		return []
	var actions := RoomObjects.array_view(object_data.get("inline_actions", [])).duplicate()
	var has_attached_service := false
	for descriptor_value in RoomObjects.array_view(object_data.get("attached_room_actions", [])):
		var descriptor := descriptor_value as Dictionary
		var record: Dictionary = descriptor.get("record", {})
		var action: Dictionary = descriptor.get("action", {})
		var is_service := str(record.get("object_type", "")) == "service" and str(action.get("id", "")) == "use_service_hook"
		var is_redemption := str(action.get("id", "")) in ["redeem_pull_tab_winners", "redeem_scratch_winners"]
		if not (is_service or is_redemption) or not action_is_visible(action):
			continue
		var key := str(descriptor.get("key", ""))
		if key.is_empty():
			continue
		has_attached_service = true
		var detail := str(record.get("action_summary", ""))
		if is_service:
			var service_details: Array[String] = []
			for field in ["cost_summary", "effect_summary", "status_summary"]:
				var value := str(record.get(field, "")).strip_edges()
				if not value.is_empty():
					service_details.append(value)
			if not bool(descriptor.get("enabled", false)):
				var reason := str(descriptor.get("disabled_reason", "")).strip_edges()
				if not reason.is_empty():
					service_details.append(reason)
			detail = "\n".join(service_details)
		actions.append({
			"label": str(record.get("label", descriptor.get("label", "Use"))) if is_service else str(descriptor.get("label", "Cash In Tickets")),
			"enabled": bool(descriptor.get("enabled", false)),
			"disabled": not bool(descriptor.get("enabled", false)),
			"host_independent_service": true,
			"text": detail,
			"emit_object_id": "room_action:%s:%s" % [str(object_data.get("id", "")).uri_encode(), key.uri_encode()],
		})
	if has_attached_service:
		var own_actions := _selected_info_available_actions(object_data)
		if not own_actions.is_empty():
			actions.append({"label": str((own_actions[0] as Dictionary).get("label", "Talk")), "emit_object_id": str(object_data.get("id", "")), "enabled": bool(object_data.get("enabled", true))})
	var result: Array = []
	for action in actions:
		if typeof(action) != TYPE_DICTIONARY:
			continue
		var action_data: Dictionary = action
		if not action_is_visible(action_data):
			continue
		var label := str(action_data.get("label", "")).strip_edges()
		var emit_object_id := str(action_data.get("emit_object_id", action_data.get("id", ""))).strip_edges()
		if label.is_empty() or emit_object_id.is_empty():
			continue
		result.append(action_data)
		if result.size() >= INLINE_ACTION_MAX:
			break
	return result


func _selected_info_action_area_height(object_data: Dictionary, content_width: float = WIDTH - PADDING_X * 2.0) -> float:
	var inline_actions := _selected_info_inline_actions(object_data)
	if not inline_actions.is_empty():
		var height := 0.0
		for action_value in inline_actions:
			if typeof(action_value) != TYPE_DICTIONARY:
				continue
			if height > 0.0:
				height += INLINE_ACTION_GAP
			height += _selected_info_inline_action_height()
			height += _selected_info_inline_action_detail_height(action_value as Dictionary, content_width)
		return height
	if _selected_info_has_single_action_button(object_data):
		return _selected_info_action_height()
	return 0.0


func _selected_info_inline_action_detail_height(action_data: Dictionary, content_width: float) -> float:
	var detail := _selected_info_inline_action_detail(action_data)
	if detail.is_empty() or content_width <= 0.0:
		return 0.0
	var font := canvas.get_theme_default_font()
	if font == null:
		var approximate_chars_per_line := maxi(1, int(floor(content_width / 4.7)))
		return float(clampi(int(ceil(float(detail.length()) / float(approximate_chars_per_line))), 1, INLINE_ACTION_DETAIL_MAX_LINES)) * INLINE_ACTION_DETAIL_LINE_HEIGHT
	var measured := font.get_multiline_string_size(detail, HORIZONTAL_ALIGNMENT_CENTER, content_width, 8, INLINE_ACTION_DETAIL_MAX_LINES, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	return maxf(INLINE_ACTION_DETAIL_HEIGHT, ceilf(measured.y))


func _selected_info_action_height() -> float:
	return SmallScreenPolicyScript.ENVIRONMENT_ACTION_HEIGHT if canvas.small_screen_mode else ACTION_HEIGHT


func _selected_info_inline_action_height() -> float:
	return SmallScreenPolicyScript.ENVIRONMENT_INLINE_ACTION_HEIGHT if canvas.small_screen_mode else INLINE_ACTION_HEIGHT


func action_label(object_data: Dictionary) -> String:
	if object_data.is_empty():
		return ""
	var inline_actions := _selected_info_inline_actions(object_data)
	if not inline_actions.is_empty() and typeof(inline_actions[0]) == TYPE_DICTIONARY:
		return str((inline_actions[0] as Dictionary).get("label", "")).strip_edges().capitalize()
	var action_id := str(object_data.get("confirm_action_id", "")).strip_edges()
	var actions := _selected_info_available_actions(object_data)
	var label := ""
	if not actions.is_empty() and typeof(actions[0]) == TYPE_DICTIONARY:
		label = str((actions[0] as Dictionary).get("label", "")).strip_edges()
		if action_id.is_empty():
			action_id = str((actions[0] as Dictionary).get("id", "")).strip_edges()
	if label.begins_with("Double-click to "):
		label = label.replace("Double-click to ", "")
	if label == "Double-click this machine to enter":
		label = "Enter"
	match action_id:
		"enter_game":
			label = "Enter"
		"buy_item":
			var action_summary := str(object_data.get("action_summary", "")).strip_edges().to_lower()
			label = "Pick up" if label.to_lower().contains("pickup") or action_summary.contains("pickup") else "Buy"
		"talk_shopkeeper":
			label = "Talk"
		"confirm_travel", "select_travel":
			label = "Travel"
	if label.is_empty():
		match str(object_data.get("type", "info")):
			"game":
				label = "Enter"
			"event":
				label = "Respond"
			"item":
				label = "Buy"
			"travel":
				label = "Travel"
			"shopkeeper":
				label = "Talk"
			"service", "lender", "drink":
				label = "Use"
			_:
				label = "Select"
	return label.capitalize()


func _selected_info_single_action_enabled(object_data: Dictionary) -> bool:
	if object_data.is_empty() or bool(object_data.get("disabled", false)) or not bool(object_data.get("enabled", true)):
		return false
	var actions := RoomObjects.array_view(object_data.get("available_actions", []))
	if not actions.is_empty() and typeof(actions[0]) == TYPE_DICTIONARY:
		var action := actions[0] as Dictionary
		return bool(action.get("enabled", true)) and not bool(action.get("disabled", false))
	return not str(object_data.get("confirm_action_id", "")).strip_edges().is_empty()


func primary_action_rect() -> Rect2:
	var info := selection()
	if info.is_empty():
		return Rect2()
	return _selected_info_action_button_rect_from_entries(action_entries_for_rect(info, animated_rect(info)))


func _selected_info_action_button_rect_from_entries(entries: Array) -> Rect2:
	if entries.is_empty() or typeof(entries[0]) != TYPE_DICTIONARY:
		return Rect2()
	var entry: Dictionary = entries[0]
	return entry.get("button_rect", Rect2())


func _action_entries_from_info(info: Dictionary) -> Array:
	if info.is_empty():
		return []
	var rect_value: Variant = info.get("rect", Rect2())
	var card: Rect2 = rect_value if typeof(rect_value) == TYPE_RECT2 else Rect2()
	return action_entries_for_rect(info, card)


func action_entries_for_rect(info: Dictionary, card: Rect2) -> Array:
	if info.is_empty():
		return []
	var object_data: Dictionary = info.get("object", {})
	if not _selected_info_has_action_button(object_data):
		return []
	if card.size.x <= 0.0 or card.size.y <= 0.0:
		return []
	var width := card.size.x - PADDING_X * 2.0
	if width <= 0.0:
		return []
	var left := card.position.x + PADDING_X
	var entries: Array = []
	var inline_actions := _selected_info_inline_actions(object_data)
	if not inline_actions.is_empty():
		var area_height := _selected_info_action_area_height(object_data, width)
		var y := card.end.y - BOTTOM_PADDING - area_height
		for action in inline_actions:
			if typeof(action) != TYPE_DICTIONARY:
				continue
			var action_data: Dictionary = action
			var button_height := _selected_info_inline_action_height()
			var button_rect := Rect2(Vector2(left, y), Vector2(width, button_height))
			var detail := _selected_info_inline_action_detail(action_data)
			var detail_height := _selected_info_inline_action_detail_height(action_data, width)
			var detail_rect := Rect2(Vector2(left, button_rect.end.y), Vector2(width, detail_height))
			entries.append({
				"inline": true,
				"label": str(action_data.get("label", "")),
				"detail": detail,
				"emit_object_id": str(action_data.get("emit_object_id", action_data.get("id", ""))),
				"button_rect": button_rect,
				"detail_rect": detail_rect,
				"selected": entries.size() == _action_index,
				"input_action": str(action_data.get("input_action", "")),
				"enabled": (bool(action_data.get("host_independent_service", false))
					or not bool(object_data.get("disabled", false)) and bool(object_data.get("enabled", true)))
					and not bool(action_data.get("disabled", false))
					and bool(action_data.get("enabled", true)),
			})
			y += button_height + detail_height + INLINE_ACTION_GAP
		return entries
	if _selected_info_has_single_action_button(object_data):
		var action_height := _selected_info_action_height()
		var available_actions := _selected_info_available_actions(object_data)
		var first_action: Dictionary = {}
		if not available_actions.is_empty() and typeof(available_actions[0]) == TYPE_DICTIONARY:
			first_action = available_actions[0]
		var single_enabled := _selected_info_single_action_enabled(object_data) \
			and not bool(object_data.get("disabled", false)) \
			and bool(object_data.get("enabled", true)) \
			and not bool(first_action.get("disabled", false)) \
			and bool(first_action.get("enabled", true)) \
			and not str(object_data.get("confirm_action_id", "")).strip_edges().is_empty()
		entries.append({
			"inline": false,
			"label": action_label(object_data),
			"detail": "",
			"emit_object_id": "",
			"button_rect": Rect2(
				card.position + Vector2(PADDING_X, card.size.y - BOTTOM_PADDING - action_height),
				Vector2(width, action_height)
			),
			"detail_rect": Rect2(),
			"selected": false,
			"enabled": single_enabled,
		})
	return entries


func _selected_info_inline_action_detail(action_data: Dictionary) -> String:
	return str(action_data.get("text", "")).strip_edges()


func _selected_info_action_snapshot_list(entries: Array) -> Array:
	var snapshots: Array = []
	for entry in entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var action_entry: Dictionary = entry
		snapshots.append({
			"label": str(action_entry.get("label", "")),
			"detail": str(action_entry.get("detail", "")),
			"emit_object_id": str(action_entry.get("emit_object_id", "")),
			"button_rect": canvas._rect_to_snapshot(action_entry.get("button_rect", Rect2())),
			"detail_rect": canvas._rect_to_snapshot(action_entry.get("detail_rect", Rect2())),
			"inline": bool(action_entry.get("inline", false)),
			"selected": bool(action_entry.get("selected", false)),
			"enabled": bool(action_entry.get("enabled", false)),
		})
	return snapshots


func _selected_info_badge_entries_for_rect(object_data: Dictionary, card: Rect2, y: float) -> Array:
	var badges := RoomObjects.array_view(object_data.get("attribute_badges", []))
	if badges.is_empty() or card.size.x <= 0.0:
		return []
	return AttributeBadgeRowScript.canvas_hit_entries(
		badges,
		Vector2(card.position.x + PADDING_X, y - BADGE_RAISE),
		card.size.x - PADDING_X * 2.0,
		16
	)


func _selected_info_badge_snapshot_list(entries: Array) -> Array:
	var snapshots: Array = []
	for entry_value in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		snapshots.append({
			"rect": canvas._rect_to_snapshot(entry.get("rect", Rect2())),
			"tooltip": str(entry.get("tooltip", "")),
		})
	return snapshots


func _selected_info_body_text_start_y(object_data: Dictionary, card: Rect2, include_badges: bool = true) -> float:
	var y := card.position.y + BODY_Y
	if include_badges and not RoomObjects.array_view(object_data.get("attribute_badges", [])).is_empty():
		var entries := _selected_info_badge_entries_for_rect(object_data, card, y)
		if not entries.is_empty() and typeof(entries[0]) == TYPE_DICTIONARY:
			var first_entry: Dictionary = entries[0]
			var rect: Rect2 = first_entry.get("rect", Rect2())
			y += rect.size.y + 4.0
	return y


func _selected_info_action_entry_at_local_position(local_position: Vector2) -> Dictionary:
	var info := selection()
	if info.is_empty():
		return {}
	var visual_info := info.duplicate(false)
	visual_info["rect"] = animated_rect(info)
	var card: Rect2 = visual_info["rect"]
	var board_position := reveal_transform(info, card).affine_inverse() * canvas._local_to_board_position(local_position)
	for entry in _action_entries_from_info(visual_info):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var action_entry: Dictionary = entry
		var button_rect: Rect2 = action_entry.get("button_rect", Rect2())
		if button_rect.has_point(board_position):
			return action_entry
	return {}


func action_button_at_local_position(local_position: Vector2) -> bool:
	return not _selected_info_action_entry_at_local_position(local_position).is_empty()


func _badge_tooltip_at_local_position(local_position: Vector2) -> String:
	if _badge_hit_entries.is_empty():
		return ""
	var board_position := canvas._local_to_board_position(local_position)
	for entry_value in _badge_hit_entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var rect: Rect2 = entry.get("rect", Rect2())
		if rect.has_point(board_position):
			return str(entry.get("tooltip", "")).strip_edges()
	return ""


func hover_badge(local_position: Vector2) -> bool:
	var tooltip := _badge_tooltip_at_local_position(local_position)
	if not tooltip.is_empty():
		canvas.tooltip_text = ""
		_badge_hover_text = tooltip
		_badge_hover_local_position = local_position
		return true
	if not _badge_hover_text.is_empty():
		_badge_hover_text = ""
		canvas.repaint()
	return false


func activate_at_local_position(local_position: Vector2) -> bool:
	var action_entry := _selected_info_action_entry_at_local_position(local_position)
	if action_entry.is_empty() or not bool(action_entry.get("enabled", false)):
		return false
	var info := selection()
	var object_id := str(info.get("object_id", canvas.selected_object_id))
	if object_id.is_empty():
		return false
	canvas.set_selected_object(object_id)
	canvas.object_focused.emit(object_id)
	var emit_object_id := str(action_entry.get("emit_object_id", "")).strip_edges()
	canvas.object_activated.emit(emit_object_id if not emit_object_id.is_empty() else object_id)
	return true


func activate_by_index() -> bool:
	var entries := _action_entries_from_info(selection())
	if entries.is_empty():
		return false
	_action_index = clampi(_action_index, 0, entries.size() - 1)
	return _activate_selected_info_action_entry(entries[_action_index])


func cycle_action(direction: int) -> bool:
	var entries := _action_entries_from_info(selection())
	if entries.is_empty():
		return false
	_action_index = posmod(_action_index + direction, entries.size())
	return true


func activate_authored_input(event: InputEvent) -> bool:
	var entries := _action_entries_from_info(selection())
	for index in range(entries.size()):
		var entry := JsonCoerceScript._copy_dict(entries[index])
		var input_action := str(entry.get("input_action", "")).strip_edges()
		if input_action.is_empty() or not InputMap.has_action(input_action):
			continue
		if event.is_action_pressed(input_action):
			_action_index = index
			return _activate_selected_info_action_entry(entry)
	return false


func _activate_selected_info_action_entry(action_entry: Dictionary) -> bool:
	if action_entry.is_empty() or not bool(action_entry.get("enabled", false)):
		return false
	var info := selection()
	var object_id := str(info.get("object_id", canvas.selected_object_id))
	if object_id.is_empty():
		return false
	canvas.set_selected_object(object_id)
	canvas.object_focused.emit(object_id)
	var emit_object_id := str(action_entry.get("emit_object_id", "")).strip_edges()
	canvas.object_activated.emit(emit_object_id if not emit_object_id.is_empty() else object_id)
	return true


func _compact_info_text(text: String) -> String:
	if _compact_info_text_cache.has(text):
		return _compact_info_text_cache[text]
	var compact := text.replace("\n", " ").replace("\t", " ").strip_edges()
	for phrase: String in INFO_PHRASE_REPLACEMENTS:
		compact = compact.replace(phrase, INFO_PHRASE_REPLACEMENTS[phrase])
	compact = INFO_TEXT_REPLACEMENTS.get(compact, compact)
	if _compact_info_text_cache.size() >= INFO_TEXT_CACHE_LIMIT:
		_compact_info_text_cache.erase(_compact_info_text_cache.keys()[0])
	_compact_info_text_cache[text] = compact
	return compact


## The part of the room a card may cover.
func _card_bounds() -> Rect2:
	var visible_rect := canvas._visible_board_rect().grow(-PixelSceneCanvas.OBJECT_LAYOUT_MARGIN)
	if visible_rect.size.x <= 0.0 or visible_rect.size.y <= 0.0:
		visible_rect = Rect2(Vector2(PixelSceneCanvas.OBJECT_LAYOUT_MARGIN, PixelSceneCanvas.OBJECT_LAYOUT_MARGIN), canvas.room_board_size - Vector2(PixelSceneCanvas.OBJECT_LAYOUT_MARGIN * 2.0, PixelSceneCanvas.OBJECT_LAYOUT_MARGIN * 2.0))
	return visible_rect


func rect_for_visible(object_rect: Rect2, card_size: Vector2, visible_rect: Rect2) -> Rect2:
	var candidates := _object_info_candidate_rects(object_rect, card_size, visible_rect)
	var exclusion_rect := object_rect.grow(GAP)
	var best_rect := Rect2(visible_rect.position, card_size)
	var best_score := INF
	for index in range(candidates.size()):
		var candidate: Rect2 = candidates[index]
		var overlap_area := canvas._rect_overlap_area(candidate, exclusion_rect)
		var center_delta := candidate.get_center().distance_squared_to(object_rect.get_center()) * 0.001
		var score := overlap_area * 1000000.0 + center_delta + float(index) * 0.01
		if score < best_score:
			best_score = score
			best_rect = candidate
		if overlap_area <= 0.01:
			return candidate
	return best_rect


func _object_info_candidate_rects(object_rect: Rect2, card_size: Vector2, visible_rect: Rect2) -> Array:
	var center_y := object_rect.position.y + object_rect.size.y * 0.5 - card_size.y * 0.5
	var center_x := object_rect.position.x + object_rect.size.x * 0.5 - card_size.x * 0.5
	var right_x := object_rect.end.x + GAP
	var left_x := object_rect.position.x - GAP - card_size.x
	var above_y := object_rect.position.y - GAP - card_size.y
	var below_y := object_rect.end.y + GAP
	var raw_positions := [
		Vector2(right_x, center_y),
		Vector2(left_x, center_y),
		Vector2(center_x, above_y),
		Vector2(center_x, below_y),
		Vector2(right_x, visible_rect.position.y),
		Vector2(right_x, visible_rect.end.y - card_size.y),
		Vector2(left_x, visible_rect.position.y),
		Vector2(left_x, visible_rect.end.y - card_size.y),
		Vector2(visible_rect.position.x, above_y),
		Vector2(visible_rect.end.x - card_size.x, above_y),
		Vector2(visible_rect.position.x, below_y),
		Vector2(visible_rect.end.x - card_size.x, below_y),
	]
	var candidates: Array = []
	for position in raw_positions:
		_append_unique_info_rect(candidates, canvas._clamp_rect_to_visible(Rect2(position, card_size), visible_rect))
	if candidates.is_empty():
		candidates.append(Rect2(visible_rect.position, card_size))
	return candidates


func _append_unique_info_rect(candidates: Array, rect: Rect2) -> void:
	for existing in candidates:
		if typeof(existing) == TYPE_RECT2 and (existing as Rect2).position.distance_squared_to(rect.position) < 0.01:
			return
	candidates.append(rect)


func measure(title: String, lines: Array, object_type: String, visible_rect: Rect2, object_data: Dictionary = {}, include_details: bool = true) -> Vector2:
	var max_width := minf(_object_info_width(object_type), visible_rect.size.x)
	var min_width := minf(MIN_WIDTH, max_width)
	var font := canvas.get_theme_default_font()
	var type_text := _player_facing_object_type(object_type)
	var title_text := title.strip_edges()
	if title_text.is_empty():
		title_text = type_text
	var content_width := _object_info_header_width(title_text, type_text, font)
	for line in lines:
		content_width = maxf(content_width, canvas._draw_text_width(str(line), font, 9) + PADDING_X * 2.0)
	if include_details:
		content_width = maxf(content_width, _object_info_action_content_width(object_data, font))
	if lines.is_empty():
		content_width = maxf(content_width, min_width)
	var badge_height := _object_info_badge_height(object_data) if include_details else 0.0
	if badge_height > 0.0:
		content_width = maxf(content_width, _object_info_badge_width(object_data))
	var width := clampf(ceilf(content_width), min_width, max_width)
	var line_count := maxi(1, lines.size())
	var height := maxf(MIN_HEIGHT, BODY_Y + badge_height + float(line_count) * LINE_HEIGHT + BOTTOM_PADDING)
	var action_area_height := _selected_info_action_area_height(object_data, width - PADDING_X * 2.0) if include_details else 0.0
	if action_area_height > 0.0:
		height += ACTION_GAP + action_area_height
	height = minf(ceilf(height), visible_rect.size.y)
	return Vector2(width, height)


func _object_info_badge_height(object_data: Dictionary) -> float:
	return 28.0 if not RoomObjects.array_view(object_data.get("attribute_badges", [])).is_empty() else 0.0


func _object_info_badge_width(object_data: Dictionary) -> float:
	var badge_count := RoomObjects.array_view(object_data.get("attribute_badges", [])).size()
	if badge_count <= 0:
		return 0.0
	return float(badge_count) * 30.0 + PADDING_X * 2.0


func _object_info_action_content_width(object_data: Dictionary, font: Font) -> float:
	var content_width := 0.0
	var inline_actions := _selected_info_inline_actions(object_data)
	if not inline_actions.is_empty():
		for action_value in inline_actions:
			if typeof(action_value) != TYPE_DICTIONARY:
				continue
			var action_data: Dictionary = action_value
			content_width = maxf(content_width, canvas._draw_text_width(str(action_data.get("label", "")), font, 11) + 20.0)
			var detail := _selected_info_inline_action_detail(action_data)
			if not detail.is_empty():
				content_width = maxf(content_width, canvas._draw_text_width(detail, font, 8) + PADDING_X * 2.0)
	elif _selected_info_has_single_action_button(object_data):
		content_width = canvas._draw_text_width(action_label(object_data), font, 9) + 20.0
	return content_width


func _object_info_header_width(title: String, type_text: String, font: Font) -> float:
	return canvas._draw_text_width(title, font, 11) \
		+ _object_info_type_width(type_text, font) \
		+ PADDING_X * 2.0 \
		+ RoomObjectGuide.INFO_TYPE_GAP \
		+ RoomObjectGuide.INFO_STATUS_SIZE \
		+ RoomObjectGuide.INFO_STATUS_GAP


func _object_info_type_width(type_text: String, font: Font) -> float:
	return maxf(42.0, canvas._draw_text_width(type_text, font, 8) + 4.0)


func _object_info_width(object_type: String) -> float:
	match object_type:
		"item", "drink":
			return ITEM_WIDTH
	return WIDTH
