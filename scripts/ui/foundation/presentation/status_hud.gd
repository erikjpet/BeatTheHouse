extends RefCounted

const QUEUE_HEAT_PULSE_STEP := 5

var app: FoundationMain
var queue_heat_remainder := 0


func _init(scene: FoundationMain) -> void:
	app = scene


func advance_presented_bankroll() -> void:
	if not app.presented_bankroll_hold_active:
		return
	if app.run_state == null:
		_clear_presented_bankroll_hold()
		return
	if app.current_screen != FoundationMain.SCREEN_GAME or app.current_game == null or app.current_game.get_id() != app.presented_bankroll_game_id:
		sync_presented_bankroll_to_actual()
		app.room_runtime.refresh_runtime_environment_views()
		return
	if not game_surface_presentation_active():
		var deferred_coin_pusher_hud_owns_release := app.deferred_embedded_refresh_pending \
			and app.current_game == app.deferred_embedded_refresh_game \
			and app.current_game.surface_realtime_patch_preserves_host_state() \
			and app.run_state == app.deferred_embedded_refresh_run_state \
			and is_same(app.run_state.current_environment, app.deferred_embedded_refresh_environment)
		sync_presented_bankroll_to_actual()
		if deferred_coin_pusher_hud_owns_release:
			return
		if can_reuse_blackjack_room_presentation():
			refresh_financial_hud_if_dirty()
			return
		app.room_runtime.refresh_runtime_environment_views()


func can_reuse_blackjack_room_presentation() -> bool:
	return (
		app.current_screen == FoundationMain.SCREEN_GAME
		and app.current_game != null
		and app.current_game.get_id() == "blackjack"
		and app.run_state != null
		and not app.run_state.is_terminal()
		and not app.run_state.is_tutorial_run()
		and not app.run_ending.all_in_result_terminal_check_is_pending()
		and not app.run_state.scenario_sequence_present()
		and not app.room_catalog.room_presentation_requires_scenario_finalization()
	)


func begin_presented_bankroll_hold(result: Dictionary, _before_bankroll: int, wager_cost: int) -> void:
	if not bool(result.get("hold_money_for_presentation", false)) and not app.presented_bankroll_hold_active:
		return
	var starting := not app.presented_bankroll_hold_active
	var deltas: Dictionary = result.get("deltas", {})
	var currency := GameModule.presentation_currency_for_game(app.run_state, app.current_game.get_id(), app.run_state.current_environment)
	for unit in ["cash", "chips"]:
		var delta := int(deltas.get("chips_delta" if unit == "chips" else "bankroll_delta", 0))
		FoundationMain.MoneyFeedbackViewModelScript.add_delta(app.money_feedback_pending, unit, -delta)
		FoundationMain.MoneyFeedbackViewModelScript.add_delta(app.presented_money_feedback, unit, delta)
		var returned := delta + (wager_cost if starting and unit == currency else 0)
		app.presented_money_withheld[unit] = int(app.presented_money_withheld.get(unit, 0)) + returned
	app.presented_bankroll_hold_active = true
	app.presented_bankroll_game_id = app.current_game.get_id()
	app.presented_bankroll_action_id = str(result.get("action_id", ""))
	app.financial_hud_dirty = true


func sync_presented_bankroll_to_actual() -> void:
	var reveal_outcome := app.presented_bankroll_hold_active
	var reveal_surface_audio := reveal_outcome and app.current_screen == FoundationMain.SCREEN_GAME and app.current_game != null and app.current_game.get_id() == app.presented_bankroll_game_id and bool(app.last_game_result.get("hold_surface_audio_for_presentation", false))
	for unit in app.presented_money_feedback:
		FoundationMain.MoneyFeedbackViewModelScript.add_delta(app.money_feedback_pending, str(unit), int(app.presented_money_feedback[unit]))
	if not app.presented_money_push_currency.is_empty():
		app.money_feedback_push_currency = app.presented_money_push_currency
	_clear_presented_bankroll_hold()
	app.financial_hud_dirty = true
	if reveal_surface_audio:
		app.game_audio.play_result_surface_audio_cue(app.last_game_result)
	if reveal_outcome and app.current_game != null:
		var schedule := app.game_audio.schedule_game_result_music_outcome(app.last_game_result, str(app.last_game_result.get("action_id", "")))
		if not schedule.is_empty():
			app.last_game_result["music_outcome_schedule"] = schedule


func _clear_presented_bankroll_hold() -> void:
	app.presented_bankroll_hold_active = false
	app.presented_money_withheld = {}
	app.presented_money_feedback = {}
	app.presented_money_push_currency = ""
	app.presented_bankroll_game_id = ""
	app.presented_bankroll_action_id = ""


func game_surface_presentation_active() -> bool:
	if app.game_surface_canvas == null:
		return false
	if app.presented_bankroll_hold_active:
		var channel := str(app.game_surface_canvas.state.get("money_presentation_animation_channel", ""))
		if not channel.is_empty():
			return app.game_surface_canvas.surface_animation_active(channel)
		return bool(app.game_surface_canvas.state.get("money_presentation_pending", false))
	return app.game_surface_canvas.surface_bankroll_presentation_active()


func bind_run_state_presentation_signals() -> void:
	if app.run_state == null:
		return
	if app.money_feedback_run_id != app.run_state.get_instance_id():
		_clear_presented_bankroll_hold()
		app.money_feedback_run_id = app.run_state.get_instance_id()
		app.money_feedback_pending = {}
		app.money_feedback_push_currency = ""
		if app.structured_hud != null:
			app.structured_hud.reset_wallet_delta()
	queue_heat_remainder = 0
	for cue in app.run_state.suspicion.get("cues", []):
		if cue is Dictionary and cue.get("id") == "scratch_wait":
			queue_heat_remainder += maxi(0, int(cue.get("amount", 0)))
	queue_heat_remainder %= QUEUE_HEAT_PULSE_STEP
	var delta_callback := Callable(app, "_on_run_money_delta_applied").bind(app.money_feedback_run_id)
	if not app.run_state.money_delta_applied.is_connected(delta_callback):
		app.run_state.money_delta_applied.connect(delta_callback)
	var heat_callback := Callable(app, "_on_run_state_heat_changed")
	if not app.run_state.heat_changed.is_connected(heat_callback):
		app.run_state.heat_changed.connect(heat_callback)
	var money_callback := Callable(app, "_on_run_state_money_changed")
	if not app.run_state.money_changed.is_connected(money_callback):
		app.run_state.money_changed.connect(money_callback)
	app.financial_hud_dirty = true
	if app.heat_gain_feedback_overlay != null:
		app.heat_gain_feedback_overlay.cancel()
	if app.structured_hud != null:
		app.structured_hud.cancel_heat_feedback()


func on_run_state_heat_changed(applied_amount: int, _level: int, cue_id: String, _context: Dictionary) -> void:
	app.financial_hud_dirty = true
	if applied_amount <= 0 or app.current_screen == FoundationMain.SCREEN_START or app.meta_session_active:
		return
	var from_queue := cue_id == "scratch_wait"
	var feedback_amount := applied_amount
	if from_queue:
		var accumulated := queue_heat_remainder + applied_amount
		queue_heat_remainder = accumulated % QUEUE_HEAT_PULSE_STEP
		feedback_amount = accumulated - queue_heat_remainder
		if feedback_amount == 0:
			return
		if app.current_screen == FoundationMain.SCREEN_GAME and app.current_game != null and app.current_game.get_id() == "scratch_tickets":
			app.current_game.call("present_queue_heat_pulse")
	elif app.heat_gain_feedback_overlay != null:
		app.heat_gain_feedback_overlay.trigger(applied_amount)
	if app.structured_hud != null:
		app.structured_hud.present_heat_gain(feedback_amount, from_queue)
	app.game_audio.ensure_environment_sfx_player()
	if app.environment_sfx_player != null and app.environment_sfx_player.has_method("play_heat_gain"):
		app.environment_sfx_player.call("play_heat_gain", 1 if from_queue else applied_amount)


func on_meta_gold_delta_applied(amount: int) -> void:
	if app.current_screen != FoundationMain.SCREEN_START:
		FoundationMain.MoneyFeedbackViewModelScript.add_delta(app.money_feedback_pending, "gold", amount)


func queue_settled_push_feedback(result: Dictionary) -> void:
	var currency := FoundationMain.MoneyFeedbackViewModelScript.explicit_push_currency(result)
	if app.presented_bankroll_hold_active:
		app.presented_money_push_currency = currency
		return
	if not currency.is_empty():
		app.money_feedback_push_currency = currency


func flush_money_feedback() -> void:
	if app.money_feedback_pending.is_empty() and app.money_feedback_push_currency.is_empty():
		return
	var rate := app.run_state.grand_casino_chip_exchange_rate() if app.run_state != null else 1
	var entries := FoundationMain.MoneyFeedbackViewModelScript.build(app.money_feedback_pending, app.money_feedback_push_currency, rate)
	app.money_feedback_pending = {}
	app.money_feedback_push_currency = ""
	if app.current_screen == FoundationMain.SCREEN_START or app.structured_hud == null or entries.is_empty():
		return
	app.structured_hud.present_money_feedback(entries)
	var audio_sign := 0
	for entry_value in entries:
		var entry: Dictionary = entry_value
		var next_sign := signi(int(entry.get("delta", 0)))
		if audio_sign != 0 and next_sign != 0 and next_sign != audio_sign:
			return  # Keep cash and chip cues separate.
		if next_sign != 0:
			audio_sign = next_sign
	if audio_sign != 0:
		app.game_audio.ensure_environment_sfx_player()
		app.environment_sfx_player.call("play_money_feedback", audio_sign)


func refresh_financial_hud_if_dirty() -> void:
	app.financial_hud_dirty = false
	if app.run_state == null or app.current_screen == FoundationMain.SCREEN_START or app.meta_session_active:
		return
	var hud_model := run_status_hud_model()
	if app.status_label != null:
		var next_status_text := str(hud_model.get("status_text", ""))
		if app.status_label.text != next_status_text:
			app.status_label.text = next_status_text
	if app.structured_hud != null:
		app.structured_hud.render(hud_model)
	if app.current_screen == FoundationMain.SCREEN_GAME and app.game_surface_canvas != null and app.current_game != null:
		app.game_surface_canvas.apply_surface_state_patch({
			"bankroll": app._presented_game_funds(),
			"money_revision": app.run_state.money_revision(),
		})


func hide_run_menu() -> void:
	if app._desktop_manual_save_generation > 0 or app._web_manual_save_pending:
		return
	if app.run_menu_overlay != null:
		if app.run_menu_overlay.visible and app.modal_focus_scope != null:
			app.modal_focus_scope.call("pop_scope", app.run_menu_overlay)
		app.run_menu_overlay.visible = false
	app.coach_guidance.sync_coach_focus_visibility()


func refresh_run_menu() -> void:
	if app.run_menu_overlay == null:
		return
	if app._desktop_manual_save_generation > 0 or app._web_manual_save_pending:
		for action_control in app.run_menu_action_controls:
			if action_control is BaseButton:
				(action_control as BaseButton).disabled = true
		if app._desktop_manual_save_generation > 0 or app._web_manual_save_writing:
			if app.run_menu_status_label != null:
				app.run_menu_status_label.text = "Saving to Resume Slot..."
			return
		if app.run_menu_status_label != null:
			app.run_menu_status_label.text = "Save not confirmed yet. Still waiting for browser storage." if app._web_manual_save_slow else "Saving to Resume Slot... Keep this tab open."
		if app.run_menu_save_button != null:
			app.run_menu_save_button.text = "Cancel Waiting"
			app.run_menu_save_button.tooltip_text = "Stop waiting without claiming this Save finished. You can retry afterward."
			app.run_menu_save_button.disabled = false
			app.run_menu_save_button.grab_focus()
		return
	var has_save := app._has_foundation_save()
	var meta_context := app._is_meta_session()
	var can_save := app.run_state != null and not app.dev_game_test_mode and not meta_context
	var can_abandon := app.run_state != null and app.run_state.run_status == RunState.RUN_STATUS_ACTIVE and not meta_context and not app._crt_practice_active()
	if app.run_menu_status_label != null:
		var venue := "No active venue"
		var status := "No active run"
		if app.run_state != null:
			venue = str(app.run_state.current_environment.get("display_name", "Current venue"))
			status = "Seed %s | %s | Bankroll %d | Heat %d" % [
				app.run_state.player_facing_seed_text(),
				venue,
				app._presented_bankroll(),
				app.run_state.suspicion_level(),
			]
		var save_note := "Resume Slot ready." if has_save else "Resume Slot empty."
		if meta_context:
			var location_label := "Home" if app.meta_session_location_id == FoundationMain.META_LOCATION_HOME else "Town"
			var resume_note := "Your run's Resume Slot is unchanged." if has_save else "No run in the Resume Slot."
			app.run_menu_status_label.text = "%s | %s\nProgress here saves automatically. %s" % [location_label, venue, resume_note]
		else:
			app.run_menu_status_label.text = "%s\n%s Save overwrites this slot; Load replaces this run." % [status, save_note]
		if not app._manual_save_error.is_empty():
			app.run_menu_status_label.text += "\n" + app._manual_save_error
	if app.run_menu_resume_button != null:
		app.run_menu_resume_button.disabled = false
	if app.run_menu_save_button != null:
		app.run_menu_save_button.text = "Save"
		app.run_menu_save_button.disabled = not can_save or app._web_manual_save_reconciling
		app.run_menu_save_button.tooltip_text = "Wait for the earlier Save to settle before retrying." if app._web_manual_save_reconciling else ("Progress here saves automatically." if meta_context else ("Overwrite the Resume Slot with this run." if can_save else "No active savable run."))
	if app.run_menu_load_button != null:
		app.run_menu_load_button.disabled = not has_save or app._crt_practice_active()
		app.run_menu_load_button.tooltip_text = "Load the Resume Slot and replace this run." if has_save else "No saved run in the Resume Slot."
	if app.run_menu_journal_button != null:
		app.run_menu_journal_button.disabled = app.run_state == null
		app.run_menu_journal_button.tooltip_text = "Review the saved story beats for this run." if app.run_state != null else "No active run."
	if app.run_menu_settings_button != null:
		app.run_menu_settings_button.disabled = false
	if app.run_menu_abandon_button != null:
		app.run_menu_abandon_button.disabled = not can_abandon
		app.run_menu_abandon_button.tooltip_text = "Home and town visits are separate from your saved run." if meta_context else ("End this run immediately." if can_abandon else "This run is already over.")
	if app.run_menu_main_menu_button != null:
		app.run_menu_main_menu_button.text = "Games" if app._crt_practice_active() else "Main Menu"
		app.run_menu_main_menu_button.disabled = false
	if app.run_menu_skip_tutorial_button != null:
		app.run_menu_skip_tutorial_button.visible = app.run_state != null and app.run_state.is_tutorial_run()
		app.run_menu_skip_tutorial_button.disabled = not app.run_menu_skip_tutorial_button.visible
	if app.run_menu_family_repay_button != null:
		var repayment := app._family_loan_menu_repayment_status()
		app.run_menu_family_repay_button.visible = bool(repayment.get("available", false))
		app.run_menu_family_repay_button.disabled = not bool(repayment.get("enabled", false))
		app.run_menu_family_repay_button.text = "Repay Family Loan ($%d)" % int(repayment.get("payoff_amount", 0))
		app.run_menu_family_repay_button.tooltip_text = str(repayment.get("disabled_reason", ""))
	if app.modal_focus_scope != null and app.run_menu_overlay != null and app.run_menu_overlay.visible:
		app.modal_focus_scope.call("refresh_scope", app.run_menu_overlay, app.run_menu_resume_button)


func current_run_menu_snapshot() -> Dictionary:
	refresh_run_menu()
	return {
		"visible": app._run_menu_is_visible(),
		"screen": app.current_screen,
		"slot_id": app.autosave_slot_id,
		"has_save": app._has_foundation_save(),
		"status_text": app.run_menu_status_label.text if app.run_menu_status_label != null else "",
		"resume_disabled": app.run_menu_resume_button.disabled if app.run_menu_resume_button != null else true,
		"save_disabled": app.run_menu_save_button.disabled if app.run_menu_save_button != null else true,
		"load_disabled": app.run_menu_load_button.disabled if app.run_menu_load_button != null else true,
		"journal_disabled": app.run_menu_journal_button.disabled if app.run_menu_journal_button != null else true,
		"settings_disabled": app.run_menu_settings_button.disabled if app.run_menu_settings_button != null else true,
		"abandon_disabled": app.run_menu_abandon_button.disabled if app.run_menu_abandon_button != null else true,
		"main_menu_disabled": app.run_menu_main_menu_button.disabled if app.run_menu_main_menu_button != null else true,
	}


func save_status_text() -> String:
	if app._is_meta_session():
		return ""
	if app.run_state != null:
		return app.FoundationHudViewModelScript.hud_save_text(
			app.autosave_loadable_available,
			app.save_status_message,
			Callable(app, "_player_facing_text"),
			app.autosaves.autosave_save_failed()
		)
	return "Saved run available" if app._has_foundation_save() else "No saved run"


func hud_status_text() -> String:
	return str(run_status_hud_model().get("status_text", ""))


func objective_hud_text() -> String:
	if app.run_state == null:
		return ""
	return str(run_status_hud_model().get("objective_text", ""))


func run_status_hud_model() -> Dictionary:
	if app._is_meta_session():
		return _meta_status_hud_model()
	if app.run_state == null:
		return {}
	if app.FoundationHudViewModelScript == null:
		app.FoundationHudViewModelScript = app.script_loader.consume_run_ui_script_prewarm_result(
			str(FoundationMain.RUN_UI_SCRIPT_PATHS.get("FoundationHudViewModelScript", ""))
		) as Script
	if app.FoundationHudViewModelScript == null:
		return {}
	var pressure := app._run_pressure_view()
	var objective := _demo_objective_status()
	var recent_result := {} if app.presented_bankroll_hold_active else app.report_view.recent_result_readonly()
	var deltas: Dictionary = recent_result.get("deltas", {})
	var state: String = app.FoundationHudViewModelScript.objective_presentation_state(pressure, objective)
	return app.FoundationHudViewModelScript.run_status_model(app.run_state, {
		"pressure": pressure,
		"demo_objective": objective,
		"pit_boss_watch": _pit_boss_watch_status(),
		"next_for_state": _next_objective_option_for_state(state, objective),
		"crystal_ball_step": app.inventory_ui.crystal_ball_step(),
		"recent_result": recent_result,
		"bankroll_delta": app._visible_recent_bankroll_delta(int(recent_result.get("bankroll_delta", deltas.get("bankroll_delta", 0)))),
		"debt_items": app.report_view.debt_view_list(),
		"inventory_items": app.report_view.inventory_view_list(),
		"presented_bankroll": app._presented_bankroll(),
		"presented_chips": app._presented_chips(),
		# Publish saves after the worker installs them.
		"has_save": app.autosave_loadable_available,
		"save_status_message": app.save_status_message,
		"save_failed": app.autosaves.autosave_save_failed(),
		"economy_text": economy_cue_text(),
		"next_objective": _next_objective_option(pressure, objective),
		"label_from_id": Callable(app, "_label_from_id"),
		"player_facing_text": Callable(app, "_player_facing_text"),
	})


func _meta_status_hud_model() -> Dictionary:
	var home := app.meta_items.meta_home_summary_view()
	home["location_id"] = app.meta_session_location_id
	if app.run_state != null:
		home["location_display_name"] = str(app.run_state.current_environment.get("display_name", "Home"))
	if app.meta_session_location_id == FoundationMain.META_LOCATION_HOME:
		home["location_display_name"] = "Home"
	return app.FoundationHudViewModelScript.meta_status_model(home)


func apply_hud_mode_visibility() -> void:
	var meta_mode := app._is_meta_session()
	if app.top_inventory_button != null:
		app.top_inventory_button.visible = not meta_mode
	if app.active_item_button != null:
		app.active_item_button.visible = not meta_mode
	_refresh_delivery_action_button()


func _refresh_delivery_action_button() -> void:
	if app.delivery_action_button == null:
		return
	var model := _delivery_action_model()
	var actions: Array = model.get("actions", [])
	var timing_text := str(model.get("timing_text", ""))
	app.delivery_action_button.visible = not actions.is_empty() or not timing_text.is_empty()
	app.delivery_action_button.tooltip_text = "Package: %s\nOpen delivery timing and street actions." % timing_text
	if app._event_choice_popup_is_visible() and str(app.pending_event_choice_popup_snapshot.get("popup_type", "")) == "delivery_actions":
		if not app.delivery_action_button.visible:
			app.popup_choices.hide_event_choice_popup()
		elif str(app.delivery_action_button.get_meta("action_signature", "")) != JSON.stringify(model):
			show_delivery_actions_popup()
	app.delivery_action_button.set_meta("action_signature", JSON.stringify(model))


func _delivery_action_model() -> Dictionary:
	var actions: Array = []
	if app.run_state != null and not app._is_meta_session() and app.current_screen in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT] and app.current_game == null \
			and app.run_state.has_method("delivery_top_actions"):
		actions = FoundationMain.JsonCoerceScript._copy_array(app.run_state.delivery_top_actions())
	var timing_text := ""
	if app.run_state != null and app.current_screen in [FoundationMain.SCREEN_ENVIRONMENT, FoundationMain.SCREEN_RESULT] and app.current_game == null:
		timing_text = app.run_state.delivery_timing_text() if app.run_state.delivery_has_active_run() else str(app.run_state.active_delivery_run.get("receipt", {}).get("failure_message", ""))
		var owed := app.run_state.crew_delivery_obligation_count()
		if owed > 0: timing_text = "%d Crew deliveries owed%s" % [owed, " | " + timing_text if not timing_text.is_empty() else ". Requests only where the Crew is present."]
	return {"actions": actions, "timing_text": timing_text}


func show_delivery_actions_popup() -> void:
	if app.event_choice_popup_overlay == null or app.event_choice_popup_choices_list == null:
		return
	var model := _delivery_action_model()
	var actions: Array = model.get("actions", [])
	var timing_text := str(model.get("timing_text", ""))
	if actions.is_empty() and timing_text.is_empty():
		return
	app.meta_items.show_meta_popup("Package", "Delivery timing and street actions.", "delivery_actions")
	app.event_choice_popup_scroll.follow_focus = true
	var heading := app._label(timing_text, 13)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app.event_choice_popup_choices_list.add_child(heading)
	for action_value in actions:
		var action := FoundationMain.JsonCoerceScript._copy_dict(action_value)
		var verb := str(action.get("id", ""))
		if verb.is_empty():
			continue
		app.wager_gate.add_wager_confirmation_card(str(action.get("label", verb.replace("_", " ").capitalize())), str(action.get("message", "Act on the current delivery.")), "", Callable(app, "_activate_delivery_popup_action").bind(verb), false, [], "", "", true)
	app.meta_items.add_meta_close_card()
	for node in app.event_choice_popup_choices_list.find_children("*", "Control", true, false):
		if node is BaseButton or node is PanelContainer:
			(node as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	app.ui_style.apply_accessibility_to_node(heading, app.ui_style.accessibility_font_scale(), app.ui_style.accessibility_control_scale())
	app.call_deferred("_position_event_choice_popup")


func _objective_presentation_state(pressure: Dictionary, demo_objective: Dictionary) -> String:
	return app.FoundationHudViewModelScript.objective_presentation_state(pressure, demo_objective)


func _demo_objective_status() -> Dictionary:
	if app.run_state == null:
		return {}
	return app.run_state.demo_objective_status()


func _pit_boss_watch_status() -> Dictionary:
	if app.run_state == null:
		return {}
	return app.run_state.pit_boss_watch_status(app.run_state.current_environment)


func _active_demo_objective_needs_play(objective: Dictionary = {}) -> bool:
	if objective.is_empty():
		objective = _demo_objective_status()
	return bool(objective.get("active", false)) and not bool(objective.get("complete", false))


func _next_objective_option(prebuilt_pressure: Dictionary = {}, prebuilt_demo_objective: Dictionary = {}) -> Dictionary:
	if app.run_state == null:
		return {}
	var pressure := prebuilt_pressure if not prebuilt_pressure.is_empty() else app._run_pressure_view()
	var pressure_state := str(pressure.get("state", ""))
	if pressure_state == "victory":
		return _objective_for_object("menu", "main_menu", "return to the menu or start fresh", true)
	if pressure_state == "failed":
		return _objective_for_object("menu", "main_menu", "return to the menu to continue or start over", true)

	var demo_objective := prebuilt_demo_objective if not prebuilt_demo_objective.is_empty() else _demo_objective_status()
	var objective_state := _objective_presentation_state(pressure, demo_objective)
	var state_objective := _next_objective_option_for_state(objective_state, demo_objective)
	if not state_objective.is_empty():
		return state_objective
	if app.current_game != null:
		if _active_demo_objective_needs_play(demo_objective):
			return {
				"hint": "choose stake and press for the objective",
				"object_type": "game_surface",
				"object_id": "",
				"enabled": true,
			}
		return {
			"hint": "choose stake and click a game-surface action",
			"object_type": "game_surface",
			"object_id": "",
			"enabled": true,
		}
	if _active_demo_objective_needs_play(demo_objective) and _has_enabled_game_object():
		return _objective_for_object(FoundationMain.CONTEXT_MODE_GAME, "", "play for the boss-floor target", true)

	var event_option := _first_event_option()
	if not event_option.is_empty():
		return _objective_for_object(FoundationMain.CONTEXT_MODE_EVENT, "event:%s" % str(event_option.get("id", "")), "answer the local event", true)

	var item_offer := _first_enabled_item_offer()
	if not item_offer.is_empty():
		return _objective_for_object(FoundationMain.CONTEXT_MODE_ITEM, "item:%s" % str(item_offer.get("id", "")), "inspect useful gear", true)

	var service_option := _first_enabled_hook_option(app._service_hook_view_list())
	if not service_option.is_empty():
		return _objective_for_object(FoundationMain.CONTEXT_MODE_SERVICE, "service:%s" % str(service_option.get("id", "")), "use a local service", true)

	var lender_option := _first_enabled_hook_option(app._lender_hook_view_list())
	if not lender_option.is_empty():
		return _objective_for_object(FoundationMain.CONTEXT_MODE_LENDER, "lender:%s" % str(lender_option.get("id", "")), "consider lender help", true)

	var travel_choice := _first_enabled_travel_choice()
	if not travel_choice.is_empty():
		return _objective_for_object(FoundationMain.CONTEXT_MODE_TRAVEL, "travel:%s" % str(travel_choice.get("id", "")), "choose where to go next", true)

	if _has_enabled_game_object():
		return _objective_for_object(FoundationMain.CONTEXT_MODE_GAME, "", "play a visible game", true)

	var locked_travel := _first_disabled_travel_choice()
	if not locked_travel.is_empty():
		var locked_reason := str(locked_travel.get("disabled_reason", "routes are locked for now"))
		return _objective_for_object(FoundationMain.CONTEXT_MODE_TRAVEL, "travel:%s" % str(locked_travel.get("id", "")), locked_reason, false)

	return _objective_for_object("menu", "main_menu", "return to the menu or inspect the room", true)


func _next_objective_option_for_state(state: String, demo_objective: Dictionary) -> Dictionary:
	if app.run_state != null and bool(demo_objective.get("players_card_ready_to_claim", false)):
		if str(app.run_state.current_environment.get("archetype_id", "")) == RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
			return _objective_for_object(FoundationMain.CONTEXT_MODE_CASINO_FIXTURE, "casino_fixture:cage_counter", "settle any marker and claim the next tier from Linda", true)
		return _objective_for_object(FoundationMain.CONTEXT_MODE_TRAVEL, "travel:grand_casino_cage", "enter the Cage to settle or claim the next tier", true)
	return app.FoundationHudViewModelScript.next_objective_option_for_state(state, demo_objective, Callable(app, "_player_facing_text"))


func _objective_for_object(object_type: String, object_id: String, hint: String, enabled: bool) -> Dictionary:
	return app.FoundationHudViewModelScript.objective_for_object(object_type, object_id, hint, enabled, Callable(app, "_player_facing_text"))


func _first_enabled_travel_choice() -> Dictionary:
	for choice in app._travel_choice_view_list():
		if typeof(choice) == TYPE_DICTIONARY and bool((choice as Dictionary).get("enabled", true)):
			return (choice as Dictionary).duplicate(true)
	return {}


func _first_disabled_travel_choice() -> Dictionary:
	for choice in app._travel_choice_view_list():
		if typeof(choice) == TYPE_DICTIONARY and not bool((choice as Dictionary).get("enabled", true)):
			return (choice as Dictionary).duplicate(true)
	return {}


func _first_event_option() -> Dictionary:
	for option in app._eligible_event_option_view_list():
		if typeof(option) == TYPE_DICTIONARY:
			return (option as Dictionary).duplicate(true)
	return {}


func _first_enabled_item_offer() -> Dictionary:
	for offer in app._item_offer_view_list():
		if typeof(offer) == TYPE_DICTIONARY and bool((offer as Dictionary).get("affordable", true)):
			return (offer as Dictionary).duplicate(true)
	return {}


func _first_enabled_hook_option(options: Array) -> Dictionary:
	for option in options:
		if typeof(option) == TYPE_DICTIONARY and bool((option as Dictionary).get("enabled", false)):
			return (option as Dictionary).duplicate(true)
	return {}


func _has_enabled_game_object() -> bool:
	for game_id in FoundationMain.JsonCoerceScript._raw_string_array(app.run_state.current_environment.get("game_ids", [])):
		if not app.library.game(game_id).is_empty():
			return true
	return false


func economy_cue_text() -> String:
	if app.presented_bankroll_hold_active:
		return "Stake on table"
	match app.run_state.economy():
		"insolvent":
			return "Broke: get help fast"
		"distressed":
			return "Cash distressed: all-ins are dangerous"
		"volatile":
			return "Cash volatile: confirm all-ins"
		"growing":
			return "Bankroll growing: room to press"
		_:
			return "Cash stable: normal stakes"
