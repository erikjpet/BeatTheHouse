extends RefCounted
## Keep authored gameplay slots in their 900 x 430 coordinate system.
## A room may extend on either side of those slots, as in the Dive Bar.
const INDEX := "res://data/environments/punchline_interiors.json"
const Motion := preload("res://scripts/ui/pixel_scene/punchline_motion.gd")
const SCALE := 430.0 / 720.0
const ROOMS := ["punchline_club", "small_underground_casino", "punchline_back_room"]
const SWAP_TABLE := Rect2(Vector2(88, 324) * SCALE, Vector2(300, 180) * SCALE)
const SWAP_ARROW := Rect2(Vector2(870, 567) * SCALE, Vector2(160, 37) * SCALE)

# Visible surfaces in art pixels, relative to the first sprite's center.
# Keep the full model available for clicks, including legs and transparent padding.
const GUIDE_SURFACES := {
	"travel:leave": Rect2(-68, -18, 136, 36),
	"environment_layer:ambient": Rect2(-17, -39, 46, 90),
	"event:crew_rook_ride": Rect2(-21, -25, 42, 50),
	"event:crew_practice_rig": Rect2(-108, -49, 216, 62),
	"event:crew_planning_table": Rect2(-126, -77, 252, 73),
	"event:crew_mags_bench": Rect2(-86, -54, 172, 49),
	"event:numbers_desk": Rect2(-115, -49, 230, 60),
	"game:crew_draw_poker": Rect2(-118, -65, 236, 56),
	"game:blackjack": Rect2(-118, -65, 236, 56),
}

var art_origin: Vector2
var board_size: Vector2
var slot_offset: Vector2
var slot_spacing := Vector2.ONE
var dragging := false
var center_stage_on_arrival := false
var art_key: String
var scenery: Array[Dictionary] = []
var fixtures := {}
var counter: Array[Dictionary] = []
var foreground: Array[Dictionary] = []
var moving: Array[Dictionary] = []
var board_transform := Transform2D.IDENTITY
var previous := Vector2(-1000, -1000)
var clock := 0.0


func _init(key: String) -> void:
	art_key = key
	art_origin = Vector2(528, 0) if key in ["punchline_club", "small_underground_casino"] else Vector2.ZERO
	board_size = (Vector2(1935, 720) + art_origin) * SCALE
	slot_offset = Vector2(214, 0) * SCALE
	if key == "small_underground_casino":
		# The arcade occupies the extension. Spread the anchor points across
		# it without stretching the furniture, characters or touch targets.
		slot_spacing.x += art_origin.x * SCALE / 900.0
	else:
		slot_offset += art_origin * SCALE
	var rooms: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	var room: Dictionary = rooms[key]
	var sheets := {}
	for layer: Dictionary in room.layers:
		var sheet: String = layer.get("sheet", room.sheet)
		if not sheets.has(sheet):
			sheets[sheet] = load("res://assets/art/environments/%s.png" % sheet)
		var r: Array = layer.region
		var source := Rect2(r[0], r[1], r[2], r[3])
		var bounds := Rect2(Vector2(layer.at[0], layer.at[1]), source.size)
		var sprite := {
			"atlas": sheets[sheet],
			"source": source, "bounds": bounds,
			"frames": int(layer.get("frames", 1)), "fps": float(layer.get("fps", 0.0)),
		}
		if layer.has("response"):
			sprite.motion = Motion.new(layer.response, bounds)
			moving.append(sprite)
		if layer.has("owner"):
			if not fixtures.has(layer.owner):
				fixtures[layer.owner] = []
			fixtures[layer.owner].append(sprite)
		elif layer.get("plane") == "counter":
			counter.append(sprite)
		elif layer.get("plane") == "front":
			foreground.append(sprite)
		else:
			scenery.append(sprite)


func model_rect(authored: Rect2) -> Rect2:
	var center := slot_offset + authored.get_center() * slot_spacing
	return Rect2(center - authored.size * 0.5, authored.size)


func placement_point(point: Vector2) -> Vector2:
	return (point - slot_offset) / slot_spacing


# Account for padding below each model so every cabinet sits on the same baseline.
func cabinet_rect(prop: String, slot: Rect2, scale: float) -> Rect2:
	var model: Vector2
	var lift := 0.0
	match prop:
		"video_poker_machine":
			model = Vector2(104, 88)
		"coin_pusher_room":
			model = Vector2(92, 84)
			lift = -3.0
		"claw_machine":
			model = Vector2(86, 80)
			lift = 6.0
		_:
			return Rect2()
	var foot := Vector2(slot.get_center().x, slot.end.y - lift * scale)
	return Rect2(foot - Vector2(model.x * 0.5, model.y) * scale, model * scale)


func draw_room(canvas: PaintLayers, seconds: float, board_pointer: Vector2, transform: Transform2D) -> void:
	clock = seconds
	if not transform.is_equal_approx(board_transform):
		previous = Vector2(-1000, -1000)
	board_transform = transform
	var pointer := board_pointer / SCALE - art_origin
	for sprite in moving:
		sprite.motion.sample(clock, sprite.get("brush_bounds", sprite.bounds), pointer, previous)
	previous = pointer
	for sprite in scenery:
		_draw_fixed(canvas, sprite)


func draw_bar(canvas: PaintLayers) -> void:
	for sprite in counter:
		_draw_fixed(canvas, sprite)


func draw_foreground(canvas: PaintLayers) -> void:
	for sprite in foreground:
		_draw_fixed(canvas, sprite)


func _fixture_scale(id: String, rect: Rect2, body: Rect2) -> float:
	# Door jambs and lintels extend vertically beyond the handle's hit region.
	if id.begins_with("environment_layer:") and id != "environment_layer:ambient":
		return rect.size.y / (72.0 / SCALE)
	elif id in ["game:crew_draw_poker", "game:blackjack"]:
		# Both table guides are 96 units high. Preserve the full art, including
		# the rail and feet outside the guide, so it lines up with the seats.
		return SCALE * rect.size.y / 96.0
	elif id == "event:crew_rook_ride":
		# The guide includes grab padding above and below the small key hook.
		return SCALE * rect.size.y / 64.0
	return minf(rect.size.x / body.size.x, rect.size.y / body.size.y)


func guide_bounds(id: String, rect: Rect2) -> Rect2:
	var surface: Rect2 = GUIDE_SURFACES.get(id, Rect2())
	if id == "event:side_door":
		# The upstairs knocker sits higher in its frame than the downstairs bell.
		surface = Rect2(-26, -42, 52, 60) if art_key == "punchline_club" else Rect2(-30, -27, 60, 50)
	if not surface.has_area() or not fixtures.has(id):
		return Rect2()
	var scale := _fixture_scale(id, rect, fixtures[id][0].bounds)
	return Rect2(rect.get_center() + surface.position * scale, surface.size * scale)


func draw_fixture(canvas: PaintLayers, id: String, rect: Rect2, seconds: float, focused: bool) -> bool:
	if not fixtures.has(id):
		return false
	var sprites: Array = fixtures[id]
	var body: Rect2 = sprites[0].bounds
	var ratio := _fixture_scale(id, rect, body)
	for sprite: Dictionary in sprites:
		var bounds: Rect2 = sprite.bounds
		var target := Rect2(rect.get_center() + (bounds.position - body.get_center()) * ratio, bounds.size * ratio)
		var source := _frame(sprite, seconds)
		if focused and sprite.frames > 1 and sprite.fps == 0.0:
			source.position.x += source.size.x
		canvas.draw_texture_rect_region(sprite.atlas, target, source)
		if sprite.has("motion"):
			# The four poker seats follow the table through layout edits.
			sprite.brush_bounds = Rect2(target.position / SCALE - art_origin, target.size / SCALE)
			_draw_swivel(canvas, sprite.motion, target, ratio)
	return true


func _draw_fixed(canvas: PaintLayers, sprite: Dictionary) -> void:
	var bounds: Rect2 = sprite.bounds
	var source := _frame(sprite, clock)
	var target := Rect2((bounds.position + art_origin) * SCALE, bounds.size * SCALE)
	var motion: Motion = sprite.get("motion")
	if motion != null:
		if motion.kind == "flip" and motion.inside:
			source.position.x += bounds.size.x
		if motion.angle != 0.0:
			var anchor := (bounds.position + motion.pivot + art_origin) * SCALE
			var turn := Transform2D(motion.angle, anchor).translated_local(-anchor)
			canvas.draw_set_transform_matrix(board_transform * turn)
	canvas.draw_texture_rect_region(sprite.atlas, target, source)
	if motion != null and motion.angle != 0.0:
		canvas.draw_set_transform_matrix(board_transform)
	if motion != null:
		_draw_swivel(canvas, motion, target, SCALE)


func _draw_swivel(canvas: PaintLayers, motion: Motion, target: Rect2, ratio: float) -> void:
	if motion.kind != "spin" or motion.turn == 0.0:
		return
	var seat := Vector2(target.get_center().x, target.position.y + 17 * ratio)
	for i in 2:
		var a := motion.turn + i*PI
		var tip := seat + Vector2(cos(a)*31, sin(a)*10) * ratio
		canvas.draw_line(seat, tip, Color("efba8b80"), 1.0)
		canvas.draw_circle(tip, 1.25, Color("f4cb98"))


func _frame(sprite: Dictionary, seconds: float) -> Rect2:
	var source: Rect2 = sprite.source
	if sprite.frames > 1:
		source.position.x += (int(seconds * sprite.fps) % int(sprite.frames)) * source.size.x
	return source
