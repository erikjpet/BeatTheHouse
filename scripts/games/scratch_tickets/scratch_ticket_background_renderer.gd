class_name ScratchTicketBackgroundRenderer
extends RefCounted

# Paints ticket stock without reading the prize.

const RegionModelScript := preload("res://scripts/games/scratch_tickets/scratch_ticket_region_model.gd")
const COUNTER_MARK := preload("res://assets/art/scratch_tickets/counter_mark.svg")
const Edition := preload("res://scripts/core/tickets/scratch_print_edition.gd")
const FIRST_EDITION_STAMP := preload("res://assets/art/scratch_tickets/first_edition_stamp.svg")
const ALTERNATE_PLATE := "res://assets/art/scratch_tickets/layers/alternate/%s.webp"
const CROSSWORD_GRID_RECT := Rect2(0.06, 0.32, 0.50, 0.48)
const CROSSWORD_GRID_COLUMNS := 11
const CROSSWORD_GRID_ROWS := 10

const BACKGROUND_PATHS := {
	"two_fer": "res://assets/art/scratch_tickets/layers/two_fer_background_pro.png",
	"lucky_7s": "res://assets/art/scratch_tickets/layers/lucky_7s_background_pro.png",
	"tic_tac_gold": "res://assets/art/scratch_tickets/layers/tic_tac_gold_background_pro.png",
	"crossword_corner": "res://assets/art/scratch_tickets/layers/crossword_corner_background_pro.png",
	"bonus_bingo": "res://assets/art/scratch_tickets/layers/bonus_bingo_background_pro.png",
	"high_roller_holdem": "res://assets/art/scratch_tickets/layers/high_roller_holdem_background_pro.png",
	"golden_vault": "res://assets/art/scratch_tickets/layers/golden_vault_background_pro.png",
}

const STAMP_CORNERS := {
	"two_fer": Vector2(0.965, 0.177),
	"lucky_7s": Vector2(0.963, 0.877),
	"tic_tac_gold": Vector2(0.966, 0.110),
	"crossword_corner": Vector2(0.972, 0.111),
	"bonus_bingo": Vector2(0.972, 0.127),
	"high_roller_holdem": Vector2(0.969, 0.928),
	"golden_vault": Vector2(0.965, 0.125),
}

static var _backgrounds: Dictionary = {}


static func _base_plate_path(type_id: String) -> String:
	if RegionModelScript.Series.PRINTS.has(type_id):
		return "res://assets/art/scratch_tickets/layers/%s.webp" % type_id
	return str(BACKGROUND_PATHS.get(type_id, ""))


static func plate_paths(type_id: String, edition: String) -> PackedStringArray:
	var paths := PackedStringArray()
	var path := _base_plate_path(type_id)
	if not path.is_empty():
		paths.append(path)
	if edition == Edition.ALTERNATE:
		var alternate_path := ALTERNATE_PLATE % type_id
		if ResourceLoader.exists(alternate_path):
			paths.append(alternate_path)
	return paths


static func texture_for(type_id: String, edition: String = Edition.NORMAL) -> Texture2D:
	if edition == Edition.ALTERNATE:
		var alternate_path := ALTERNATE_PLATE % type_id
		if not _backgrounds.has(alternate_path):
			_backgrounds[alternate_path] = load(alternate_path) as Texture2D if ResourceLoader.exists(alternate_path) else null
		var alternate: Texture2D = _backgrounds[alternate_path]
		if alternate != null:
			return alternate
	if not _backgrounds.has(type_id):
		var path := _base_plate_path(type_id)
		if not path.is_empty():
			_backgrounds[type_id] = load(path) as Texture2D
	return _backgrounds.get(type_id) as Texture2D


static func _table_texture(type_id: String, edition: String) -> Texture2D:
	var paths := plate_paths(type_id, edition)
	if not paths.is_empty():
		var preview := paths[-1].replace("/layers/", "/layers/table/")
		if not _backgrounds.has(preview):
			_backgrounds[preview] = load(preview) if ResourceLoader.exists(preview) else null
		if _backgrounds[preview] != null:
			return _backgrounds[preview]
	return texture_for(type_id, edition)


static func draw_print(surface, ticket: Dictionary, art_frame: Rect2, tint := Color.WHITE, on_table := false) -> void:
	var type_id := str(ticket.get("type_id", ""))
	var edition := Edition.of(ticket)
	var background := _table_texture(type_id, edition) if on_table and OS.has_feature("web") else texture_for(type_id, edition)
	if background == null:
		return
	surface.draw_texture_rect(background, art_frame, false, tint)
	if edition == Edition.FIRST:
		var stamp_height := minf(art_frame.size.y * 0.070, art_frame.size.x * 0.20 / FIRST_EDITION_STAMP.get_size().aspect())
		var stamp_size := Vector2(stamp_height * FIRST_EDITION_STAMP.get_size().aspect(), stamp_height)
		var stamp_end: Vector2 = art_frame.position + art_frame.size * STAMP_CORNERS.get(type_id, Vector2(0.64, 0.985))
		surface.draw_texture_rect(FIRST_EDITION_STAMP, Rect2(stamp_end - stamp_size, stamp_size), false, tint)
	var height := minf(art_frame.size.y * 0.047, art_frame.size.x * 0.07)
	var size := Vector2(height * COUNTER_MARK.get_size().aspect(), height)
	var corner := art_frame.end - art_frame.size * Vector2(0.014, 0.018)
	surface.draw_texture_rect(COUNTER_MARK, Rect2(corner - size, size), false, tint)


static func draw(surface, ticket: Dictionary, art_frame: Rect2) -> void:
	var type_id := str(ticket.get("type_id", ""))
	draw_print(surface, ticket, art_frame)
	if type_id == "crossword_corner":
		_draw_crossword_grid(surface, ticket, art_frame)


static func _draw_crossword_grid(surface, ticket: Dictionary, art_frame: Rect2) -> void:
	var grid := Rect2(
		art_frame.position + CROSSWORD_GRID_RECT.position * art_frame.size,
		CROSSWORD_GRID_RECT.size * art_frame.size
	)
	var cell_size := Vector2(grid.size.x / CROSSWORD_GRID_COLUMNS, grid.size.y / CROSSWORD_GRID_ROWS)
	for row in range(CROSSWORD_GRID_ROWS):
		for column in range(CROSSWORD_GRID_COLUMNS):
			var cell := Rect2(grid.position + Vector2(column, row) * cell_size, cell_size)
			var alternating := Color("#1b292c") if posmod(column + row, 2) == 0 else Color("#172328")
			surface.draw_rect(cell, alternating)
			surface.draw_rect(cell, Color("#4a5657"), false, maxf(0.7, art_frame.size.x / 548.0))
	var regions: Array = ticket.get("scratch_regions", []) as Array
	if regions.is_empty():
		regions = RegionModelScript.layout_template("crossword_corner")
	for region_value in regions:
		var region: Dictionary = region_value
		if str(region.get("section_id", "")) != "crossword":
			continue
		var cell := RegionModelScript.rect_for(region, art_frame, "art_rect")
		surface.draw_rect(cell, Color("#f2eed5"))
		surface.draw_rect(cell.grow(-maxf(0.8, art_frame.size.x / 548.0)), Color("#d9d2ad"), false, maxf(0.7, art_frame.size.x / 548.0))
