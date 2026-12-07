class_name ScratchTicketBackgroundRenderer
extends RefCounted

# Paints ticket paper, panels, labels, and authored background regions beneath
# symbols and foil without reading hidden prize authority.

const RegionModelScript := preload("res://scripts/games/scratch_ticket_region_model.gd")
const COUNTER_MARK := preload("res://assets/art/scratch_tickets/counter_mark.svg")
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


static func draw_print(surface: CanvasItem, type_id: String, art_frame: Rect2) -> void:
	var background := texture_for(type_id)
	if background == null:
		return
	surface.draw_texture_rect(background, art_frame, false)
	var height := minf(art_frame.size.y * 0.047, art_frame.size.x * 0.07)
	var size := Vector2(height * COUNTER_MARK.get_size().aspect(), height)
	var corner := art_frame.end - art_frame.size * Vector2(0.014, 0.018)
	surface.draw_texture_rect(COUNTER_MARK, Rect2(corner - size, size), false)


static func draw(surface, ticket: Dictionary, art_frame: Rect2) -> void:
	var type_id := str(ticket.get("type_id", ""))
	draw_print(surface, type_id, art_frame)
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
