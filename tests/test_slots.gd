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
			_check_nudge(machine)
			if family == "buffalo":
				_check_feature_limit(machine)
	for layout in [PinballBoards.bumper_alley(), PinballBoards.lock_cascade(), PinballBoards.jackpot_works()]:
		_check_pinball(layout)
	_check_buffalo_auto()
	_check_pinball_coin_out()
	_check_pinball_stake()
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


func _check_nudge(machine: Dictionary) -> void:
	_require(not _spin(machine, Token.ACTION).result.ok, "Idle nudge placed a wager.")
	var pinball: bool = machine.type_id == "pinball"
	var tables: Dictionary = game.slot_buffalo_config.outcome_tables
	var key := "video_feature" if machine.format_id == "video_feature" else "base"
	var table: Array = game.slot_pinball_config.outcome_table if pinball else tables[key]
	var original := table.duplicate(true)
	var presentation := SlotPresentation.new()
	var thud := func(cue: Dictionary) -> bool: return cue.cue_id == "slot_token_thud"
	var windup := func(cue: Dictionary) -> bool: return cue.cue_id == "slot_nudge_windup"
	for natural in [false,true]:
		var id := ("bonus" if pinball else "free_games") if natural else "near_miss"
		table.assign(original.filter(func(item): return item.id == id))
		var paid := _spin(machine)
		table.assign(original)
		var rolled: Dictionary = paid.machine
		var pending := presentation.surface_state(rolled, null, game)
		var cues: Array = pending.slot_audio_cues
		_require(cues.filter(thud).size() == (3 if natural else 2) and cues.filter(windup).size() == 1,
			"Each landing needs an impact and the moving third reel needs one warning.")
		var spring: Dictionary = rolled.slot_animation_plan.get("spring", {})
		_require(not spring.is_empty() and paid.result.slot_feature_triggered == natural, "Untouched tease changed the natural result.")
		if spring.is_empty():
			continue
		var crest := int(spring.bell)
		_require(rolled.slot_animation_plan.tease_active and rolled.slot_reel_timeline.back().tease, "Nudge needs a live slow roll.")
		var reaction := Token.sample(spring, crest + Token.REACTION_MSEC/2)
		_require(reaction.skill_outcome=="perfect", "The bell left no opportunity to react.")
		var press := {"nudge_spin": rolled.slot_animation_id, "nudge_ms": crest}
		_require(not _spin(rolled,Token.ACTION,{"nudge_spin": "old", "nudge_ms": crest}).result.ok, "Stale press changed another spin.")
		var hit := _spin(rolled,Token.ACTION,press)
		var caught: Array = presentation.surface_state(hit.machine, null, game).slot_audio_cues
		_require(caught.filter(thud).size() == 1 and caught.filter(windup).is_empty(),
			"Catching the third symbol replayed the lead-in or lost the final impact.")
		var bonus: Dictionary = hit.machine.active_bonus
		_require(hit.result.slot_feature_triggered and bonus.active and bonus.family == machine.type_id and bonus.stake == 2, "Catch did not start the cabinet bonus.")
		if natural:
			_require(bonus.mode == rolled.active_bonus.mode, "A catch rerolled a natural bonus.")
			var spin := {"active_id": rolled.slot_animation_id, "elapsed": rolled.slot_animation_duration_msec * 0.001}
			var shown := presentation.surface_state(rolled, null, game, {"surface_runtime_status": {"surface_animations": {"slot_spin": spin}}})
			_require(SlotPresentation.bonus_event(pending.slot_active_bonus).is_empty() and
				SlotPresentation.bonus_event(shown.slot_active_bonus) == ("pinball" if pinball else bonus.mode),
				"A natural bonus must stay hidden until the reels commit the award.")
		_require(hit.machine.slot_win_count >= 3 and hit.machine.slot_win_kind == "feature", "Catch did not land the winning symbols.")
		_require(hit.result.slot_stake_cost == 0 and hit.result.slot_net == 0 and hit.machine.spin_count == rolled.spin_count and hit.machine.coin_in == rolled.coin_in, "Nudge charged a second spin.")
		_require(not _spin(hit.machine, Token.ACTION, press).result.ok, "Nudge could be repeated.")
		var miss := _spin(rolled,Token.ACTION,{"nudge_spin": rolled.slot_animation_id, "nudge_ms": spring.start})
		var missed: Array = presentation.surface_state(miss.machine, null, game).slot_audio_cues
		_require(missed.filter(thud).is_empty() and missed.filter(windup).is_empty(), "A slipped token sounded like a landing.")
		_require(not miss.machine.active_bonus.active and not miss.result.slot_feature_triggered and miss.machine.last_net == -2 and miss.result.slot_net == 0, "Miss failed to bust the original stake.")
		_require(miss.machine.slot_animation_plan.nudge.busted == natural, "Lost natural bonus not identified.")
		_require(miss.result.deltas.suspicion_delta > hit.result.deltas.suspicion_delta and hit.result.deltas.suspicion_delta > 0, "Nudge Heat did not reflect risk.")
		_require(not _spin(rolled,Token.ACTION,{"nudge_spin": rolled.slot_animation_id, "nudge_ms": spring.end}).result.ok, "A finished spin could be changed.")


func _check_buffalo_auto() -> void:
	var slots := SlotGame.new()
	slots.setup(game)
	for mode in ["free_games", "hold_and_spin"]:
		var machine := SlotMachineGenerator.new().build_machine_from_ids(game, {"type_id":"buffalo","format_id":"line_5x3"}, rng)
		machine.active_bonus = SlotFamilyBuffalo.new().open_feature(machine, {"classification":mode}, 2, rng, game)
		var env := {"id":"casino", "game_states":{}}
		slots._write_machine(env, machine)
		var now := {"surface_time_msec": 1000}
		var later := {"surface_time_msec": 60000}
		slots.surface_auto_action_command(now, null, env)
		var step := slots.surface_auto_action_command(later, null, env)
		_require(step.get("action_id") == "slot_bonus_launch", "Buffalo Auto did not advance the awarded feature.")
		slots.surface_action_command("slot_auto_toggle", 0, false, now, null, env)
		_require(not slots.surface_needs_auto_tick(later, null, env), "Stop left a bonus timer running.")
		var manual := slots.surface_action_command("slot_bonus_launch", 0, false, later, null, env)
		_require(manual.get("action_id") == "slot_bonus_launch", "Stopping Auto blocked a manual bonus step.")
		slots.surface_action_command("slot_auto_toggle", 0, false, now, null, env)
		_require(slots.surface_auto_action_command(later, null, env).get("action_id") == "slot_bonus_launch", "Buffalo Auto could not resume.")
		slots.resolve_with_context("slot_bonus_launch", 0, null, env, rng, now)
		var running := slots._read_machine(env)
		var spin := {"active_id": running.slot_animation_id, "elapsed": 0.0}
		now["surface_runtime_status"] = {"surface_animations": {"slot_spin": spin}}
		var finish := slots.surface_action_command("slot_bonus_launch", 0, false, now, null, env)
		_require(finish.has("surface_state_patch") and not finish.direct_resolve and not finish.resolve,
			"Pressing Spin during a Buffalo bonus should finish the displayed step without spending another spin.")


func _check_feature_limit(machine: Dictionary) -> void:
	var bucket: Dictionary = machine.bonus_state.per_bet.bet_2
	bucket["paid_since_feature"] = SlotFamilyBuffalo.FEATURE_LIMIT - 1
	var other := SlotMachineState.set_selected_bet(machine.duplicate(true), "bet_5")
	_require(SlotFamilyBuffalo.spins_left(other) == SlotFamilyBuffalo.FEATURE_LIMIT, "Feature guarantee leaked between bets.")
	var next := _spin(SlotMachineState.normalize(machine))
	_require(next.result.slot_feature_triggered, "A paid spin exceeded the Buffalo dry streak limit.")
	_require(SlotFamilyBuffalo.spins_left(next.machine) == SlotFamilyBuffalo.FEATURE_LIMIT, "Bonus failed to reset its streak.")


func _check_pinball_coin_out() -> void:
	var stream := RngStream.new()
	stream.configure(40197)
	var machine := SlotMachineGenerator.new().build_machine_from_ids(game, {"type_id":"pinball", "format_id":"line_5x3"}, stream)
	machine.active_bonus = resolver.pinball.open_feature(machine, 2, stream, game)
	machine.active_bonus.headless = true
	var paid := 0
	var early := false
	for ball in 12:
		var step := resolver.resolve_bonus_action_owned(machine, "slot_bonus_launch", stream, game)
		machine = step.machine
		paid += int(step.result.deltas.bankroll_delta)
		_require(machine.coin_out == paid, "Pinball coin out must include each cash award once.")
		if step.result.slot_bonus_complete:
			break
		early = early or paid > 0
	_require(early and not SlotMachineState.active_bonus_incomplete(machine), "Expected momentum before the last ball.")


func _check_pinball_stake() -> void:
	var stream := RngStream.new()
	stream.configure(40197)
	var machine := SlotMachineGenerator.new().build_machine_from_ids(game, {"type_id":"pinball", "format_id":"line_5x3"}, stream)
	machine = SlotMachineState.set_selected_bet(machine, "bet_5")
	machine.active_bonus = resolver.pinball.open_feature(machine, 5, stream, game)
	var presentation := SlotPresentation.new()
	var board := presentation.surface_state(machine, null, game)
	var reveal := presentation.realtime_state_patch(machine, null, {}, {}, game)
	_require(board.slot_selected_bet == 5 and reveal.selected_bet_total_credits == 5,
		"Entering Pinball must keep the selected wager on the board.")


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
