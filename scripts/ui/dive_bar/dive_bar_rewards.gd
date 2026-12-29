extends Node2D

const ItemIconArt := preload("res://scripts/ui/collection/item_icon_art.gd")
const BarArt := preload("res://scripts/ui/bar_interior_art.gd")
const GLASS_BREAK := preload("res://assets/audio/dive_bar/bottle_shatter.wav")
const PRIZE_COLLECT := preload("res://assets/audio/dive_bar/prize_collect.wav")
const RARE_FIND := preload("res://assets/audio/dive_bar/rare_find.wav")
const CHANGE_CLINK := preload("res://assets/audio/dive_bar/change_clink.wav")
const REGISTER_CASHOUT := preload("res://assets/audio/dive_bar/register_cashout.wav")
const TICKET_ICONS := {
	"pack": "res://assets/art/scratch_tickets/ticket_pack.webp",
	"booster": "res://assets/art/scratch_tickets/booster_liner.webp",
	"bundle": "res://assets/art/scratch_tickets/bundle_sleeve.webp",
}
const COLORS := {"gold": Color("#ffcf70"), "item": Color("#91e2bb"), "ticket": Color("#f8a6da")}
const INK := Color("#211c29")
const PAPER := Color("#fff0d7")
const RECEIPT_OFFSET_Y := BarArt.COUNTER_BASE - BarArt.COUNTER_BACK_EDGE + 132.0
const LIFT_START := 0.10
const LIFT_END := 0.78
const FLIGHT_START := 1.92
const ARRIVAL := 2.67
const END := 3.86
const CHANGE_ARRIVAL := 0.64
const CHANGE_END := 1.34
const REGISTER_OPEN := 1.02
const REGISTER_ARRIVAL := 1.98
const REGISTER_END := 3.04

var stage: Control
var room: BarArt
var home_position: Callable
var reduce_motion := false
var _queue: Array[Dictionary] = []
var _active: Dictionary = {}
var _elapsed := 0.0
var _notice := 0.0
var _break_gap := 0.0
var _break_sound := AudioStreamPlayer.new()
var _find_sound := AudioStreamPlayer.new()
var _collect_sound := AudioStreamPlayer.new()


func _ready() -> void:
	_break_sound.stream = GLASS_BREAK
	_break_sound.bus = &"SFX"
	_break_sound.volume_db = -6.0
	_break_sound.max_polyphony = 3
	add_child(_break_sound)
	_find_sound.bus = &"SFX"
	add_child(_find_sound)
	_collect_sound.stream = PRIZE_COLLECT
	_collect_sound.bus = &"SFX"
	_collect_sound.volume_db = -7.0
	add_child(_collect_sound)


func queue_reward(reward: Dictionary) -> void:
	# The register settles in roll order even when a lower bottle lands first.
	_queue.append(reward)


func shatter(point: Vector2, bottle_index: int, fall_energy: float, reward: Dictionary) -> void:
	if is_visible_in_tree() and _break_gap <= 0.0:
		var impact := smoothstep(1.0, 1.65, fall_energy)
		_break_sound.volume_db = lerpf(-8.0, -4.5, impact)
		_break_sound.pitch_scale = lerpf(1.03, 0.89, impact) + float(bottle_index % 5) * 0.023
		_break_sound.play()
		_break_gap = 0.065
	if not reward.is_empty():
		reward["point"] = point


func notify_save_failure() -> void:
	_notice = 3.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_break_gap = maxf(0.0, _break_gap - delta)
	if _queue.is_empty() and _active.is_empty() and _notice <= 0.0:
		return
	_notice = maxf(0.0, _notice - delta)
	var before := _elapsed
	_elapsed += delta
	if not _active.is_empty():
		_advance_find(before)
	if _active.is_empty() and not _queue.is_empty() and _queue[0].has("point"):
		_active = _queue.pop_front()
		_active["texture"] = _texture(_active)
		_elapsed = 0.0
	queue_redraw()


func _advance_find(before: float) -> void:
	if _active.kind == "change":
		var payout := int(_active.gold_awarded) > 0
		if before < CHANGE_ARRIVAL and _elapsed >= CHANGE_ARRIVAL:
			room.register_change_cents = MetaCollectionService.DIVE_BAR_CHANGE_TARGET if payout else int(_active.change_cents)
			_play_find_sound(CHANGE_CLINK, -9.0)
		if payout and before < REGISTER_OPEN and _elapsed >= REGISTER_OPEN:
			room.register_change_cents = int(_active.change_cents)
			room.register_hover_hold = maxf(room.register_hover_hold, 0.75)
			_play_find_sound(REGISTER_CASHOUT, -7.0)
		if payout and before < REGISTER_ARRIVAL and _elapsed >= REGISTER_ARRIVAL:
			_collect_sound.play()
		if _elapsed >= (REGISTER_END if payout else CHANGE_END):
			_active.clear()
		return
	if before < LIFT_START and _elapsed >= LIFT_START:
		_play_find_sound(RARE_FIND, -7.0)
	if before < ARRIVAL and _elapsed >= ARRIVAL:
		_collect_sound.play()
	if _elapsed >= END:
		_active.clear()


func _play_find_sound(sample: AudioStream, volume: float) -> void:
	_find_sound.stream = sample
	_find_sound.volume_db = volume
	_find_sound.play()


func _texture(reward: Dictionary) -> Texture2D:
	if reward.kind == "ticket":
		var path: String = TICKET_ICONS.get(reward.product, "")
		return load(path) as Texture2D if not path.is_empty() else null
	if reward.kind == "item":
		var path := ItemIconArt.path(str(reward.get("asset_path", "")), str(reward.get("item_id", "")))
		var fallback := "res://assets/art/items/bag.png"
		return load(path if not path.is_empty() and ResourceLoader.exists(path, "Texture2D") else fallback) as Texture2D
	return null


func _draw() -> void:
	var viewport_size := (stage.get_parent() as Control).size
	var font := ThemeDB.fallback_font
	if _notice > 0.0:
		draw_string(font, Vector2(0, viewport_size.y - 30.0), "Bottle rewards could not be saved.",
			HORIZONTAL_ALIGNMENT_CENTER, viewport_size.x, 16, PAPER)
	if _active.is_empty():
		return
	if _active.kind == "change":
		_draw_change(viewport_size, font)
	else:
		_draw_rare_find(viewport_size, font)


func _draw_rare_find(viewport_size: Vector2, font: Font) -> void:
	var accent: Color = COLORS[_active.kind]
	var origin := _screen_point(_active.point)
	var home: Vector2 = home_position.call()
	var ui_scale := clampf(viewport_size.x / 1100.0, 0.64, 1.0)
	var panel := _receipt_bounds(origin, viewport_size, ui_scale)
	var resting := panel.position + Vector2(43, 43) * ui_scale
	var flight := smoothstep(FLIGHT_START, ARRIVAL, _elapsed)
	var revealed := smoothstep(0.42, LIFT_END, _elapsed)
	var opacity := minf(revealed, 1.0 - smoothstep(END - 0.35, END, _elapsed))
	_draw_receipt(font, panel, ui_scale, accent, opacity, "RARE BOTTLE FIND",
		str(_active.title), str(_active.destination), _elapsed >= ARRIVAL)
	if not reduce_motion and _elapsed >= LIFT_START and _elapsed < LIFT_END:
		var lift := smoothstep(LIFT_START, LIFT_END, _elapsed)
		var rising := origin - Vector2(0.0, lerpf(23.0, 77.0, lift) * ui_scale)
		_rare_glints(rising, accent, lift, ui_scale)
		_draw_icon(_active.texture, rising, lerpf(16.0, 55.0, lift) * ui_scale,
			lerpf(0.56, 1.0, lift), accent, smoothstep(0.0, 0.26, lift) * (1.0 - revealed))
	if _elapsed < ARRIVAL:
		if revealed > 0.0:
			var center := resting if reduce_motion else _draw_journey(resting, home, flight, accent, ui_scale)
			var icon_size := 62.0 * lerpf(1.0, 0.38, flight) * ui_scale
			_draw_icon(_active.texture, center, icon_size, 1.0, accent, revealed)
	elif _elapsed < ARRIVAL + 0.66:
		_burst(home, accent, (_elapsed - ARRIVAL) / 0.66, 18.0 if reduce_motion else 49.0)


func _draw_change(viewport_size: Vector2, font: Font) -> void:
	var ui_scale := clampf(viewport_size.x / 1100.0, 0.64, 1.0)
	var cents := int(_active.cents)
	var payout := int(_active.gold_awarded) > 0
	var copper := Color("#df9c69")
	var silver := Color("#d7d6db")
	var metal := copper if cents == 1 else silver
	var tray := _bar_point(BarArt.REGISTER_CHANGE_POINT)
	var drawer := _bar_point(BarArt.REGISTER_PAYOUT_POINT)
	if _elapsed < CHANGE_ARRIVAL:
		var flight := smoothstep(0.06, CHANGE_ARRIVAL, _elapsed)
		var lift := _screen_point(_active.point) - Vector2(0.0, 19.0 * ui_scale)
		var center := tray if reduce_motion else _draw_journey(lift, tray, flight, metal, ui_scale, 0.55)
		var turn := 1.0 if reduce_motion else 0.30 + 0.70 * absf(cos(TAU * flight))
		_draw_change_coin(font, center, cents, metal, ui_scale, turn, smoothstep(0.01, 0.12, _elapsed))
	elif _elapsed < CHANGE_ARRIVAL + 0.48:
		var t := clampf((_elapsed - CHANGE_ARRIVAL) / 0.48, 0.0, 1.0)
		_burst(tray, metal, t, 14.0 if reduce_motion else 24.0 * ui_scale)
		var float_up := 19.0 + (0.0 if reduce_motion else 11.0 * t)
		draw_string(font, tray - Vector2(27.0 * ui_scale, float_up * ui_scale), "+%d¢" % cents,
			HORIZONTAL_ALIGNMENT_CENTER, 54.0 * ui_scale, roundi(17.0 * ui_scale), Color(metal, 1.0 - t * t))
	if not payout or _elapsed < REGISTER_OPEN:
		return
	var payoff := COLORS.gold
	var home: Vector2 = home_position.call()
	var journey := smoothstep(REGISTER_OPEN + 0.10, REGISTER_ARRIVAL, _elapsed)
	var counter_lip := _bar_point(Vector2(BarArt.REGISTER_PAYOUT_POINT.x, BarArt.COUNTER_BACK_EDGE))
	var panel := _receipt_bounds(counter_lip, viewport_size, ui_scale)
	var opacity := smoothstep(REGISTER_OPEN, REGISTER_OPEN + 0.30, _elapsed) * (1.0 - smoothstep(REGISTER_END - 0.34, REGISTER_END, _elapsed))
	_draw_receipt(font, panel, ui_scale, payoff, opacity, "REGISTER PAYOUT", "1 Gold", "Home treasury", _elapsed >= REGISTER_ARRIVAL)
	if _elapsed < REGISTER_ARRIVAL:
		var start := drawer - Vector2(0.0, 19.0 * ui_scale)
		var center := panel.position + Vector2(43, 43) * ui_scale if reduce_motion else _draw_journey(start, home, journey, payoff, ui_scale)
		_draw_icon(null, center, lerpf(23.0, 41.0, sin(journey * PI)) * ui_scale, 1.0, payoff, opacity)
		if _elapsed < REGISTER_OPEN + 0.47:
			_burst(drawer, payoff, (_elapsed - REGISTER_OPEN) / 0.47, 18.0 if reduce_motion else 33.0)
	elif _elapsed < REGISTER_ARRIVAL + 0.62:
		_burst(home, payoff, (_elapsed - REGISTER_ARRIVAL) / 0.62, 18.0 if reduce_motion else 47.0)


func _receipt_bounds(origin: Vector2, viewport_size: Vector2, ui_scale: float) -> Rect2:
	var panel_size := Vector2(302, 88) * ui_scale
	var floor_offset := Vector2(18.0 * ui_scale, RECEIPT_OFFSET_Y * stage.scale.y)
	return Rect2((origin + floor_offset).clamp(Vector2(8, 8), viewport_size - panel_size - Vector2(8, 8)), panel_size)


func _draw_journey(from: Vector2, to: Vector2, flight: float, accent: Color, ui_scale: float, height := 1.0) -> Vector2:
	for i in range(1, 7):
		var behind := maxf(0.0, flight - i * 0.047)
		if behind > 0.0:
			draw_circle(_flight_point(from, to, behind, height), (7.0 - float(i)) * ui_scale,
				Color(accent, 0.36 * (1.0 - i / 7.0)), true, -1.0, true)
	return _flight_point(from, to, flight, height)


func _draw_change_coin(font: Font, point: Vector2, cents: int, metal: Color, ui_scale: float, turn: float, opacity: float) -> void:
	var radius := (11.0 if cents == 5 else 9.0) * ui_scale
	draw_set_transform(point, 0.0, Vector2(turn, 1.0))
	draw_circle(Vector2(0, 1.8), radius, Color(metal.darkened(0.44), opacity), true, -1.0, true)
	draw_circle(Vector2.ZERO, radius, Color(metal, opacity), true, -1.0, true)
	draw_arc(Vector2.ZERO, radius - 1.8, PI, TAU, 16, Color(metal.lightened(0.50), opacity), 1.0, true)
	draw_string(font, Vector2(-radius, 3.0 * ui_scale), str(cents), HORIZONTAL_ALIGNMENT_CENTER,
		radius * 2.0, roundi(11.0 * ui_scale), Color(INK, opacity))
	draw_set_transform(Vector2.ZERO)


func _rare_glints(center: Vector2, accent: Color, lift: float, ui_scale: float) -> void:
	var alpha := sin(lift * PI)
	var radius := lerpf(8.0, 49.0, lift) * ui_scale
	draw_circle(center, radius * 0.78, Color(accent, alpha * 0.12), true, -1.0, true)
	draw_arc(center, radius, 0.25, TAU - 0.55, 36, Color(accent, alpha * 0.71), 1.4, true)
	for i in range(7):
		var direction := Vector2.from_angle(float(i) * TAU / 7.0 + 0.13 + lift * 0.63)
		var point := center + direction * radius * (1.0 + float(i % 3) * 0.12)
		var arm := direction * ui_scale * (3.0 + float(i % 3))
		draw_line(point - arm, point + arm, Color(accent.lightened(0.23), alpha), 1.5, true)
		draw_line(point - arm.orthogonal() * 0.5, point + arm.orthogonal() * 0.5, Color(PAPER, alpha), 1.0, true)


func _bar_point(point: Vector2) -> Vector2:
	return _screen_point(room.position + (BarArt.ART_ORIGIN + point) * room.scale)


func _screen_point(point: Vector2) -> Vector2:
	return stage.position + point * stage.scale


func _flight_point(from: Vector2, to: Vector2, t: float, height: float) -> Vector2:
	return from.lerp(to, t) - Vector2(0.0, sin(t * PI) * height * clampf(from.distance_to(to) * 0.22, 62.0, 126.0))


func _draw_receipt(font: Font, rect: Rect2, ui_scale: float, accent: Color, opacity: float,
		heading: String, title: String, destination: String, delivered: bool) -> void:
	if opacity <= 0.0:
		return
	draw_rect(Rect2(rect.position + Vector2(3, 5), rect.size), Color("#140f18", opacity * 0.78))
	draw_rect(rect, Color(INK, opacity * 0.98))
	draw_rect(rect.grow(-0.5), Color(accent, opacity * 0.72), false, 1.0)
	draw_rect(Rect2(rect.position, Vector2(3.0, rect.size.y)), Color(accent, opacity))
	var icon_socket := Rect2(rect.position + Vector2(12, 12) * ui_scale, Vector2.ONE * 62.0 * ui_scale)
	draw_rect(icon_socket, Color(accent, opacity * 0.09))
	if delivered:
		var c := icon_socket.get_center()
		draw_polyline(PackedVector2Array([c + Vector2(-11, 0), c + Vector2(-3, 8), c + Vector2(12, -9)]),
			Color(accent, opacity), 2.5, true)
	var x := rect.position.x + 86.0 * ui_scale
	var width := rect.end.x - x - 10.0
	draw_string(font, Vector2(x, rect.position.y + 21.0 * ui_scale), heading,
		HORIZONTAL_ALIGNMENT_LEFT, width, roundi(11.0 * ui_scale), Color(accent, opacity))
	var point_size := roundi(18.0 * ui_scale)
	var text_width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x
	point_size = maxi(8, floori(point_size * minf(1.0, width / maxf(1.0, text_width))))
	draw_string(font, Vector2(x, rect.position.y + 46.0 * ui_scale), title, HORIZONTAL_ALIGNMENT_LEFT, width,
		point_size, Color(PAPER, opacity))
	draw_string(font, Vector2(x, rect.position.y + 69.0 * ui_scale),
		("Added to " if delivered else "Sending to ") + destination, HORIZONTAL_ALIGNMENT_LEFT, width,
		roundi(12.0 * ui_scale), Color(accent, opacity))


func _draw_icon(texture: Texture2D, center: Vector2, extent: float, turn: float, accent: Color, opacity: float) -> void:
	draw_circle(center, extent * 0.68, Color(accent, opacity * 0.10), true, -1.0, true)
	if texture != null:
		var dimensions := texture.get_size()
		var image_size := dimensions * (extent / maxf(dimensions.x, dimensions.y)) * Vector2(turn, 1.0)
		draw_texture_rect(texture, Rect2(center - image_size * 0.5, image_size), false, Color(1, 1, 1, opacity))
		return
	draw_set_transform(center, 0.0, Vector2(turn, 1.0))
	draw_circle(Vector2(0, 3), extent * 0.35, Color("#a85b32", opacity), true, -1.0, true)
	draw_circle(Vector2.ZERO, extent * 0.35, Color(accent, opacity), true, -1.0, true)
	draw_arc(Vector2.ZERO, extent * 0.27, 0.0, TAU, 24, Color("#9b512e", opacity), 1.5, true)
	var vertical := Vector2(0, extent * 0.15)
	var horizontal := Vector2(extent * 0.11, 0)
	draw_polyline(PackedVector2Array([-vertical, horizontal, vertical, -horizontal, -vertical]), Color("#9b512e", opacity), 1.6, true)
	draw_set_transform(Vector2.ZERO)


func _burst(point: Vector2, accent: Color, progress: float, radius: float) -> void:
	var fade := 1.0 - progress
	draw_arc(point, lerpf(5.0, radius, progress), 0.0, TAU, 28, Color(accent, fade * 0.58), 1.2, true)
	for i in range(9):
		var direction := Vector2.from_angle(float(i) * TAU / 9.0 + 0.14)
		var c := point + direction * (7.0 + progress * radius * (0.7 + (i % 3) * 0.18))
		c.y -= radius * progress * 0.25
		var arm := 3.5 * fade
		draw_line(c - direction * arm, c + direction * arm, Color(accent, fade), 1.4, true)
