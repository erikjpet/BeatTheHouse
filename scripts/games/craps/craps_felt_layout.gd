extends RefCounted
## Both ends share the host's bet IDs. This layout also owns drag/drop geometry.

const POINTS := [4, 5, 6, 8, 9, 10]
const NUMBER_MODES := ["Place", "Buy", "Lay", "Odds"]
const PROP_ROWS := [
	[["hard_4", "4", "7:1"], ["hard_6", "6", "9:1"], ["hard_8", "8", "9:1"], ["hard_10", "10", "7:1"]],
	[["any_seven", "Any 7", "4:1"], ["any_craps", "Craps", "7:1"], ["horn", "Horn high", ""]],
	[["snake_eyes", "2", "30:1"], ["ace_deuce", "3", "15:1"], ["yo", "11", "15:1"], ["boxcars", "12", "30:1"]],
	[["ce", "C & E", ""], ["world", "World", ""]],
]


static var _printed: Dictionary = {}


static func cells(mode: int) -> Array[Dictionary]:
	if not _printed.has(mode):
		_printed[mode] = _build_cells(mode)
	return _printed[mode]


static func _build_cells(mode: int) -> Array[Dictionary]:
	var layout: Array[Dictionary] = []
	for end in 2:
		var x := 53.0 if end == 0 else 436.0
		for slot in POINTS.size():
			var number: int = POINTS[slot if end == 0 else POINTS.size() - slot - 1]
			var col := x + slot * 33.0
			var rect := Rect2(col, 151, 33, 39)
			if mode == 3:
				layout.append(_cell("come_odds_%d" % number, "%d C" % number, Rect2(col, 151, 33, 20), end, number))
				layout.append(_cell("dont_come_odds_%d" % number, "DC", Rect2(col, 171, 33, 19), end))
			else:
				var prefix: String = NUMBER_MODES[mode].to_lower()
				layout.append(_cell("%s_%d" % [prefix, number], str(number), rect, end, number))
		var outside := x if end == 0 else x + 157.0
		var inside := x + 41.0 if end == 0 else x
		layout.append(_cell("dont_come", "Don't\nCome", Rect2(outside, 190, 41, 38), end))
		layout.append(_cell("come", "COME", Rect2(inside, 190, 157, 38), end))
		layout.append(_cell("field", "FIELD", Rect2(x, 228, 198, 39), end))
		var corner := x if end == 0 else x + 164.0
		var line_x := x + 34.0 if end == 0 else x
		layout.append(_cell("big_6", "Big 6", Rect2(corner, 267, 34, 26), end))
		layout.append(_cell("big_8", "Big 8", Rect2(corner, 293, 34, 28), end))
		layout.append(_cell("dont_pass_odds" if mode == 3 else "dont_pass", "Don't Pass Odds" if mode == 3 else "DON'T PASS BAR", Rect2(line_x, 267, 164, 26), end))
		layout.append(_cell("pass_odds" if mode == 3 else "pass_line", "Pass Odds" if mode == 3 else "PASS LINE", Rect2(line_x, 293, 164, 28), end))
		# The line bets wrap around the caps. The straight sections are also the
		# keyboard targets so focus never has to pass through duplicate stops.
		var edge := x - 12 if end == 0 else x + 204
		var bar := x - 6 if end == 0 else x + 198
		layout.append(_cell("pass_line", "", Rect2(edge, 191, 6, 117), end))
		layout.append(_cell("dont_pass", "", Rect2(bar, 213, 6, 95), end))
	var y := 173.0
	for row_index in PROP_ROWS.size():
		var row: Array = PROP_ROWS[row_index]
		var width := 160.0 / float(row.size())
		for col in row.size():
			var bet: Array = row[col]
			var cell := _cell(bet[0], bet[1], Rect2(263 + col * width, y, width, 28), -1)
			cell["detail"] = bet[2]
			layout.append(cell)
		y += 35 if row_index == 0 else 28
	return layout


static func bet_at(position: Vector2, targets: Array, mode: int) -> int:
	for cell in cells(mode):
		if cell.rect.has_point(position):
			return targets.find_custom(func(target: Dictionary) -> bool: return target.id == cell.id and bool(target.enabled))
	return -1


static func _cell(id: String, label: String, rect: Rect2, end: int, number := 0) -> Dictionary:
	return {"id": id, "label": label, "rect": rect, "end": end, "number": number}
