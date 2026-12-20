extends RefCounted
## Casino machines, tables and cached reel previews.

const RoomObjects := preload("res://scripts/ui/pixel_scene/room_objects.gd")
const ScratchTicketRoomPropScript := preload("res://scripts/ui/game_props/scratch_ticket_room_prop.gd")
const CoinPusherRoomPropScript := preload("res://scripts/ui/game_props/coin_pusher_room_prop.gd")
const CrapsRoomPropScript := preload("res://scripts/ui/game_props/craps_room_prop.gd")
const StreetCrapsCirclePropScript := preload("res://scripts/ui/game_props/street_craps_circle_prop.gd")
const BarDiceRoomPropScript := preload("res://scripts/ui/game_props/bar_dice_room_prop.gd")
const SLOT_PROP_STATIC_LAYER_CACHE_LIMIT := 64
const SLOT_PROP_PREVIEW_LAYER_CACHE_LIMIT := 64

var canvas: PixelSceneCanvas
var _slot_prop_static_layer_cache: Dictionary = {}
var _slot_prop_preview_layer_cache: Dictionary = {}
var slot_prop_preview_layer_rebuild_count := 0


func _init(target: PixelSceneCanvas) -> void:
	canvas = target


func preview_layer_count() -> int:
	return _slot_prop_preview_layer_cache.size()


func static_layer_count() -> int:
	return _slot_prop_static_layer_cache.size()


func draw(rect: Rect2, object_data: Dictionary, selected: bool) -> void:
	var disabled := bool(object_data.get("disabled", false))
	var accent := VisualStyle.PINK if selected else VisualStyle.CYAN
	if disabled:
		accent = VisualStyle.SOFT
	var prop := str(object_data.get("prop", "card_table"))
	var game_key := str(object_data.get("source_id", object_data.get("icon_key", "")))
	if prop == "machine":
		canvas._draw_interactable_light(rect, accent, selected)
		if game_key == "pull_tabs":
			_draw_pull_tab_machine_prop(rect, object_data, accent, selected, disabled)
		else:
			_draw_slot_cabinet_prop(rect, object_data, accent, selected, disabled)
		_draw_game_runtime_badge(rect, object_data, accent)
		return
	if prop != "street_craps_circle":
		canvas._draw_interactable_light(rect, accent, selected)
	if prop == "claw_machine":
		var cabinet := preload("res://scripts/ui/game_props/claw_room_prop.gd")
		cabinet.draw(canvas, rect, object_data, selected, disabled, canvas.flicker)
	elif prop == "coin_pusher_room":
		CoinPusherRoomPropScript.draw(canvas, rect, object_data, accent, selected, disabled, canvas.flicker)
	elif prop == "scratch_ticket_room":
		ScratchTicketRoomPropScript.draw(canvas, rect, object_data, accent, selected, disabled, canvas.flicker)
	elif prop == "street_craps_circle":
		StreetCrapsCirclePropScript.draw(canvas, rect, object_data, accent, selected, disabled, canvas.flicker)
	elif prop == "craps_room":
		CrapsRoomPropScript.draw(canvas, rect, object_data, accent, selected, disabled, canvas.flicker)
	elif prop == "bar_dice_room":
		BarDiceRoomPropScript.draw(canvas, rect, object_data, accent, selected, disabled, canvas.flicker)
	elif prop == "video_poker_machine":
		_draw_video_poker_machine_prop(rect, object_data, accent, selected, disabled)
	elif prop == "baccarat_table":
		_draw_baccarat_table_prop(rect, object_data, accent, selected, disabled)
	elif prop == "roulette_table":
		_draw_roulette_room_prop(rect, object_data, accent, selected, disabled)
	else:
		canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y * 0.36), Vector2(rect.size.x, rect.size.y * 0.42)), Color("#12503a"))
		canvas.draw_rect(Rect2(rect.position + Vector2(10, rect.size.y * 0.44), Vector2(rect.size.x - 20, rect.size.y * 0.20)), Color("#1c8a62"))
		if prop == "dice_table":
			canvas._draw_game_object_icon(object_data, canvas._centered_icon_rect(rect, 42.0, Vector2(0, -15)), accent, selected, disabled)
		else:
			for i in range(3):
				canvas._card_back(Rect2(rect.position + Vector2(26 + i * 28, 6 + i % 2 * 6), Vector2(20, 28)))
			canvas._draw_game_object_icon(object_data, canvas._centered_icon_rect(rect, 32.0, Vector2(34, -9)), accent, selected, disabled)
	_draw_game_runtime_badge(rect, object_data, accent)


func _draw_game_runtime_badge(rect: Rect2, object_data: Dictionary, accent: Color) -> void:
	var runtime: Dictionary = object_data.get("runtime_state", {})
	if runtime.is_empty() or not bool(runtime.get("active", false)):
		return
	var label := str(runtime.get("status_label", "")).strip_edges()
	if label.is_empty():
		label = "ACTIVE"
	label = label.left(18)
	var font := canvas.get_theme_default_font()
	var width := clampf(canvas._draw_text_width(label, font, 8) + 10.0, 42.0, rect.size.x + 14.0)
	var badge := Rect2(rect.position + Vector2(rect.size.x * 0.5 - width * 0.5, rect.size.y - 14.0), Vector2(width, 14.0))
	var pulse := 0.54 + absf(sin(canvas.flicker * 5.8)) * 0.22
	canvas.draw_rect(badge, Color(0.0, 0.0, 0.0, 0.78))
	canvas.draw_rect(badge, Color(accent.r, accent.g, accent.b, 0.20 + pulse * 0.12))
	canvas.draw_rect(badge, Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, pulse), false, 1)
	canvas.draw_string(font, badge.position + Vector2(5.0, 10.0), canvas._fit_draw_text(label, font, 8, badge.size.x - 10.0), HORIZONTAL_ALIGNMENT_CENTER, badge.size.x - 10.0, 8, VisualStyle.YELLOW)


func _draw_roulette_room_prop(rect: Rect2, object_data: Dictionary, accent: Color, selected: bool, disabled: bool = false) -> void:
	var table := Rect2(rect.position + Vector2(rect.size.x * 0.06, rect.size.y * 0.48), Vector2(rect.size.x * 0.88, rect.size.y * 0.30))
	canvas.draw_rect(table, Color("#14503c"))
	canvas.draw_rect(table, accent, false, 2.0)
	var wheel_center := rect.position + Vector2(rect.size.x * 0.30, rect.size.y * 0.38)
	var wheel_radius := minf(rect.size.x, rect.size.y) * 0.20
	canvas.draw_circle(wheel_center, wheel_radius, Color("#351322"))
	canvas.draw_circle(wheel_center, wheel_radius * 0.78, VisualStyle.AMBER)
	for index in range(8):
		var angle := float(index) * TAU / 8.0
		canvas.draw_line(wheel_center, wheel_center + Vector2(cos(angle), sin(angle)) * wheel_radius, VisualStyle.SHADOW, 1.0)
	canvas.draw_circle(wheel_center, maxf(2.0, wheel_radius * 0.12), VisualStyle.YELLOW)
	for column in range(4):
		var cell := Rect2(table.position + Vector2(table.size.x * (0.52 + float(column) * 0.10), table.size.y * 0.18), Vector2(table.size.x * 0.08, table.size.y * 0.56))
		canvas.draw_rect(cell, VisualStyle.PINK if column % 2 == 0 else VisualStyle.DARK)
	canvas._draw_game_object_icon(object_data, canvas._centered_icon_rect(rect, 22.0, Vector2(rect.size.x * 0.32, -rect.size.y * 0.25)), accent, selected, disabled)
	if selected: canvas.draw_rect(table.grow(3.0), VisualStyle.WHITE, false, 2.0)
	if disabled: canvas.draw_rect(rect.grow(-2.0), Color(0.0, 0.0, 0.0, 0.48))


func _draw_pull_tab_machine_prop(rect: Rect2, object_data: Dictionary, accent: Color, selected: bool, disabled: bool = false) -> void:
	var phase := float(abs(hash(str(object_data.get("id", object_data.get("label", "pull_tabs"))))) % 1000) / 1000.0
	var pulse := 0.34 + absf(sin(canvas.flicker * (3.0 if selected else 1.7) + phase * TAU)) * (0.26 if selected else 0.12)
	var safe := Rect2(
		rect.position + Vector2(rect.size.x * 0.10, rect.size.y * 0.03),
		Vector2(rect.size.x * 0.80, rect.size.y * 0.92)
	)
	if safe.size.x < 32.0 or safe.size.y < 44.0:
		canvas.draw_rect(rect.grow(-2.0), Color("#111019"))
		return
	var base := Rect2(safe.position + Vector2(safe.size.x * 0.12, safe.size.y * 0.86), Vector2(safe.size.x * 0.76, safe.size.y * 0.10))
	var cabinet := Rect2(safe.position + Vector2(safe.size.x * 0.08, safe.size.y * 0.16), Vector2(safe.size.x * 0.84, safe.size.y * 0.72))
	var flare := Rect2(cabinet.position + Vector2(cabinet.size.x * 0.10, cabinet.size.y * 0.10), Vector2(cabinet.size.x * 0.80, cabinet.size.y * 0.30))
	var tray := Rect2(cabinet.position + Vector2(cabinet.size.x * 0.12, cabinet.size.y * 0.70), Vector2(cabinet.size.x * 0.76, cabinet.size.y * 0.13))
	canvas.draw_rect(Rect2(safe.position + Vector2(safe.size.x * 0.18, safe.size.y * 0.94), Vector2(safe.size.x * 0.64, safe.size.y * 0.035)), Color(accent.r, accent.g, accent.b, 0.22))
	canvas.draw_rect(base, Color("#06060a"))
	canvas.draw_rect(cabinet, Color("#141018"))
	canvas.draw_rect(cabinet, Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.12 + pulse * 0.08), false, 2)
	canvas.draw_rect(Rect2(cabinet.position + Vector2(-safe.size.x * 0.035, cabinet.size.y * 0.08), Vector2(safe.size.x * 0.045, cabinet.size.y * 0.78)), Color(accent.r, accent.g, accent.b, 0.22 + pulse * 0.16))
	canvas.draw_rect(Rect2(cabinet.position + Vector2(cabinet.size.x - safe.size.x * 0.010, cabinet.size.y * 0.08), Vector2(safe.size.x * 0.045, cabinet.size.y * 0.78)), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.18 + pulse * 0.14))
	var marquee := Rect2(safe.position + Vector2(safe.size.x * 0.08, safe.size.y * 0.04), Vector2(safe.size.x * 0.84, safe.size.y * 0.15))
	canvas.draw_rect(marquee, Color("#1f1119"))
	canvas.draw_rect(marquee, Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.16 + pulse * 0.12), false, 2)
	var font := canvas.get_theme_default_font()
	var title := str(object_data.get("label", "PULL TABS")).to_upper()
	canvas.draw_string(font, marquee.position + Vector2(3.0, marquee.size.y * 0.68), canvas._fit_draw_text(title.left(10), font, 8, marquee.size.x - 6.0), HORIZONTAL_ALIGNMENT_CENTER, marquee.size.x - 6.0, 8, VisualStyle.YELLOW)
	canvas.draw_rect(flare, Color("#251520"))
	canvas.draw_rect(flare, Color(accent.r, accent.g, accent.b, 0.18 + pulse * 0.12), false, 1)
	for row in range(4):
		var row_y := flare.position.y + 4.0 + float(row) * maxf(5.0, flare.size.y * 0.22)
		var row_color := canvas._cycle_color(row * 37 + int(phase * 100.0))
		canvas.draw_rect(Rect2(flare.position.x + 5.0, row_y, flare.size.x - 10.0, maxf(2.0, flare.size.y * 0.10)), Color(row_color.r, row_color.g, row_color.b, 0.52))
		for mark in range(3):
			canvas.draw_rect(Rect2(flare.position.x + 9.0 + mark * flare.size.x * 0.24, row_y + 2.0, 5.0, 2.0), Color("#f7e8c8"))
	var window_area := Rect2(cabinet.position + Vector2(cabinet.size.x * 0.13, cabinet.size.y * 0.46), Vector2(cabinet.size.x * 0.74, cabinet.size.y * 0.18))
	for i in range(4):
		var ticket := Rect2(window_area.position + Vector2(float(i) * window_area.size.x * 0.25 + 2.0, 0.0), Vector2(window_area.size.x * 0.20, window_area.size.y))
		canvas.draw_rect(ticket, Color("#f3dfb8"))
		canvas.draw_rect(ticket, Color("#2a1818"), false, 1)
		canvas.draw_line(ticket.position + Vector2(3.0, ticket.size.y * 0.38), ticket.position + Vector2(ticket.size.x - 3.0, ticket.size.y * 0.38), VisualStyle.PINK, 1)
	canvas.draw_rect(tray, Color("#08090d"))
	canvas.draw_rect(tray, Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.16 + pulse * 0.10), false, 1)
	for i in range(3):
		canvas.draw_rect(Rect2(tray.position + Vector2(6.0 + i * tray.size.x * 0.26, tray.size.y * 0.28), Vector2(tray.size.x * 0.20, tray.size.y * 0.34)), Color("#f6dfb6"))
	var plunger := Rect2(cabinet.position + Vector2(cabinet.size.x * 0.76, cabinet.size.y * 0.58), Vector2(cabinet.size.x * 0.11, cabinet.size.y * 0.11))
	canvas.draw_rect(plunger, VisualStyle.PINK)
	canvas.draw_circle(plunger.position + plunger.size * 0.5, maxf(2.0, plunger.size.x * 0.30), VisualStyle.YELLOW)
	if selected:
		canvas.draw_rect(safe.grow(2.0), Color(VisualStyle.WHITE.r, VisualStyle.WHITE.g, VisualStyle.WHITE.b, 0.70), false, 2)
	if disabled:
		canvas.draw_rect(safe, Color(0.0, 0.0, 0.0, 0.48))
		canvas.draw_line(safe.position + Vector2(safe.size.x * 0.12, safe.size.y * 0.20), safe.position + Vector2(safe.size.x * 0.88, safe.size.y * 0.78), VisualStyle.SOFT, 3)


func _draw_slot_cabinet_prop(rect: Rect2, object_data: Dictionary, accent: Color, selected: bool, disabled: bool = false) -> void:
	var static_layer := slot_static_layer(rect, object_data, accent)
	var preview_layer := _slot_prop_preview_layer(object_data)
	var phase := float(static_layer.get("phase", 0.0))
	var profile: Dictionary = static_layer.get("profile", {})
	var runtime := _slot_prop_runtime_state(object_data)
	var preview: Dictionary = preview_layer.get("preview", {})
	var preview_phase := str(preview_layer.get("phase", "idle"))
	var live_preview := bool(preview_layer.get("active", false)) or ["spinning", "win", "near_miss", "bonus", "nudge_chain"].has(preview_phase)
	var pulse_speed := 4.8 if preview_phase == "spinning" else 4.1 if live_preview else 3.5 if selected else 2.1
	var pulse := 0.38 + absf(sin(canvas.flicker * pulse_speed + phase * TAU)) * (0.34 if live_preview else 0.30 if selected else 0.14)
	var safe: Rect2 = static_layer.get("safe", rect)
	var reel_count := int(static_layer.get("reel_count", 3))
	var row_count := int(static_layer.get("row_count", 1))
	var video_feature := bool(static_layer.get("video_feature", false))
	var classic := bool(static_layer.get("classic", true))
	var slot_accent: Color = profile.get("accent", accent)
	var slot_light: Color = profile.get("light", VisualStyle.CYAN)
	var slot_trim: Color = profile.get("trim", VisualStyle.YELLOW)
	var primary: Color = profile.get("primary", Color("#0b0d18"))
	var secondary: Color = profile.get("secondary", Color("#07070c"))
	var glass: Color = profile.get("glass", Color("#f2efe2"))
	var base: Rect2 = static_layer.get("base", Rect2())
	var body: Rect2 = static_layer.get("body", Rect2())
	var topper: Rect2 = static_layer.get("topper", Rect2())
	var screen: Rect2 = static_layer.get("screen", Rect2())
	var feature_panel: Rect2 = static_layer.get("feature_panel", Rect2())
	var deck: Rect2 = static_layer.get("deck", Rect2())
	var rail_alpha := 0.34 + pulse * 0.24
	canvas.draw_rect(Rect2(safe.position + Vector2(safe.size.x * 0.16, safe.size.y * 0.94), Vector2(safe.size.x * 0.68, safe.size.y * 0.035)), Color(slot_accent.r, slot_accent.g, slot_accent.b, 0.22))
	canvas.draw_rect(base, Color("#06060b"))
	canvas.draw_rect(base, Color(slot_trim.r, slot_trim.g, slot_trim.b, 0.14 + pulse * 0.08))
	canvas.draw_rect(body, primary)
	canvas.draw_rect(body, Color(slot_accent.r, slot_accent.g, slot_accent.b, 0.08 + pulse * 0.06), false, 2)
	canvas.draw_rect(Rect2(body.position + Vector2(0, body.size.y * 0.06), Vector2(body.size.x, 3)), Color(1.0, 1.0, 1.0, 0.11))
	canvas.draw_rect(Rect2(body.position + Vector2(-safe.size.x * 0.035, body.size.y * 0.09), Vector2(safe.size.x * 0.045, body.size.y * 0.76)), Color(slot_light.r, slot_light.g, slot_light.b, rail_alpha))
	canvas.draw_rect(Rect2(body.position + Vector2(body.size.x - safe.size.x * 0.010, body.size.y * 0.09), Vector2(safe.size.x * 0.045, body.size.y * 0.76)), Color(slot_accent.r, slot_accent.g, slot_accent.b, rail_alpha))
	canvas.draw_rect(topper, secondary)
	canvas.draw_rect(topper, Color(slot_trim.r, slot_trim.g, slot_trim.b, 0.16 + pulse * 0.12), false, 2)
	_draw_slot_prop_topper(topper, profile, pulse, phase, preview)
	canvas.draw_rect(screen, Color("#03040a"))
	canvas.draw_rect(Rect2(screen.position + Vector2(2, 2), screen.size - Vector2(4, 4)), Color("#06080f"))
	canvas.draw_rect(screen, Color(slot_light.r, slot_light.g, slot_light.b, 0.16 + pulse * 0.08), false, 1)
	_draw_slot_prop_reels(screen, reel_count, row_count, profile, glass, phase, preview_layer)
	_draw_slot_prop_nudge_chain_overlay(screen, preview, profile, phase, pulse)
	if video_feature:
		_draw_slot_prop_feature_panel(feature_panel, profile, pulse, phase, preview)
	else:
		var feature_strip: Rect2 = static_layer.get("feature_strip", Rect2())
		_draw_slot_prop_feature_strip(feature_strip, profile, pulse, phase, preview)
	canvas.draw_rect(deck, Color("#12080f"))
	canvas.draw_rect(deck, Color(slot_trim.r, slot_trim.g, slot_trim.b, 0.18 + pulse * 0.08), false, 1)
	for i in range(5):
		var button_pos := deck.position + Vector2(deck.size.x * (0.14 + float(i) * 0.18), deck.size.y * 0.52)
		var button_color: Color = canvas._cycle_color(i * 29 + int(phase * 100.0)).lightened(0.08)
		if i == 0:
			button_color = slot_accent
		elif i == 4:
			button_color = slot_light
		canvas.draw_circle(button_pos, maxf(2.0, minf(deck.size.x, deck.size.y) * 0.11), button_color)
	_draw_slot_prop_runtime_marker(body, deck, runtime, profile, pulse, preview)
	if classic:
		var lever_x := body.position.x + body.size.x * 0.93
		canvas.draw_line(Vector2(lever_x, body.position.y + body.size.y * 0.28), Vector2(lever_x, body.position.y + body.size.y * 0.55), slot_trim, 2)
		canvas.draw_circle(Vector2(lever_x, body.position.y + body.size.y * 0.25), maxf(2.0, safe.size.x * 0.035), VisualStyle.YELLOW)
	var light_count := int(static_layer.get("light_count", 3))
	for i in range(light_count):
		var t := 0.0 if light_count <= 1 else float(i) / float(light_count - 1)
		var pos := topper.position + Vector2(topper.size.x * t, -1.0)
		var bulb := slot_light if i % 2 == 0 else slot_accent
		canvas.draw_circle(pos, 1.6 + pulse * 1.2, Color(bulb.r, bulb.g, bulb.b, 0.28 + pulse * 0.30))
	if selected:
		canvas.draw_rect(safe.grow(2.0), Color(VisualStyle.WHITE.r, VisualStyle.WHITE.g, VisualStyle.WHITE.b, 0.70), false, 2)
	if disabled:
		canvas.draw_rect(safe, Color(0.0, 0.0, 0.0, 0.48))
		canvas.draw_line(safe.position + Vector2(safe.size.x * 0.12, safe.size.y * 0.20), safe.position + Vector2(safe.size.x * 0.88, safe.size.y * 0.78), VisualStyle.SOFT, 3)


func slot_static_layer(rect: Rect2, object_data: Dictionary, fallback_accent: Color) -> Dictionary:
	var object_id := str(object_data.get("id", object_data.get("label", "generated_machine")))
	var visual := slot_visual_state(object_data)
	var cached_value: Variant = _slot_prop_static_layer_cache.get(object_id, {})
	if typeof(cached_value) == TYPE_DICTIONARY:
		var retained := cached_value as Dictionary
		if is_same(retained.get("visual_ref", {}), visual) \
				and retained.get("rect", Rect2()) == rect \
				and retained.get("fallback_accent", Color.TRANSPARENT) == fallback_accent:
			return retained
	var signature := hash([
		rect,
		fallback_accent,
		visual.get("machine_family", ""),
		visual.get("machine_format", ""),
		visual.get("cabinet_identity", ""),
		visual.get("cabinet_title", ""),
		visual.get("reel_count", null),
		visual.get("row_count", null),
		visual.get("cabinet_palette", {}),
	])
	if typeof(cached_value) == TYPE_DICTIONARY:
		var cached := cached_value as Dictionary
		if int(cached.get("signature", -1)) == signature:
			cached["visual_ref"] = visual
			return cached
	var profile := _slot_prop_profile(object_data, fallback_accent)
	var phase := float(abs(hash(object_id)) % 1000) / 1000.0
	var safe := RoomObjects.slot_frame_rect(rect)
	var format_id := str(profile.get("format_id", "classic_3_reel"))
	var reel_count := maxi(3, int(profile.get("reel_count", 3)))
	var row_count := maxi(1, int(profile.get("row_count", 1)))
	var video_feature := format_id == "video_feature"
	var classic := format_id == "classic_3_reel" or row_count <= 1
	var base := Rect2(safe.position + Vector2(safe.size.x * 0.08, safe.size.y * 0.86), Vector2(safe.size.x * 0.84, safe.size.y * 0.10))
	var body := Rect2(safe.position + Vector2(safe.size.x * 0.08, safe.size.y * 0.15), Vector2(safe.size.x * 0.84, safe.size.y * 0.73))
	var topper := Rect2(safe.position + Vector2(safe.size.x * 0.04, safe.size.y * 0.04), Vector2(safe.size.x * 0.92, safe.size.y * 0.15))
	var screen := Rect2(body.position + Vector2(body.size.x * (0.18 if classic else 0.10), body.size.y * (0.30 if classic else 0.22)), Vector2(body.size.x * (0.64 if classic else 0.80), body.size.y * (0.26 if classic else 0.42)))
	if video_feature:
		screen = Rect2(body.position + Vector2(body.size.x * 0.09, body.size.y * 0.20), Vector2(body.size.x * 0.58, body.size.y * 0.48))
	var feature_panel := Rect2(body.position + Vector2(body.size.x * 0.72, body.size.y * 0.19), Vector2(body.size.x * 0.18, body.size.y * 0.48))
	var deck := Rect2(body.position + Vector2(body.size.x * 0.10, body.size.y * (0.70 if classic else 0.72)), Vector2(body.size.x * 0.80, body.size.y * (0.13 if classic else 0.12)))
	var feature_strip := Rect2(body.position + Vector2(body.size.x * 0.18, body.size.y * (0.60 if classic else 0.66)), Vector2(body.size.x * 0.64, body.size.y * (0.08 if classic else 0.05)))
	var layer := {
		"signature": signature,
		"visual_ref": visual,
		"rect": rect,
		"fallback_accent": fallback_accent,
		"phase": phase,
		"profile": profile,
		"safe": safe,
		"reel_count": reel_count,
		"row_count": row_count,
		"video_feature": video_feature,
		"classic": classic,
		"base": base,
		"body": body,
		"topper": topper,
		"screen": screen,
		"feature_panel": feature_panel,
		"deck": deck,
		"feature_strip": feature_strip,
		"light_count": maxi(3, int(safe.size.x / 16.0)),
	}
	if _slot_prop_static_layer_cache.size() >= SLOT_PROP_STATIC_LAYER_CACHE_LIMIT and not _slot_prop_static_layer_cache.has(object_id):
		_slot_prop_static_layer_cache.erase(_slot_prop_static_layer_cache.keys()[0])
	_slot_prop_static_layer_cache[object_id] = layer
	return layer


func _slot_prop_preview_layer(object_data: Dictionary) -> Dictionary:
	var object_id := str(object_data.get("id", object_data.get("label", "generated_machine")))
	var preview := _slot_prop_preview_state(object_data)
	var cached_value: Variant = _slot_prop_preview_layer_cache.get(object_id, {})
	if typeof(cached_value) == TYPE_DICTIONARY:
		var cached := cached_value as Dictionary
		if is_same(cached.get("preview_ref", {}), preview):
			return cached
	var grid_value: Variant = preview.get("grid", [])
	var grid: Array = grid_value as Array if typeof(grid_value) == TYPE_ARRAY else []
	var reel_count := maxi(grid.size(), maxi(0, int(preview.get("reel_count", 0))))
	var win_row_masks := PackedInt32Array()
	win_row_masks.resize(reel_count)
	var win_cells_value: Variant = preview.get("win_cells", [])
	if typeof(win_cells_value) == TYPE_ARRAY:
		for cell_value in win_cells_value as Array:
			if typeof(cell_value) != TYPE_DICTIONARY:
				continue
			var cell := cell_value as Dictionary
			var reel_index := int(cell.get("reel", -1))
			var row_index := int(cell.get("row", -1))
			if reel_index < 0 or reel_index >= win_row_masks.size() or row_index < 0 or row_index >= 31:
				continue
			win_row_masks[reel_index] = win_row_masks[reel_index] | (1 << row_index)
	var layer := {
		"preview_ref": preview,
		"preview": preview,
		"grid": grid,
		"win_row_masks": win_row_masks,
		"phase": str(preview.get("phase", "idle")),
		"active": bool(preview.get("active", false)),
	}
	if _slot_prop_preview_layer_cache.size() >= SLOT_PROP_PREVIEW_LAYER_CACHE_LIMIT and not _slot_prop_preview_layer_cache.has(object_id):
		_slot_prop_preview_layer_cache.erase(_slot_prop_preview_layer_cache.keys()[0])
	_slot_prop_preview_layer_cache[object_id] = layer
	slot_prop_preview_layer_rebuild_count += 1
	return layer


func slot_visual_state(object_data: Dictionary) -> Dictionary:
	var value: Variant = object_data.get("visual_state", {})
	if typeof(value) == TYPE_DICTIONARY:
		return (value as Dictionary)
	return {}


func _slot_prop_runtime_state(object_data: Dictionary) -> Dictionary:
	var value: Variant = object_data.get("runtime_state", {})
	if typeof(value) == TYPE_DICTIONARY:
		return (value as Dictionary)
	return {}


func _slot_prop_preview_state(object_data: Dictionary) -> Dictionary:
	var visual := slot_visual_state(object_data)
	var value: Variant = visual.get("slot_preview", {})
	if typeof(value) == TYPE_DICTIONARY:
		return (value as Dictionary)
	return {}


func _slot_prop_profile(object_data: Dictionary, fallback_accent: Color) -> Dictionary:
	var visual := slot_visual_state(object_data)
	var family := str(visual.get("machine_family", "")).to_lower()
	var format_id := str(visual.get("machine_format", "")).to_lower()
	var identity := str(visual.get("cabinet_identity", "")).to_lower()
	if format_id.is_empty():
		format_id = "classic_3_reel"
	var title := str(visual.get("cabinet_title", "")).strip_edges().to_upper()
	var reel_count := int(visual.get("reel_count", 5 if format_id != "classic_3_reel" else 3))
	var row_count := int(visual.get("row_count", 3 if format_id != "classic_3_reel" else 1))
	var profile := {
		"identity": identity,
		"family": family,
		"format_id": format_id,
		"title": title,
		"reel_count": reel_count,
		"row_count": row_count,
		"primary": Color("#0b0d18"),
		"secondary": Color("#161020"),
		"accent": fallback_accent,
		"light": VisualStyle.CYAN,
		"trim": VisualStyle.YELLOW,
		"glass": Color("#f2efe2"),
		"marker": "generic",
	}
	match identity:
		"em_bumper_drop":
			profile.merge({
				"title": "EM BUMP",
				"primary": Color("#3b2418"),
				"secondary": Color("#15100c"),
				"accent": Color("#c99242"),
				"light": Color("#ffe48a"),
				"trim": Color("#b77b35"),
				"glass": Color("#f6e6c8"),
				"marker": "bumpers",
			}, true)
		"lane_multiball":
			profile.merge({
				"title": "LANES",
				"primary": Color("#20304d"),
				"secondary": Color("#080b14"),
				"accent": Color("#ff7a2f"),
				"light": Color("#59d8ff"),
				"trim": Color("#ffd45a"),
				"glass": Color("#d9fbff"),
				"marker": "lanes",
			}, true)
		"full_table":
			profile.merge({
				"title": "TABLE",
				"primary": Color("#141827"),
				"secondary": Color("#05070f"),
				"accent": Color("#6ff3ff"),
				"light": Color("#ff4fd8"),
				"trim": Color("#f8fafc"),
				"glass": Color("#dffbff"),
				"marker": "table",
			}, true)
		"heritage":
			profile.merge({
				"title": "HERITAGE",
				"primary": Color("#352110"),
				"secondary": Color("#160d07"),
				"accent": Color("#d09a42"),
				"light": Color("#f3d27a"),
				"trim": Color("#7b3f1a"),
				"glass": Color("#f8dfad"),
				"marker": "horns",
			}, true)
		"ways":
			profile.merge({
				"title": "WAYS",
				"primary": Color("#5b2c17"),
				"secondary": Color("#130907"),
				"accent": Color("#ef6a24"),
				"light": Color("#ffd16a"),
				"trim": Color("#f4c15d"),
				"glass": Color("#ffe0a5"),
				"marker": "sunset",
			}, true)
		"link_arena":
			profile.merge({
				"title": "LINK",
				"primary": Color("#25140d"),
				"secondary": Color("#070504"),
				"accent": Color("#ffb44f"),
				"light": Color("#65f0ff"),
				"trim": Color("#d94c26"),
				"glass": Color("#ffe0ad"),
				"marker": "wheel",
			}, true)
		_:
			if family == "buffalo":
				profile.merge({
					"primary": Color("#432514"),
					"secondary": Color("#120807"),
					"accent": Color("#ef6a24"),
					"light": Color("#ffd16a"),
					"trim": Color("#c9903d"),
					"glass": Color("#ffe0a5"),
					"marker": "sunset",
				}, true)
			elif format_id == "video_feature":
				profile.merge({
					"primary": Color("#141827"),
					"secondary": Color("#05070f"),
					"accent": Color("#6ff3ff"),
					"light": Color("#ff4fd8"),
					"trim": Color("#f8fafc"),
					"glass": Color("#dffbff"),
					"marker": "table",
				}, true)
	var palette := RoomObjects.dictionary_view(visual.get("cabinet_palette"))
	for key in ["primary", "secondary", "accent", "light", "trim", "glass"]:
		var color_text := str(palette.get(key, "")).strip_edges()
		if not color_text.is_empty():
			profile[key] = Color(color_text)
	return profile


func _draw_slot_prop_topper(topper: Rect2, profile: Dictionary, pulse: float, phase: float, preview: Dictionary = {}) -> void:
	var accent_color: Color = profile.get("accent", VisualStyle.PINK)
	var light_color: Color = profile.get("light", VisualStyle.CYAN)
	var trim_color: Color = profile.get("trim", VisualStyle.YELLOW)
	var marker := str(profile.get("marker", "generic"))
	var preview_phase := str(preview.get("phase", "idle"))
	match marker:
		"horns":
			var center := topper.position + topper.size * 0.5
			canvas.draw_line(center + Vector2(-8, 2), center + Vector2(-topper.size.x * 0.34, -topper.size.y * 0.20), trim_color, 2)
			canvas.draw_line(center + Vector2(8, 2), center + Vector2(topper.size.x * 0.34, -topper.size.y * 0.20), trim_color, 2)
			var head_color := light_color if preview_phase == "win" else accent_color
			canvas.draw_circle(center + Vector2(0, -pulse * 1.8 if preview_phase == "bonus" else 0), maxf(3.0, topper.size.y * 0.22), head_color)
		"sunset":
			for i in range(3):
				var band_y := topper.position.y + topper.size.y * (0.20 + float(i) * 0.20)
				canvas.draw_rect(Rect2(topper.position.x + 4.0, band_y, topper.size.x - 8.0, maxf(2.0, topper.size.y * 0.10)), Color(accent_color.r, accent_color.g, accent_color.b, 0.20 + float(i) * 0.12))
			canvas.draw_circle(topper.position + Vector2(topper.size.x * 0.72, topper.size.y * 0.42), maxf(3.0, topper.size.y * 0.16), light_color)
		"lanes":
			for i in range(4):
				var x := topper.position.x + topper.size.x * (0.18 + float(i) * 0.16)
				canvas.draw_line(Vector2(x, topper.position.y + topper.size.y * 0.72), Vector2(x + topper.size.x * 0.10, topper.position.y + topper.size.y * 0.20), Color(light_color.r, light_color.g, light_color.b, 0.50 + pulse * 0.20), 1)
		"table":
			canvas.draw_rect(Rect2(topper.position + Vector2(5.0, topper.size.y * 0.25), Vector2(topper.size.x - 10.0, maxf(3.0, topper.size.y * 0.16))), Color(light_color.r, light_color.g, light_color.b, 0.34 + pulse * 0.22))
			canvas.draw_rect(Rect2(topper.position + Vector2(5.0, topper.size.y * 0.54), Vector2(topper.size.x - 10.0, maxf(3.0, topper.size.y * 0.16))), Color(accent_color.r, accent_color.g, accent_color.b, 0.34 + pulse * 0.22))
		"wheel":
			var wheel := topper.position + Vector2(topper.size.x * 0.75, topper.size.y * 0.48)
			var wheel_angle := canvas.flicker * (2.8 if preview_phase == "bonus" else 1.2)
			canvas.draw_circle(wheel, maxf(4.0, topper.size.y * 0.25), Color(light_color.r, light_color.g, light_color.b, 0.24 + pulse * 0.18))
			canvas.draw_line(wheel, wheel + Vector2(cos(wheel_angle), sin(wheel_angle)) * maxf(4.0, topper.size.y * 0.24), trim_color, 1)
			canvas.draw_circle(wheel, maxf(2.0, topper.size.y * 0.11), trim_color)
		_:
			for i in range(3):
				var score := Rect2(topper.position + Vector2(topper.size.x * (0.17 + float(i) * 0.22), topper.size.y * 0.24), Vector2(topper.size.x * 0.13, topper.size.y * 0.24))
				canvas.draw_rect(score, Color("#05050a"))
				canvas.draw_rect(score, Color(trim_color.r, trim_color.g, trim_color.b, 0.22 + pulse * 0.10), false, 1)
	var font := canvas.get_theme_default_font()
	var title_size := clampi(int(topper.size.y * 0.34), 7, 13)
	var title := str(profile.get("title", "")).left(10)
	var status := str(preview.get("status_label", "")).strip_edges()
	if not status.is_empty() and preview_phase != "idle":
		title = status.left(10)
	if not title.is_empty():
		canvas.draw_string(font, topper.position + Vector2(4.0, topper.size.y * 0.66), canvas._fit_draw_text(title, font, title_size, topper.size.x - 8.0), HORIZONTAL_ALIGNMENT_CENTER, topper.size.x - 8.0, title_size, VisualStyle.YELLOW)


func _draw_slot_prop_reels(screen: Rect2, reel_count: int, row_count: int, profile: Dictionary, glass: Color, phase: float, preview_layer: Dictionary = {}) -> void:
	var family := str(profile.get("family", ""))
	var light_color: Color = profile.get("light", VisualStyle.CYAN)
	var preview_phase := str(preview_layer.get("phase", "idle"))
	var spin_active := preview_phase == "spinning"
	var reel_gap := maxf(1.0, screen.size.x * 0.020)
	var reel_w := (screen.size.x - reel_gap * float(reel_count + 1)) / float(reel_count)
	var reel_h := screen.size.y * 0.76
	for i in range(reel_count):
		var reel := Rect2(screen.position + Vector2(reel_gap + float(i) * (reel_w + reel_gap), screen.size.y * 0.12), Vector2(reel_w, reel_h))
		canvas.draw_rect(reel, glass)
		canvas.draw_rect(reel, Color("#0f1220"), false, 1)
		if row_count <= 1:
			if spin_active:
				var cell_h := reel.size.y * 0.42
				var scroll := fposmod(canvas.flicker * (42.0 + float(i) * 5.0), cell_h)
				for band in range(3):
					var symbol_rect := Rect2(reel.position + Vector2(reel.size.x * 0.18, reel.size.y * 0.06 + float(band) * cell_h - scroll), Vector2(reel.size.x * 0.64, cell_h * 0.70))
					_draw_slot_prop_symbol(symbol_rect, _slot_prop_preview_symbol(preview_layer, i, band), family, i + band, phase, false)
			else:
				var symbol := Rect2(reel.position + reel.size * 0.22, reel.size * 0.56)
				_draw_slot_prop_symbol(symbol, _slot_prop_preview_symbol(preview_layer, i, 0), family, i, phase, _slot_prop_preview_cell_highlight(preview_layer, i, 0))
		else:
			var cell_gap := maxf(1.0, reel.size.y * 0.035)
			var cell_h := (reel.size.y - cell_gap * float(row_count + 1)) / float(row_count)
			var scroll := fposmod(canvas.flicker * (38.0 + float(i) * 4.0), cell_h + cell_gap) if spin_active else 0.0
			for row in range(row_count):
				var cell := Rect2(reel.position + Vector2(reel.size.x * 0.18, cell_gap + float(row) * (cell_h + cell_gap) - scroll), Vector2(reel.size.x * 0.64, cell_h))
				var symbol_id := _slot_prop_preview_symbol(preview_layer, i, row + (1 if spin_active else 0))
				if symbol_id == "BLANK" and row == 1:
					symbol_id = "BUFFALO" if family == "buffalo" and i % 2 == 0 else "BALL"
				var highlight := _slot_prop_preview_cell_highlight(preview_layer, i, row)
				_draw_slot_prop_symbol(cell, symbol_id, family, i + row * 7, phase, highlight)
			if spin_active:
				canvas.draw_rect(reel, Color(light_color.r, light_color.g, light_color.b, 0.10 + absf(sin(canvas.flicker * 10.0 + float(i))) * 0.12))


func _slot_prop_symbol_color(family: String, index: int, phase: float) -> Color:
	if family == "buffalo":
		var colors := [Color("#f4c15d"), Color("#7b3f1a"), Color("#ef6a24"), Color("#ffd16a")]
		return colors[posmod(index + int(phase * 10.0), colors.size())]
	var pinball_colors := [VisualStyle.PINK, VisualStyle.CYAN, VisualStyle.YELLOW, VisualStyle.ORANGE]
	return pinball_colors[posmod(index + int(phase * 10.0), pinball_colors.size())]


func _slot_prop_symbol_color_for_id(symbol: String, family: String, index: int, phase: float) -> Color:
	match symbol:
		"GOLD_TOKEN", "COIN":
			return Color("#ffd45a")
		"BUFFALO":
			return Color("#c67832")
		"SUNSET", "SUNSET_2X", "SUNSET_3X", "WILD", "DOUBLE", "DOUBLE_7":
			return Color("#65f0ff")
		"7":
			return Color("#ff3f75")
		"BAR":
			return Color("#f8fafc")
		"CHERRY":
			return Color("#ff4f5f")
		"BALL", "BUMPER", "SPINNER":
			return Color("#59d8ff")
		"BLANK", "":
			return Color("#1b1d2d")
		_:
			return _slot_prop_symbol_color(family, index, phase)


func _slot_prop_symbol_short(symbol: String) -> String:
	match symbol:
		"GOLD_TOKEN", "COIN":
			return "$"
		"SUNSET_2X", "DOUBLE", "DOUBLE_7":
			return "2"
		"SUNSET_3X":
			return "3"
		"BUFFALO":
			return "B"
		"CHERRY":
			return "C"
		"BUMPER":
			return "O"
		"SPINNER":
			return "*"
		"BALL":
			return "o"
		"WOLF":
			return "W"
		"HORSE":
			return "H"
		"EAGLE":
			return "E"
		"ELK":
			return "E"
		"BLANK", "":
			return ""
		_:
			return symbol.left(1)


func _draw_slot_prop_symbol(rect: Rect2, symbol: String, family: String, index: int, phase: float, highlight: bool = false) -> void:
	if rect.size.x <= 1.0 or rect.size.y <= 1.0:
		return
	var color := _slot_prop_symbol_color_for_id(symbol, family, index, phase)
	var alpha := 0.94 if symbol != "BLANK" else 0.36
	if symbol == "GOLD_TOKEN" or symbol == "COIN":
		var center := rect.position + rect.size * 0.5
		var radius := minf(rect.size.x, rect.size.y) * 0.42
		canvas.draw_circle(center, radius, Color(color.r, color.g, color.b, alpha))
		canvas.draw_circle(center + Vector2(-radius * 0.24, -radius * 0.24), radius * 0.28, Color(1.0, 1.0, 1.0, 0.42))
		canvas.draw_circle(center, radius * 0.72, Color("#7b4f13"), false, 1)
	else:
		canvas.draw_rect(rect, Color(color.r, color.g, color.b, alpha))
		canvas.draw_rect(rect.grow(-1.0), Color(1.0, 1.0, 1.0, 0.11), false, 1)
	if highlight:
		canvas.draw_rect(rect.grow(1.5), Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.66), false, 2)
	var label := _slot_prop_symbol_short(symbol)
	if not label.is_empty() and rect.size.x >= 8.0 and rect.size.y >= 8.0:
		var font := canvas.get_theme_default_font()
		var label_size := clampi(int(minf(rect.size.x, rect.size.y) * 0.62), 6, 10)
		canvas.draw_string(font, rect.position + Vector2(1.0, rect.size.y * 0.68), canvas._fit_draw_text(label, font, label_size, rect.size.x - 2.0), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 2.0, label_size, Color("#070812"))


func _slot_prop_preview_symbol(preview_layer: Dictionary, reel_index: int, row_index: int) -> String:
	var grid_value: Variant = preview_layer.get("grid", [])
	var grid: Array = grid_value as Array if typeof(grid_value) == TYPE_ARRAY else []
	if grid.is_empty():
		return "BLANK"
	var safe_reel := posmod(reel_index, grid.size())
	if typeof(grid[safe_reel]) != TYPE_ARRAY:
		return "BLANK"
	var column: Array = grid[safe_reel] as Array
	if column.is_empty():
		return "BLANK"
	return str(column[posmod(row_index, column.size())])


func _slot_prop_preview_cell_highlight(preview_layer: Dictionary, reel_index: int, row_index: int) -> bool:
	var masks_value: Variant = preview_layer.get("win_row_masks", PackedInt32Array())
	if typeof(masks_value) != TYPE_PACKED_INT32_ARRAY:
		return false
	var masks := masks_value as PackedInt32Array
	return reel_index >= 0 and reel_index < masks.size() and row_index >= 0 and row_index < 31 \
		and (masks[reel_index] & (1 << row_index)) != 0


func _draw_slot_prop_feature_strip(strip: Rect2, profile: Dictionary, pulse: float, phase: float, preview: Dictionary = {}) -> void:
	var marker := str(profile.get("marker", "generic"))
	var accent_color: Color = profile.get("accent", VisualStyle.PINK)
	var light_color: Color = profile.get("light", VisualStyle.CYAN)
	var bonus := RoomObjects.dictionary_view(preview.get("bonus"))
	var bonus_active := bool(bonus.get("active", false))
	canvas.draw_rect(strip, Color("#07070c"))
	canvas.draw_rect(strip, Color(accent_color.r, accent_color.g, accent_color.b, 0.16 + pulse * (0.18 if bonus_active else 0.10)), false, 1)
	match marker:
		"bumpers":
			for i in range(3):
				canvas.draw_circle(strip.position + Vector2(strip.size.x * (0.25 + float(i) * 0.25), strip.size.y * 0.50), maxf(2.0, strip.size.y * 0.24), canvas._cycle_color(i * 33))
		"lanes":
			for i in range(5):
				var x := strip.position.x + strip.size.x * (0.12 + float(i) * 0.18)
				canvas.draw_line(Vector2(x, strip.position.y + strip.size.y * 0.78), Vector2(x + strip.size.x * 0.10, strip.position.y + strip.size.y * 0.20), light_color, 1)
		"sunset", "horns":
			canvas.draw_rect(Rect2(strip.position + Vector2(strip.size.x * 0.12, strip.size.y * 0.35), Vector2(strip.size.x * 0.76, maxf(2.0, strip.size.y * 0.20))), Color(light_color.r, light_color.g, light_color.b, 0.44))
			canvas.draw_rect(Rect2(strip.position + Vector2(strip.size.x * 0.32, strip.size.y * 0.20), Vector2(strip.size.x * 0.18, strip.size.y * 0.42)), Color("#22130b"))
		_:
			for i in range(4):
				var x := strip.position.x + fposmod(phase * strip.size.x + float(i) * strip.size.x * 0.25, strip.size.x)
				canvas.draw_rect(Rect2(x, strip.position.y + strip.size.y * 0.30, maxf(3.0, strip.size.x * 0.08), maxf(2.0, strip.size.y * 0.34)), Color(light_color.r, light_color.g, light_color.b, 0.42))
	if bonus_active:
		var total := maxi(1, int(bonus.get("total_steps", bonus.get("remaining_steps", 1))))
		var remaining := clampi(int(bonus.get("remaining_steps", 0)), 0, total)
		var filled := 1.0 - float(remaining) / float(total)
		canvas.draw_rect(Rect2(strip.position + Vector2(2.0, strip.size.y - 4.0), Vector2(maxf(2.0, (strip.size.x - 4.0) * filled), 2.0)), Color(light_color.r, light_color.g, light_color.b, 0.72))


func _draw_slot_prop_feature_panel(panel: Rect2, profile: Dictionary, pulse: float, phase: float, preview: Dictionary = {}) -> void:
	var marker := str(profile.get("marker", "generic"))
	var accent_color: Color = profile.get("accent", VisualStyle.PINK)
	var light_color: Color = profile.get("light", VisualStyle.CYAN)
	var trim_color: Color = profile.get("trim", VisualStyle.YELLOW)
	var bonus := RoomObjects.dictionary_view(preview.get("bonus"))
	var bonus_active := bool(bonus.get("active", false))
	canvas.draw_rect(panel, Color("#05060b"))
	canvas.draw_rect(panel, Color(light_color.r, light_color.g, light_color.b, 0.12 + pulse * (0.20 if bonus_active else 0.12)), false, 1)
	match marker:
		"wheel":
			var center := panel.position + panel.size * Vector2(0.50, 0.32)
			canvas.draw_circle(center, maxf(5.0, panel.size.x * 0.34), Color(light_color.r, light_color.g, light_color.b, 0.26 + pulse * 0.16))
			canvas.draw_circle(center, maxf(2.0, panel.size.x * 0.12), trim_color)
			for i in range(4):
				canvas.draw_rect(Rect2(panel.position + Vector2(panel.size.x * 0.22, panel.size.y * (0.58 + float(i) * 0.09)), Vector2(panel.size.x * 0.56, maxf(2.0, panel.size.y * 0.035))), Color(accent_color.r, accent_color.g, accent_color.b, 0.35 + float(i) * 0.08))
		"table":
			var playfield := Rect2(panel.position + Vector2(panel.size.x * 0.16, panel.size.y * 0.12), Vector2(panel.size.x * 0.68, panel.size.y * 0.72))
			canvas.draw_rect(playfield, Color("#10151d"))
			canvas.draw_line(playfield.position + Vector2(playfield.size.x * 0.22, playfield.size.y * 0.80), playfield.position + Vector2(playfield.size.x * 0.46, playfield.size.y * 0.62), accent_color, 2)
			canvas.draw_line(playfield.position + Vector2(playfield.size.x * 0.78, playfield.size.y * 0.80), playfield.position + Vector2(playfield.size.x * 0.54, playfield.size.y * 0.62), light_color, 2)
			canvas.draw_circle(playfield.position + Vector2(playfield.size.x * 0.52, playfield.size.y * 0.34), maxf(2.0, playfield.size.x * 0.12), trim_color)
		_:
			for i in range(5):
				var y := panel.position.y + panel.size.y * (0.14 + float(i) * 0.15)
				var band_color := canvas._cycle_color(i * 41 + int(phase * 100.0))
				canvas.draw_rect(Rect2(panel.position.x + panel.size.x * 0.20, y, panel.size.x * 0.60, maxf(2.0, panel.size.y * 0.04)), Color(band_color.r, band_color.g, band_color.b, 0.46))
	if bonus_active:
		var remaining := int(bonus.get("remaining_steps", bonus.get("free_spins", 0)))
		var font := canvas.get_theme_default_font()
		var bonus_text := "B" + str(remaining)
		canvas.draw_string(font, panel.position + Vector2(1.0, panel.size.y - 5.0), canvas._fit_draw_text(bonus_text, font, 7, panel.size.x - 2.0), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x - 2.0, 7, trim_color)


func _draw_slot_prop_nudge_chain_overlay(screen: Rect2, preview: Dictionary, profile: Dictionary, phase: float, pulse: float) -> void:
	var chain := RoomObjects.dictionary_view(preview.get("nudge_chain"))
	if not bool(chain.get("active", false)):
		return
	var coins := RoomObjects.array_view(chain.get("coins"))
	var row_count := maxi(1, int(preview.get("row_count", 1)))
	var active_index := clampi(int(chain.get("active_index", 0)), 0, maxi(0, coins.size() - 1))
	var active_coin := RoomObjects.dictionary_view(coins[active_index]) if active_index < coins.size() else {}
	var active_row := clampi(int(active_coin.get("row", active_index)), 0, row_count - 1)
	var side := str(active_coin.get("side", "left"))
	var trim_color: Color = profile.get("trim", VisualStyle.YELLOW)
	var light_color: Color = profile.get("light", VisualStyle.CYAN)
	var accent_color: Color = profile.get("accent", VisualStyle.PINK)
	var row_h := screen.size.y * 0.76 / float(row_count)
	var y := screen.position.y + screen.size.y * 0.12 + row_h * (float(active_row) + 0.5)
	var peek := 0.22 + 0.78 * absf(sin(canvas.flicker * 3.9 + phase * TAU))
	var radius := clampf(minf(screen.size.x, screen.size.y) * 0.09, 3.0, 9.0)
	var edge_x := screen.position.x + 2.0 if side == "left" else screen.end.x - 2.0
	var x := edge_x - radius + peek * radius * 2.0 if side == "left" else edge_x + radius - peek * radius * 2.0
	var zone := Rect2(Vector2(edge_x - radius * 1.5, y - radius * 1.6), Vector2(radius * 3.0, radius * 3.2))
	canvas.draw_rect(zone, Color(accent_color.r, accent_color.g, accent_color.b, 0.24 + pulse * 0.22), false, 1)
	canvas.draw_circle(Vector2(x, y), radius, Color(trim_color.r, trim_color.g, trim_color.b, 0.92))
	canvas.draw_circle(Vector2(x - radius * 0.25, y - radius * 0.25), radius * 0.28, Color(1.0, 1.0, 1.0, 0.45))
	var collected := int(chain.get("collected_count", 0))
	if collected > 0:
		var font := canvas.get_theme_default_font()
		var chain_text := str(collected) + "/$" + str(int(chain.get("banked_payout", 0)))
		canvas.draw_string(font, screen.position + Vector2(2.0, screen.size.y - 3.0), canvas._fit_draw_text(chain_text, font, 7, screen.size.x - 4.0), HORIZONTAL_ALIGNMENT_CENTER, screen.size.x - 4.0, 7, light_color)


func _draw_slot_prop_runtime_marker(body: Rect2, deck: Rect2, runtime: Dictionary, profile: Dictionary, pulse: float, preview: Dictionary = {}) -> void:
	var visual_payout := 0
	var payout := maxi(int(preview.get("payout", runtime.get("slot_last_payout", visual_payout))), 0)
	var bonus := RoomObjects.dictionary_view(preview.get("bonus"))
	var free_spins := int(bonus.get("free_spins", runtime.get("slot_free_spins", 0)))
	var bonus_active := bool(bonus.get("active", runtime.get("slot_bonus_active", false)))
	var pending_feature := bool(preview.get("pending_feature", runtime.get("slot_pending_feature", bonus_active)))
	var autoplay := bool(preview.get("autoplay_active", runtime.get("slot_autoplay_active", false)))
	var preview_phase := str(preview.get("phase", runtime.get("slot_preview_phase", "")))
	var trim_color: Color = profile.get("trim", VisualStyle.YELLOW)
	var light_color: Color = profile.get("light", VisualStyle.CYAN)
	var accent_color: Color = profile.get("accent", VisualStyle.PINK)
	if payout > 0:
		var win_strip := Rect2(deck.position + Vector2(deck.size.x * 0.12, -deck.size.y * 0.52), Vector2(deck.size.x * 0.76, maxf(3.0, deck.size.y * 0.28)))
		canvas.draw_rect(win_strip, Color(trim_color.r, trim_color.g, trim_color.b, 0.34 + pulse * 0.24))
		for i in range(3):
			canvas.draw_circle(win_strip.position + Vector2(win_strip.size.x * (0.24 + float(i) * 0.26), win_strip.size.y * 0.50), maxf(1.5, win_strip.size.y * 0.24), VisualStyle.YELLOW)
	if free_spins > 0 or bonus_active or pending_feature:
		var bonus_lamp := body.position + Vector2(body.size.x * 0.12, body.size.y * 0.12)
		var lamp_radius := maxf(2.0, body.size.x * (0.052 if pending_feature else 0.035))
		canvas.draw_circle(bonus_lamp, lamp_radius * 1.75, Color(light_color.r, light_color.g, light_color.b, 0.14 + pulse * 0.18))
		canvas.draw_circle(bonus_lamp, lamp_radius, Color(light_color.r, light_color.g, light_color.b, 0.62 + pulse * 0.30))
	if autoplay:
		var auto_lamp := body.position + Vector2(body.size.x * 0.88, body.size.y * 0.12)
		canvas.draw_circle(auto_lamp, maxf(2.0, body.size.x * 0.035), Color(accent_color.r, accent_color.g, accent_color.b, 0.52 + pulse * 0.28))
	if preview_phase == "spinning":
		var sweep_x := body.position.x + fposmod(canvas.flicker * 42.0, body.size.x)
		canvas.draw_rect(Rect2(Vector2(sweep_x, body.position.y + body.size.y * 0.25), Vector2(3.0, body.size.y * 0.40)), Color(light_color.r, light_color.g, light_color.b, 0.26))
	elif preview_phase == "near_miss":
		canvas.draw_rect(Rect2(deck.position + Vector2(deck.size.x * 0.16, -deck.size.y * 0.44), Vector2(deck.size.x * 0.68, maxf(3.0, deck.size.y * 0.22))), Color(accent_color.r, accent_color.g, accent_color.b, 0.26 + pulse * 0.18))
	var caption := str(preview.get("status_label", runtime.get("slot_preview_phase", ""))).strip_edges().to_upper()
	if pending_feature:
		caption = "FEATURE"
	if caption.is_empty() and autoplay:
		caption = "AUTO"
	if not caption.is_empty():
		var font := canvas.get_theme_default_font()
		var label_rect := Rect2(deck.position + Vector2(deck.size.x * 0.12, deck.size.y * 0.08), Vector2(deck.size.x * 0.76, deck.size.y * 0.36))
		canvas.draw_rect(label_rect, Color(0.0, 0.0, 0.0, 0.52))
		canvas.draw_string(font, label_rect.position + Vector2(2.0, label_rect.size.y - 2.0), canvas._fit_draw_text(caption.left(8), font, 7, label_rect.size.x - 4.0), HORIZONTAL_ALIGNMENT_CENTER, label_rect.size.x - 4.0, 7, trim_color if preview_phase == "win" else light_color)


func _draw_video_poker_machine_prop(rect: Rect2, object_data: Dictionary, _accent: Color, selected: bool, disabled: bool = false) -> void:
	var visual: Dictionary = object_data.get("visual_state", {})
	var accent := Color(visual.get("primary", "#19d6ff"))
	var contrast := Color(visual.get("secondary", "#ff4fd8"))
	var phase := float(abs(hash(str(object_data.get("id", object_data.get("label", "video_poker"))))) % 1000) / 1000.0
	var pulse := 0.34 + absf(sin(canvas.flicker * (3.2 if selected else 1.8) + phase * TAU)) * (0.30 if selected else 0.13)
	var safe := Rect2(
		rect.position + Vector2(rect.size.x * 0.09, rect.size.y * 0.04),
		Vector2(rect.size.x * 0.82, rect.size.y * 0.91)
	)
	if safe.size.x < 36.0 or safe.size.y < 46.0:
		canvas.draw_rect(rect.grow(-2.0), Color("#10121d"))
		return
	var base := Rect2(safe.position + Vector2(safe.size.x * 0.12, safe.size.y * 0.86), Vector2(safe.size.x * 0.76, safe.size.y * 0.10))
	var cabinet := Rect2(safe.position + Vector2(safe.size.x * 0.09, safe.size.y * 0.13), Vector2(safe.size.x * 0.82, safe.size.y * 0.75))
	var marquee := Rect2(safe.position + Vector2(safe.size.x * 0.14, safe.size.y * 0.04), Vector2(safe.size.x * 0.72, safe.size.y * 0.13))
	var screen := Rect2(cabinet.position + Vector2(cabinet.size.x * 0.10, cabinet.size.y * 0.18), Vector2(cabinet.size.x * 0.80, cabinet.size.y * 0.42))
	var paytable := Rect2(screen.position + Vector2(screen.size.x * 0.08, screen.size.y * 0.10), Vector2(screen.size.x * 0.84, screen.size.y * 0.16))
	var deck := Rect2(cabinet.position + Vector2(cabinet.size.x * 0.10, cabinet.size.y * 0.66), Vector2(cabinet.size.x * 0.80, cabinet.size.y * 0.16))
	var cabinet_glow := Color(accent.r, accent.g, accent.b, 0.08 + pulse * 0.06)
	canvas.draw_rect(Rect2(safe.position + Vector2(safe.size.x * 0.20, safe.size.y * 0.94), Vector2(safe.size.x * 0.60, safe.size.y * 0.035)), Color(accent.r, accent.g, accent.b, 0.22))
	canvas.draw_rect(base, Color("#06070d"))
	canvas.draw_rect(base, Color(accent.r, accent.g, accent.b, 0.10 + pulse * 0.08))
	canvas.draw_rect(cabinet, Color(visual.get("body", "#111a2b")))
	canvas.draw_rect(cabinet, cabinet_glow, false, 2)
	canvas.draw_rect(Rect2(cabinet.position + Vector2(-safe.size.x * 0.035, cabinet.size.y * 0.12), Vector2(safe.size.x * 0.05, cabinet.size.y * 0.70)), Color(accent.r, accent.g, accent.b, 0.24 + pulse * 0.20))
	canvas.draw_rect(Rect2(cabinet.position + Vector2(cabinet.size.x - safe.size.x * 0.015, cabinet.size.y * 0.12), Vector2(safe.size.x * 0.05, cabinet.size.y * 0.70)), Color(contrast.r, contrast.g, contrast.b, 0.22 + pulse * 0.18))
	canvas.draw_rect(marquee, Color(visual.get("body", "#111a2b")))
	canvas.draw_rect(marquee, Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.14 + pulse * 0.12), false, 2)
	var font := canvas.get_theme_default_font()
	var title_size := clampi(int(marquee.size.y * 0.40), 7, 12)
	canvas.draw_string(font, marquee.position + Vector2(4.0, marquee.size.y * 0.66), canvas._fit_draw_text(str(visual.get("machine", "Video Poker")).to_upper(), font, title_size, marquee.size.x - 8.0), HORIZONTAL_ALIGNMENT_CENTER, marquee.size.x - 8.0, title_size, accent)
	canvas.draw_rect(screen, VisualStyle.SHADOW)
	canvas.draw_rect(Rect2(screen.position + Vector2(2, 2), screen.size - Vector2(4, 4)), Color(visual.get("glass", "#071323")))
	canvas.draw_rect(screen, Color(accent.r, accent.g, accent.b, 0.22 + pulse * 0.14), false, 1)
	canvas.draw_rect(paytable, Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.18 + pulse * 0.10))
	for row in range(2):
		var row_y := paytable.position.y + 2.0 + float(row) * maxf(3.0, paytable.size.y * 0.34)
		canvas.draw_line(Vector2(paytable.position.x + 3.0, row_y), Vector2(paytable.position.x + paytable.size.x - 3.0, row_y), Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.28), 1)
	var card_gap := maxf(1.0, screen.size.x * 0.025)
	var card_w := (screen.size.x - card_gap * 6.0) / 5.0
	var card_h := screen.size.y * 0.40
	for i in range(5):
		var card := Rect2(screen.position + Vector2(card_gap + float(i) * (card_w + card_gap), screen.size.y * 0.46), Vector2(card_w, card_h))
		canvas.draw_rect(card, Color("#f5f1df"))
		canvas.draw_rect(card, Color("#111423"), false, 1)
		var pip_color := contrast if i % 2 == 0 else VisualStyle.SHADOW
		canvas.draw_rect(Rect2(card.position + Vector2(card.size.x * 0.24, card.size.y * 0.22), Vector2(maxf(2.0, card.size.x * 0.32), maxf(2.0, card.size.y * 0.22))), pip_color)
		canvas.draw_rect(Rect2(card.position + Vector2(card.size.x * 0.46, card.size.y * 0.56), Vector2(maxf(2.0, card.size.x * 0.28), maxf(2.0, card.size.y * 0.20))), accent)
	canvas.draw_rect(deck, Color("#170911"))
	canvas.draw_rect(deck, Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.20 + pulse * 0.08), false, 1)
	for i in range(5):
		var hold_button := deck.position + Vector2(deck.size.x * (0.14 + float(i) * 0.18), deck.size.y * 0.36)
		canvas.draw_rect(Rect2(hold_button - Vector2(3.0, 2.0), Vector2(6.0, 4.0)), VisualStyle.AMBER if i % 2 == 0 else accent)
	for i in range(3):
		var button_pos := deck.position + Vector2(deck.size.x * (0.28 + float(i) * 0.22), deck.size.y * 0.74)
		canvas.draw_circle(button_pos, maxf(2.0, minf(deck.size.x, deck.size.y) * 0.11), [accent, contrast, VisualStyle.YELLOW][i])
	var bill_slot := Rect2(cabinet.position + Vector2(cabinet.size.x * 0.66, cabinet.size.y * 0.84), Vector2(cabinet.size.x * 0.18, maxf(3.0, cabinet.size.y * 0.035)))
	canvas.draw_rect(bill_slot, VisualStyle.SHADOW)
	canvas.draw_rect(Rect2(bill_slot.position + Vector2(2, 1), bill_slot.size - Vector2(4, 2)), VisualStyle.AMBER)
	var light_count := maxi(4, int(safe.size.x / 15.0))
	for i in range(light_count):
		var t := 0.0 if light_count <= 1 else float(i) / float(light_count - 1)
		var pos := marquee.position + Vector2(marquee.size.x * t, -1.0)
		var glow := 0.55 + 0.44 * sin(canvas.flicker * 5 + i)
		var lamp := accent if i%2 == 0 else contrast
		canvas.draw_circle(pos, 3.0, Color(lamp, glow*0.34))
		canvas.draw_circle(pos, 1.4, lamp.darkened(0.65*(1.0-glow)))
	if selected:
		canvas.draw_rect(safe.grow(2.0), Color(VisualStyle.WHITE.r, VisualStyle.WHITE.g, VisualStyle.WHITE.b, 0.70), false, 2)
	if disabled:
		canvas.draw_rect(safe, Color(0.0, 0.0, 0.0, 0.48))
		canvas.draw_line(safe.position + Vector2(safe.size.x * 0.12, safe.size.y * 0.20), safe.position + Vector2(safe.size.x * 0.88, safe.size.y * 0.78), VisualStyle.SOFT, 3)


func _draw_baccarat_table_prop(rect: Rect2, object_data: Dictionary, accent: Color, selected: bool, disabled: bool = false) -> void:
	var phase := float(abs(hash(str(object_data.get("id", object_data.get("label", "baccarat"))))) % 1000) / 1000.0
	var pulse := 0.34 + absf(sin(canvas.flicker * (2.8 if selected else 1.5) + phase * TAU)) * (0.28 if selected else 0.12)
	var safe := Rect2(
		rect.position + Vector2(rect.size.x * 0.03, rect.size.y * 0.12),
		Vector2(rect.size.x * 0.94, rect.size.y * 0.76)
	)
	if safe.size.x < 54.0 or safe.size.y < 34.0:
		canvas.draw_rect(rect.grow(-2.0), Color("#103526"))
		return
	var table := Rect2(safe.position + Vector2(0, safe.size.y * 0.26), Vector2(safe.size.x, safe.size.y * 0.44))
	var felt := Rect2(table.position + Vector2(table.size.x * 0.06, table.size.y * 0.12), Vector2(table.size.x * 0.88, table.size.y * 0.66))
	canvas.draw_rect(Rect2(table.position + Vector2(table.size.x * 0.04, table.size.y * 0.76), Vector2(table.size.x * 0.92, table.size.y * 0.12)), Color(0.0, 0.0, 0.0, 0.30))
	canvas.draw_rect(table, Color("#0a342a"))
	canvas.draw_rect(table, Color(accent.r, accent.g, accent.b, 0.12 + pulse * 0.10), false, 2)
	canvas.draw_rect(felt, Color("#12724e"))
	canvas.draw_rect(felt, Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.26), false, 1)
	for i in range(3):
		var zone := Rect2(felt.position + Vector2(felt.size.x * (0.12 + float(i) * 0.30), felt.size.y * 0.26), Vector2(felt.size.x * 0.20, felt.size.y * 0.38))
		var zone_color := VisualStyle.CYAN if i == 0 else VisualStyle.YELLOW if i == 1 else VisualStyle.PINK
		canvas.draw_rect(zone, Color(zone_color.r, zone_color.g, zone_color.b, 0.18))
		canvas.draw_rect(zone, Color(zone_color.r, zone_color.g, zone_color.b, 0.42), false, 1)
	var shoe := Rect2(felt.position + Vector2(felt.size.x * 0.76, -felt.size.y * 0.32), Vector2(felt.size.x * 0.16, felt.size.y * 0.34))
	canvas.draw_rect(shoe, Color("#21111b"))
	canvas.draw_rect(Rect2(shoe.position + Vector2(3, 4), shoe.size - Vector2(8, 8)), Color("#f0ead5"))
	canvas.draw_rect(shoe, VisualStyle.YELLOW, false, 1)
	var discard := Rect2(felt.position + Vector2(felt.size.x * 0.08, -felt.size.y * 0.26), Vector2(felt.size.x * 0.15, felt.size.y * 0.28))
	canvas.draw_rect(discard, Color("#090d15"))
	canvas.draw_rect(discard, VisualStyle.CYAN, false, 1)
	for i in range(2):
		canvas.draw_rect(Rect2(discard.position + Vector2(5 + i * 6, 4 - i), Vector2(12, 16)), Color("#f5f1df"))
		canvas.draw_rect(Rect2(discard.position + Vector2(7 + i * 6, 7 - i), Vector2(8, 10)), VisualStyle.PINK)
	canvas._silhouette(safe.position + Vector2(safe.size.x * 0.50, safe.size.y * 0.26), 0.30, VisualStyle.SHADOW)
	for i in range(4):
		var t := float(i) / 3.0
		var px := lerpf(safe.position.x + safe.size.x * 0.10, safe.position.x + safe.size.x * 0.90, t)
		canvas._silhouette(Vector2(px, safe.position.y + safe.size.y * 0.92), 0.24, VisualStyle.SHADOW)
	for i in range(3):
		var chip_pos := felt.position + Vector2(felt.size.x * (0.23 + float(i) * 0.28), felt.size.y * 0.78)
		canvas.draw_circle(chip_pos, maxf(2.0, safe.size.x * 0.030), canvas._cycle_color(i * 31 + int(phase * 100.0)))
		canvas.draw_circle(chip_pos, maxf(1.0, safe.size.x * 0.015), Color("#f8f4dc"))
	var font := canvas.get_theme_default_font()
	var label_rect := Rect2(safe.position + Vector2(safe.size.x * 0.30, safe.size.y * 0.02), Vector2(safe.size.x * 0.40, safe.size.y * 0.16))
	canvas.draw_rect(label_rect, Color(0.0, 0.0, 0.0, 0.55))
	canvas.draw_string(font, label_rect.position + Vector2(2.0, label_rect.size.y * 0.72), canvas._fit_draw_text("BACCARAT", font, 8, label_rect.size.x - 4.0), HORIZONTAL_ALIGNMENT_CENTER, label_rect.size.x - 4.0, 8, VisualStyle.YELLOW)
	if selected:
		canvas.draw_rect(safe.grow(2.0), Color(VisualStyle.WHITE.r, VisualStyle.WHITE.g, VisualStyle.WHITE.b, 0.70), false, 2)
	if disabled:
		canvas.draw_rect(safe, Color(0.0, 0.0, 0.0, 0.48))
		canvas.draw_line(safe.position + Vector2(safe.size.x * 0.12, safe.size.y * 0.24), safe.position + Vector2(safe.size.x * 0.88, safe.size.y * 0.76), VisualStyle.SOFT, 3)
