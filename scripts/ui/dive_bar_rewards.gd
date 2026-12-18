extends Node2D

const ItemIconArt := preload("res://scripts/ui/item_icon_art.gd")
const BarArt := preload("res://scripts/ui/bar_interior_art.gd")
const GLASS_BREAK := preload("res://assets/audio/dive_bar/bottle_shatter.wav")
const PRIZE_COLLECT := preload("res://assets/audio/dive_bar/prize_collect.wav")
const TICKET_ICONS := {
	"pack": preload("res://assets/art/scratch_tickets/ticket_pack.webp"),
	"booster": preload("res://assets/art/scratch_tickets/booster_liner.webp"),
	"bundle": preload("res://assets/art/scratch_tickets/bundle_sleeve.webp"),
}
const COLORS := {"gold": Color("#ffcf70"), "item": Color("#91e2bb"), "ticket": Color("#f8a6da")}
const INK := Color("#211c29")
const PAPER := Color("#fff0d7")
const RECEIPT_OFFSET_Y := BarArt.COUNTER_BASE - BarArt.COUNTER_BACK_EDGE + 132.0
const LIFT_START := 0.10
const LIFT_END := 0.58
const FLIGHT_START := 1.56
const ARRIVAL := 2.24
const END := 3.30

var stage: Control
var home_position: Callable
var reduce_motion := false
var _queue: Array[Dictionary] = []
var _active: Dictionary = {}
var _elapsed := 0.0
var _notice := 0.0
var _break_gap := 0.0
var _break_sound := AudioStreamPlayer.new()
var _collect_sound := AudioStreamPlayer.new()


func _ready() -> void:
	_break_sound.stream = GLASS_BREAK
	_break_sound.bus = &"SFX"
	_break_sound.volume_db = -6.0
	_break_sound.max_polyphony = 3
	add_child(_break_sound)
	_collect_sound.stream = PRIZE_COLLECT
	_collect_sound.bus = &"SFX"
	_collect_sound.volume_db = -7.0
	add_child(_collect_sound)


func shatter(point: Vector2, bottle_index: int, fall_energy: float, reward: Dictionary) -> void:
	if is_visible_in_tree() and _break_gap <= 0.0:
		var impact := smoothstep(1.0, 1.65, fall_energy)
		_break_sound.volume_db = lerpf(-8.0, -4.5, impact)
		_break_sound.pitch_scale = lerpf(1.03, 0.89, impact) + float(bottle_index % 5) * 0.023
		_break_sound.play()
		_break_gap = 0.065
	if not reward.is_empty():
		_queue.append({"point": point, "reward": reward})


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
	if not _active.is_empty() and before < ARRIVAL and _elapsed >= ARRIVAL:
		_collect_sound.play()
	if _elapsed >= END:
		_active.clear()
	if _active.is_empty() and not _queue.is_empty():
		_active = _queue.pop_front()
		var reward: Dictionary = _active.reward
		_active["texture"] = _texture(reward)
		_elapsed = 0.0
	queue_redraw()


func _texture(reward: Dictionary) -> Texture2D:
	if reward.kind == "ticket":
		return TICKET_ICONS.get(reward.product)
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
	var reward: Dictionary = _active.reward
	var accent: Color = COLORS[reward.kind]
	var origin := _screen_point(_active.point)
	var home: Vector2 = home_position.call()
	var ui_scale := clampf(viewport_size.x / 1100.0, 0.64, 1.0)
	var panel_size := Vector2(302, 88) * ui_scale
	var floor_offset := Vector2(18.0 * ui_scale, RECEIPT_OFFSET_Y * stage.scale.y)
	var panel_at := (origin + floor_offset).clamp(Vector2(8, 8), viewport_size - panel_size - Vector2(8, 8))
	var panel := Rect2(panel_at, panel_size)
	var resting := panel_at + Vector2(43, 43) * ui_scale
	var flight := smoothstep(FLIGHT_START, ARRIVAL, _elapsed)
	var destination := str(reward.destination)
	var result := str(reward.title)
	var revealed := smoothstep(0.33, LIFT_END, _elapsed)
	var opacity := minf(revealed, 1.0 - smoothstep(END - 0.35, END, _elapsed))
	_draw_receipt(font, panel, ui_scale, accent, opacity, result, destination, _elapsed >= ARRIVAL)
	if not reduce_motion and _elapsed >= LIFT_START and _elapsed < LIFT_END:
		var lift := smoothstep(LIFT_START, LIFT_END, _elapsed)
		var rising := origin - Vector2(0.0, lerpf(17.0, 61.0, lift) * ui_scale)
		_draw_icon(_active.texture, rising, lerpf(16.0, 42.0, lift) * ui_scale,
			lerpf(0.56, 1.0, lift), accent, smoothstep(0.0, 0.26, lift) * (1.0 - revealed))
	if _elapsed < ARRIVAL:
		var center := resting
		if flight > 0.0 and not reduce_motion:
			for i in range(1, 7):
				var behind := maxf(0.0, flight - i * 0.047)
				draw_circle(_flight_point(resting, home, behind), (7.0 - float(i)) * ui_scale,
					Color(accent, 0.36 * (1.0 - i / 7.0)), true, -1.0, true)
			center = _flight_point(resting, home, flight)
		if revealed > 0.0:
			var icon_size := 62.0 * lerpf(1.0, 0.38, flight) * ui_scale
			_draw_icon(_active.texture, center, icon_size, 1.0, accent, revealed)
	elif _elapsed >= ARRIVAL and _elapsed < ARRIVAL + 0.66:
		_burst(home, accent, (_elapsed - ARRIVAL) / 0.66, 18.0 if reduce_motion else 49.0)


func _screen_point(point: Vector2) -> Vector2:
	return stage.position + point * stage.scale


func _flight_point(from: Vector2, to: Vector2, t: float) -> Vector2:
	return from.lerp(to, t) - Vector2(0.0, sin(t * PI) * clampf(from.distance_to(to) * 0.22, 62.0, 126.0))


func _draw_receipt(font: Font, rect: Rect2, ui_scale: float, accent: Color, opacity: float,
		title: String, destination: String, delivered: bool) -> void:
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
	draw_string(font, Vector2(x, rect.position.y + 21.0 * ui_scale), "BOTTLE FIND",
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
