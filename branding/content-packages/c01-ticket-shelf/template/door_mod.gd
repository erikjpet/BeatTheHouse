extends "res://scripts/ui/run_loss_closeout.gd"
# Capture-only: the run-loss shutter drop, with the game logo plate in place of the loss docket.
# Background left transparent so the edit can drop the shutters over live footage.
const LOGO := preload("res://assets/art/ui/beat_the_house_logo.png")
const HOLD_AT := 2.4

var t_real := 0.0
func _process(delta: float) -> void:
	var before := t_real
	t_real += delta
	if sound == null:
		sound = Foley.new()
		add_child(sound)
	if t_real < 0.68:
		sound.stroke(Foley.HINGE, 0.65, sin(PI * t_real / 0.68), -16)
	if before < 0.68 and t_real >= 0.68:
		sound.lift()
		sound.tap(Foley.SLIP, -13)
		sound.tap(Foley.LID_STOP, -9)
	if before < 1.22 and t_real >= 1.22:
		sound.tap(Foley.LID_STOP, -14)
	elapsed = minf(t_real, HOLD_AT)
	queue_redraw()

func _draw() -> void:
	if run_id == 0:
		return
	var cover := smoothstep(0.06, 0.68, elapsed)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_rect(Rect2(Vector2.ZERO, size), Color(DARK, 0.43 * cover))
	var seam := size.y * 0.5
	_shutter(size, -seam * (1.0 - cover), seam, true)
	_shutter(size, seam + seam * (1.0 - cover), seam, false)
	if elapsed >= 0.48:
		_plate(smoothstep(0.48, 1.22, elapsed))

func _plate(feed: float) -> void:
	var sheet := Vector2(minf(548, field.x - 54), 258)
	var y := field.y * 0.49 - sheet.y * 0.5 - (1.0 - feed) * (field.y * 0.5 + sheet.y)
	var rect := Rect2(Vector2((field.x - sheet.x) * 0.5, y), sheet)
	_space(rect, Vector2(540, 258), lerpf(-0.065, -0.012, feed))
	_paper(Rect2(5, 6, 540, 258), Color("#0b1116"))
	_paper(Rect2(0, 0, 540, 258), DARK)
	draw_rect(Rect2(10, 10, 520, 238), RIM, false, 1.5)
	draw_rect(Rect2(15, 15, 510, 228), Color(RIM, 0.45), false, 1)
	for c in [Vector2(22, 22), Vector2(518, 22), Vector2(22, 236), Vector2(518, 236)]:
		draw_circle(c, 3.2, BRASS)
	_image(LOGO, Rect2(40, 34, 460, 168))
	_ink("beatthehouse.itch.io", Vector2(0, 228), 540, 17, CREAM, true)
