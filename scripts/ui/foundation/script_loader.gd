extends RefCounted

const RUN_UI_STAGE_SCRIPT_FIELDS := {
	0: ["GameSurfaceCanvasScript", "SfxPlayerScript", "FoundationHudBarScript", "EnvironmentHeaderScript", "RunReportScreenScript", "RunReportViewModelScript", "HeatGainFeedbackOverlayScript", "EnvironmentInteractionViewModelScript", "EnvironmentInteractionControllerScript", "FoundationActionViewModelScript", "TerminalConsequenceViewModelScript", "FoundationHudViewModelScript", "CageCounterViewModelScript", "CageAtmViewModelScript"],
	1: ["TalkDockScript"],
	4: ["WagerConfirmationControllerScript"],
	6: ["RunInventoryScreenScript", "RunInventoryViewModelScript"],
	7: ["MetaItemInteractionScreenScript", "BagOpenReelScript", "MetaItemInteractionViewModelScript", "BagOpenReelViewModelScript"],
	8: ["RunJournalViewModelScript"],
	10: ["WorldMapCanvasScript", "WorldMapOverlayControllerScript", "FoundationTravelViewModelScript"],
	11: ["ItemFoundPopupScript"],
	12: ["CoachOverlayScript", "CoachViewModelScript"],
}

var app: FoundationMain
var script_prewarm_active_path := ""
var _web_script_prewarm_frame := -1
var run_ui_script_prewarm_requests: Dictionary = {}


func _init(scene: FoundationMain) -> void:
	app = scene


func drain_script_prewarm_requests_for_shutdown() -> void:
	# Join active workers before teardown.
	app.script_prewarm_stopping = true
	app._pending_player_start = Callable()
	app._player_continue_staged = false
	app._exit_after_staged_continue = false
	app.run_start.discard_player_start_room()
	app._player_start_presentation_stage = -1
	app._player_start_finished = Callable()
	app._pending_player_map_travel.clear()
	app._player_map_travel_staged = false
	app._exit_after_staged_map_travel = false
	if app._player_map_travel_thread != null:
		app._player_map_travel_thread.wait_to_finish()
		app._player_map_travel_thread = null
	app._player_map_travel_completion = Callable()
	if app._player_start_content_thread != null:
		app._player_start_content_thread.wait_to_finish()
		app._player_start_content_thread = null
	if app.script_prewarm_thread != null:
		if app.script_prewarm_thread.is_started():
			app.script_prewarm_thread.wait_to_finish()
		app.script_prewarm_thread = null
	script_prewarm_active_path = ""
	run_ui_script_prewarm_requests.clear()
	app.game_module_script_prewarm_requests.clear()
	app.run_ui_script_prewarm_results.clear()
	app.script_prewarm_terminal_results.clear()


func queue_script_prewarm_request(requests: Dictionary, script_path: String) -> void:
	if app.script_prewarm_stopping or script_path.is_empty() or app.script_prewarm_terminal_results.has(script_path):
		return
	requests[script_path] = true


func _next_script_prewarm_path() -> String:
	if not run_ui_script_prewarm_requests.is_empty():
		return str(run_ui_script_prewarm_requests.keys()[0])
	if not app.game_module_script_prewarm_requests.is_empty():
		return str(app.game_module_script_prewarm_requests.keys()[0])
	return ""


func start_next_script_prewarm_worker() -> void:
	if app.script_prewarm_stopping or app._crt_launch_waiting_for_prewarm or app.script_prewarm_thread != null:
		return
	var script_path := _next_script_prewarm_path()
	if script_path.is_empty():
		return
	script_prewarm_active_path = script_path
	app.script_prewarm_thread = Thread.new()
	var start_error := app.script_prewarm_thread.start(
		Callable(app, "_load_script_prewarm_path_on_worker").bind(script_path),
		Thread.PRIORITY_LOW
	)
	if start_error == OK:
		return
	app.script_prewarm_thread = null
	script_prewarm_active_path = ""
	load_and_publish_script_prewarm_path(script_path)


func poll_script_prewarm_worker() -> void:
	if app.script_prewarm_stopping:
		return
	if OS.has_feature("web") and OS.has_feature("nothreads"):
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
	var script_path := script_prewarm_active_path
	var loaded_resource: Variant = null
	if app.script_prewarm_thread.is_started():
		loaded_resource = app.script_prewarm_thread.wait_to_finish()
	app.script_prewarm_thread = null
	script_prewarm_active_path = ""
	_publish_script_prewarm_result(script_path, loaded_resource)


func _publish_script_prewarm_result(script_path: String, loaded_resource: Variant) -> void:
	var publish_run_ui := run_ui_script_prewarm_requests.has(script_path)
	var publish_game_module := app.game_module_script_prewarm_requests.has(script_path)
	var loaded_script := loaded_resource as Script
	app.script_prewarm_terminal_results[script_path] = loaded_script
	run_ui_script_prewarm_requests.erase(script_path)
	app.game_module_script_prewarm_requests.erase(script_path)
	if publish_run_ui:
		app.run_ui_script_prewarm_results[script_path] = loaded_script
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
	var loaded_script: Script = app.run_ui_script_prewarm_results.get(script_path) as Script
	if loaded_script == null:
		loaded_script = app.game_module_script_cache.get(script_path) as Script
	if loaded_script == null:
		loaded_script = app.script_prewarm_terminal_results.get(script_path) as Script
	if loaded_script == null:
		loaded_script = installed_run_ui_script_for_path(script_path)
	if loaded_script == null and app.script_prewarm_terminal_results.has(script_path):
		run_ui_script_prewarm_requests.erase(script_path)
		app.game_module_script_prewarm_requests.erase(script_path)
		return null
	if loaded_script == null:
		loaded_script = ResourceLoader.load(script_path) as Script
	app.script_prewarm_terminal_results[script_path] = loaded_script
	run_ui_script_prewarm_requests.erase(script_path)
	app.game_module_script_prewarm_requests.erase(script_path)
	if publish_run_ui:
		app.run_ui_script_prewarm_results[script_path] = loaded_script
	if publish_game_module and loaded_script != null:
		cache_game_module_script(script_path, loaded_script)
	return loaded_script


func _run_ui_script_path(field_name: String) -> String:
	if field_name == "WorldMapCanvasScript" and not ClassDB.class_exists(&"Camera3D"):
		return "res://scripts/ui/world_map_canvas.gd"
	return str(FoundationMain.RUN_UI_SCRIPT_PATHS.get(field_name, ""))


func installed_run_ui_script_for_path(script_path: String) -> Script:
	for field_name_value in FoundationMain.RUN_UI_SCRIPT_PATHS.keys():
		var field_name := str(field_name_value)
		if _run_ui_script_path(field_name) != script_path:
			continue
		var installed_script := app.get(field_name) as Script
		if installed_script != null:
			return installed_script
	return null


func settle_script_prewarm_before_runtime() -> void:
	if app.script_prewarm_thread != null:
		join_active_script_prewarm_worker()
	app.game_module_script_prewarm_requests.clear()


func publish_cached_game_module_scripts_to_generator(target: RunGenerator = null) -> void:
	if target == null:
		target = app.generator
	if target == null:
		return
	for module_path_value in app.game_module_script_cache.keys():
		var module_path := str(module_path_value)
		var module_script := app.game_module_script_cache.get(module_path) as Script
		if not module_path.is_empty() and module_script != null:
			target.cache_game_module_script(module_path, module_script)


func consume_run_ui_script_prewarm_result(script_path: String) -> Variant:
	if not app.run_ui_script_prewarm_results.has(script_path):
		load_and_publish_script_prewarm_path(script_path, true)
	var loaded_resource: Variant = app.run_ui_script_prewarm_results.get(script_path)
	app.run_ui_script_prewarm_results.erase(script_path)
	return loaded_resource


func ensure_run_ui_built() -> bool:
	if app.run_ui_built:
		return true
	if not app.run_ui_build_failure_reason.is_empty():
		present_run_ui_unavailable()
		return false
	if app.screen_stack_root == null:
		_fail_run_ui_build("screen_stack_root", "the run interface root")
		return false
	while not app.run_ui_built:
		if not build_next_run_ui_stage():
			return false
	return true


func request_run_ui_script_prewarm() -> void:
	if OS.has_feature("web"):
		return
	var ordered_fields: Array = []
	for stage_index in range(15):
		for field_name_value in RUN_UI_STAGE_SCRIPT_FIELDS.get(stage_index, []):
			if not ordered_fields.has(field_name_value):
				ordered_fields.append(field_name_value)
	for field_name_value in FoundationMain.RUN_UI_SCRIPT_PATHS.keys():
		if not ordered_fields.has(field_name_value):
			ordered_fields.append(field_name_value)
	for field_name_value in ordered_fields:
		var field_name := str(field_name_value)
		var script_path := _run_ui_script_path(field_name)
		if script_path.is_empty() \
				or app.get(field_name) is Script \
				or app.run_ui_script_prewarm_results.has(script_path) \
				or app.script_prewarm_terminal_results.has(script_path) \
				or run_ui_script_prewarm_requests.has(script_path):
			continue
		queue_script_prewarm_request(run_ui_script_prewarm_requests, script_path)


func queue_current_room_game_scripts() -> void:
	if app.run_state == null:
		return
	app._game_prewarm_context_ids = FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("game_ids", []))
	app._game_prewarm_context_ids.append("scratch_tickets")
	app._request_game_module_script_prewarm()
	app._game_prewarm_context_ids = []


func cache_game_module_script(module_path: String, module_script: Script) -> void:
	app.game_module_script_cache[module_path] = module_script
	if app.generator != null:
		app.generator.cache_game_module_script(module_path, module_script)


func run_ui_stage_scripts_ready(stage_index: int) -> bool:
	poll_script_prewarm_worker()
	var stage_fields: Array = RUN_UI_STAGE_SCRIPT_FIELDS.get(stage_index, [])
	for field_name_value in stage_fields:
		var field_name := str(field_name_value)
		if app.get(field_name) is Script:
			continue
		var script_path := _run_ui_script_path(field_name)
		if not run_ui_script_prewarm_requests.has(script_path):
			continue
		if not app.run_ui_script_prewarm_results.has(script_path):
			return false
	return true


func ensure_run_ui_stage_scripts(stage_index: int) -> bool:
	var stage_fields: Array = RUN_UI_STAGE_SCRIPT_FIELDS.get(stage_index, [])
	if stage_fields.is_empty():
		return true
	var staged_scripts: Dictionary = {}
	for field_name_value in stage_fields:
		var field_name := str(field_name_value)
		if app.get(field_name) is Script:
			continue
		var script_path := _run_ui_script_path(field_name)
		if script_path.is_empty():
			_fail_run_ui_build(field_name, "an unregistered script path")
			return false
		var loaded_script: Variant = consume_run_ui_script_prewarm_result(script_path)
		if not (loaded_script is Script):
			_fail_run_ui_build(field_name, script_path)
			return false
		staged_scripts[field_name] = loaded_script
	for field_name_value in staged_scripts.keys():
		app.set(str(field_name_value), staged_scripts.get(field_name_value))
	return true


func _fail_run_ui_build(field_name: String, script_path: String) -> void:
	if app.run_ui_build_failure_reason.is_empty():
		app.run_ui_build_failure_reason = "Could not load %s from %s." % [field_name, script_path]
		push_error("Run UI build stopped: %s" % app.run_ui_build_failure_reason)
	app.run_ui_build_in_progress = false
	present_run_ui_unavailable()


func present_run_ui_unavailable() -> void:
	if app.start_status_label != null:
		app.start_status_label.text = FoundationMain.RUN_UI_UNAVAILABLE_MESSAGE
	for button in [app.new_run_button, app.continue_button, app.daily_run_button, app.replay_tutorial_button, app.run_config_start_button]:
		if button is Button:
			button.disabled = true
			button.tooltip_text = FoundationMain.RUN_UI_UNAVAILABLE_MESSAGE


func build_next_run_ui_stage() -> bool:
	if not app.run_ui_build_failure_reason.is_empty():
		present_run_ui_unavailable()
		return false
	if not ensure_run_ui_stage_scripts(app.run_ui_build_stage):
		return false
	match app.run_ui_build_stage:
		0:
			app.run_screen = Control.new()
			app.run_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
			app.run_screen.clip_contents = true
			app.run_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			app.run_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
			app.run_screen.visible = false
			app.screen_stack_root.add_child(app.run_screen)
			app._build_run_screen()
		1:
			app.scene_overlays.build_talk_dock()
		2:
			app.scene_overlays.build_run_menu_overlay()
		3:
			app.scene_overlays.build_settings_overlay()
		4:
			app.scene_overlays.build_event_choice_popup_overlay()
		5:
			app.scene_overlays.build_conclusion_animation_overlay()
		6:
			app.inventory_ui.build_run_inventory_overlay()
		7:
			app.meta_items.build_meta_item_interaction_overlay()
		8:
			app.inventory_ui.build_run_journal_overlay()
		9:
			app.travel_transition.build_travel_transition_overlay()
		10:
			app.scene_overlays.build_world_map_overlay()
		11:
			app.scene_overlays.build_item_found_popup()
		12:
			app.scene_overlays.build_coach_overlay()
		_:
			app.run_ui_built = true
			app.run_ui_build_in_progress = false
			app.ui_style.apply_accessibility()
			return true
	app.run_ui_build_stage += 1
	return true
