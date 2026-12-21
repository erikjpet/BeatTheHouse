extends SceneTree

const Token := preload("res://scripts/games/slots/slot_token.gd")

var game: Dictionary
var rng := RngStream.new()
var resolver := SlotResolver.new()
var failed := false


func _initialize() -> void:
	rng.configure(40197)
	for definition in JSON.parse_string(FileAccess.get_file_as_string("res://data/games/games.json")):
		if definition.id == "slot":
			game = definition
	for format_id in ["classic_3_reel", "line_5x3", "video_feature"]:
		for family in ["buffalo", "pinball"]:
			var machine := SlotMachineGenerator.new().build_machine_from_ids(game, {"type_id": family, "format_id": format_id}, rng)
			_check_token(machine)
			if family == "buffalo":
				_check_feature_limit(machine)
	for layout in [PinballBoards.bumper_alley(), PinballBoards.lock_cascade(), PinballBoards.jackpot_works()]:
		_check_pinball(layout)
	quit(1 if failed else 0)


func _require(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		push_error(reason)


func _spin(machine: Dictionary, action := "spin", ui := {}) -> Dictionary:
	return resolver.resolve_spin(FunctionOptions.SlotResolveOptions.from({
		"machine": machine, "definition": game, "action_id": action, "rng": rng,
		"selected_bet": SlotMachineState.selected_bet(machine), "ui_state": ui,
	}))


func _check_token(machine: Dictionary) -> void:
	var timing := Token.timing(machine, {})
	var centre := int(timing.period) - int(timing.offset)
	var gold := {"slot_token_time_msec": centre}
	_require(not _spin(machine, Token.ACTION, gold).result.ok, "Unarmed token paid.")
	var armed := machine.duplicate(true)
	armed["token_armed"] = true
	var hit := _spin(armed, Token.ACTION, gold)
	var bonus: Dictionary = hit.machine.active_bonus
	_require(hit.result.slot_feature_triggered and bonus.active and not bonus.complete and bonus.family == machine.type_id, "Gold did not open the cabinet bonus.")
	_require(not hit.result.slot_jackpot_won and hit.result.slot_payout == 0 and hit.result.slot_net == -2 and bonus.stake == 2, "Gold must charge one wager and leave winnings to the bonus.")
	_require(hit.machine.slot_win_kind == "feature" and hit.machine.slot_win_count >= 3, "Gold did not land the bonus symbols.")
	_require(hit.machine.token_cooldown == Token.RELOAD and not _spin(hit.machine, Token.ACTION, gold).result.ok, "Token could be reused during a bonus.")
	if machine.type_id == "pinball":
		var boards := {"classic_3_reel": "em_bumper_drop", "line_5x3": "lane_multiball", "video_feature": "video_feature"}
		_require(bonus.mode == boards[machine.format_id] and not bonus.launch_in_progress, "Wrong board or ball already launched.")
	else:
		var modes := ["free_games"] if machine.format_id == "classic_3_reel" else ["free_games", "hold_and_spin", "wheel"]
		_require(bonus.mode in modes, "Buffalo opened an unsupported bonus.")
	var play := resolver.resolve_bonus_action_owned(hit.machine, "slot_bonus_launch", rng, game)
	_require(play.result.ok and play.result.stake == 0 and play.result.slot_bonus_family == machine.type_id, "The unlocked bonus could not be played for free.")
	var blue := _spin(armed, Token.ACTION, {"slot_token_time_msec": centre + int(timing.gold) + 1})
	var red := _spin(armed, Token.ACTION, {"slot_token_time_msec": centre - int(timing.period) / 2})
	var rim: Dictionary = blue.machine.slot_animation_plan.nudge
	var miss: Dictionary = red.machine.slot_animation_plan.nudge
	_require(not rim.early and miss.early and rim.skill_outcome == "close" and miss.skill_outcome == "miss", "Nudge lost its timing feedback.")
	_require(absf(rim.position) > rim.center and absf(rim.position) <= rim.rim and absf(miss.position) > miss.rim, "Pin contact disagrees with the awarded outcome.")
	var reverse := Token.grade(timing,centre+int(timing.period))
	_require(reverse.skill_outcome == "perfect" and is_zero_approx(reverse.position), "Return pass could not score a center hit.")
	_require(blue.result.slot_net == 0 and red.result.slot_net == -2, "Blue or red paid the wrong amount.")
	_require(not blue.result.slot_feature_triggered and not red.result.slot_feature_triggered, "A missed token started a bonus.")
	_require(red.result.deltas.suspicion_delta > hit.result.deltas.suspicion_delta and hit.result.deltas.suspicion_delta > 0, "Token heat did not reflect risk.")
	_require(not _spin(machine, "nudge").result.ok, "Legacy nudge bypassed the pin.")


func _check_feature_limit(machine: Dictionary) -> void:
	var bucket: Dictionary = machine.bonus_state.per_bet.bet_2
	bucket["paid_since_feature"] = SlotFamilyBuffalo.FEATURE_LIMIT - 1
	var other := SlotMachineState.set_selected_bet(machine.duplicate(true), "bet_5")
	_require(SlotFamilyBuffalo.spins_left(other) == SlotFamilyBuffalo.FEATURE_LIMIT, "Feature guarantee leaked between bets.")
	var next := _spin(SlotMachineState.normalize(machine))
	_require(next.result.slot_feature_triggered, "A paid spin exceeded the Buffalo dry streak limit.")
	_require(SlotFamilyBuffalo.spins_left(next.machine) == SlotFamilyBuffalo.FEATURE_LIMIT, "Bonus failed to reset its streak.")


func _check_pinball(layout: Dictionary) -> void:
	var sim := PinballSim.new()
	sim.configure(PinballBoard.new().compile(layout), 1203)
	var cushioned := PinballBoard.new().compile(layout, {"tilt_dampener_percent": 45})
	_require(cushioned.max_speed < sim.max_speed, "Dampener did not soften high-speed shots.")
	var ball := sim.launch_ball({"power": 1.0})
	_require(ball >= 0 and sim.velocities[ball].length() < 1.25, "Plunger launches too fast.")
	var launch := sim.velocities[ball].y
	sim.step_tick()
	_require(sim.velocities[ball].y > launch and sim.gravity < 1.0, "Pinball does not accelerate down a shallow table.")
	while sim.active_ball_count() > 0 and sim.tick <= sim.max_ticks:
		sim.step_tick()
	_require(sim.active_ball_count() == 0, "Ball failed to drain.")
