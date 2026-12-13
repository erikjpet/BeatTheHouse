extends RefCounted
## Coordinates use the same angled-table design space as the balls and cue.

enum Phase { AIM, POWER, SPIN }

const TABS := [Rect2(112, 204, 91, 27), Rect2(206, 204, 108, 27), Rect2(317, 204, 111, 27)]
const ACTION := Rect2(487, 243, 98, 40)
const METER := Rect2(204, 238, 252, 50)
const POWER_START := 215.0
const POWER_END := 445.0
const BALL := Vector2(237, 263)
const RADIUS := 25.0
const TIP_AREA := Rect2(201, 233, 72, 60)
const LIFT_AREA := Rect2(302, 238, 159, 50)
const LIFT_START := 315.0
const LIFT_END := 448.0
const IVORY := Color("#f3e5bd")
const GOLD := Color("#ecc587")
const MUTED := Color("#b6c9b8")
const INK := Color("#28352f")
const TEAL := Color("#79c5b2")

var phase := Phase.AIM
var aim := Vector2.RIGHT
var power := 0.8
var contact := Vector2.ZERO
var elevation := 0.0


func reset(fresh_rack: bool) -> void:
	phase = Phase.AIM
	aim = Vector2.RIGHT
	power = 0.8 if fresh_rack else 0.5
	contact = Vector2.ZERO
	elevation = 0.0


func aim_at(offset: Vector2) -> bool:
	if offset.length_squared() < 2.25:
		return false
	aim = offset.normalized()
	return true


func set_power(at: Vector2) -> void:
	power = clampf(inverse_lerp(POWER_START, POWER_END, at.x), 0.0, 1.0)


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


func paint(canvas: CanvasItem, available: bool, hover: Vector2, headline: String, detail: String, charging: bool) -> void:
	var labels := ["1   Aim", "2   Power", "3   Spin"]
	if available and phase == Phase.SPIN:
		labels[1] += "   %d%%" % roundi(power * 100)
	for i in TABS.size():
		var tab: Rect2 = TABS[i]
		var current := available and phase == i
		var editable := available and i < phase
		canvas.draw_rect(tab.grow(-1), Color("#dab783") if current else Color("#3e323b"))
		if editable:
			canvas.draw_rect(tab.grow(-1), TEAL if tab.has_point(hover) else Color("#8a7466"), false)
		_text(canvas, tab.position + Vector2(0,18), labels[i], 11, INK if current else (IVORY if editable else Color("#af9d92")), tab.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if not available:
		_text(canvas, Vector2(56,257), headline, 16, IVORY)
		_text(canvas, Vector2(56,280), detail, 11, MUTED)
		return
	match phase:
		Phase.AIM:
			_text(canvas, Vector2(56,257), "Line up your shot", 16, IVORY)
			_text(canvas, Vector2(56,280), "Tap or drag on the felt, then select Lock aim.", 11, MUTED)
		Phase.POWER:
			_text(canvas, Vector2(56,253), "Charging" if charging else "Shot power", 16, IVORY)
			var hint := "Tap or drag the meter." if power > 0.0 else "Choose power above zero."
			_text(canvas, Vector2(56,270), "Release to set power." if charging else hint, 11, MUTED)
			_text(canvas, Vector2(56,285), "Then select Lock power." if charging else "Or hold the felt to charge.", 10, MUTED)
			_draw_meter(canvas)
		Phase.SPIN:
			_text(canvas, Vector2(56,252), "Hit location", 15, IVORY)
			_text(canvas, Vector2(56,269), "Tap or drag on the ball.", 11, MUTED)
			_text(canvas, Vector2(56,285), contact_text(), 11, GOLD)
			_draw_contact(canvas)
	var caption: String = ["Lock aim", "Lock power", "Shoot"][phase]
	var enabled := phase != Phase.POWER or power > 0.0
	var face := Color("#b69a72") if enabled else Color("#786f62")
	if enabled and (phase == Phase.SPIN or ACTION.has_point(hover)):
		face = GOLD
	canvas.draw_rect(ACTION, Color("#151f22"))
	canvas.draw_rect(ACTION.grow(-1), face)
	canvas.draw_line(ACTION.position + Vector2(3,3), Vector2(ACTION.end.x-3,ACTION.position.y+3), IVORY)
	_text(canvas, ACTION.position + Vector2(0,25), caption, 14, INK, ACTION.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_meter(canvas: CanvasItem) -> void:
	_text(canvas, Vector2(POWER_START,252), "Power", 10, IVORY)
	_text(canvas, Vector2(POWER_END-45,252), "%d%%" % roundi(power*100), 12, GOLD, 45, HORIZONTAL_ALIGNMENT_RIGHT)
	var track := Rect2(POWER_START,258,POWER_END-POWER_START,11)
	canvas.draw_rect(track, Color("#172827"))
	canvas.draw_rect(Rect2(track.position, Vector2(track.size.x*power,track.size.y)), TEAL)
	for i in range(1, 10):
		var x := lerpf(POWER_START, POWER_END, i / 10.0)
		canvas.draw_line(Vector2(x,259), Vector2(x,268), Color("#38584c"))
	var x := lerpf(POWER_START, POWER_END, power)
	canvas.draw_rect(Rect2(x-2,255,4,17), GOLD)
	_text(canvas, Vector2(POWER_START,284), "Soft", 10, MUTED)
	_text(canvas, Vector2(POWER_END-46,284), "Full", 10, MUTED, 46, HORIZONTAL_ALIGNMENT_RIGHT)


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
