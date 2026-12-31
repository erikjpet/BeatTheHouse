extends Control

# A look under one spot of a ticket Vince still owns. Hold the spot and a nail
# lifts the foil. Let go and it falls back. If Vince's light finds the lifted
# foil, the ticket is sold at his price.
signal settled(spots: Array, caught: bool)
signal finished(caught: bool)
signal sound(cue: String)

const Sight := preload("res://scripts/games/cheats/sight.gd")
const Regions := preload("res://scripts/games/scratch_tickets/scratch_ticket_region_model.gd")
const Icons := preload("res://scripts/games/scratch_tickets/scratch_ticket_icon_renderer.gd")
const LIFT_MSEC := 900
const FALL_MSEC := 170
const SHOW_MSEC := 1500
# Small print lifts in a patch this wide, so it shows a result section.
const PATCH := 0.062
# Print smaller than this gets a magnified copy above it.
const READABLE := 26.0
const FOIL := Color("#b8bcb9")
const EDGE := Color("#f2f4ee")
const GLOW := Color("#ffe08a")

var ticket := {}
var frame := Rect2()
var regions: Array = []
var _print_type := ""
var _boxes: Array[Rect2] = []
var eyes: Array = []
var verdict := {}
var still := false
var clock := 0.0
var spot := -1
var held := false
var lift := 0.0
var decided_at := 0
var done := false


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	focus_mode = FOCUS_ALL
	texture_filter = TEXTURE_FILTER_LINEAR
	stop()


# The slip shows the same print while the lifted ticket settles back.
func printed_regions(type_id: String) -> Array:
	if type_id != _print_type or regions.is_empty():
		_print_type = type_id
		regions = Regions.layout_template(type_id)
	return regions


func start(paper: Dictionary, bounds: Rect2, tries: int, reduced_motion: bool) -> void:
	ticket = paper
	printed_regions(str(ticket.type_id))
	still = reduced_motion
	spot = 0
	held = false
	lift = 0.0
	verdict = {}
	done = false
	clock = 0.0
	frame = Rect2()
	_boxes.clear()
	_boxes.resize(regions.size())
	place(bounds, tries)
	show()
	set_process(true)
	grab_focus()


# The ticket can move when the window changes. The light keeps its place.
func place(bounds: Rect2, tries: int) -> void:
	if bounds.is_equal_approx(frame):
		return
	frame = bounds
	for i in regions.size():
		_boxes[i] = Regions.rect_for(regions[i], frame)
	var eye := Sight.dealer("Vince", Vector2(frame.get_center().x + frame.size.x * 0.12, 6), Vector2(frame.position.x - 90, frame.end.x + 90), frame.end.y - 8, str(ticket.get("id", "")), mini(8, tries * 2))
	eye.half = maxf(float(eye.half), frame.size.x * 0.17)
	eyes = [eye]
	queue_redraw()


func stop() -> void:
	hide()
	set_process(false)
	held = false
	ticket = {}


func running() -> bool:
	return visible and not ticket.is_empty()


func now() -> int:
	return int(clock)


# The pressed spot, and its neighbors when the print is too small to mean
# anything alone.
func patch(index: int) -> Array:
	var out := []
	if index < 0 or index >= regions.size():
		return out
	var center := _boxes[index].get_center()
	var reach := PATCH * frame.size.x
	for i in regions.size():
		var gap := (_boxes[i].get_center() - center).abs()
		if i == index or gap.x <= reach and gap.y <= reach:
			out.append(i)
	return out


func _bounds(spots: Array) -> Rect2:
	var out := _boxes[spots[0]]
	for i: int in spots:
		out = out.merge(_boxes[i])
	return out


func _process(delta: float) -> void:
	if not running():
		return
	advance(minf(delta, 0.1) * 1000.0)
	queue_redraw()


func advance(msec: float) -> void:
	if not verdict.is_empty():
		clock += msec
		if now() - decided_at >= SHOW_MSEC and not done:
			done = true
			finished.emit(verdict.grade != Sight.CLEAN)
		return
	# Short steps, so a slow frame never hides the light passing over.
	while msec > 0.0 and verdict.is_empty():
		var step := minf(msec, 20.0)
		msec -= step
		clock += step
		lift = clampf(lift + (step / LIFT_MSEC if held else -step / FALL_MSEC), 0.0, 1.0)
		if not held or lift < 0.06:
			continue
		if Sight.watching(eyes, now(), _bounds(patch(spot))):
			_decide(Sight.CAUGHT)
		elif lift >= 1.0:
			_decide(Sight.CLEAN)


func _decide(grade: String) -> void:
	held = false
	decided_at = now()
	verdict = {"grade": grade, "by": "Vince", "at": decided_at}
	if grade == Sight.CLEAN:
		lift = 1.0
	sound.emit("cheat_clean" if grade == Sight.CLEAN else "cheat_caught")
	settled.emit(patch(spot), grade != Sight.CLEAN)


func press(index: int) -> void:
	if index < 0 or index >= regions.size() or not verdict.is_empty():
		return
	if index != spot:
		lift = 0.0
	spot = index
	held = true
	sound.emit("cheat_nick")


func release() -> void:
	held = false


func spot_at(at: Vector2) -> int:
	var best := -1
	var nearest := 14.0
	for i in regions.size():
		var box := _boxes[i]
		var gap := at.distance_to(at.clamp(box.position, box.end))
		if gap < nearest:
			best = i
			nearest = gap
	return best


func _gui_input(event: InputEvent) -> void:
	if not running():
		return
	if event is InputEventMouseMotion:
		var over := spot_at(event.position)
		if over >= 0 and not held and verdict.is_empty() and over != spot:
			spot = over
			lift = 0.0
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if over >= 0 else CURSOR_ARROW
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press(spot_at(event.position))
		else:
			release()
		accept_event()
	elif event.is_action_pressed("ui_accept", false, true):
		press(spot)
		accept_event()
	elif event.is_action_released("ui_accept"):
		release()
		accept_event()
	elif not held and verdict.is_empty():
		for step: Array in [["ui_right", 1], ["ui_down", 1], ["ui_left", -1], ["ui_up", -1]]:
			if event.is_action_pressed(step[0], true):
				spot = posmod(spot + int(step[1]), regions.size())
				lift = 0.0
				accept_event()


func _notification(what: int) -> void:
	# A lost window never leaves the nail in the foil.
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_FOCUS_EXIT]:
		held = false


func _draw() -> void:
	if not running() or spot < 0:
		return
	Icons.prepare_next_mark(str(ticket.type_id))
	var spots := patch(spot)
	var box := _bounds(spots)
	if lift > 0.0:
		reveal(self, ticket, frame, spots, regions)
		for i: int in spots:
			_flap(_boxes[i], smoothstep(0.0, 1.0, lift), _round(regions[i]))
		if lift > 0.35:
			magnify(self, ticket, frame, spots, regions)
	elif verdict.is_empty():
		var pulse := 0.75 if still else 0.62 + 0.3 * sin(clock * 0.006)
		draw_rect(box.grow(3), Color(GLOW, pulse), false, 2.0)
	if held:
		var ring := box.get_center()
		var radius := maxf(20.0, box.size.length() * 0.5 + 8.0)
		draw_arc(ring, radius, -PI * 0.5, -PI * 0.5 + TAU, 40, Color(0.03, 0.02, 0.06, 0.7), 6.0, true)
		draw_arc(ring, radius, -PI * 0.5, -PI * 0.5 + TAU * lift, 40, GLOW, 4.0, true)
	Sight.draw(self, eyes, now(), 1.25)
	if not verdict.is_empty():
		Sight.stamp(self, verdict, Vector2(frame.get_center().x, maxf(26, frame.position.y - 48)), now() - decided_at, 34)


# The foil curls away from its left edge and the print shows behind it.
func _flap(box: Rect2, open: float, circle: bool) -> void:
	var fold := box.position.x + box.size.x * open
	var top := box.position.y
	var bottom := box.end.y
	if circle:
		var foil := _oval(box)
		for i in foil.size():
			foil[i].x = maxf(foil[i].x, fold)
		if open < 0.98:
			draw_colored_polygon(foil, Color("#a1a4a2"))
		var reach := sqrt(maxf(0.0, 1.0 - pow(open * 2.0 - 1.0, 2.0))) * box.size.y * 0.5
		top = box.get_center().y - reach
		bottom = box.get_center().y + reach
	elif open < 1.0:
		draw_rect(Rect2(fold, top, box.end.x - fold, box.size.y), Color("#a1a4a2"))
	var curl := box.size.x * 0.22 * sin(PI * minf(open, 0.93))
	if curl > 0.6 and bottom - top > 3.0:
		draw_rect(Rect2(fold, top + 2, curl * 0.7, bottom - top - 2), Color(0, 0, 0, 0.25))
		draw_polygon([Vector2(fold - curl * 0.35, top - 2), Vector2(fold + curl * 0.65, top + 1), Vector2(fold + curl * 0.65, bottom - 1), Vector2(fold - curl * 0.35, bottom + 2)],
			[EDGE, FOIL.darkened(0.25), FOIL.darkened(0.3), EDGE])


static func _round(region: Dictionary) -> bool:
	return str(region.get("mask_shape", region.get("shape", ""))) == "ellipse"


static func _oval(box: Rect2) -> PackedVector2Array:
	var edge := PackedVector2Array()
	for i in 32:
		edge.append(box.get_center() + Vector2.from_angle(TAU * i / 32.0) * box.size * 0.5)
	return edge


# Prints what lies under these spots on any canvas that can write a label.
static func reveal(s, paper: Dictionary, bounds: Rect2, spots: Array, all: Array) -> void:
	var shown := []
	for i: int in spots:
		if i >= 0 and i < all.size():
			shown.append(all[i])
			var box := Regions.rect_for(all[i], bounds)
			if _round(all[i]):
				s.draw_colored_polygon(_oval(box.grow(1)), Color("#f4ead2"))
			else:
				s.draw_rect(box, Color("#f4ead2"))
				s.draw_rect(box, Color(0.2, 0.12, 0.16, 0.45), false, 1.0)
	Icons.draw(s, paper.merged({"scratch_regions": shown, "result_ready": false}, true), bounds)


# A close look at small print, held just above the spot it came from.
static func magnify(s, paper: Dictionary, bounds: Rect2, spots: Array, all: Array) -> void:
	var known := spots.filter(func(i: int) -> bool: return i >= 0 and i < all.size())
	if known.is_empty():
		return
	var small := Regions.rect_for(all[known[0]], bounds)
	var least := minf(small.size.x, small.size.y)
	if least >= READABLE:
		return
	var area := small
	for i: int in known:
		area = area.merge(Regions.rect_for(all[i], bounds))
	var power := clampf(READABLE * 1.25 / maxf(1.0, least), 1.4, 5.0)
	var glass := Rect2(Vector2.ZERO, area.size * power).grow(7)
	glass.position = Vector2(area.get_center().x - glass.size.x * 0.5, area.position.y - glass.size.y - 12)
	glass.position.x = clampf(glass.position.x, 8.0, maxf(8.0, s.size.x - glass.size.x - 8.0))
	glass.position.y = maxf(glass.position.y, 8.0)
	s.draw_line(area.get_center(), glass.get_center(), Color(GLOW, 0.5), 2.0, true)
	s.draw_rect(glass.grow(3), Color("#17111f"))
	s.draw_rect(glass, Color("#cbb98f"))
	s.draw_rect(glass.grow(2), GLOW, false, 2.0)
	reveal(s, paper, Rect2(glass.get_center() - (area.get_center() - bounds.position) * power, bounds.size * power), known, all)


func surface_label_centered(text: String, box: Rect2, points: int, color: Color) -> void:
	surface_label_centered_plain(text, Rect2(box.position + Vector2.ONE, box.size), points, Color(0, 0, 0, 0.62 * color.a))
	surface_label_centered_plain(text, box, points, color)


func surface_label_centered_plain(text: String, box: Rect2, points: int, color: Color) -> void:
	write(self, text, box, points, color)


func surface_label(text: String, at: Vector2, points: int, color: Color) -> void:
	note(self, text, at, points, color)


# A word starting at a point, as the playing cards on some tickets need.
static func note(canvas: Control, text: String, at: Vector2, points: int, color: Color) -> void:
	var font := canvas.get_theme_default_font()
	canvas.draw_string(font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(0, 0, 0, 0.62 * color.a))
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)


static func write(canvas: Control, text: String, box: Rect2, points: int, color: Color) -> void:
	var font := canvas.get_theme_default_font()
	while points > 5 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > box.size.x:
		points -= 1
	var baseline := box.get_center().y + (font.get_ascent(points) - font.get_descent(points)) * 0.5
	canvas.draw_string(font, Vector2(box.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, points, color)
