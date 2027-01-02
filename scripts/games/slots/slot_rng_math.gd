class_name SlotRngMath
extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")


static func weighted_pick(entries: Variant, rng: RngStream) -> Dictionary:
	if entries is not Array:
		return {}
	var total := 0
	for entry in entries:
		if entry is Dictionary:
			total += maxi(0, int(entry.get("weight", 0)))
	# With no positive weights, keep the first valid entry without a draw.
	var roll := rng.randi_range(1, total) if total > 0 else 0
	for entry in entries:
		if entry is not Dictionary:
			continue
		var weight := maxi(0, int(entry.get("weight", 0)))
		roll -= weight
		if roll <= 0:
			var picked: Dictionary = entry.duplicate(true)
			picked["weight"] = weight
			return picked
	return {}


static func spin_reels(reel_strips: Array, reel_count: int, row_count: int, rng: RngStream) -> Dictionary:
	var stops: Array = []
	var grid: Array = []
	var columns := maxi(1, reel_count)
	# Legacy machines can have extra or missing strips. Every supplied
	# nonempty strip still draws a stop, even if it has no visible column.
	for reel_index in maxi(columns, reel_strips.size()):
		var strip: Array = []
		var stop := 0
		if reel_index < reel_strips.size():
			strip = _spin_strip(reel_strips[reel_index])
			if not strip.is_empty():
				stop = rng.randi_range(0, strip.size() - 1)
			stops.append(stop)
		if reel_index >= columns:
			continue
		if strip.is_empty():
			strip = ["BLANK"]
		var column: Array = []
		for row_index in maxi(1, row_count):
			column.append(strip[posmod(stop + row_index, strip.size())])
		grid.append(column)
	return {"stops": stops, "grid": grid}


static func _spin_strip(value: Variant) -> Array:
	if value is not Array:
		return []
	# Definition strips are already clean. Older machines can still need
	# trimming and empty entries removed before drawing the stop.
	for symbol in value:
		if symbol is not String or symbol.is_empty() or symbol.strip_edges() != symbol:
			return JsonCoerceScript._string_array(value)
	return value


static func clone_grid(grid: Array) -> Array:
	var result: Array = []
	for column_value in grid:
		if typeof(column_value) == TYPE_ARRAY:
			result.append((column_value as Array).duplicate(true))
		else:
			result.append([])
	return result


static func fill_nonpaying_grid(grid: Array, rng: RngStream, seed: int, fill_symbol: Callable) -> void:
	# Both families draw once per cell, in reel order, before placing the outcome.
	for reel_index in grid.size():
		if grid[reel_index] is not Array:
			continue
		var column: Array = grid[reel_index]
		for row_index in column.size():
			var cell_seed := seed
			if rng != null:
				cell_seed = posmod(seed + rng.randi_range(0, 100000), 100003)
			column[row_index] = fill_symbol.call(reel_index, row_index, cell_seed)


static func grid_seed(grid: Array, reel_weight: int, row_weight: int, modulus: int) -> int:
	var seed := 0
	for reel_index in range(grid.size()):
		var column: Array = grid[reel_index] if typeof(grid[reel_index]) == TYPE_ARRAY else []
		for row_index in range(column.size()):
			var text := str(column[row_index])
			for char_index in range(text.length()):
				seed = posmod(seed + text.unicode_at(char_index) + reel_index * reel_weight + row_index * row_weight, modulus)
	return seed


static func count_symbol(grid: Array, symbol_id: String) -> int:
	var total := 0
	for column_value in grid:
		if typeof(column_value) != TYPE_ARRAY:
			continue
		var column: Array = column_value
		for cell in column:
			if str(cell) == symbol_id:
				total += 1
	return total


static func cell_symbol(grid: Array, reel_index: int, row_index: int) -> String:
	if reel_index < 0 or reel_index >= grid.size() or typeof(grid[reel_index]) != TYPE_ARRAY:
		return "BLANK"
	var column: Array = grid[reel_index] as Array
	if row_index < 0 or row_index >= column.size():
		return "BLANK"
	return str(column[row_index])


static func first_reel_height(grid: Array) -> int:
	if grid.is_empty() or typeof(grid[0]) != TYPE_ARRAY:
		return 1
	return maxi(1, (grid[0] as Array).size())


static func set_cell(grid: Array, reel_index: int, row_index: int, symbol_id: String) -> void:
	if reel_index < 0 or reel_index >= grid.size():
		return
	if typeof(grid[reel_index]) != TYPE_ARRAY:
		return
	var column: Array = grid[reel_index] as Array
	if row_index < 0 or row_index >= column.size():
		return
	column[row_index] = symbol_id
	grid[reel_index] = column


static func first_cells(reel_count: int, row_count: int, count: int) -> Array:
	var cells: Array = []
	for reel_index in range(maxi(1, reel_count)):
		for row_index in range(maxi(1, row_count)):
			cells.append({"reel": reel_index, "row": row_index})
			if cells.size() >= count:
				return cells
	return cells


static func random_cells(reel_count: int, row_count: int, count: int, rng: RngStream) -> Array:
	var available: Array = first_cells(reel_count, row_count, maxi(1, reel_count) * maxi(1, row_count))
	var result: Array = []
	var target := mini(maxi(0, count), available.size())
	while result.size() < target and not available.is_empty():
		var index := rng.randi_range(0, available.size() - 1)
		result.append((available[index] as Dictionary).duplicate(true))
		available.remove_at(index)
	return result


static func line_cells(reel_count: int, row_count: int, row_index: int = -1) -> Array:
	return line_cells_from(reel_count, row_count, row_index, 0, reel_count)


static func line_cells_from(reel_count: int, row_count: int, row_index: int = -1, start_reel: int = 0, count: int = -1) -> Array:
	var cells: Array = []
	var safe_reels := maxi(1, reel_count)
	var safe_row := clampi(row_index if row_index >= 0 else row_count / 2, 0, maxi(0, row_count - 1))
	var safe_start := clampi(start_reel, 0, safe_reels - 1)
	var target_count := safe_reels - safe_start if count <= 0 else mini(maxi(1, count), safe_reels - safe_start)
	for offset in range(target_count):
		var reel_index := safe_start + offset
		cells.append({"reel": reel_index, "row": safe_row})
	return cells


static func random_line_cells(reel_count: int, row_count: int, count: int, rng: RngStream) -> Array:
	var safe_reels := maxi(1, reel_count)
	var safe_rows := maxi(1, row_count)
	var target_count := mini(maxi(1, count), safe_reels)
	var start_reel := rng.randi_range(0, maxi(0, safe_reels - target_count))
	var row := rng.randi_range(0, safe_rows - 1)
	return line_cells_from(safe_reels, safe_rows, row, start_reel, target_count)


# Cleanup and payout read the same paths. Each family keeps one grid shape.
class Paylines:
	var _shape := Vector2i.ZERO
	var _lines: Array[Array] = []

	func for_grid(reel_count: int, row_count: int) -> Array[Array]:
		var shape := Vector2i(reel_count, row_count)
		if shape != _shape:
			_lines.clear()
			for index in SlotRngMath.payline_count(row_count):
				_lines.append(SlotRngMath.payline_rows(reel_count, row_count, index))
			_shape = shape
		return _lines


static func payline_count(row_count: int) -> int:
	var safe_rows := maxi(1, row_count)
	if safe_rows <= 1:
		return 1
	return safe_rows + 6


static func payline_cells(reel_count: int, row_count: int, line_index: int, count: int = -1) -> Array:
	return payline_cells_from(reel_count, row_count, line_index, 0, count)


static func payline_cells_from(reel_count: int, row_count: int, line_index: int, start_reel: int = 0, count: int = -1) -> Array:
	var safe_reels := maxi(1, reel_count)
	var safe_rows := maxi(1, row_count)
	var safe_start := clampi(start_reel, 0, safe_reels - 1)
	var target_count := safe_reels - safe_start if count <= 0 else mini(maxi(1, count), safe_reels - safe_start)
	var rows: Array = payline_rows(safe_reels, safe_rows, line_index)
	var cells: Array = []
	for offset in range(target_count):
		var reel_index := safe_start + offset
		cells.append({"reel": reel_index, "row": int(rows[reel_index])})
	return cells


static func normalize_weight_table(table: Array, target_total: int, factors: Dictionary) -> Array:
	# Each family passes private entries from _dictionary_array.
	var total := 0
	for entry: Dictionary in table:
		var id := str(entry.get("id", ""))
		var weight := int(entry.get("weight", 0))
		if factors.has(id):
			weight = int(round(float(weight) * float(factors[id])))
		weight = maxi(0, weight)
		entry["weight"] = weight
		total += weight
	var delta := target_total - total
	for index in range(table.size()):
		var entry: Dictionary = table[index]
		if str(entry.get("id", "")) == "zero_loss":
			entry["weight"] = maxi(0, int(entry.get("weight", 0)) + delta)
			table[index] = entry
			break
	return table


static func limit_symbol_count(grid: Array, symbol_id: String, max_count: int, protected_cells: Dictionary) -> void:
	var seen := 0
	for reel_index in range(grid.size()):
		if typeof(grid[reel_index]) != TYPE_ARRAY:
			continue
		var column: Array = grid[reel_index]
		for row_index in range(column.size()):
			if str(column[row_index]) != symbol_id:
				continue
			seen += 1
			if seen > max_count and not bool(protected_cells.get("%d:%d" % [reel_index, row_index], false)):
				column[row_index] = "BLANK"
		grid[reel_index] = column


static func protected_cell_lookup(cells: Array) -> Dictionary:
	var lookup := {}
	for cell_value in cells:
		var cell: Dictionary = cell_value if typeof(cell_value) == TYPE_DICTIONARY else {}
		lookup["%d:%d" % [int(cell.get("reel", -1)), int(cell.get("row", -1))]] = true
	return lookup


# Break an unintended win from the right, preserving the forced outcome.
static func blank_unprotected_cell(grid: Array, cells: Array, protected_cells: Dictionary) -> bool:
	for index in range(cells.size() - 1, -1, -1):
		var cell: Dictionary = cells[index]
		var reel := int(cell["reel"])
		var row := int(cell["row"])
		if not bool(protected_cells.get("%d:%d" % [reel, row], false)):
			set_cell(grid, reel, row, "BLANK")
			return true
	return false


static func payline_rows(reel_count: int, row_count: int, line_index: int) -> Array:
	var safe_reels := maxi(1, reel_count)
	var safe_rows := maxi(1, row_count)
	var rows: Array = []
	if safe_rows <= 1:
		for _reel_index in range(safe_reels):
			rows.append(0)
		return rows
	var normalized_index := posmod(line_index, payline_count(safe_rows))
	if normalized_index < safe_rows:
		for _reel_index in range(safe_reels):
			rows.append(normalized_index)
		return rows
	var pattern := normalized_index - safe_rows
	for reel_index in range(safe_reels):
		var t := 0.0 if safe_reels <= 1 else float(reel_index) / float(safe_reels - 1)
		match pattern:
			0:
				rows.append(clampi(int(round(t * float(safe_rows - 1))), 0, safe_rows - 1))
			1:
				rows.append(clampi(int(round((1.0 - t) * float(safe_rows - 1))), 0, safe_rows - 1))
			2:
				rows.append(clampi(int(round(absf(t * 2.0 - 1.0) * float(safe_rows - 1))), 0, safe_rows - 1))
			3:
				rows.append(clampi(int(round((1.0 - absf(t * 2.0 - 1.0)) * float(safe_rows - 1))), 0, safe_rows - 1))
			4:
				rows.append(0 if reel_index % 2 == 0 else safe_rows - 1)
			_:
				rows.append(safe_rows - 1 if reel_index % 2 == 0 else 0)
	return rows
