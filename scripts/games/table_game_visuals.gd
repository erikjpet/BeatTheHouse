class_name TableGameVisuals
extends RefCounted

const PlayerTextScript := preload("res://scripts/ui/player_text.gd")


const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const C_DARK := VisualStyleScript.DARK
const C_DARK_2 := VisualStyleScript.DARK_2
const C_PINK := VisualStyleScript.PINK
const C_CYAN := VisualStyleScript.CYAN
const C_TEAL := VisualStyleScript.TEAL
const C_YELLOW := VisualStyleScript.YELLOW
const C_ORANGE := VisualStyleScript.ORANGE
const C_WHITE := VisualStyleScript.WHITE
const C_SOFT := VisualStyleScript.SOFT

const TABLE_ROUND_WARNING_MSEC := 5000
const CONSOLE_Y := 342.0
const TABLE_BOTTOM := 334.0
const DEFAULT_PATRON_POSITIONS := [
	Vector2(128, 176),
	Vector2(272, 130),
	Vector2(628, 130),
	Vector2(772, 176),
]


static func draw_room(surface, state: Dictionary, title: String, info: String = "", room_note: String = "") -> void:
	var clock := _surface_clock(surface)
	var low_detail := _surface_low_detail_idle(surface)
	var board_size: Vector2 = surface.surface_board_size()
	surface.draw_rect(Rect2(Vector2.ZERO, board_size), Color("#05060a"))
	surface.draw_rect(Rect2(0, 0, board_size.x, 82), Color("#101427"))
	surface.draw_rect(Rect2(0, 82, board_size.x, CONSOLE_Y - 82.0), Color("#070810"))
	surface.draw_rect(Rect2(0, CONSOLE_Y, board_size.x, maxf(0.0, board_size.y - CONSOLE_Y)), Color("#07070d"))
	surface.draw_rect(Rect2(0, 78, board_size.x, 3), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.62))
	surface.draw_rect(Rect2(0, CONSOLE_Y - 3.0, board_size.x, 3), Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.42))
	if not low_detail:
		_draw_surface_light_cone(surface, Vector2(176, 78), Vector2(190, 238), C_CYAN, 0.065)
		_draw_surface_light_cone(surface, Vector2(724, 78), Vector2(188, 238), C_PINK, 0.070)
		_draw_surface_scan_bands(surface, 0, int(board_size.x), 0, 146, C_CYAN, 0.040, 1.6)
		_draw_neon_panel(surface, Rect2(24, 14, 286, 58), C_CYAN, 0.16 + absf(sin(clock * 2.1)) * 0.04)
		_draw_neon_panel(surface, Rect2(332, 18, 236, 48), C_PINK, 0.12 + absf(sin(clock * 1.7)) * 0.04)
		_draw_security_mirror(surface, Rect2(606, 16, 68, 50), C_PINK)
		_draw_watch_camera_surface(surface, Vector2(584, 42), C_PINK)
	else:
		surface.draw_rect(Rect2(24, 14, 286, 58), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.12), false, 1)
		surface.draw_rect(Rect2(332, 18, 236, 48), Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.10), false, 1)
	surface.surface_title(title.to_upper().left(18), Vector2(36, 42), C_CYAN)
	if not info.is_empty():
		surface.surface_label(info.left(42), Vector2(42, 62), 10, C_SOFT)
	var resolved_room_note := room_note if not room_note.is_empty() else str(state.get("room_note", ""))
	if not resolved_room_note.is_empty():
		surface.surface_label(resolved_room_note.left(28), Vector2(344, 48), 12, C_SOFT)


static func draw_table(surface) -> void:
	var clock := _surface_clock(surface)
	var low_detail := _surface_low_detail_idle(surface)
	var rail_points := [
		Vector2(46, 142), Vector2(156, 92), Vector2(334, 76), Vector2(566, 76),
		Vector2(744, 92), Vector2(854, 142), Vector2(822, TABLE_BOTTOM), Vector2(78, TABLE_BOTTOM),
	]
	surface.draw_polygon(rail_points, [Color("#170d17")])
	surface.draw_polygon([
		Vector2(58, 148), Vector2(170, 102), Vector2(342, 86), Vector2(558, 86),
		Vector2(730, 102), Vector2(842, 148), Vector2(808, TABLE_BOTTOM - 12.0), Vector2(92, TABLE_BOTTOM - 12.0),
	], [Color("#3a1830")])
	var felt_points := [
		Vector2(84, 154), Vector2(190, 116), Vector2(358, 102), Vector2(542, 102),
		Vector2(710, 116), Vector2(816, 154), Vector2(766, 314), Vector2(134, 314),
	]
	surface.draw_polygon(felt_points, [Color("#0a5a48")])
	surface.draw_polygon([
		Vector2(126, 166), Vector2(226, 136), Vector2(372, 120), Vector2(528, 120),
		Vector2(674, 136), Vector2(774, 166), Vector2(736, 292), Vector2(164, 292),
	], [Color("#063f35")])
	surface.draw_rect(Rect2(116, 316, 672, 5), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.30))
	if not low_detail:
		for i in range(7):
			var y := 134 + i * 20
			surface.draw_line(Vector2(144 + i * 5, y), Vector2(756 - i * 5, y + 3), Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, 0.035), 1)
		surface.draw_rect(Rect2(140, 308, 620, 2), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.16 + absf(sin(clock * 2.4)) * 0.08))
	else:
		surface.draw_rect(Rect2(140, 308, 620, 2), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.14))


static func dealer_station_occupied_rects(status_layout: Dictionary = {}) -> Array:
	return [
		_dealer_layout_rect(status_layout, "station", Rect2(352, 54, 196, 104)),
		_dealer_layout_rect(status_layout, "attention_meter", Rect2(566, 92, 118, 9)),
		_dealer_layout_rect(status_layout, "danger_meter", Rect2(566, 116, 118, 6)),
		_dealer_layout_rect(status_layout, "status_panel", Rect2(566, 130, 122, 22)),
	]


static func draw_dealer_station(surface, state: Dictionary, label_override: String = "", status_layout: Dictionary = {}) -> Array:
	var focus := dealer_focus_for_state(state)
	var profile := _dict_view(state.get("dealer_profile", {}))
	var looking_away := bool(focus.get("lookaway_active", false))
	var peek_window := bool(focus.get("peek_window_open", looking_away))
	var blink := bool(focus.get("blink", false))
	var eye_offset := float(focus.get("eye_offset", 0.0))
	var idle := _surface_clock(surface) + float(int(profile.get("blink_offset", 0))) / 1000.0
	var attention_color := C_PINK if int(focus.get("peek_danger", 0)) >= 70 else C_YELLOW if int(focus.get("peek_danger", 0)) >= 42 else C_TEAL
	var occupied_rects := dealer_station_occupied_rects(status_layout)
	var station_rect: Rect2 = occupied_rects[0]
	var attention_rect: Rect2 = occupied_rects[1]
	var danger_rect: Rect2 = occupied_rects[2]
	var panel_rect: Rect2 = occupied_rects[3]
	var character_foot: Vector2 = status_layout.get("character_foot", Vector2(450, 156)) if typeof(status_layout.get("character_foot", Vector2(450, 156))) == TYPE_VECTOR2 else Vector2(450, 156)
	var character_scale := clampf(float(status_layout.get("character_scale", 1.06)), 0.50, 1.40)
	surface.draw_rect(station_rect, Color("#0b0d16"))
	surface.draw_rect(station_rect, Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.18), false, 1)
	_draw_dealer_gaze(surface, focus, character_foot + Vector2(0, -65) * character_scale)
	_draw_table_character(surface, {
		"name": str(state.get("dealer_name", profile.get("name", "Dealer"))),
		"skin": Color("#d8b18a"),
		"hair": Color("#2a1a25"),
		"jacket": Color("#1b2230"),
		"accent": attention_color,
		"role": "dealer",
		"pose": "lookaway" if peek_window else "watching",
		"eye_offset": eye_offset,
		"blink": blink,
		"holding_card": bool(state.get("dealer_holding_card", false)),
		"uniform_accent": str(profile.get("uniform_accent", "")),
	}, character_foot, character_scale, idle)
	var meter := clampi(int(focus.get("attention_meter", 0)), 0, 100)
	_draw_status_meter(surface, attention_rect, meter, "dealer %s" % str(focus.get("status", "watching")), C_PINK if meter >= 70 else C_YELLOW if meter >= 42 else C_TEAL)
	_draw_status_meter(surface, danger_rect, int(focus.get("peek_danger", 0)), str(focus.get("gaze_phase", "read")).left(20), attention_color)
	# Gaze phase must not change draw-command membership.
	var panel_accent := C_TEAL if peek_window else C_SOFT
	_draw_neon_panel(surface, panel_rect, panel_accent, 0.28 if peek_window else 0.05)
	var focus_label := "PEEK %.1fs" % (float(int(focus.get("lookaway_remaining_msec", 0))) / 1000.0) if looking_away else "READ WINDOW" if peek_window else (label_override if not label_override.is_empty() else str(focus.get("body_language", focus.get("tell", ""))))
	surface.surface_label_centered(focus_label.left(26), panel_rect.grow(-4.0), 11, panel_accent)
	return occupied_rects


static func _dealer_layout_rect(status_layout: Dictionary, key: String, fallback: Rect2) -> Rect2:
	var value = status_layout.get(key, fallback)
	return value if typeof(value) == TYPE_RECT2 and value.size.x > 0.0 and value.size.y > 0.0 else fallback


static func draw_table_patrons(surface, state: Dictionary, positions: Array = []) -> void:
	var patrons := _dictionary_array_view(state.get("patrons", []))
	var seat_positions := positions if not positions.is_empty() else DEFAULT_PATRON_POSITIONS
	var compact_overlays := str(state.get("patron_overlay_mode", "")) == "compact"
	for i in range(patrons.size()):
		var patron: Dictionary = patrons[i]
		var base_pos: Vector2 = seat_positions[clampi(i, 0, seat_positions.size() - 1)]
		var phase := fmod((_surface_clock(surface) + float(int(patron.get("animation_offset", 0))) / 1000.0) / 2.2, 1.0)
		var bob := sin(phase * PI * 2.0) * (2.0 if bool(patron.get("watching_player", false)) else 1.0)
		var lean := float(patron.get("lean", 0.0))
		var pos := base_pos + Vector2(lean, bob)
		var watching := bool(patron.get("watching_player", false))
		var covered := bool(patron.get("covered", false))
		var risk := int(patron.get("active_snitch_risk", patron.get("snitch_risk", 0)))
		# Use the captured phase for stable snapshot drawing.
		var tell_active := bool(patron.get("tell_active", false))
		var accent := C_PINK if watching else C_TEAL if covered else C_SOFT
		var character_clock := _surface_clock(surface) + float(int(patron.get("animation_offset", 0))) / 1000.0
		_draw_table_character(surface, {
			"name": str(patron.get("name", "Seat")),
			"skin": Color("#c49371"),
			"hair": _patron_hair_color(patron),
			"jacket": _patron_jacket_color(patron),
			"accent": accent,
			"role": "patron",
			"pose": "covered" if covered else "snitch" if watching else "idle",
			"eye_offset": -2.0 if covered else 2.0 if watching else 0.0,
			"blink": phase > 0.92,
			"holding_card": false,
			"silhouette": str(patron.get("silhouette", "coat")),
		}, pos + Vector2(0, 52), 0.86, character_clock)
		if tell_active and not compact_overlays:
			_draw_neon_panel(surface, Rect2(pos.x - 36, pos.y - 46, 72, 20), accent, 0.22)
			surface.surface_label(str(patron.get("tell", "watching")).left(11), pos + Vector2(-30, -32), 8, accent)
			surface.draw_line(pos + Vector2(0, -24), Vector2(450, 284), Color(accent.r, accent.g, accent.b, 0.18), 1.0)
		var risk_width := clampf(float(risk) / 60.0, 0.0, 1.0) * 46.0
		var risk_y := pos.y + (88.0 if compact_overlays else 61.0)
		surface.draw_rect(Rect2(pos.x - 28, risk_y, 56, 5), Color("#070810"))
		surface.draw_rect(Rect2(pos.x - 28, risk_y, risk_width, 5), accent)
		var annotation := str(patron.get("tell", "watching")) if compact_overlays and tell_active else str(patron.get("behavior", ("%d" % risk) if watching else str(patron.get("mood", "")).left(7)))
		surface.surface_label(annotation.left(12), pos + Vector2(-30, 78), 9, accent)
		_draw_patron_chip_stack(surface, pos + Vector2(30, 42), clampi(int(patron.get("chip_stack", 0)) / 20, 1, 4), accent)
		if not compact_overlays:
			draw_patron_wager_badge(surface, state, patron, pos, i)


static func _surface_low_detail_idle(surface) -> bool:
	if OS.has_feature("web"):
		return true
	return bool(surface.surface_low_detail_idle()) if surface != null and surface.has_method("surface_low_detail_idle") else false


static func draw_patron_wager_badge(surface, state: Dictionary, patron: Dictionary, pos: Vector2, index: int) -> void:
	var wager := _dict_view(patron.get("visible_bet", patron.get("wager", {})))
	if wager.is_empty():
		return
	var action := str(state.get("patron_wager_action", ""))
	var rapport := clampi(int(patron.get("rapport", 50)), 0, 100)
	var rapport_color := C_TEAL if rapport >= 58 else C_PINK if rapport <= 42 else C_YELLOW
	var chip_color := _chip_color_name(str(patron.get("chip_color", "cyan")))
	var rect := Rect2(pos.x - 40.0, pos.y + 88.0, 80.0, 38.0)
	var board_size: Vector2 = surface.surface_board_size() if surface != null and surface.has_method("surface_board_size") else Vector2(900, 430)
	if rect.position.x < 4.0:
		rect.position.x = 4.0
	if rect.end.x > board_size.x - 4.0:
		rect.position.x = board_size.x - rect.size.x - 4.0
	if rect.end.y + 16.0 > board_size.y:
		rect.position.y = board_size.y - rect.size.y - 16.0
	_draw_neon_panel(surface, rect, rapport_color, 0.16)
	surface.surface_label("THEM", rect.position + Vector2(5, 11), 7, Color(C_SOFT.r, C_SOFT.g, C_SOFT.b, 0.72))
	surface.surface_label(str(wager.get("label", "bet")).to_upper().left(11), rect.position + Vector2(28, 12), 8, C_WHITE)
	_draw_mini_chip(surface, rect.position + Vector2(14, 25), chip_color, int(wager.get("stake", patron.get("chip_stack", 0))))
	surface.surface_label("$" + PlayerTextScript.whole_number(wager.get("stake", 0)), rect.position + Vector2(26, 29), 8, C_YELLOW)
	var meter := Rect2(rect.position + Vector2(5, 32), Vector2(70, 3))
	surface.draw_rect(meter, Color("#070810"))
	surface.draw_rect(Rect2(meter.position, Vector2(meter.size.x * float(rapport) / 100.0, meter.size.y)), rapport_color)
	if not action.is_empty():
		var with_rect := Rect2(rect.position + Vector2(5, 40), Vector2(33, 12))
		var fade_rect := Rect2(rect.position + Vector2(42, 40), Vector2(33, 12))
		surface.draw_rect(with_rect, Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, 0.16))
		surface.draw_rect(fade_rect, Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.16))
		surface.draw_rect(with_rect, C_TEAL, false, 1)
		surface.draw_rect(fade_rect, C_PINK, false, 1)
		surface.surface_label_centered("WITH", with_rect, 7, C_TEAL)
		surface.surface_label_centered("FADE", fade_rect, 7, C_PINK)
		surface.surface_add_hit(with_rect, action, index)
		surface.surface_add_hit(fade_rect, action, index + 100)


static func draw_round_timer_panel(surface, timer_value: Variant, rect: Rect2, accent: Color = C_YELLOW, label_override: String = "") -> void:
	if typeof(timer_value) != TYPE_DICTIONARY:
		return
	var timer: Dictionary = timer_value as Dictionary
	if timer.is_empty() or not bool(timer.get("active", false)):
		return
	var remaining_msec := maxi(0, int(timer.get("remaining_msec", 0)))
	var progress := clampf(float(timer.get("progress", 0.0)), 0.0, 1.0)
	var started_msec := maxi(0, int(timer.get("started_msec", 0)))
	var duration_msec := maxi(0, int(timer.get("duration_msec", 0)))
	if started_msec > 0 and duration_msec > 0:
		var elapsed_msec := maxi(0, Time.get_ticks_msec() - started_msec)
		remaining_msec = maxi(0, duration_msec - elapsed_msec)
		progress = clampf(float(elapsed_msec) / float(duration_msec), 0.0, 1.0)
	var warning := bool(timer.get("warning", false)) or (started_msec > 0 and remaining_msec <= TABLE_ROUND_WARNING_MSEC)
	var color := C_PINK if warning else accent
	_draw_neon_panel(surface, rect, color, 0.16 if warning else 0.11)
	var label := (label_override if not label_override.is_empty() else str(timer.get("label", "Next round"))).to_upper().left(20)
	var seconds := maxi(0, int(ceil(float(remaining_msec) / 1000.0)))
	surface.surface_label(label, rect.position + Vector2(8, 13), 8, C_SOFT)
	surface.surface_label(PlayerTextScript.whole_number(seconds).pad_zeros(2) + "s", rect.position + Vector2(rect.size.x - 44.0, 15), 14, color)
	var bar_rect := Rect2(rect.position + Vector2(8, rect.size.y - 12.0), Vector2(maxf(1.0, rect.size.x - 16.0), 4.0))
	surface.draw_rect(bar_rect, Color("#070810"))
	surface.draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x * progress, bar_rect.size.y)), color)


static func dealer_focus_for_state(state: Dictionary) -> Dictionary:
	var runtime := _dict_view(state.get("dealer_focus_runtime", {}))
	var profile := _dict_view(state.get("dealer_profile", {}))
	var base_attention := int(profile.get("attention_base", 24))
	var heat := int(state.get("suspicion_level", 0))
	var started := int(runtime.get("dealer_lookaway_started_msec", 0))
	var duration := int(runtime.get("dealer_lookaway_duration_msec", 0))
	var now := Time.get_ticks_msec()
	var active := started > 0 and duration > 0 and now <= started + duration
	var remaining := maxi(0, started + duration - now) if active else 0
	var cycle_msec := maxi(900, int(320000 / maxi(45, int(profile.get("gaze_speed", 95)))))
	var phase := float((now + int(profile.get("blink_offset", 0))) % cycle_msec) / float(cycle_msec)
	var sweep := sin(phase * PI * 2.0)
	var scan_attention := int((0.5 + 0.5 * sweep) * 18.0)
	var table_pressure := int(state.get("dealer_attention_pressure", 0))
	var attention := clampi(base_attention + int(float(heat) * 0.35) + scan_attention + table_pressure, 0, 100)
	if active:
		attention = clampi(attention - 44 - int(runtime.get("dealer_distraction_cover", 0)), 0, 100)
	var blink := phase > 0.94 and phase < 0.985
	var watching_player := not active and phase >= 0.18 and phase <= 0.46
	var read_window := active or (attention < 58 and phase > 0.54 and phase < 0.70)
	var peek_danger := clampi(attention + (0 if active else int(abs(sweep) * 16.0)) + int(int(state.get("snitch_pressure", 0)) / 4.0), 0, 100)
	var peek_window_open := active or (read_window and not watching_player and peek_danger <= 62)
	var read_style := str(profile.get("read_style", "slow sweep"))
	var gaze_phase := "looking away" if active else "blink" if blink else "watching you" if watching_player else "read window" if peek_window_open else "open read" if read_window else read_style
	var body_language := "shoulder turned" if active else "eyes on your chips" if watching_player else "checks payout tray" if peek_window_open or phase > 0.70 else str(profile.get("tell", "tracks the felt"))
	return {
		"lookaway_active": active,
		"lookaway_remaining_msec": remaining,
		"attention_meter": attention,
		"status": "looking away" if active else "locked on" if attention >= 70 else "watching",
		"tell": str(profile.get("tell", "watches hands more than faces")),
		"gaze_phase": gaze_phase,
		"body_language": body_language,
		"read_window": read_window,
		"watching_player": watching_player,
		"peek_window_open": peek_window_open,
		"scan_phase": phase,
		"peek_danger": peek_danger,
		"eye_offset": -0.65 if active else sweep,
		"blink": blink,
	}


static func _draw_dealer_gaze(surface, focus: Dictionary, eye_origin: Vector2) -> void:
	if bool(focus.get("peek_window_open", bool(focus.get("lookaway_active", false)))):
		surface.draw_line(eye_origin + Vector2(-6, 0), eye_origin + Vector2(-70, 22), Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, 0.34), 2.0)
		return
	var danger := clampi(int(focus.get("peek_danger", 0)), 0, 100)
	var alpha := 0.06 + float(danger) / 100.0 * 0.14
	var target := Vector2(450 + float(focus.get("eye_offset", 0.0)) * 9.0, 292)
	var color := C_PINK if danger >= 70 else C_YELLOW if danger >= 42 else C_TEAL
	surface.draw_polygon([
		eye_origin + Vector2(-12, 3),
		eye_origin + Vector2(12, 3),
		target + Vector2(88, 0),
		target + Vector2(-88, 0),
	], [Color(color.r, color.g, color.b, alpha)])


static func _draw_neon_panel(surface, rect: Rect2, accent: Color, alpha: float = 0.18) -> void:
	surface.draw_rect(rect.grow(4), Color(accent.r, accent.g, accent.b, alpha * 0.22))
	surface.draw_rect(rect, Color(0.01, 0.02, 0.05, 0.72))
	surface.draw_rect(rect, Color(accent.r, accent.g, accent.b, alpha), false, 1)
	surface.draw_rect(Rect2(rect.position + Vector2(4, rect.size.y - 5), Vector2(maxf(0.0, rect.size.x - 8), 2)), Color(accent.r, accent.g, accent.b, alpha * 1.6))


static func draw_flat_neon_panel(surface, rect: Rect2, accent: Color, alpha: float = 0.16) -> void:
	surface.draw_rect(rect, Color(accent.r, accent.g, accent.b, alpha))
	surface.draw_rect(rect, Color(accent.r, accent.g, accent.b, minf(0.95, alpha + 0.22)), false, 1)


static func _draw_surface_scan_bands(surface, x0: int, x1: int, y0: int, y1: int, color: Color, alpha: float, speed: float) -> void:
	var height := maxi(1, y1 - y0)
	var band_y := y0 + int(fmod(_surface_clock(surface) * speed * 20.0, float(height)))
	surface.draw_rect(Rect2(x0, band_y, x1 - x0, 2), Color(color.r, color.g, color.b, alpha))
	surface.draw_rect(Rect2(x0, y0 + int(fmod(float(band_y - y0 + 19), float(height))), x1 - x0, 1), Color(color.r, color.g, color.b, alpha * 0.55))


static func _draw_surface_light_cone(surface, origin: Vector2, fall: Vector2, color: Color, alpha: float) -> void:
	surface.draw_polygon([
		origin + Vector2(-36, 0),
		origin + Vector2(36, 0),
		origin + Vector2(fall.x, fall.y),
		origin + Vector2(-fall.x, fall.y),
	], [Color(color.r, color.g, color.b, alpha)])


static func _draw_security_mirror(surface, rect: Rect2, accent: Color) -> void:
	surface.draw_rect(rect, Color("#05060a"))
	surface.draw_rect(Rect2(rect.position + Vector2(8, 8), rect.size - Vector2(16, 16)), Color("#111421"))
	surface.draw_rect(Rect2(rect.position + Vector2(16, 15), Vector2(rect.size.x - 32, 3)), Color(accent.r, accent.g, accent.b, 0.42))
	surface.draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.28), false, 1)


static func _draw_watch_camera_surface(surface, pos: Vector2, accent: Color) -> void:
	surface.draw_rect(Rect2(pos + Vector2(-20, -10), Vector2(40, 20)), Color("#05060a"))
	surface.draw_rect(Rect2(pos + Vector2(-8, -5), Vector2(16, 10)), C_DARK_2)
	surface.draw_rect(Rect2(pos + Vector2(-3, -3), Vector2(6, 6)), accent)
	surface.draw_line(pos + Vector2(0, 8), Vector2(492, 190), Color(accent.r, accent.g, accent.b, 0.12), 1)


static func _draw_status_meter(surface, rect: Rect2, value: int, label: String, accent: Color) -> void:
	var clamped := clampi(value, 0, 100)
	surface.draw_rect(rect, Color("#080a12"))
	surface.draw_rect(Rect2(rect.position, Vector2(rect.size.x * float(clamped) / 100.0, rect.size.y)), accent)
	surface.draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.22), false, 1)
	var label_limit := clampi(int(floor(rect.size.x / 6.0)), 4, 26)
	surface.surface_label(label.left(label_limit), rect.position + Vector2(0, -4), 9, accent)


static func closest_chip(value: int, denominations: Array) -> int:
	var best := int(denominations[0])
	var best_delta: int = abs(best - value)
	for denomination in denominations:
		var delta: int = abs(int(denomination) - value)
		if delta < best_delta:
			best = int(denomination)
			best_delta = delta
	return best


static func chip_stack_for_stake(stake: int, chip_values: Array) -> Array:
	var remaining := maxi(0, stake)
	var sorted := chip_values.duplicate(true)
	sorted.sort()
	sorted.reverse()
	var result: Array = []
	for value in sorted:
		var chip := int(value)
		if chip <= 0:
			continue
		var count := int(remaining / chip)
		if count > 0:
			result.append({"value": chip, "count": count})
			remaining -= count * chip
	if remaining > 0:
		result.append({"value": remaining, "count": 1})
	return result


static func flight_progress(elapsed_msec: float, delay_msec: float, duration_msec: float) -> float:
	return clampf((elapsed_msec - delay_msec) / maxf(1.0, duration_msec), 0.0, 1.0)


static func flight_position(from_position: Vector2, to_position: Vector2, progress: float, arc_height: float = 18.0) -> Vector2:
	var eased := 1.0 - pow(1.0 - clampf(progress, 0.0, 1.0), 3.0)
	return from_position.lerp(to_position, eased) + Vector2(0, -arc_height * sin(progress * PI))


static func card_flip_width_scale(progress: float, flip_start: float = 0.72) -> float:
	if progress <= flip_start:
		return 1.0
	var local := clampf((progress - flip_start) / maxf(0.01, 1.0 - flip_start), 0.0, 1.0)
	return maxf(0.08, absf(cos(local * PI)))


const PAR_HOOD_SHADOW := Color("#0b0710")
const PAR_TRIM := Color("#c9973f")


static func _draw_cloaked_character(surface, style: Dictionary, foot: Vector2, scale_value: float, clock: float) -> void:
	var s := scale_value
	var skin: Color = style.get("skin", Color("#7a5240")) if typeof(style.get("skin")) == TYPE_COLOR else Color("#7a5240")
	var cloth: Color = style.get("jacket", Color("#2b1238")) if typeof(style.get("jacket")) == TYPE_COLOR else Color("#2b1238")
	var motif: Color = style.get("pattern_color", PAR_TRIM) if typeof(style.get("pattern_color")) == TYPE_COLOR else PAR_TRIM
	var accent := _style_accent(style)
	var sway := sin(clock * float(style.get("sway_tempo", 1.2)) + float(style.get("idle_phase", 0.0))) * float(style.get("sway_amount", 1.2)) * s
	var pos := foot + Vector2(sway, 0.0)
	if bool(style.get("show_shadow", true)):
		surface.draw_rect(Rect2(pos.x - 28 * s, pos.y - 6 * s, 56 * s, 5 * s), Color(0, 0, 0, 0.34))
	# Cloak body: hood peak, shoulders, flared hem to the ankles.
	var outline := PackedVector2Array()
	for p in [Vector2(0, -86), Vector2(-11, -82), Vector2(-15, -70), Vector2(-24, -58), Vector2(-27, -36), Vector2(-31, -4),
			Vector2(31, -4), Vector2(27, -36), Vector2(24, -58), Vector2(15, -70), Vector2(11, -82)]:
		outline.append(pos + p * s)
	var border := PackedVector2Array()
	for p in outline:
		border.append(pos + (p - pos) * 1.06)
	surface.draw_colored_polygon(border, Color("#05060a"))
	surface.draw_colored_polygon(outline, cloth)
	# Face opening: only nose tip, mouth and chin show under the hood's edge.
	var face := Rect2(pos + Vector2(-8, -72) * s, Vector2(16, 13) * s)
	surface.draw_rect(face, PAR_HOOD_SHADOW)
	surface.draw_rect(Rect2(pos + Vector2(-6, -66) * s, Vector2(12, 7) * s), skin)
	surface.draw_rect(Rect2(pos + Vector2(-1, -67) * s, Vector2(2, 2) * s), skin.lightened(0.12))   # nose tip
	surface.draw_rect(Rect2(pos + Vector2(-3, -62) * s, Vector2(6, 1) * s), skin.darkened(0.45))    # mouth
	# Hood edge sits at the bridge of the nose: a trim band across the brow.
	surface.draw_polyline(PackedVector2Array([pos + Vector2(-10, -69) * s, pos + Vector2(0, -71) * s, pos + Vector2(10, -69) * s]), motif, maxf(1.0, 2.0 * s))
	# Paisley lattice, clipped to the cloak.
	if str(style.get("pattern", "paisley")) == "paisley":
		_draw_paisley_lattice(surface, outline, pos, s, motif, cloth)
	# Hem and opening trim.
	surface.draw_line(pos + Vector2(-31, -5) * s, pos + Vector2(31, -5) * s, motif, maxf(1.0, 2.0 * s))
	surface.draw_line(pos + Vector2(0, -58) * s, pos + Vector2(0, -6) * s, cloth.darkened(0.35), maxf(1.0, 1.0 * s))
	# Hands cupped at the waist around their own small glass ball, glowing teal.
	var orb := pos + Vector2(0, -30) * s
	surface.draw_circle(orb, 9.0 * s, Color(accent, 0.18))
	surface.draw_circle(orb, 5.0 * s, accent.darkened(0.35))
	surface.draw_circle(orb + Vector2(-1.5, -1.5) * s, 1.2 * s, Color(1, 1, 1, 0.8))
	surface.draw_rect(Rect2(orb + Vector2(-9, 2) * s, Vector2(6, 4) * s), skin)
	surface.draw_rect(Rect2(orb + Vector2(3, 2) * s, Vector2(6, 4) * s), skin)
	var name := str(style.get("name", ""))
	if not name.is_empty():
		surface.surface_label(name.left(10), pos + Vector2(-26, 10) * s, int(10 * s), accent)


# Boteh motifs on a fixed lattice: two sizes, curled tails, dot rings.
# Skip motifs that would be too small to read.
static func _draw_paisley_lattice(surface, outline: PackedVector2Array, pos: Vector2, s: float, motif: Color, cloth: Color) -> void:
	var row := 0
	var y := -80.0
	while y < -8.0:
		var x := -28.0 + (5.0 if row % 2 == 1 else 0.0)
		var col := 0
		while x < 28.0:
			var center := pos + Vector2(x, y) * s
			if Geometry2D.is_point_in_polygon(center, outline) and not (absf(x) < 9.0 and y < -58.0):
				var big := (row + col) % 3 == 0
				var motif_size := (4.2 if big else 2.6) * s
				var angle := 0.55 if (row + col) % 2 == 0 else -0.55
				if motif_size >= 2.2:
					_draw_boteh(surface, center, motif_size, angle, motif, cloth, big)
			x += 10.0
			col += 1
		y += 9.0
		row += 1


static func _draw_boteh(surface, center: Vector2, motif_size: float, angle: float, motif: Color, cloth: Color, big: bool) -> void:
	# Teardrop: round head plus a tail that curls up and to one side.
	var ink := Color(motif, 0.85)
	var curl := PackedVector2Array()
	for point in [Vector2(0.35, 0.10), Vector2(0.55, -0.30), Vector2(0.48, -0.68),
		Vector2(0.18, -0.87), Vector2(-0.08, -0.77), Vector2(-0.12, -0.59)]:
		curl.append(center + point.rotated(angle) * motif_size)
	surface.draw_circle(center, motif_size * 0.5, ink)
	surface.draw_polyline(curl, ink, maxf(0.8, motif_size * 0.19), true)
	surface.draw_circle(center, motif_size * 0.29, cloth)
	if big:
		for i in 6:
			var a := TAU * float(i) / 6.0
			surface.draw_circle(center + Vector2(cos(a), sin(a)) * motif_size * 0.18, maxf(0.6, motif_size * 0.06), Color(motif, 0.9))


static func _draw_table_character(surface, style: Dictionary, foot: Vector2, scale_value: float, clock: float) -> void:
	if str(style.get("silhouette", "")) == "cloak":
		_draw_cloaked_character(surface, style, foot, scale_value, clock)
		return
	var accent := _style_accent(style)
	var skin: Color = style.get("skin", Color("#c49371")) if typeof(style.get("skin", Color("#c49371"))) == TYPE_COLOR else Color("#c49371")
	var hair: Color = style.get("hair", Color("#171022")) if typeof(style.get("hair", Color("#171022"))) == TYPE_COLOR else Color("#171022")
	var jacket: Color = style.get("jacket", Color("#1d2030")) if typeof(style.get("jacket", Color("#1d2030"))) == TYPE_COLOR else Color("#1d2030")
	var pose := str(style.get("pose", "idle"))
	var faceless := bool(style.get("faceless", false))
	var sway_amount := float(style.get("sway_amount", 2.0))
	var sway_tempo := float(style.get("sway_tempo", 1.8))
	var idle_phase := float(style.get("idle_phase", 0.0))
	var sway := sin(clock * sway_tempo + idle_phase) * sway_amount * scale_value
	var lean := 4.0 * scale_value if pose == "snitch" else -4.0 * scale_value if pose == "covered" or pose == "lookaway" else 0.0
	var pos := foot + Vector2(sway + lean, float(style.get("body_bob", 0.0)) * scale_value)
	var head_shift := Vector2(float(style.get("head_x", 0.0)), float(style.get("head_y", 0.0))) * scale_value
	var head := Rect2(pos + Vector2(-12, -78) * scale_value + head_shift, Vector2(24, 24) * scale_value)
	var body := Rect2(pos + Vector2(-23, -54) * scale_value, Vector2(46, 52) * scale_value)
	if bool(style.get("show_shadow", true)):
		surface.draw_rect(Rect2(pos.x - 25 * scale_value, pos.y - 6 * scale_value, 50 * scale_value, 5 * scale_value), Color(0, 0, 0, 0.34))
	surface.draw_rect(body, Color("#05060a"))
	surface.draw_rect(Rect2(body.position + Vector2(4, 5) * scale_value, body.size - Vector2(8, 9) * scale_value), jacket)
	surface.draw_rect(Rect2(pos + Vector2(-18, -56) * scale_value, Vector2(36, 6) * scale_value), accent)
	var formal := bool(style.get("formal", false))
	if formal:
		_draw_dinner_jacket(surface, pos, scale_value, jacket, accent, str(style.get("role", "")) == "dealer")
	var gesture_amount := clampf(float(style.get("gesture_amount", 1.0)), 0.0, 1.0)
	var gesture_side := int(style.get("gesture_side", 0))
	var sleeve := jacket if formal else Color.TRANSPARENT
	var walk_stride := clampf(float(style.get("walk_stride", 0.0)), -1.0, 1.0)
	var walk_enabled := style.has("walk_stride")
	if not style.get("cue_stance", false):
		if pose != "stock_left": _draw_character_arm(surface, pos, scale_value, accent, pose, true, skin, gesture_amount, gesture_side, walk_stride, walk_enabled, sleeve)
		if pose != "stock_right": _draw_character_arm(surface, pos, scale_value, accent, pose, false, skin, gesture_amount, gesture_side, walk_stride, walk_enabled, sleeve)
	surface.draw_rect(head, hair if bool(style.get("facing_away", false)) else skin)
	surface.draw_rect(Rect2(head.position, Vector2(head.size.x, 8 * scale_value)), hair)
	if not faceless and not bool(style.get("facing_away", false)):
		_draw_character_face(surface, head, scale_value, float(style.get("eye_offset", 0.0)), bool(style.get("blink", false)), pose)
	_draw_character_accessories(surface, style, pos, head, scale_value, hair)
	if bool(style.get("holding_card", false)):
		_draw_hidden_card(surface, pos + Vector2(-34, -35) * scale_value, 0.28 * scale_value)
	var name := str(style.get("name", ""))
	if not name.is_empty():
		surface.surface_label(name.left(10), pos + Vector2(-26, 10) * scale_value, int(10 * scale_value), accent)


static func _draw_dinner_jacket(surface, pos: Vector2, unit: float, jacket: Color, accent: Color, dealer: bool) -> void:
	var collar := pos - Vector2(0, 54) * unit
	var shirt := Color("#fff3d5") if dealer else accent.darkened(0.22)
	var point := collar + Vector2(0, 26) * unit
	surface.draw_polygon([collar - Vector2(11, 0) * unit, collar + Vector2(11, 0) * unit, point], [shirt])
	for side in [-1, 1]:
		var shoulder := collar + Vector2(17 * side, 2) * unit
		surface.draw_polygon([shoulder, collar + Vector2(9 * side, 0) * unit, point, collar + Vector2(14 * side, 12) * unit], [jacket.lightened(0.16)])
		if dealer:
			surface.draw_polygon([collar + Vector2(0, 4) * unit, collar + Vector2(7 * side, 1) * unit, collar + Vector2(7 * side, 8) * unit], [Color("#791b38")])
	for y in [28, 36, 44]:
		surface.draw_rect(Rect2(collar + Vector2(-1, y) * unit, Vector2(2, 2) * unit), Color("#ecb65e"))
	surface.draw_rect(Rect2(collar + Vector2(9, 20) * unit, Vector2(8, 3) * unit), accent)


static func _draw_character_accessories(surface, style: Dictionary, pos: Vector2, head: Rect2, scale_value: float, hair: Color) -> void:
	# Layer equipment without replacing character identity.
	var kinds: Array = [str(style.get("silhouette", ""))]
	var extra_value: Variant = style.get("accessories", [])
	if typeof(extra_value) == TYPE_ARRAY:
		for value in extra_value:
			var kind := str(value)
			if not kinds.has(kind):
				kinds.append(kind)
	for kind in kinds:
		if kind == "glasses" and bool(style.get("facing_away", false)): continue
		if kind == "cap":
			surface.draw_rect(Rect2(head.position + Vector2(-3, -3) * scale_value, Vector2(head.size.x + 8 * scale_value, 5 * scale_value)), hair)
		elif kind == "glasses":
			surface.draw_rect(Rect2(head.position + Vector2(4, 10) * scale_value, Vector2(6, 4) * scale_value), Color("#05060a"), false, 1)
			surface.draw_rect(Rect2(head.position + Vector2(14, 10) * scale_value, Vector2(6, 4) * scale_value), Color("#05060a"), false, 1)
		elif kind == "rings":
			surface.draw_rect(Rect2(pos + Vector2(-30, -22) * scale_value, Vector2(6, 4) * scale_value), C_YELLOW)


static func _draw_character_arm(surface, pos: Vector2, scale_value: float, accent: Color, pose: String, left: bool, hand_color: Color = Color("#c49371"), gesture_amount: float = 1.0, gesture_side: int = 0, walk_stride: float = 0.0, walk_enabled: bool = false, sleeve: Color = Color.TRANSPARENT) -> void:
	var side := -1.0 if left else 1.0
	var active_side := (left and gesture_side < 0) or (not left and gesture_side >= 0)
	if gesture_side == 0:
		active_side = left if pose == "pocket_check" else not left
	var shoulder := pos + Vector2(side * 24, -45) * scale_value
	var resting_hand := pos + Vector2(side * 42, -22) * scale_value
	var hand := resting_hand
	if pose == "snitch":
		hand = pos + Vector2(side * 34, -58) * scale_value
	elif pose == "covered":
		hand = pos + Vector2(side * 22, -28) * scale_value
	elif pose == "lookaway":
		hand = pos + Vector2(side * 36, -30) * scale_value
	elif pose == "watching" and left:
		hand = pos + Vector2(side * 30, -18) * scale_value
	elif pose == "arms_folded":
		hand = pos + Vector2(-side * 10, -31) * scale_value
	elif pose == "chin_touch" and active_side:
		hand = pos + Vector2(side * 9, -66) * scale_value
	elif pose == "pocket_check" and active_side:
		hand = pos + Vector2(side * 10, -18) * scale_value
	elif pose == "adjust_cuff":
		hand = pos + Vector2(-side * 6, -27 if left else -31) * scale_value
	elif pose == "counter_tap":
		hand = pos + Vector2(side * 18, -17 if left else -14) * scale_value
	elif pose == "card_check":
		hand = pos + Vector2(side * 13, -29) * scale_value
	elif pose == "shoulder_roll":
		hand = pos + Vector2(side * (48 if left else 32), -30 if left else -15) * scale_value
	elif pose == "lookaround":
		hand = pos + Vector2(side * 38, -20) * scale_value
	elif pose == "head_scratch" and active_side:
		hand = pos + Vector2(side * 11, -72) * scale_value
	elif pose == "stretch":
		hand = pos + Vector2(side * 48, -63) * scale_value
	elif pose == "hand_on_hip" and active_side:
		hand = pos + Vector2(side * 17, -25) * scale_value
	elif pose == "wrist_check":
		hand = pos + Vector2(-side * (3 if active_side else 11), -34 if active_side else -30) * scale_value
	elif pose == "rub_hands":
		hand = pos + Vector2(side * 5, -29) * scale_value
	elif pose == "walk" and walk_enabled:
		hand = pos + Vector2(side * 32 + walk_stride * side * 6, -22 - walk_stride * side * 10) * scale_value
	if pose not in ["snitch", "covered", "lookaway", "watching"]:
		hand = resting_hand.lerp(hand, gesture_amount)
	if sleeve.a > 0.0:
		var elbow := shoulder.lerp(hand, 0.52) + Vector2(side * 5, 5) * scale_value
		var cuff := elbow.lerp(hand, 0.76)
		for i in range(2):
			var width := (12.0 if i == 0 else 8.0) * scale_value
			var fabric := Color("#080917") if i == 0 else sleeve.lightened(0.09)
			surface.draw_line(shoulder, elbow, fabric, width)
			surface.draw_circle(elbow, width * 0.5, fabric)
			surface.draw_line(elbow, cuff, fabric, width)
		surface.draw_line(cuff, hand, Color("#f5e3bb"), scale_value * 7.0)
	else:
		surface.draw_line(shoulder, hand, Color("#05060a"), maxf(2.0, 6.0 * scale_value))
		surface.draw_line(shoulder, hand, Color(accent.r, accent.g, accent.b, 0.42), maxf(1.0, 2.0 * scale_value))
	surface.draw_rect(Rect2(hand + Vector2(-3, -2) * scale_value, Vector2(6, 6) * scale_value), hand_color)


static func _draw_character_face(surface, head: Rect2, scale_value: float, eye_offset: float, blink: bool, pose: String) -> void:
	var eye_y := head.position.y + 12 * scale_value
	var left_eye := head.position + Vector2(6 + eye_offset, 12) * scale_value
	var right_eye := head.position + Vector2(16 + eye_offset, 12) * scale_value
	if blink:
		surface.draw_rect(Rect2(left_eye, Vector2(5, 1) * scale_value), Color("#05060a"))
		surface.draw_rect(Rect2(right_eye, Vector2(5, 1) * scale_value), Color("#05060a"))
	else:
		surface.draw_rect(Rect2(left_eye, Vector2(4, 3) * scale_value), Color("#05060a"))
		surface.draw_rect(Rect2(right_eye, Vector2(4, 3) * scale_value), Color("#05060a"))
	var mouth_color := C_PINK if pose == "snitch" else Color("#3a1830")
	surface.draw_rect(Rect2(head.position.x + 8 * scale_value, eye_y + 8 * scale_value, 8 * scale_value, 2 * scale_value), mouth_color)


static func _draw_hidden_card(surface, pos: Vector2, scale: float) -> void:
	var size := Vector2(42, 60) * scale
	surface.draw_rect(Rect2(pos, size), C_SOFT)
	surface.draw_rect(Rect2(pos + Vector2(3, 3) * scale, size - Vector2(6, 6) * scale), C_PINK)
	surface.draw_rect(Rect2(pos + Vector2(9, 9) * scale, size - Vector2(18, 18) * scale), Color("#563be0"))


static func _draw_patron_chip_stack(surface, pos: Vector2, count: int, accent: Color) -> void:
	for i in range(clampi(count, 1, 4)):
		var center := pos + Vector2(0, -float(i) * 2.4)
		surface.draw_circle(center, 5.2, Color(accent.r, accent.g, accent.b, 0.30))
		surface.draw_circle(center, 4.0, C_CYAN if i % 2 == 0 else C_YELLOW)
		surface.draw_circle(center, 2.0, Color("#f8f4dc"))


static func _draw_mini_chip(surface, center: Vector2, color: Color, value: int = 0) -> void:
	surface.draw_circle(center, 6.0, Color(color.r, color.g, color.b, 0.38))
	surface.draw_circle(center, 4.8, color)
	surface.draw_circle(center, 2.4, Color("#f8f4dc"))
	if value > 0:
		surface.surface_label_centered(PlayerTextScript.whole_number(mini(99, value)), Rect2(center - Vector2(5, 3), Vector2(10, 6)), 5, C_DARK)


static func _chip_color_name(name: String) -> Color:
	match name:
		"pink":
			return C_PINK
		"yellow":
			return C_YELLOW
		"teal":
			return C_TEAL
		"orange":
			return C_ORANGE
		"blue", "cyan":
			return C_CYAN
		_:
			return C_SOFT


static func _patron_hair_color(patron: Dictionary) -> Color:
	match str(patron.get("silhouette", "coat")):
		"cap":
			return Color("#2d1a28")
		"rings":
			return Color("#513315")
		"glasses":
			return Color("#08090e")
		_:
			return Color("#2b1630")


static func _patron_jacket_color(patron: Dictionary) -> Color:
	match str(patron.get("seat_style", "open")):
		"vest":
			return Color("#262033")
		"jacket":
			return Color("#27333b")
		_:
			return Color("#1d2030")


static func _style_accent(style: Dictionary) -> Color:
	var accent_value: Variant = style.get("accent", C_CYAN)
	if typeof(accent_value) == TYPE_COLOR:
		return accent_value
	if typeof(accent_value) == TYPE_DICTIONARY:
		accent_value = str((accent_value as Dictionary).get("name", "cyan"))
	match str(accent_value):
		"pink":
			return C_PINK
		"teal":
			return C_TEAL
		"yellow":
			return C_YELLOW
		"orange":
			return C_ORANGE
		_:
			return C_CYAN


static func _surface_clock(surface) -> float:
	return float(surface.surface_flicker()) if surface != null and surface.has_method("surface_flicker") else float(Time.get_ticks_msec()) / 1000.0


static func _dictionary_array_view(value: Variant) -> Array:
	if typeof(value) != TYPE_ARRAY:
		return []
	var source: Array = value
	for entry in source:
		if typeof(entry) == TYPE_DICTIONARY:
			continue
		# Filter malformed fixtures outside the production draw path.
		var filtered: Array = []
		for candidate in source:
			if typeof(candidate) == TYPE_DICTIONARY:
				filtered.append(candidate)
		return filtered
	return source


static func _dict_view(value: Variant) -> Dictionary:
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}
