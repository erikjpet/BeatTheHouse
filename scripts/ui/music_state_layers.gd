class_name MusicStateLayers
extends RefCounted

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const CONFIG_PATH := "res://data/audio/music_state_layers.json"
# The game renders c06's voices at this scale before packing them to PCM.
const VOICE_SCALE := 0.26

static var _config: Dictionary = {}


static func load_config() -> Dictionary:
	if _config.is_empty():
		_config = JsonCoerceScript._copy_dict(JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH)))
	return _config


# The prototype normalizes the song before adding voices, then trims each state.
# Do the inverse for live playback. Leave calm alone and fit the new parts to
# the room's original dynamics. Never boost the room to reach a louder target.
static func room_balance(power: Dictionary) -> Dictionary:
	var targets: Dictionary = load_config().reference_rms
	var reference := float(targets.calm) * VOICE_SCALE
	var room := sqrt(maxf(0.0, float(power.get("calm", 0.0))))
	var scale := minf(1.0, room / reference)
	var trims := {}
	for state in targets:
		if state == "calm":
			continue
		var role := "state_" + str(state)
		var added := float(power.get(role, 0.0))
		if state == "heatmax":
			added += float(power.get("state_siren", 0.0))
		var combined := sqrt(reference * reference + added)
		trims[role] = minf(1.0, float(targets[state]) * VOICE_SCALE / combined)
	return {"voice_scale": scale, "trims": trims}


static func select_state(input: Dictionary) -> String:
	if input.get("showdown", false):
		return "showdown"
	if input.get("watched", false):
		return "watched"
	if input.get("big_win", false) or float(input.get("big_win_bars_remaining", 0)) > 0:
		return "win"
	if input.get("overdue_debt", false) or float(input.get("bankroll_pressure", 0)) >= 0.6:
		return "broke"
	if int(input.get("alcohol_tier", 0)) >= 2:
		return "drunk"
	var heat := float(input.get("heat", 0))
	if heat >= 80:
		return "heatmax"
	return "heat" if heat >= 45 else "calm"


static func state_config(state: String) -> Dictionary:
	return load_config().get("states", {}).get(state, {})


static func pull_back(state: String) -> Dictionary:
	return state_config(state).get("pull_back", {})


static func fx(state: String) -> Dictionary:
	return state_config(state).get("fx", {})


static func _note(t: float, d: float, midi: int, voice: String, vel: float) -> Dictionary:
	return {"t": t, "d": d, "midi": midi, "voice": voice, "vel": vel}


static func _hit(t: float, voice: String, vel: float = 1.0) -> Dictionary:
	return _note(t, 0.1, 0, voice, vel)


static func fill_events() -> Array:
	var events := []
	for i in range(4):
		events.append(_hit(3.0 + i * 0.25, "snare", 0.45 + i * 0.15))
	return events


static func layer_events(state: String, context: Dictionary, song_bar: int, next_state: String) -> Array:
	var root := int(context.root_midi)
	var chord: Array[int] = []
	for offset in context.chord_voicings[song_bar % context.chord_voicings.size()]:
		chord.append(root + int(offset))
	chord.sort()
	var start := song_bar * 8
	var bass: Array = context.bass.slice(start, start + 8)
	var lead: Array = context.lead.slice(start, start + 8)
	var pedal := root
	for midi in chord:
		if posmod(midi - root, 12) in [1, 11]:
			pedal += posmod(int(bass[0]) - root, 12)
			break
	var events := []
	match state:
		"heat", "heatmax":
			_heat_events(events, state == "heatmax", root, chord, bass, lead, song_bar)
		"watched":
			events.append(_note(0, 4, pedal + 12, "drone", 0.8))
			events.append(_note(0, 4, pedal + 24, "drone", 0.45))
			for i in range(8):
				events.append(_note(i * 0.5, 0.08, root + 43, "tick", 0.8))
			for beat in range(4):
				events.append(_hit(beat, "heart"))
		"drunk":
			for k in range(chord.size()):
				events.append(_note(0.2 + k * 0.14, 3.6 - k * 0.14, chord[k] + 12, "detuned_chord", 0.5))
			var lag := float(fx(state).lead_late_beats) + 0.35
			for i in range(8):
				if lead[i] != null and (i + song_bar) % 3 == 0:
					events.append(_note(i * 0.5 + lag, 0.7, int(lead[i]) - 1, "slide", 0.45))
		"showdown":
			if pedal - root >= 6:
				pedal -= 12
			events.append(_note(0, 4, pedal - 12, "drone", 1.0))
			events.append(_note(0, 4, pedal, "drone", 0.6))
			# On the harmonic-minor dominant, the raised leading tone makes this a major third.
			var third := 3 if context.scale.has(posmod(pedal + 3 - root, 12)) else 4
			var riff := [0, 0, 1, 0, 0, 0, 1, third]
			for i in range(8):
				events.append(_note(i * 0.5, 0.42, pedal - 12 + int(riff[i]), "dark_bass", 0.8))
			for beat in [0, 1.5, 3]:
				events.append(_hit(beat, "tom"))
			events.append(_hit(0, "kick"))
			for beat in range(4):
				events.append(_hit(beat, "heart", 1.3))
				events.append(_hit(beat + 0.25, "heart", 0.7))
		"win":
			for beat in [0, 2]:
				for midi in chord:
					events.append(_note(beat, 1.8, midi + 12, "bell", 0.85))
			for i in range(8):
				if bass[i] != null:
					events.append(_note(minf(3.75, i * 0.5 + 0.5), 0.3, int(bass[i]) + 12, "bass", 0.55))
				events.append(_hit(i * 0.5, "hat", 0.6))
			for k in range(4):
				events.append(_note(3.0 + k * 0.25, 0.24, chord[k] + 24, "lead", 0.75))
			events.append(_hit(1, "clap"))
			events.append(_hit(3, "clap"))
		"broke":
			events.append(_note(0, 4, int(bass[0]) - 12, "held_bass", 0.9))
			events.append(_hit(0, "heart", 0.7))
			events.append(_hit(2, "heart", 0.7))
	if next_state != state and state_config(next_state).get("fill_into", false):
		events.append_array(fill_events())
	return events


static func _heat_events(events: Array, maximum: bool, root: int, chord: Array[int], bass: Array, lead: Array, song_bar: int) -> void:
	var current := int(bass[0])
	for i in range(8):
		if bass[i] != null:
			current = int(bass[i])
		if i % 2 == 1:
			events.append(_note(i * 0.5, 0.4, current + 12, "bass", 0.8 if maximum else 0.45))
		if maximum and lead[i] == null:
			for k in range(2):
				var midi := chord[(i + song_bar + k) % 4] + 24
				events.append(_note(i * 0.5 + k * 0.25, 0.22, midi, "lead", 0.6))
	for beat in range(4):
		for midi in chord:
			if maximum:
				events.append(_note(beat + 0.5, 0.26, midi + 12, "chord", 0.85))
			elif beat > 0:
				events.append(_note(beat, 0.8, midi, "chord", 0.55))
		if maximum:
			events.append(_note(beat, 0.95, root + 36 + 5 * (beat % 2), "siren", 0.9))
		events.append(_hit(beat, "kick", 1.0 if maximum else 0.7))
		events.append(_hit(beat, "heart", 1.0 if maximum else 0.5))
	if maximum:
		for i in range(16):
			events.append(_hit(i * 0.25, "hat", 0.9 if i % 2 else 0.5))
	else:
		events.append(_hit(3, "snare", 0.5))
		for i in range(8):
			events.append(_hit(i * 0.5, "hat", 0.45))
