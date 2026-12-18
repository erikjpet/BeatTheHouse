extends Node2D

const ItemIconArt := preload("res://scripts/ui/item_icon_art.gd")
const TICKET_ICONS := {
	"pack": preload("res://assets/art/scratch_tickets/ticket_pack.webp"),
	"booster": preload("res://assets/art/scratch_tickets/booster_liner.webp"),
	"bundle": preload("res://assets/art/scratch_tickets/bundle_sleeve.webp"),
}
const COLORS := {"gold": Color("#ffcf70"), "item": Color("#91e2bb"), "ticket": Color("#f8a6da")}
const INK := Color("#211c29")
const PAPER := Color("#fff0d7")
const GLASS := [Color("#a7d9c1"), Color("#f1c88a"), Color("#c4e2e6")]
const LIQUID := [Color("#dca660"), Color("#c47b59"), Color("#d5b58a")]
const SPRAY := [Vector2(-56, 34), Vector2(-39, 48), Vector2(-24, 44), Vector2(-4, 54),
	Vector2(18, 42), Vector2(38, 47), Vector2(62, 37)]
const SHARDS := [Vector2(-65, 31), Vector2(-44, 42), Vector2(-17, 29), Vector2(8, 47),
	Vector2(28, 30), Vector2(49, 44), Vector2(68, 33)]
const SPLASH_END := 0.88
const LIFT_START := 0.14
const LIFT_END := 0.70
const FLIGHT_START := 1.56
const ARRIVAL := 2.24
const END := 3.30

var stage: Control
var home_position: Callable
var reduce_motion := false
var _splashes: Array[Dictionary] = []
var _queue: Array[Dictionary] = []
var _active: Dictionary = {}
var _elapsed := 0.0
var _notice := 0.0


func shatter(point: Vector2, bottle_index: int, reward: Dictionary) -> void:
	_splashes.append({"point": point, "age": 0.0, "palette": bottle_index % GLASS.size()})
	if not reward.is_empty():
		_queue.append({"point": point, "reward": reward})


func notify_save_failure() -> void:
	_notice = 3.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _splashes.is_empty() and _queue.is_empty() and _active.is_empty() and _notice <= 0.0:
		return
	for i in range(_splashes.size() - 1, -1, -1):
		_splashes[i].age += delta
		if _splashes[i].age >= SPLASH_END:
			_splashes.remove_at(i)
	_notice = maxf(0.0, _notice - delta)
	_elapsed += delta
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
	for splash in _splashes:
		_draw_counter_splash(_screen_point(splash.point), splash.age, splash.palette)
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
	var floor_offset := Vector2(18.0 * ui_scale, 132.0 * stage.scale.y)
	var panel_at := (origin + floor_offset).clamp(Vector2(8, 8), viewport_size - panel_size - Vector2(8, 8))
	var panel := Rect2(panel_at, panel_size)
	var resting := panel_at + Vector2(43, 43) * ui_scale
	var lift := smoothstep(LIFT_START, LIFT_END, _elapsed)
	var flight := smoothstep(FLIGHT_START, ARRIVAL, _elapsed)
	var destination := str(reward.destination)
	var result := str(reward.title)
	var revealed := smoothstep(0.33, LIFT_END, _elapsed)
	var opacity := minf(revealed, 1.0 - smoothstep(END - 0.35, END, _elapsed))
	_draw_receipt(font, panel, ui_scale, accent, opacity, result, destination, _elapsed >= ARRIVAL)
	if _elapsed >= LIFT_START and _elapsed < ARRIVAL:
		var center := resting
		if not reduce_motion:
			center = origin.lerp(resting, lift) - Vector2(0.0, sin(lift * PI) * 81.0 * ui_scale)
		if flight > 0.0 and not reduce_motion:
			for i in range(1, 7):
				var behind := maxf(0.0, flight - i * 0.047)
				draw_circle(_flight_point(resting, home, behind), (7.0 - float(i)) * ui_scale,
					Color(accent, 0.36 * (1.0 - i / 7.0)), true, -1.0, true)
			center = _flight_point(resting, home, flight)
		var icon_size := lerpf(11.0, 62.0, lift) * lerpf(1.0, 0.38, flight) * ui_scale
		var turn := lerpf(0.26, 1.0, lift)
		var icon_alpha := smoothstep(LIFT_START, LIFT_START + 0.15, _elapsed)
		_draw_icon(_active.texture, center, icon_size, turn, accent, icon_alpha)
	elif _elapsed >= ARRIVAL and _elapsed < ARRIVAL + 0.66:
		_burst(home, accent, (_elapsed - ARRIVAL) / 0.66, 18.0 if reduce_motion else 49.0)


func _draw_counter_splash(origin: Vector2, age: float, palette: int) -> void:
	var depth_scale := stage.scale.x * (0.5 if reduce_motion else 1.0)
	var liquid: Color = LIQUID[palette]
	var glass: Color = GLASS[palette]
	var fade := 1.0 - smoothstep(0.36, SPLASH_END, age)
	var spread := smoothstep(0.0, 0.55, age)
	var puddle := origin + Vector2(0, 10.0 + spread * 22.0) * depth_scale
	draw_set_transform(puddle, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, (11.0 + spread * 29.0) * depth_scale, Color(liquid, fade * 0.29), true, -1.0, true)
	draw_circle(Vector2(-9.0, -3.0) * depth_scale, (4.0 + spread * 9.0) * depth_scale,
		Color(liquid.lightened(0.45), fade * 0.43), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	for i in range(SPRAY.size()):
		var t := clampf(age / (0.33 + float(i % 3) * 0.063), 0.0, 1.0)
		var jet: Vector2 = SPRAY[i]
		var lift := sin(t * PI) * (25.0 + float(i % 4) * 5.0)
		var drop := origin + (jet * t - Vector2(0.0, lift)) * depth_scale
		var splash_alpha := fade * (1.0 - smoothstep(0.76, 1.0, t))
		var tail := Vector2(-jet.x * 0.11, lerpf(9.0, -6.0, t)) * depth_scale
		draw_line(drop + tail, drop, Color(liquid, splash_alpha * 0.85), maxf(1.0, 3.5 * depth_scale), true)
		draw_circle(drop, maxf(1.0, (2.9 - t) * depth_scale), Color(liquid.lightened(0.44), splash_alpha), true, -1.0, true)
	for i in range(SHARDS.size()):
		var t := clampf(age / (0.42 + float(i % 4) * 0.074), 0.0, 1.0)
		var scatter: Vector2 = SHARDS[i]
		var ground := origin + scatter * t * depth_scale
		var lift := sin(t * PI) * (27.0 + float((i + 1) % 3) * 10.0)
		var tip := ground - Vector2(0.0, lift * depth_scale)
		var angle := float(i) * 1.3 + t * (3.2 if i % 2 == 0 else -3.2)
		var extent := depth_scale * (1.0 + float(i % 3) * 0.21)
		var a := tip + Vector2(-3.2, 2.0).rotated(angle) * extent
		var b := tip + Vector2(5.4, -2.7).rotated(angle) * extent
		var c := tip + Vector2(1.0, 4.2).rotated(angle) * extent
		draw_circle(ground, maxf(1.0, 2.8 * extent), Color(INK, fade * lerpf(0.29, 0.51, t)), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([a, b, c]), Color(glass.darkened(0.18), fade * 0.88))
		draw_line(a, b, Color(glass.lightened(0.48), fade), maxf(1.0, extent), true)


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
