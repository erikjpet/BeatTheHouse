extends SceneTree

const Game := preload("res://scripts/games/roulette.gd")
const Audio := preload("res://scripts/games/roulette/table_audio.gd")
var heard: Array[String] = []


func _initialize() -> void:
	var rng := RngStream.new()
	rng.configure(3719)
	var game := Game.new()
	var table := game.generate_environment_state(null, {}, rng)
	var spin := game._simulate_spin(table, table.physics_profile, rng)
	var next_spin := game._simulate_spin(table, table.physics_profile, rng)
	var before := rng.snapshot()
	var errors: Array[String] = []

	# A close-up can show tells and wagers, but cannot show a reaction to
	# the outcome that the sealed transaction has already calculated.
	var result := {"spin_id": spin.spin_id, "resolved_at_msec": 100, "winning_number": spin.winning_number,
		"presentation_patrons": table.patrons.duplicate(true)}
	table.patrons[0].bet_style = "favorite_17"
	var first: Array = game._patrons_for_surface(table, result, 100)
	result.winning_number = "17"
	var other: Array = game._patrons_for_surface(table, result, 100)
	if first != other or first.is_empty() or first[0].get("visible_bet", {}).is_empty():
		errors.append("Spin must show the pre-settlement guests and their wagers")

	_check_relaunch(game, spin, next_spin, errors)
	_check_pending_delivery(table, errors)

	var sounds := Audio.new()
	var contacts := game._contact_times(spin)
	sounds.spin(spin.spin_id, {"spin_trajectory": spin.trajectory, "spin_contacts": contacts,
		"physics_profile": table.physics_profile})
	for cue in sounds.cues:
		sounds.advance(cue.at, _listen)
		sounds.advance(cue.at, _listen)
	if heard.count("roulette_ball_scatter") + heard.count("roulette_ball_bounce") != contacts.size() \
			or heard.count("roulette_ball_pocket") != 1 or heard.count("roulette_rotor_launch") != 1 \
			or not heard.has("roulette_ball_rim_tick") or heard.has("roulette_payout"):
		errors.append("A spin must sound its passes, contacts and pocket once before the payout")
	heard.clear()
	sounds.payout("sit_out", {"bet_results": []})
	for cue in sounds.cues:
		sounds.advance(cue.at, _listen)
	if heard != ["roulette_dolly_tap"]:
		errors.append("Sitting out must not move the player's chips")
	heard.clear()
	sounds.payout("mixed", {"bet_results": [{"won": true}, {"won": false}]})
	for cue in sounds.cues:
		sounds.advance(cue.at, _listen)
	if not heard.has("roulette_felt_sweep") or not heard.has("roulette_payout"):
		errors.append("A mixed settlement must both collect and pay")
	if rng.snapshot() != before:
		errors.append("Table presentation consumed a gameplay draw")

	var player := SfxPlayer.new()
	for event in SfxPlayer.ROULETTE_PREWARM_EVENTS:
		var native := player._native_delivery_event_stream(event)
		var web := player._web_delivery_event_stream(event)
		if native == null or web == null or native.data.is_empty() or web.data.is_empty() or native.loop_mode != web.loop_mode:
			errors.append("Missing or incompatible roulette audio for " + event)
	player.free()
	for error in errors:
		push_error(error)
	quit(0 if errors.is_empty() else 1)


func _check_pending_delivery(table: Dictionary, errors: Array[String]) -> void:
	var game := Game.new()
	game.setup({"id": "roulette"})
	var pending := table.duplicate(true)
	pending["_blackjack_action_authority"] = {"pending_delivery": {"request_key": "retry-spin"}}
	var room := {"game_states": {"roulette": pending}}
	var initial := game.surface_state(null, room)
	var refreshed := initial.merged(game.surface_realtime_state_patch(null, room, {}, initial), true)
	if not initial.get("table_game_host_retry_available", false) or refreshed.surface_action_bindings != initial.surface_action_bindings:
		errors.append("A pending spin lost its recovery controls during refresh")
	for key in ["can_spin", "can_clear", "can_undo", "can_rebet", "can_remove"]:
		if initial.get(key, true) or refreshed.get(key, true):
			errors.append("A pending spin enabled a betting action during recovery")
	pending.erase("_blackjack_action_authority")
	if not game.surface_state(null, room).get("can_spin", false):
		errors.append("The table stayed locked after cancelling a pending spin")


func _check_relaunch(game: RouletteGame, paid: Dictionary, spin: Dictionary, errors: Array[String]) -> void:
	var rest: Dictionary = paid.trajectory.back()
	game.playback.previous_pose = {"wheel_angle": rest.wheel_angle, "ball_angle": rest.ball_angle,
		"wheel_speed": -0.18, "ball_speed": -0.18, "ball_radius": rest.radius_m, "height_m": rest.height_m}
	var original: Array = spin.trajectory.duplicate(true)
	var state := {"phase": "spinning", "last_result": {"spin_id": spin.spin_id}, "spin_trajectory": spin.trajectory}
	game.prepare_surface_render_state(state)
	var path: Array = state.spin_trajectory
	for field in ["wheel_angle", "ball_angle", "radius_m", "height_m"]:
		if not is_equal_approx(float(path[0][field]), float(rest[field])):
			errors.append("Relaunch lost the previous ball or wheel pose")
	for i in range(1, path.size()):
		if float(path[i].t) >= Game.Dynamics.DROP_FRACTION:
			if path[i] != original[i]:
				errors.append("Relaunch changed a contact or the captured pocket")
				break
		elif angle_difference(float(path[i - 1].wheel_angle), float(path[i].wheel_angle)) > 0.0:
			errors.append("The wheel reversed during the launch")
			break
	state.spin_trajectory = spin.trajectory
	game.prepare_surface_render_state(state)
	if state.spin_trajectory != path or original != spin.trajectory:
		errors.append("Refreshing a spin changed playback or the sealed physics")


func _listen(event: String, _volume: float, _pitch: float) -> void:
	heard.append(event)
