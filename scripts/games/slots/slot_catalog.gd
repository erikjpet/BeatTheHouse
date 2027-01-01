class_name SlotCatalog
extends RefCounted


const StateScript := preload("res://scripts/games/slots/slot_machine_state.gd")


func skin_for_machine(machine: Dictionary, definition: Dictionary) -> Dictionary:
	var family_id := str(machine.get("type_id", "pinball"))
	var format_id := str(machine.get("format_id", "classic_3_reel"))
	var geometry: Dictionary = StateScript.canonical_geometry(definition, family_id, format_id)
	var cabinet: Dictionary = variant_by_id(definition.get("slot_cabinet_variants", []), str(machine.get("cabinet_variant_id", "neon_magenta")))
	var identity := _identity_for(family_id, format_id)
	var base_palette: Dictionary = identity.palette
	return {
		"cabinet_identity": identity.id,
		"cabinet_title": identity.title,
		"feature_name": identity.feature_name,
		"material": identity.material,
		"topper_style": identity.topper_style,
		"motion_style": identity.motion_style,
		"background_path": identity.background_path,
		"reel_count": geometry.reel_count,
		"row_count": geometry.row_count,
		"pay_model": geometry.pay_model,
		"palette": {
			"primary": str(cabinet.get("primary", base_palette.primary)),
			"secondary": str(cabinet.get("secondary", base_palette.secondary)),
			"accent": str(cabinet.get("accent", base_palette.accent)),
			"light": str(cabinet.get("light", base_palette.light)),
			"trim": base_palette.trim,
			"glass": base_palette.glass,
			"shadow": base_palette.shadow,
		},
	}


# The index is local to a play. Its symbol records are immutable definitions.
static func symbols_by_id(config: Dictionary, require_pay3 := false) -> Dictionary:
	var result := {}
	var symbols: Variant = config.get("symbols", [])
	if symbols is Array:
		for symbol in symbols:
			if symbol is Dictionary and (not require_pay3 or int(symbol.get("pay3", 0)) > 0):
				result[str(symbol.get("id", ""))] = symbol
	return result


static func variant_by_id(entries_value: Variant, variant_id: String) -> Dictionary:
	if entries_value is Array:
		for entry in entries_value:
			if entry is Dictionary and str(entry.get("id", "")) == variant_id:
				return entry.duplicate(true)
	return {}


func _identity_for(family_id: String, format_id: String) -> Dictionary:
	var key := "%s:%s" % [family_id, format_id]
	match key:
		"pinball:classic_3_reel":
			return {
				"id": "em_bumper_drop",
				"title": "EM Bumper Drop",
				"feature_name": "Bumper Drop",
				"material": "wood_brass_glass",
				"topper_style": "replay_backglass",
				"motion_style": "relay_chase",
				"background_path": "res://assets/art/slots/pinball_classic_3_reel_em_bumper_drop.png",
				"palette": {"primary": "#3b2418", "secondary": "#15100c", "accent": "#c99242", "light": "#ffe48a", "trim": "#b77b35", "glass": "#9bd5ff", "shadow": "#060302"},
			}
		"pinball:line_5x3":
			return {
				"id": "lane_multiball",
				"title": "Lane Multiball",
				"feature_name": "Lane Multiball",
				"material": "painted_metal_dmd",
				"topper_style": "orange_dmd",
				"motion_style": "insert_lamp_wave",
				"background_path": "res://assets/art/slots/pinball_line_5x3_lane_multiball.png",
				"palette": {"primary": "#20304d", "secondary": "#080b14", "accent": "#ff7a2f", "light": "#ffd45a", "trim": "#59d8ff", "glass": "#7ce3ff", "shadow": "#030511"},
			}
		"pinball:video_feature":
			return {
				"id": "full_table",
				"title": "Full Table",
				"feature_name": "Full Table",
				"material": "black_chrome_lcd",
				"topper_style": "rgb_lcd_crown",
				"motion_style": "orchestral_rgb_sweep",
				"background_path": "res://assets/art/slots/pinball_video_feature_full_table.png",
				"palette": {"primary": "#141827", "secondary": "#05070f", "accent": "#6ff3ff", "light": "#ff4fd8", "trim": "#f8fafc", "glass": "#a7f3ff", "shadow": "#01020a"},
			}
		"buffalo:classic_3_reel":
			return {
				"id": "heritage",
				"title": "Heritage",
				"feature_name": "Stampede Free Games",
				"material": "dark_wood_brass",
				"topper_style": "brass_buffalo_head",
				"motion_style": "steam_snort_chase",
				"background_path": "res://assets/art/slots/buffalo_classic_3_reel_heritage.png",
				"palette": {"primary": "#352110", "secondary": "#160d07", "accent": "#d09a42", "light": "#f3d27a", "trim": "#7b3f1a", "glass": "#ffd07a", "shadow": "#050201"},
			}
		"buffalo:line_5x3":
			return {
				"id": "ways",
				"title": "Ways",
				"feature_name": "Gold Stampede Lock",
				"material": "copper_sunset_glass",
				"topper_style": "day_dusk_backbox",
				"motion_style": "herd_stampede_wipe",
				"background_path": "res://assets/art/slots/buffalo_line_5x3_ways.png",
				"palette": {"primary": "#5b2c17", "secondary": "#130907", "accent": "#ef6a24", "light": "#ffd16a", "trim": "#f4c15d", "glass": "#ffba68", "shadow": "#050201"},
			}
		_:
			return {
				"id": "link_arena",
				"title": "Link Arena",
				"feature_name": "Sunset Wheel",
				"material": "bronze_led_arena",
				"topper_style": "jackpot_ladder_wheel",
				"motion_style": "arena_light_storm",
				"background_path": "res://assets/art/slots/buffalo_video_feature_link_arena.png",
				"palette": {"primary": "#25140d", "secondary": "#070504", "accent": "#ffb44f", "light": "#65f0ff", "trim": "#d94c26", "glass": "#ffd26a", "shadow": "#010100"},
			}
