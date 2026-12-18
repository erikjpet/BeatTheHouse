extends SubViewport

const WheelShader := preload("res://scripts/games/roulette/wheel.gdshader")
const Dynamics := preload("res://scripts/games/roulette/wheel_dynamics.gd")
const RESOLUTION := Vector2i(740, 680)
const WINDOW := Rect2(0, 0, 454, 430)
# Visual radii in board units. The physical race and pocket geometry are unchanged.
const TABLE_RADIUS := 124.0
const SPIN_RADIUS := 162.0
const TABLE_ELEVATION := 0.80
const SPIN_ELEVATION := 0.73
const DIGITS := [
	[14, 17, 19, 21, 25, 17, 14], [4, 12, 4, 4, 4, 4, 14], [14, 17, 1, 6, 8, 16, 31],
	[30, 1, 1, 14, 1, 1, 30], [2, 6, 10, 18, 31, 2, 2], [31, 16, 30, 1, 1, 17, 14],
	[6, 8, 16, 30, 17, 17, 14], [31, 1, 2, 4, 8, 8, 8], [14, 17, 17, 14, 17, 17, 14],
	[14, 17, 17, 15, 1, 2, 12],
]
var paint := ShaderMaterial.new()
var layout_key := ""


static func _elevation(zoom: float, progress: float) -> float:
	# Level out for the drop before beginning the pullback.
	var tilt := zoom * (1.0 - smoothstep(Dynamics.DROP_FRACTION, 0.79, progress))
	return lerpf(TABLE_ELEVATION, SPIN_ELEVATION, tilt)


# Canvas-only replay and headless surface tools can draw the same order and
# pocket locations without a render target.
static func draw_profile(s, center: Vector2, motion: Dictionary, sequence: Array, red: Array, zoom: float) -> void:
	var pitch := TAU / sequence.size()
	var projection := Vector2(1.0, _elevation(zoom, float(motion.progress))) * lerpf(TABLE_RADIUS, SPIN_RADIUS, zoom) / 115.0
	for i in range(sequence.size()):
		var a := float(motion.wheel_angle) + pitch * i
		var left := Vector2.from_angle(a) * projection
		var right := Vector2.from_angle(a + pitch) * projection
		var ink := Color("#bc2940") if red.has(sequence[i]) else Color("#087954") if sequence[i] in ["0", "00"] else Color("#111321")
		s.draw_polygon([center + left * 64, center + left * 115, center + right * 115, center + right * 64], [ink])
		s.draw_line(center + left * 64, center + left * 115, Color("#bf9456"), 1)
		var label := center + Vector2.from_angle(a + pitch * 0.5) * projection * 102.0
		s.surface_label_centered_plain(str(sequence[i]), Rect2(label - Vector2(7, 5), Vector2(14, 10)), 7, Color("#fff1cd"))
	var pos := center + Vector2.from_angle(float(motion.ball_angle)) * projection * float(motion.ball_radius) * (115.0 / 0.36)
	s.draw_circle(pos, 3.1, Color.WHITE)


func _init() -> void:
	name = "RouletteWheel"
	size = RESOLUTION
	disable_3d = true
	transparent_bg = true
	gui_disable_input = true
	# One render per scheduled surface draw, including autonomous idle frames.
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var plate := ColorRect.new()
	plate.size = Vector2(size)
	paint.shader = WheelShader
	plate.material = paint
	add_child(plate)
	paint.set_shader_parameter("walls", Vector2(Dynamics.INNER, Dynamics.LIP))
	paint.set_shader_parameter("slopes", Vector2(Dynamics.APRON_SLOPE, Dynamics.BANK_SLOPE))
	paint.set_shader_parameter("fret", Vector2(Dynamics.FRET_HEIGHT, Dynamics.FRET_HALF_WIDTH))


# Upload one small, seam-padded stencil. The shader reads both the digits and
# colour from the live wheel order, including single zero and double zero.
func _enamel(sequence: Array, red: Array) -> void:
	var image := Image.create(sequence.size() * 14, 9, false, Image.FORMAT_RGBA8)
	for i in range(sequence.size()):
		var number := str(sequence[i])
		var code := 1.0 if red.has(number) else 0.5 if number in ["0", "00"] else 0.0
		image.fill_rect(Rect2i(i * 14, 0, 14, 9), Color(0.0, code, 0.0))
		for d in range(number.length()):
			var glyph: Array = DIGITS[int(number[d])]
			var x := i * 14 + (4 if number.length() == 1 else 1 + d * 6)
			for y in range(7):
				for column in range(5):
					if int(glyph[y]) & (16 >> column):
						image.set_pixel(x + column, y + 1, Color(1.0, code, 0.0))
	paint.set_shader_parameter("numbers", ImageTexture.create_from_image(image))
	paint.set_shader_parameter("pockets", float(sequence.size()))


func present(surface: CanvasItem, state: Dictionary, motion: Dictionary, center: Vector2, zoom: float) -> void:
	var sequence: Array = state.wheel_sequence
	var profile: Dictionary = state.physics_profile
	var key := str(hash(sequence)) + "/" + str(hash(state.red_numbers))
	if layout_key != key:
		_enamel(sequence, state.red_numbers)
		layout_key = key
	var dims := Dynamics.geometry(profile)
	var race := dims.y / dims.x
	var a := float(motion.ball_angle)
	var r := float(motion.ball_radius) / dims.x
	var ball := Vector4(cos(a) * r, float(motion.height_m) / dims.x, sin(a) * r, dims.z / dims.x)
	var previous := Vector3(ball.x, ball.y, ball.z)
	var shutter: Dictionary = motion.get("shutter", {})
	if float(shutter.get("radius_m", 0.0)) > 0.0:
		var angle := float(shutter.ball_angle)
		previous = Vector3(cos(angle), 0.0, sin(angle)) * float(shutter.radius_m) / dims.x
		previous.y = float(shutter.height_m) / dims.x
	paint.set_shader_parameter("previous_ball", previous)
	paint.set_shader_parameter("ball", ball)
	paint.set_shader_parameter("angle", float(motion.wheel_angle))
	paint.set_shader_parameter("race", race)
	paint.set_shader_parameter("depth", dims.w / dims.x)
	paint.set_shader_parameter("diamond_count", float(profile.diamond_count))
	paint.set_shader_parameter("diamond_phase", float(profile.diamond_phase))
	paint.set_shader_parameter("mark", float(motion.mark))
	paint.set_shader_parameter("elevation", _elevation(zoom, float(motion.progress)))
	# Keep the render target fixed to the felt. Panning a nearest-filtered
	# texture rectangle used to re-snap the whole bowl as its bounds moved.
	var radius := lerpf(TABLE_RADIUS, SPIN_RADIUS, zoom)
	paint.set_shader_parameter("camera", Vector4(WINDOW.size.x, WINDOW.size.y, center.x, center.y) / radius)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	surface.draw_texture_rect(get_texture(), WINDOW, false)
