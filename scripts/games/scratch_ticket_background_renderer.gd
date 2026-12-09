class_name ScratchTicketBackgroundRenderer
extends RefCounted

# Paints ticket paper, panels, labels, and authored background regions beneath
# symbols and foil without reading hidden prize authority.

const RegionModelScript := preload("res://scripts/games/scratch_ticket_region_model.gd")
const COUNTER_MARK := preload("res://assets/art/scratch_tickets/counter_mark.svg")
const Edition := preload("res://scripts/core/scratch_print_edition.gd")
const FIRST_EDITION_STAMP := preload("res://assets/art/scratch_tickets/first_edition_stamp.svg")
const ALTERNATE_PRINTS := preload("res://assets/art/scratch_tickets/layers/alternate_prints.png")
const ALTERNATE_FONT := preload("res://assets/fonts/young_serif/YoungSerif-Regular.ttf")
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

# Ordered by atlas row, left to right. These rectangles leave the measured
# play field and printed rules in place while replacing the illustrated masthead.
const ALTERNATE_HEADERS := {
	"two_fer": Rect2(0.109, 0.046, 0.864, 0.398),
	"lucky_7s": Rect2(0.159, 0.037, 0.814, 0.29),
	"mile_marker": Rect2(0.0, 0.118, 1.0, 0.303),
	"pit_stop_gold": Rect2(0.0, 0.086, 1.0, 0.269),
	"tic_tac_gold": Rect2(0.161, 0.035, 0.814, 0.276),
	"high_roller_holdem": Rect2(0.173, 0.034, 0.799, 0.229),
	"neon_sevens": Rect2(0.0, 0.085, 1.0, 0.266),
	"last_call": Rect2(0.0, 0.112, 1.0, 0.303),
	"crossword_corner": Rect2(0.122, 0.028, 0.854, 0.284),
	"bonus_bingo": Rect2(0.128, 0.025, 0.851, 0.188),
	"golden_vault": Rect2(0.178, 0.025, 0.789, 0.317),
	"double_feature": Rect2(0.0, 0.120, 1.0, 0.304),
}
const ALTERNATE_TITLES := {
	"lucky_7s": ["LUCKY", "7S"],
	"pit_stop_gold": ["PIT STOP", "GOLD"],
	"tic_tac_gold": ["TIC TAC", "GOLD"],
	"high_roller_holdem": ["HIGH ROLLER", "HOLD’EM"],
	"neon_sevens": ["NEON", "SEVENS"],
	"crossword_corner": ["CROSSWORD", "CORNER"],
	"golden_vault": ["THE GOLDEN", "VAULT"],
	"double_feature": ["DOUBLE", "FEATURE"],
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


# The vendor, the hand and the scratch surface use the same lazy-loaded print plate.
static func texture_for(type_id: String) -> Texture2D:
	if not _backgrounds.has(type_id):
		var path := str(BACKGROUND_PATHS.get(type_id, ""))
		if RegionModelScript.Series.PRINTS.has(type_id):
			path = "res://assets/art/scratch_tickets/layers/%s.webp" % type_id
		if not path.is_empty():
			_backgrounds[type_id] = load(path) as Texture2D
	return _backgrounds.get(type_id) as Texture2D


static func draw_print(surface: CanvasItem, ticket: Dictionary, art_frame: Rect2, tint := Color.WHITE) -> void:
	var type_id := str(ticket.get("type_id", ""))
	var background := texture_for(type_id)
	if background == null:
		return
	surface.draw_texture_rect(background, art_frame, false, tint)
	var edition := Edition.of(ticket)
	if edition == Edition.ALTERNATE and ALTERNATE_HEADERS.has(type_id):
		_draw_alternate_header(surface, type_id, art_frame, tint)
	elif edition == Edition.FIRST:
		var stamp_height := minf(art_frame.size.y * 0.070, art_frame.size.x * 0.20 / FIRST_EDITION_STAMP.get_size().aspect())
		var stamp_size := Vector2(stamp_height * FIRST_EDITION_STAMP.get_size().aspect(), stamp_height)
		var stamp_end: Vector2 = art_frame.position + art_frame.size * STAMP_CORNERS.get(type_id, Vector2(0.64, 0.985))
		surface.draw_texture_rect(FIRST_EDITION_STAMP, Rect2(stamp_end - stamp_size, stamp_size), false, tint)
	var height := minf(art_frame.size.y * 0.047, art_frame.size.x * 0.07)
	var size := Vector2(height * COUNTER_MARK.get_size().aspect(), height)
	var corner := art_frame.end - art_frame.size * Vector2(0.014, 0.018)
	surface.draw_texture_rect(COUNTER_MARK, Rect2(corner - size, size), false, tint)


static func _draw_alternate_header(surface: CanvasItem, type_id: String, art_frame: Rect2, tint: Color) -> void:
	var index := ALTERNATE_HEADERS.keys().find(type_id)
	var cell := ALTERNATE_PRINTS.get_size() / Vector2(2, 6)
	@warning_ignore("integer_division")
	var tile := Rect2(cell * Vector2(index % 2, index / 2), cell).grow(-2)
	var uv: Rect2 = ALTERNATE_HEADERS[type_id]
	var header := Rect2(art_frame.position + art_frame.size * uv.position, art_frame.size * uv.size)
	surface.draw_texture_rect_region(ALTERNATE_PRINTS, header, tile, tint)
	if header.size.x < 24.0:
		return
	var lines: Array = ALTERNATE_TITLES.get(type_id, [str(RegionModelScript.Series.definition(type_id).display_name).to_upper()])
	var longest := 1.0
	for line: String in lines:
		longest = maxf(longest, ALTERNATE_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x)
	var pixels := maxi(1, floori(minf(header.size.y * 0.36, header.size.x * 39.0 / longest)))
	var line_height := float(pixels) * 1.10
	var pos := header.position + Vector2(header.size.x * 0.037, (header.size.y - lines.size() * line_height) * 0.5 + ALTERNATE_FONT.get_ascent(pixels))
	var ink := Color(1.0, 0.92, 0.74, tint.a)
	for line: String in lines:
		surface.draw_string(ALTERNATE_FONT, pos, line, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, ink)
		pos.y += line_height
	if type_id == "two_fer":
		pos.y -= line_height * 0.24
		surface.draw_string(ALTERNATE_FONT, pos, "WIN UP TO $50", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, roundi(pixels * 0.52)), ink)


static func draw(surface, ticket: Dictionary, art_frame: Rect2) -> void:
	var type_id := str(ticket.get("type_id", ""))
	draw_print(surface, ticket, art_frame)
	if type_id == "crossword_corner":
		_draw_crossword_grid(surface, ticket, art_frame)


static func _draw_crossword_grid(surface, ticket: Dictionary, art_frame: Rect2) -> void:
	# Keep the authored newspaper illustration and frame, but repaint the puzzle
	# inset from the same region data used by foil, hit testing, and lettering.
	# That makes the denser interlocking layout mechanically impossible to drift.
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
