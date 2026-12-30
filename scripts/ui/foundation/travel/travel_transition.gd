extends RefCounted

const PixelSceneCanvasScript := preload("res://scripts/ui/pixel_scene_canvas.gd")

var app: FoundationMain
var _travel_run_screen_covered := false
var _travel_run_screen_modulate := Color.WHITE
var travel_presentation_return_focus: WeakRef
var travel_transition_panel: PanelContainer
var travel_transition_title_label: Label
var travel_transition_body_label: Label


func _init(scene: FoundationMain) -> void:
	app = scene


func show_travel_transition(target_id: String, target_label: String, detail: String = "") -> void:
	app.travel_transition_active = true
	app.travel_transition_target_id = target_id
	app.travel_transition_target_label = target_label
	update_travel_transition("Traveling to %s" % target_label, detail)
	if app.travel_transition_overlay != null:
		app.travel_transition_overlay.visible = true
		app.travel_transition_overlay.move_to_front()


func update_travel_transition(title: String, detail: String = "") -> void:
	if travel_transition_title_label != null:
		travel_transition_title_label.text = title
	if travel_transition_body_label != null:
		travel_transition_body_label.text = detail if not detail.strip_edges().is_empty() else "Building the next room..."


func should_use_atomic_web_travel_transition() -> bool:
	return app.travel_transition_force_web_runtime_for_test or OS.has_feature("web") or OS.get_name() == "Web"


func build_travel_cinematic_overlay() -> void:
	if app.travel_cinematic_overlay != null:
		return
	app.travel_cinematic_overlay = app.TravelCinematicOverlayScript.new()
	app.travel_cinematic_overlay.name = "TravelCinematic"
	app.travel_cinematic_overlay.focus_scope = app.modal_focus_scope
	app.travel_cinematic_overlay.completion_ready = app._travel_destination_preparation_ready_for_acknowledgement
	app.travel_cinematic_overlay.preparing_audio = _preparing_arrival_audio
	app.add_child(app.travel_cinematic_overlay)
	app.travel_cinematic_overlay.visibility_changed.connect(_sync_travel_run_screen_cover)
	app.travel_cinematic_overlay.completed.connect(_on_travel_presentation_completed)


func _preparing_arrival_audio() -> bool:
	return is_instance_valid(app.procedural_music_player) and app.procedural_music_player.preparing_web_music_this_frame()


func _sync_travel_run_screen_cover() -> void:
	if not is_instance_valid(app.run_screen):
		return
	var covered := app.travel_cinematic_overlay.is_visible_in_tree()
	if covered == _travel_run_screen_covered:
		return
	_travel_run_screen_covered = covered
	sync_room_paint_cover()
	if covered:
		_travel_run_screen_modulate = app.run_screen.modulate
		var transparent := _travel_run_screen_modulate
		transparent.a = 0.0
		app.run_screen.modulate = transparent
	else:
		app.run_screen.modulate = _travel_run_screen_modulate


func sync_room_paint_cover() -> void:
	if not is_instance_valid(app.environment_canvas):
		return
	var city_map_open := app.input_policy.world_map_overlay_is_visible() and app.run_state != null and app.run_state.has_world_map()
	app.environment_canvas.set_room_paint_cover(_travel_run_screen_covered, city_map_open)


func queue_departure_art(quote: Dictionary) -> void:
	if quote.is_empty():
		return
	build_travel_cinematic_overlay()
	app.travel_cinematic_overlay.queue_departure_art(quote)


func departure_art_ready(quote: Dictionary) -> bool:
	return quote.is_empty() or not is_instance_valid(app.travel_cinematic_overlay) or app.travel_cinematic_overlay.poll_departure_art()


func begin_quoted_map_departure(quote: Dictionary) -> void:
	if quote.is_empty():
		return
	build_travel_cinematic_overlay()
	var contrast := app.user_settings != null and app.user_settings.high_contrast
	var text_scale := app.user_settings.text_scale() * app.user_settings.ui_scale if app.user_settings != null else 1.0
	var appearance := FoundationMain.CharacterAppearanceSnapshotScript.from_run(app.run_state, app.library)
	app.travel_cinematic_overlay.city_map = app.world_map_nodes_layer
	app.travel_cinematic_overlay.present_departure(quote, contrast, text_scale, appearance)


func cancel_quoted_map_departure() -> void:
	if is_instance_valid(app.travel_cinematic_overlay) and app.travel_cinematic_overlay.departure_pending():
		app.travel_cinematic_overlay.cancel()


func begin_travel_presentation(receipt: Dictionary, receipt_only: bool = false) -> bool:
	if app.run_state == null or app.run_state.is_terminal() or not bool(receipt.get("receipt_pending", false)):
		return false
	if receipt.is_empty() or not app.is_inside_tree():
		return false
	build_travel_cinematic_overlay()
	var focus := app.get_viewport().gui_get_focus_owner()
	travel_presentation_return_focus = weakref(focus) if focus != null else null
	app.travel_presentation_active = true
	app.travel_presentation_journey_id = str(receipt.get("journey_id", ""))
	queue_arrival_preparation(app.travel_presentation_journey_id)
	if app.talk_dock != null:
		app.talk_dock.visible = false
	if app.coach_overlay != null:
		app.coach_overlay.set_presentation_suspended(true)
	var reduced := app.user_settings != null and app.user_settings.reduce_motion
	var contrast := app.user_settings != null and app.user_settings.high_contrast
	var text_scale := app.user_settings.text_scale() * app.user_settings.ui_scale if app.user_settings != null else 1.0
	app.travel_cinematic_overlay.city_map = app.world_map_nodes_layer
	var presentation_receipt := receipt.duplicate(true)
	var matches_arrival := str(receipt.get("effective_destination_environment_id", "")) == str(app.run_state.current_environment.get("id", "")) \
		and str(receipt.get("effective_destination_node_id", "")) == app.run_state.current_world_node_id() \
		and int(receipt.get("travel_count", -1)) == app.run_state.environment_travel_count()
	if not matches_arrival:
		presentation_receipt["presentation_key"] = "static_receipt"
		presentation_receipt["arrival_context_current"] = false
	if receipt_only or not matches_arrival or not app.travel_cinematic_overlay.confirm_departure(presentation_receipt):
		var player_appearance := FoundationMain.CharacterAppearanceSnapshotScript.from_run(app.run_state, app.library)
		app.travel_cinematic_overlay.present(presentation_receipt, reduced, contrast, text_scale, receipt_only or not matches_arrival, player_appearance)
	app.input_policy.sync_simulation_pause_owners()
	return true


func _on_travel_presentation_completed(journey_id: String) -> void:
	if not app.travel_presentation_active or journey_id != app.travel_presentation_journey_id:
		return
	if not bool(app.travel_destination_preparation.get("requested", false)):
		app._refresh()
	for _stage in range(16 + app.library.games.size()):
		if not app.room_catalog.travel_destination_preparation_is_current() or bool(app.travel_destination_preparation.get("ready", false)):
			break
		advance_travel_destination_preparation(true)
	app.travel_destination_reuse_on_refresh = app.room_catalog.travel_destination_preparation_is_current() \
		and bool(app.travel_destination_preparation.get("ready", false))
	if app.run_state != null and app.run_state.acknowledge_travel_journey_receipt(journey_id):
		app.autosaves.save_run("Journey receipt saved.")
	app.travel_presentation_active = false
	app.travel_presentation_journey_id = ""
	if app.coach_overlay != null:
		app.coach_overlay.set_presentation_suspended(false)
	app.input_policy.sync_simulation_pause_owners()
	app.room_catalog.check_published_room_once()
	if not app.talk_queue.show_next_pending_triggered_event():
		app.talk_queue.refresh_talk_dock()
	app._refresh()
	app.travel_destination_reuse_on_refresh = false
	_release_arrival_preparation_inputs()
	var focus: Variant = travel_presentation_return_focus.get_ref() if travel_presentation_return_focus != null else null
	travel_presentation_return_focus = null
	if is_instance_valid(focus) and focus is Control and focus.is_visible_in_tree() and focus.focus_mode != Control.FOCUS_NONE:
		focus.grab_focus()
	else:
		app.get_viewport().gui_release_focus()


func _discard_pending_game_source() -> void:
	# A suspended game may still own a temporary run awaiting another step.
	var pending: Dictionary = app.travel_destination_preparation.get("game_source_preparation", {})
	if pending.has("discard"):
		pending.discard.call()


func cancel_travel_presentation() -> void:
	_discard_pending_game_source()
	app.travel_destination_preparation = {}
	app.travel_destination_reuse_on_refresh = false
	app.travel_presentation_active = false
	app.travel_presentation_journey_id = ""
	travel_presentation_return_focus = null
	if is_instance_valid(app.travel_cinematic_overlay):
		app.travel_cinematic_overlay.cancel()
	if is_instance_valid(app.coach_overlay):
		app.coach_overlay.set_presentation_suspended(false)
	if app.is_inside_tree():
		app.input_policy.sync_simulation_pause_owners()


func queue_arrival_preparation(journey_id: String, local_transition: bool = false) -> void:
	_discard_pending_game_source()
	app.travel_destination_preparation = {
		"run": app.run_state, "environment": app.run_state.current_environment,
		"journey_id": journey_id, "local_transition": local_transition,
		"stage": 0, "requested": false, "ready": false, "start_frame": Engine.get_process_frames(),
		"next_frame": Engine.get_process_frames() + 2, "stages": [],
		"started_usec": Time.get_ticks_usec(), "snapshot": {}, "signature": PackedByteArray(), "canvas_publications": 0,
	}


func _release_arrival_preparation_inputs() -> void:
	for key in ["run", "environment", "snapshot", "signature", "catalog_inputs", "catalog_records", "game_source_preparation", "room_art_paths", "room_art"]:
		app.travel_destination_preparation.erase(key)


func advance_travel_destination_preparation(drain: bool = false) -> void:
	if not app.room_catalog.travel_destination_preparation_is_current() \
			or not bool(app.travel_destination_preparation.get("requested", false)) \
			or bool(app.travel_destination_preparation.get("ready", false)):
		return
	if not drain and Engine.get_process_frames() < int(app.travel_destination_preparation["next_frame"]):
		return
	var stage := int(app.travel_destination_preparation["stage"])
	var started := Time.get_ticks_usec()
	var label := ""
	var next_stage := stage + 1
	match stage:
		0:
			label = "room_authority"
			app.travel_destination_preparation.erase("catalog_inputs")
			if not FoundationMain.FoundationScreenBuilderScript.ensure_run_ui_built(app):
				return
			app.travel_destination_preparation["catalog_sources_ready"] = app.room_catalog.prepare_room_presentation_sources()
			app.travel_destination_preparation["game_source_index"] = 0
			if not OS.has_feature("web"):
				next_stage = 2
		1:
			label = "room_web_audio"
			_prepare_destination_web_audio()
		2:
			label = "room_game_sources"
			if bool(app.travel_destination_preparation.get("catalog_sources_ready", false)):
				var game_ids := FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("game_ids", []))
				var index := int(app.travel_destination_preparation["game_source_index"])
				if index < game_ids.size():
					var game_id := str(game_ids[index])
					label = "room_game_source:%s" % game_id
					var preparation := app.room_catalog.advance_arrival_game_source(game_id)
					if preparation.has("candidate"):
						app.travel_destination_preparation["game_source_preparation"] = preparation
						next_stage = stage
					else:
						app.travel_destination_preparation.erase("game_source_preparation")
						var ready := app.room_catalog.accept_room_game_source_preparation(preparation)
						app.travel_destination_preparation["catalog_sources_ready"] = ready
						app.travel_destination_preparation["game_source_index"] = index + 1
						if ready and index + 1 < game_ids.size():
							next_stage = stage
		3:
			label = "room_catalog_sources"
			if bool(app.travel_destination_preparation.get("catalog_sources_ready", false)) and not drain \
					and should_use_atomic_web_travel_transition() and not app.travel_destination_preparation.has("catalog_inputs"):
				# Populate the normal route cache before gathering the room's
				# actions. The catalog still validates it against the live state.
				label = "room_travel_choices"
				app._with_presentation_reads(app._travel_choice_view_list)
				app.travel_destination_preparation["catalog_inputs"] = {}
				next_stage = stage
			elif bool(app.travel_destination_preparation.get("catalog_sources_ready", false)):
				var inputs: Dictionary = app.travel_destination_preparation.get_or_add("catalog_inputs", {})
				var advance: Callable = app.EnvironmentInteractionControllerScript.advance_catalog_inputs.bind(app, inputs)
				while not app._with_presentation_reads(advance):
					if not drain and should_use_atomic_web_travel_transition():
						next_stage = stage
						break
		4:
			label = "room_catalog_projection"
			if app.travel_destination_preparation.has("catalog_inputs"):
				var records: Array = app.EnvironmentInteractionControllerScript.finish_room_catalog_at_boundary(app, app.travel_destination_preparation["catalog_inputs"])
				records = app.EnvironmentInteractionViewModelScript.deduplicated_scenario_instruction_records(records)
				app.room_catalog.install_room_catalog(records)
				app.travel_destination_preparation.erase("catalog_inputs")
				app.travel_destination_preparation["catalog_records"] = records
		5:
			label = "room_character_offers"
			if app.travel_destination_preparation.has("catalog_records"):
				app.EnvironmentInteractionControllerScript.prepare_character_offers_at_boundary(app, app.travel_destination_preparation["catalog_records"])
				app.travel_destination_preparation.erase("catalog_records")
		6:
			label = "environment_header"
			app._render_prepared_environment_header()
		7:
			label = "environment_details"
			app._render_prepared_environment_details()
		8:
			label = "environment_model"
			app.travel_destination_preparation["snapshot"] = app._with_presentation_reads(app._environment_view_snapshot)
			app.travel_destination_preparation["signature"] = app.room_catalog.environment_snapshot_signature()
			if should_use_atomic_web_travel_transition() and not drain:
				app.travel_destination_preparation["room_art_paths"] = _arrival_room_art_paths(app.travel_destination_preparation["snapshot"])
				app.travel_destination_preparation["room_art"] = []
		9:
			if not drain and _preload_arrival_room_texture():
				label = "room_art"
				next_stage = stage
			else:
				if app.travel_destination_preparation["signature"] != app.room_catalog.environment_snapshot_signature():
					app.travel_destination_preparation["stage"] = 0
					app.travel_destination_preparation["snapshot"] = {}
					app.travel_destination_preparation["signature"] = PackedByteArray()
					app.travel_destination_preparation.erase("room_art_paths")
					app.travel_destination_preparation.erase("room_art")
					return
				label = "canvas_publication"
				app.room_catalog.render_foundation_snapshots(app.travel_destination_preparation["snapshot"])
				app.travel_destination_preparation["snapshot"] = {}
		10:
			label = "overlays_and_music"
			app._render_prepared_environment_overlays()
		11:
			label = "publication_check"
			app.travel_destination_preparation["ready"] = true
			app.travel_destination_preparation["ready_frame"] = Engine.get_process_frames()
			app.travel_destination_preparation["ready_ms"] = float(Time.get_ticks_usec() - int(app.travel_destination_preparation["started_usec"])) / 1000.0
			app.room_catalog.check_published_room_once()
			app.room_catalog.refresh_room_recovery_map_control()
			app.room_catalog.refresh_crew_room_recovery_control()
	app.travel_destination_preparation["stages"].append({"name":label,
		"frame":Engine.get_process_frames(), "duration_ms":float(Time.get_ticks_usec() - started) / 1000.0,
		"drained":drain})
	app.travel_destination_preparation["stage"] = next_stage
	app.travel_destination_preparation["next_frame"] = Engine.get_process_frames() + 1
	if stage == 11:
		if bool(app.travel_destination_preparation.get("local_transition", false)):
			app._hide_travel_transition()
			app._finish_run_refresh_controls()
			_release_arrival_preparation_inputs()
		elif is_instance_valid(app.travel_cinematic_overlay):
			app.travel_cinematic_overlay.call_deferred("release_prepared_arrival")


func _arrival_room_art_paths(snapshot: Dictionary) -> Array[String]:
	var paths: Array[String] = []
	for record: Dictionary in snapshot.get("interactable_objects", []):
		if not bool(record.get("visible", true)) or str(record.get("presentation_mode", "room")) == "overflow":
			continue
		var path := str(record.get("asset_path", "")).strip_edges()
		if not path.is_empty() and not paths.has(path) and ResourceLoader.exists(path, "Texture2D"):
			paths.append(path)
			if paths.size() >= PixelSceneCanvasScript.ITEM_ICON_TEXTURE_CACHE_LIMIT:
				break
	return paths


func _preload_arrival_room_texture() -> bool:
	if not app.travel_destination_preparation.has("room_art_paths"):
		return false
	var paths: Array[String] = app.travel_destination_preparation["room_art_paths"]
	while not paths.is_empty():
		var path: String = paths.pop_front()
		var cached := ResourceLoader.has_cached(path)
		app.travel_destination_preparation["room_art"].append(ResourceLoader.load(path, "Texture2D"))
		if not cached:
			return true
	return false


func _prepare_destination_web_audio() -> void:
	if not OS.has_feature("web"):
		return
	app.game_audio.ensure_music()
	app.game_audio.ensure_run_music_arrangement_state()
	app.procedural_music_player.prepare_travel_music_bed(app.run_state.current_environment, app.run_state.suspicion_level(), app.game_audio.music_fx_state_snapshot())
	app.game_audio.ensure_environment_sfx_player()
	if app.environment_sfx_player != null:
		app.environment_sfx_player.call("prepare_travel_audio", [], true, app._environment_audio_authority)
	if app.game_surface_canvas != null:
		app.game_surface_canvas.call("prepare_travel_audio", FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("game_ids", [])))


func build_travel_transition_overlay() -> void:
	app.travel_transition_overlay = Control.new()
	app.travel_transition_overlay.visible = false
	app.travel_transition_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.travel_transition_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	app.add_child(app.travel_transition_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.52)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	app.travel_transition_overlay.add_child(dim)

	travel_transition_panel = app._panel_container(Color("#050611", 0.96), VisualStyle.CYAN)
	travel_transition_panel.custom_minimum_size = Vector2(420, 118)
	travel_transition_panel.anchor_left = 0.5
	travel_transition_panel.anchor_top = 0.5
	travel_transition_panel.anchor_right = 0.5
	travel_transition_panel.anchor_bottom = 0.5
	travel_transition_panel.offset_left = -210
	travel_transition_panel.offset_top = -59
	travel_transition_panel.offset_right = 210
	travel_transition_panel.offset_bottom = 59
	app.travel_transition_overlay.add_child(travel_transition_panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	travel_transition_panel.add_child(stack)
	build_travel_cinematic_overlay()

	travel_transition_title_label = app._label("Traveling", 20)
	travel_transition_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	app._set_control_font_color(travel_transition_title_label, VisualStyle.YELLOW)
	stack.add_child(travel_transition_title_label)

	travel_transition_body_label = app._label("", 14)
	travel_transition_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	travel_transition_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	app._set_control_font_color(travel_transition_body_label, VisualStyle.CYAN)
	stack.add_child(travel_transition_body_label)

	var pulse := app._label("Preparing the next room...", 12)
	pulse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	app._set_control_font_color(pulse, VisualStyle.SOFT)
	stack.add_child(pulse)
