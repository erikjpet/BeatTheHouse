class_name CrapsGame
extends GameModule

# Production casino/street Craps host. It owns table persistence, sealed action
# routing, surface interaction, rituals, advantage play, and rules projection.

const Practice := preload("res://scripts/games/craps/craps_practice_table.gd")
const PracticeLayout := preload("res://scripts/games/craps/craps_felt_layout.gd")
const PracticeMotion := preload("res://scripts/games/craps/craps_shooter_motion.gd")
const PracticeGuide := preload("res://scripts/games/craps/craps_table_guide.gd")
const CrapsRulesScript := preload("res://scripts/games/craps/craps_rules.gd")
const CrapsSurfaceViewModelScript := preload("res://scripts/games/craps/craps_surface_view_model.gd")
const TableGameVisualsScript := preload("res://scripts/games/table_game_visuals.gd")

const ROLL_CHANNEL := "craps_roll"
const THROW_ACTION := "craps_throw"
const AUTO_THROW_ACTION := "craps_practice_auto_throw"
const AUTO_THROW_ROLL := "craps_practice_auto_roll"
const AUTO_THROW_GAP_MSEC := 270
const PRACTICE_MAX_PATRONS := 6
const THROW_REGION := Rect2(260, 112, 330, 142)
const THROW_MIN_DISTANCE := 34.0
const THROW_MAX_DISTANCE := 360.0


static func is_table_practice(environment: Dictionary) -> bool:
	var flags: Dictionary = JsonCoerceScript._copy_dict(environment.get("local_narrative_flags", {}))
	return environment.get("id", "") == "practice_craps" and bool(flags.get("practice_session", false)) \
		and bool(flags.get("craps_table_practice", false))


func enter(run_state: RunState, environment: Dictionary) -> Dictionary:
	var result := super.enter(run_state, environment)
	var table := _table_state_preview(run_state, environment)
	if _is_street_variant(environment):
		var variant := _street_config()
		var guidance := _dict(variant.get("guidance", {}))
		var seen_flag := str(guidance.get("seen_flag", "street_craps_guidance_seen"))
		var lines := _string_array(guidance.get("lines", []))
		if run_state != null and not bool(run_state.narrative_flags.get(seen_flag, false)) and not lines.is_empty():
			var line_index := _stable_hash("%s:%s" % [str(run_state.seed_value), seen_flag]) % lines.size()
			result["message"] = "%s palms the dice. \"%s\"" % [str(table.get("dealer_name", "The caller")), str(lines[line_index])]
		else:
			result["message"] = "%s opens the chalk ring. Cash only, %d to %d." % [
				str(table.get("dealer_name", "The caller")),
				int(table.get("table_minimum", 0)),
				int(table.get("table_maximum", 0)),
			]
		return result
	result["message"] = "%s sets the dice at %s. The minimum is %d chips." % [
		str(table.get("dealer_name", "The stickperson")),
		str(table.get("table_name", "the craps table")),
		int(table.get("table_minimum", 0)),
	]
	return result


func generate_environment_state(_run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	var config := _config()
	var street := _is_street_variant(environment)
	var variant := _street_config() if street else {}
	var rules := _dict(config.get("rules", {})).duplicate(true)
	var economic: Dictionary = environment.get("economic_profile", {}) if typeof(environment.get("economic_profile", {})) == TYPE_DICTIONARY else {}
	var authored_minimum := int(variant.get("minimum_stake", config.get("minimum_stake", 1)))
	var authored_maximum := int(variant.get("maximum_stake", config.get("maximum_stake", authored_minimum)))
	var table_minimum := maxi(authored_minimum, GameModule.stake_floor_for_game(environment, get_id(), authored_minimum))
	var table_maximum := maxi(table_minimum, mini(authored_maximum, GameModule.stake_ceiling_for_game(environment, get_id(), authored_maximum)))
	var table := {
		"schema": "craps_table_state",
		"version": int(config.get("state_version", 1)),
		"table_name": str(rng.pick(_array(variant.get("circle_names", config.get("table_names", []))), "The Chalk Ring" if street else "Marble Dice")),
		"dealer_name": str(rng.pick(_array(variant.get("caller_names", config.get("dealer_names", []))), "The caller" if street else "The stickperson")),
		"table_minimum": maxi(table_minimum, int(economic.get("stake_floor", table_minimum))),
		"table_maximum": table_maximum if street else maxi(table_maximum, int(economic.get("stake_ceiling", table_maximum))),
		"chip_denominations": _int_array(variant.get("denominations", config.get("chip_denominations", []))),
		"rules": rules,
		"point": 0,
		"working_bets": _empty_working_bets(),
		"working_bet_funding_version": 1,
		"working_bet_funding": {},
		"roll_count": 0,
		"roll_history": [],
		"last_roll": {},
		"last_result": {},
		"hot_shooter_streak": 0,
		"table_energy": int(rules.get("table_energy_min", 0)),
		"last_committed_bets": {},
		"last_resolved_bets": {},
		"ritual_sequence": 0,
		"patrons": _generate_table_group(rng, street),
		"shooter_index": 0,
		"shooter_rotation_count": 0,
		"npc_bets": [],
		"last_table_chatter": {},
		"table_chatter_history": [],
		"last_chatter_roll": -99,
		"normalized_version": int(config.get("state_version", 1)),
	}
	if street:
		table["variant_id"] = "street_craps"
		table["street_dispersed"] = false
		table["street_disperse_reason"] = ""
	return table


func actions(run_state: RunState, environment: Dictionary) -> Dictionary:
	var result: Dictionary = super.actions(run_state, environment)
	var table := _table_state_preview(run_state, environment)
	if not _is_street_table(table, environment):
		return result
	# The chalk ring already owns its limits. Its surrounding Alley can have a
	# zero generic ceiling, which must not reject an enabled, legal table wager
	# at the host boundary before the Craps resolver can validate and fund it.
	var table_ceiling := maxi(0, int(table.get("table_maximum", 0)))
	var wager_ceiling := mini(table_ceiling, _wager_capacity(run_state, environment))
	var economy_ceiling := run_state.economy_stake_ceiling(table_ceiling)
	result["stake_floor"] = int(table.get("table_minimum", 0))
	result["stake_ceiling"] = wager_ceiling
	result["base_stake_ceiling"] = table_ceiling
	result["economy_stake_ceiling"] = economy_ceiling
	result["economy_pressure_applied"] = economy_ceiling < wager_ceiling
	return result


func cheat_actions(run_state: RunState, environment: Dictionary) -> Array:
	var actions := super.cheat_actions(run_state, environment)
	if not _is_street_variant(environment):
		return actions
	var street_actions: Array = []
	for action_value in actions:
		if typeof(action_value) == TYPE_DICTIONARY and str((action_value as Dictionary).get("id", "")) == "dice_setting":
			street_actions.append((action_value as Dictionary).duplicate(true))
	return street_actions


func surface_state(run_state: RunState, environment: Dictionary, ui_state: Dictionary = {}) -> Dictionary:
	var table := _table_state_preview(run_state, environment)
	var street := _is_street_table(table, environment)
	var dispersed := street and bool(table.get("street_dispersed", false))
	var warning_reason := _street_disperse_reason(run_state, environment, 0) if street and not dispersed else ""
	var warning := not warning_reason.is_empty()
	var practice := is_table_practice(environment)
	var currency := "chips" if practice else GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	var rules := _dict(table.get("rules", {}))
	var pending := _pending_bets(ui_state.get("craps_pending_bets", {}))
	var selected_chip := int(ui_state.get("selected_chip", _first_chip(table)))
	var bet_page := str(ui_state.get("craps_bet_page", "line"))
	if bet_page not in ["line", "numbers", "props", "odds"]:
		bet_page = "line"
	var targets := _street_bet_targets(table, rules) if street else CrapsSurfaceViewModelScript.bet_targets(table, rules)
	for target_value in targets:
		if typeof(target_value) != TYPE_DICTIONARY:
			continue
		var target: Dictionary = target_value
		if bool(target.get("enabled", false)):
			var validation := CrapsRulesScript.can_place_bet(str(target.get("id", "")), selected_chip, table, pending, rules)
			target["enabled"] = bool(validation.get("ok", false))
			target["disabled_reason"] = "" if bool(validation.get("ok", false)) else str(validation.get("message", "Unavailable now."))
	if dispersed or warning:
		for target_value in targets:
			if typeof(target_value) == TYPE_DICTIONARY:
				(target_value as Dictionary)["enabled"] = false
	var total_wager := CrapsRulesScript.pending_wager_total(pending)
	var last_roll := _dict(table.get("last_roll", {}))
	var roll_started := int(last_roll.get("resolved_at_msec", 0))
	var duration := _roll_duration(environment)
	var now_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var roll_active := roll_started > 0 and now_msec >= roll_started and now_msec < roll_started + duration
	var presentation_phase := _presentation_phase(last_roll, now_msec, duration, dispersed, "warning" if warning else str(ui_state.get("craps_ritual_phase", "")))
	var setting_challenge := _dict(ui_state.get("craps_setting_challenge", {}))
	var switching_challenge := _dict(ui_state.get("craps_switching_challenge", {}))
	var setting_active := not setting_challenge.is_empty() and str(setting_challenge.get("skill_grade", "")).is_empty()
	var switching_active := not switching_challenge.is_empty() and str(switching_challenge.get("skill_grade", "")).is_empty()
	var last_result := _dict(table.get("last_result", {}))
	var accounting := CrapsRulesScript.wager_accounting(_array(last_result.get("bet_results", [])))
	var available_cash := int(run_state.bankroll) if run_state != null else 0
	var available_chips := int(run_state.grand_casino_chips) if run_state != null else 0
	var patrons := GameModule.patrons_with_talk_focus(_patrons_for_surface(table), ui_state.get("focused_talk_speaker", {}))
	var table_talk_active := false
	for patron_value in patrons:
		if typeof(patron_value) == TYPE_DICTIONARY and bool((patron_value as Dictionary).get("tell_active", false)):
			table_talk_active = true
			break
	if roll_active or table_talk_active:
		for target_value in targets:
			if typeof(target_value) == TYPE_DICTIONARY:
				(target_value as Dictionary)["enabled"] = false
				(target_value as Dictionary)["disabled_reason"] = "The dice are in motion." if roll_active else "Answer the table before placing another wager."
	var shooter := _current_shooter(table)
	var selected_working_id := str(ui_state.get("craps_selected_working_id", ""))
	var take_down_validation := CrapsRulesScript.can_take_down_bet(table, selected_working_id) if not selected_working_id.is_empty() else {"ok": false}
	var working_rows := CrapsSurfaceViewModelScript.working_rows(table)
	var working_page_count := maxi(1, int(ceil(float(working_rows.size()) / 5.0)))
	var working_page := clampi(int(ui_state.get("craps_working_page", 0)), 0, working_page_count - 1)
	var spec := GameModule.surface_spec({
		"surface_renderer": "craps",
		"surface_renderer_opaque": true,
		"surface_template": "shared_table_game_v1",
		"surface_life": "street_circle" if street else "immersive_table",
		"surface_cast": "circle_of_players" if street else "dealer_table",
		"surface_time_msec": now_msec,
		"surface_presentation_time_msec": int(ui_state.get("surface_presentation_time_msec", now_msec)),
		"reduce_motion": bool(ui_state.get("reduce_motion", false)),
		"surface_controls_native": true,
		"surface_stake_controls_required": true,
		"surface_embeds_outcomes": true,
		"surface_suppresses_game_result_burst": true,
		"interaction_locked": roll_active or table_talk_active,
		"surface_animates_idle": true,
		"surface_realtime_state_refresh": roll_active or setting_active or switching_active,
		"surface_dynamic_overlay_channels": [ROLL_CHANNEL],
		"surface_animation_channels": [GameModule.surface_animation_channel(
			ROLL_CHANNEL,
			str(last_roll.get("animation_id", "")) if roll_active else "",
			duration if roll_active else 0,
			roll_started,
			{"clock_source": "surface", "metadata": {"dice": _int_array(last_roll.get("dice", []))}}
		)],
		"surface_action_blocks": _surface_action_blocks(),
		"surface_action_bindings": {
			"legal": {"action": "craps_roll", "index": 0},
			"cheat": {"action": "craps_setting", "index": 0},
		},
		"native_selected_surface_actions": _selected_surface_actions(setting_challenge, switching_challenge),
		"surface_state_labels": [
			{"label": "Point", "value": "OFF" if int(table.get("point", 0)) == 0 else PlayerTextScript.whole_number(table.get("point", 0))},
			{"label": "New wagers", "value": "%d %s" % [total_wager, currency]},
			{"label": "Circle", "value": "SCATTERED" if dispersed else "LIVE"} if street else {"label": "Energy", "value": PlayerTextScript.whole_number(table.get("table_energy", 0))},
		],
		# Keep the shipped surface phase stable for existing legal-boundary and
		# animation consumers; ritual_phase carries the finer authored sequence.
		"phase": "dispersed" if dispersed else "rolling" if roll_active else "betting",
		"ritual_phase": presentation_phase,
		"ritual_sequence": int(table.get("ritual_sequence", 0)),
		"bet_page": bet_page,
		"bet_pages": ["line", "numbers", "props", "odds"],
		"table_name": str(table.get("table_name", "Craps")),
		"dealer_name": str(table.get("dealer_name", "Stickperson")),
		"point": int(table.get("point", 0)),
		"point_puck": {"on": int(table.get("point", 0)) != 0, "number": int(table.get("point", 0))},
		"craps_bet_page": bet_page,
		"craps_bet_pages": ["line", "numbers", "props", "odds"],
		"bet_targets": targets,
		"craps_pending_bets": pending,
		"working_bets": _dict(table.get("working_bets", {})).duplicate(true),
		"working_bet_rows": working_rows,
		"working_bet_page": working_page,
		"working_bet_page_count": working_page_count,
		"selected_working_id": selected_working_id,
		"can_take_down": bool(take_down_validation.get("ok", false)) and not roll_active and not table_talk_active and not dispersed and not warning,
		"take_down_reason": str(take_down_validation.get("message", "Select a removable working wager.")),
		"selected_chip": selected_chip,
		"selected_stake": selected_chip,
		"chip_denominations": _chip_denominations(table),
		"total_wager_cost": total_wager,
		"craps_total_wager": total_wager,
		"available_cash": available_cash,
		"available_chips": available_chips,
		"available_funds": _wager_capacity(run_state, environment),
		"currency": currency,
		"at_risk_working_stake": _working_wager_total(table.get("working_bets", {})),
		"last_returned_stake": int(accounting.get("returned_stake", 0)),
		"last_payout": int(accounting.get("payout", 0)),
		"last_lost_stake": int(accounting.get("lost", 0)),
		"last_net": int(last_result.get("bankroll_delta", 0)),
		"table_minimum": int(table.get("table_minimum", 0)),
		"table_maximum": int(table.get("table_maximum", 0)),
		"can_roll": (warning or _can_roll(table, pending)) and not roll_active and not table_talk_active and not dispersed,
		"can_pass_dice": str(shooter.get("id", "player")) == "player" and int(table.get("point", 0)) == 0 and not roll_active and not table_talk_active and not dispersed and not warning,
		"can_clear": not pending.is_empty() and not roll_active and not table_talk_active and not dispersed and not warning,
		"can_undo": not _dictionary_array(ui_state.get("craps_pending_history", [])).is_empty() and not roll_active and not table_talk_active and not dispersed and not warning,
		"can_remove": not pending.is_empty() and not roll_active and not table_talk_active and not dispersed and not warning,
		"can_repeat": not _dict(table.get("last_committed_bets", {})).is_empty() and pending.is_empty() and not roll_active and not table_talk_active and not dispersed and not warning,
		"can_rebet": not _dict(table.get("last_resolved_bets", {})).is_empty() and pending.is_empty() and not roll_active and not table_talk_active and not dispersed and not warning,
		"last_roll": last_roll.duplicate(true),
		"last_result": last_result.duplicate(true),
		"roll_history": CrapsSurfaceViewModelScript.roll_history_rows(table.get("roll_history", []), int(_config().get("visible_history_limit", 0))),
		"hot_shooter_streak": int(table.get("hot_shooter_streak", 0)),
		"table_energy": int(table.get("table_energy", 0)),
		"patrons": patrons,
		"npc_bets": _dictionary_array(table.get("npc_bets", [])),
		"shooter": shooter,
		"shooter_name": str(shooter.get("name", "You")),
		"player_is_shooter": str(shooter.get("id", "player")) == "player",
		"shooter_rotation_count": int(table.get("shooter_rotation_count", 0)),
		"last_table_chatter": _dict(table.get("last_table_chatter", {})).duplicate(true),
		"table_talk_active": table_talk_active,
		"working_on_come_out": bool(ui_state.get("craps_working_on_come_out", _dict(table.get("working_bets", {})).get("working_on_come_out", false))),
		"ritual_actors": _ritual_actors(table, street, warning),
		"ritual_scene_objects": _ritual_scene_objects(table, street, presentation_phase),
		"ritual_energy_tier": _energy_tier(table),
		"craps_setting_available": _setting_available(run_state, environment) and not dispersed,
		"craps_switching_available": _switching_available(run_state) and not street and not dispersed,
		"craps_setting_challenge": setting_challenge.duplicate(true),
		"craps_switching_challenge": switching_challenge.duplicate(true),
		"craps_setting_item_modifiers": skill_item_modifier_badges(run_state, _string_array(_dict(_config().get("setting", {})).get("item_effect_keys", []))),
		"craps_switching_item_modifiers": skill_item_modifier_badges(run_state, _string_array(_dict(_config().get("switching", {})).get("item_effect_keys", []))),
		"result_message": str(last_result.get("message", "")),
		"table_notice": _table_notice(table, pending, street, currency),
		"surface_audio": GameModule.surface_audio_spec({
			"profile_id": "craps_table",
			"selection_seed": run_state.seed_value if run_state != null else 1,
			"action_cues": {
				"craps_bet": "chip_place", "craps_chip": "chip_place", "craps_remove": "chip_collect",
				"craps_clear": "chip_collect", "craps_undo": "chip_collect", "craps_repeat": "chip_place",
				"craps_rebet": "chip_place", "craps_roll": "dice_shake", "craps_throw": "dice_roll",
				"craps_pass_dice": "dice_shake",
				"craps_bet_page": "chip_place", "craps_working_toggle": "chip_place",
				"craps_working_select": "chip_place", "craps_working_page": "chip_place", "craps_take_down": "chip_collect",
				"surface_stake_up": "chip_place", "surface_stake_down": "chip_collect",
			},
			"state_sync": {"method": "craps_table_state", "roll_animation_channel": ROLL_CHANNEL},
		}),
	})
	spec["craps_table_practice"] = Practice.view(table, spec, ui_state, run_state.suspicion_level() if run_state != null else 0, practice)
	spec["craps_use_tabletop"] = practice or (not warning and not dispersed and not bool(ui_state.get("craps_all_controls", false)))
	var prior_shooter := _dict(last_roll.get("shooter", table.get("last_shooter", shooter)))
	spec["craps_last_shooter"] = prior_shooter
	spec["craps_roll_receipt"] = _dict(table.get("practice_roll_receipt" if practice else "craps_roll_receipt", {})).duplicate(true)
	spec["craps_prior_receipt"] = _dict(table.get("practice_prior_receipt" if practice else "craps_prior_receipt", {})).duplicate(true)
	spec["craps_payout_open"] = practice and not roll_active and _practice_payout_pending(table, ui_state)
	spec["craps_patron_count"] = table.patrons.size()
	spec["craps_max_patrons"] = PRACTICE_MAX_PATRONS
	spec["craps_can_change_patrons"] = practice and not roll_active and not table_talk_active and int(table.point) == 0 and int(ui_state.get(AUTO_THROW_ROLL, 0)) == 0
	spec["can_pass_dice"] = bool(spec.can_pass_dice) and (not practice or not table.patrons.is_empty())
	var style := PracticeMotion.habit(prior_shooter)
	var seconds := float(duration) / 1000.0
	spec["craps_contact_times"] = [float(style[1]) * seconds, float(style[2]) * seconds, float(style[3]) * seconds, PracticeMotion.LAND * seconds]
	spec["room_focus_size"] = Practice.BOARD
	spec["craps_practice_auto_enabled"] = practice and int(ui_state.get(AUTO_THROW_ROLL, 0)) > 0
	spec["surface_pointer_coalesce_moves"] = bool(spec.craps_use_tabletop)
	spec["craps_chip_drag"] = ui_state.get("craps_chip_drag", Vector2.INF)
	spec["craps_chip_drag_index"] = int(ui_state.get("craps_chip_drag_index", -1))
	spec["craps_dice_drag"] = ui_state.get("craps_throw_position", Vector2.INF)
	if practice:
		spec.surface_audio.profile_id = "craps_felt"
		spec.surface_audio.state_sync.method = "craps_felt_state"
		spec.surface_audio.state_sync.audible_with_reduce_motion = true
		spec.surface_audio.action_cues = {"craps_practice_prepare": "prepare", "craps_practice_wait": "prepare"}
	if street:
		spec["craps_variant"] = "street_craps"
		spec["street_presentation"] = str(_street_config().get("presentation", "street_circle"))
		spec["currency"] = str(_street_config().get("currency", "cash"))
		spec["street_dispersed"] = dispersed
		spec["street_disperse_reason"] = str(table.get("street_disperse_reason", ""))
		spec["street_warning"] = warning
		spec["street_warning_reason"] = warning_reason
	return spec


func surface_realtime_state_patch(run_state: RunState, environment: Dictionary, ui_state: Dictionary, current_surface_state: Dictionary = {}) -> Dictionary:
	var table := _peek_table_state(environment)
	var last_roll := _dict(table.get("last_roll", {}))
	var published_roll := _dict(current_surface_state.get("last_roll", {}))
	var started := int(last_roll.get("resolved_at_msec", 0))
	var now_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var duration := _roll_duration(environment)
	if str(current_surface_state.get("phase", "")) != "rolling" \
			or started <= 0 or now_msec < started or now_msec >= started + duration \
			or int(published_roll.get("resolved_at_msec", 0)) != started \
			or str(published_roll.get("animation_id", "")) != str(last_roll.get("animation_id", "")):
		# Rebuild at the motion boundary. This re-enables wagers and publishes
		# the unlocked payout and practice controls from the committed roll.
		return surface_state(run_state, environment, ui_state)
	var phase := _presentation_phase(last_roll, now_msec, duration, false)
	var patch := {
		"surface_time_msec": now_msec,
		"surface_presentation_time_msec": int(ui_state.get("surface_presentation_time_msec", now_msec)),
	}
	# The already-published channel drives the dice and stickperson. Only the
	# named animation phase changes inside its active window.
	if phase != str(current_surface_state.get("ritual_phase", "")):
		patch["ritual_phase"] = phase
		patch["ritual_scene_objects"] = _ritual_scene_objects(table, _is_street_table(table, environment), phase)
	var practice := _dict(current_surface_state.get("craps_table_practice", {}))
	var heat := run_state.suspicion_level() if run_state != null else 0
	if not practice.is_empty() and int(practice.get("heat", 0)) != heat:
		var updated_practice := practice.duplicate(false)
		updated_practice["heat"] = heat
		patch["craps_table_practice"] = updated_practice
	return patch


func draw_surface(surface, state: Dictionary, _render_context: Dictionary = {}) -> bool:
	if bool(state.get("craps_use_tabletop", false)):
		surface.surface_begin_design_space(Practice.BOARD)
		Practice.draw(surface, state)
		surface.surface_end_design_space()
		return true
	if str(state.get("craps_variant", "")) == "street_craps":
		return _draw_street_surface(surface, state)
	surface.surface_begin_design_space(Practice.BOARD)
	var room_note := "POINT %s" % ("OFF" if int(state.get("point", 0)) == 0 else PlayerTextScript.whole_number(state.get("point", 0)))
	TableGameVisualsScript.draw_room(surface, state, str(state.get("table_name", "CRAPS")), "FULL TABLE CRAPS", room_note)
	TableGameVisualsScript.draw_table(surface)
	_draw_idle_rail_motion(surface)
	_draw_casino_ritual_cast(surface, state)
	_draw_bet_page_tabs(surface, state, true)
	_draw_targets(surface, state, true)
	_draw_point_puck(surface, state)
	_draw_dice(surface, state)
	_draw_history(surface, state)
	_draw_working_bets(surface, state)
	_draw_controls(surface, state)
	Practice.draw_live_view_button(surface, state, Rect2(770, 425, 108, 36), "Tabletop")
	surface.surface_end_design_space()
	return true


func surface_motion_signature(surface, _surface_state: Dictionary) -> Dictionary:
	var motion := _idle_rail_motion(surface)
	return {
		"rail_marker_x_tenth": int(round(float(motion.get("marker_x", 0.0)) * 10.0)),
		"rail_glow_milli": int(round(float(motion.get("glow", 0.0)) * 1000.0)),
	}


func surface_action_command(surface_action: String, index: int, _confirm_requested: bool, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	var table := _table_state_preview(run_state, environment)
	var session := ui_state.duplicate(true)
	var street := _is_street_table(table, environment)
	if street and bool(table.get("street_dispersed", false)):
		return _message_command(session, "The chalk ring is empty for the rest of tonight.")
	if not _dict(ui_state.get("focused_talk_speaker", {})).is_empty():
		return _message_command(session, "Answer the table before returning to the felt.")
	var pending := _pending_bets(session.get("craps_pending_bets", {}))
	var last_roll := _dict(table.get("last_roll", {}))
	var now_msec := GameModule.deterministic_time_msec(run_state, session)
	var roll_duration := _roll_duration(environment)
	var roll_active := int(last_roll.get("resolved_at_msec", 0)) > 0 and now_msec >= int(last_roll.get("resolved_at_msec", 0)) and now_msec < int(last_roll.get("resolved_at_msec", 0)) + roll_duration
	var practice := is_table_practice(environment)
	if practice and not roll_active and _practice_payout_pending(table, session):
		if surface_action == "craps_practice_payout_continue":
			session["craps_practice_payout_seen"] = int(table.roll_count)
			session["craps_practice_payout_page"] = 0
		elif surface_action == "craps_practice_payout_page":
			session["craps_practice_payout_page"] = maxi(0, index)
		else:
			return {"handled": false}
		return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true})
	if practice and surface_action == "craps_practice_patrons":
		if roll_active or int(table.point) != 0 or int(session.get(AUTO_THROW_ROLL, 0)) > 0:
			return _message_command(session, "Change the patron count between hands.")
		_set_practice_patrons(environment, table, clampi(index, 0, PRACTICE_MAX_PATRONS))
		session["craps_practice_actor"] = ""
		return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true})
	if (practice or not roll_active) and surface_action == "craps_practice_receipt":
		session["craps_practice_receipt_open"] = not bool(session.get("craps_practice_receipt_open", false))
		session["craps_practice_receipt_page"] = 0
		return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true})
	if (practice or not roll_active) and surface_action == "craps_practice_receipt_page":
		session["craps_practice_receipt_page"] = maxi(0, index)
		return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true})
	if practice and surface_action == AUTO_THROW_ACTION:
		if int(session.get(AUTO_THROW_ROLL, 0)) > 0:
			return _stop_practice_auto_throw(session)
		if roll_active or not _can_roll(table, pending):
			return _message_command(session, "Auto throw needs the dice ready to roll.")
		return _practice_auto_throw(table, session, pending)
	if practice and surface_action.begins_with("craps_practice_"):
		if roll_active:
			return _message_command(session, "Wait for the dice to settle.")
		session[AUTO_THROW_ROLL] = 0
		return _practice_action(surface_action, index, session, run_state, table, pending)
	if roll_active and surface_action in ["craps_bet", "craps_chip", "craps_clear", "craps_remove", "craps_undo", "craps_repeat", "craps_rebet", "craps_roll", "craps_throw", "craps_pass_dice", "craps_setting", "craps_switch", "craps_bet_page", "craps_working_toggle", "craps_working_select", "craps_working_page", "craps_take_down"]:
		return _message_command(session, "The dice are in motion; the stickperson returns that input without charge.")
	if practice:
		session[AUTO_THROW_ROLL] = 0
	var warning_reason := _street_disperse_reason(run_state, environment, 0) if street else ""
	if not warning_reason.is_empty():
		if surface_action == "craps_roll":
			session["craps_ritual_phase"] = "warning"
			return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true, "message": "The lookout calls the warning. Break up now; every unresolved stake returns at face value.", "surface_audio_cue": "dice_shake"})
		if surface_action == "craps_throw":
			return _throw_resolve_command(session, pending)
		return _message_command(session, "No new cash crosses the ring after the lookout's warning.")
	match surface_action:
		"craps_tabletop_controls":
			if roll_active or practice:
				return {"handled": false}
			session["craps_all_controls"] = not bool(session.get("craps_all_controls", false))
			session["craps_practice_receipt_open"] = false
			return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true})
		"craps_practice_talk", "craps_practice_close", "craps_practice_bets", "craps_practice_numbers":
			return {"handled": false} if roll_active else _practice_action(surface_action, index, session, run_state, table, pending)
		"craps_bet_page":
			var pages := ["line", "numbers", "props", "odds"]
			session["craps_bet_page"] = pages[clampi(index, 0, pages.size() - 1)]
			return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true, "message": "%s bets are on the felt." % str(session["craps_bet_page"]).capitalize()})
		"craps_working_toggle":
			var working_now := bool(session.get("craps_working_on_come_out", _dict(table.get("working_bets", {})).get("working_on_come_out", false)))
			session["craps_working_on_come_out"] = not working_now
			return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true, "message": "Place, buy, lay, big, and hardway bets are %s on the next come-out." % ("WORKING" if not working_now else "OFF")})
		"craps_working_select":
			var rows := CrapsSurfaceViewModelScript.working_rows(table)
			if index < 0 or index >= rows.size():
				return _message_command(session, "That working wager is no longer on the layout.")
			var row: Dictionary = rows[index]
			var working_id := str(row.get("id", ""))
			session["craps_selected_working_id"] = working_id
			var validation := CrapsRulesScript.can_take_down_bet(table, working_id)
			var message := "Selected %s. Choose TAKE DOWN to return it." % str(row.get("label", "wager")) if bool(validation.get("ok", false)) else str(validation.get("message", "That wager cannot be removed."))
			return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true, "message": message})
		"craps_working_page":
			var rows := CrapsSurfaceViewModelScript.working_rows(table)
			var page_count := maxi(1, int(ceil(float(rows.size()) / 5.0)))
			var current_page := clampi(int(session.get("craps_working_page", 0)), 0, page_count - 1)
			session["craps_working_page"] = posmod(current_page + (-1 if index == 0 else 1), page_count)
			return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true})
		"craps_take_down":
			var working_id := str(session.get("craps_selected_working_id", ""))
			var validation := CrapsRulesScript.can_take_down_bet(table, working_id)
			if not bool(validation.get("ok", false)):
				return _message_command(session, str(validation.get("message", "Select a removable working wager.")))
			session["craps_take_down_id"] = working_id
			session.erase("craps_selected_working_id")
			return GameModule.surface_command({
				"ui_state": session,
				"action_id": "take_down_craps_bet",
				"action_kind": "legal",
				"set_stake": 0,
				"skip_stake_validation": true,
				"resolve": true,
				"preserve_surface_ui_state": true,
				"surface_audio_cue": "chip_collect",
			})
		"craps_pass_dice":
			if practice and table.patrons.is_empty():
				return _message_command(session, "There is nobody at the table to pass the dice to.")
			if str(_current_shooter(table).get("id", "player")) != "player" or int(table.get("point", 0)) != 0:
				return _message_command(session, "The dice can only be passed before your come-out roll.")
			return GameModule.surface_command({
				"ui_state": session,
				"action_id": "pass_craps_dice",
				"action_kind": "legal",
				"set_stake": 0,
				"skip_stake_validation": true,
				"resolve": true,
				"preserve_surface_ui_state": true,
				"surface_audio_cue": "dice_shake",
			})
		"craps_bet":
			var targets := _street_bet_targets(table, _dict(table.get("rules", {}))) if street else CrapsSurfaceViewModelScript.bet_targets(table, _dict(table.get("rules", {})))
			if index < 0 or index >= targets.size():
				return _message_command(session, "That wager is not available.")
			var target: Dictionary = targets[index]
			if not bool(target.get("enabled", false)):
				return _message_command(session, "That wager is not working in this phase.")
			var bet_id := str(target.get("id", ""))
			var chip := int(session.get("selected_chip", _first_chip(table)))
			var validation := CrapsRulesScript.can_place_bet(bet_id, chip, table, pending, _dict(table.get("rules", {})))
			if not bool(validation.get("ok", false)):
				return _message_command(session, str(validation.get("message", "The wager is not available.")))
			if CrapsRulesScript.pending_wager_total(pending) + chip > _wager_capacity(run_state, environment):
				return _message_command(session, "That wager exceeds the funds available for this table.")
			_push_pending_history(session, pending)
			pending[bet_id] = int(pending.get(bet_id, 0)) + chip
			session["craps_pending_bets"] = pending
			session["craps_last_pending_id"] = bet_id
			return GameModule.surface_command({"ui_state": session, "surface_audio_cue": "chip_place"})
		"craps_chip":
			var chips := _chip_denominations(table)
			if chips.is_empty():
				return _message_command(session, "No chip rack is posted.")
			if index >= 0 and index < chips.size():
				session["selected_chip"] = int(chips[index])
			else:
				var current := int(session.get("selected_chip", chips[0]))
				var chip_index := chips.find(current)
				session["selected_chip"] = int(chips[(chip_index + 1) % chips.size()])
			return GameModule.surface_command({"ui_state": session, "set_stake": int(session["selected_chip"]), "surface_audio_cue": "chip_place"})
		"craps_clear":
			_push_pending_history(session, pending)
			session["craps_pending_bets"] = {}
			return GameModule.surface_command({"ui_state": session, "surface_audio_cue": "chip_collect"})
		"craps_remove":
			if pending.is_empty():
				return _message_command(session, "There is no pending wager to correct.")
			var remove_id := _pending_id_for_correction(pending, str(session.get("craps_last_pending_id", "")))
			var remove_amount := mini(int(pending.get(remove_id, 0)), int(session.get("selected_chip", _first_chip(table))))
			_push_pending_history(session, pending)
			pending[remove_id] = int(pending.get(remove_id, 0)) - remove_amount
			if int(pending.get(remove_id, 0)) <= 0:
				pending.erase(remove_id)
			session["craps_pending_bets"] = pending
			return GameModule.surface_command({"ui_state": session, "surface_audio_cue": "chip_collect", "message": "%d returned from %s." % [remove_amount, remove_id.replace("_", " ").capitalize()]})
		"craps_undo":
			var history := _dictionary_array(session.get("craps_pending_history", []))
			if history.is_empty():
				return _message_command(session, "There is no pending change to undo.")
			session["craps_pending_bets"] = history.pop_back()
			session["craps_pending_history"] = history
			return GameModule.surface_command({"ui_state": session, "surface_audio_cue": "chip_collect", "message": "The last pending change is undone."})
		"craps_repeat", "craps_rebet":
			var source_key := "last_committed_bets" if surface_action == "craps_repeat" else "last_resolved_bets"
			var repeated := _pending_bets(table.get(source_key, {}))
			if repeated.is_empty():
				return _message_command(session, "There is no eligible wager set to restore.")
			var repeated_validation := _validate_pending_bets(table, repeated, street)
			if not bool(repeated_validation.get("ok", false)):
				return _message_command(session, str(repeated_validation.get("message", "That wager set is not legal in this phase.")))
			if CrapsRulesScript.pending_wager_total(repeated) > _wager_capacity(run_state, environment):
				return _message_command(session, "That wager set exceeds the funds available now.")
			_push_pending_history(session, pending)
			session["craps_pending_bets"] = repeated
			return GameModule.surface_command({"ui_state": session, "surface_audio_cue": "chip_place", "message": "The eligible wager set is staged again."})
		"craps_roll", "craps_throw":
			# The established legal action remains the keyboard/controller and
			# reduced-motion equivalent. It resolves through the normal boundary;
			# pointer throws use the same action id and settlement path.
			if not _can_roll(table, pending):
				return _message_command(session, "Back Pass or Don't Pass to shoot, or choose PASS DICE.")
			return _clean_throw(session, pending, practice)
		"craps_setting":
			return _timing_command("setting", session, run_state, table, environment)
		"craps_switch":
			if street:
				return _message_command(session, "Nobody in this circle lets a second pair near the brick.")
			return _timing_command("switching", session, run_state, table, environment)
	return {"handled": false}


func _practice_action(action: String, index: int, session: Dictionary, run: RunState, table: Dictionary, pending: Dictionary) -> Dictionary:
	match action:
		"craps_practice_talk":
			var actors := Practice.actors(table, _current_shooter(table))
			if index >= 0 and index < actors.size():
				session["craps_practice_actor"] = actors[index].id
				session["craps_practice_gear"] = ""
		"craps_practice_close":
			session["craps_practice_actor"] = ""
			session["craps_practice_gear"] = ""
		"craps_practice_bets":
			session["craps_practice_quick"] = not bool(session.get("craps_practice_quick", false))
			session["craps_bet_page"] = "line"
			session["craps_practice_actor"] = ""
			session["craps_practice_gear"] = ""
		"craps_practice_numbers":
			session["craps_practice_number_mode"] = clampi(index, 0, PracticeLayout.NUMBER_MODES.size() - 1)
		"craps_practice_gear":
			session["craps_practice_actor"] = ""
			session["craps_practice_gear"] = "kit"
		"craps_practice_prepare":
			if session.get("craps_practice_gear", "") != "kit" or not _switching_available(run):
				return _message_command(session, "The switch requires Dice Calipers and a False-Bottom Cup.")
			if _current_shooter(table).get("id") != "player" or not _can_roll(table, pending):
				return _message_command(session, "Get the dice and back a line bet to prepare the switch.")
			session["craps_practice_gear"] = "ready"
		"craps_practice_wait":
			if session.get("craps_practice_gear", "") != "ready" or not Practice.watched(table, session):
				return _message_command(session, "The dealer is calling the bets. The window is open.")
			session["craps_practice_waited"] = true
		"craps_practice_commit", "craps_practice_switch_dice":
			if session.get("craps_practice_gear", "") != "ready" or not _switching_available(run) \
					or _current_shooter(table).get("id") != "player" or not _can_roll(table, pending):
				return _message_command(session, "Prepare an eligible switch on your throw first.")
			session["craps_switching_challenge"] = {"skill_grade": "miss" if Practice.watched(table, session) else "good"}
			session["craps_practice_gear"] = ""
			session["craps_practice_waited"] = false
			session["craps_pending_bets"] = pending
			return GameModule.surface_command({
				"ui_state": session, "action_id": "dice_switching", "action_kind": "cheat",
				"resolve": true, "preserve_surface_ui_state": true, "skip_stake_validation": pending.is_empty(),
				"set_stake": CrapsRulesScript.pending_wager_total(pending),
			})
		_:
			return {"handled": false}
	return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true})


func surface_pointer_uses_lightweight_ui_state(surface_action: String) -> bool:
	return surface_action in [THROW_ACTION, "craps_practice_chip", "craps_practice_toss"]


func surface_pointer_command(surface_action: String, index: int, phase: String, board_position: Vector2, ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> Dictionary:
	if surface_action in ["craps_practice_chip", "craps_practice_toss"]:
		return _tabletop_pointer(surface_action, index, phase, board_position, ui_state, run_state, environment)
	if surface_action != THROW_ACTION:
		return {"handled": false}
	var session := ui_state.duplicate(true)
	var table := _table_state_preview(run_state, environment)
	var pending := _pending_bets(session.get("craps_pending_bets", {}))
	if not _can_roll(table, pending):
		return _message_command(session, "Back Pass or Don't Pass to shoot, or choose PASS DICE.")
	if phase == "begin":
		if not THROW_REGION.has_point(board_position):
			return _message_command(session, "Begin the throw inside the marked dice lane.")
		session["craps_throw_origin"] = board_position
		session["craps_throw_position"] = board_position
		session["craps_ritual_phase"] = "dice_offered"
		return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true, "surface_audio_cue": "dice_shake"}, true)
	if phase == "cancel":
		return _reject_throw(session, "The stickperson gathers the incomplete throw. No wager is charged.")
	if phase == "move":
		if not session.has("craps_throw_origin"):
			return _reject_throw(session, "The dice remain in the stickperson's hand.")
		session["craps_throw_position"] = board_position
		session["craps_ritual_phase"] = "aiming_throw"
		return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true}, true)
	if phase != "end" or not session.has("craps_throw_origin"):
		return _reject_throw(session, "The dice remain in the stickperson's hand.")
	var origin: Vector2 = session.get("craps_throw_origin", board_position)
	var distance := origin.distance_to(board_position)
	if distance < THROW_MIN_DISTANCE or distance > THROW_MAX_DISTANCE or board_position.y >= origin.y - 8.0:
		return _reject_throw(session, "That release does not reach the far wall. The dice come back; no wager is charged.")
	session.erase("craps_throw_origin")
	session.erase("craps_throw_position")
	session["craps_throw_vector"] = board_position - origin
	session["craps_ritual_phase"] = "aiming_throw"
	return _throw_resolve_command(session, pending, true)


func _tabletop_pointer(action: String, index: int, phase: String, position: Vector2, ui_state: Dictionary, run: RunState, environment: Dictionary) -> Dictionary:
	var session := ui_state.duplicate(false)
	var patch: Dictionary = {}
	if phase == "begin" and int(session.get(AUTO_THROW_ROLL, 0)) > 0:
		session[AUTO_THROW_ROLL] = 0
		patch["craps_practice_auto_enabled"] = false
	if action == "craps_practice_chip":
		if phase == "begin" or phase == "move":
			session["craps_chip_drag"] = position
			session["craps_chip_drag_index"] = index
			patch.merge({"craps_chip_drag": position, "craps_chip_drag_index": index})
		else:
			session.erase("craps_chip_drag")
			session.erase("craps_chip_drag_index")
			patch = {"craps_chip_drag": Vector2.INF, "craps_chip_drag_index": -1}
			if phase == "end":
				var selection := surface_action_command("craps_chip", index, false, session, run, environment)
				var table := _table_state_preview(run, environment)
				var rules := _dict(table.get("rules", {}))
				var targets := _street_bet_targets(table, rules) if _is_street_table(table, environment) else CrapsSurfaceViewModelScript.bet_targets(table, rules)
				var mode := clampi(int(session.get("craps_practice_number_mode", 0)), 0, PracticeLayout.NUMBER_MODES.size() - 1)
				var target := PracticeLayout.bet_at(position, targets, mode)
				if target >= 0:
					return surface_action_command("craps_bet", target, false, selection.get("ui_state", session), run, environment)
				return selection
	elif action == "craps_practice_toss":
		if phase == "begin":
			session["craps_throw_origin"] = position
		if phase == "begin" or phase == "move":
			session["craps_throw_position"] = position
			patch["craps_dice_drag"] = position
		else:
			var origin: Vector2 = session.get("craps_throw_origin", position)
			session.erase("craps_throw_origin")
			session.erase("craps_throw_position")
			patch["craps_dice_drag"] = Vector2.INF
			if phase == "end" and position.y < origin.y - 18 and origin.distance_to(position) > 32:
				session["craps_throw_vector"] = position - origin
				session["craps_release_point"] = [position.x, position.y]
				return surface_action_command(THROW_ACTION, -1, false, session, run, environment)
	else:
		return {"handled": false}
	return GameModule.surface_command({"ui_state": session, "surface_state_patch": patch, "preserve_surface_ui_state": true}, true)


func surface_uses_auto_tick() -> bool:
	return true


func surface_auto_tick_may_be_active(retained_ui_state: Dictionary) -> bool:
	return int(retained_ui_state.get(AUTO_THROW_ROLL, 0)) > 0


func surface_auto_tick_state_keys() -> Array:
	return [AUTO_THROW_ROLL, "craps_practice_payout_seen"]


func surface_needs_auto_tick(ui_state: Dictionary, run_state: RunState, environment: Dictionary) -> bool:
	var expected := int(ui_state.get(AUTO_THROW_ROLL, 0))
	if expected == 0 or not is_table_practice(environment):
		return false
	var table := _dict(_dict(environment.get("game_states", {})).get(get_id(), {}))
	if int(table.get("roll_count", 0)) != expected:
		return true
	var last_roll := _dict(table.get("last_roll", {}))
	var end_msec := int(last_roll.get("resolved_at_msec", 0)) + PracticeMotion.DURATION_MSEC
	if int(table.get("point", 0)) != 0 and _working_wager_total(table.get("working_bets", {})) > 0 and _practice_payout_pending(table, ui_state):
		return false
	return GameModule.deterministic_time_msec(run_state, ui_state) >= end_msec + AUTO_THROW_GAP_MSEC


func surface_auto_action_command(ui_state: Dictionary, _run_state: RunState, environment: Dictionary, _surface_status: Dictionary = {}) -> Dictionary:
	var session := ui_state.duplicate()
	var table := _dict(_dict(environment.get("game_states", {})).get(get_id(), {}))
	# Repeat only a committed throw within the same live point. A declined
	# first throw, chip placement, or table conversation ends the session.
	if int(table.get("roll_count", 0)) != int(session.get(AUTO_THROW_ROLL, 0)) \
			or int(table.get("point", 0)) == 0 \
			or _working_wager_total(table.get("working_bets", {})) <= 0 \
			or not _dict(session.get("focused_talk_speaker", {})).is_empty() \
			or not _pending_bets(session.get("craps_pending_bets", {})).is_empty():
		return _stop_practice_auto_throw(session)
	return _practice_auto_throw(table, session, {})


func _practice_payout_pending(table: Dictionary, session: Dictionary) -> bool:
	var latest := _dict(table.get("practice_roll_receipt", {}))
	return int(latest.get("paid", 0)) > 0 and int(table.get("roll_count", 0)) > int(session.get("craps_practice_payout_seen", 0))


func _practice_auto_throw(table: Dictionary, session: Dictionary, pending: Dictionary) -> Dictionary:
	session[AUTO_THROW_ROLL] = int(table.get("roll_count", 0)) + 1
	return _clean_throw(session, pending, true)


func _clean_throw(session: Dictionary, pending: Dictionary, on_felt: bool) -> Dictionary:
	session["craps_practice_gear"] = ""
	session["craps_practice_actor"] = ""
	session["craps_practice_waited"] = false
	session["craps_ritual_phase"] = "aiming_throw"
	return _throw_resolve_command(session, pending, false, on_felt)


func _stop_practice_auto_throw(session: Dictionary) -> Dictionary:
	session[AUTO_THROW_ROLL] = 0
	return GameModule.surface_command({"ui_state": session, "preserve_surface_ui_state": true})


func _throw_resolve_command(session: Dictionary, pending: Dictionary, direct: bool = false, on_felt: bool = false) -> Dictionary:
	# An empty staged set is an explicit zero-new-wager throw, even when the
	# host retains a positive chip selection for placing the next wager.
	session["craps_pending_bets"] = pending
	var command := {
		"ui_state": session,
		"action_id": "roll_craps",
		"action_kind": "legal",
		"set_stake": CrapsRulesScript.pending_wager_total(pending),
		"skip_stake_validation": pending.is_empty(),
		"preserve_surface_ui_state": true,
	}
	if not on_felt:
		command["surface_audio_cue"] = "dice_roll"
	command["direct_resolve" if direct else "resolve"] = true
	return GameModule.surface_command(command, direct)


func _reject_throw(session: Dictionary, message: String) -> Dictionary:
	session.erase("craps_throw_origin")
	session.erase("craps_throw_position")
	session.erase("craps_throw_vector")
	session["craps_ritual_phase"] = "dice_offered"
	return GameModule.surface_command({
		"ui_state": session,
		"preserve_surface_ui_state": true,
		"message": message,
		"surface_audio_cue": "dice_shake",
	}, true)


func wager_cost_for_context(action_id: String, stake: int, _run_state: RunState, _environment: Dictionary, ui_state: Dictionary = {}) -> int:
	if action_id in ["take_down_craps_bet", "pass_craps_dice"]:
		return 0
	var pending_total := CrapsRulesScript.pending_wager_total(ui_state.get("craps_pending_bets", {}))
	return pending_total if ui_state.has("craps_pending_bets") else maxi(0, stake)


func resolve(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream) -> Dictionary:
	return resolve_with_context(action_id, stake, run_state, environment, rng, {})


func resolve_with_context(action_id: String, stake: int, run_state: RunState, environment: Dictionary, rng: RngStream, ui_state: Dictionary = {}) -> Dictionary:
	if not ["roll_craps", "take_down_craps_bet", "pass_craps_dice", "dice_setting", "dice_switching"].has(action_id):
		return _empty_result(action_id, stake, environment, "The stickperson does not recognize that call.")
	var table := _table_state(run_state, environment)
	var street := _is_street_table(table, environment)
	if action_id == "take_down_craps_bet":
		return _resolve_take_down(run_state, environment, table, str(ui_state.get("craps_take_down_id", ui_state.get("craps_selected_working_id", ""))), rng, street)
	if action_id == "pass_craps_dice":
		return _resolve_pass_dice(run_state, environment, table, rng, street)
	if street and action_id == "dice_switching":
		return _empty_result(action_id, stake, environment, "Street Craps offers the house dice only; no switch is available.")
	if street and bool(table.get("street_dispersed", false)):
		return _empty_result(action_id, stake, environment, "The chalk ring is empty for the rest of tonight.")
	var pending := _pending_bets(ui_state.get("craps_pending_bets", {}))
	if not ui_state.has("craps_pending_bets") and pending.is_empty() and stake > 0:
		if not street or int(table.get("point", 0)) == 0:
			pending["pass_line" if int(table.get("point", 0)) == 0 else "come"] = stake
	var pre_disperse_reason := _street_disperse_reason(run_state, environment, 0) if street else ""
	if not pre_disperse_reason.is_empty():
		return _resolve_street_disperse(run_state, environment, table, pending, pre_disperse_reason, rng)
	var pending_validation := _validate_pending_bets(table, pending, street)
	if not bool(pending_validation.get("ok", false)):
		return _empty_result(action_id, CrapsRulesScript.pending_wager_total(pending), environment, str(pending_validation.get("message", "Those wagers are not available.")))
	var total_wager := CrapsRulesScript.pending_wager_total(pending)
	if total_wager > _wager_capacity(run_state, environment):
		return _empty_result(action_id, total_wager, environment, "The wager exceeds the funds available at this table.")
	if not _can_roll(table, pending):
		return _empty_result(action_id, total_wager, environment, "The shooter must back Pass or Don't Pass before the come-out roll, or pass the dice.")
	var practice := is_table_practice(environment)
	var currency := "chips" if practice else GameModule.presentation_currency_for_game(run_state, get_id(), environment)
	var receipt_key := "practice_roll_receipt" if practice else "craps_roll_receipt"
	var prior_receipt := _dict(table.get(receipt_key, {}))
	if prior_receipt.is_empty():
		prior_receipt = PracticeGuide.legacy_receipt(
			_dict(table.get("last_roll", {})), _dict(table.get("last_result", {})),
			CrapsSurfaceViewModelScript.working_rows(table), currency)
	var working := _dict(table.get("working_bets", {})).duplicate(true)
	working["working_on_come_out"] = bool(ui_state.get("craps_working_on_come_out", working.get("working_on_come_out", false)))
	table["working_bets"] = working

	var cheat := _cheat_context(action_id, ui_state, run_state, environment, table)
	if not bool(cheat.get("ok", false)):
		return _empty_result(action_id, total_wager, environment, str(cheat.get("message", "That move is not ready.")))
	table["npc_bets"] = _npc_bets_for_roll(table)
	var shooter_before := _current_shooter(table)
	table["last_shooter"] = shooter_before.duplicate(true)
	var roll := CrapsRulesScript.roll_dice(rng, _dict(table.get("rules", {})), int(cheat.get("bias_permille", 0)))
	var funding_by_pending := _pending_wager_funding(run_state, environment, pending, street, _dict(ui_state.get("_host_wager_funding", {})))
	var settlement := CrapsRulesScript.settle_roll(table, pending, roll, _dict(table.get("rules", {})))
	_reconcile_working_bet_funding(table, pending, funding_by_pending, int(roll.get("total", 0)))
	var chatter_request := _react_table_to_roll(table, roll, settlement, shooter_before)
	table["last_committed_bets"] = pending.duplicate(true)
	table["last_resolved_bets"] = _resolved_rebet_set(pending, settlement)
	table["ritual_sequence"] = int(table.get("ritual_sequence", 0)) + 1
	var room_energy := _project_table_energy(environment, table)
	var settlement_delta := int(settlement.get("bankroll_delta", 0))
	var luck_payout_bonus := 0
	if settlement_delta > 0 and run_state != null:
		luck_payout_bonus = run_state.luck_payout_bonus(maxi(1, total_wager), true) + _item_effect_total("win_bonus", run_state)
	var bankroll_delta := settlement_delta + luck_payout_bonus + int(cheat.get("bankroll_delta", 0))
	var suspicion_delta := int(cheat.get("suspicion_delta", 0))
	var post_disperse_reason := _street_disperse_reason(run_state, environment, suspicion_delta) if street else ""
	var disperse_refund := 0
	if not post_disperse_reason.is_empty():
		disperse_refund = _working_wager_total(table.get("working_bets", {}))
		bankroll_delta += disperse_refund
		var disperse_results := _dictionary_array(settlement.get("bet_results", []))
		if disperse_refund > 0:
			disperse_results.append({"label": "Street interruption", "stake": disperse_refund, "profit": 0, "outcome": "refund"})
		settlement["bet_results"] = disperse_results
		_mark_street_dispersed(table, post_disperse_reason)
	var now_msec := GameModule.deterministic_time_msec(run_state, ui_state)
	var dice := _int_array(roll.get("dice", []))
	var message := _roll_message(roll, settlement, bankroll_delta, table, currency)
	var training := _street_training_delta(run_state, settlement) if street else {}
	if not training.is_empty() and not str(training.get("message", "")).is_empty():
		message = "%s %s" % [message, str(training.get("message", ""))]
	if not post_disperse_reason.is_empty():
		message = "%s %s" % [message, str(_dict(_street_config().get("disperse", {})).get("message", "The circle breaks and unresolved stakes come back."))]
	var patron_line := str(room_energy.get("patron_line", ""))
	if not patron_line.is_empty():
		message = "%s %s" % [message, patron_line]
	var security_message := str(cheat.get("security_message", ""))
	if not security_message.is_empty():
		message = "%s %s" % [message, security_message]
	var last_roll := {
		"dice": dice,
		"total": int(roll.get("total", 0)),
		"initial_total": int(roll.get("initial_total", roll.get("total", 0))),
		"setting_bias_applied": bool(roll.get("setting_bias_applied", false)),
		"point_before": int(settlement.get("point_before", 0)),
		"point_after": int(settlement.get("point_after", 0)),
		"animation_id": "craps:%d:%d-%d" % [int(table.get("roll_count", 0)), int(dice[0]), int(dice[1])],
		"resolved_at_msec": now_msec,
		"throw_trajectory": _throw_trajectory(ui_state.get("craps_throw_vector", Vector2(0, -140))),
	}
	last_roll["shooter"] = shooter_before.duplicate()
	last_roll["shot_action"] = action_id
	last_roll["switch_outcome"] = str(cheat.get("skill_outcome", ""))
	last_roll["release_point"] = _array(ui_state.get("craps_release_point", [])).duplicate()
	table["last_roll"] = last_roll
	var history := _dictionary_array(table.get("roll_history", []))
	history.append(last_roll.duplicate(true))
	var history_limit := int(_config().get("stored_history_limit", 0))
	while history.size() > history_limit:
		history.pop_front()
	table["roll_history"] = history
	table["last_result"] = {
		"message": message,
		"bankroll_delta": bankroll_delta,
		"bet_results": _dictionary_array(settlement.get("bet_results", [])),
		"action_id": action_id,
		"skill_grade": str(cheat.get("skill_grade", "")),
		"skill_outcome": str(cheat.get("skill_outcome", "")),
		"cheat_heat": suspicion_delta,
		"cheat_bias_applied": bool(roll.get("setting_bias_applied", false)),
	}
	table["practice_prior_receipt" if practice else "craps_prior_receipt"] = prior_receipt
	table[receipt_key] = PracticeGuide.receipt(
		last_roll, table.last_result, CrapsSurfaceViewModelScript.working_rows(table),
		total_wager, luck_payout_bonus, int(cheat.get("bankroll_delta", 0)), currency)
	_update_environment_table(environment, table)

	var action_kind := "legal" if action_id == "roll_craps" else "cheat"
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = bankroll_delta
	deltas["suspicion_delta"] = suspicion_delta
	deltas["inventory_remove"] = _string_array(cheat.get("inventory_remove", []))
	deltas["messages"] = [message]
	var flags_set: Dictionary = _dict(training.get("flags_set", {})).duplicate(true) if not training.is_empty() else {}
	if street:
		flags_set[_street_guidance_seen_flag()] = true
	if not flags_set.is_empty():
		deltas["flags_set"] = flags_set
	var story_entry := {
		"type": "game_action",
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": action_kind,
		"stake": total_wager,
		"bankroll_delta": bankroll_delta,
		"currency": "cash" if street else GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"roll_total": int(roll.get("total", 0)),
		"point_before": int(settlement.get("point_before", 0)),
		"point_after": int(settlement.get("point_after", 0)),
		"skill_grade": str(cheat.get("skill_grade", "")),
		"skill_outcome": str(cheat.get("skill_outcome", "")),
		"skill_accuracy": int(cheat.get("skill_accuracy", 0)),
		"skill_margin_msec": int(cheat.get("skill_margin_msec", 0)),
		"base_suspicion_delta": int(cheat.get("base_suspicion_delta", 0)),
		"pit_boss_watched": bool(cheat.get("pit_boss_watched", false)),
		"pit_boss_heat_bonus": int(cheat.get("pit_boss_heat_bonus", 0)),
		"security_message": security_message,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
	}
	if street:
		story_entry["craps_variant"] = "street_craps"
		story_entry["street_disperse_reason"] = post_disperse_reason
		story_entry["street_disperse_refund"] = disperse_refund
	deltas["story_log"] = [story_entry]
	deltas["ended"] = bool(cheat.get("ended", false))
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": action_kind,
		"stake": total_wager,
		"craps_total_wager": total_wager,
		"luck_payout_bonus": luck_payout_bonus,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"deltas": deltas,
		"won": bankroll_delta > 0,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
		"craps_roll": last_roll.duplicate(true),
		"craps_point": int(table.get("point", 0)),
		"craps_working_bets": _dict(table.get("working_bets", {})).duplicate(true),
		"craps_bet_results": _dictionary_array(settlement.get("bet_results", [])),
		"craps_table_energy": int(table.get("table_energy", 0)),
		"craps_room_energy": room_energy.duplicate(true),
		"craps_hot_shooter_streak": int(table.get("hot_shooter_streak", 0)),
		"skill_grade": str(cheat.get("skill_grade", "")),
		"skill_outcome": str(cheat.get("skill_outcome", "")),
		"skill_accuracy": int(cheat.get("skill_accuracy", 0)),
		"skill_margin_msec": int(cheat.get("skill_margin_msec", 0)),
		"base_suspicion_delta": int(cheat.get("base_suspicion_delta", 0)),
		"pit_boss_watched": bool(cheat.get("pit_boss_watched", false)),
		"pit_boss_heat_bonus": int(cheat.get("pit_boss_heat_bonus", 0)),
		"skill_security_pressure_checked": action_kind == "cheat",
		"security_message": security_message,
	})
	# build_action_result intentionally normalizes only the shared action contract;
	# restore the Craps-owned settlement payload for UI, audit, and luck consumers.
	result["craps_total_wager"] = total_wager
	result["luck_payout_bonus"] = luck_payout_bonus
	result["craps_roll"] = last_roll.duplicate(true)
	result["craps_point"] = int(table.get("point", 0))
	result["craps_working_bets"] = _dict(table.get("working_bets", {})).duplicate(true)
	result["craps_bet_results"] = _dictionary_array(settlement.get("bet_results", []))
	result["craps_table_energy"] = int(table.get("table_energy", 0))
	result["craps_room_energy"] = room_energy.duplicate(true)
	result["craps_hot_shooter_streak"] = int(table.get("hot_shooter_streak", 0))
	result["craps_shooter"] = _current_shooter(table)
	result["craps_npc_bets"] = _dictionary_array(table.get("npc_bets", []))
	if not chatter_request.is_empty() and not is_table_practice(environment):
		result["craps_table_talk_request"] = chatter_request.duplicate(true)
	result["craps_public_facts"] = _public_craps_facts(table, settlement, bankroll_delta, action_id, post_disperse_reason)
	result["craps_ritual_receipt"] = "craps.ritual.%d" % int(table.get("ritual_sequence", 0))
	if street:
		result["craps_variant"] = "street_craps"
		result["currency"] = "cash"
		result["street_dispersed"] = not post_disperse_reason.is_empty()
		result["street_disperse_reason"] = post_disperse_reason
		result["street_disperse_refund"] = disperse_refund
	if action_kind == "cheat":
		GameModule.normalize_skill_cheat_contract(result, result)
	GameModule.apply_result(run_state, result, rng)
	# These chips are now paid working wagers (or settled), not a new draft.
	# Keep selections, but never let THROW or Undo submit the consumed set again.
	var next_ui_state := ui_state.duplicate(true)
	next_ui_state["craps_pending_bets"] = {}
	next_ui_state["craps_pending_history"] = []
	next_ui_state.erase("craps_last_pending_id")
	for key in ["craps_throw_vector", "craps_throw_origin", "craps_throw_position", "craps_release_point"]:
		next_ui_state.erase(key)
	next_ui_state.erase("_host_wager_funding")
	result["ui_state"] = next_ui_state
	result["preserve_surface_ui_state"] = true
	return result


func _resolve_take_down(run_state: RunState, environment: Dictionary, table: Dictionary, bet_id: String, rng: RngStream, street: bool) -> Dictionary:
	var refund_funding := _working_bet_refund_funding(table, bet_id, street, environment)
	var removal := CrapsRulesScript.take_down_bet(table, bet_id)
	if not bool(removal.get("ok", false)):
		return _empty_result("take_down_craps_bet", 0, environment, str(removal.get("message", "That wager cannot be removed.")))
	var refund := int(removal.get("refund", 0))
	var cash_refund := int(refund_funding.get("cash", 0))
	var chip_refund := int(refund_funding.get("chips", 0))
	var funding_stake := int(refund_funding.get("stake", 0))
	if funding_stake <= 0:
		cash_refund = refund if street or not _uses_casino_chips(environment) else 0
		chip_refund = refund if not street and _uses_casino_chips(environment) else 0
	elif funding_stake != refund:
		# Legacy or malformed provenance must never mint value. Scale the saved
		# wallet split to the stake actually removed.
		chip_refund = mini(refund, chip_refund)
		cash_refund = maxi(0, refund - chip_refund)
	var funding_map := _dict(table.get("working_bet_funding", {})).duplicate(true)
	funding_map.erase(bet_id)
	table["working_bet_funding"] = funding_map
	var message := str(removal.get("message", "%d returned." % refund))
	table["last_result"] = {
		"message": message,
		"bankroll_delta": cash_refund,
		"chips_delta": chip_refund,
		"bet_results": [{"label": bet_id.replace("_", " ").capitalize(), "stake": refund, "profit": 0, "outcome": "refund"}],
		"action_id": "take_down_craps_bet",
	}
	_update_environment_table(environment, table)
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = cash_refund
	deltas["chips_delta"] = chip_refund
	deltas["messages"] = [message]
	deltas["story_log"] = [{
		"type": "game_action",
		"game_id": get_id(),
		"action_id": "take_down_craps_bet",
		"action_kind": "legal",
		"stake": 0,
		"bankroll_delta": cash_refund,
		"cash_delta": cash_refund,
		"chips_delta": chip_refund,
		"working_bet_id": bet_id,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
	}]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": "take_down_craps_bet",
		"action_kind": "legal",
		"stake": 0,
		"craps_total_wager": 0,
		"bankroll_delta": cash_refund,
		"chips_delta": chip_refund,
		"currency_deltas_final": true,
		"deltas": deltas,
		"won": false,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
		"craps_working_bets": _dict(table.get("working_bets", {})).duplicate(true),
		"craps_taken_down_bet": bet_id,
		"craps_take_down_refund": refund,
	})
	result["craps_total_wager"] = 0
	result["craps_working_bets"] = _dict(table.get("working_bets", {})).duplicate(true)
	result["craps_taken_down_bet"] = bet_id
	result["craps_take_down_refund"] = refund
	result["bankroll_delta"] = cash_refund
	result["chips_delta"] = chip_refund
	result["currency_deltas_final"] = true
	if street:
		result["craps_variant"] = "street_craps"
		result["currency"] = "cash"
	GameModule.apply_result(run_state, result, rng)
	return result


func _resolve_pass_dice(run_state: RunState, environment: Dictionary, table: Dictionary, rng: RngStream, street: bool) -> Dictionary:
	if str(_current_shooter(table).get("id", "player")) != "player" or int(table.get("point", 0)) != 0:
		return _empty_result("pass_craps_dice", 0, environment, "The dice can only be passed before your come-out roll.")
	_rotate_shooter(table)
	var shooter := _current_shooter(table)
	var message := "You pass the dice clockwise to %s." % str(shooter.get("name", "the next shooter"))
	table["last_result"] = {"message": message, "bankroll_delta": 0, "bet_results": [], "action_id": "pass_craps_dice"}
	_update_environment_table(environment, table)
	var deltas := GameModule.empty_result_deltas()
	deltas["messages"] = [message]
	deltas["story_log"] = [{
		"type": "game_action",
		"game_id": get_id(),
		"action_id": "pass_craps_dice",
		"action_kind": "legal",
		"stake": 0,
		"bankroll_delta": 0,
		"currency": "cash" if street else GameModule.presentation_currency_for_game(run_state, get_id(), environment),
		"currency_delta": 0,
		"next_shooter_id": str(shooter.get("id", "")),
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
	}]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": "pass_craps_dice",
		"action_kind": "legal",
		"stake": 0,
		"bankroll_delta": 0,
		"deltas": deltas,
		"won": false,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
		"craps_shooter": shooter.duplicate(true),
	})
	result["craps_shooter"] = shooter.duplicate(true)
	if street:
		result["craps_variant"] = "street_craps"
		result["currency"] = "cash"
	GameModule.apply_result(run_state, result, rng)
	return result


func table_energy(run_state: RunState, environment: Dictionary) -> int:
	return int(_table_state_preview(run_state, environment).get("table_energy", 0))


func _project_table_energy(environment: Dictionary, table: Dictionary) -> Dictionary:
	var config := _dict(_config().get("crowd_energy", {})).duplicate(true)
	var scenario_modifiers := _dict(environment.get("scenario_game_modifiers", {}))
	var modifier_key := str(config.get("scenario_modifier_key", "craps_table_energy"))
	var scenario_tuning := _dict(scenario_modifiers.get(modifier_key, {}))
	for key in ["hot_threshold", "energy_multiplier", "music_intensity_scale", "max_volume_nudge", "max_ambience_nudge", "max_bpm_nudge", "patron_lines"]:
		if scenario_tuning.has(key):
			config[key] = scenario_tuning[key]
	var raw_energy := maxi(0, int(table.get("table_energy", 0)))
	var tuned_energy := int(round(float(raw_energy) * maxf(0.0, float(config.get("energy_multiplier", 1.0)))))
	var max_energy := maxi(1, int(_dict(table.get("rules", {})).get("table_energy_max", 100)))
	var intensity := clampf(float(tuned_energy) / float(max_energy) * maxf(0.0, float(config.get("music_intensity_scale", 1.0))), 0.0, 1.0)
	var prior := _dict(environment.get("craps_room_energy", {}))
	var music := _dict(environment.get("music_profile", {})).duplicate(true)
	var base_volume := float(prior.get("base_volume", music.get("volume", 0.0)))
	var base_ambience := float(prior.get("base_ambience", music.get("ambience", 0.0)))
	var base_bpm := float(prior.get("base_bpm", music.get("bpm", 0.0)))
	if not prior.is_empty():
		if not is_equal_approx(float(music.get("volume", base_volume)), float(prior.get("projected_volume", base_volume))):
			base_volume = float(music.get("volume", base_volume))
		if not is_equal_approx(float(music.get("ambience", base_ambience)), float(prior.get("projected_ambience", base_ambience))):
			base_ambience = float(music.get("ambience", base_ambience))
		if not is_equal_approx(float(music.get("bpm", base_bpm)), float(prior.get("projected_bpm", base_bpm))):
			base_bpm = float(music.get("bpm", base_bpm))
	if tuned_energy <= 0:
		if not prior.is_empty():
			music["volume"] = base_volume
			music["ambience"] = base_ambience
			music["bpm"] = base_bpm
			music.erase("craps_table_energy_intensity")
			environment["music_profile"] = music
		environment.erase("craps_room_energy")
		return {}
	var projected_volume := base_volume + float(config.get("max_volume_nudge", 0.0)) * intensity
	var projected_ambience := base_ambience + float(config.get("max_ambience_nudge", 0.0)) * intensity
	var projected_bpm := base_bpm + float(config.get("max_bpm_nudge", 0.0)) * intensity
	music["volume"] = projected_volume
	music["ambience"] = projected_ambience
	music["bpm"] = projected_bpm
	music["craps_table_energy_intensity"] = intensity
	environment["music_profile"] = music
	var lines := _string_array(config.get("patron_lines", []))
	var patron_line := ""
	if tuned_energy >= int(config.get("hot_threshold", max_energy + 1)) and not lines.is_empty():
		patron_line = str(lines[maxi(0, int(table.get("hot_shooter_streak", 1)) - 1) % lines.size()])
	var projection := {
		"source_game_id": get_id(),
		"table_energy": raw_energy,
		"tuned_energy": tuned_energy,
		"intensity": intensity,
		"hot_shooter_streak": int(table.get("hot_shooter_streak", 0)),
		"patron_line": patron_line,
		"base_volume": base_volume,
		"base_ambience": base_ambience,
		"base_bpm": base_bpm,
		"projected_volume": projected_volume,
		"projected_ambience": projected_ambience,
		"projected_bpm": projected_bpm,
		"scenario_tuning_applied": not scenario_tuning.is_empty(),
	}
	environment["craps_room_energy"] = projection
	return projection


func environment_object_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var table := _table_state_preview(run_state, environment)
	var last_roll: Dictionary = table.get("last_roll", {}) if typeof(table.get("last_roll", {})) == TYPE_DICTIONARY else {}
	var dice: Array = last_roll.get("dice", []) if typeof(last_roll.get("dice", [])) == TYPE_ARRAY else []
	var die_a := clampi(int(dice[0]) if dice.size() > 0 else 3, 1, 6)
	var die_b := clampi(int(dice[1]) if dice.size() > 1 else 4, 1, 6)
	if _is_street_table(table, environment):
		var dispersed := bool(table.get("street_dispersed", false))
		var status_label := "CHALK RING OPEN"
		if dispersed:
			status_label = "CIRCLE SCATTERED"
		elif int(table.get("point", 0)) != 0:
			status_label = "POINT %d" % int(table.get("point", 0))
		return {
			"display_name": "Street Craps",
			"environment_prop": "street_craps_circle",
			"status_label": status_label,
			"status_detail": "Cash returned; gone for tonight" if dispersed else "$%d-$%d Â· Pass / Don't Pass" % [int(table.get("table_minimum", 0)), int(table.get("table_maximum", 0))],
			"active": not dispersed,
			"runtime_state": {
				"active": dispersed,
				"status_label": "SCATTERED" if dispersed else "",
			},
			"visual_state": {
				"variant": "street_craps",
				"point": int(table.get("point", 0)),
				"last_die_a": die_a,
				"last_die_b": die_b,
				"dispersed": dispersed,
			},
		}
	return {
		"environment_prop": "craps_room",
		"status_label": "POINT %d" % int(table.get("point", 0)) if int(table.get("point", 0)) != 0 else "COME-OUT",
		"status_detail": "Table energy %d" % int(table.get("table_energy", 0)),
		"active": true,
		"visual_state": {
			"variant": "casino",
			"point": int(table.get("point", 0)),
			"last_die_a": die_a,
			"last_die_b": die_b,
			"table_energy": int(table.get("table_energy", 0)),
		},
	}


func _cheat_context(action_id: String, ui_state: Dictionary, run_state: RunState, environment: Dictionary, table: Dictionary) -> Dictionary:
	if action_id == "roll_craps":
		return {"ok": true}
	if action_id == "dice_setting" and not _setting_available(run_state, environment):
		return {"ok": false, "message": "Dice setting requires practice or a listed training aid."}
	if action_id == "dice_switching" and not _switching_available(run_state):
		return {"ok": false, "message": "Dice switching requires both the calipers and false-bottom cup."}
	var key := "setting" if action_id == "dice_setting" else "switching"
	var config := _dict(_config().get(key, {}))
	var challenge := _dict(ui_state.get("craps_%s_challenge" % key, {}))
	var grade := str(challenge.get("skill_grade", ui_state.get("craps_%s_grade" % key, "miss")))
	var margin := maxi(0, int(challenge.get("skill_margin_msec", 0)))
	var grade_config := _dict(_dict(config.get("grades", {})).get(grade, {}))
	var bias_permille := int(grade_config.get("bias_permille", 0))
	var success := bool(grade_config.get("success", action_id == "dice_setting"))
	if action_id == "dice_switching" and success and _has_any_item(run_state, _string_array(config.get("loaded_dice_item_ids", []))):
		bias_permille += int(config.get("loaded_dice_bias_bonus_permille", 0))
	var base_heat := maxi(0, int(config.get("base_suspicion", 0)) + int(grade_config.get("suspicion_modifier", 0)))
	var security_multiplier := _security_band_multiplier(environment, config)
	base_heat = int(ceil(float(base_heat) * security_multiplier))
	base_heat = maxi(0, base_heat + _item_effect_total("cheat_suspicion_delta", run_state))
	var pit_status := run_state.pit_boss_watch_status(environment) if run_state != null else {}
	var pit_bonus := int(pit_status.get("cheat_heat_bonus", 0)) if bool(pit_status.get("active", false)) else 0
	var raw_heat := base_heat + (run_state.security_risk_bonus("cheat") if run_state != null else 0) + pit_bonus
	var suspicion_delta := raw_heat
	var security_pressure := run_state.security_action_pressure("cheat", maxi(1, int(table.get("table_minimum", 1))), run_state.suspicion_level() + suspicion_delta) if run_state != null and suspicion_delta > 0 else {}
	var confiscated: Array = []
	if action_id == "dice_switching" and not success and bool(config.get("confiscate_on_failure", false)):
		confiscated = _string_array(config.get("required_item_ids", []))
	return {
		"ok": true,
		"bias_permille": clampi(bias_permille, 0, int(config.get("max_bias_permille", bias_permille))),
		"suspicion_delta": suspicion_delta,
		"base_suspicion_delta": base_heat,
		"bankroll_delta": int(security_pressure.get("bankroll_delta", 0)),
		"security_message": str(security_pressure.get("message", "")),
		"ended": bool(security_pressure.get("ended", false)),
		"inventory_remove": confiscated,
		"skill_grade": grade,
		"skill_outcome": "applied" if success else "caught" if action_id == "dice_switching" else "noticed",
		"skill_accuracy": int(grade_config.get("accuracy", 0)),
		"skill_margin_msec": margin,
		"pit_boss_watched": bool(pit_status.get("watched", false)),
		"pit_boss_heat_bonus": pit_bonus,
	}


func _timing_command(kind: String, session: Dictionary, run_state: RunState, table: Dictionary, environment: Dictionary) -> Dictionary:
	if kind == "setting" and not _setting_available(run_state, environment):
		return _message_command(session, "Practice or a listed training aid is required before setting dice.")
	if kind == "switching" and not _switching_available(run_state):
		return _message_command(session, "The switch requires Dice Calipers and a False-Bottom Cup.")
	var key := "craps_%s_challenge" % kind
	var challenge := _dict(session.get(key, {}))
	var config := _dict(_config().get(kind, {}))
	var now_msec := GameModule.deterministic_time_msec(run_state, session)
	if challenge.is_empty() or not str(challenge.get("skill_grade", "")).is_empty():
		var period := maxi(1, int(config.get("skill_period_msec", 1)))
		var stable := _stable_hash("%s:%s:%d" % [kind, str(table.get("table_name", "craps")), int(table.get("roll_count", 0))])
		challenge = {
			"started_msec": now_msec,
			"target_msec": now_msec + stable % period,
			"period_msec": period,
			"skill_grade": "",
			"skill_margin_msec": 0,
		}
		session[key] = challenge
		return GameModule.surface_command({"ui_state": session, "message": "Release inside the house window."})
	var margin := absi(now_msec - int(challenge.get("target_msec", now_msec)))
	var grade_data := GameModule.skill_timing_grade_from_distance(
		margin,
		int(config.get("skill_perfect_msec", 1)),
		int(config.get("skill_good_msec", 1)),
		int(config.get("skill_close_msec", 1))
	)
	challenge["skill_grade"] = str(grade_data.get("grade", "blown"))
	challenge["skill_margin_msec"] = margin
	session[key] = challenge
	return GameModule.surface_command({
		"ui_state": session,
		"action_id": "dice_setting" if kind == "setting" else "dice_switching",
		"action_kind": "cheat",
		"resolve": true,
		"set_stake": CrapsRulesScript.pending_wager_total(session.get("craps_pending_bets", {})),
	})


func _setting_available(run_state: RunState, environment: Dictionary = {}) -> bool:
	if run_state == null:
		return false
	if _is_street_variant(environment):
		return true
	if bool(run_state.narrative_flags.get(str(_dict(_config().get("setting", {})).get("practice_flag", "")), false)):
		return true
	return _has_any_item(run_state, _string_array(_dict(_config().get("setting", {})).get("practice_item_ids", [])))


func _switching_available(run_state: RunState) -> bool:
	if run_state == null:
		return false
	for item_id in _string_array(_dict(_config().get("switching", {})).get("required_item_ids", [])):
		if not run_state.inventory.has(item_id):
			return false
	return true


func _has_any_item(run_state: RunState, item_ids: Array) -> bool:
	if run_state == null:
		return false
	for item_id in item_ids:
		if run_state.inventory.has(str(item_id)):
			return true
	return false


func _security_band_multiplier(environment: Dictionary, config: Dictionary) -> float:
	var security: Dictionary = environment.get("security_profile", {}) if typeof(environment.get("security_profile", {})) == TYPE_DICTIONARY else {}
	var band := str(security.get("strictness", "standard"))
	return float(_dict(config.get("security_band_multipliers", {})).get(band, config.get("default_security_multiplier", 1.0)))


func _roll_duration(environment: Dictionary) -> int:
	return PracticeMotion.DURATION_MSEC if is_table_practice(environment) else int(_config().get("roll_animation_duration_msec", 0))


func _can_roll(table: Dictionary, pending: Dictionary) -> bool:
	if bool(table.get("street_dispersed", false)):
		return false
	if str(_current_shooter(table).get("id", "player")) != "player":
		return true
	if int(table.get("point", 0)) != 0:
		return true
	return int(pending.get("pass_line", 0)) > 0 or int(pending.get("dont_pass", 0)) > 0


func _validate_pending_bets(table: Dictionary, pending: Dictionary, street: bool = false) -> Dictionary:
	if int(pending.get("horn", 0)) in [1, 2, 3]:
		return {"ok": false, "message": "Horn High needs at least four units-one on each horn number."}
	var staged := {}
	var ordered_ids: Array[String] = []
	var validation_targets := _street_bet_targets(table, _dict(table.get("rules", {}))) if street else CrapsSurfaceViewModelScript.bet_targets(table, _dict(table.get("rules", {})))
	for target_value in validation_targets:
		if typeof(target_value) == TYPE_DICTIONARY:
			ordered_ids.append(str((target_value as Dictionary).get("id", "")))
	for bet_id_value in ordered_ids:
		var bet_id := str(bet_id_value)
		var amount := int(pending.get(bet_id, 0))
		if amount <= 0:
			continue
		var validation := CrapsRulesScript.can_place_bet(bet_id, amount, table, staged, _dict(table.get("rules", {})))
		if not bool(validation.get("ok", false)):
			return validation
		staged[bet_id] = amount
	for pending_id_value in pending.keys():
		if not ordered_ids.has(str(pending_id_value)):
			return {"ok": false, "message": "That wager is not offered at this table."}
	return {"ok": true}


func _wager_capacity(run_state: RunState, environment: Dictionary) -> int:
	return run_state.wager_capacity_for_game(get_id(), environment) if run_state != null else 0


func _table_notice(table: Dictionary, pending: Dictionary, street: bool, currency: String) -> String:
	var point := int(table.get("point", 0))
	if street and bool(table.get("street_dispersed", false)):
		return "The chalk ring is empty. Every unresolved stake was returned."
	if CrapsRulesScript.pending_wager_total(pending) > 0:
		return "%d %s ready. %s has the dice." % [CrapsRulesScript.pending_wager_total(pending), currency, str(_current_shooter(table).get("name", "The shooter"))]
	if point == 0:
		return "%s has the come-out. Bet or watch the roll." % str(_current_shooter(table).get("name", "The shooter"))
	if street:
		return "The point is %d. The line rides until the point or seven." % point
	return "Point %d. %s keeps the dice; all number and proposition bets are open." % [point, str(_current_shooter(table).get("name", "The shooter"))]


func _roll_message(roll: Dictionary, settlement: Dictionary, bankroll_delta: int, table: Dictionary, currency: String) -> String:
	var total := int(roll.get("total", 0))
	var roll_shooter := _dict(table.get("last_shooter", _current_shooter(table)))
	var prefix := "%d. %s calls it for %s." % [total, str(table.get("dealer_name", "The stickperson")), str(roll_shooter.get("name", "the shooter"))]
	if bool(settlement.get("point_made", false)):
		prefix = "%d, point made. The table receives it warmly." % total
	elif bool(settlement.get("seven_out", false)):
		prefix = "Seven out. The house clears the layout."
	elif int(settlement.get("point_before", 0)) == 0 and int(settlement.get("point_after", 0)) != 0:
		prefix = "%d is the point. The puck turns ON." % total
	return "%s Net %s%d %s." % [prefix, "+" if bankroll_delta >= 0 else "", bankroll_delta, currency]


func _table_state(run_state: RunState, environment: Dictionary) -> Dictionary:
	var states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var table := _normalize_table_state(states.get(get_id(), {}), environment)
	if table.is_empty():
		var rng := run_state.create_rng("craps_table") if run_state != null else _fallback_rng(environment)
		table = generate_environment_state(run_state, environment, rng)
	states[get_id()] = table
	environment["game_states"] = states
	return table


func _table_state_preview(run_state: RunState, environment: Dictionary) -> Dictionary:
	return _presentation_value("table", run_state, environment, _build_table_state_preview.bind(run_state, environment))


func _build_table_state_preview(run_state: RunState, environment: Dictionary) -> Dictionary:
	var states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var table := _normalize_table_state(states.get(get_id(), {}), environment)
	if not table.is_empty():
		return table
	return generate_environment_state(run_state, environment, _fallback_rng(environment))


func _normalize_table_state(value: Variant, environment: Dictionary) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var table: Dictionary = (value as Dictionary).duplicate(true)
	if str(table.get("schema", "")) != "craps_table_state":
		return {}
	table["point"] = int(table.get("point", 0))
	table["working_bets"] = _normalized_working(table.get("working_bets", {}))
	table["working_bet_funding_version"] = 1
	table["working_bet_funding"] = _normalized_working_bet_funding(table.get("working_bet_funding", {}))
	table["roll_history"] = _dictionary_array(table.get("roll_history", []))
	table["last_roll"] = _dict(table.get("last_roll", {})).duplicate(true)
	table["last_result"] = _dict(table.get("last_result", {})).duplicate(true)
	table["last_committed_bets"] = _pending_bets(table.get("last_committed_bets", {}))
	table["last_resolved_bets"] = _pending_bets(table.get("last_resolved_bets", {}))
	table["ritual_sequence"] = maxi(0, int(table.get("ritual_sequence", 0)))
	table["patrons"] = _dictionary_array(table.get("patrons", []))
	if table["patrons"].is_empty() and not (is_table_practice(environment) and int(table.get("practice_patron_count", -1)) == 0):
		table["patrons"] = _generate_table_group(_fallback_rng(environment), _is_street_variant(environment))
	table["shooter_index"] = clampi(int(table.get("shooter_index", 0)), 0, table["patrons"].size())
	table["shooter_rotation_count"] = maxi(0, int(table.get("shooter_rotation_count", 0)))
	table["npc_bets"] = _dictionary_array(table.get("npc_bets", []))
	table["last_table_chatter"] = _dict(table.get("last_table_chatter", {})).duplicate(true)
	table["table_chatter_history"] = _dictionary_array(table.get("table_chatter_history", []))
	table["last_chatter_roll"] = int(table.get("last_chatter_roll", -99))
	table["rules"] = _dict(table.get("rules", _dict(_config().get("rules", {})))).duplicate(true)
	table["chip_denominations"] = _int_array(table.get("chip_denominations", _config().get("chip_denominations", [])))
	table["table_minimum"] = maxi(1, int(table.get("table_minimum", GameModule.stake_floor_for_game(environment, get_id(), 1))))
	table["table_maximum"] = maxi(int(table.get("table_minimum", 1)), int(table.get("table_maximum", GameModule.stake_ceiling_for_game(environment, get_id(), 1))))
	if _is_street_variant(environment) or str(table.get("variant_id", "")) == "street_craps":
		table["variant_id"] = "street_craps"
		table["street_dispersed"] = bool(table.get("street_dispersed", false))
		table["street_disperse_reason"] = str(table.get("street_disperse_reason", ""))
	return table


func _normalized_working(value: Variant) -> Dictionary:
	var source := _dict(value)
	var result := _empty_working_bets()
	for key in ["pass_line", "dont_pass", "pass_odds", "dont_pass_odds"]:
		result[key] = maxi(0, int(source.get(key, 0)))
	for key in ["come", "dont_come", "come_odds", "dont_come_odds", "place", "buy", "lay", "hardways", "big"]:
		var group := _dict(source.get(key, {}))
		var normalized := {}
		for number_key in group.keys():
			var stake := maxi(0, int(group.get(number_key, 0)))
			if stake > 0:
				normalized[str(number_key)] = stake
		result[key] = normalized
	result["working_on_come_out"] = bool(source.get("working_on_come_out", false))
	return result


func _normalized_working_bet_funding(value: Variant) -> Dictionary:
	var result := {}
	if typeof(value) != TYPE_DICTIONARY:
		return result
	for bet_id_value in (value as Dictionary).keys():
		var source := _dict((value as Dictionary).get(bet_id_value, {}))
		var cash := maxi(0, int(source.get("cash", 0)))
		var chips := maxi(0, int(source.get("chips", 0)))
		var stake := maxi(0, int(source.get("stake", cash + chips)))
		if stake > 0:
			result[str(bet_id_value)] = {"cash": cash, "chips": chips, "stake": stake}
	return result


func _pending_wager_funding(run_state: RunState, environment: Dictionary, pending: Dictionary, street: bool, host_funding: Dictionary = {}) -> Dictionary:
	var total := CrapsRulesScript.pending_wager_total(pending)
	var cash_stake := total
	var cash_cost := total
	var chip_stake := 0
	if not street and _uses_casino_chips(environment) and not host_funding.is_empty():
		chip_stake = maxi(0, int(host_funding.get("existing_chips_used", 0)))
		cash_stake = maxi(0, total - chip_stake)
		cash_cost = maxi(0, int(host_funding.get("cash_used", cash_stake)))
	elif not street and _uses_casino_chips(environment) and run_state != null:
		# Direct module callers do not have the host receipt. Preview remains a
		# deterministic compatibility path for tests and non-UI integrations.
		var preview := run_state.preview_grand_casino_wager_funding(get_id(), total, environment)
		chip_stake = maxi(0, int(preview.get("existing_chips_used", 0)))
		cash_stake = maxi(0, total - chip_stake)
		cash_cost = maxi(0, int(preview.get("cash_used", cash_stake)))
	var remaining_chips := chip_stake
	var remaining_cash_stake := cash_stake
	var remaining_cash_cost := cash_cost
	var result := {}
	var ids := _string_array(pending.keys())
	ids.sort()
	for bet_id in ids:
		var stake := maxi(0, int(pending.get(bet_id, 0)))
		var chips := mini(stake, remaining_chips)
		remaining_chips -= chips
		var bet_cash_stake := mini(stake - chips, remaining_cash_stake)
		var cash := remaining_cash_cost if bet_cash_stake == remaining_cash_stake else bet_cash_stake
		remaining_cash_stake -= bet_cash_stake
		remaining_cash_cost -= cash
		result[bet_id] = {"cash": cash, "chips": chips, "stake": stake}
	return result


func _reconcile_working_bet_funding(table: Dictionary, pending: Dictionary, pending_funding: Dictionary, roll_total: int) -> void:
	var working := _dict(table.get("working_bets", {}))
	var previous := _normalized_working_bet_funding(table.get("working_bet_funding", {}))
	var active := _working_bet_stakes(working)
	var result := {}
	for bet_id_value in active.keys():
		var bet_id := str(bet_id_value)
		var active_stake := int(active.get(bet_id, 0))
		if previous.has(bet_id):
			var saved := _dict(previous.get(bet_id, {})).duplicate(true)
			saved["stake"] = mini(active_stake, int(saved.get("stake", 0)))
			result[bet_id] = saved
	var pending_ids := _string_array(pending.keys())
	pending_ids.sort()
	for pending_id in pending_ids:
		var working_id := _working_id_for_pending(pending_id, roll_total, active)
		if working_id.is_empty():
			continue
		var saved := _dict(result.get(working_id, {})).duplicate(true)
		var addition := mini(int(pending.get(pending_id, 0)), int(active.get(working_id, 0)) - int(saved.get("stake", 0)))
		if addition <= 0:
			continue
		var source := _dict(pending_funding.get(pending_id, {}))
		var source_stake := maxi(1, int(source.get("stake", addition)))
		var add_chips := mini(addition, int(source.get("chips", 0)))
		var add_cash := int(round(float(int(source.get("cash", 0))) * float(addition - add_chips) / float(maxi(1, source_stake - int(source.get("chips", 0))))))
		saved["cash"] = int(saved.get("cash", 0)) + maxi(0, add_cash)
		saved["chips"] = int(saved.get("chips", 0)) + add_chips
		saved["stake"] = int(saved.get("stake", 0)) + addition
		result[working_id] = saved
	table["working_bet_funding_version"] = 1
	table["working_bet_funding"] = result


func _working_bet_stakes(working: Dictionary) -> Dictionary:
	var result := {}
	for key in ["pass_line", "dont_pass", "pass_odds", "dont_pass_odds"]:
		if int(working.get(key, 0)) > 0:
			result[key] = int(working.get(key, 0))
	for group_key in ["come", "dont_come", "come_odds", "dont_come_odds", "place", "buy", "lay", "hardways", "big"]:
		for number_value in _dict(working.get(group_key, {})).keys():
			var prefix := "hard" if group_key == "hardways" else str(group_key)
			var bet_id := "%s_%s" % [prefix, str(number_value)]
			result[bet_id] = int(_dict(working.get(group_key, {})).get(number_value, 0))
	return result


func _working_id_for_pending(pending_id: String, roll_total: int, active: Dictionary) -> String:
	if active.has(pending_id):
		return pending_id
	if pending_id in ["come", "dont_come"]:
		var traveled := "%s_%d" % [pending_id, roll_total]
		return traveled if active.has(traveled) else ""
	return ""


func _working_bet_refund_funding(table: Dictionary, bet_id: String, street: bool, environment: Dictionary) -> Dictionary:
	var funding := _normalized_working_bet_funding(table.get("working_bet_funding", {}))
	if funding.has(bet_id):
		return _dict(funding.get(bet_id, {})).duplicate(true)
	var validation := CrapsRulesScript.can_take_down_bet(table, bet_id)
	var stake := maxi(0, int(validation.get("refund", 0)))
	return {"cash": stake if street or not _uses_casino_chips(environment) else 0, "chips": stake if not street and _uses_casino_chips(environment) else 0, "stake": stake}


func _uses_casino_chips(environment: Dictionary) -> bool:
	return ["grand_casino", "grand_casino_high_limit", "grand_casino_back_room", "grand_casino_cage"].has(str(environment.get("archetype_id", "")))


func _empty_working_bets() -> Dictionary:
	return {"pass_line": 0, "dont_pass": 0, "pass_odds": 0, "dont_pass_odds": 0, "come": {}, "dont_come": {}, "come_odds": {}, "dont_come_odds": {}, "place": {}, "buy": {}, "lay": {}, "hardways": {}, "big": {}, "working_on_come_out": false}


func _update_environment_table(environment: Dictionary, table: Dictionary) -> void:
	var states: Dictionary = environment.get("game_states", {}) if typeof(environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	states[get_id()] = table
	environment["game_states"] = states


func _pending_bets(value: Variant) -> Dictionary:
	var result := {}
	if typeof(value) != TYPE_DICTIONARY:
		return result
	for key_value in (value as Dictionary).keys():
		var stake := maxi(0, int((value as Dictionary).get(key_value, 0)))
		if stake > 0:
			result[str(key_value)] = stake
	return result


func _push_pending_history(session: Dictionary, pending: Dictionary) -> void:
	var history := _dictionary_array(session.get("craps_pending_history", []))
	history.append(pending.duplicate(true))
	while history.size() > 16:
		history.pop_front()
	session["craps_pending_history"] = history


func _pending_id_for_correction(pending: Dictionary, preferred: String) -> String:
	if pending.has(preferred):
		return preferred
	var ids := _string_array(pending.keys())
	ids.sort()
	return ids.back() if not ids.is_empty() else ""


func _resolved_rebet_set(pending: Dictionary, settlement: Dictionary) -> Dictionary:
	var resolved_labels := {}
	for result_value in _dictionary_array(settlement.get("bet_results", [])):
		var result: Dictionary = result_value
		if str(result.get("outcome", "")) in ["win", "loss", "push", "refund"]:
			resolved_labels[str(result.get("label", "")).to_lower()] = true
	var rebet := {}
	for bet_id_value in pending.keys():
		var bet_id := str(bet_id_value)
		var label := bet_id.replace("_", " ")
		if resolved_labels.has(label) or bet_id in ["field", "come", "dont_come"]:
			rebet[bet_id] = int(pending.get(bet_id, 0))
	return rebet


func _presentation_phase(last_roll: Dictionary, now_msec: int, duration: int, dispersed: bool, requested_phase: String = "") -> String:
	if dispersed:
		return "dispersed"
	var started := int(last_roll.get("resolved_at_msec", 0))
	if started > 0 and duration > 0 and now_msec >= started and now_msec < started + duration:
		var elapsed := now_msec - started
		if elapsed < duration * 55 / 100:
			return "bounce_read"
		return "dealer_settlement"
	if requested_phase in ["dice_offered", "aiming_throw", "warning"]:
		return requested_phase
	return "betting"


func _throw_trajectory(vector_value: Variant) -> Dictionary:
	var throw_vector := Vector2(0, -140)
	if typeof(vector_value) == TYPE_VECTOR2:
		throw_vector = vector_value
	elif typeof(vector_value) == TYPE_DICTIONARY:
		var vector_dict := _dict(vector_value)
		throw_vector = Vector2(float(vector_dict.get("x", 0.0)), float(vector_dict.get("y", -140.0)))
	var lateral := clampf(throw_vector.x * 0.22, -68.0, 68.0)
	var start := Vector2(426, 278)
	var wall := Vector2(426 + lateral, THROW_REGION.position.y + 8.0)
	var rebound := Vector2(426 + lateral * 0.55, 176)
	# Rest beyond the wager grid and before the history rail. This keeps the
	# resolved dice readable without covering Place/Buy/Lay 10.
	var rest := Vector2(706 + lateral * 0.18, 170)
	return {
		"source": "gesture_projection",
		"authoritative_outcome_source": false,
		"contacts": ["far_wall", "die_pair"],
		"die_a": [_trajectory_point(start, "offer"), _trajectory_point(start.lerp(wall, 0.55), "travel"), _trajectory_point(wall, "wall_contact"), _trajectory_point(rebound + Vector2(-18, 4), "bounce"), _trajectory_point(rest + Vector2(-26, 4), "rest")],
		"die_b": [_trajectory_point(start + Vector2(18, 8), "offer"), _trajectory_point(start.lerp(wall, 0.52) + Vector2(18, 10), "travel"), _trajectory_point(wall + Vector2(12, 5), "die_contact"), _trajectory_point(rebound + Vector2(28, 16), "separate"), _trajectory_point(rest + Vector2(28, 18), "rest")],
	}


func _trajectory_point(position: Vector2, beat: String) -> Dictionary:
	return {"x": snappedf(position.x, 0.01), "y": snappedf(position.y, 0.01), "beat": beat}


func _trajectory_position(trajectory: Dictionary, die_id: String, progress: float, fallback: Vector2) -> Vector2:
	var points := _array(trajectory.get(die_id, []))
	if points.is_empty():
		return fallback
	if points.size() == 1 or progress >= 1.0:
		var final_point: Dictionary = points.back()
		return Vector2(float(final_point.get("x", fallback.x)), float(final_point.get("y", fallback.y)))
	var scaled := clampf(progress, 0.0, 1.0) * float(points.size() - 1)
	var index := mini(int(floor(scaled)), points.size() - 2)
	var local_progress := scaled - float(index)
	var from: Dictionary = points[index]
	var to: Dictionary = points[index + 1]
	return Vector2(float(from.get("x", fallback.x)), float(from.get("y", fallback.y))).lerp(
		Vector2(float(to.get("x", fallback.x)), float(to.get("y", fallback.y))),
		local_progress
	)


func _energy_tier(table: Dictionary) -> String:
	var rules := _dict(table.get("rules", {}))
	var energy := int(table.get("table_energy", 0))
	var maximum := maxi(1, int(rules.get("table_energy_max", 100)))
	if energy * 4 >= maximum * 3:
		return "hot"
	if energy * 2 >= maximum:
		return "rising"
	return "calm"


func _ritual_actors(table: Dictionary, street: bool, warning: bool = false) -> Array:
	var point := int(table.get("point", 0))
	var last_result := _dict(table.get("last_result", {}))
	var call_state := "idle" if last_result.is_empty() else "seven_out" if str(last_result.get("message", "")).begins_with("Seven out") else "point_on" if point != 0 else "come_out"
	var actors: Array = []
	if street:
		actors = [
			{"id": "caller", "role": "stickperson", "anchor": "circle_southeast", "behavior": call_state, "pose": "calling", "bounds": Rect2(578, 304, 84, 82), "attention": "dice"},
			{"id": "lookout", "role": "lookout", "anchor": "alley_mouth", "behavior": "warning" if warning else "watching", "pose": "signal" if warning else "lean", "bounds": Rect2(744, 54, 74, 108), "attention": "exit"},
		]
	else:
		actors = [
			{"id": "stickperson", "role": "stickperson", "anchor": "table_north", "behavior": call_state, "pose": "calling", "bounds": Rect2(300, 18, 72, 64), "attention": "dice"},
			{"id": "base_dealer_left", "role": "base_dealer", "anchor": "table_west", "behavior": "paying" if not last_result.is_empty() else "ready", "pose": "reach", "bounds": Rect2(42, 170, 54, 112), "attention": "layout"},
			{"id": "base_dealer_right", "role": "base_dealer", "anchor": "table_east", "behavior": "collecting" if not last_result.is_empty() else "ready", "pose": "reach", "bounds": Rect2(716, 170, 54, 112), "attention": "layout"},
			{"id": "boxperson", "role": "boxperson", "anchor": "table_northwest", "behavior": "watching", "pose": "seated", "bounds": Rect2(236, 18, 54, 58), "attention": "layout"},
			{"id": "pit_boss", "role": "pit_boss", "anchor": "rail", "behavior": "attentive" if _energy_tier(table) != "calm" else "idle", "pose": "rail" if _energy_tier(table) != "calm" else "floor", "bounds": Rect2(724, 12, 62, 76), "attention": "shooter" if _energy_tier(table) != "calm" else "room"},
		]
	var shooter_id := str(_current_shooter(table).get("id", "player"))
	var patron_positions := _street_patron_positions() if street else _casino_patron_positions()
	var patron_index := 0
	for patron_value in _dictionary_array(table.get("patrons", [])):
		var patron: Dictionary = patron_value
		var is_shooter := str(patron.get("id", "")) == shooter_id
		var position: Vector2 = patron_positions[mini(patron_index, patron_positions.size() - 1)]
		actors.append({
			"id": str(patron.get("id", "patron")),
			"role": "shooter" if is_shooter else "table_player",
			"anchor": str(patron.get("seat_anchor", "rail")),
			"behavior": str(patron.get("last_reaction", "watch")),
			"pose": "offering" if is_shooter else "rail",
			"bounds": Rect2(position.x - 26, position.y, 52, 90),
			"attention": "dice",
		})
		patron_index += 1
	if shooter_id == "player":
		actors.append({"id": "player", "role": "player_shooter", "anchor": "circle_south" if street else "table_south", "behavior": "ready", "pose": "offering", "bounds": Rect2(350, 370, 120, 90), "attention": "dice"})
	return actors


func _ritual_scene_objects(table: Dictionary, street: bool, phase: String) -> Array:
	return [
		{"id": "chalk_ring" if street else "point_puck", "state": "dispersed" if street and bool(table.get("street_dispersed", false)) else "on" if int(table.get("point", 0)) != 0 else "off", "bounds": Rect2(170, 42, 436, 336) if street else Rect2(678, 46, 52, 52), "functional_state": "closed" if street and bool(table.get("street_dispersed", false)) else "readable", "z_order": 4},
		{"id": "dice_pair", "state": phase, "bounds": THROW_REGION, "functional_state": "presentation", "z_order": 8},
		{"id": "crowd_rail", "state": _energy_tier(table), "bounds": Rect2(88, 8, 590, 44), "functional_state": "open" if _energy_tier(table) == "calm" else "occupied", "z_order": 2},
	]


func _public_craps_facts(table: Dictionary, settlement: Dictionary, bankroll_delta: int, action_id: String, disperse_reason: String) -> Array:
	var sequence := int(table.get("ritual_sequence", 0))
	var boundary := "craps.roll.%d" % sequence
	var facts: Array = [_craps_fact("roll_resolved", sequence, boundary, {"point_before": int(settlement.get("point_before", 0)), "point_after": int(settlement.get("point_after", 0)), "energy_tier": _energy_tier(table)})]
	if int(settlement.get("point_before", 0)) == 0:
		facts.append(_craps_fact("come_out", sequence, boundary, {"total": int(_dict(table.get("last_roll", {})).get("total", 0)), "point_after": int(settlement.get("point_after", 0))}))
	if int(settlement.get("point_before", 0)) == 0 and int(settlement.get("point_after", 0)) != 0:
		facts.append(_craps_fact("point_set", sequence, boundary, {"point": int(settlement.get("point_after", 0))}))
	if bool(settlement.get("point_made", false)):
		facts.append(_craps_fact("point_made", sequence, boundary, {"streak_tier": int(table.get("hot_shooter_streak", 0)), "energy_tier": _energy_tier(table)}))
	if bool(settlement.get("seven_out", false)):
		facts.append(_craps_fact("seven_out", sequence, boundary, {"energy_tier": _energy_tier(table)}))
		facts.append(_craps_fact("table_cooled", sequence, boundary, {"reason": "seven_out", "energy_tier": _energy_tier(table)}))
	facts.append(_craps_fact("streak_tier", sequence, boundary, {"streak": int(table.get("hot_shooter_streak", 0)), "energy_tier": _energy_tier(table)}))
	if absi(bankroll_delta) >= maxi(1, int(table.get("table_maximum", 1))):
		facts.append(_craps_fact("large_swing", sequence, boundary, {"direction": "win" if bankroll_delta > 0 else "loss", "tier": 1}))
	if action_id != "roll_craps":
		facts.append(_craps_fact("cheat_attempt", sequence, boundary, {"method": action_id}))
		facts.append(_craps_fact("cheat_result", sequence, boundary, {"revealed": true}))
	if not disperse_reason.is_empty():
		facts.append(_craps_fact("street_lookout_warning", sequence, boundary, {"reason": disperse_reason}))
		facts.append(_craps_fact("dispersal", sequence, boundary, {"reason": disperse_reason}))
	return facts


func _craps_fact(local_type: String, sequence: int, boundary: String, payload: Dictionary) -> Dictionary:
	var record := {
		"fact_id": "craps.%s.%d" % [local_type, sequence],
		"fact_type": "craps.%s" % local_type,
		"fact_version": 1,
		"visibility": "public",
		"boundary": boundary,
		"cause": "action_resolution",
		"payload": payload.duplicate(true),
		"receipt_key": "craps.fact.%d.%s" % [sequence, local_type],
	}
	record["content_fingerprint"] = _canonical_json(record).sha256_text()
	return record


func _canonical_json(value: Variant) -> String:
	if typeof(value) == TYPE_DICTIONARY:
		var source := _dict(value)
		var keys := _string_array(source.keys())
		keys.sort()
		var members: Array[String] = []
		for key in keys:
			members.append("%s:%s" % [JSON.stringify(key), _canonical_json(source.get(key))])
		return "{%s}" % ",".join(members)
	if typeof(value) == TYPE_ARRAY:
		var items: Array[String] = []
		for item in value:
			items.append(_canonical_json(item))
		return "[%s]" % ",".join(items)
	return JSON.stringify(value)


func _chip_denominations(table: Dictionary) -> Array:
	var chips := _int_array(table.get("chip_denominations", []))
	return chips if not chips.is_empty() else [1]


func _first_chip(table: Dictionary) -> int:
	var chips := _chip_denominations(table)
	var table_minimum := maxi(1, int(table.get("minimum_bet", table.get("table_minimum", 1))))
	for chip_value in chips:
		var chip := int(chip_value)
		if chip >= table_minimum:
			return chip
	return maxi(table_minimum, int(chips[chips.size() - 1]))


func _set_practice_patrons(environment: Dictionary, table: Dictionary, count: int) -> void:
	var active := _dictionary_array(table.get("patrons", []))
	var roster := _dictionary_array(table.get("practice_patron_pool", []))
	for index in active.size():
		if index < roster.size():
			roster[index] = active[index]
		else:
			roster.append(active[index])
	if roster.size() < PRACTICE_MAX_PATRONS:
		var names := {}
		for member: Dictionary in roster:
			names[member.name] = true
		for candidate: Dictionary in _generate_table_group(_fallback_rng(environment), false, PRACTICE_MAX_PATRONS):
			if names.has(candidate.name):
				continue
			var seat := roster.size()
			candidate["id"] = "casino_patron_%d" % seat
			candidate["seat"] = seat
			names[candidate.name] = true
			roster.append(candidate)
	table["practice_patron_pool"] = roster
	table["practice_patron_count"] = count
	table["patrons"] = roster.slice(0, count)
	if int(table.get("shooter_index", 0)) > count:
		table["shooter_index"] = 0
	var seated := {}
	for member: Dictionary in table.patrons:
		seated[member.id] = true
	var bets := _dictionary_array(table.get("npc_bets", []))
	table["npc_bets"] = bets.filter(func(bet: Dictionary) -> bool: return seated.has(bet.get("patron_id", "")))
	_update_environment_table(environment, table)


func _generate_table_group(rng: RngStream, street: bool, override_count := -1) -> Array:
	var group_config := _dict(_config().get("table_group", {}))
	var names := _string_array(group_config.get("street_names" if street else "casino_names", []))
	if names.is_empty():
		names = ["June", "Lowell", "Mina", "Patch", "Cal"] if street else ["Mara", "Doyle", "Kit", "Len", "Nia", "Sol"]
	var requested_count := int(group_config.get("street_patron_count" if street else "patron_count", names.size()))
	var patron_count := clampi(override_count if override_count >= 0 else requested_count, 1, names.size())
	var bet_ladder := _int_array(group_config.get("street_bet_ladder" if street else "bet_ladder", [5, 10, 15, 20, 25]))
	if bet_ladder.is_empty():
		bet_ladder = [5]
	var preferences := ["pass_line", "dont_pass", "place_6", "place_8", "field"]
	var colors := ["cyan", "orange", "pink", "yellow", "teal"]
	var moods := ["hopeful", "wry", "loud", "steady", "sharp"]
	var silhouettes := ["coat", "jacket", "vest", "rings", "glasses"]
	var tells := ["leans toward the dice", "taps the rail", "counts the point", "guards the chips", "watches the shooter"]
	var patrons: Array = []
	var name_offset := rng.randi_range(0, names.size() - 1)
	for index in range(patron_count):
		patrons.append({
			"id": "%s_patron_%d" % ["chalk" if street else "casino", index],
			"name": str(names[(index + name_offset) % names.size()]),
			"seat": index,
			"preferred_bet": str(preferences[(index + name_offset) % preferences.size()]),
			"cosmetic_bet": int(bet_ladder[(index + name_offset) % bet_ladder.size()]),
			"chip_stack": rng.randi_range(45, 180),
			"chip_color": str(colors[index % colors.size()]),
			"mood": str(moods[index % moods.size()]),
			"silhouette": str(silhouettes[index % silhouettes.size()]),
			"tell": str(tells[index % tells.size()]),
			"animation_offset": rng.randi_range(0, 2800),
			"last_reaction": "ready",
			"watching_player": false,
		})
	return patrons


func _patrons_for_surface(table: Dictionary) -> Array:
	var patrons := _dictionary_array(table.get("patrons", []))
	var shooter := _current_shooter(table)
	for index in range(patrons.size()):
		var patron: Dictionary = patrons[index]
		patron["is_shooter"] = str(shooter.get("id", "")) == str(patron.get("id", ""))
		patron["watching_player"] = str(shooter.get("id", "")) == "player" and str(patron.get("last_reaction", "")) in ["blame", "cheer"]
		patron["behavior"] = str(patron.get("last_reaction", patron.get("mood", "ready")))
		patron["active_snitch_risk"] = 0
		patron["visible_bet"] = _visible_npc_bet(table, str(patron.get("id", "")))
		patrons[index] = patron
	return patrons


func _current_shooter(table: Dictionary) -> Dictionary:
	var rotation: Array = [{"id": "player", "name": "You", "seat": -1}]
	for patron_value in _dictionary_array(table.get("patrons", [])):
		var patron: Dictionary = patron_value
		rotation.append({"id": str(patron.get("id", "patron")), "name": str(patron.get("name", "Player")), "seat": int(patron.get("seat", 0))})
	if rotation.is_empty():
		return {"id": "player", "name": "You", "seat": -1}
	return (rotation[clampi(int(table.get("shooter_index", 0)), 0, rotation.size() - 1)] as Dictionary).duplicate(true)


func _rotate_shooter(table: Dictionary) -> void:
	var count := _dictionary_array(table.get("patrons", [])).size() + 1
	table["shooter_index"] = (int(table.get("shooter_index", 0)) + 1) % maxi(1, count)
	table["shooter_rotation_count"] = int(table.get("shooter_rotation_count", 0)) + 1


func _npc_bets_for_roll(table: Dictionary) -> Array:
	var result: Array = []
	var point := int(table.get("point", 0))
	var point_numbers := [4, 5, 6, 8, 9, 10]
	for patron_value in _dictionary_array(table.get("patrons", [])):
		var patron: Dictionary = patron_value
		var salt := _stable_hash("%s:%s:%d" % [str(table.get("table_name", "craps")), str(patron.get("id", "patron")), int(table.get("roll_count", 0))])
		var bet_id := str(patron.get("preferred_bet", "pass_line"))
		if point == 0:
			bet_id = ["pass_line", "pass_line", "dont_pass", "field", "any_craps"][salt % 5]
		else:
			bet_id = ["come", "field", "place_%d" % int(point_numbers[salt % point_numbers.size()]), "hard_%d" % int([4, 6, 8, 10][salt % 4])][salt % 4]
		result.append({
			"patron_id": str(patron.get("id", "")),
			"patron_name": str(patron.get("name", "Player")),
			"target_id": bet_id,
			"amount": maxi(1, int(patron.get("cosmetic_bet", 5))),
			"chip_color": str(patron.get("chip_color", "cyan")),
			"player_money_authority": false,
		})
	return result


func _visible_npc_bet(table: Dictionary, patron_id: String) -> Dictionary:
	for bet_value in _dictionary_array(table.get("npc_bets", [])):
		if str((bet_value as Dictionary).get("patron_id", "")) == patron_id:
			return (bet_value as Dictionary).duplicate(true)
	return {}


func _react_table_to_roll(table: Dictionary, roll: Dictionary, settlement: Dictionary, shooter: Dictionary) -> Dictionary:
	var total := int(roll.get("total", 0))
	var dice := _int_array(roll.get("dice", []))
	var patrons := _dictionary_array(table.get("patrons", []))
	if patrons.is_empty():
		return {}
	var kind := "number"
	if bool(settlement.get("seven_out", false)):
		kind = "seven_out_player" if str(shooter.get("id", "")) == "player" else "seven_out_table"
	elif bool(settlement.get("point_made", false)):
		kind = "point_made"
	elif int(settlement.get("point_before", 0)) == 0 and total in [7, 11]:
		kind = "natural"
	elif int(settlement.get("point_before", 0)) == 0 and total in [2, 3, 12]:
		kind = "craps"
	elif int(settlement.get("point_before", 0)) == 0 and int(settlement.get("point_after", 0)) != 0:
		kind = "point_set"
	elif dice.size() == 2 and int(dice[0]) == int(dice[1]) and total in [4, 6, 8, 10]:
		kind = "hardway"
	var lines := {
		"seven_out_player": ["Seven out-those dice turned cold in your hand.", "You sent the seven. Pass them left and let us rebuild."],
		"seven_out_table": ["Seven out. Good run; pass the dice and make room.", "That seven cleared half the rail. New shooter, new noise."],
		"point_made": ["Point hit! Keep the dice moving-this table is awake.", "That is the point. Press it or pocket it, but stay with us."],
		"natural": ["Winner on the come-out! The whole line eats.", "Seven or eleven-front line gets paid."],
		"craps": ["Craps on the come-out. Shake it off; the dice stay up.", "Short roll for the line. Same shooter, fresh chance."],
		"point_set": ["Point is %d. Now give us that number again." % total, "%d is home. Everybody find a number." % total],
		"hardway": ["Hard %d! Center action finally earns the shouting." % total, "Pair on the felt-hard %d for the rail." % total],
		"number": ["%d. Mark it and keep the rhythm." % total, "%d rolls; the table shifts its chips." % total],
	}
	var speaker_index := _stable_hash("%s:%d:%s" % [str(table.get("table_name", "craps")), int(table.get("roll_count", 0)), kind]) % patrons.size()
	for index in range(patrons.size()):
		var patron: Dictionary = patrons[index]
		patron["last_reaction"] = "blame" if kind == "seven_out_player" and index == speaker_index else "cheer" if kind in ["point_made", "natural", "hardway"] else "groan" if kind in ["craps", "seven_out_table"] else "watch"
		patrons[index] = patron
	table["patrons"] = patrons
	if bool(settlement.get("seven_out", false)):
		_rotate_shooter(table)
	var roll_count := int(table.get("roll_count", 0))
	var cooldown := maxi(1, int(_dict(_config().get("table_group", {})).get("chatter_cooldown_rolls", 2)))
	if kind == "number" and roll_count - int(table.get("last_chatter_roll", -cooldown)) < cooldown:
		return {}
	var options: Array = lines.get(kind, lines["number"])
	var line := str(options[roll_count % options.size()])
	var speaker: Dictionary = patrons[speaker_index]
	var request := {
		"event_id": "craps-talk:%s:%d:%s" % [str(table.get("table_name", "table")).to_lower().replace(" ", "-"), int(table.get("roll_count", 0)), kind],
		"game_id": get_id(),
		"patron_id": str(speaker.get("id", "")),
		"patron_name": str(speaker.get("name", "Player")),
		"seat_index": speaker_index,
		"variant_id": str(table.get("variant_id", "casino_craps")),
		"mood": str(speaker.get("mood", "animated")),
		"silhouette": str(speaker.get("silhouette", "coat")),
		"tell": str(speaker.get("tell", "watches the dice")),
		"node_id": kind,
		"reaction": kind,
		"voice_line": line,
		"roll_total": total,
		"shooter_id": str(shooter.get("id", "")),
		"shooter_name": str(shooter.get("name", "Shooter")),
		"address": "player" if kind == "seven_out_player" else "table",
	}
	table["last_table_chatter"] = request.duplicate(true)
	table["last_chatter_roll"] = roll_count
	var history := _dictionary_array(table.get("table_chatter_history", []))
	history.append(request.duplicate(true))
	var history_limit := maxi(1, int(_dict(_config().get("table_group", {})).get("chatter_history_limit", 12)))
	while history.size() > history_limit:
		history.pop_front()
	table["table_chatter_history"] = history
	return request


func _config() -> Dictionary:
	return _dict(definition.get("craps_config", {}))


func _street_config() -> Dictionary:
	return _dict(_dict(_config().get("variants", {})).get("street_craps", {}))


func _street_guidance_seen_flag() -> String:
	return str(_dict(_street_config().get("guidance", {})).get("seen_flag", "street_craps_guidance_seen"))


func _is_street_variant(environment: Dictionary) -> bool:
	var variant := _street_config()
	if variant.is_empty():
		return false
	var modifiers := _dict(environment.get("scenario_game_modifiers", {}))
	var hook_key := str(variant.get("scenario_hook_key", "game_hook"))
	return str(modifiers.get(hook_key, "")) == str(variant.get("scenario_hook_value", "street_craps"))


func _is_street_table(table: Dictionary, environment: Dictionary) -> bool:
	return str(table.get("variant_id", "")) == "street_craps" or _is_street_variant(environment)


func _street_bet_targets(table: Dictionary, rules: Dictionary) -> Array:
	var allowed := _string_array(_street_config().get("allowed_bets", []))
	var targets: Array = []
	for target_value in CrapsSurfaceViewModelScript.bet_targets(table, rules):
		if typeof(target_value) != TYPE_DICTIONARY:
			continue
		var target: Dictionary = (target_value as Dictionary).duplicate(true)
		var target_id := str(target.get("id", ""))
		var dynamic_odds := target_id.begins_with("come_odds_") or target_id.begins_with("dont_come_odds_")
		if not allowed.has("*") and not allowed.has(target_id) and not dynamic_odds:
			continue
		var source_rect: Rect2 = target.get("rect", Rect2())
		# Chalk Alley shares target identities and settlement with casino Craps,
		# but its wider cash/history rail needs a compact presentation footprint.
		target["rect"] = Rect2(94.0 + (source_rect.position.x - 62.0) * 0.82, source_rect.position.y, source_rect.size.x * 0.82, source_rect.size.y)
		targets.append(target)
	return targets


func _street_disperse_reason(run_state: RunState, environment: Dictionary, heat_delta: int) -> String:
	var disperse := _dict(_street_config().get("disperse", {}))
	if bool(disperse.get("sweep_adjacent", false)):
		var modifiers := _dict(environment.get("scenario_game_modifiers", {}))
		if bool(modifiers.get("sweep_adjacent", false)):
			return "sweep_adjacent"
		var node_id := str(environment.get("world_node_id", environment.get("archetype_id", ""))).strip_edges()
		if run_state != null and run_state.town_state != null and run_state.town_state.sweep_is_adjacent(node_id):
			return "sweep_adjacent"
	if heat_delta >= maxi(1, int(disperse.get("heat_spike_delta", 8))):
		return "heat_spike"
	return ""


func _working_wager_total(value: Variant) -> int:
	return CrapsRulesScript.working_wager_total(value)


func _mark_street_dispersed(table: Dictionary, reason: String) -> void:
	table["point"] = 0
	table["working_bets"] = _empty_working_bets()
	table["street_dispersed"] = true
	table["street_disperse_reason"] = reason
	table["hot_shooter_streak"] = 0
	table["table_energy"] = int(_dict(table.get("rules", {})).get("table_energy_min", 0))


func _resolve_street_disperse(run_state: RunState, environment: Dictionary, table: Dictionary, pending: Dictionary, reason: String, rng: RngStream) -> Dictionary:
	var refund := _working_wager_total(table.get("working_bets", {}))
	_mark_street_dispersed(table, reason)
	var message := str(_dict(_street_config().get("disperse", {})).get("message", "The circle breaks and unresolved stakes come back."))
	table["last_result"] = {"message": message, "bankroll_delta": refund, "bet_results": []}
	_update_environment_table(environment, table)
	var deltas := GameModule.empty_result_deltas()
	deltas["bankroll_delta"] = refund
	deltas["messages"] = [message]
	deltas["flags_set"] = {_street_guidance_seen_flag(): true}
	deltas["story_log"] = [{
		"type": "game_action",
		"game_id": get_id(),
		"action_id": "street_craps_disperse",
		"action_kind": "environment",
		"stake": CrapsRulesScript.pending_wager_total(pending),
		"bankroll_delta": refund,
		"currency": "cash",
		"currency_delta": refund,
		"street_disperse_reason": reason,
		"street_disperse_refund": refund,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
	}]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": "street_craps_disperse",
		"action_kind": "environment",
		"stake": CrapsRulesScript.pending_wager_total(pending),
		"bankroll_delta": refund,
		"deltas": deltas,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": message,
	})
	result["craps_variant"] = "street_craps"
	result["currency"] = "cash"
	result["street_dispersed"] = true
	result["street_disperse_reason"] = reason
	result["street_disperse_refund"] = refund
	result["street_pending_returned"] = CrapsRulesScript.pending_wager_total(pending)
	GameModule.apply_result(run_state, result, rng)
	return result


func _street_training_delta(run_state: RunState, settlement: Dictionary) -> Dictionary:
	if run_state == null:
		return {}
	var training := _dict(_street_config().get("training", {}))
	var trained_flag := str(training.get("trained_flag", "craps_setting_trained"))
	if bool(run_state.narrative_flags.get(trained_flag, false)):
		return {}
	var grant_outcomes := _string_array(training.get("grant_outcomes", []))
	var completed_line := false
	for result_value in _dictionary_array(settlement.get("bet_results", [])):
		var result: Dictionary = result_value
		if ["Pass Line", "Don't Pass"].has(str(result.get("label", ""))) and grant_outcomes.has(str(result.get("outcome", ""))):
			completed_line = true
			break
	if not completed_line:
		return {}
	var progress_flag := str(training.get("progress_flag", "craps_setting_street_progress"))
	var required := maxi(1, int(training.get("completed_line_resolutions_required", 1)))
	var grant := run_state.grant_shared_training_progress(progress_flag, trained_flag, required, 1, false)
	var progress := int(grant.get("progress", 0))
	var flags: Dictionary = grant.get("flags_set", {}) if typeof(grant.get("flags_set", {})) == TYPE_DICTIONARY else {}
	var message := ""
	if progress >= required:
		message = str(training.get("completion_line", ""))
	return {"flags_set": flags, "message": message}


func _item_effect_total(key: String, run_state: RunState) -> int:
	return run_state.item_effect_total(key, get_family(), "cheat") if run_state != null and run_state.has_method("item_effect_total") else 0


func _message_command(ui_state: Dictionary, message: String) -> Dictionary:
	var state := ui_state.duplicate(true)
	state["surface_message"] = message
	return GameModule.surface_command({"ui_state": state, "message": message})


func _surface_action_blocks() -> Array:
	return [{
		"actions": ["craps_bet", "craps_chip", "craps_clear", "craps_remove", "craps_undo", "craps_repeat", "craps_rebet", "craps_roll", "craps_throw", "craps_pass_dice", "craps_setting", "craps_switch", "craps_bet_page", "craps_working_toggle", "craps_working_select", "craps_working_page", "craps_take_down"],
		"while_animation": ROLL_CHANNEL,
		"reason": "The dice are in motion; no more bets, please.",
	}]


func _selected_surface_actions(setting: Dictionary, switching: Dictionary) -> Array:
	var result: Array = []
	if not setting.is_empty() and str(setting.get("skill_grade", "")).is_empty():
		result.append("craps_setting")
	if not switching.is_empty() and str(switching.get("skill_grade", "")).is_empty():
		result.append("craps_switch")
	return result


func _draw_street_surface(surface, state: Dictionary) -> bool:
	var board := Vector2(900, 474)
	surface.surface_begin_design_space(board)
	surface.draw_rect(Rect2(Vector2.ZERO, board), Color("#121416"))
	for y in range(42, 432, 42):
		surface.draw_line(Vector2(24, y), Vector2(876, y), Color(0.24, 0.20, 0.19, 0.44), 2.0)
		var offset := 22.0 if int(y / 42) % 2 == 0 else 62.0
		for x in range(int(offset), 880, 84):
			surface.draw_line(Vector2(x, y - 40), Vector2(x, y), Color(0.24, 0.20, 0.19, 0.34), 1.0)
	var circle_center := Vector2(358, 220)
	surface.draw_circle(circle_center, 254.0, Color(0.09, 0.10, 0.10, 0.72))
	surface.draw_arc(circle_center, 254.0, 0.0, TAU, 96, Color("#d9c5a4"), 3.0)
	surface.draw_arc(circle_center, 240.0, 0.0, TAU, 96, Color(0.76, 0.70, 0.60, 0.30), 1.0)
	surface.surface_title(str(state.get("table_name", "THE CHALK RING")).to_upper(), Vector2(58, 38), Color("#f0d3a1"))
	_draw_street_group(surface, state)
	if bool(state.get("street_dispersed", false)):
		surface.surface_label_centered("THE CIRCLE SCATTERED", Rect2(170, 176, 436, 34), 18, Color("#e5b07b"))
		surface.surface_label_centered("UNRESOLVED CASH RETURNED", Rect2(170, 214, 436, 24), 11, Color("#c5b8a5"))
	else:
		_draw_bet_page_tabs(surface, state, true)
		_draw_targets(surface, state, true)
		_draw_street_point(surface, state)
		_draw_street_dice(surface, state)
	_draw_street_side_panel(surface, state)
	_draw_street_controls(surface, state)
	if not bool(state.get("street_warning", false)) and not bool(state.get("street_dispersed", false)):
		Practice.draw_live_view_button(surface, state, Rect2(758, 425, 112, 36), "Tabletop")
	surface.surface_end_design_space()
	return true


func _draw_street_point(surface, state: Dictionary) -> void:
	var point := int(state.get("point", 0))
	var center := Vector2(635, 148)
	surface.draw_circle(center, 13.0, Color("#d8c8a9") if point != 0 else Color("#262626"))
	surface.draw_circle(center, 13.0, Color("#efe1c4"), false, 1.5)
	surface.surface_label_centered("OFF" if point == 0 else "P%d" % point, Rect2(center - Vector2(14, 6), Vector2(28, 12)), 8, Color("#171717") if point != 0 else Color("#efe1c4"))


func _draw_street_dice(surface, state: Dictionary) -> void:
	var dice := _array(_dict(state.get("last_roll", {})).get("dice", []))
	if dice.size() != 2:
		return
	var progress: float = float(surface.surface_animation_progress(ROLL_CHANNEL)) if surface.surface_animation_active(ROLL_CHANNEL) else 1.0
	if bool(state.get("reduce_motion", false)):
		progress = 1.0
	for index in range(2):
		var fallback := Vector2(635, 188 + index * 36)
		# The casino trajectory uses the wide felt. Project the street throw into
		# the chalk ring's narrow dice lane so its resting state never enters the
		# wager grid or the cash/history rail.
		var start := Vector2(430 + index * 18, 342 + index * 8)
		var center := fallback if progress >= 1.0 else start.lerp(fallback, progress) + Vector2(0, -sin(progress * PI) * (72.0 + index * 9.0))
		var rect := Rect2(center - Vector2(14, 14), Vector2(28, 28))
		surface.draw_rect(rect, Color("#d7c9ad"))
		surface.draw_rect(rect, Color("#4a4034"), false, 2.0)
		surface.surface_label_centered(PlayerTextScript.whole_number(dice[index]), rect, 14, Color("#171717"))


func _draw_street_side_panel(surface, state: Dictionary) -> void:
	var rect := Rect2(650, 64, 220, 278)
	surface.draw_rect(rect, Color(0.05, 0.06, 0.06, 0.90))
	surface.draw_rect(rect, Color("#8f775b"), false, 1.0)
	surface.surface_label_centered("CASH IN HAND", Rect2(658, 76, 204, 20), 12, Color("#f0d3a1"))
	var working_rows := _array(state.get("working_bet_rows", []))
	var page := clampi(int(state.get("working_bet_page", 0)), 0, maxi(0, int(state.get("working_bet_page_count", 1)) - 1))
	var page_count := maxi(1, int(state.get("working_bet_page_count", 1)))
	surface.surface_label_centered("<", Rect2(660, 104, 24, 18), 11, Color("#f0d3a1"))
	surface.surface_label_centered("WORKING %d/%d" % [page + 1, page_count], Rect2(684, 104, 152, 18), 9, Color("#d8c8a9"))
	surface.surface_label_centered(">", Rect2(836, 104, 24, 18), 11, Color("#f0d3a1"))
	if page_count > 1 and not bool(state.get("interaction_locked", false)):
		surface.surface_add_focusable_hit(Rect2(658, 102, 28, 22), "craps_working_page", 0)
		surface.surface_add_focusable_hit(Rect2(834, 102, 28, 22), "craps_working_page", 1)
	var selected := str(state.get("selected_working_id", ""))
	for local_index in range(5):
		var index := page * 5 + local_index
		if index >= working_rows.size():
			break
		var row: Dictionary = working_rows[index]
		var row_rect := Rect2(666, 126 + local_index * 16, 188, 14)
		var active := str(row.get("id", "")) == selected
		if active:
			surface.draw_rect(row_rect, Color(0.35, 0.29, 0.20, 0.84))
		surface.surface_label_centered("%s  $%d" % [str(row.get("label", "")).to_upper().left(20), int(row.get("stake", 0))], row_rect, 8, Color("#fff0d0") if active else Color("#c5b8a5"))
		if not bool(state.get("interaction_locked", false)):
			surface.surface_add_focusable_hit(row_rect, "craps_working_select", index)
	if working_rows.is_empty():
		surface.surface_label_centered("NO WORKING WAGERS", Rect2(666, 142, 188, 18), 9, Color("#8d877d"))
	surface.surface_label_centered("LAST THROWS", Rect2(658, 214, 204, 18), 10, Color("#f0d3a1"))
	var rows := _array(state.get("roll_history", []))
	for index in range(mini(rows.size(), 4)):
		var row: Dictionary = rows[index]
		var dice := _array(row.get("dice", []))
		if dice.size() == 2:
			surface.surface_label_centered("%d   %d + %d" % [int(row.get("total", 0)), int(dice[0]), int(dice[1])], Rect2(670, 238 + index * 22, 180, 18), 9, Color("#c5b8a5"))


func _draw_street_controls(surface, state: Dictionary) -> void:
	if bool(state.get("table_talk_active", false)):
		surface.surface_label_centered("ANSWER THE TABLE TO CONTINUE", Rect2(170, 420, 460, 30), 11, Color("#f0d3a1"))
		return
	_draw_denomination_controls(surface, state, 42.0, 386.0, true)
	var throw_label := "THROW" if bool(state.get("player_is_shooter", false)) else "CALL ROLL"
	var actions := [
		{"id": "craps_working_toggle", "label": "WORKING" if bool(state.get("working_on_come_out", false)) else "WORK OFF", "rect": Rect2(322, 386, 82, 28), "enabled": not bool(state.get("interaction_locked", false))},
		{"id": "craps_take_down", "label": "TAKE DOWN", "rect": Rect2(410, 386, 100, 28), "enabled": bool(state.get("can_take_down", false))},
		{"id": "craps_setting", "label": "SET DICE", "rect": Rect2(518, 386, 106, 28), "enabled": bool(state.get("craps_setting_available", false)) and not bool(state.get("interaction_locked", false)) and not bool(state.get("street_warning", false))},
		{"id": "craps_remove", "label": "REMOVE", "rect": Rect2(42, 428, 82, 32), "enabled": bool(state.get("can_remove", false))},
		{"id": "craps_undo", "label": "UNDO", "rect": Rect2(130, 428, 72, 32), "enabled": bool(state.get("can_undo", false))},
		{"id": "craps_clear", "label": "CLEAR", "rect": Rect2(208, 428, 72, 32), "enabled": bool(state.get("can_clear", false))},
		{"id": "craps_repeat", "label": "REPEAT", "rect": Rect2(286, 428, 82, 32), "enabled": bool(state.get("can_repeat", false))},
		{"id": "craps_rebet", "label": "RE-BET", "rect": Rect2(374, 428, 82, 32), "enabled": bool(state.get("can_rebet", false))},
		{"id": "craps_pass_dice", "label": "PASS DICE", "rect": Rect2(462, 424, 94, 38), "enabled": bool(state.get("can_pass_dice", false))},
		{"id": "craps_throw", "label": "BREAK UP" if bool(state.get("street_warning", false)) else throw_label, "rect": Rect2(562, 424, 104, 38), "enabled": bool(state.get("can_roll", false))},
	]
	for action_value in actions:
		var action: Dictionary = action_value
		var rect: Rect2 = action.get("rect", Rect2())
		var enabled := bool(action.get("enabled", false))
		surface.draw_rect(rect, Color("#855f31") if enabled else Color("#303130"))
		surface.draw_rect(rect, Color("#f0d3a1") if enabled else Color("#67645f"), false, 1.0)
		surface.surface_label_centered(str(action.get("label", "")), rect, 10, Color("#fff0d0") if enabled else Color("#88847d"))
		if enabled:
			surface.surface_add_focusable_hit(rect, str(action.get("id", "")), -1)


func _draw_targets(surface, state: Dictionary, focusable := false) -> void:
	var targets := _array(state.get("bet_targets", []))
	var pending := _dict(state.get("craps_pending_bets", {}))
	var page := str(state.get("bet_page", "line"))
	for index in range(targets.size()):
		var target: Dictionary = targets[index]
		if str(target.get("page", "line")) != page:
			continue
		var rect: Rect2 = target.get("rect", Rect2())
		var enabled := bool(target.get("enabled", false))
		var active := int(pending.get(str(target.get("id", "")), 0)) > 0
		var accent := Color("#f5e6a8") if enabled else Color("#53736a")
		surface.draw_rect(rect, Color(0.09, 0.32, 0.25, 0.88) if active else Color(0.02, 0.14, 0.11, 0.52))
		surface.draw_rect(rect, accent, false, 2 if active else 1)
		surface.surface_label_centered(str(target.get("label", "BET")), Rect2(rect.position + Vector2(2, 3), Vector2(rect.size.x - 4, rect.size.y - 16)), 10, accent)
		surface.surface_label_centered(str(target.get("payout", "")), Rect2(rect.position + Vector2(2, rect.size.y - 15), Vector2(rect.size.x - 4, 11)), 7, Color("#d1dfd7"))
		if enabled:
			if focusable:
				surface.surface_add_focusable_hit(rect, "craps_bet", index)
			else:
				surface.surface_add_exact_hit(rect, "craps_bet", index)
	_draw_npc_bet_chips(surface, state, targets, page)


func _draw_bet_page_tabs(surface, state: Dictionary, focusable := false) -> void:
	var pages := ["line", "numbers", "props", "odds"]
	var selected := str(state.get("bet_page", "line"))
	for index in range(pages.size()):
		var page := str(pages[index])
		var rect := Rect2(86 + index * 132, 96, 124, 28)
		var active := page == selected
		surface.draw_rect(rect, Color("#9a6d2a") if active else Color("#172e29"))
		surface.draw_rect(rect, Color("#fff0bd") if active else Color("#6f9588"), false, 1.0)
		surface.surface_label_centered(page.to_upper(), rect, 10, Color("#fff5d2"))
		if not bool(state.get("interaction_locked", false)):
			if focusable:
				surface.surface_add_focusable_hit(rect, "craps_bet_page", index)
			else:
				surface.surface_add_exact_hit(rect, "craps_bet_page", index)


func _draw_npc_bet_chips(surface, state: Dictionary, targets: Array, page: String) -> void:
	var target_rects := {}
	for target_value in targets:
		if typeof(target_value) == TYPE_DICTIONARY and str((target_value as Dictionary).get("page", "line")) == page:
			target_rects[str((target_value as Dictionary).get("id", ""))] = (target_value as Dictionary).get("rect", Rect2())
	var stack_offsets := {}
	for bet_value in _dictionary_array(state.get("npc_bets", [])):
		var bet: Dictionary = bet_value
		var target_id := str(bet.get("target_id", ""))
		if not target_rects.has(target_id):
			continue
		var rect: Rect2 = target_rects[target_id]
		var offset := int(stack_offsets.get(target_id, 0))
		var center := rect.position + Vector2(12 + offset * 11, rect.size.y - 9)
		var chip_color := _npc_chip_color(str(bet.get("chip_color", "cyan")))
		surface.draw_circle(center, 6.0, Color("#101015"))
		surface.draw_circle(center, 5.0, chip_color)
		surface.draw_circle(center, 5.0, Color("#fff5d2"), false, 1.0)
		stack_offsets[target_id] = offset + 1


func _npc_chip_color(name: String) -> Color:
	match name:
		"orange": return Color("#e99a52")
		"pink": return Color("#e56c9f")
		"yellow": return Color("#e6c75c")
		"teal": return Color("#55b8a2")
		_: return Color("#66c8de")


func _idle_rail_motion(surface) -> Dictionary:
	var clock := float(surface.surface_flicker()) if surface != null and surface.has_method("surface_flicker") else 0.0
	var sweep := (sin(clock * 1.35) + 1.0) * 0.5
	return {
		"marker_x": 92.0 + sweep * 492.0,
		"glow": 0.34 + 0.16 * sin(clock * 2.1),
	}


func _draw_idle_rail_motion(surface) -> void:
	var motion := _idle_rail_motion(surface)
	var marker := Vector2(float(motion.get("marker_x", 338.0)), 65.0)
	var glow := clampf(float(motion.get("glow", 0.34)), 0.18, 0.55)
	# One moving brass rail marker is enough to keep the table alive without
	# allocating snapshots or maintaining another runtime animation channel.
	surface.draw_circle(marker, 6.0, Color(0.94, 0.77, 0.35, glow * 0.45))
	surface.draw_circle(marker, 3.0, Color(0.98, 0.89, 0.58, glow))


func _draw_casino_ritual_cast(surface, state: Dictionary) -> void:
	var positions := _casino_patron_positions()
	_draw_group_characters(surface, state, positions, false)
	_draw_staff_marker(surface, Vector2(58, 332), str(state.get("dealer_name", "Stickperson")), "STICK")
	_draw_staff_marker(surface, Vector2(44, 232), "BASE", "PAY")
	_draw_staff_marker(surface, Vector2(716, 232), "BASE", "COLLECT")


func _draw_street_group(surface, state: Dictionary) -> void:
	var positions := _street_patron_positions()
	_draw_group_characters(surface, state, positions, true)
	_draw_staff_marker(surface, Vector2(620, 338), str(state.get("dealer_name", "Caller")), "CALLER")


func _casino_patron_positions() -> Array:
	return [Vector2(94, 52), Vector2(228, 42), Vector2(450, 38), Vector2(630, 42), Vector2(750, 52)]


func _street_patron_positions() -> Array:
	return [Vector2(66, 106), Vector2(158, 54), Vector2(270, 34), Vector2(390, 34), Vector2(506, 54), Vector2(602, 112)]


func _draw_group_characters(surface, state: Dictionary, positions: Array, street: bool) -> void:
	var patrons := _dictionary_array(state.get("patrons", []))
	var shooter_id := str(_dict(state.get("shooter", {})).get("id", "player"))
	for index in range(mini(patrons.size(), positions.size())):
		var patron: Dictionary = patrons[index]
		var position: Vector2 = positions[index]
		var is_shooter := str(patron.get("id", "")) == shooter_id
		var talking := bool(patron.get("tell_active", false))
		var accent := Color("#f1c45b") if is_shooter else _npc_chip_color(str(patron.get("chip_color", "cyan")))
		TableGameVisualsScript._draw_table_character(surface, {
			"name": str(patron.get("name", "Player")),
			"skin": Color("#c49371"), "hair": Color("#201923"),
			"jacket": Color("#2a2524") if street else Color("#25202b"),
			"accent": accent, "role": "shooter" if is_shooter else "patron",
			"pose": "snitch" if talking else "watching" if is_shooter else "idle",
			"eye_offset": 2.0 if talking or is_shooter else 0.0,
			"blink": fposmod(surface.surface_flicker() + float(int(patron.get("animation_offset", 0))) / 1000.0, 3.1) > 2.94,
			"holding_card": false, "silhouette": str(patron.get("silhouette", "coat")),
		}, position + Vector2(0, 50), 0.64, surface.surface_flicker() + float(index) * 0.37)
		if is_shooter:
			surface.surface_label_centered("DICE", Rect2(position.x - 24, position.y + 55, 48, 14), 8, Color("#f5e6a8"))


func _draw_staff_marker(surface, center: Vector2, name: String, role: String) -> void:
	surface.draw_circle(center, 13.0, Color("#e0c49a"))
	surface.draw_rect(Rect2(center + Vector2(-16, 13), Vector2(32, 18)), Color("#4b2330"))
	surface.surface_label_centered(role, Rect2(center.x - 32, center.y + 34, 64, 12), 7, Color("#f5e6a8"))
	surface.surface_label_centered(name.left(10), Rect2(center.x - 42, center.y - 25, 84, 12), 7, Color("#d8c8a9"))


func _draw_point_puck(surface, state: Dictionary) -> void:
	var point := int(state.get("point", 0))
	var center := Vector2(726, 112)
	surface.draw_circle(center, 18.0, Color("#f3eee0") if point != 0 else Color("#222a28"))
	surface.draw_circle(center, 18.0, Color("#d6af4b"), false, 2)
	surface.surface_label_centered("OFF" if point == 0 else PlayerTextScript.whole_number(point), Rect2(center - Vector2(18, 7), Vector2(36, 14)), 10, Color("#071713") if point != 0 else Color("#f3eee0"))


func _draw_dice(surface, state: Dictionary) -> void:
	var roll := _dict(state.get("last_roll", {}))
	var dice := _array(roll.get("dice", []))
	if dice.size() != 2:
		return
	var progress: float = float(surface.surface_animation_progress(ROLL_CHANNEL)) if surface.surface_animation_active(ROLL_CHANNEL) else 1.0
	if bool(state.get("reduce_motion", false)):
		progress = 1.0
	var trajectory := _dict(roll.get("throw_trajectory", {}))
	for index in range(2):
		var fallback := Vector2(680 + index * 50, 174)
		var center := _trajectory_position(trajectory, "die_a" if index == 0 else "die_b", progress, fallback)
		var rect := Rect2(center - Vector2(18, 18), Vector2(36, 36))
		surface.draw_rect(rect, Color("#eee7d2"))
		surface.draw_rect(rect, Color("#9a7735"), false, 2)
		surface.surface_label_centered(PlayerTextScript.whole_number(dice[index]), rect, 16, Color("#171b19"))


func _draw_history(surface, state: Dictionary) -> void:
	var rect := Rect2(774, 52, 112, 210)
	surface.draw_rect(rect, Color("#101c1a"))
	surface.draw_rect(rect, Color("#6d978a"), false, 1)
	surface.surface_label_centered("ROLLS", Rect2(778, 58, 104, 18), 11, Color("#f5e6a8"))
	var rows := _array(state.get("roll_history", []))
	for index in range(rows.size()):
		var row: Dictionary = rows[index]
		var dice := _array(row.get("dice", []))
		if dice.size() == 2:
			surface.surface_label_centered("%d  Â·  %d + %d" % [int(row.get("total", 0)), int(dice[0]), int(dice[1])], Rect2(780, 82 + index * 22, 100, 18), 9, Color("#d1dfd7"))


func _draw_working_bets(surface, state: Dictionary) -> void:
	var rect := Rect2(774, 272, 112, 112)
	surface.draw_rect(rect, Color("#101c1a"))
	surface.draw_rect(rect, Color("#6d978a"), false, 1)
	var rows := _array(state.get("working_bet_rows", []))
	var page := clampi(int(state.get("working_bet_page", 0)), 0, maxi(0, int(state.get("working_bet_page_count", 1)) - 1))
	var page_count := maxi(1, int(state.get("working_bet_page_count", 1)))
	surface.surface_label_centered("WORK %d/%d" % [page + 1, page_count], Rect2(792, 276, 76, 16), 9, Color("#f5e6a8"))
	if page_count > 1 and not bool(state.get("interaction_locked", false)):
		surface.surface_label_centered("<", Rect2(778, 276, 14, 16), 10, Color("#66c8de"))
		surface.surface_label_centered(">", Rect2(868, 276, 14, 16), 10, Color("#66c8de"))
		surface.surface_add_focusable_hit(Rect2(776, 274, 18, 20), "craps_working_page", 0)
		surface.surface_add_focusable_hit(Rect2(866, 274, 18, 20), "craps_working_page", 1)
	var start := page * 5
	var selected := str(state.get("selected_working_id", ""))
	for local_index in range(5):
		var index := start + local_index
		if index >= rows.size():
			break
		var row: Dictionary = rows[index]
		var row_rect := Rect2(778, 296 + local_index * 16, 104, 14)
		var active := str(row.get("id", "")) == selected
		if active:
			surface.draw_rect(row_rect, Color(0.22, 0.45, 0.40, 0.72))
		surface.surface_label_centered("%s  %d" % [str(row.get("label", "")).left(12), int(row.get("stake", 0))], row_rect, 7, Color("#fff0bd") if active else Color("#d1dfd7"))
		if not bool(state.get("interaction_locked", false)):
			surface.surface_add_focusable_hit(row_rect, "craps_working_select", index)


func _draw_controls(surface, state: Dictionary) -> void:
	if bool(state.get("table_talk_active", false)):
		surface.surface_label_centered("ANSWER THE TABLE TO CONTINUE", Rect2(250, 410, 400, 32), 11, Color("#66c8de"))
		return
	_draw_denomination_controls(surface, state, 64.0, 392.0, false)
	var throw_label := "THROW" if bool(state.get("player_is_shooter", false)) else "CALL ROLL"
	var actions := [
		{"id": "craps_clear", "label": "CLEAR", "rect": Rect2(300, 392, 60, 28), "enabled": bool(state.get("can_clear", false))},
		{"id": "craps_remove", "label": "REMOVE", "rect": Rect2(366, 392, 68, 28), "enabled": bool(state.get("can_remove", false))},
		{"id": "craps_undo", "label": "UNDO", "rect": Rect2(440, 392, 58, 28), "enabled": bool(state.get("can_undo", false))},
		{"id": "craps_repeat", "label": "REPEAT", "rect": Rect2(504, 392, 66, 28), "enabled": bool(state.get("can_repeat", false))},
		{"id": "craps_rebet", "label": "RE-BET", "rect": Rect2(576, 392, 66, 28), "enabled": bool(state.get("can_rebet", false))},
		{"id": "craps_take_down", "label": "TAKE DOWN", "rect": Rect2(648, 392, 110, 28), "enabled": bool(state.get("can_take_down", false))},
		{"id": "craps_working_toggle", "label": "WORKING" if bool(state.get("working_on_come_out", false)) else "WORK OFF", "rect": Rect2(300, 430, 78, 30), "enabled": not bool(state.get("interaction_locked", false))},
		{"id": "craps_setting", "label": "SET DICE", "rect": Rect2(384, 430, 88, 30), "enabled": bool(state.get("craps_setting_available", false)) and not bool(state.get("interaction_locked", false))},
		{"id": "craps_switch", "label": "SWITCH", "rect": Rect2(478, 430, 78, 30), "enabled": bool(state.get("craps_switching_available", false)) and not bool(state.get("interaction_locked", false))},
		{"id": "craps_pass_dice", "label": "PASS", "rect": Rect2(562, 428, 76, 34), "enabled": bool(state.get("can_pass_dice", false))},
		{"id": "craps_throw", "label": throw_label, "rect": Rect2(644, 428, 114, 34), "enabled": bool(state.get("can_roll", false))},
	]
	for action_value in actions:
		var action: Dictionary = action_value
		var rect: Rect2 = action.get("rect", Rect2())
		var enabled := bool(action.get("enabled", false))
		surface.draw_rect(rect, Color("#a4762b") if enabled else Color("#293c37"))
		surface.draw_rect(rect, Color("#f5e6a8") if enabled else Color("#587269"), false, 1)
		surface.surface_label_centered(str(action.get("label", "")), rect, 10, Color("#fff5d2") if enabled else Color("#80978f"))
		if enabled:
			surface.surface_add_focusable_hit(rect, str(action.get("id", "")), -1)


func _draw_denomination_controls(surface, state: Dictionary, start_x: float, y: float, street: bool) -> void:
	var denominations := _array(state.get("chip_denominations", []))
	var selected := int(state.get("selected_chip", 0))
	var enabled := not bool(state.get("interaction_locked", false))
	var spacing := 46.0 if street else 39.0
	var width := 42.0 if street else 36.0
	for index in range(mini(denominations.size(), 6)):
		var amount := int(denominations[index])
		var rect := Rect2(start_x + float(index) * spacing, y, width, 28)
		var active := amount == selected
		surface.draw_rect(rect, Color("#9c7138") if active and enabled else Color("#3b493f"))
		surface.draw_rect(rect, Color("#fff0d0") if active and enabled else Color("#64776f"), false, 1.0)
		surface.surface_label_centered(("$" if street else "") + PlayerTextScript.whole_number(amount), rect, 10, Color("#fff5d2") if enabled else Color("#80978f"))
		if enabled:
			surface.surface_add_focusable_hit(rect, "craps_chip", index)


func _empty_result(action_id: String, stake: int, environment: Dictionary, text: String) -> Dictionary:
	return GameModule.build_action_result({
		"ok": false,
		"type": "game_action",
		"source_id": get_id(),
		"game_id": get_id(),
		"action_id": action_id,
		"action_kind": "unknown",
		"stake": stake,
		"environment_id": environment.get("id", ""),
		"environment_archetype_id": environment.get("archetype_id", ""),
		"message": text,
	})


func _fallback_rng(environment: Dictionary) -> RngStream:
	var rng := RngStream.new()
	rng.configure(_stable_hash("%s:%s" % [get_id(), str(environment.get("id", "craps"))]))
	return rng


func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _array(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
