extends RefCounted
## The same bar regular appears at the rail in the room and at the close-up table.

const People := preload("res://scripts/games/table_game_visuals.gd")
const STYLES := {
	"Dot": {"skin": Color("#dfb28d"), "hair": Color("#551b42"), "jacket": Color("#26315a"), "accent": Color("#ff6eb4"), "tempo": 1.8, "phase": 1.0, "idle_primary": "adjust_cuff", "idle_secondary": "shoulder_roll"},
	"Mae": {"skin": Color("#c59572"), "hair": Color("#332730"), "jacket": Color("#554353"), "accent": Color("#c18498"), "silhouette": "glasses"},
	"Red": {"skin": Color("#dfad85"), "hair": Color("#894d37"), "jacket": Color("#454b45"), "accent": Color("#c27054"), "silhouette": "cap"},
}
const ROOM_FOOT := Vector2(1226, 390)
const PARKED := Vector2(388, 81)


static func rail_path() -> Curve2D:
	var path := Curve2D.new()
	for point: Vector2 in [Vector2(94, 80), Vector2(546, 80), Vector2(601, 204), Vector2(39, 204), Vector2(94, 80)]:
		path.add_point(point)
	return path


static func draw_person(canvas: CanvasItem, regular: String, foot: Vector2, unit: float, clock: float, shooting := false, axis := Vector2.RIGHT) -> void:
	if not STYLES.has(regular):
		return
	var style: Dictionary = STYLES[regular].duplicate()
	style.show_shadow = false
	style.cue_stance = shooting
	style.sway_amount = 0.0 if shooting else 0.65
	style.head_x = axis.x * 10.0 if shooting else 0.0
	style.head_y = 7.0 if shooting else 0.0
	People._draw_table_character(canvas, style, foot, unit, clock)


static func cue(canvas: CanvasItem, tip: Vector2, butt: Vector2) -> void:
	var axis := butt.direction_to(tip)
	var grip := butt.lerp(tip, 0.42)
	canvas.draw_line(butt + Vector2(1,2), tip + Vector2(1,2), Color("15232b8a"), 4)
	canvas.draw_line(butt, grip, Color("754b49"), 4.8)
	canvas.draw_line(butt, butt.lerp(grip, 0.53), Color("a47462"), 2.5)
	canvas.draw_line(grip, tip, Color("dbb781"), 2.6)
	canvas.draw_line(grip, tip-axis*3, Color("f4d6a0"), 1)
	canvas.draw_line(tip-axis*2, tip, Color("72aaa5"), 2.8)


static func draw_stroke(canvas: CanvasItem, regular: String, foot: Vector2, ball: Vector2, axis: Vector2, length: float, drawback: float) -> void:
	var style: Dictionary = STYLES[regular]
	var span := length
	if axis.y < -0.001:
		span = minf(span, (211.0 - ball.y) / -axis.y)
	elif axis.y > 0.001:
		span = minf(span, (ball.y - 68.0) / axis.y)
	var gap := minf(drawback, span * 0.26)
	var tip := ball - axis * gap
	var shoulder := foot + Vector2(0, -26)
	var side := Vector2(signf(axis.x) if absf(axis.x) > 0.2 else 1.0, 0)
	# Plant the bridge on the shaft beside the shoulder. The back hand slides
	# with the cue while the bridge stays put through the stroke.
	var reach := clampf((ball - shoulder).dot(axis), minf(42.0, span * 0.52), span * 0.82)
	var bridge := ball - axis * maxf(gap + 1.0, reach - 12.0)
	var grip := ball - axis * minf(span - 1.0, reach + 9.0 + (gap - 8.0) * 0.60)
	var elbow := shoulder - side * 12.0 + Vector2(0, 6)
	var front_cuff := (shoulder + side*8.0).lerp(bridge, 0.66)
	var rear_cuff := elbow.lerp(grip, 0.68)
	canvas.draw_line(shoulder + side*8.0, front_cuff, style.jacket, 5)
	canvas.draw_line(front_cuff, bridge, style.skin, 3.1)
	canvas.draw_line(shoulder - side*5.0, elbow, style.jacket, 5.5)
	canvas.draw_line(elbow, rear_cuff, style.jacket, 5)
	canvas.draw_line(rear_cuff, grip, style.skin, 3.1)
	cue(canvas, tip, ball - axis * minf(span, length + gap))
	canvas.draw_rect(Rect2(bridge - Vector2(2,1), Vector2(5,3)), style.skin)
	canvas.draw_rect(Rect2(grip - Vector2(2,2), Vector2(5,4)), style.skin)
