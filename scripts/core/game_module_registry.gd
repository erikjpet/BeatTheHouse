class_name GameModuleRegistry
extends RefCounted

const SCRIPT_CACHE_MAX_ENTRIES := 32
const SCRATCH_MACHINE_RENDERER_PATH := "res://scripts/games/scratch_tickets/scratch_ticket_machine_renderer.gd"
const SLOT_MODULE_PATH := "res://scripts/games/slot.gd"
const SLOT_ROOM_SOURCE_PATH := "res://scripts/games/slots/slot_room_game.gd"
const PINBALL_FEATURE_PATH := "res://scripts/games/slots/pinball/pinball_feature.gd"
const PINBALL_FAMILY_PATH := "res://scripts/games/slots/slot_family_pinball.gd"
const BUFFALO_FAMILY_PATH := "res://scripts/games/slots/slot_family_buffalo.gd"
const PINBALL_SIM_PATH := "res://scripts/games/slots/pinball/pinball_sim.gd"
const PINBALL_RENDERER_PATH := "res://scripts/games/slots/pinball/pinball_renderer.gd"
const PINBALL_SEQUENCER_PATH := "res://scripts/games/slots/pinball/pinball_sequencer.gd"
const PINBALL_BOARDS_PATH := "res://scripts/games/slots/pinball/pinball_boards.gd"
const PINBALL_BOARD_PATH := "res://scripts/games/slots/pinball/pinball_board.gd"
const SLOT_FAMILY_PATHS := [
	PINBALL_SIM_PATH, PINBALL_SEQUENCER_PATH, PINBALL_BOARDS_PATH, PINBALL_BOARD_PATH,
	PINBALL_FEATURE_PATH, PINBALL_FAMILY_PATH, PINBALL_RENDERER_PATH,
	BUFFALO_FAMILY_PATH,
]
const SLOT_MODULE_LOAD_ORDER := [
	PINBALL_SIM_PATH,
	PINBALL_SEQUENCER_PATH,
	PINBALL_BOARDS_PATH,
	PINBALL_BOARD_PATH,
	PINBALL_FEATURE_PATH,
	PINBALL_FAMILY_PATH,
	PINBALL_RENDERER_PATH,
	BUFFALO_FAMILY_PATH,
	"res://scripts/games/slots/slot_resolver.gd",
	# Nudge also prepares the cabinet shared by the tray and reel renderer.
	"res://scripts/games/slots/slot_nudge_renderer.gd",
	"res://scripts/games/slots/slot_presentation.gd",
	"res://scripts/games/slots/slot_wagers.gd",
	"res://scripts/games/slots/slot_renderer.gd",
	SLOT_MODULE_PATH,
]
# Room sources can load without cabinet renderers.
const ROOM_SOURCE_PATHS := {
	SLOT_MODULE_PATH: SLOT_ROOM_SOURCE_PATH,
	"res://scripts/games/video_poker.gd": "res://scripts/games/video_poker_room_source.gd",
	"res://scripts/games/scratch_tickets.gd": "res://scripts/games/scratch_tickets/scratch_ticket_room_game.gd",
	"res://scripts/games/pull_tabs.gd": "res://scripts/games/pull_tab_room_game.gd",
}

const COIN_PUSHER_PROP_PATH := "res://scripts/ui/game_props/coin_pusher_room_prop.gd"
const CRAPS_PROP_PATH := "res://scripts/ui/game_props/craps_room_prop.gd"
const STREET_CRAPS_PROP_PATH := "res://scripts/ui/game_props/street_craps_circle_prop.gd"
const BAR_DICE_PROP_PATH := "res://scripts/ui/game_props/bar_dice_room_prop.gd"

# Each group of cold dependencies gets a frame before its room source.
const ROOM_SOURCE_DEPENDENCIES := {
	# The live session also compiles the solver used by the opening pile.
	"coin_pusher": [
		["res://scripts/games/coin_pusher/coin_pusher_live_session.gd", COIN_PUSHER_PROP_PATH],
	],
	"craps": [
		[CRAPS_PROP_PATH, STREET_CRAPS_PROP_PATH],
	],
	"bar_dice": [
		["res://scripts/games/bar_dice/salon.gd", BAR_DICE_PROP_PATH],
	],
	"blackjack": [
		[
			"res://scripts/games/blackjack/salon.gd",
			"res://scripts/games/blackjack/duel_table.gd",
			"res://scripts/games/cheats/shuffle.gd",
			"res://scripts/core/casino/grand_casino_duel_ritual_projection.gd",
		],
		[
			"res://scripts/games/blackjack/back_room.gd",
			"res://scripts/games/sealed_action_replay.gd",
			"res://scripts/games/cheats/chip_swap.gd",
			"res://scripts/games/cheats/sleight.gd",
		],
	],
	"claw_machine": [
		# Cheat art brings in the cabinet variants, motion and prize rules.
		["res://scripts/games/claw_machine/claw_cheat_art.gd"],
		["res://scripts/games/claw_machine/claw_machine_art.gd"],
	],
	"crew_draw_poker": [
		["res://scripts/games/holdem/salon.gd"],
	],
	"roulette": [
		[
			"res://scripts/games/roulette/salon.gd",
			"res://scripts/games/roulette/wheel_view.gd",
			"res://scripts/games/roulette/wheel_playback.gd",
		],
	],
	"slot": [
		["res://scripts/games/slots/slot_machine_generator.gd", "res://scripts/games/slots/slot_heat.gd"],
	],
}

static var _script_cache: Dictionary = {}

# Entering Pinball prepares both the reel rules and their board before the first spin.
static var pinball_family: Script:
	get:
		if pinball_family == null:
			pinball_family = load(PINBALL_FAMILY_PATH) as Script
		return pinball_family


static func implemented_game_ids(library: ContentLibrary) -> Array:
	var result: Array = []
	if library == null:
		return result
	for game_value in library.games:
		if typeof(game_value) != TYPE_DICTIONARY:
			continue
		var definition: Dictionary = game_value
		var game_id := str(definition.get("id", ""))
		var module_path := str(definition.get("module_path", ""))
		if game_id.is_empty() or not is_game_script_path(module_path):
			continue
		if not ResourceLoader.exists(module_path):
			continue
		result.append(game_id)
	return result


static func cache_script(module_path: String, module_script: Script) -> void:
	module_path = module_path.strip_edges()
	if is_game_script_path(module_path) and module_script != null:
		if not _script_cache.has(module_path) and _script_cache.size() >= SCRIPT_CACHE_MAX_ENTRIES:
			_script_cache.clear()
		_script_cache[module_path] = module_script


static func _module_path(definition: Dictionary) -> String:
	return str(definition.get("module_path", "")).strip_edges()


static func _load_script(module_path: String) -> Script:
	if not is_game_script_path(module_path):
		return null
	var module_script: Script = _script_cache.get(module_path) as Script
	if module_script == null:
		module_script = load(module_path) as Script
		cache_script(module_path, module_script)
	return module_script


static func create_module(definition: Dictionary, library: ContentLibrary) -> GameModule:
	return create_from_script(_load_script(_module_path(definition)), definition, library)


static func prepare_room_source_in_steps(definition: Dictionary, frame_boundary: Signal, environment: Dictionary = {}) -> void:
	var path := room_source_path(definition)
	if not is_game_script_path(path):
		return
	if not ResourceLoader.has_cached(path):
		for group: Array in ROOM_SOURCE_DEPENDENCIES.get(definition.get("id", ""), []):
			var started := false
			for dependency: String in group:
				if ResourceLoader.has_cached(dependency):
					continue
				if not started:
					await frame_boundary
					started = true
				_load_script(dependency)
		await frame_boundary
		_load_script(path)
	if _module_path(definition) != SLOT_MODULE_PATH or environment.is_empty() or ResourceLoader.has_cached(SLOT_MODULE_PATH):
		return
	var room_script := _load_script(path)
	if room_script != null and bool(room_script.call("requires_playable_module", environment)):
		await _prepare_slot_in_steps(frame_boundary, environment)


# Prewarm both for mixed rooms and for saves with an unknown cabinet.
static func slot_family_paths(environment: Dictionary) -> Array:
	var states: Variant = environment.get("game_states")
	if states is not Dictionary:
		return SLOT_FAMILY_PATHS
	var family := ""
	for key in states:
		if key != "slot" and not str(key).begins_with("slot:"):
			continue
		var machine: Variant = states[key]
		if machine is not Dictionary or machine.get("type_id") not in ["buffalo", "pinball"]:
			return SLOT_FAMILY_PATHS
		if not family.is_empty() and family != machine.type_id:
			return SLOT_FAMILY_PATHS
		family = machine.type_id
	if family.is_empty():
		return SLOT_FAMILY_PATHS
	if family == "buffalo":
		return [BUFFALO_FAMILY_PATH]
	return SLOT_FAMILY_PATHS.filter(func(path: String) -> bool: return path != BUFFALO_FAMILY_PATH)


static func _prepare_slot_in_steps(frame_boundary: Signal, environment: Dictionary) -> void:
	if ResourceLoader.has_cached(SLOT_MODULE_PATH):
		return
	var retained: Array[Script] = []
	var families := slot_family_paths(environment)
	for path in SLOT_MODULE_LOAD_ORDER:
		if path in SLOT_FAMILY_PATHS and path not in families:
			continue
		if not ResourceLoader.has_cached(path):
			await frame_boundary
		var script := _load_script(path)
		if script == null:
			return
		retained.append(script)
	await frame_boundary


static func has_separate_room_source(definition: Dictionary) -> bool:
	return ROOM_SOURCE_PATHS.has(_module_path(definition))


static func room_source_path(definition: Dictionary) -> String:
	var module_path := _module_path(definition)
	return str(ROOM_SOURCE_PATHS.get(module_path, module_path))


static func create_room_source(definition: Dictionary, library: ContentLibrary) -> GameModule:
	return create_from_script(_load_script(room_source_path(definition)), definition, library)


static func create_from_script(module_script: Script, definition: Dictionary, library: ContentLibrary) -> GameModule:
	if module_script == null:
		return null
	var module_instance: Variant = module_script.new()
	if not module_instance is GameModule:
		return null
	var game: GameModule = module_instance
	game.setup(definition, library)
	return game


static func is_game_script_path(module_path: String) -> bool:
	return not module_path.is_empty() \
		and not module_path.ends_with("_ui.gd") \
		and not module_path.begins_with("res://data/runtime/")
