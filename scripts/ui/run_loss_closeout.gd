extends "res://scripts/ui/victory_cashout_art.gd"

signal reveal_report

const Foley := preload("res://scripts/ui/roadside_material_audio.gd")
const STAMP := preload("res://assets/art/victory/stamp.webp")
const STEEL := Color("#25343b")
const RIM := Color("#9c8b70")
const DARK := Color("#151d24")
const OXBLOOD := Color("#853949")
const SEAL_AT := 1.48
const REVEAL_AT := 2.90
const END_AT := 3.48

var run_id := 0
var released := false
var elapsed := 0.0
var last_frame: Texture2D
var mark: Texture2D
var outcome: Dictionary = {}
var skip_area := Rect2()
var skip_down := false
var sound: Foley


func _ready() -> void:
	hide()
	set_process(false)
	focus_mode = FOCUS_ALL
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	z_index = 30
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	accessibility_name = "Run lost. Show recap."
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	field = Vector2(820, 488) if size.x >= size.y else Vector2(540, 710)
	var unit := minf(size.x / field.x, size.y / field.y)
	board = Transform2D(0, Vector2.ONE * unit, 0, (size - field * unit) * 0.5)
	skip_area = Rect2(field.x - 145, field.y - 48, 129, 36)
	queue_redraw()


func arm(owner_id: int) -> void:
	reset()
	run_id = owner_id
	# The table can dispose of its cabinet and result surface during settlement.
	# Capture the frame the player saw before that handoff, once per live loss.
	if DisplayServer.get_name() != "headless":
		var viewport_texture := get_viewport().get_texture()
		if viewport_texture and viewport_texture.get_width() > 0:
			var frame := viewport_texture.get_image()
			if frame and not frame.is_empty():
				last_frame = ImageTexture.create_from_image(frame)


func covers_report(owner_id: int) -> bool:
	return run_id == owner_id and run_id != 0 and not released


func present(result: Dictionary) -> void:
	if visible or run_id == 0 or released:
		return
	outcome = result
	var path := str(outcome.get("icon_path", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		mark = load(path)
	if sound == null:
		sound = Foley.new()
		add_child(sound)
	accessibility_description = "%s. %s. %s. Press Enter to show the recap." % [outcome.get("title", ""), outcome.get("how", ""), outcome.get("where", "")]
	show()
	grab_focus()
	set_process(true)
	queue_redraw()


func reset() -> void:
	hide()
	set_process(false)
	last_frame = null
	mark = null
	outcome = {}
	run_id = 0
	elapsed = 0
	released = false
	skip_down = false
	if sound:
		sound.silence()


func _release() -> void:
	if run_id == 0 or released:
		return
	released = true
	last_frame = null
	reveal_report.emit()


func skip() -> void:
	if not visible:
		return
	_release()
	reset()


func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		skip()
		return
	var at := Vector2.ZERO
	var pressed := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		at = event.position
		pressed = event.pressed
	elif event is InputEventScreenTouch and event.index == 0:
		at = event.position
		pressed = event.pressed
	else:
		return
	var hit := skip_area.has_point((get_global_transform_with_canvas() * board).affine_inverse() * at)
	if pressed:
		skip_down = hit
	elif skip_down and hit and not event.canceled:
		skip()
	else:
		skip_down = false


func _process(delta: float) -> void:
	var before := elapsed
	elapsed += delta
	if elapsed < 0.68:
		sound.stroke(Foley.HINGE, 0.65, sin(PI * elapsed / 0.68), -16)
	if before < 0.68 and elapsed >= 0.68:
		sound.lift()
		sound.tap(Foley.SLIP, -13)
	if before < SEAL_AT and elapsed >= SEAL_AT:
		sound.tap(Foley.LID_STOP, -9)
	if elapsed >= REVEAL_AT:
		_release()
	if elapsed >= END_AT:
		reset()
	else:
		queue_redraw()


func _draw() -> void:
	if run_id == 0:
		return
	var close := smoothstep(0.06, 0.68, elapsed)
	var open := smoothstep(REVEAL_AT, END_AT, elapsed)
	var cover := close * (1.0 - open)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if not released:
		if last_frame:
			draw_texture_rect(last_frame, Rect2(Vector2.ZERO, size), false)
		else:
			draw_texture_rect(MAT, Rect2(Vector2.ZERO, size), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(DARK, 0.43 * cover))
	# The outer shutters extend past the virtual tabletop to cover letterboxed viewports.
	var seam := size.y * 0.5
	_shutter(size, -seam * (1.0 - cover), seam, true)
	_shutter(size, seam + seam * (1.0 - cover), seam, false)
	if elapsed >= 0.48:
		var feed := smoothstep(0.48, 1.22, elapsed)
		var withdraw := smoothstep(2.60, 3.10, elapsed)
		_docket(feed, withdraw)
	if not released:
		draw_set_transform_matrix(board)
		draw_rect(skip_area, DARK)
		draw_rect(skip_area.grow(-2), RIM, false, 1)
		_ink("Show recap  ›", skip_area.position + Vector2(0, 24), skip_area.size.x, 16, CREAM, true)


func _shutter(view: Vector2, y: float, height: float, upper: bool) -> void:
	draw_set_transform_matrix(Transform2D(0, Vector2(0, y)))
	draw_rect(Rect2(0, 0, view.x, height), STEEL)
	var slat := maxf(16, view.y / 17.0)
	for row in ceili(height / slat):
		var line := row * slat
		draw_rect(Rect2(0, line, view.x, 3), Color("#17242a"))
		draw_line(Vector2(0, line + 4), Vector2(view.x, line + 4), Color("#425459"), 1)
	var lip := height - 8 if upper else 0.0
	draw_rect(Rect2(0, lip, view.x, 8), DARK)
	draw_line(Vector2(0, lip + 4), Vector2(view.x, lip + 4), RIM, 2)
	for edge: float in [0.03, 0.97]:
		var x := view.x * edge
		draw_rect(Rect2(x - 4, 0, 8, height), Color("#39464a"))
		for i in 3:
			draw_circle(Vector2(x, (i + 0.5) * height / 3), 2.4, BRASS)


func _docket(feed: float, withdraw: float) -> void:
	var sheet := Vector2(minf(548, field.x - 54), 258)
	var y := field.y * 0.49 - sheet.y * 0.5 - (1.0 - feed) * (field.y * 0.5 + sheet.y) + withdraw * (field.y * 0.65 + sheet.y)
	var rect := Rect2(Vector2((field.x - sheet.x) * 0.5, y), sheet)
	_space(rect, Vector2(540, 258), lerpf(-0.065, -0.012, feed) + 0.04 * withdraw)
	_paper(Rect2(5, 6, 540, 258), Color("#ac9985"))
	_paper(Rect2(0, 0, 540, 258), PAPER)
	draw_rect(Rect2(10, 10, 520, 238), RIM, false, 1)
	draw_rect(Rect2(14, 14, 512, 37), OXBLOOD)
	_ink("BEAT THE HOUSE", Vector2(25, 39), 209, 19, CREAM, false, true)
	draw_string(ThemeDB.fallback_font, Vector2(284, 38), "CASHIER’S   /   LOSS RECORD", HORIZONTAL_ALIGNMENT_RIGHT, 230, 14, CREAM)
	var seal := Vector2(98, 133)
	draw_circle(seal, 60, Color("#ded0ab"))
	_rosette(seal, 62, Color("#9c7666"))
	_image(mark, Rect2(seal - Vector2(43, 43), Vector2(86, 86)))
	_wrapped(str(outcome.get("title", "Run lost")), Rect2(181, 67, 330, 73), 33, INK, 2, false, true)
	_wrapped(str(outcome.get("how", "")), Rect2(182, 140, 325, 57), 17, INK, 3)
	_rule(205, 16, 524, Color("#977d61"), 7)
	_wrapped(str(outcome.get("where", "")), Rect2(26, 215, 330, 29), 16, GREEN, 1)
	var impression := Rect2(369, 208, 136, 36)
	if elapsed >= SEAL_AT:
		draw_rect(impression, OXBLOOD, false, 3)
		draw_rect(impression.grow(-4), OXBLOOD, false, 1)
		_ink("LOSS", impression.position + Vector2(0, 27), impression.size.x, 26, OXBLOOD, true, true)
	if elapsed >= 1.18 and elapsed < 1.80:
		var lift := 1.0 - smoothstep(1.18, SEAL_AT, elapsed) + smoothstep(SEAL_AT, 1.80, elapsed)
		_image(STAMP, Rect2(377 + 24 * lift, 139 - 108 * lift, 100, 95), Color(1, 1, 1, 1.0 - lift))
