extends RefCounted
## Portable furniture for the Punchline sequences. Every prop follows its live
## owner through moves, layout edits and aftermaths. People use the actor path.

const INK := Color("211928")
const UMBER := Color("492b39")
const WOOD := Color("835148")
const EDGE := Color("b67a59")
const BRASS := Color("c99858")
const LIGHT := Color("f2d49c")
const PAPER := Color("d9bc97")
const WINE := Color("722d47")
const ROSE := Color("c45b65")
const FELT := Color("265358")
const JADE := Color("84cbb6")
const STEEL := Color("727580")
const SILVER := Color("b8b1a1")
const SHADE := Color("0d0b1d8a")

const BARRIERS := [
	"headliner_night_credential_rope", "bringer_show_crowd_ropes",
	"debt_court_paused_table_rope", "high_stakes_night_observer_rail",
	"greased_week_service_barrier", "new_muscle_guard_posts",
	"bringer_show_aftermath_crowd_interrupted_prop", "debt_court_aftermath_poker_boundary_interrupted_prop",
	"high_stakes_night_aftermath_public_lane_restored_prop", "new_muscle_aftermath_checkpoint_entrenched_prop",
	"new_muscle_aftermath_posts_reassigned_prop",
]
const CLEAR_EXITS := [
	"open_mic_night_safe_exit", "headliner_night_safe_exit", "bringer_show_safe_exit",
	"high_stakes_night_safe_exit", "greased_week_safe_exit", "debt_court_safe_exit",
	"new_muscle_safe_exit", "raid_jitters_safe_exit",
]

static var _rim := PackedVector2Array()

var _canvas: PaintLayers
var _origin: Vector2
var _scale: float
var _tick: int
var _lit: Color
var _changed: bool


static func draw(canvas: PaintLayers, id: String, rect: Rect2, seconds: float, focused: bool, data: Dictionary, in_club: bool) -> bool:
	if not rect.has_area() or data.get("type") in ["character", "scenario_actor"]:
		return false
	if id == "service:house_drink":
		if not in_club:
			return false
	elif not id.begins_with("scenario::punchline_") and id not in ["service:punchline_private_table", "service:punchline_cover_charge"]:
		return false
	var painter := new()
	painter._canvas = canvas
	# Keep the floor contact and aspect ratio when a compact slot is enlarged.
	painter._scale = minf(rect.size.x / 80.0, rect.size.y / 56.0)
	painter._origin = Vector2(rect.get_center().x - 40.0 * painter._scale, rect.end.y - 56.0 * painter._scale)
	painter._tick = int(seconds * 5.0)
	painter._lit = Color("fff2c6") if focused else LIGHT
	var appearance := str(data.get("semantic_appearance", data.get("appearance", "")))
	painter._changed = appearance.ends_with("_changed") or str(data.get("state", "")).ends_with("_resolved")
	return painter._paint(id.trim_prefix("scenario::punchline_"))


func _paint(key: String) -> bool:
	match key:
		"service:punchline_private_table":
			_reservation()
		"service:punchline_cover_charge":
			_box_office()
		"service:house_drink":
			_highball()
		"open_mic_night_signup_lectern":
			_lectern()
		"open_mic_night_stage_steps", "open_mic_night_aftermath_show_interrupted_prop":
			_steps(key.ends_with("_prop"))
		"open_mic_night_chair_bank", "bringer_show_seat_blocks", "debt_court_hearing_chairs":
			_chairs(key)
		"open_mic_night_aftermath_bill_reordered_prop", "open_mic_night_aftermath_late_show_running_prop", "bringer_show_aftermath_hostile_pitch_prop":
			_cue_cards(key)
		"headliner_night_service_door":
			_service_door()
		"headliner_night_runner_case", "headliner_night_aftermath_arrival_interrupted_prop", "headliner_night_aftermath_runner_diverted_prop":
			_flight_case()
		"bringer_show_unlit_stage":
			_footlights()
		"bringer_show_aftermath_show_seated_prop":
			_chairs(key)
			_coil(41, 45)
		"debt_court_evidence_stand", "debt_court_aftermath_ruling_contested_prop":
			_evidence(key.ends_with("_prop"))
		"raid_jitters_hide_cart", "raid_jitters_aftermath_night_aborted_prop":
			_cart()
		"raid_jitters_clear_bins", "raid_jitters_aftermath_raid_interrupted_prop":
			_bins()
		"raid_jitters_room_screen":
			_screen()
		"raid_jitters_aftermath_altered_floor_reopened_prop":
			_coil(29, 37)
			_coil(51, 43)
			_seal(42, 34)
		"high_stakes_night_protected_table", "high_stakes_night_aftermath_floor_remains_protected_prop":
			_reserved_table()
		"high_stakes_night_chair_stack", "high_stakes_night_aftermath_session_interrupted_prop", "debt_court_aftermath_room_returns_ordered_prop":
			_stacked()
		"greased_week_inspection_seals", "greased_week_aftermath_chain_exposed_prop":
			_posted(key.ends_with("_prop"))
		"greased_week_payoff_ledger", "greased_week_aftermath_payoff_maintained_prop", "greased_week_aftermath_inspection_interrupted_prop":
			_ledger()
		"new_muscle_inspection_tray", "new_muscle_aftermath_checkpoint_interrupted_prop":
			_tray()
		"new_muscle_bypass_lane", "headliner_night_aftermath_headliner_reached_prop":
			_lane()
		_:
			if key in BARRIERS:
				_barrier(key)
			elif key in CLEAR_EXITS:
				_way_out()
			else:
				return false
	return true


# Edges snap after scaling. The parent canvas owns the board-to-display transform.
func _at(x: float, y: float) -> Vector2:
	return (_origin + Vector2(x, y) * _scale).round()


func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	var start := _at(x, y)
	var size := (_at(x + w, y + h) - start).max(Vector2.ONE)
	_canvas.draw_rect(Rect2(start, size), color)


func _line(x: float, y: float, x2: float, y2: float, ink: Color, width := 1.0) -> void:
	_canvas.draw_line(_at(x, y), _at(x2, y2), ink, maxf(1.0, roundf(width * _scale)))


func _oval(x: float, y: float, rx: float, ry: float, ink: Color) -> void:
	if _rim.is_empty():
		for i in 16:
			_rim.append(Vector2.from_angle(i * TAU / 16.0))
	# Apply the radii before the slot scale to keep the same rounding.
	var oval := Transform2D(Vector2(rx, 0), Vector2(0, ry), Vector2.ZERO) * _rim
	var place := Transform2D(Vector2(_scale, 0), Vector2(0, _scale), _at(x, y))
	_canvas.draw_colored_polygon(place * oval, ink)


func _top(x: float, y: float, width: float, depth: float, bevel: float, ink: Color) -> void:
	_canvas.draw_colored_polygon(PackedVector2Array([
		_at(x + bevel,y), _at(x + width - bevel,y),
		_at(x + width,y + depth), _at(x,y + depth)
	]), ink)


func _type(x: float, baseline: float, width: float, words: String, ink: Color) -> void:
	_canvas.draw_string(ThemeDB.fallback_font, _at(x, baseline), words,
		HORIZONTAL_ALIGNMENT_CENTER, width * _scale, maxi(6, roundi(8.0 * _scale)), ink)


func _seal(x: float, y: float) -> void:
	_box(x - 3, y, 2, 8, WINE)
	_box(x + 1, y, 2, 7, WINE)
	_oval(x, y, 5, 5, WINE)
	_oval(x, y - 1, 4, 4, ROSE)
	_box(x - 1, y - 3, 2, 4, _lit)
	_box(x - 2, y - 2, 4, 2, _lit)


func _reservation() -> void:
	# Tent card with a brass call bell on the cart's raised tray.
	_box(7, 44, 63, 13, UMBER)
	_box(6, 44, 65, 3, EDGE)
	_box(12, 48, 53, 2, WOOD)
	_oval(39, 45, 35, 4, SHADE)
	_top(6, 17, 46, 26, 5, UMBER)
	_top(8, 18, 42, 23, 5, BRASS)
	_top(11, 20, 36, 19, 4, WINE)
	_type(10, 33, 38, "PRIVATE", _lit)
	_box(47, 41, 28, 4, INK)
	_box(49, 39, 24, 3, EDGE)
	_box(58, 25, 5, 8, BRASS)
	_box(56, 25, 9, 2, _lit)
	_oval(61, 37, 10, 7, BRASS)
	_box(51, 37, 20, 4, BRASS)
	_box(54 + mini(6, _tick % 30), 32, 3, 4, _lit)
	_box(49, 39, 24, 1, LIGHT)


func _box_office() -> void:
	# Torn stubs, brass hand stamp and its open ink pad.
	_oval(40, 46, 35, 4, SHADE)
	for i in 3:
		var x := 7 + i * 3
		var y := 32 - i * 6
		_box(x, y + 2, 35, 14, UMBER)
		_box(x, y, 35, 14, PAPER)
		_box(x + 2, y + 2, 25, 10, WINE)
		_type(x + 2, y + 10, 25, "ADMIT", _lit)
		for j in 3:
			_box(x + 29, y + 2 + j * 4, 1, 2, WOOD)
	_box(43, 32, 29, 14, INK)
	_box(45, 34, 25, 8, ROSE)
	_box(47, 35, 21, 6, WINE)
	_box(49, 22, 5, 11, BRASS)
	_box(42, 30, 19, 5, EDGE)
	_box(43, 34, 17, 2, INK)
	_oval(51, 17, 8, 8, WOOD)
	_oval(50, 15, 7, 6, ROSE)
	_box(47, 12, 4, 2, _lit)


func _highball() -> void:
	_oval(39, 46, 28, 4, SHADE)
	_top(17, 18, 21, 26, -2, STEEL)
	_box(15, 16, 25, 3, SILVER)
	_top(17, 8, 21, 8, 6, SILVER)
	_box(22, 5, 11, 5, STEEL)
	_line(20, 20, 22, 42, SILVER, 3)
	_oval(49, 44, 16, 4, WOOD)
	_box(37, 20, 23, 24, SILVER)
	_box(39, 22, 19, 20, BRASS)
	_box(39, 29, 19, 13, EDGE)
	for i in 3:
		_box(43 + i * 5, 40 - (_tick + i * 7) % 17, 1, 2, _lit)
	_line(51, 35, 60, 8, WINE, 2)
	_box(40, 24, 6, 5, PAPER)
	_oval(38, 20, 6, 6, Color("8c9a57"))
	_line(37, 20, 42, 17, _lit)


func _lectern() -> void:
	_oval(39, 49, 29, 4, SHADE)
	_box(19, 45, 42, 5, UMBER)
	_box(21, 44, 38, 2, EDGE)
	_box(25, 19, 30, 25, WOOD)
	_box(29, 22, 22, 21, UMBER)
	_box(32, 23, 16, 18, WINE)
	_box(37, 27, 6, 8, BRASS)
	_box(39, 35, 2, 5, BRASS)
	_top(14, 5, 52, 13, 5, EDGE)
	_box(14, 18, 52, 4, UMBER)
	_top(23, 6, 32, 11, 3, PAPER)
	for i in 3:
		_box(29, 8 + i * 3, 16 - i * 2, 1, WOOD)
	_line(49, 15, 59, 7, WINE, 2)
	_box(33, 5, 11, 3, STEEL)
	_box(34, 5, 8, 1, _lit)


func _steps(crooked: bool) -> void:
	_oval(40, 47, 38, 5, SHADE)
	for j in 3:
		var x := 14 - j * 5 + (5 if crooked and j == 0 else 0)
		var y := 12 + j * 12
		var w := 52 + j * 10
		_top(x, y, w, 5, 4, WOOD)
		_box(x, y + 5, w, 8, UMBER)
		_box(x, y + 5, w, 2, EDGE)
		for n in 4:
			var bright := ((_tick >> 1) + n + j) % 4 == 0
			_box(x + 6 + n * (w - 14) / 3.0, y + 9, 3, 2, _lit if bright else BRASS)
		if _changed:
			_box(x + 2, y + 6, 3, 5, JADE)


func _chairs(key: String) -> void:
	var hearing := key == "debt_court_hearing_chairs"
	for i in 3:
		if hearing and i == 1:
			continue
		var x := 6 + i * 24
		var y := 9 if i == 1 else 13
		var cloth := FELT if hearing else WINE
		_oval(x + 9, y + 36, 13, 3, SHADE)
		for leg in [x + 2, x + 16]:
			_box(leg, y + 4, 2, 32, EDGE)
			_box(leg, y + 34, 2, 2, INK)
		_box(x, y, 20, 13, UMBER)
		_box(x + 2, y + 1, 16, 10, cloth)
		_box(x + 2, y + 1, 16, 1, BRASS)
		_top(x - 1, y + 16, 22, 6, 3, cloth)
		_box(x - 1, y + 22, 22, 3, WOOD)
		if key == "bringer_show_seat_blocks" or i == 1:
			_box(x + 6, y + 4, 8, 5, PAPER)
			_box(x + 8, y + 6, 4, 1, UMBER)
		if _changed or key.ends_with("_prop"):
			_box(x + 12, y + 2, 6, 15, STEEL)
			_box(x + 12, y + 13, 6, 2, JADE)


func _stacked() -> void:
	_oval(40, 48, 33, 4, SHADE)
	for i in 2:
		var x := 13 + i * 31
		var y := 16 - i * 5
		for level in 3:
			var top := y - level * 4
			_box(x + 2, top + 5, 2, 28, BRASS)
			_box(x + 21, top + 5, 2, 28, EDGE)
			_box(x, top, 25, 12, UMBER)
			_box(x + 2, top + 2, 21, 8, WINE)
			_box(x + 2, top + 1, 21, 2, ROSE)
			_top(x - 1, top + 15, 27, 4, 3, WOOD)
			_box(x - 1, top + 19, 27, 2, EDGE)
		if _changed:
			_box(x + 9, y - 8, 5, 30, FELT)
			_box(x + 8, y + 7, 7, 4, _lit)


func _cue_cards(key: String) -> void:
	_oval(40, 44, 29, 4, SHADE)
	for i in 3:
		var x := 14 + i * 5
		var y := 23 - i * 6
		_box(x - 1, y + 2, 41, 22, UMBER)
		_box(x, y, 39, 21, PAPER)
		_box(x + 4, y + 3, 17, 3, WINE)
		for j in 3:
			_box(x + 4, y + 9 + j * 4, 30 - j * 4, 1, WOOD)
	if key.contains("bill_reordered"):
		_line(27, 28, 61, 14, ROSE, 2)
		_line(27, 14, 61, 28, ROSE, 2)
	else:
		_seal(58, 28)


func _service_door() -> void:
	# The headliner entrance occupies the poster bay beside the stage.
	_box(1, -47, 78, 103, INK)
	_box(5, -44, 70, 99, WOOD)
	_box(9, -40, 62, 93, INK)
	if _changed:
		_box(59, -38, 10, 90, BRASS)
		_top(47, 51, 31, 5, 8, Color("ffcc743f"))
	var w := 47 if _changed else 57
	_box(11, -38, w, 90, UMBER)
	_box(14, -32, w - 6, 20, WINE)
	_type(14, -18, w-6, "STAGE", PAPER)
	for i in 3:
		_box(20, -7 + i * 4, w - 18, 2, INK)
	_box(16, 21, w - 10, 26, WOOD)
	_box(18, 23, w - 14, 22, UMBER)
	_box(w, 8, 5, 11, BRASS)
	_box(w-5, 11, 10, 2, _lit)
	_box(34, -43, 12, 3, JADE if _changed else ROSE)
	_box(4, 52, 72, 3, EDGE)


func _flight_case() -> void:
	_oval(40, 47, 32, 4, SHADE)
	_box(29, 8, 22, 11, INK)
	_box(33, 11, 14, 8, UMBER)
	_top(9, 14, 62, 7, 5, STEEL)
	_box(9, 20, 62, 26, INK)
	_box(12, 22, 56, 22, FELT)
	for y in [20, 29, 44]:
		_box(10, y, 60, 2, SILVER)
	for x in [10, 67]:
		_box(x, 20, 3, 25, STEEL)
		for y in [20, 40]:
			_box(x - 1, y, 5, 6, SILVER)
			_box(x + 1, y + 1, 1, 3, INK)
	for x in [19, 54]:
		_box(x, 26, 7, 9, INK)
		_box(x + 1, 26, 5, 7, BRASS)
		_box(x + 2, 27, 3, 2, _lit)
	_box(31, 33, 18, 8, ROSE if _changed else PAPER)
	_box(34, 35, 12, 2, UMBER)
	_box(34, 38, 8, 1, WOOD)


func _footlights() -> void:
	# The Bringer platform stays dark until its seating check succeeds.
	_oval(40, 47, 37, 5, SHADE)
	_top(3, 27, 74, 12, 8, WOOD)
	_box(3, 39, 74, 9, UMBER)
	_box(3, 38, 74, 2, EDGE)
	_box(13, 31, 54, 4, UMBER)
	for vent in 12:
		_box(17 + vent * 4, 32, 2, 2, INK)
	for i in 6:
		var x := 10 + i * 12
		_oval(x, 43, 4, 4, INK)
		_oval(x, 43, 3, 3, _lit if _changed else STEEL)
		if _changed:
			_oval(x, 43, 6, 6, Color("ffce6859"))


func _evidence(contested: bool) -> void:
	_oval(40, 48, 32, 4, SHADE)
	for x in [14, 61]:
		_box(x, 33, 5, 16, WOOD)
		_box(x, 33, 2, 14, EDGE)
	_top(8, 18, 64, 16, 8, EDGE)
	_box(8, 34, 64, 5, UMBER)
	_top(11, 19, 58, 13, 7, FELT)
	_box(22, 7, 36, 15, WOOD)
	_box(24, 8, 32, 12, INK)
	_type(24, 17, 32, "FILE", _lit)
	if _changed or contested:
		for i in 3:
			_box(22 + i * 11, 19 + i, 14, 10, PAPER)
			_box(25 + i * 11, 22 + i, 8, 1, WOOD)
			_box(25 + i * 11, 24 + i, 6, 1, WOOD)
		_seal(55, 25)
	else:
		_line(28, 25, 50, 25, BRASS)
		_line(28, 28, 50, 28, BRASS)


func _cart() -> void:
	_oval(39, 48, 33, 4, SHADE)
	for x in [15, 62]:
		_oval(x, 46, 5, 5, INK)
		_oval(x, 46, 2, 2, STEEL)
		_box(x - 1, 9, 3, 34, BRASS)
	_box(6, 9, 59, 3, BRASS)
	_box(10, 40, 59, 4, WOOD)
	_box(10, 40, 59, 1, EDGE)
	for i in 4:
		var x := 20 + i * 10
		_box(x + 2, 24, 4, 6, SILVER)
		_box(x, 29, 8, 11, FELT if i % 2 else WINE)
		_box(x, 31, 8, 5, PAPER)
	_box(11, 20, 58, 4, WOOD)
	_box(11, 20, 58, 1, EDGE)
	_box(25, 5, 28, 14, UMBER)
	_box(26, 8, 26, 9, EDGE)
	_box(32, 10, 14, 4, INK)
	_box(41, 5, 13, 28, Color("864057"))
	_box(44, 5, 3, 27, WINE)
	_box(41, 29, 13, 2, BRASS)


func _bins() -> void:
	_oval(40, 47, 37, 5, SHADE)
	for i in 2:
		var x := 5 + 37 * i
		_box(x + 3, 24, 27, 23, INK)
		_box(x + 4, 25, 25, 20, STEEL if i == 0 else FELT)
		_top(x, 15, 33, 11, 4, SILVER)
		_top(x + 2, 16, 29, 8, 4, INK)
		if not _changed:
			for j in 3:
				_box(x + 7 + j * 6, 11 + j, 8, 11 - j, WOOD if j % 2 else PAPER)
				_box(x + 8 + j * 6, 14 + j, 4, 2, WINE)
		_box(x, 25, 33, 3, SILVER)
		_box(x + 10, 30, 13, 3, INK)
		for j in 4:
			_box(x + 7 + j * 5, 36, 3, 6, UMBER)


func _screen() -> void:
	_oval(39, 47, 35, 5, SHADE)
	for i in 3:
		var x := 8 + i * 21
		var y := 4 + i % 2 * 3
		_box(x, y, 22, 43, WOOD)
		_box(x + 2, y + 2, 18, 38, WINE if i % 2 else UMBER)
		for j in 5:
			_box(x + 4 + j * 3, y + 4, 1, 33, ROSE if i == 1 else WOOD)
		_box(x, y, 22, 1, BRASS)
		for j in [y + 9, y + 30]:
			_box(x - 1, j, 3, 6, BRASS)
	if _changed:
		_box(8, 26, 63, 5, PAPER)
		_seal(41, 28)


func _reserved_table() -> void:
	_oval(40, 47, 34, 5, SHADE)
	for x in [15, 60]:
		_box(x, 30, 5, 18, UMBER)
		_box(x + 1, 30, 2, 18, EDGE)
		_box(x - 1, 46, 7, 2, BRASS)
	_oval(40, 30, 37, 11, UMBER)
	_oval(40, 26, 37, 11, EDGE)
	_oval(40, 26, 34, 9, FELT)
	_top(22, 9, 36, 14, 3, BRASS)
	_top(24, 10, 32, 11, 3, INK)
	_type(24, 19, 32, "VIP", _lit)
	for i in 3:
		_oval(56, 29 - i * 2, 5, 2, WINE)
		_oval(56, 28 - i * 2, 5, 1, ROSE)
	for x in [21, 29]:
		_box(x, 23, 7, 8, PAPER)
		_box(x + 2, 25, 2, 3, WINE if x == 21 else INK)


func _posted(broken: bool) -> void:
	_box(4, 9, 72, 35, UMBER)
	_box(5, 10, 70, 32, EDGE)
	_box(7, 12, 66, 28, WOOD)
	for i in 3:
		var x := 10 + i * 21
		var y := 14 + (i * 2 if broken else 0)
		_box(x + 1, y + 1, 17, 23, UMBER)
		_box(x, y, 17, 23, PAPER)
		_box(x + 6, y - 1, 5, 3, BRASS)
		for j in 3:
			_box(x + 3, y + j * 3 + 4, 10 - j, 1, WOOD)
		if broken:
			_line(x + 2, y + 21, x + 16, y + 7, WINE, 2)
		else:
			_seal(x + 9, y + 15)


func _ledger() -> void:
	_box(6, 8, 68, 35, UMBER)
	_box(8, 9, 64, 33, WINE)
	for x in [10, 41]:
		_box(x, 10, 29, 30, PAPER)
		_box(x + 3, 13, 15, 3, WINE)
		_box(x + 19, 18, 1, 20, EDGE)
		for j in 5:
			_box(x + 3, 18 + j * 4, 9 + j % 3 * 2, 1, WOOD)
			_box(x + 21, 18 + j * 4, 5, 1, WOOD)
	_box(36, 8, 3, 37, ROSE)
	if _changed:
		_line(47, 36, 65, 17, WINE, 2)
	else:
		_seal(59, 27)


func _tray() -> void:
	_oval(40, 43, 35, 4, SHADE)
	_box(6, 34, 68, 8, STEEL)
	_top(6, 19, 68, 16, 7, SILVER)
	_top(10, 21, 60, 12, 6, INK)
	_box(18, 22, 22, 10, WOOD)
	_box(20, 24, 18, 5, BRASS)
	_oval(46, 26, 4, 4, STEEL)
	_oval(46, 26, 2, 2, INK)
	_line(49, 27, 61, 29, BRASS, 2)
	_box(58, 29, 2, 3, BRASS)
	_box(6, 34, 68, 2, _lit)
	_box(29, 37, 22, 4, INK)
	for i in 5:
		_box(31 + 4 * i, 38, 2, 2, JADE if i == _tick % 5 else FELT)


func _coil(x: float, y: float) -> void:
	_oval(x, y + 2, 17, 5, SHADE)
	for i in 3:
		_oval(x, y - 2 * i, 14, 4, WINE)
		_oval(x, y - 2 * i - 1, 14, 3, ROSE)
		_oval(x, y - 2 * i - 1, 10, 2, UMBER)
	_box(x + 7, y - 5, 4, 7, BRASS)


func _barrier(key: String) -> void:
	var checkpoint := key.begins_with("new_muscle")
	var split := checkpoint or key.begins_with("bringer")
	var opened := _changed or key.contains("restored") or key.contains("reassigned")
	var posts := 3 if split else 2
	var gap := 30 if split else 60
	for i in posts:
		var x := 10 + gap * i
		_oval(x, 48, 10, 3, SHADE)
		_oval(x, 46, 8, 3, UMBER)
		_oval(x, 45, 8, 2, BRASS)
		_box(x - 2, 13, 4, 32, EDGE)
		_box(x - 1, 13, 1, 31, _lit)
		_box(x - 3, 40, 6, 5, BRASS)
		if checkpoint:
			_box(x - 5, 7, 10, 10, INK)
			_box(x - 3, 9, 6, 6, JADE if opened else ROSE)
			_box(x - 3, 9, 2, 2, _lit)
			_box(x - 3, 20, 6, 18, STEEL)
			for stripe in 3:
				_line(x - 3, 25 + stripe * 5, x + 3, 21 + stripe * 5, BRASS, 2)
		else:
			_oval(x, 12, 5, 5, BRASS)
			_oval(x - 1, 10, 2, 2, _lit)
	for i in range(posts - 1):
		var start := 10 + gap * i
		if opened and i == 0:
			_coil(start + 13, 45)
			continue
		var cord := PackedVector2Array()
		for j in 13:
			var drop := (3.0 if checkpoint else 10.0) * sin(PI * j / 12.0)
			cord.append(_at(start + gap * j / 12.0, 19 + drop))
		_canvas.draw_polyline(cord, WINE, maxf(2.0, roundf(_scale * 5)))
		_canvas.draw_polyline(cord, ROSE, maxf(1.0, roundf(_scale)))
	if key.begins_with("greased") and not opened:
		_box(32, 21, 16, 15, PAPER)
		_seal(40, 29)
	elif key.begins_with("headliner"):
		_box(29, 23, 22, 13, BRASS)
		_box(30, 24, 20, 11, INK)
		_type(30, 32, 20, "VIP", _lit)


func _lane() -> void:
	for i in 4:
		_box(11 + i * 16, 23, 11, 2, BRASS)
		_box(8 + i * 17, 44, 12, 2, BRASS)
	for i in 3:
		var x := 23 + i * 15
		var color := JADE if i == _tick % 3 or _changed else PAPER
		_line(x - 5, 29, x + 3, 34, color, 3)
		_line(x + 3, 34, x - 5, 39, color, 3)


func _way_out() -> void:
	# A brass floor inlay keeps the marked route distinct from the travel door.
	_top(3, 16, 74, 25, 7, INK)
	_top(4, 15, 72, 24, 7, BRASS)
	_top(7, 17, 66, 20, 6, FELT)
	# This ends the scenario. Only the regular exit points along the floor.
	_type(12, 30, 50, "CLEAR EXIT", _lit)
	for i in 3:
		_box(28 + i * 8, 33, 4, 1, JADE if (i + _tick) % 3 == 0 else STEEL)
