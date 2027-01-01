extends RefCounted

const TUTORIAL_GRAND_TABLE_LESSON_ID := "tutorial_enter_grand_table"
const TUTORIAL_GRAND_TABLE_OBJECT_ID := "game:blackjack"
const TUTORIAL_CORNER_STORE_PURCHASE_LESSON_IDS := ["tutorial_buy_store_item", "tutorial_buy_remaining_store_item"]
const TUTORIAL_META_HOME_CONTAINER_ANCHOR_ID := "tutorial:meta_home_card_container"

var app: FoundationMain
var game_coach_refresh_scheduled := false
var game_coach_refresh_delay_frames := 0
var game_coach_transition_wait_frames := 0
var game_coach_refresh_phase := 0
var deferred_coach_refresh_generation_counter := 0
var tutorial_action_resume_generation_counter := 0
var tutorial_guardrail_dialogue_reconcile_active := false


func _init(scene: FoundationMain) -> void:
	app = scene


func sync_coach_panel_for_talk_dock() -> void:
	if app.coach_overlay == null:
		return
	var active: bool = app.talk_dock != null and app.talk_dock.conversation_active
	var tutorial: bool = active and app.input_policy.talk_entry_is_pal_tutorial_dialogue(app.talk_dock.entry)
	var suppressed: bool = (active and not tutorial) \
		or app.input_policy.tutorial_talk_suspended_by_modal() \
		or app.input_policy.run_journal_popup_is_visible() \
		or app.input_policy.blocking_decision_popup_is_visible()
	app.coach_overlay.set_panel_suppressed(suppressed)
	if tutorial and not suppressed and app.talk_dock.visible:
		app.talk_dock.move_to_front()


func apply_talk_dock_environment_reserve(after_map_layout := false) -> void:
	var reserved_rect := current_talk_dock_environment_reserved_rect()
	if app.environment_canvas != null:
		if app.environment_canvas.set_reserved_overlay_rect(reserved_rect):
			app.interactable_object_catalog_cache_valid = false
			app.interactable_object_view_cache_valid = false
	if app.world_map_overlay_controller != null:
		if app.input_policy.world_map_overlay_is_visible():
			# A camera update already placed the card and its coach anchor.
			# Only repeat that work if the dock moved out of their way.
			if after_map_layout and app.world_map_overlay_controller.button_layout_size.x >= 0.0 \
					and app.modal_focus_scope != null and app.modal_focus_scope.call("active_root") == app.world_map_overlay \
					and app.world_map_overlay_controller.reserved_overlay_global_rect == app.city_travel.map_talk_dock_rect():
				return
			# Once the pin buttons are bound, the popup uses their order.
			# Only a pending rebuild needs to look up the current stops.
			var snapshot := app.world_map_layout_snapshot
			if app.world_map_overlay_controller.button_layout_size.x < 0.0:
				snapshot = app.FoundationTravelViewModelScript.world_map_snapshot(app, true)
			app.city_travel.position_world_map_detail_popup(snapshot)
			sync_coach_world_map_anchor_geometry(false)


func current_talk_dock_environment_reserved_rect() -> Rect2:
	if app.talk_dock == null or app.environment_canvas == null or not app.environment_canvas.visible:
		return Rect2()
	if not app.talk_dock.visible:
		return Rect2()
	return app.talk_dock.environment_reserved_global_rect()


func sync_coach_game_surface_anchor_geometry() -> void:
	if app.coach_overlay == null or app.game_surface_canvas == null or app.current_screen != FoundationMain.SCREEN_GAME:
		return
	var anchor_kind: String = app.coach_overlay.active_anchor_kind()
	if anchor_kind != "surface_action":
		return
	var anchor_id: String = app.coach_overlay.active_anchor_id()
	if anchor_id.is_empty():
		return
	var game_coach_state: Dictionary = app.current_game.coach_state(app.run_state, app.run_state.current_environment, app._current_game_surface_ui_state()) if app.current_game != null and app.run_state != null else {}
	app.coach_overlay.update_active_anchor_context(_coach_anchor_rects(game_coach_state), game_coach_state)
	var rendered_rect := _coach_live_game_surface_anchor_rect(anchor_id)
	if not rendered_rect.has_area():
		return
	app.coach_overlay.update_active_anchor_rect(anchor_kind, anchor_id, rendered_rect)
	sync_coach_focus_visibility()
	sync_talk_dock_coach_avoid_rect()


func _coach_live_game_surface_anchor_rect(anchor_id: String) -> Rect2:
	var rendered_rect: Rect2 = app.game_surface_canvas.global_rect_for_surface_action(anchor_id)
	if rendered_rect.has_area() or app.current_game == null or app.run_state == null:
		return rendered_rect
	var game_coach_state: Dictionary = app.current_game.coach_state(app.run_state, app.run_state.current_environment, app._current_game_surface_ui_state())
	for alias_value in game_coach_state.get("surface_action_anchors", []):
		if typeof(alias_value) != TYPE_DICTIONARY:
			continue
		var alias: Dictionary = alias_value
		if str(alias.get("id", "")).strip_edges() != anchor_id:
			continue
		return app.game_surface_canvas.global_rect_for_surface_action(
			str(alias.get("action", "")).strip_edges(),
			int(alias.get("index", -1))
		)
	return Rect2()


func sync_coach_environment_anchor_geometry() -> void:
	if app.coach_overlay == null or app.environment_canvas == null:
		return
	var anchor_kind: String = app.coach_overlay.active_anchor_kind()
	if anchor_kind != "interactable_object":
		return
	var anchor_id: String = app.coach_overlay.active_anchor_id()
	if anchor_id.is_empty():
		return
	var rendered_rect := app.environment_canvas.global_rect_for_selected_object_action(anchor_id)
	if not rendered_rect.has_area():
		rendered_rect = app.environment_canvas.global_rect_for_object(anchor_id)
	app.coach_overlay.update_active_anchor_rect(anchor_kind, anchor_id, rendered_rect)
	sync_coach_focus_visibility()
	sync_talk_dock_coach_avoid_rect()


func on_reset_coach_tips_requested() -> void:
	if app._crt_practice_active():
		return
	if app.profile_inventory == null:
		return
	app.profile_inventory.reset_tips()
	app.store_saves.save(app.profile_inventory, "Coach tips")
	if app.coach_overlay != null:
		app.coach_overlay.reset_seen()


func on_coach_lesson_seen(lesson_id: String) -> void:
	if app._crt_practice_active():
		return
	if app.library != null and FoundationMain.TutorialFlowScript.lesson_is_tutorial(lesson_id, app.library.tutorial_lessons):
		return
	if app.profile_inventory == null or not app.profile_inventory.mark_tip_seen(lesson_id):
		return
	app.store_saves.save(app.profile_inventory, "Coach progress")


func on_coach_lesson_completed(lesson_id: String) -> void:
	if app._crt_practice_active():
		return
	if app.run_state == null or app.library == null or not FoundationMain.TutorialFlowScript.lesson_is_tutorial(lesson_id, app.library.tutorial_lessons):
		return
	var completed: Dictionary = app.run_state.narrative_flags.get("tutorial_lessons_completed", {}) if typeof(app.run_state.narrative_flags.get("tutorial_lessons_completed", {})) == TYPE_DICTIONARY else {}
	completed[lesson_id] = true
	app.run_state.narrative_flags["tutorial_lessons_completed"] = completed
	if lesson_id == "tutorial_buy_remaining_store_item":
		for action_id_value in FoundationMain.TutorialFlowScript.lesson_allowed_action_ids(lesson_id, app.library.tutorial_lessons):
			var action_id := str(action_id_value)
			if action_id.begins_with("item:"):
				consume_recorded_tutorial_action(action_id)
	tutorial_action_resume_generation_counter += 1
	app.tutorial_action_resume_active_generation = tutorial_action_resume_generation_counter
	app.call_deferred("_resume_after_completed_tutorial_action", lesson_id, app.tutorial_action_resume_active_generation)


func resume_after_completed_tutorial_action(lesson_id: String, expected_generation: int) -> void:
	if expected_generation != app.tutorial_action_resume_active_generation:
		return
	var selected_before_boundary := app.selected_object_id
	advance_completed_tutorial_action_dialogue(lesson_id)
	if lesson_id == FoundationMain.TUTORIAL_META_HOME_CARD_LESSON_ID and app._is_meta_session():
		app.run_state.narrative_flags["tutorial_meta_home_handoff_completed"] = true
		app.run_state.challenge_config["tutorial"] = false
	refresh_at_boundary()
	if expected_generation != app.tutorial_action_resume_active_generation:
		return
	_reconcile_focus_after_dependent_tutorial_target(selected_before_boundary)
	sync_coach_environment_anchor_geometry()


func _reconcile_focus_after_dependent_tutorial_target(selected_before_boundary: String) -> void:
	if app.library == null or app.coach_overlay == null:
		return
	var active_lesson_id: String = app.coach_overlay.active_lesson_id()
	if active_lesson_id.is_empty():
		return
	var lesson := app.library.tutorial_lesson(active_lesson_id)
	var anchor: Dictionary = app.CoachViewModelScript.resolved_anchor(lesson, context_snapshot())
	if str(anchor.get("kind", "")) != "interactable_object":
		return
	var target_object_id := str(anchor.get("id", "")).strip_edges()
	if target_object_id.is_empty():
		return
	if target_object_id != selected_before_boundary:
		if not selected_before_boundary.is_empty() and app.selected_object_id == selected_before_boundary:
			app.room_catalog.clear_interaction_focus(false)
		return
	var gating: Dictionary = lesson.get("gating", {}) if typeof(lesson.get("gating", {})) == TYPE_DICTIONARY else {}
	var allowed_actions := FoundationMain.JsonCoerceScript._raw_string_array(gating.get("allowed_action_ids", []))
	if app.selected_object_id != target_object_id \
			and allowed_actions.has(target_object_id) \
			and not app._interactable_object(target_object_id).is_empty():
		app.room_catalog.focus_interactable_object(target_object_id)


func advance_completed_tutorial_action_dialogue(lesson_id: String) -> void:
	if app.run_state == null or app.library == null or not app.run_state.is_tutorial_run():
		return
	var clean_lesson_id := lesson_id.strip_edges()
	if clean_lesson_id.is_empty():
		return
	var event_id := "tutorial_guide:%s" % clean_lesson_id
	var entry := app.run_state.pending_talk_event(event_id)
	if entry.is_empty():
		return
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	if str(context.get("tutorial_lesson_id", "")).strip_edges() != clean_lesson_id:
		return
	var choice: Dictionary = app.conversations.tutorial_acknowledgement(entry)
	var choice_id := str(choice.get("id", "")).strip_edges()
	if choice_id.is_empty():
		return
	var option_choice := app._event_choice(app.conversations.dialogue_option_for_entry(entry), choice_id)
	if option_choice.is_empty() or not bool(option_choice.get("enabled", true)):
		return
	app.conversations.resolve_dialogue_choice(entry, choice_id)


func on_coach_dialogue_requested(lesson_id: String, dialogue_id: String, dialogue_node: String) -> void:
	if app.run_state == null or not app.run_state.is_tutorial_run() or dialogue_id.is_empty():
		return
	var lesson := app.library.tutorial_lesson(lesson_id) if app.library != null else {}
	var anchor: Dictionary = app.CoachViewModelScript.resolved_anchor(lesson, context_snapshot())
	var target_object_id := str(anchor.get("id", "")).strip_edges()
	if str(anchor.get("kind", "")) == "interactable_object" and not app.selected_object_id.is_empty() and app.selected_object_id != target_object_id:
		app.room_catalog.clear_interaction_focus(false)
	var event_id := "tutorial_guide:%s" % lesson_id
	if not app.run_state.pending_talk_event(event_id).is_empty():
		app.talk_queue.refresh_talk_dock()
		return
	app.conversations.start_dialogue(dialogue_id, {
		"event_id": event_id,
		"source": "tutorial_guide",
		"source_object_id": "guide:%s" % lesson_id,
		"start_node": dialogue_node,
		"tutorial_lesson_id": lesson_id,
	})


func configure_coach_for_run() -> void:
	if app.coach_overlay == null:
		return
	app.coach_overlay.set_lessons(app.library.tutorial_lessons if app.library != null else [])
	app.coach_overlay.restore_seen(app.profile_inventory.tips_seen if app.profile_inventory != null else {})
	app.coach_overlay.set_tips_enabled(app.user_settings == null or app.user_settings.coach_tips_enabled)
	if app.run_state != null and app.run_state.is_tutorial_run():
		var completed: Dictionary = app.run_state.narrative_flags.get("tutorial_lessons_completed", {}) if typeof(app.run_state.narrative_flags.get("tutorial_lessons_completed", {})) == TYPE_DICTIONARY else {}
		app.coach_overlay.begin_tutorial_run(completed)


func sync_coach_world_map_anchor_geometry(sync_talk_dock: bool = true) -> void:
	if app.coach_overlay == null or app.world_map_overlay_controller == null or not app.input_policy.world_map_overlay_is_visible():
		return
	if app.coach_overlay.active_anchor_kind() != "hud_element":
		return
	var anchor_id: String = app.coach_overlay.active_anchor_id()
	if not anchor_id.begins_with("travel:"):
		return
	var node_id: String = anchor_id.trim_prefix("travel:")
	var selected_node_id := app.selected_world_map_node_id.strip_edges()
	if not selected_node_id.is_empty():
		var coach_snapshot: Dictionary = app.coach_overlay.current_snapshot()
		var allowed_actions: Array = coach_snapshot.get("allowed_action_ids", []) if typeof(coach_snapshot.get("allowed_action_ids", [])) == TYPE_ARRAY else []
		if allowed_actions.has("travel:%s" % selected_node_id):
			node_id = selected_node_id
	app.coach_overlay.update_active_anchor_rect("hud_element", anchor_id, app.world_map_overlay_controller.global_rect_for_node(node_id))
	sync_coach_focus_visibility()
	if sync_talk_dock:
		sync_talk_dock_coach_avoid_rect(not selected_node_id.is_empty() and not app._world_map_detail_pending)


func schedule_game_coach_refresh_after_draw() -> void:
	if game_coach_refresh_scheduled:
		return
	game_coach_refresh_scheduled = true
	game_coach_refresh_delay_frames = 2
	game_coach_transition_wait_frames = 0
	game_coach_refresh_phase = 0


func advance_game_coach_refresh_after_draw() -> void:
	if not game_coach_refresh_scheduled:
		return
	if game_coach_refresh_delay_frames > 0:
		game_coach_refresh_delay_frames -= 1
		return
	if app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null:
		_reset_game_coach_refresh_after_draw()
		return
	if game_coach_refresh_phase == 0:
		var transition_active: bool = app.game_surface_canvas != null and app.game_surface_canvas.surface_transition_animation_active()
		if not transition_active:
			refresh_at_boundary()
			app.talk_queue.refresh_talk_dock()
		else:
			game_coach_refresh_phase = 1
			return
	elif game_coach_refresh_phase == 1:
		if app.game_surface_canvas != null \
				and app.game_surface_canvas.surface_transition_animation_active() \
				and game_coach_transition_wait_frames < 180:
			game_coach_transition_wait_frames += 1
			return
		game_coach_refresh_phase = 2
		game_coach_refresh_delay_frames = 1
		return
	_reset_game_coach_refresh_after_draw()
	if app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null:
		return
	refresh_at_boundary(true)
	app.talk_queue.refresh_talk_dock()


func _reset_game_coach_refresh_after_draw() -> void:
	game_coach_refresh_scheduled = false
	game_coach_refresh_delay_frames = 0
	game_coach_transition_wait_frames = 0
	game_coach_refresh_phase = 0


func defer_boundary_refresh() -> void:
	deferred_coach_refresh_generation_counter += 1
	app.deferred_coach_refresh_active_generation = deferred_coach_refresh_generation_counter
	app.call_deferred("_refresh_coach_at_boundary_if_current", app.deferred_coach_refresh_active_generation)


func refresh_at_boundary(surface_transition_wait_satisfied: bool = false) -> void:
	if app.crystal_ball_reveal != null and app.crystal_ball_reveal.is_open():
		return
	if app._crt_practice_active():
		if app.coach_overlay != null:
			app.coach_overlay.suspend()
		return
	if app.coach_overlay == null or app.run_state == null or app.current_screen == FoundationMain.SCREEN_START:
		return
	if app.travel_presentation_active:
		app.coach_overlay.set_presentation_suspended(true)
		return
	if FoundationMain.TutorialFlowScript.repair_legacy_tutorial_save(app.run_state):
		var repaired_completed: Dictionary = app.run_state.narrative_flags.get("tutorial_lessons_completed", {}) if typeof(app.run_state.narrative_flags.get("tutorial_lessons_completed", {})) == TYPE_DICTIONARY else {}
		app.coach_overlay.begin_tutorial_run(repaired_completed)
	if app._run_inventory_popup_is_visible():
		return
	if not surface_transition_wait_satisfied \
			and app.run_state.is_tutorial_run() \
			and app.current_screen == FoundationMain.SCREEN_GAME \
			and app.current_game != null \
			and app.game_surface_canvas != null \
			and app.game_surface_canvas.surface_transition_animation_active():
		schedule_game_coach_refresh_after_draw()
		return
	app.coach_overlay.evaluate_at_boundary(context_snapshot(true, true))
	_reconcile_tutorial_guardrail_dialogue()
	_focus_grand_casino_tutorial_table_lesson()
	_focus_tutorial_meta_home_card_lesson()
	_complete_preperformed_tutorial_actions()
	_focus_tutorial_corner_store_purchase_lesson()
	sync_coach_environment_anchor_geometry()
	sync_coach_game_surface_anchor_geometry()
	sync_coach_focus_visibility()
	sync_talk_dock_coach_avoid_rect()
	if app.crystal_ball_service != null:
		app.crystal_ball_service.request_refresh()


func _reconcile_tutorial_guardrail_dialogue() -> void:
	if tutorial_guardrail_dialogue_reconcile_active \
			or app.coach_overlay == null \
			or app.run_state == null \
			or not app.run_state.is_tutorial_run():
		return
	var lesson_id: String = app.coach_overlay.active_lesson_id()
	if lesson_id.is_empty() or lesson_id.begins_with("tutorial_recovery:"):
		return
	var event_id := "tutorial_guide:%s" % lesson_id
	var pending := not app.run_state.pending_talk_event(event_id).is_empty()
	tutorial_guardrail_dialogue_reconcile_active = true
	var requested: bool = app.coach_overlay.reconcile_active_dialogue(pending)
	tutorial_guardrail_dialogue_reconcile_active = false
	if requested:
		app.talk_queue.refresh_talk_dock()


func _focus_grand_casino_tutorial_table_lesson() -> void:
	if app.coach_overlay == null \
			or app.coach_overlay.active_lesson_id() != TUTORIAL_GRAND_TABLE_LESSON_ID \
			or _coach_visible_surface_screen() != FoundationMain.SCREEN_ENVIRONMENT \
			or app.selected_object_id == TUTORIAL_GRAND_TABLE_OBJECT_ID:
		return
	app.room_catalog.focus_interactable_object(TUTORIAL_GRAND_TABLE_OBJECT_ID)


func _focus_tutorial_meta_home_card_lesson() -> void:
	if app.coach_overlay == null \
			or app.coach_overlay.active_lesson_id() != FoundationMain.TUTORIAL_META_HOME_CARD_LESSON_ID \
			or not app._is_meta_session() \
			or app.selected_object_id.begins_with("home_container:"):
		return
	for object_value in app._interactable_object_view_list():
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object_id := str((object_value as Dictionary).get("object_id", ""))
		if object_id.begins_with("home_container:"):
			app.room_catalog.focus_interactable_object(object_id)
			return


func _focus_tutorial_corner_store_purchase_lesson() -> void:
	if app.coach_overlay == null \
			or not TUTORIAL_CORNER_STORE_PURCHASE_LESSON_IDS.has(app.coach_overlay.active_lesson_id()) \
			or _coach_visible_surface_screen() != FoundationMain.SCREEN_ENVIRONMENT \
			or _item_purchase_result_owns_room_focus():
		return
	var lesson := app.library.tutorial_lesson(app.coach_overlay.active_lesson_id()) if app.library != null else {}
	var anchor: Dictionary = app.CoachViewModelScript.resolved_anchor(lesson, context_snapshot())
	if str(anchor.get("kind", "")) != "interactable_object":
		return
	var target_object_id := str(anchor.get("id", "")).strip_edges()
	if target_object_id.is_empty() or target_object_id == app.selected_object_id or app._interactable_object(target_object_id).is_empty():
		return
	app.room_catalog.focus_interactable_object(target_object_id)


func _item_purchase_result_owns_room_focus() -> bool:
	return app.current_screen == FoundationMain.SCREEN_RESULT \
			and not app.pending_post_purchase_affinity_result.is_empty()


func notify_player_action(action_id: String) -> void:
	record_tutorial_action_if_authored(action_id)
	if app.coach_overlay != null and app.coach_overlay.notify_action(action_id):
		consume_recorded_tutorial_action(action_id)


func record_tutorial_action_if_authored(action_id: String) -> void:
	if app.run_state == null or app.library == null or not app.run_state.is_tutorial_run():
		return
	var clean_action_id := action_id.strip_edges()
	if clean_action_id.is_empty():
		return
	var authored := false
	var completed: Dictionary = app.run_state.narrative_flags.get("tutorial_lessons_completed", {}) if typeof(app.run_state.narrative_flags.get("tutorial_lessons_completed", {})) == TYPE_DICTIONARY else {}
	for lesson_value in app.library.tutorial_lessons:
		if typeof(lesson_value) != TYPE_DICTIONARY:
			continue
		var lesson: Dictionary = lesson_value
		if str(lesson.get("scope", "")) != "tutorial_run":
			continue
		if bool(completed.get(str(lesson.get("id", "")), false)):
			continue
		var completion: Dictionary = lesson.get("completion", {}) if typeof(lesson.get("completion", {})) == TYPE_DICTIONARY else {}
		match str(completion.get("type", "")):
			"anchored_action":
				var expected := str(completion.get("action_id", "")).strip_edges()
				if expected.is_empty():
					var anchor: Dictionary = lesson.get("anchor", {}) if typeof(lesson.get("anchor", {})) == TYPE_DICTIONARY else {}
					expected = str(anchor.get("id", "")).strip_edges()
				authored = expected == clean_action_id
			"one_of_actions":
				authored = FoundationMain.JsonCoerceScript._raw_string_array(completion.get("action_ids", [])).has(clean_action_id)
		if authored:
			break
	if not authored:
		return
	var performed: Dictionary = app.run_state.narrative_flags.get("tutorial_actions_performed", {}) if typeof(app.run_state.narrative_flags.get("tutorial_actions_performed", {})) == TYPE_DICTIONARY else {}
	performed[clean_action_id] = true
	app.run_state.narrative_flags["tutorial_actions_performed"] = performed
	var contexts: Dictionary = app.run_state.narrative_flags.get("tutorial_action_contexts", {}) if typeof(app.run_state.narrative_flags.get("tutorial_action_contexts", {})) == TYPE_DICTIONARY else {}
	contexts[clean_action_id] = {
		"environment_archetype": str(app.run_state.current_environment.get("archetype_id", "")),
		"screen": app.current_screen,
		"game_id": app.current_game.get_id() if app.current_game != null else "",
	}
	app.run_state.narrative_flags["tutorial_action_contexts"] = contexts


func consume_recorded_tutorial_action(action_id: String) -> void:
	if app.run_state == null or not app.run_state.is_tutorial_run():
		return
	var performed: Dictionary = app.run_state.narrative_flags.get("tutorial_actions_performed", {}) if typeof(app.run_state.narrative_flags.get("tutorial_actions_performed", {})) == TYPE_DICTIONARY else {}
	var clean_action_id := action_id.strip_edges()
	if clean_action_id.is_empty() or not performed.has(clean_action_id):
		return
	performed.erase(clean_action_id)
	app.run_state.narrative_flags["tutorial_actions_performed"] = performed
	var contexts: Dictionary = app.run_state.narrative_flags.get("tutorial_action_contexts", {}) if typeof(app.run_state.narrative_flags.get("tutorial_action_contexts", {})) == TYPE_DICTIONARY else {}
	contexts.erase(clean_action_id)
	app.run_state.narrative_flags["tutorial_action_contexts"] = contexts


func _complete_preperformed_tutorial_actions() -> void:
	if app.coach_overlay == null or app.run_state == null or app.library == null or not app.run_state.is_tutorial_run():
		return
	var performed: Dictionary = app.run_state.narrative_flags.get("tutorial_actions_performed", {}) if typeof(app.run_state.narrative_flags.get("tutorial_actions_performed", {})) == TYPE_DICTIONARY else {}
	if performed.is_empty():
		return
	var performed_contexts: Dictionary = app.run_state.narrative_flags.get("tutorial_action_contexts", {}) if typeof(app.run_state.narrative_flags.get("tutorial_action_contexts", {})) == TYPE_DICTIONARY else {}
	for _index in range(16):
		var lesson_id: String = app.coach_overlay.active_lesson_id()
		if lesson_id.is_empty():
			return
		var lesson := app.library.tutorial_lesson(lesson_id)
		var trigger: Dictionary = lesson.get("trigger", {}) if typeof(lesson.get("trigger", {})) == TYPE_DICTIONARY else {}
		if str(lesson.get("delivery", "coach")) == "dialogue" and not str(trigger.get("game_id", "")).strip_edges().is_empty():
			return
		var completion: Dictionary = lesson.get("completion", {}) if typeof(lesson.get("completion", {})) == TYPE_DICTIONARY else {}
		var action_ids: Array = []
		match str(completion.get("type", "")):
			"anchored_action":
				var action_id := str(completion.get("action_id", "")).strip_edges()
				if action_id.is_empty():
					var anchor: Dictionary = lesson.get("anchor", {}) if typeof(lesson.get("anchor", {})) == TYPE_DICTIONARY else {}
					action_id = str(anchor.get("id", "")).strip_edges()
				if not action_id.is_empty():
					action_ids.append(action_id)
			"one_of_actions":
				action_ids = FoundationMain.JsonCoerceScript._raw_string_array(completion.get("action_ids", []))
			_:
				return
		var matched_action := ""
		for action_id_value in action_ids:
			var candidate := str(action_id_value)
			if bool(performed.get(candidate, false)) and _recorded_tutorial_action_matches_lesson(candidate, lesson, performed_contexts):
				matched_action = candidate
				break
		if matched_action.is_empty() or not app.coach_overlay.notify_action(matched_action):
			return
		consume_recorded_tutorial_action(matched_action)
		app.coach_overlay.evaluate_at_boundary(context_snapshot())


func _recorded_tutorial_action_matches_lesson(action_id: String, lesson: Dictionary, contexts: Dictionary) -> bool:
	if not action_id.begins_with("game:"):
		return true
	var trigger: Dictionary = lesson.get("trigger", {}) if typeof(lesson.get("trigger", {})) == TYPE_DICTIONARY else {}
	var expected_environment := str(trigger.get("environment_archetype", "")).strip_edges()
	if expected_environment.is_empty():
		return true
	var context_value: Variant = contexts.get(action_id, {})
	if typeof(context_value) != TYPE_DICTIONARY:
		return false
	return str((context_value as Dictionary).get("environment_archetype", "")).strip_edges() == expected_environment


func sync_coach_focus_visibility() -> void:
	if app.coach_overlay == null:
		return
	var enabled := true
	if app.travel_presentation_active or app.input_policy.tutorial_talk_suspended_by_modal() \
			or app.input_policy.run_journal_popup_is_visible() or app._event_choice_popup_is_visible():
		enabled = false
	elif app.input_policy.world_map_overlay_is_visible():
		var anchor_kind: String = app.coach_overlay.active_anchor_kind()
		var anchor_id: String = app.coach_overlay.active_anchor_id()
		enabled = anchor_kind == "hud_element" and (anchor_id == "map" or anchor_id.begins_with("travel:"))
	app.coach_overlay.set_focus_visual_enabled(enabled)
	sync_coach_panel_for_talk_dock()


func clear_run_guidance_for_start_screen() -> void:
	if not app.world_route_cache_map.is_empty():
		app.FoundationTravelViewModelScript.invalidate_travel_view_cache(app)
	if app.coach_overlay != null:
		app.coach_overlay.suspend()
	if app.talk_dock != null:
		app.talk_dock.clear_entry()
		app.talk_dock.set_avoid_global_rect(Rect2())
	app.item_found_talk_dock_suspended = false


func sync_talk_dock_coach_avoid_rect(after_map_layout := false) -> void:
	if app.talk_dock == null or app.talk_dock_avoid_sync_active:
		return
	if not app.talk_dock.visible:
		apply_talk_dock_environment_reserve(after_map_layout)
		return
	var anchor_rect := Rect2()
	var focus_x_hint := -1.0
	var focus_boundary_id := app.selected_object_id
	var environment_focus_visible := app.current_screen != FoundationMain.SCREEN_GAME \
		and app.current_game == null \
		and app.environment_canvas != null \
		and app.environment_canvas.visible
	var coach_lesson_active: bool = app.coach_overlay != null and not app.coach_overlay.active_lesson_id().is_empty()
	var coach_anchor_kind: String = app.coach_overlay.active_anchor_kind() if coach_lesson_active else ""
	var coach_anchor_id: String = app.coach_overlay.active_anchor_id() if coach_lesson_active else ""
	var selection_matches_coach: bool = not coach_lesson_active \
		or coach_anchor_kind != "interactable_object" \
		or coach_anchor_id == app.selected_object_id
	if environment_focus_visible \
			and not app.selected_object_id.is_empty() \
			and selection_matches_coach \
			and app.environment_canvas.has_method("global_rect_for_selected_composition"):
		anchor_rect = app.environment_canvas.call("global_rect_for_selected_composition")
		focus_x_hint = anchor_rect.get_center().x
	elif coach_lesson_active:
		anchor_rect = app.coach_overlay.active_anchor_rect()
		var coach_snapshot: Dictionary = app.coach_overlay.current_snapshot()
		for additional_rect_value in coach_snapshot.get("additional_anchor_rects", []):
			var additional_rect := FoundationMain.JsonCoerceScript.rect_from_dict(additional_rect_value)
			if additional_rect.has_area():
				anchor_rect = anchor_rect.merge(additional_rect) if anchor_rect.has_area() else additional_rect
		focus_x_hint = anchor_rect.get_center().x if anchor_rect.has_area() else -1.0
		focus_boundary_id = "%s:%s" % [coach_anchor_kind, coach_anchor_id]
	var talk_context: Dictionary = app.talk_dock.entry.get("context", {}) if typeof(app.talk_dock.entry.get("context", {})) == TYPE_DICTIONARY else {}
	var poker_table_talk := app.current_screen == FoundationMain.SCREEN_GAME \
		and app.current_game != null \
		and str(talk_context.get("source", "")) == "crew_poker_table_talk"
	var craps_table_talk := app.current_screen == FoundationMain.SCREEN_GAME \
		and app.current_game != null \
		and str(talk_context.get("source", "")) == "craps_table_talk"
	if poker_table_talk and app.game_surface_canvas != null and app.game_surface_canvas.visible and app.game_surface_canvas.has_method("global_rect_for_design_rect"):
		var poker_seat_count := int(talk_context.get("speaker_seat_count", 3))
		var poker_seat_index := clampi(int(talk_context.get("speaker_seat_index", 0)), 0, maxi(0, poker_seat_count - 1))
		var poker_seat_rect := Rect2()
		if app.current_game.has_method("seat_focus_rect"):
			poker_seat_rect = app.current_game.call("seat_focus_rect", poker_seat_count, poker_seat_index)
		anchor_rect = app.game_surface_canvas.call("global_rect_for_design_rect", poker_seat_rect)
		focus_x_hint = anchor_rect.get_center().x
		focus_boundary_id = "crew_poker_seat:%d" % poker_seat_index
	if craps_table_talk and app.game_surface_canvas != null and app.game_surface_canvas.visible and app.game_surface_canvas.has_method("global_rect_for_design_rect"):
		var craps_is_street := str(talk_context.get("craps_variant_id", "")) == "street_craps"
		var craps_seat_rects := [
			Rect2(40, 106, 52, 90), Rect2(132, 54, 52, 90), Rect2(244, 34, 52, 90),
			Rect2(364, 34, 52, 90), Rect2(480, 54, 52, 90), Rect2(576, 112, 52, 90),
		] if craps_is_street else [
			Rect2(68, 52, 52, 90), Rect2(202, 42, 52, 90), Rect2(424, 38, 52, 90),
			Rect2(604, 42, 52, 90), Rect2(724, 52, 52, 90),
		]
		var craps_seat_index := clampi(int(talk_context.get("speaker_seat_index", 0)), 0, craps_seat_rects.size() - 1)
		anchor_rect = app.game_surface_canvas.call("global_rect_for_design_rect", craps_seat_rects[craps_seat_index])
		focus_x_hint = anchor_rect.get_center().x
		focus_boundary_id = "craps_seat:%d" % craps_seat_index
	if app.input_policy.world_map_overlay_is_visible() and app.world_map_overlay_controller != null:
		var map_focus_id := app.selected_world_map_node_id.strip_edges()
		if map_focus_id.is_empty():
			var map_snapshot: Dictionary = app.FoundationTravelViewModelScript.world_map_snapshot(app, true)
			var enabled_ids: Array = map_snapshot.get("travel_enabled_node_ids", []) if typeof(map_snapshot.get("travel_enabled_node_ids", [])) == TYPE_ARRAY else []
			for node_value in map_snapshot.get("nodes", []):
				if typeof(node_value) != TYPE_DICTIONARY:
					continue
				var node_data: Dictionary = node_value
				var node_id := str(node_data.get("id", ""))
				if enabled_ids.has(node_id) and str(node_data.get("state", "")) != FoundationMain.WorldMapScript.STATE_VISITED:
					map_focus_id = node_id
					break
			if map_focus_id.is_empty() and not enabled_ids.is_empty():
				map_focus_id = str(enabled_ids[0])
		var map_node_rect: Rect2 = app.world_map_overlay_controller.global_rect_for_node(map_focus_id)
		if map_node_rect.has_area():
			anchor_rect = map_node_rect
			focus_x_hint = map_node_rect.get_center().x
			focus_boundary_id = "map:%s" % map_focus_id
	var event_id := str(app.talk_dock.entry.get("event_id", ""))
	if event_id == "vince_swap_offer" and app.ticket_desk != null and app.ticket_desk.table_open():
		anchor_rect = app.room_focus_stage.price_screen.get_global_rect()
		focus_x_hint = anchor_rect.get_center().x
		focus_boundary_id = "vince_price_screen"
	# A visitor can arrive mid-spin. Keep the cabinet's right-hand control
	# reachable at the bell. Check the ID so idle rooms don't load the cabinet.
	if app.current_screen == FoundationMain.SCREEN_GAME and app.current_game != null \
			and app.current_game.get_id() == "slot" \
			and app.game_surface_canvas != null and app.game_surface_canvas.visible:
		anchor_rect = app.game_surface_canvas.global_rect_for_design_rect(Rect2(510,451,355,70))
		focus_x_hint = anchor_rect.get_center().x
		focus_boundary_id = "slot_controls"
	var boundary_key := "%s|%s|%s" % [event_id, focus_boundary_id if not focus_boundary_id.is_empty() else "none", app.current_screen]
	var protected_rects := _scenario_talk_dock_protected_rects()
	if poker_table_talk or craps_table_talk:
		protected_rects.append_array(_game_surface_talk_protected_rects())
	app.talk_dock_avoid_sync_active = true
	app.talk_dock.set_avoid_global_rect(anchor_rect, boundary_key, focus_x_hint, protected_rects)
	app.talk_dock_avoid_sync_active = false
	apply_talk_dock_environment_reserve(after_map_layout)


func _scenario_talk_dock_protected_rects() -> Array:
	var protected: Array = []
	if app.environment_canvas == null:
		return protected
	var authority: Variant = app.run_state.current_environment.get("scenario_layout_authority", {}) if app.run_state != null else {}
	if authority is Dictionary:
		for record_value in authority.values():
			if record_value is not Dictionary:
				continue
			var record := record_value as Dictionary
			var requires_clearance := bool(record.get("semantic_actor_member", false)) \
				or bool(record.get("semantic_interaction_member", false))
			if not requires_clearance or not bool(record.get("presentation_visible", true)):
				continue
			var sealed_rect := app.environment_canvas.global_rect_for_normalized_board_rect(record.get("normalized_hit_rect", {}))
			if sealed_rect.has_area():
				protected.append(sealed_rect)
	app.environment_canvas.append_scenario_talk_protected_rects(protected)
	return protected


func _game_surface_talk_protected_rects() -> Array:
	var protected: Array = []
	if app.game_surface_canvas == null:
		return protected
	for hit_value in app.game_surface_canvas.hit_regions:
		if typeof(hit_value) != TYPE_DICTIONARY:
			continue
		var hit: Dictionary = hit_value
		var action := str(hit.get("action", ""))
		if not action.begins_with("poker_"):
			continue
		var rect: Rect2 = app.game_surface_canvas.global_rect_for_surface_action(action, int(hit.get("index", -1)))
		if rect.has_area():
			protected.append(rect)
	return protected


func context_snapshot(include_anchors := true, for_boundary := false) -> Dictionary:
	var environment := app.run_state.current_environment if app.run_state != null else {}
	var archetype_id := str(environment.get("archetype_id", ""))
	var archetype := app.library.environment_archetype(archetype_id) if app.library != null else {}
	var surface := {
		"screen": _coach_visible_surface_screen(),
		"environment_kind": str(environment.get("kind", archetype.get("kind", ""))),
		"environment_archetype": archetype_id,
		"game_id": app.current_game.get_id() if app.current_game != null else "",
	}
	# Action notifications reuse this surface until the next refresh.
	if for_boundary and not app.run_state.is_tutorial_run() and not app.coach_overlay.needs_normal_tip_context(surface):
		return surface
	var objective := app.run_state.demo_objective_status() if app.run_state != null else {}
	var starter_card_count := count_starter_cards() if include_anchors else 0
	var result_type := str(app.last_item_result.get("type", ""))
	if result_type.is_empty():
		result_type = str(app.last_hook_result.get("type", app.last_game_result.get("type", "")))
	var last_action_id := str(app.last_item_result.get("action_id", ""))
	if last_action_id.is_empty():
		last_action_id = str(app.last_hook_result.get("action_id", app.last_game_result.get("action_id", "")))
	var tutorial_flags := app.run_state.narrative_flags.duplicate(true) if app.run_state != null else {}
	var completed := FoundationMain.JsonCoerceScript._copy_dict(tutorial_flags.get("tutorial_lessons_completed", {}))
	for lesson_id in [
		"tutorial_apartment_xray", "tutorial_crystal_ball_intro", "tutorial_travel_corner",
		"tutorial_family_debt", "tutorial_gas_redeem", "tutorial_underground_table",
		"tutorial_blackjack_clean_finish", "tutorial_blackjack_peek_finish", "tutorial_host_entry",
		"tutorial_buy_cage_chips", "tutorial_earn_bronze", "tutorial_claim_bronze",
	]:
		completed.get_or_add(lesson_id, false)
	tutorial_flags["tutorial_lessons_completed"] = completed
	tutorial_flags.get_or_add("grand_casino_invite", false)
	tutorial_flags.get_or_add("grand_casino_entry_environment_id", "")
	tutorial_flags.get_or_add("grand_casino_showdown_success", false)
	var game_coach_state: Dictionary = {}
	if include_anchors and app.current_game != null and app.run_state != null:
		game_coach_state = app.current_game.coach_state(app.run_state, app.run_state.current_environment, app._current_game_surface_ui_state())
	elif include_anchors and app.run_state != null and app.run_state.is_tutorial_run() and _coach_visible_surface_screen() == FoundationMain.SCREEN_ENVIRONMENT:
		for game_id in environment.get("game_ids", []):
			var receipt_game := app._game_module_for_id(str(game_id))
			if receipt_game != null:
				game_coach_state.merge(receipt_game.environment_coach_state(app.run_state, environment))
	surface.merge({
		"run": {
			"challenge_id": str(app.run_state.challenge_config.get("id", "")) if app.run_state != null else "",
			"tutorial": app.run_state.is_tutorial_run() if app.run_state != null else false,
			"heat": app.run_state.suspicion_level() if app.run_state != null else 0,
			"cash": app.run_state.bankroll if app.run_state != null else 0,
			"drunk": app.run_state.drunk_level if app.run_state != null else 0,
			"crew_heist_status": str(app.run_state.crew_heist_state.get("status", "locked")) if app.run_state != null else "locked",
			"showdown_ready": bool(objective.get("showdown_ready", false)),
			"objective_complete": bool(objective.get("complete", false)),
			"inventory_count": app.run_state.inventory.size() if app.run_state != null else 0,
			"has_instant_coffee": _tutorial_inventory_predicate("has_instant_coffee"),
			"has_ledger_pencil": _tutorial_inventory_predicate("has_ledger_pencil"),
			"tutorial_friendly_choice_done": bool(app.run_state.narrative_flags.get("tutorial_friendly_choice_done", false)) if app.run_state != null else false,
			"tutorial_invited": FoundationMain.TutorialFlowScript.invitation_received(app.run_state),
			"heat_gain_count": _coach_heat_gain_count(),
			"debt_count": app.run_state.debt.size() if app.run_state != null else 0,
			"closing_time_active": app.run_state.closing_time_active() if app.run_state != null else false,
			"grand_casino_chips": app.run_state.grand_casino_chips if app.run_state != null else 0,
			"grand_casino_atm_debt": int(app.run_state.call("grand_casino_atm_debt")) if app.run_state != null and app.run_state.has_method("grand_casino_atm_debt") else 0,
			"players_card_tier": str(objective.get("players_card_tier", "none")),
			"players_card_ready_to_claim": bool(objective.get("players_card_ready_to_claim", false)),
			"players_card_can_claim": bool(objective.get("players_card_can_claim", false)),
			"high_roller_ready": bool(objective.get("high_roller_ready", false)),
			"showdown_pending": bool(objective.get("showdown_pending", false)),
			"showdown_active": bool(objective.get("showdown_active", false)),
			"available_cheat_actions": _coach_available_cheat_action_count() if include_anchors else 0,
			"flags": tutorial_flags,
		},
		"game": game_coach_state,
		"ball": app.crystal_ball_service.checklist_context() if app.crystal_ball_service != null and app.crystal_ball_service.owns(app.run_state) else {},
		"ui": {
			"pawn_counter_open": app._run_inventory_popup_is_visible() and app.run_inventory_popup_mode == "pawn_counter",
			"world_map_open": app.input_policy.world_map_overlay_is_visible(),
			"cage_counter_talking": not app.run_state.pending_talk_event("dialogue:linda_cage_services").is_empty() if app.run_state != null else false,
		},
		"meta": {
			"home": app._is_meta_session() and app.meta_session_location_id == FoundationMain.META_LOCATION_HOME,
			"starter_card_count": starter_card_count,
		},
		"action": {"last_result_type": result_type, "last_action_id": last_action_id},
		"viewport_rect": Rect2(Vector2.ZERO, app.size),
		"anchor_rects": _coach_anchor_rects(game_coach_state) if include_anchors else {},
		"reduce_motion": app._reduce_motion_enabled(),
		"small_screen": app.ui_style.is_small_screen(),
	})
	return surface


func _tutorial_inventory_predicate(predicate_name: String) -> bool:
	if app.run_state == null or app.library == null:
		return false
	var item_id := predicate_name.strip_edges().trim_prefix("has_")
	if item_id.is_empty() or app.library.item(item_id).is_empty():
		return false
	return app.run_state.inventory.has(item_id)


func _coach_visible_surface_screen() -> String:
	if app.current_screen == FoundationMain.SCREEN_RESULT:
		return FoundationMain.SCREEN_GAME if app.current_game != null else FoundationMain.SCREEN_ENVIRONMENT
	return app.current_screen


func _coach_available_cheat_action_count() -> int:
	if app.current_game == null:
		return 0
	return app._game_action_view_list("cheat").size()


func count_starter_cards() -> int:
	if app.meta_collection_service == null:
		return 0
	var count := 0
	var owned: Variant = app.meta_collection_service.presentation_snapshot().get("owned_instances", [])
	if owned is not Array:
		return 0
	for instance in owned:
		if instance is not Dictionary:
			continue
		var stamp: Variant = instance.get("instance_data", {})
		if stamp is Dictionary and bool(stamp.get("starter_card", false)):
			count += 1
	return count


func _coach_anchor_rects(game_coach_state: Dictionary = {}) -> Dictionary:
	var hud: Dictionary = {}
	_coach_store_structured_hud_rect(hud, "heat")
	_coach_store_structured_hud_rect(hud, "debt")
	_coach_store_structured_hud_rect(hud, "clock")
	_coach_store_structured_hud_rect(hud, "crystal_ball")
	_coach_store_structured_hud_rect(hud, "chips")
	_coach_store_control_rect(hud, "objective", app.objective_label)
	_coach_store_control_rect(hud, "inventory", app.top_inventory_button)
	_coach_store_control_rect(hud, "menu_strip", app.run_hud_panel)
	_coach_store_control_rect(hud, "room_header", app.environment_header)
	_coach_store_control_rect(hud, "feedback", app.environment_result_panel)
	_coach_store_control_rect(hud, "map", app.world_map_title_label if app.input_policy.world_map_overlay_is_visible() else app.title_label)
	if app.input_policy.world_map_overlay_is_visible() and app.world_map_overlay_controller != null:
		for node_id_value in app.world_map_overlay_controller.button_ids:
			var node_id := str(node_id_value).strip_edges()
			var node_rect: Rect2 = app.world_map_overlay_controller.global_rect_for_node(node_id)
			if not node_id.is_empty() and node_rect.has_area():
				hud["travel:%s" % node_id] = node_rect
	var objects: Dictionary = {}
	if app.environment_canvas != null:
		var tutorial_meta_container_rect := Rect2()
		for object_value in app.room_catalog.interactable_object_views():
			if typeof(object_value) != TYPE_DICTIONARY:
				continue
			var object_data: Dictionary = object_value
			var object_id := str(object_data.get("object_id", ""))
			var rendered_rect := app.environment_canvas.global_rect_for_selected_object_action(object_id)
			if not rendered_rect.has_area():
				rendered_rect = app.environment_canvas.global_rect_for_object(object_id)
			if not rendered_rect.has_area():
				rendered_rect = app.environment_canvas.global_rect_for_normalized_board_rect(
					object_data.get("focus_rect", object_data.get("normalized_rect", {}))
				)
			if not rendered_rect.has_area():
				var normalized_rect := FoundationMain.JsonCoerceScript.rect_from_dict(object_data.get("focus_rect", object_data.get("normalized_rect", {})))
				var anchor_surface := app.environment_canvas.get_global_rect()
				if not anchor_surface.has_area():
					anchor_surface = app.get_viewport().get_visible_rect()
				if normalized_rect.has_area() and anchor_surface.has_area():
					rendered_rect = Rect2(
						anchor_surface.position + normalized_rect.position * anchor_surface.size,
						normalized_rect.size * anchor_surface.size
					)
				elif normalized_rect.has_area():
					var logical_size := Vector2(VisualStyle.ENVIRONMENT_BOARD_SIZE)
					rendered_rect = Rect2(normalized_rect.position * logical_size, normalized_rect.size * logical_size)
			if not rendered_rect.has_area():
				continue
			objects[object_id] = rendered_rect
			if tutorial_meta_container_rect == Rect2() and object_id.begins_with("home_container:"):
				tutorial_meta_container_rect = rendered_rect
		if tutorial_meta_container_rect.has_area():
			objects[TUTORIAL_META_HOME_CONTAINER_ANCHOR_ID] = tutorial_meta_container_rect
	var surface_actions: Dictionary = {}
	if app.game_surface_canvas != null:
		for region_value in app.game_surface_canvas.hit_regions:
			if typeof(region_value) != TYPE_DICTIONARY:
				continue
			var region: Dictionary = region_value
			var action_id := str(region.get("action", "")).strip_edges()
			if action_id.is_empty():
				continue
			var action_index := int(region.get("index", -1))
			var indexed_action_id := "%s:%d" % [action_id, action_index] if action_index >= 0 else ""
			var rendered_rect: Rect2 = app.game_surface_canvas.global_rect_for_surface_action(action_id, action_index)
			if not indexed_action_id.is_empty() and not surface_actions.has(indexed_action_id) and rendered_rect.has_area():
				surface_actions[indexed_action_id] = rendered_rect
			if not surface_actions.has(action_id) and rendered_rect.has_area():
				surface_actions[action_id] = rendered_rect
	for alias_value in game_coach_state.get("surface_action_anchors", []):
		if typeof(alias_value) != TYPE_DICTIONARY:
			continue
		var alias: Dictionary = alias_value
		var alias_id := str(alias.get("id", "")).strip_edges()
		var source_action := str(alias.get("action", "")).strip_edges()
		var source_index := int(alias.get("index", -1))
		if alias_id.is_empty() or source_action.is_empty():
			continue
		var alias_rect: Rect2 = app.game_surface_canvas.global_rect_for_surface_action(source_action, source_index) if app.game_surface_canvas != null else Rect2()
		if alias_rect.has_area():
			surface_actions[alias_id] = alias_rect
	return {"hud_elements": hud, "interactable_objects": objects, "surface_actions": surface_actions}


func _coach_store_structured_hud_rect(target: Dictionary, key: String) -> void:
	if app.structured_hud == null:
		return
	var rect: Rect2 = app.structured_hud.global_rect_for_element(key)
	if rect.has_area():
		target[key] = rect


func _coach_store_control_rect(target: Dictionary, key: String, control: Control) -> void:
	if control != null and control.is_visible_in_tree():
		var rect := control.get_global_rect()
		if rect.has_area():
			target[key] = rect


func _coach_heat_gain_count() -> int:
	if app.run_state == null:
		return 0
	var gains := 0
	var previous := 0
	var has_previous := false
	for entry_value in app.run_state.heat_history:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var heat := int((entry_value as Dictionary).get("heat_value", 0))
		if has_previous and heat > previous:
			gains += 1
		previous = heat
		has_previous = true
	return gains
