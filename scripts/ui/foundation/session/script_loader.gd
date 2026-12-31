extends RefCounted

const TRICK_SCRIPTS := ["RourkeEscortScript", "EndlessRushScript"]
const MAP_CANVAS := "res://scripts/ui/world_map_canvas.gd"
const FIRST_NIGHT := "res://scripts/core/run_solver/first_night_brain.gd"
# Compile the larger dependencies on separate frames before their controls.
const WEB_UI_DEPENDENCIES := {
	"GameSurfaceCanvasScript": ["res://scripts/ui/audio/roadside_material_audio.gd"],
	"SfxPlayerScript": [
		"res://scripts/games/cheats/shuffle.gd",
		"res://scripts/games/roulette/table_audio.gd",
		"res://scripts/ui/audio/sfx_samples.gd",
	],
	"RoomFocusStage": [
		"res://scripts/ui/tickets/scratch_vendor_display.gd",
		"res://scripts/games/scratch_tickets/scratch_ticket_icon_renderer.gd",
		"res://scripts/ui/tickets/scratch_vendor_inspection.gd",
	],
	# The furniture also loads the floor shared by the Apartment layers.
	"ApartmentInteriorScript": ["res://scripts/ui/apartment/apartment_furniture.gd"],
	"TicketDeskScript": [
		MetaCollectionService.TicketCollection.ROLL_PATH,
		"res://scripts/ui/tickets/scratch_master_binder.gd",
		"res://scripts/ui/tickets/scratch_shelf_gallery.gd",
	],
	"RourkeEscortScript": [
		"res://scripts/ui/rourke/side_game.gd",
		"res://scripts/ui/rourke/trick_stage.gd",
		"res://scripts/ui/rourke/escort_art.gd",
	],
	"TravelCinematicOverlayScript": [
		"res://scripts/ui/travel_arrival_timeline.gd",
		"res://scripts/ui/travel_presentation_catalog.gd",
		"res://scripts/ui/travel_vehicle_view.gd",
		"res://scripts/ui/travel_entrance_view.gd",
	],
	"WorldMapCanvasScript": [
		MAP_CANVAS,
		"res://scripts/ui/city/city_buildings.gd",
		# The warmup viewport also loads the street route and its labels.
		"res://scripts/ui/city/compatibility_warmup.gd",
	],
	"CrystalBallServiceScript": [
		"res://scripts/core/run_solver/opening_policy.gd",
		"res://scripts/core/run_solver/duel_policy.gd",
		"res://scripts/core/run_solver/crew_brain.gd",
		FIRST_NIGHT,
		"res://scripts/core/run_solver/rourke_brain.gd",
		"res://scripts/core/run_solver/gold_brain.gd",
		"res://scripts/core/run_solver/run_solver_engine.gd",
		"res://scripts/core/run_solver/public_observation.gd",
		"res://scripts/core/run_solver/runtime_observer.gd",
	],
}
const RUN_UI_STAGE_SCRIPT_FIELDS := {
	0: ["GameSurfaceCanvasScript", "SfxPlayerScript", "RoomFocusStage", "ApartmentInteriorScript", "TicketDeskScript", "FoundationHudBarScript", "EnvironmentHeaderScript", "VictoryCheckoutScript", "LossCloseoutScript", "RunReportViewModelScript", "HeatGainFeedbackOverlayScript", "EnvironmentInteractionViewModelScript", "EnvironmentInteractionControllerScript", "FoundationActionViewModelScript", "TerminalConsequenceViewModelScript", "FoundationHudViewModelScript", "CageCounterViewModelScript", "CageAtmViewModelScript"],
	1: ["TalkDockScript", "SealedActionHostScript"],
	4: ["CrtPracticeMenuScript"],
	6: ["RunInventoryScreenScript", "RunInventoryViewModelScript"],
	7: ["MetaItemInteractionScreenScript", "BagOpenReelScript", "MetaItemInteractionViewModelScript", "BagOpenReelViewModelScript"],
	8: ["RunJournalViewModelScript"],
	9: ["TravelCinematicOverlayScript"],
	10: ["MapControlsScript", "WorldMapCanvasScript", "WorldMapOverlayControllerScript", "FoundationTravelViewModelScript"],
	11: ["ItemFoundPopupScript"],
	12: ["CoachViewModelScript", "CoachOverlayScript", "CrystalBallRevealScript", "CrystalBallServiceScript"],
}

var app: FoundationMain
var _web_script_prewarm_frame := -1
var _queued_web_ui_stage := -1
var run_ui_script_prewarm_requests: Dictionary = {}
var _ui_results: Dictionary = {}


func _init(scene: FoundationMain) -> void:
	app = scene


func discard_script_prewarm_requests() -> void:
	if app.script_prewarm_thread != null:
		if app.script_prewarm_thread.is_started():
			app.script_prewarm_thread.wait_to_finish()
		app.script_prewarm_thread = null
	_queued_web_ui_stage = -1
	run_ui_script_prewarm_requests.clear()
	app.game_module_script_prewarm_requests.clear()
	_ui_results.clear()
	app.script_prewarm_terminal_results.clear()


func _queue_script_prewarm_request(requests: Dictionary, script_path: String) -> void:
	if app.script_prewarm_stopping or script_path.is_empty() or app.script_prewarm_terminal_results.has(script_path):
		return
	requests[script_path] = true


# Prepare the mat during delivery or while browsing a purchase. Pull
# Tabs inherits the window but uses the cabinet's own renderer.
func queue_ticket_mat(game_id: String, wrapped := false) -> void:
	if app.ticket_desk == null or OS.has_feature("web") or OS.has_feature("nothreads"):
		return
	# Home can open a pack before the full game catalog has loaded.
	if game_id == "scratch_tickets" and app.meta_session_active:
		app.run_start.start_content_worker()
		if not ResourceLoader.has_cached(FoundationMain.SCRATCH_TICKETS_MODULE_PATH):
			_queue_script_prewarm_request(app.game_module_script_prewarm_requests, FoundationMain.SCRATCH_TICKETS_MODULE_PATH)
	var paths := [app.ticket_desk.TAB_MAT_PATH] if game_id == "pull_tabs" else [
		"res://scripts/games/scratch_tickets/scratch_mat_renderer.gd", app.ticket_desk.MAT_PATH,
	]
	if wrapped:
		paths.append_array([app.ticket_desk.SEAL_PATH, app.ticket_desk.OPENING_PATH])
	for path: String in paths:
		if not ResourceLoader.has_cached(path):
			_queue_script_prewarm_request(run_ui_script_prewarm_requests, path)


func _next_script_prewarm_path() -> String:
	if not run_ui_script_prewarm_requests.is_empty():
		return str(run_ui_script_prewarm_requests.keys()[0])
	if not app.game_module_script_prewarm_requests.is_empty():
		return str(app.game_module_script_prewarm_requests.keys()[0])
	return ""


func _load_scripts_on_worker(paths: Array) -> Dictionary:
	# A synchronous menu action may need to join this worker. Group small
	# loads, but hand control back after a slow one.
	var deadline := Time.get_ticks_usec() + 40_000
	var loaded := {}
	for path: String in paths:
		loaded[path] = ResourceLoader.load(path)
		if Time.get_ticks_usec() >= deadline:
			break
	return loaded


func start_next_script_prewarm_worker() -> void:
	if app.script_prewarm_stopping or app._crt_launch_waiting_for_prewarm or app.script_prewarm_thread != null:
		return
	# Only batch the run UI. A cabinet selection can reorder the game queue.
	if run_ui_script_prewarm_requests.is_empty() and app.game_module_script_prewarm_requests.is_empty():
		return
	var paths := run_ui_script_prewarm_requests.keys()
	if paths.is_empty():
		paths.append(_next_script_prewarm_path())
	app.script_prewarm_thread = Thread.new()
	var start_error := app.script_prewarm_thread.start(
		_load_scripts_on_worker.bind(paths),
		Thread.PRIORITY_LOW
	)
	if start_error == OK:
		return
	app.script_prewarm_thread = null
	load_and_publish_script_prewarm_path(paths[0])


func poll_script_prewarm_worker() -> void:
	if app.script_prewarm_stopping:
		return
	if OS.has_feature("web") and OS.has_feature("nothreads"):
		# Let the title finish its content packs before compiling the run UI.
		# The scenario catalog alone can occupy a full frame.
		if app.current_screen == FoundationMain.SCREEN_START and not app.library.is_fully_loaded():
			return
		# ResourceLoader compiles the entire dependency tree synchronously
		# here. Background games can wait until we are back on the floor.
		if app.run_ui_built and app.current_screen in [FoundationMain.SCREEN_TRAVEL, FoundationMain.SCREEN_GAME] and app._pending_player_map_travel.is_empty():
			return
		var frame := Engine.get_process_frames()
		if _web_script_prewarm_frame == frame:
			return
		var path := _next_script_prewarm_path()
		if not path.is_empty():
			_web_script_prewarm_frame = frame
			load_and_publish_script_prewarm_path(path)
		return
	if app.script_prewarm_thread == null:
		start_next_script_prewarm_worker()
		return
	if app.script_prewarm_thread.is_alive():
		return
	join_active_script_prewarm_worker()
	start_next_script_prewarm_worker()


func join_active_script_prewarm_worker() -> void:
	if app.script_prewarm_thread == null:
		return
	var loaded: Dictionary = {}
	if app.script_prewarm_thread.is_started():
		loaded = app.script_prewarm_thread.wait_to_finish()
	app.script_prewarm_thread = null
	for path: String in loaded:
		_publish_script_prewarm_result(path, loaded[path] as Script,
			run_ui_script_prewarm_requests.has(path), app.game_module_script_prewarm_requests.has(path))


func _publish_script_prewarm_result(script_path: String, loaded_script: Script, publish_run_ui: bool, publish_game_module: bool) -> void:
	app.script_prewarm_terminal_results[script_path] = loaded_script
	run_ui_script_prewarm_requests.erase(script_path)
	app.game_module_script_prewarm_requests.erase(script_path)
	if publish_run_ui:
		_ui_results[script_path] = loaded_script
	if publish_game_module and loaded_script != null:
		cache_game_module_script(script_path, loaded_script)


func load_and_publish_script_prewarm_path(
	script_path: String,
	require_run_ui_result: bool = false,
	require_game_module_result: bool = false
) -> Script:
	var publish_run_ui := require_run_ui_result or run_ui_script_prewarm_requests.has(script_path)
	var publish_game_module := require_game_module_result or app.game_module_script_prewarm_requests.has(script_path)
	# Join the worker before synchronous loading.
	if app.script_prewarm_thread != null:
		join_active_script_prewarm_worker()
	var loaded_script: Script = _ui_results.get(script_path) as Script
	if loaded_script == null:
		loaded_script = app.game_module_script_cache.get(script_path) as Script
	if loaded_script == null:
		loaded_script = app.script_prewarm_terminal_results.get(script_path) as Script
	if loaded_script == null:
		loaded_script = _installed_run_ui_script_for_path(script_path)
	if loaded_script == null and app.script_prewarm_terminal_results.has(script_path):
		run_ui_script_prewarm_requests.erase(script_path)
		app.game_module_script_prewarm_requests.erase(script_path)
		return null
	if loaded_script == null:
		loaded_script = ResourceLoader.load(script_path) as Script
	_publish_script_prewarm_result(script_path, loaded_script, publish_run_ui, publish_game_module)
	return loaded_script


func _run_ui_script_path(field_name: String) -> String:
	if field_name == "WorldMapCanvasScript" and not ClassDB.class_exists(&"Camera3D"):
		return MAP_CANVAS
	return str(FoundationMain.RUN_UI_SCRIPT_PATHS.get(field_name, ""))


func _installed_run_ui_script_for_path(script_path: String) -> Script:
	# The base canvas can be a dependency of the 3D map or its replacement.
	var field: Variant = "WorldMapCanvasScript" if script_path == MAP_CANVAS else FoundationMain.RUN_UI_SCRIPT_PATHS.find_key(script_path)
	if field == null or _run_ui_script_path(field) != script_path:
		return null
	return app.get(field) as Script


func settle_script_prewarm_before_runtime() -> void:
	if app.script_prewarm_thread != null:
		join_active_script_prewarm_worker()
	app.game_module_script_prewarm_requests.clear()


func publish_cached_game_module_scripts() -> void:
	for path: String in app.game_module_script_cache:
		GameModuleRegistry.cache_script(path, app.game_module_script_cache[path] as Script)


func consume_run_ui_script_prewarm_result(script_path: String) -> Variant:
	if not _ui_results.has(script_path):
		load_and_publish_script_prewarm_path(script_path, true)
	var loaded_resource: Variant = _ui_results.get(script_path)
	_ui_results.erase(script_path)
	return loaded_resource


func _should_prewarm_first_night() -> bool:
	return app.profile_inventory == null or not app.profile_inventory.tutorial_completed


func request_run_ui_script_prewarm() -> void:
	if OS.has_feature("web"):
		return
	# Home can open a sealed pack before the first Scratch cabinet loads.
	_queue_script_prewarm_request(run_ui_script_prewarm_requests, MetaCollectionService.TicketCollection.ROLL_PATH)
	var ordered_fields: Array = []
	for fields: Array in RUN_UI_STAGE_SCRIPT_FIELDS.values():
		for field_name_value in fields:
			if not ordered_fields.has(field_name_value):
				ordered_fields.append(field_name_value)
	for field_name_value in ordered_fields:
		var field_name := str(field_name_value)
		var script_path := _run_ui_script_path(field_name)
		if script_path.is_empty() \
				or app.get(field_name) is Script \
				or _ui_results.has(script_path) \
				or app.script_prewarm_terminal_results.has(script_path) \
				or run_ui_script_prewarm_requests.has(script_path):
			continue
		_queue_script_prewarm_request(run_ui_script_prewarm_requests, script_path)
	if _should_prewarm_first_night():
		_queue_script_prewarm_request(run_ui_script_prewarm_requests, FIRST_NIGHT)


func queue_current_room_game_scripts() -> void:
	if app.run_state == null:
		return
	var game_ids := FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("game_ids", []))
	if not OS.has_feature("web"):
		game_ids.append("scratch_tickets")
	elif "scratch_tickets" not in game_ids and not app.run_state.is_tutorial_run():
		var flags := app.run_state.narrative_flags
		if app.run_state.portable_ticket_piles.has("scratch_tickets") \
				or flags.has(RunState.ScratchTicketWallet.POCKET) or flags.has(MetaCollectionService.ContainerCarry.CARGO):
			game_ids.append("scratch_tickets")
		else:
			# Vince's offscreen line needs the counter, but no playable mat.
			for path: String in FoundationMain.WEB_CABINET_LOAD_ORDER.scratch_tickets:
				if not ResourceLoader.has_cached(path):
					_queue_script_prewarm_request(app.game_module_script_prewarm_requests, path)
				if path == FoundationMain.SCRATCH_COUNTER_PATH:
					break
	app._request_game_module_script_prewarm(game_ids)
	# The desktop worker can prepare later screens once the first room is open.
	if not OS.has_feature("web"):
		for field: String in ["RunReportScreenScript"] + TRICK_SCRIPTS:
			if app.get(field) == null:
				_queue_script_prewarm_request(run_ui_script_prewarm_requests, _run_ui_script_path(field))


func queue_game_scripts(game_ids: Array = []) -> void:
	if app.library == null or (OS.has_feature("web") and game_ids.is_empty()):
		return
	for definition_value in app.library.games:
		if typeof(definition_value) != TYPE_DICTIONARY:
			continue
		var game_id := str(definition_value.get("id", ""))
		if not game_ids.is_empty() and game_id not in game_ids:
			continue
		var module_path := str((definition_value as Dictionary).get("module_path", "")).strip_edges()
		if not GameModuleRegistry.is_game_script_path(module_path):
			continue
		if module_path == GameModuleRegistry.SLOT_MODULE_PATH:
			var room := app.run_state.current_environment if not game_ids.is_empty() and app.run_state != null else {}
			for path: String in GameModuleRegistry.slot_family_paths(room):
				if not ResourceLoader.has_cached(path):
					_queue_script_prewarm_request(app.game_module_script_prewarm_requests, path)
		# The portable mat can load Scratch without its vending machine.
		# Cold Web cabinets already queue this in dependency order below.
		if module_path == FoundationMain.SCRATCH_TICKETS_MODULE_PATH and (not OS.has_feature("web") or app.game_module_script_cache.has(module_path)):
			if not ResourceLoader.has_cached(GameModuleRegistry.SCRATCH_MACHINE_RENDERER_PATH):
				_queue_script_prewarm_request(app.game_module_script_prewarm_requests, GameModuleRegistry.SCRATCH_MACHINE_RENDERER_PATH)
		if app.game_module_script_cache.has(module_path):
			if app.generator != null:
				GameModuleRegistry.cache_script(module_path, app.game_module_script_cache.get(module_path) as Script)
			continue
		var resolved_ui_script := app.script_prewarm_terminal_results.get(module_path) as Script
		if resolved_ui_script == null:
			resolved_ui_script = _ui_results.get(module_path) as Script
		if resolved_ui_script == null:
			resolved_ui_script = _installed_run_ui_script_for_path(module_path)
		if resolved_ui_script != null:
			cache_game_module_script(module_path, resolved_ui_script)
			continue
		if app.script_prewarm_terminal_results.has(module_path) or app.game_module_script_prewarm_requests.has(module_path):
			continue
		if OS.has_feature("web"):
			var order: Array = FoundationMain.WEB_CABINET_LOAD_ORDER.get(game_id, [])
			for path: String in order:
				if path != module_path and path not in GameModuleRegistry.SLOT_FAMILY_PATHS and not ResourceLoader.has_cached(path):
					_queue_script_prewarm_request(app.game_module_script_prewarm_requests, path)
		_queue_script_prewarm_request(app.game_module_script_prewarm_requests, module_path)


func cache_game_module_script(module_path: String, module_script: Script) -> void:
	app.game_module_script_cache[module_path] = module_script
	if app.generator != null:
		GameModuleRegistry.cache_script(module_path, module_script)


func run_ui_stage_scripts_ready(stage_index: int) -> bool:
	var stage_fields := _stage_fields(stage_index)
	# Single-threaded Web loads one script per frame. The pending requests
	# and completed results already cover this stage on subsequent polls.
	if OS.has_feature("web") and OS.has_feature("nothreads") and _queued_web_ui_stage != stage_index:
		_queued_web_ui_stage = stage_index
		for field: String in stage_fields:
			if app.get(field) is Script:
				continue
			var script_path := _run_ui_script_path(field)
			# The 2D fallback needs none of the city scripts.
			if script_path != MAP_CANVAS and WEB_UI_DEPENDENCIES.has(field):
				for path: String in WEB_UI_DEPENDENCIES[field]:
					# The first lesson also warmed Blackjack for the other routes.
					if path == FIRST_NIGHT and not _should_prewarm_first_night():
						path = "res://scripts/core/run_solver/blackjack_policy.gd"
					if not ResourceLoader.has_cached(path):
						_queue_script_prewarm_request(run_ui_script_prewarm_requests, path)
			_queue_script_prewarm_request(run_ui_script_prewarm_requests, script_path)
	poll_script_prewarm_worker()
	for field_name_value in stage_fields:
		var field_name := str(field_name_value)
		if app.get(field_name) is Script:
			continue
		var script_path := _run_ui_script_path(field_name)
		if not run_ui_script_prewarm_requests.has(script_path):
			continue
		if not _ui_results.has(script_path):
			return false
	return true


func _stage_fields(stage_index: int) -> Array:
	var stage_fields: Array = RUN_UI_STAGE_SCRIPT_FIELDS.get(stage_index, [])
	if OS.has_feature("web"):
		# Keep single-threaded loading out of play.
		if stage_index == 4:
			return TRICK_SCRIPTS + stage_fields
		# Keep view models available for shortcuts and pending rewards.
		# Compiling the hidden inventory controls can wait.
		stage_fields = stage_fields.filter(func(field: String) -> bool:
			return field not in ["RunInventoryScreenScript", "MetaItemInteractionScreenScript", "BagOpenReelScript"])
	return stage_fields


func ensure_run_ui_stage_scripts(stage_index: int) -> bool:
	return ensure_scripts(_stage_fields(stage_index))


func ensure_scripts(stage_fields: Array) -> bool:
	if stage_fields.is_empty():
		return true
	var staged_scripts: Dictionary = {}
	for field_name_value in stage_fields:
		var field_name := str(field_name_value)
		if app.get(field_name) is Script:
			continue
		var script_path := _run_ui_script_path(field_name)
		if script_path.is_empty():
			record_build_failure(field_name, "an unregistered script path")
			return false
		var loaded_script: Variant = consume_run_ui_script_prewarm_result(script_path)
		if not (loaded_script is Script):
			record_build_failure(field_name, script_path)
			return false
		staged_scripts[field_name] = loaded_script
	for field_name_value in staged_scripts.keys():
		app.set(str(field_name_value), staged_scripts.get(field_name_value))
	return true


func record_build_failure(field_name: String, script_path: String) -> void:
	if app.run_ui_build_failure_reason.is_empty():
		app.run_ui_build_failure_reason = "Could not load %s from %s." % [field_name, script_path]
		push_error("Run UI build stopped: %s" % app.run_ui_build_failure_reason)
	app.run_ui_build_in_progress = false
