extends SubViewport
## A shared sheet of the sixteen balls from the room and close-up camera angles.
## The room can draw its tiles between furniture planes without a second simulation.

const Pool := preload("res://scripts/ui/bar_pool.gd")
const Surface := preload("res://scripts/ui/bar_pool_ball_surface.gdshader")
const Numerals := preload("res://assets/art/environments/pool_ball_numbers.png")
const TILE := 48
const COLUMNS := 8

var order: Array[int] = []
var _surface := ShaderMaterial.new()
var _poses := PackedVector4Array()


func _ready() -> void:
	size = Vector2i(COLUMNS * TILE, 4 * TILE)
	disable_3d = true
	gui_disable_input = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var colors := PackedColorArray()
	_poses.resize(Pool.BALL_COUNT)
	for ball in range(Pool.BALL_COUNT):
		colors.append(Pool.ball_color(ball))
		order.append(ball)
	_surface.shader = Surface
	_surface.set_shader_parameter(&"ball_colors", colors)
	_surface.set_shader_parameter(&"numerals", Numerals)
	var sheet := ColorRect.new()
	sheet.size = Vector2(size)
	sheet.material = _surface
	add_child(sheet)


func sync(table: Pool) -> void:
	for ball in range(Pool.BALL_COUNT):
		var q := table.orientations[ball]
		_poses[ball] = Vector4(q.x, q.y, q.z, q.w)
	_surface.set_shader_parameter(&"poses", _poses)
	order.sort_custom(func(a: int, b: int) -> bool:
		return a < b if table.balls[a].y == table.balls[b].y else table.balls[a].y < table.balls[b].y)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func draw_ball(on: CanvasItem, ball: int, at: Vector2, radius: float, close_up := false) -> void:
	var row := floori(float(ball) / COLUMNS) + (2 if close_up else 0)
	var tile := Rect2(Vector2(ball % COLUMNS, row) * TILE, Vector2.ONE * TILE)
	on.draw_circle(at + Vector2(0.16, 0.23) * radius, radius, Color(0.02, 0.09, 0.08, 0.56))
	on.draw_texture_rect_region(get_texture(), Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), tile)
