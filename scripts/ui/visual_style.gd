class_name VisualStyle
extends RefCounted

# Shared visual contract for Beat the House.
# Artists and UI engineers should change palette, board sizes, and common
# control styling here first before touching gameplay scripts.

const ArtContractsScript := preload("res://scripts/core/art_contracts.gd")

const DARK := Color("#05060a")
const DARK_2 := Color("#0b0b18")
const DARK_3 := Color("#101427")
const PINK := Color("#ff2d78")
const PINK_2 := Color("#ff6eb4")
const HOT := PINK
const CYAN := Color("#00f5ff")
const CYAN_2 := Color("#0096a6")
const TEAL := Color("#00ffd5")
const YELLOW := Color("#ffe45c")
const AMBER := Color("#ffb32d")
const PURPLE := Color("#7b3cff")
const PURPLE_2 := Color("#c44dff")
const ORANGE := Color("#ff6a27")
const WHITE := Color("#ffffff")
const SOFT := Color("#d8e8ea")
const SHADOW := Color("#171022")
const BLUE := Color("#1d2140")
const RARITY_BLUE := Color("#4ea1ff")
const RARITY_PURPLE := Color("#9a63ff")
const RARITY_PINK := Color("#ff4fa3")
const RARITY_RED := Color("#ff4038")
const RARITY_GOLD := Color("#ffd85a")

const PALETTE := {
	"dark": DARK,
	"dark_2": DARK_2,
	"dark_3": DARK_3,
	"pink": PINK,
	"pink_2": PINK_2,
	"hot": HOT,
	"cyan": CYAN,
	"cyan_2": CYAN_2,
	"teal": TEAL,
	"yellow": YELLOW,
	"amber": AMBER,
	"purple": PURPLE,
	"purple_2": PURPLE_2,
	"orange": ORANGE,
	"white": WHITE,
	"soft": SOFT,
	"shadow": SHADOW,
	"blue": BLUE,
	"rarity_blue": RARITY_BLUE,
	"rarity_purple": RARITY_PURPLE,
	"rarity_pink": RARITY_PINK,
	"rarity_red": RARITY_RED,
	"rarity_gold": RARITY_GOLD,
}

const HIGH_CONTRAST_PALETTE := {
	"dark": Color("#000000"),
	"dark_2": Color("#050505"),
	"dark_3": Color("#101010"),
	"pink": Color("#ff4fa3"),
	"pink_2": Color("#ff9bd2"),
	"hot": Color("#ff4fa3"),
	"cyan": Color("#00e5ff"),
	"cyan_2": Color("#80f6ff"),
	"teal": Color("#00ff9a"),
	"yellow": Color("#fff05a"),
	"amber": Color("#ffd166"),
	"purple": Color("#b28dff"),
	"purple_2": Color("#d9b8ff"),
	"orange": Color("#ffb000"),
	"white": Color("#ffffff"),
	"soft": Color("#f5f7ff"),
	"shadow": Color("#303040"),
	"blue": Color("#5aa7ff"),
	"rarity_blue": Color("#7ec4ff"),
	"rarity_purple": Color("#c4a4ff"),
	"rarity_pink": Color("#ff8fcb"),
	"rarity_red": Color("#ff756d"),
	"rarity_gold": Color("#ffe680"),
}

const ENVIRONMENT_BOARD_SIZE := ArtContractsScript.ENVIRONMENT_BOARD_SIZE
const GAME_BOARD_SIZE := ArtContractsScript.GAME_BOARD_SIZE
const ICON_SIZE := ArtContractsScript.ICON_SIZE
const UI_BORDER_WIDTH := 2

# 0.5 design tokens. Runtime UI code consumes these names instead of
# inventing local measurements or state colors.
const SPACE_1 := 2
const SPACE_2 := 4
const SPACE_3 := 6
const SPACE_4 := 8
const SPACE_5 := 12
const SPACE_6 := 16
const SPACE_7 := 20
const SPACE_8 := 24
const SPACE_9 := 32

const TYPE_MICRO := 10
const TYPE_CAPTION := 11
const TYPE_SMALL := 12
const TYPE_BODY := 13
const TYPE_BODY_LARGE := 14
const TYPE_SUBHEAD := 16
const TYPE_HEADING := 18
const TYPE_TITLE := 24

const RADIUS_NONE := 0
const FLEXIBLE_SIZE := 0.0
const BORDER_HAIRLINE := 1
const BORDER_STANDARD := 2
const BORDER_FOCUS := 3
const TOUCH_TARGET := 44.0
const ICON_SMALL := Vector2(24, 24)
const ICON_MEDIUM := Vector2(32, 32)
const HUD_METER_SIZE := Vector2(168, 18)
const HUD_WATCH_FACE_SIZE := Vector2(42, 42)
const HUD_WATCH_BEZEL_WIDTH := 2.0
const HUD_WATCH_TICK_WIDTH := 1.0
const HUD_WATCH_HAND_WIDTH := 2.0
const ENVIRONMENT_TITLE_COMPACT_SIZE := Vector2(260, 42)
const POPUP_MIN_WIDTH := 280.0
const POPUP_MAX_WIDTH := 560.0
const POPUP_MAX_HEIGHT_RATIO := 0.72
const TYPEWRITER_CHARACTERS_PER_SECOND := 42.0
const TALK_BADGE_WIDTH := 54.0
const TALK_COLLAPSE_WIDTH := 72.0
const TALK_URGENCY_HEIGHT := 5.0
const TALK_CHOICE_HEIGHT := 32.0
const PORTRAIT_SKIN := Color("#c49371")

const COLOR_ROLES := {
	"surface_base": "dark",
	"surface_raised": "dark_2",
	"surface_overlay": "dark_3",
	"text_primary": "white",
	"text_secondary": "soft",
	"text_muted": "cyan_2",
	"accent_primary": "cyan",
	"accent_secondary": "pink",
	"focus": "yellow",
	"selected": "teal",
	"warning": "amber",
	"danger": "pink_2",
	"disabled": "shadow",
	"success": "teal",
}

static var high_contrast_enabled := false


static func set_high_contrast_enabled(enabled: bool) -> void:
	high_contrast_enabled = enabled


static func color(id: String, fallback: Color = WHITE) -> Color:
	var palette := HIGH_CONTRAST_PALETTE if high_contrast_enabled else PALETTE
	var value: Variant = palette.get(id, fallback)
	return value if typeof(value) == TYPE_COLOR else fallback


static func role(id: String, fallback: Color = WHITE) -> Color:
	var palette_id := str(COLOR_ROLES.get(id, ""))
	return color(palette_id, fallback) if not palette_id.is_empty() else fallback


static func spacing(step: int) -> int:
	var scale := [0, SPACE_1, SPACE_2, SPACE_3, SPACE_4, SPACE_5, SPACE_6, SPACE_7, SPACE_8, SPACE_9]
	return int(scale[clampi(step, 0, scale.size() - 1)])
static func accessible_color(value: Color) -> Color:
	return accessible_color_for_mode(value, high_contrast_enabled)


static func accessible_color_for_mode(value: Color, enabled: bool) -> Color:
	if not enabled:
		return value
	var token := _palette_token_for_color(value)
	if token.is_empty():
		return value
	var palette := HIGH_CONTRAST_PALETTE
	var mapped: Variant = palette.get(token, value)
	return mapped if typeof(mapped) == TYPE_COLOR else value


static func rarity_outline_color(tier: String) -> Color:
	match tier.strip_edges().to_lower():
		"blue":
			return color("rarity_blue", RARITY_BLUE)
		"purple":
			return color("rarity_purple", RARITY_PURPLE)
		"pink":
			return color("rarity_pink", RARITY_PINK)
		"red":
			return color("rarity_red", RARITY_RED)
		"gold":
			return color("rarity_gold", RARITY_GOLD)
	return color("soft", SOFT)


static func accessibility_snapshot() -> Dictionary:
	return {
		"high_contrast_enabled": high_contrast_enabled,
		"palette": "high_contrast" if high_contrast_enabled else "standard",
		"soft": color("soft").to_html(false),
		"cyan": color("cyan").to_html(false),
		"yellow": color("yellow").to_html(false),
		"hot": color("hot").to_html(false),
	}


static func pixel_box(fill: Color, border: Color, width: int = UI_BORDER_WIDTH) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = accessible_color(fill)
	style.border_color = accessible_color(border)
	style.border_width_left = width
	style.border_width_top = width
	style.border_width_right = width
	style.border_width_bottom = width
	style.corner_radius_top_left = RADIUS_NONE
	style.corner_radius_top_right = RADIUS_NONE
	style.corner_radius_bottom_left = RADIUS_NONE
	style.corner_radius_bottom_right = RADIUS_NONE
	style.content_margin_left = SPACE_4
	style.content_margin_right = SPACE_4
	style.content_margin_top = SPACE_3
	style.content_margin_bottom = SPACE_3
	return style


static func state_box(state: String, variant: String = "default") -> StyleBoxFlat:
	var fill := role("surface_raised", DARK_2)
	var border := role("accent_primary", CYAN)
	var width := BORDER_HAIRLINE
	match state:
		"hover":
			fill = role("surface_overlay", DARK_3)
			border = role("accent_primary", CYAN)
			width = BORDER_STANDARD
		"focus":
			fill = role("surface_overlay", DARK_3)
			border = role("focus", YELLOW)
			width = BORDER_FOCUS
		"selected":
			fill = color("blue", BLUE)
			border = role("selected", TEAL)
			width = BORDER_STANDARD
		"armed":
			fill = color("blue", BLUE)
			border = role("warning", AMBER)
			width = BORDER_FOCUS
		"disabled":
			border = role("disabled", SHADOW)
	if variant == "danger":
		border = role("danger", PINK_2) if state != "disabled" else role("disabled", SHADOW)
	elif variant == "warning":
		border = role("warning", AMBER) if state != "disabled" else role("disabled", SHADOW)
	elif variant == "success":
		border = role("success", TEAL) if state != "disabled" else role("disabled", SHADOW)
	return pixel_box(fill, border, width)


static func _palette_token_for_color(value: Color) -> String:
	for key in PALETTE.keys():
		var palette_value: Variant = PALETTE.get(key, WHITE)
		if typeof(palette_value) == TYPE_COLOR and _colors_match(value, palette_value):
			return str(key)
	return ""


static func _colors_match(a: Color, b: Color) -> bool:
	return (
		absf(a.r - b.r) <= 0.001
		and absf(a.g - b.g) <= 0.001
		and absf(a.b - b.b) <= 0.001
		and absf(a.a - b.a) <= 0.001
	)

# The room and inventory use the same selected-object brackets.
static func draw_focus_corners(canvas: CanvasItem, rect: Rect2, accent: Color, alpha: float, selected: bool) -> void:
	var top := Color(accent,alpha)
	var bottom := Color(PINK,alpha*(1.0 if selected else 0.72))
	canvas.draw_rect(Rect2(rect.position+Vector2(4,4),Vector2(7,2)),top)
	canvas.draw_rect(Rect2(rect.position+Vector2(4,4),Vector2(2,7)),top)
	canvas.draw_rect(Rect2(rect.end-Vector2(11,6),Vector2(7,2)),bottom)
	canvas.draw_rect(Rect2(rect.end-Vector2(6,11),Vector2(2,7)),bottom)


static func draw_object_focus(canvas: CanvasItem, frame: Rect2, strength: float = 0.82) -> void:
	canvas.draw_rect(frame,Color(YELLOW,0.08))
	canvas.draw_rect(frame,Color(YELLOW,0.34),false,1)
	draw_focus_corners(canvas,frame,YELLOW,strength,true)
