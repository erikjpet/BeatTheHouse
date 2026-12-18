extends RefCounted

const ACTION := Rect2(487, 243, 98, 40)
const BALL := Vector2(230, 263)
const RADIUS := 22.0
const TIP_AREA := Rect2(195, 235, 70, 56)
const LIFT_AREA := Rect2(302, 238, 159, 50)
const LIFT_START := 315.0
const LIFT_END := 448.0
const IVORY := Color("#f3e5bd")
const GOLD := Color("#ecc587")
const MUTED := Color("#b6c9b8")
const INK := Color("#28352f")
const TEAL := Color("#79c5b2")

var locked := false
var aim := Vector2.RIGHT
var power := 0.0
var contact := Vector2.ZERO
var elevation := 0.0


func reset() -> void:
	locked = false
	aim = Vector2.RIGHT
	power = 0.0
	contact = Vector2.ZERO
	elevation = 0.0


func aim_at(offset: Vector2) -> void:
	if offset.length_squared() >= 2.25:
		aim = offset.normalized()


func set_contact(at: Vector2) -> void:
	contact = ((at - BALL) / (RADIUS - 3.0)).limit_length(1.0)
	if contact.length() < 0.09:
		contact = Vector2.ZERO


func set_elevation(at: Vector2) -> void:
	elevation = clampf(inverse_lerp(LIFT_START, LIFT_END, at.x), 0.0, 1.0)


func contact_text() -> String:
	var vertical := "Follow" if contact.y < -0.18 else ("Draw" if contact.y > 0.18 else "")
	var side := "Left" if contact.x < -0.18 else ("Right" if contact.x > 0.18 else "")
	if vertical.is_empty():
		return "Center ball" if side.is_empty() else side + " spin"
	return vertical if side.is_empty() else vertical + "  ·  " + side


static func _text(canvas: CanvasItem, at: Vector2, words: String, size: int, color: Color, width := -1.0, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(ThemeDB.fallback_font, at, words, alignment, width, size, color)


func paint(canvas: CanvasItem, available: bool, hover: Vector2, headline: String, detail: String,
		drawing_back: bool, free_placement: bool) -> void:
	if drawing_back:
		_text(canvas, Vector2(119,222), "Power  %d%%" % roundi(power * 100), 12, IVORY)
		var track := Rect2(202, 214, 100, 6)
		canvas.draw_rect(track, INK)
		canvas.draw_rect(Rect2(track.position, Vector2(track.size.x * power, track.size.y)), TEAL)
		_text(canvas, Vector2(316,222), "Release to shoot", 11, IVORY)
	elif available:
		var hint := "Aim locked · Pull back and release" if locked else "Drag ahead to aim · Pull back to shoot"
		if free_placement:
			hint = "Drag cue ball to move · Pull cue to shoot" if locked else "Move cue ball · Aim ahead · Pull cue to shoot"
		_text(canvas, Vector2(119,222), hint, 12, IVORY)
	else:
		var status := headline if detail.is_empty() else headline + "  ·  " + detail
		_text(canvas, Vector2(119,222), status, 11, GOLD, 327)
	_text(canvas, Vector2(56,256), "Spin", 15, IVORY)
	_text(canvas, Vector2(56,278), contact_text(), 11, MUTED)
	_draw_contact(canvas)
	var face := GOLD if ACTION.has_point(hover) else (TEAL if locked else Color("#d5b587"))
	if not available:
		face = Color("#827e70")
	canvas.draw_rect(ACTION, Color("#151f22"))
	canvas.draw_rect(ACTION.grow(-1), face)
	canvas.draw_line(ACTION.position + Vector2(3,3), Vector2(ACTION.end.x-3,ACTION.position.y+3), IVORY)
	_text(canvas, ACTION.position + Vector2(0,25), "Unlock aim" if locked else "Lock aim", 14, INK, ACTION.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_contact(canvas: CanvasItem) -> void:
	canvas.draw_circle(BALL + Vector2(0,2), RADIUS+1, Color("#142423"))
	canvas.draw_circle(BALL, RADIUS, Color("#c3b590"))
	canvas.draw_circle(BALL + Vector2(-1,-1), RADIUS-1.5, IVORY)
	canvas.draw_line(BALL-Vector2(RADIUS-3,0), BALL+Vector2(RADIUS-3,0), Color("#b4ac8e"))
	canvas.draw_line(BALL-Vector2(0,RADIUS-3), BALL+Vector2(0,RADIUS-3), Color("#b4ac8e"))
	_text(canvas, Vector2(260,246), "Follow", 9, MUTED)
	_text(canvas, Vector2(260,286), "Draw", 9, MUTED)
	var spot := BALL + contact*(RADIUS-3)
	canvas.draw_circle(spot, 4.5, Color("#3f3836"))
	canvas.draw_circle(spot, 2.9, Color("#c36550"))
	_text(canvas, Vector2(LIFT_START,253), "Cue angle", 11, IVORY)
	_text(canvas, Vector2(LIFT_END-36,253), "%d°" % roundi(elevation*32), 11, GOLD, 36, HORIZONTAL_ALIGNMENT_RIGHT)
	canvas.draw_rect(Rect2(LIFT_START,263,LIFT_END-LIFT_START,4), Color("#142826"))
	for i in range(5):
		var x := lerpf(LIFT_START, LIFT_END, i / 4.0)
		canvas.draw_line(Vector2(x,261), Vector2(x,269), Color("#819582"))
	canvas.draw_rect(Rect2(lerpf(LIFT_START,LIFT_END,elevation)-3,258,6,14), GOLD)
	_text(canvas, Vector2(LIFT_START,284), "Level", 10, MUTED)
	_text(canvas, Vector2(LIFT_END-52,284), "Raised", 10, MUTED, 52, HORIZONTAL_ALIGNMENT_RIGHT)
