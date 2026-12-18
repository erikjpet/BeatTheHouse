extends SceneTree

const Game := preload("res://scripts/games/roulette.gd")
const Dynamics := preload("res://scripts/games/roulette/wheel_dynamics.gd")


func _initialize() -> void:
	var game := Game.new()
	var rng := RngStream.new()
	rng.configure(412721)
	var deflections := 0
	var fret_hits := 0
	var trials := 0
	var redirects := 0
	var skips := 0
	for sequence in [Game.AMERICAN_SEQUENCE, Game.EUROPEAN_SEQUENCE]:
		var table := {"wheel_sequence": sequence, "rules": {"zero_count": sequence.size() - 36}}
		var first := {}
		var second := {}
		for number in sequence:
			first[number] = 0.0 if number not in ["0", "17"] else 1.0
			second[number] = 0.0 if number == "0" else 1.0
		var effects := [{"pocket_multipliers": first}, {"pocket_multipliers": second}]
		if game._sample_biased_winning_number(table, Game.WHEEL_BIAS_PAIRS[0], rng, effects) != "17":
			push_error("Stacked pocket multipliers failed to combine")
			quit(1)
			return
		for i in range(120):
			var profile := game._standard_physics_profile(rng)
			if i % 3 == 0:
				profile = game._apply_physics_modifier(profile, {"tilt_degrees_delta": 2.5, "ball_angular_decel_delta": 0.3})
			table.wheel_bias = {"type": "green_magnet"} if i % 7 == 0 else Game.WHEEL_BIAS_PAIRS[i % 6]
			var before := rng.snapshot()
			var raw := game._simulate_spin(table, profile, rng)
			var spin := game._apply_table_wheel_bias(raw.duplicate(true), table, rng)
			# The six launch, scatter and roughness draws precede the authored bias.
			var expected_rng := RngStream.new()
			expected_rng.restore(before)
			for draw in range(8):
				expected_rng.randi_range(0, 1)
			var expected := game._sample_biased_winning_number(table, table.wheel_bias, expected_rng)
			if rng.snapshot() != expected_rng.snapshot() or expected != spin.winning_number:
				push_error("Weighted wheel changed the seeded result or consumed extra RNG")
				quit(1)
				return
			if not _check_landing(spin, raw, sequence, expected):
				push_error("Invalid landing for %s at %s" % [before, spin.physics.capture])
				quit(1)
				return
			skips += int(spin.physics.pocket_skips)
			if i % 4 == 0:
				var age := Dynamics.DROP_MSEC + floori(minf(1.1, float(spin.physics.settle_time) * 0.75) * 1000.0)
				var tapped := game._apply_nudged_spin(spin, table, age)
				var impulse: Dictionary = tapped.physics.nudge
				if tapped.spin_id != spin.spin_id or tapped.physics.launch != spin.physics.launch or rng.snapshot() != expected_rng.snapshot() \
						or impulse.is_empty() or impulse.after_speed <= impulse.before_speed \
						or not _check_landing(tapped, tapped, sequence, tapped.winning_number):
					push_error("Nudge must carry the same ball forward to a valid pocket")
					quit(1)
					return
				for j in range(spin.trajectory.size()):
					var frame: Dictionary = spin.trajectory[j]
					if frame.t * spin.physics.duration_msec >= age:
						break
					var replay: Dictionary = tapped.trajectory[j]
					if frame.ball_angle != replay.ball_angle or frame.wheel_angle != replay.wheel_angle or frame.radius_m != replay.radius_m or frame.height_m != replay.height_m:
						push_error("Nudge rewrote a prior contact")
						quit(1)
						return
				redirects += int(tapped.winning_number != spin.winning_number)
			deflections += int(int(spin.physics.deflector_index) >= 0)
			fret_hits += int(spin.physics.rail_hits)
			trials += 1
	if deflections <= 0 or fret_hits <= 0 or skips <= 0 or redirects <= 0:
		push_error("Missing physical contacts")
		quit(1)
		return
	print("Roulette dynamics PASS   launches=%d   deflections=%d   divider hits=%d   skips=%d   redirects=%d" % [trials, deflections, fret_hits, skips, redirects])
	quit(0)


func _check_landing(spin: Dictionary, raw: Dictionary, sequence: Array, expected: String) -> bool:
	var physics: Dictionary = spin.physics
	var dims := Dynamics.geometry(physics.profile)
	if not physics.capture.seated or spin.winning_number != expected:
		return false
	if not is_equal_approx(float(physics.drop.roll_rad_sec) * dims.z, float(physics.drop.ball_omega) * dims.y):
		return false
	var last_hit := float(Dynamics.DROP_MSEC) / int(physics.duration_msec) - 0.000001
	for moment in physics.impacts:
		if moment < last_hit or moment > physics.lock_fraction:
			return false
		last_hit = moment
	var pitch := TAU / sequence.size()
	var shift := float(physics.launch.rotor_angle0) - float(raw.physics.launch.rotor_angle0)
	if absf(shift / pitch - roundf(shift / pitch)) > 0.00001:
		return false
	var previous := -1.0
	for i in range(spin.trajectory.size()):
		var frame: Dictionary = spin.trajectory[i]
		var free: Dictionary = raw.trajectory[i]
		if frame.t <= previous or not is_finite(frame.height_m) or not is_finite(frame.radius_m):
			return false
		previous = frame.t
		if not is_equal_approx(frame.wheel_angle - free.wheel_angle, shift):
			return false
		if frame.ball_angle != free.ball_angle or frame.radius_m != free.radius_m or frame.height_m != free.height_m:
			return false
		if frame.phase != "capture":
			continue
		var relative := fposmod(frame.ball_angle - frame.wheel_angle, TAU)
		var index := floori(relative / pitch)
		if index != spin.winning_index or str(sequence[index]) != expected:
			return false
		var edge := minf(relative - index * pitch, (index + 1) * pitch - relative)
		if frame.radius_m * sin(edge) + 0.00001 < dims.z + dims.x * Dynamics.FRET_HALF_WIDTH:
			return false
		if frame.radius_m < dims.x * Dynamics.INNER + dims.z - 0.0001 or frame.radius_m > dims.x * Dynamics.LIP - dims.z + 0.0001 or frame.height_m >= 0:
			return false
	return previous == 1.0
