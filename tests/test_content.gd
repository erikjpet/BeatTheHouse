extends SceneTree

const ItemIconArt := preload("res://scripts/ui/collection/item_icon_art.gd")
const Prizes := preload("res://scripts/games/claw_prizes.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var count := _check_directory("res://data", failures)
	var library := ContentLibrary.new()
	library.load()
	for failure in library.validation_errors:
		failures.append(str(failure))
	_check_item_abilities(library, failures)
	_check_item_cards(library, failures)
	_check_alternate_item_icons(library, failures)
	_check_crew_escort(library, failures)
	await _check_practice_back_room(library, failures)
	_check_practice_wheel_limits(library, failures)
	_check_rourke_call_follows_rooms(library, failures)
	_check_rourke_stakes(library, failures)
	_check_cashless_cage_redemption(library, failures)
	_check_count_keeps_its_live_table(library, failures)
	_check_peek_lesson(library, failures)
	_check_split_route_recovery(library, failures)
	_check_scene_souvenir_luck(library, failures)
	_check_scenario_dispatch(failures)
	_check_shelter_signage(library, failures)
	await _check_shelter_window(library, failures)
	_check_reward_packs_stay_out_of_ordinary_shops(library, failures)
	_check_staged_runtime_catalog(failures)
	_check_outcome_stinger_cache(failures)
	_check_music_state_priority(failures)
	_check_music_state_notes(failures)
	_check_calm_music_mix(failures)
	_check_practice_console_music(failures)
	_check_music_arrangement_handoff(failures)
	_check_music_send_routing(failures)
	_check_music_mix_loop_return(failures)
	_check_web_music_arrangement(library, failures)
	_check_spent_music_win(failures)
	_check_talk_countdown_snapshot(failures)
	_check_talk_dock_refresh_preserves_owned_content(failures)
	_check_talk_dock_scenario_clearance(failures)
	if count == 0 or library.games.is_empty() or not library.validation_complete:
		failures.append("The authored data catalog did not load.")
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _check_split_route_recovery(library: ContentLibrary, failures: Array[String]) -> void:
	# Continue during the first Underground hand leaves the untaken Gas Station branch open.
	var coach := CoachOverlay.new()
	coach.set_lessons(library.tutorial_lessons)
	for lesson: Dictionary in library.tutorial_lessons:
		coach.seen[str(lesson.get("id", ""))] = true
		if lesson.get("id") == "tutorial_route_choice":
			break
	coach.seen["tutorial_underground_table"] = true
	coach.seen["tutorial_blackjack_clean_deal"] = true
	coach._queue_frontier_guardrail({"screen": "ENVIRONMENT", "environment_archetype": "small_underground_casino", "run": {"tutorial": true}})
	var queued: Dictionary = coach.queued_lessons[0].get("lesson", {}) if not coach.queued_lessons.is_empty() else {}
	if queued.get("recovery_target_lesson_id") != "tutorial_blackjack_clean_finish" \
			or queued.get("anchor", {}).get("id") != "game:blackjack":
		failures.append("Continue in the Underground pointed the tutorial at %s instead of the Blackjack hand." % queued.get("id", "nothing"))
	coach.free()


func _check_peek_lesson(library: ContentLibrary, failures: Array[String]) -> void:
	var lesson := library.tutorial_lesson("tutorial_blackjack_peek")
	if CoachViewModel.completion_matches(lesson, "blackjack_peek") \
			or CoachViewModel.state_completion_matches(lesson, {"game": {"peek_used": false}}):
		failures.append("Starting or cancelling a lift dismissed the Peek lesson.")
	if not CoachViewModel.state_completion_matches(lesson, {"game": {"peek_used": true}}):
		failures.append("Using Peek left the player waiting for another lift.")


func _check_talk_countdown_snapshot(failures: Array[String]) -> void:
	var run := RunState.new()
	run.pending_triggered_events = [
		null,
		{"event_id": " ", "id": "invalid", "presentation": "talk"},
		{"id": "modal", "presentation": "custom"},
		{
			"id": " timed ",
			"presentation": " TALK ",
			"context": {"room": {"cash": 50}},
			"speaker": {"role": "patron", "face_layers": [{"id": "hat"}]},
			"timing": {"expires": true, "duration_actions": 2, "timeout_choice_id": "leave"},
		},
		{"id": "timed", "presentation": "talk"},
	]
	if run.pending_talk_event_count() != 2 or not run.focused_talk_event_expires() or not run.advance_focused_talk_event_actions().is_empty():
		failures.append("Talk countdown should count both valid entries and advance the first one without expiring it.")
	var speaker := run.focused_talk_speaker()
	if speaker.get("role") != "patron" or speaker.get("face_layers") != [{"id": "hat"}]:
		failures.append("The active table patron lost their portrait.")
		return
	speaker.face_layers[0].id = "changed"
	var snapshot := run.next_pending_talk_event()
	if snapshot.speaker.face_layers[0].id != "hat":
		failures.append("Changing the displayed speaker changed the queued patron.")
	if snapshot.get("context", {}).get("room", {}).get("cash") != 50 or snapshot.get("timing", {}).get("remaining_actions") != 1:
		failures.append("Talk countdown lost the first event's context or remaining action.")
		return
	snapshot["context"]["room"]["cash"] = 0
	var expired := run.advance_focused_talk_event_actions()
	if expired.get("context", {}).get("room", {}).get("cash") != 50 or expired.get("timing", {}).get("remaining_actions") != 0:
		failures.append("Talk expiry should return the original context and the elapsed countdown.")
		return
	expired["context"]["room"]["cash"] = 0
	if run.pending_talk_event("timed").get("context", {}).get("room", {}).get("cash") != 50:
		failures.append("Mutating the expired talk snapshot changed the queued event.")
	var context := {"environment_snapshot": {"id": "underground"}}
	if not run.enqueue_triggered_event("snapshot_owner", "game_action", context, {"presentation": "talk"}):
		failures.append("Could not enqueue the talk context ownership test.")
		return
	context["environment_snapshot"]["id"] = "changed"
	if run.pending_talk_event("snapshot_owner").get("context", {}).get("environment_snapshot", {}).get("id") != "underground":
		failures.append("Mutating the enqueue input changed the saved talk environment snapshot.")
	var room := {"id": "underground", "actor": {"seat": 4}, "game_states": {"blackjack": {}}}
	var source := {"roll": 10}
	if not run.enqueue_triggered_event("patron", "table_approach", source, {"presentation": "talk"}, room):
		failures.append("Could not enqueue a table approach.")
		return
	room.actor.seat = 2
	var saved: Dictionary = run.pending_talk_event("patron").get("context", {}).get("environment_snapshot", {})
	if source.has("environment_snapshot") or saved.has("game_states") or saved.get("actor", {}).get("seat") != 4:
		failures.append("The table approach must own a filtered copy of the original room.")


func _check_talk_dock_refresh_preserves_owned_content(failures: Array[String]) -> void:
	var dock := TalkDock.new()
	root.add_child(dock)
	var entry := {"event_id": "timed", "context": {"environment_snapshot": {"id": "underground"}}}
	var option := {"id": "timed", "summary": "A patron approaches.", "choices": [{"id": "leave", "label": "Leave"}]}
	dock.set_entry(entry, option, 1)
	dock.expanded = false
	dock.set_entry(entry.duplicate(true), option.duplicate(true), 1)
	if dock.expanded:
		failures.append("An equal talk refresh reopened the collapsed dock.")
	option["choices"][0]["label"] = "Stay"
	entry["context"]["environment_snapshot"]["id"] = "another_room"
	if dock.option["choices"][0]["label"] != "Leave" or dock.entry["context"]["environment_snapshot"]["id"] != "underground":
		failures.append("Mutating talk input changed the dock's existing snapshots.")
	dock.set_entry(entry, option, 1)
	if not dock.expanded or dock.option["choices"][0]["label"] != "Stay" or dock.entry["context"]["environment_snapshot"]["id"] != "another_room":
		failures.append("A nested option and room change did not refresh the talk dock.")
	dock.free()


func _check_talk_dock_scenario_clearance(failures: Array[String]) -> void:
	var canvas := PixelSceneCanvas.new()
	canvas.size = Vector2(1280, 720)
	root.add_child(canvas)
	canvas.scene_objects = [
		{"id": "scenario::choice", "type": "event", "position": Vector2(0.2, 0.4), "size": Vector2(100, 80), "interactive": true},
		{"id": "actor", "type": "event", "position": Vector2(0.4, 0.4), "size": Vector2(100, 80), "actor_id": "contact", "scenario_owner_namespace": "scenario"},
		{"id": "scenario::hidden", "type": "event", "position": Vector2(0.6, 0.4), "size": Vector2(100, 80), "interactive": true, "visible": false},
		{"id": "scenario::scenery", "type": "event", "position": Vector2(0.8, 0.4), "size": Vector2(100, 80)},
		{"id": "room::choice", "type": "event", "position": Vector2(0.2, 0.7), "size": Vector2(100, 80), "interactive": true},
	]
	canvas._rebuild_scene_object_cache()
	var choice_rect := canvas.global_rect_for_object("scenario::choice")
	var actor_rect := canvas.global_rect_for_object("actor")
	var protected: Array = [choice_rect]
	canvas.append_scenario_talk_protected_rects(protected)
	if not choice_rect.has_area() or not actor_rect.has_area() or protected != [choice_rect, actor_rect]:
		failures.append("Talk clearance changed the visible scenario choice and actor geometry.")
	canvas.free()


func _check_item_abilities(library: ContentLibrary, failures: Array[String]) -> void:
	const Abilities := preload("res://scripts/core/items/item_abilities.gd")
	var resolver := CollectionItemResolver.new()
	var rolled := resolver.item_definitions().filter(func(item): return item.get("item_class", "collection") == "collection")
	if library.items.size() != 96 or rolled.size() != 28 or not Abilities.catalog_errors().is_empty():
		failures.append("The item catalog dropped a run or Home definition.")
	for invalid in [
		{"effect": {"unknown_bonus": 1}},
		{"effect": {"families": {"wheel": {"win_bonus": 1}}}},
		{"effect": {"synergies": [{"families": {"cards": {"unknown_bonus": 1}}}]}},
		{"effect": {"slot_first_bonus_bonus_percent": 10}},
		{"float_bindings": {"resonance": {"effect_key": "unknown_bonus"}}},
		{"abilities": ["trip_plug"]},
	]:
		if Abilities.errors_for(invalid).is_empty():
			failures.append("An unused item ability passed validation: %s" % [invalid])


func _check_item_cards(library: ContentLibrary, failures: Array[String]) -> void:
	const Text := preload("res://scripts/core/items/item_text.gd")
	for item: Dictionary in library.items:
		var words := Text.describe(item)
		if words.summary.is_empty() or words.lines.is_empty() or words.games.is_empty():
			failures.append("Missing ability details for %s." % item.id)
		if item.id == "sleeve_rig" and words.synergies.size() != 2:
			failures.append("Missing combinations for %s." % item.id)
	var resolver := CollectionItemResolver.new()
	for item: Dictionary in resolver.item_definitions():
		if not item.has("float_bindings"):
			continue
		var instance := resolver.roll_instance(item.itemdef_id, "ITEM-CARD")
		var home := Text.describe(item, {"effect": resolver.resolved_effect(item, instance), "home": true})
		var carried := Text.describe(resolver.resolve_run_item(instance))
		if home.lines.is_empty() or home.lines != carried.lines or home.games != carried.games:
			failures.append("The roll for %s changed between Home and the bag." % item.id)
	var run := RunState.new()
	run.start_new("ITEM-CARD")
	run.current_environment = {"item_offers": [{"id": "foil_sleeve", "price": 3}]}
	var actions := RunActionService.new()
	actions.setup(library, run)
	var offer := actions.item_offer("foil_sleeve")
	var detail := actions.inventory_item_detail("foil_sleeve")
	if offer.is_empty() or offer.get("effect_lines") != detail.get("effect_lines") or "roulette" not in detail.games:
		failures.append("The shop and bag disagree on Foil Sleeve coverage.")
	var sleeve := Text.describe(library.item("foil_sleeve"))
	if "slot" not in sleeve.games or "roulette" not in sleeve.games or "rourke" not in sleeve.games:
		failures.append("Foil Sleeve is missing a table or a showdown use.")


func _check_alternate_item_icons(library: ContentLibrary, failures: Array[String]) -> void:
	var settings := UserSettings.new()
	settings.from_dict({"resolution": {"width": 1280, "height": 720}})
	var jar := library.item("pickled_olive_jar")
	var flask_art := "res://assets/art/items/flask_of_courage.png"
	var slips := library.item("numbers_slips")
	var pile := library.item("pile_of_pull_tabs")
	var key: Variant = Prizes.key_for("pickled_olive_jar")
	var original_prize := Prizes.entry(key)
	var menu := SettingsMenu.new()
	root.add_child(menu)
	menu.setup(settings)
	menu.open()
	if menu.alternate_item_icons.button_pressed or ItemIconArt.path(jar.asset_path, jar.id) != flask_art:
		failures.append("Existing profiles must open with main's original icons.")
	menu.alternate_item_icons.button_pressed = true
	menu.discard_draft()
	if settings.alternate_item_icons or ItemIconArt.enabled:
		failures.append("Cancel applied a draft icon change.")
	menu.open()
	menu.alternate_item_icons.button_pressed = true
	menu.apply_draft()
	var restored := UserSettings.new()
	restored.load()
	var art := ItemIconArt.ALTERNATE_DIR
	if not restored.alternate_item_icons or ItemIconArt.path(jar.asset_path, jar.id) != art + "pickled_olive_jar.png" \
			or ItemIconArt.path(flask_art) != art + "flask_of_courage.png" \
			or ItemIconArt.path(slips.asset_path, slips.id) != art + "numbers_slips.png" \
			or ItemIconArt.path(pile.asset_path, pile.id) != art + "pile_of_pull_tabs.png" \
			or ItemIconArt.path(pile.asset_path) != pile.asset_path:
		failures.append("Alternate icons must persist and distinguish shared art, SVG items and cabinets.")
	var trophy := library.item("champ_trophy")
	if trophy.is_empty() or ItemIconArt.path(trophy.asset_path, trophy.id) != trophy.asset_path:
		failures.append("Items without alternate art must keep their original icon.")
	var alternative := Prizes.entry(key)
	if alternative.texture.resource_path != art + "pickled_olive_jar.png" or alternative.ink != original_prize.ink:
		failures.append("Switching the claw prize icon must preserve the grip target.")
	menu.alternate_item_icons.button_pressed = false
	menu.apply_draft()
	restored.load()
	if restored.alternate_item_icons or Prizes.entry(key).texture != original_prize.texture \
			or ItemIconArt.path(jar.asset_path, jar.id) != flask_art:
		failures.append("Switching icons off must immediately restore the original images.")
	menu.free()


func _check_music_state_priority(failures: Array[String]) -> void:
	var cases := [
		[{"showdown": true, "watched": true}, "showdown"],
		[{"watched": true, "big_win": true}, "watched"],
		[{"big_win": true, "overdue_debt": true}, "win"],
		[{"big_win_bars_remaining": 1}, "win"],
		[{"overdue_debt": true}, "broke"],
		[{"bankroll_pressure": 0.6, "alcohol_tier": 3}, "broke"],
		[{"alcohol_tier": 2, "heat": 90}, "drunk"],
		[{"heat": 50}, "heat"], [{"heat": 90}, "heatmax"],
		[{"heat": 45}, "heat"], [{"heat": 80}, "heatmax"], [{}, "calm"],
	]
	for item in cases:
		if MusicStateLayers.select_state(item[0]) != item[1]:
			failures.append("Unexpected music state for %s." % str(item[0]))


func _check_music_state_notes(failures: Array[String]) -> void:
	var player := ProceduralMusicPlayer.new()
	var rooms: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/environments/archetypes.json"))
	for room in rooms:
		room["archetype_id"] = room.id
		var profile := player._music_profile_from_environment(room, 0)
		if not str(profile.authored_track_id).is_empty():
			continue
		var song := player._state_layer_context(player._ambient_generation_context(profile))
		for bar in range(int(song.bars)):
			var problem := _check_layer_bar(song, bar)
			if not problem.is_empty():
				failures.append("%s bar %d — %s" % [room.id, bar + 1, problem])
				break
	player.free()


func _check_layer_bar(song: Dictionary, bar: int) -> String:
	var root := int(song.root_midi)
	var chord: Array = song.chord_voicings[bar % song.chord_voicings.size()]
	var harmony := []
	for offset in chord:
		harmony.append(posmod(int(offset), 12))
	for step in range(8):
		var bass: Variant = song.bass[bar * 8 + step]
		if bass != null:
			harmony.append(posmod(int(bass) - root, 12))
	for role in ProceduralMusicPlayer.MUSIC_STATE_LAYER_ROLES:
		var state := str(role).trim_prefix("state_")
		var events := MusicStateLayers.layer_events(state, song, bar, state)
		if events.is_empty():
			return "missing %s events" % state
		for event in events:
			if event.midi == 0 or event.voice == "tick":
				continue
			var pitch := posmod(int(event.midi) - root, 12)
			var step := int(float(event.t) * 2) % 8
			if event.voice == "slide":
				var source: Variant = song.lead[bar * 8 + posmod(step - 1, 8)]
				if source == null or int(event.midi) + 1 != int(source):
					return "slide misses its melody note"
				continue
			if state == "showdown" and event.voice == "dark_bass" and step in [2, 6]:
				if int(event.midi) != int(events[0].midi) + 1:
					return "showdown neighbour misses its pedal"
				continue
			if not song.scale.has(pitch):
				return "%s has an out-of-key note %s" % [state, event]
			# As in theory_check.py, chord and bass doublings already belong to the harmony.
			if event.d < 1.0 or harmony.has(pitch):
				continue
			var sounding := harmony.duplicate()
			var melody: Variant = song.lead[bar * 8 + step]
			if melody != null:
				sounding.append(posmod(int(melody) - root, 12))
			for note in sounding:
				if posmod(pitch - int(note), 12) in [1, 11]:
					return "%s holds a half-step clash %s" % [state, event]
	return ""


func _check_calm_music_mix(failures: Array[String]) -> void:
	var player := ProceduralMusicPlayer.new()
	var vector := ProceduralMusicPlayer._neutral_music_mix_vector()
	var original := player._music_role_volume_db_map(vector)
	for role in ProceduralMusicPlayer.MUSIC_STEM_PLAYBACK_ROLES:
		player._music_state_role_live[role] = 1.0
	if original != player._music_role_volume_db_map(vector) or not MusicStateLayers.pull_back("calm").is_empty():
		failures.append("Calm music changed the song's role map.")
	player.free()


func _check_practice_console_music(failures: Array[String]) -> void:
	var player := ProceduralMusicPlayer.new()
	var vector := player._neutral_music_mix_vector()
	var menu := player._music_profile_from_environment(player.main_menu_theme_environment(), 0)
	player._set_live_mix_profile(menu)
	var original := player._music_role_volume_db_map(vector)
	player._set_live_mix_profile(player._music_profile_from_environment(player.crt_practice_theme_environment(), 0))
	var console := player._music_role_volume_db_map(vector)
	if console.pad != -6.0:
		failures.append("The practice console title track should play at -6 dB.")
	player._set_live_mix_profile(menu)
	if player._music_role_volume_db_map(vector) != original:
		failures.append("Leaving the practice console changed the main menu mix.")
	player.free()


func _check_music_arrangement_handoff(failures: Array[String]) -> void:
	var player := ProceduralMusicPlayer.new()
	player._layer_state = "heatmax"
	player._requested_layer_state = "watched"
	player._blend_state_arrangement()
	player._state_layer_from = player._state_layer_live.duplicate()
	player._layer_state = player._next_layer_state()
	player._state_fade = 0.0
	player._blend_state_arrangement()
	if player._layer_state != "watched" or not player._state_layer_live.has("state_heatmax"):
		failures.append("Watched must take the next bar while the room finishes its heat mix.")
	if player._state_bar_roles(player._layer_state) != ["state_watched"] or not player._state_bar_roles("heatmax").has(player.STATE_SIREN):
		failures.append("Only the bar scored for maximum heat should trigger a new siren.")
	var clips: Array = player._state_bar_clips([PackedFloat32Array([0.0])], 22050, -1, false)
	if clips[0].loop_mode != AudioStreamWAV.LOOP_DISABLED:
		failures.append("A released bar can repeat its downbeat.")
	player._state_fade = 1.0
	player._blend_state_arrangement()
	if player._state_layer_live.keys() != ["state_watched"] or player._state_effects().has("drive"):
		failures.append("The previous rhythm section or its drive survived the handoff to watched.")
	player._state_layer_from = player._state_layer_live.duplicate()
	player._layer_state = "calm"
	player._blend_state_arrangement()
	if not player._state_layer_live.is_empty() or not player._music_state_role_live.is_empty() or not player._state_effects().is_empty():
		failures.append("Returning to calm must release every state layer, pull-back and effect.")
	player.free()


func _check_music_send_routing(failures: Array[String]) -> void:
	var player := ProceduralMusicPlayer.new()
	var order: Array = player.MUSIC_FX_EFFECT_ORDER
	if order.slice(-3) != ["chorus", "state_trim", "limiter"] or not player._new_music_fx_effect("state_trim") is AudioEffectAmplify:
		failures.append("The state trim must follow the music effects and feed the limiter.")
	player._layer_state = "heatmax"
	player._blend_state_arrangement()
	var matrix := player._music_send_matrix_from_vector({"heat": 100, "compressor_pump": 0.5})
	var volumes := player._music_role_volume_db_map(player._neutral_music_mix_vector())
	player.audio_calm = true
	player._balance_state_sends(matrix, player._state_effects(), volumes)
	for effect in matrix:
		for muted in ["bass_dark", "tension", "state_siren", "state_win"]:
			if matrix[effect].has(muted):
				failures.append("A silent part returned through the %s send." % effect)
	if not matrix.distortion.has("state_heatmax") or not matrix.distortion.has("pad"):
		failures.append("Active parts lost their state effect routing.")
	player._requested_layer_state = "showdown"
	player._layer_state = "calm"
	player._blend_state_arrangement()
	matrix = player._music_send_matrix_from_vector({"heat": 60, "compressor_pump": 0.82, "distortion_drive": 0.42})
	player._balance_state_sends(matrix, player._state_effects(), volumes)
	if not matrix.compressor.is_empty() or not matrix.distortion.is_empty() or not matrix.room_drive.is_empty():
		failures.append("Showdown sent the calm mix through its effects before the downbeat.")
	player._layer_state = "showdown"
	player._blend_state_arrangement()
	volumes = player._music_role_volume_db_map(player._music_mix_vector_from_input({"showdown": true}))
	matrix = player._music_send_matrix_from_vector({"heat": 60, "compressor_pump": 0.82, "distortion_drive": 0.42})
	player._balance_state_sends(matrix, player._state_effects(), volumes)
	var room: Dictionary = matrix.room_drive
	if not order.has("showdown_drive") or not matrix.compressor.is_empty() or not matrix.distortion.is_empty():
		failures.append("Showdown must drive the mix without parallel copies of its bass.")
	for sends in matrix.values():
		if sends.has("state_showdown"):
			failures.append("An extra player duplicated the showdown riff.")
	if not room.has_all(["pad", "lead", "drums_low"]) or room.has("drums_high") or room.has("state_showdown"):
		failures.append("Showdown must color the original band without doubling the riff or returning muted hats.")
	player.free()


func _check_web_music_arrangement(library: ContentLibrary, failures: Array[String]) -> void:
	var player := ProceduralMusicPlayer.new()
	var room: Dictionary = library.environment_archetype("gas_station_casino").duplicate(true)
	room.archetype_id = room.id
	var profile := player._music_profile_from_environment(room, 0)
	var context := player._ambient_generation_context(profile)
	var song := player._prebuilt_web_procedural_stem_set(profile)
	if song.is_empty() or song.bars != context.bars or not song.stems.has_all(player.MUSIC_STEM_PLAYBACK_ROLES):
		failures.append("Web music must contain the full arrangement and every instrument.")
	elif not song.playback_strides.has_all(["pad", "lead"]):
		failures.append("Web music lost the original sample holds on the pad and melody.")
	elif not song.state_layers.has_all(player.MUSIC_STATE_LAYER_ROLES + player.WEB_PERCUSSION + [player.STATE_SIREN, "fill"]):
		failures.append("Web music is missing a state or transition part.")
	if not player.needs_web_music_start():
		failures.append("A first gesture must be able to start a missing song.")
	player._pending_cache_key = "bar"
	if player.needs_web_music_start():
		failures.append("A delayed gesture must not start a second load during travel.")
	player._pending_cache_key = ""
	player._web_travel_prepared_key = "bar"
	if player.needs_web_music_start():
		failures.append("Only arrival may start the prepared destination.")
	player._web_travel_prepared_key = ""
	player._current_web_music_bed_cache_key = "bar"
	if player.needs_web_music_start():
		failures.append("A click with no selection must leave the playing arrangement alone.")
	if player._play_web_music_stems_if_needed("empty", {}, {}, 0.0) or player._current_web_music_bed_cache_key != "bar":
		failures.append("An unavailable destination must not replace the playing room.")
	# Street Craps overrides the Back Alley tempo. Generated Jazz Club
	# arrangements can also have a different number of phrases.
	for id in ["back_alley", "jazz_club"]:
		var venue := library.environment_archetype(id).duplicate(true)
		venue.archetype_id = id
		var score := player._ambient_generation_context(player._music_profile_from_environment(venue, 0))
		venue.music_profile.bpm = 82
		if id == "jazz_club":
			venue.music_profile.arrangement_phrases = 6
		var rolled := player._prebuilt_web_procedural_stem_set(player._music_profile_from_environment(venue, 0))
		if rolled.is_empty() or rolled.bars != score.bars or not rolled.stems.has_all(player.MUSIC_STEM_PLAYBACK_ROLES):
			failures.append("Generated %s lost the packaged song or its bar layout." % id)
	player.free()


func _check_music_mix_loop_return(failures: Array[String]) -> void:
	var player := ProceduralMusicPlayer.new()
	var song := player._ambient_generation_context({})
	var last_bar := int(song.bars) - 1
	player._current_music_context = song
	player._state_layer_streams = {"state_broke": null}
	player._layer_last_bar = last_bar
	player._layer_state = "broke"
	player._layer_held_bars = 2
	player._music_mix_target = player._music_mix_vector_from_input({"bankroll_pressure": 1.0})
	var calm := player._music_mix_vector_from_input({})
	player._schedule_or_apply_music_mix_target(calm, last_bar * player._music_director_bar_seconds())
	if player._music_mix_pending.is_empty():
		failures.append("The return to calm did not queue a song change.")
	player._advance_music_mix(0.0)
	if not player._music_mix_pending.is_empty() or player._layer_state != "calm":
		failures.append("The song and its state layers must both return to calm when the loop wraps.")
	player.free()


func _check_spent_music_win(failures: Array[String]) -> void:
	var player := ProceduralMusicPlayer.new()
	var result := {"big_win_event_token": "paid", "last_bankroll_delta": 100, "heat": 50}
	player.update_music_state(result)
	if player._requested_layer_state != "win":
		failures.append("A fresh paid win did not request the win arrangement.")
	var spent := player._music_state_with_event_envelope_at_beat(result, player._music_event_envelope.end_beat)
	player._update_music_mix_state(spent, true)
	if player._requested_layer_state != "heat" or not player._music_mix_pending.is_empty():
		failures.append("A spent win held the band back from the current room state.")
	player.free()


func _check_outcome_stinger_cache(failures: Array[String]) -> void:
	var player := ProceduralMusicPlayer.new()
	var loss := player._feature_stinger_stream_for_cue("loss") as AudioStreamWAV
	var small_win := player._feature_stinger_stream_for_cue("small_win") as AudioStreamWAV
	if loss == null or small_win == null or loss.data.is_empty() or small_win == loss \
			or player._feature_stinger_stream_for_cue("loss") != loss:
		failures.append("Repeated game outcomes did not reuse their own fallback audio.")
	var cache := player.pcm_cache_policy_snapshot()
	if int(cache.get("raw_bytes", 0)) <= 0:
		failures.append("Fallback audio was omitted from the music PCM budget.")
	player._state_layer_streams = {"state_win": small_win}
	player._requested_layer_state = "win"
	if player._feature_stinger_stream_for_cue("big_win") != null:
		failures.append("An arcade sweep doubled the room's win bells.")
	player._requested_layer_state = "watched"
	if player._feature_stinger_stream_for_cue("big_win") == null:
		failures.append("A higher priority state suppressed the only payout cue.")
	player._layer_state = "win"
	player._current_stem_set = {"stingers": {"loss": small_win, "big_win": loss}}
	if player._feature_stinger_stream_for_cue("big_win") != loss:
		failures.append("The win arrangement suppressed an authored cue.")
	if player._feature_stinger_stream_for_cue("loss") != small_win:
		failures.append("Fallback audio overrode an authored outcome cue.")
	player.clear_run_scoped_caches()
	if int(player.pcm_cache_policy_snapshot().get("raw_bytes", -1)) != 0:
		failures.append("Run-scoped fallback audio was retained on exit.")
	player.free()


func _check_staged_runtime_catalog(failures: Array[String]) -> void:
	var blocking := ContentLibrary.new()
	var expected := blocking.load(false)
	var staged := ContentLibrary.new()
	staged.begin_content_load()
	if staged.advance_content_load() or staged.is_fully_loaded():
		failures.append("The staged catalog was published after reading a single pack.")
		return
	while not staged.advance_content_load():
		pass
	if not staged.is_fully_loaded() or staged._content_packs() != expected \
			or staged.debug_soak_snapshot() != blocking.debug_soak_snapshot():
		failures.append("The staged runtime catalog differs from the blocking load.")
	for game: Dictionary in staged.games:
		var module_path := str(game.get("module_path", ""))
		var room_path := GameModuleRegistry.room_source_path(game)
		if not (ResourceLoader.load(module_path) is Script) or (room_path != module_path and not (ResourceLoader.load(room_path) is Script)):
			failures.append("A registered cabinet script could not be loaded: %s." % str(game.get("id", "")))


func _check_directory(path: String, failures: Array[String]) -> int:
	var dir := DirAccess.open(path)
	if dir == null:
		failures.append("Cannot read " + path)
		return 0
	var count := 0
	for child in dir.get_directories():
		count += _check_directory(path.path_join(child), failures)
	for filename in dir.get_files():
		var file := path.path_join(filename)
		if filename.get_extension() == "json":
			count += 1
			var source := FileAccess.open(file, FileAccess.READ)
			if source == null:
				failures.append("Cannot open " + file)
				continue
			var parser := JSON.new()
			if parser.parse(source.get_as_text()) != OK:
				failures.append("%s:%d: %s" % [file, parser.get_error_line(), parser.get_error_message()])
		elif filename.get_extension() in ["tres", "tscn"]:
			count += 1
			if ResourceLoader.load(file) == null:
				failures.append("Cannot load " + file)
	return count


func _check_crew_escort(library: ContentLibrary, failures: Array[String]) -> void:
	var run := RunState.new()
	run.start_new("CORE-ROOK-ESCORT")
	var archetype := library.environment_archetype("small_underground_casino")
	var casino := EnvironmentInstance.from_archetype_layer(archetype, "casino", 2, run.create_rng("casino"), library)
	run.set_environment(casino.to_dict())
	run.discover_environment_layer("back_room", "remembered")
	var generator := RunGenerator.new(library)
	if bool(generator.enter_environment_layer(run, "back_room", false).get("ok", false)):
		failures.append("Remembering the Crew door granted access without a credential.")
		return

	# Rook's explicit invitation is an independent credential for this door.
	run.story_flags["rook_escort_punchline_back_room"] = true
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var entered := generator.enter_environment_layer(restored, "back_room", false)
	if not bool(entered.get("ok", false)) or str(entered.get("access_method", "")) != "rook_escort":
		failures.append("The Crew door rejected a saved Rook escort: %s" % str(entered))
		return
	if restored.crew_reputation() != run.crew_reputation() \
			or bool(restored.crew_standing().get("heist_eligibility", {}).get("the_count", false)):
		failures.append("Entering with an escort granted rank or Count eligibility.")


func _check_practice_wheel_limits(library: ContentLibrary, failures: Array[String]) -> void:
	var run := RunState.new()
	run.start_new("PRACTICE-ROULETTE")
	run.current_environment = {
		"id": "practice_roulette", "archetype_id": "kitty_cat_lounge",
		"local_narrative_flags": {"practice_session": true},
		"economic_profile": {"stake_floor": 1, "stake_ceiling": 200},
		"game_ids": ["roulette"], "turns": 4,
	}
	var generator := RunGenerator.new(library)
	# Check both sides of the lounge's 1 pm opening.
	for minute in [779, 780]:
		run.game_clock_minutes = minute
		var refresh := generator.refresh_current_venue_scenario_cycle(run)
		if not refresh.get("ok", false) or refresh.get("changed", false) \
				or run.current_environment.economic_profile.stake_floor != 1:
			failures.append("Opening the Kitty Cat Lounge changed the $1 practice wheel before its fifth spin.")
			return


func _check_practice_back_room(library: ContentLibrary, failures: Array[String]) -> void:
	var player := RunState.new()
	player.start_new("PUNCHLINE-PRACTICE")
	var generator := RunGenerator.new(library)
	var request := {"archetype_id": "small_underground_casino", "layer_id": "club", "scenario_id": "__none"}
	var room := generator.environment_test_result(player, request)
	var threshold := CrewStateModel.rank_threshold(CrewStateModel.back_room_min_rank())
	if not room.get("ok", false) or player.crew_reputation() != threshold or player.crew_trust("crew_rook") != 0:
		failures.append("Environment practice did not give the player the Crew Back Room's shared reputation threshold.")
		return
	# The side door charges the turn before entry. Allowing frames during
	# room preparation must produce the same save as immediate entry.
	var staged := RunState.new()
	staged.from_dict(player.to_dict())
	var immediate := RunState.new()
	immediate.from_dict(player.to_dict())
	var entered := await generator.enter_layer_in_steps(staged, "casino", false, process_frame)
	var direct := generator.enter_environment_layer(immediate, "casino", false)
	if not entered.get("ok", false) or entered != direct or staged.to_dict() != immediate.to_dict():
		failures.append("Preparing the Punchline basement across frames changed the room or the saved run.")
	var casino := generator.enter_environment_layer(player, "casino")
	var back_room := generator.enter_environment_layer(player, "back_room")
	if not casino.get("ok", false) or not back_room.get("ok", false) or back_room.get("access_method") != "crew_rank":
		failures.append("The practice player could not enter the Crew Back Room from the comedy club using reputation.")
	player.crew_change_reputation(5)
	var replacement := RunState.new()
	replacement.start_new("PUNCHLINE-REROLL")
	replacement.restore_environment_test_player_state(player.environment_test_player_state())
	if not generator.environment_test_result(replacement, request).get("ok", false) or replacement.crew_reputation() != player.crew_reputation():
		failures.append("Changing practice rooms lost or increased the player's earned reputation.")


func _check_rourke_call_follows_rooms(library: ContentLibrary, failures: Array[String]) -> void:
	var run := RunState.new()
	run.start_new("ROURKE-CALL-REENTRY")
	run.bankroll = 25
	var generator := RunGenerator.new(library)
	var archetype := library.environment_archetype(RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID)
	var high_limit := EnvironmentInstance.from_archetype(archetype, 2, run.create_rng("room"), library)
	if not run.set_environment(high_limit.to_dict()).get("ok", false):
		failures.append("Could not establish the High-Limit visit.")
		return
	run.add_suspicion("rourke_reentry_fixture", 95)
	if not run.evaluate_environment_objective_state().get("showdown_pending", false):
		failures.append("The High-Limit visit did not produce a pending showdown.")
		return

	var call_id := RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
	var event := EventModule.new()
	event.setup(library.event(call_id), library)
	for room_id: String in [RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID, RunState.GRAND_CASINO_ARCHETYPE_ID]:
		var arrived := generator.enter_grand_casino_room_result(run, room_id)
		if not arrived.get("ok", false):
			failures.append("The Rourke call fixture could not enter %s: %s" % [room_id, arrived.get("errors", [])])
			return
		var bindings: Dictionary = run.current_environment.get("layout", {}).get("slot_bindings", {})
		if not event.can_trigger(run, run.current_environment) \
				or int(run.current_environment.get("event_ids", []).count(call_id)) != 1 \
				or bindings.get("event:" + call_id, {}).get("presentation_mode") != "room":
			failures.append("Rourke's pending call did not follow the player into %s." % room_id)
			return
	if run.grand_casino_room_access_status(RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID).get("available", false):
		failures.append("The pending call gave the player regular High-Limit access.")
		return

	# Restore an older save missing the pending call from the room.
	var saved := run.to_dict()
	saved["current_environment"]["event_ids"].erase(call_id)
	var restored := RunState.new()
	restored.from_dict(saved)
	restored.reconcile_current_environment_object_manifest()
	var response := event.resolve(restored, restored.current_environment, "enter_back_room")
	var showdown := restored.grand_casino_showdown_status()
	if not response.get("ok", false) or showdown.get("step") != RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK \
			or restored.bankroll != run.bankroll:
		failures.append("Continuing a stranded save did not restore Rourke's call: %s" % response.get("messages", []))
		return

	# The separate duel stack has yet to be dealt. Floor wagering is unaffordable.
	restored.bankroll = 18
	restored.grand_casino_chips = 4
	for choice in ["keep_everything", "face_rourke", "finish_escort"]:
		var action := event.resolve(restored, restored.current_environment, choice)
		if action.get("ok", false) and choice == "face_rourke":
			var room := generator.enter_grand_casino_room_result(restored, RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID)
			if not room.get("ok", false):
				failures.append("The low-funds Rourke fixture could not enter the Back Room.")
				return
			restored.bankroll = 0
			restored.grand_casino_chips = 0
		if not action.get("ok", false):
			failures.append("The low-funds Rourke fixture could not answer %s." % choice)
			return
		if choice == "keep_everything":
			continue
		var terminal := RunTerminalEvaluator.evaluate_terminal_and_apply(restored, library)
		if terminal.get("terminal", false):
			failures.append("A thin bankroll blocked Rourke's funded showdown on %s." % choice)
			return


func _check_rourke_stakes(library: ContentLibrary, failures: Array[String]) -> void:
	var old_flags := {GrandCasinoShowdownModel.TIMING_FLAG: {
		"walk": true, "pat_down": false, "answer_1": 8.0, "answer_2": -99, "answer_3": 4.5, "extra": 4,
	}}
	if GrandCasinoShowdownModel.player_bonus(old_flags) != 12 or GrandCasinoShowdownModel.rourke_bonus(old_flags) != 0:
		failures.append("Only completed wins and valid stakes should count when restoring the walk.")
		return
	var run := RunState.new()
	run.start_new("ROURKE-STAKES")
	var archetype := library.environment_archetype(RunState.GRAND_CASINO_ARCHETYPE_ID)
	var floor_room := EnvironmentInstance.from_archetype(archetype, 2, run.create_rng("room"), library)
	if not run.set_environment(floor_room.to_dict()).get("ok", false):
		failures.append("Could not set up Rourke's stakes check.")
		return
	run.add_item("marked_cards")
	run.add_item("xray_glasses")
	run.add_suspicion("rourke_stakes", 95)
	run.evaluate_environment_objective_state()
	run.reconcile_current_environment_object_manifest()
	var event := EventModule.new()
	event.setup(library.event(RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID), library)
	# Force a witness and a minimum stack so both effects are observable.
	event.definition.payload.walk.trash_seen_chance_percent = 100
	event.definition.payload.duel_terms.base_stack = 25
	var skip := RunState.new()
	skip.from_dict(run.to_dict())
	skip.reconcile_current_environment_object_manifest()
	event.rourke_score = GrandCasinoShowdownModel.PASS_SCORE
	if not event.resolve(skip, skip.current_environment, "enter_back_room").get("ok", false) \
			or not skip.narrative_flags.get("grand_casino_skip_cheats", false) \
			or GrandCasinoShowdownModel.rourke_bonus(skip.narrative_flags) != 0:
		failures.append("Skipping at the summons must remember the choice without scoring an extra game.")
		return
	run.narrative_flags["grand_casino_skip_cheats"] = true
	if not event.resolve(run, run.current_environment, "enter_back_room").get("ok", false) \
			or run.narrative_flags.get("grand_casino_skip_cheats", false):
		failures.append("Could not start Rourke's walk.")
		return
	var saved_walk := run.to_dict()
	event.rourke_score = GrandCasinoShowdownModel.WIN_SCORE
	if event.resolve(run, run.current_environment, "face_rourke").get("ok", false) or event.rourke_score != 0:
		failures.append("A rejected choice kept its score for another step.")
		return
	var discard := "trash_item__marked_cards"
	if not event.resolve(run, run.current_environment, discard).get("ok", false) \
			or not run.grand_casino_showdown_walk_status().trash_seen \
			or GrandCasinoShowdownModel.player_bonus(run.narrative_flags) != 0 \
			or GrandCasinoShowdownModel.rourke_bonus(run.narrative_flags) != 0:
		failures.append("A direct discard bypassed the witness or awarded chips.")
		return
	skip.from_dict(saved_walk)
	skip.reconcile_current_environment_object_manifest()
	event.rourke_score = GrandCasinoShowdownModel.PASS_SCORE
	if not event.resolve(skip, skip.current_environment, discard).get("ok", false) \
			or not skip.narrative_flags.get("grand_casino_skip_cheats", false) or skip.carries_item("marked_cards") \
			or GrandCasinoShowdownModel.rourke_bonus(skip.narrative_flags) != 0:
		failures.append("Skipping the walk must settle the item before the five games without scoring the drop-off.")
		return
	var games := ["face_rourke", "trick_2", "trick_3", "trick_4", "finish_escort"]
	for id in games:
		event.rourke_score = GrandCasinoShowdownModel.PASS_SCORE
		if not event.resolve(skip, skip.current_environment, id).get("ok", false):
			failures.append("Skipping all five games stopped at %s." % id)
			return
	if not skip.grand_casino_duel_active() or skip.grand_casino_duel_terms().get("rourke_bonus") != 5:
		failures.append("Skipping all five games must give Rourke exactly five chips.")
		return
	var scores := [4, -3, 4, -3, 4]
	for i in games.size():
		var choice: String = games[i]
		var remaining := event.choices(run, run.current_environment)
		if remaining.size() != 1 or remaining[0].id != choice or remaining[0].get("already_scored", false) \
				or GrandCasinoShowdownModel.trick_index(run.narrative_flags) != i:
			failures.append("The escort did not offer game %d as the only next step." % (i + 1))
			return
		if i == 2:
			# Replaying the previous transaction must not score the next game after Continue.
			var saved := run.to_dict()
			run = RunState.new()
			run.from_dict(saved)
			run.reconcile_current_environment_object_manifest()
			event.rourke_score = GrandCasinoShowdownModel.WIN_SCORE
			if event.resolve(run, run.current_environment, games[i - 1]).get("ok", false) or event.rourke_score != 0 \
					or event.resolve(run, run.current_environment, "take_the_edge").get("ok", false) \
					or GrandCasinoShowdownModel.trick_index(run.narrative_flags) != i:
				failures.append("The restored escort accepted a repeated game or an old reply.")
				return
			# Older saves with a reply have already settled their last game.
			var legacy := RunState.new()
			legacy.from_dict(saved)
			legacy.reconcile_current_environment_object_manifest()
			legacy.narrative_flags["grand_casino_showdown_interrogation_answers"] = [{"choice_id": "hold_steady", "strength": 12}]
			legacy.narrative_flags["grand_casino_showdown_interrogation_beat"] = 1
			legacy.narrative_flags[GrandCasinoShowdownModel.TIMING_FLAG] = {"walk": 4, "pat_down": -3, "answer_1": 8.0}
			var finish := event.choice("finish_escort", legacy, legacy.current_environment)
			event.rourke_score = GrandCasinoShowdownModel.PASS_SCORE
			var result := event.resolve(legacy, legacy.current_environment, "finish_escort")
			var legacy_terms := legacy.grand_casino_duel_terms()
			if not finish.get("already_scored", false) or not result.get("duel_ready", false) \
					or legacy_terms.get("player_bonus") != 12 or legacy_terms.get("rourke_bonus") != 3 \
					or legacy_terms.interrogation.response_modifier != 12:
				failures.append("Resuming an answered question lost its result or counted the final game twice.")
				return
		event.rourke_score = scores[i]
		var response := event.begin_owned_resolution(run, run.current_environment, choice)
		if not response.get("result", {}).get("ok", false) or event.rourke_score != 0 \
				or run.grand_casino_duel_active() != (i == games.size() - 1):
			failures.append("Rourke did not consume the score on %s or dealt at the wrong time." % choice)
			return
	var terms := run.grand_casino_duel_terms()
	var duel := run.grand_casino_duel_status()
	var house_base := 25 + int(terms.get("rourke_aggression", 0)) * 5
	if not run.grand_casino_showdown_walk_status().trash_seen or duel.get("ante") != 25 \
			or terms.get("player_bonus") != 12 or duel.get("player_stack") != 37 \
			or terms.get("rourke_bonus") != 6 or duel.get("rourke_stack") != house_base + 6 \
			or not terms.interrogation.answers.is_empty() or not terms.interrogation.evidence_ids.is_empty() \
			or run.narrative_flags.get("grand_casino_watched_cheat_evidence", false):
		failures.append("The five games must keep the search consequences and award each side its own opening bonuses.")


func _check_count_keeps_its_live_table(library: ContentLibrary, failures: Array[String]) -> void:
	var run := RunState.new()
	run.start_new("COUNT-KEEPS-LIVE-TABLE")
	var archetype := library.environment_archetype(RunState.GRAND_CASINO_ARCHETYPE_ID)
	var main_floor := EnvironmentInstance.from_archetype(archetype, 2, run.create_rng("room"), library)
	if not run.set_environment(main_floor.to_dict()).get("ok", false):
		failures.append("Could not establish the Count's Grand Casino visit.")
		return
	run.narrative_flags["grand_casino_cheat_evidence"] = true
	run.change_bankroll(100)
	if not run.demo_objective_status().get("dirty_money_showdown_ready", false):
		failures.append("The Count fixture did not reach the ordinary dirty-money trigger.")
		return
	run.crew_heist_state = {"plan_id": CrewHeistModel.PLAN_COUNT, "status": CrewHeistModel.STATUS_PLAY}
	var live := run.evaluate_environment_objective_state()
	if live.get("dirty_money_showdown_ready", false) or live.get("showdown_pending", false):
		failures.append("Dirty money cut off the Count's required live hands.")
		return
	run.add_suspicion("count_forced_heat_fixture", 95)
	if not run.evaluate_environment_objective_state().get("showdown_pending", false):
		failures.append("Extreme Heat must still call Rourke during the Count.")


func _check_cashless_cage_redemption(library: ContentLibrary, failures: Array[String]) -> void:
	var run := RunState.new()
	run.start_new("CAGE-CASHLESS-REDEMPTION")
	var generator := RunGenerator.new(library)
	var archetype := library.environment_archetype(RunState.GRAND_CASINO_ARCHETYPE_ID)
	var main_floor := EnvironmentInstance.from_archetype(archetype, 2, run.create_rng("room"), library)
	if not run.set_environment(main_floor.to_dict()).get("ok", false):
		failures.append("Could not create Grand Main for the cashless Cage check.")
		return
	run.bankroll = 0
	run.grand_casino_chips = 1
	var recovery := RunTerminalEvaluator.evaluate(run, library)
	if recovery.terminal or not recovery.local_room_travel_available:
		failures.append("A player below the minimum wager lost the free door to redeem their last chip.")
	run.grand_casino_chips = 187
	var arrival := generator.enter_grand_casino_room_result(run, RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)
	var terminal := RunTerminalEvaluator.evaluate_terminal_and_apply(run, library)
	if not arrival.get("ok", false) or terminal.get("terminal", false) or not terminal.get("chip_cashout_available", false):
		failures.append("A player with redeemable chips must be able to reach Linda with no cash.")
		return
	var redemption := run.cash_out_grand_casino_chips()
	if not redemption.get("ok", false) or run.bankroll != 187 or run.grand_casino_chips != 0:
		failures.append("Linda's Cage must redeem the chips that made recovery possible.")
		return
	run.bankroll = 0
	run.grand_casino_chips = 20
	run.narrative_flags["grand_casino_walked_with_chips"] = true
	if RunTerminalEvaluator.evaluate_terminal(run, library).get("chip_cashout_available", false) \
			or run.cash_out_grand_casino_chips().get("ok", false):
		failures.append("A Cage account closed by Rourke must still block redemption.")


func _check_scene_souvenir_luck(library: ContentLibrary, failures: Array[String]) -> void:
	var run := RunState.new()
	run.start_new("SCENE-SOUVENIR-LUCK")
	run.bankroll = 100
	var generator := RunGenerator.new(library)
	var gains := [
		["delta_queen", "delta_queen_wedding_charter", "scenario_wedding_best_man",
			"cover_one_hand", "wedding_ribbon_favor", -12, 0],
		["jazz_club", "jazz_club_rent_party", "scenario_rent_party_hat",
			"cover_a_corner", "rent_party_hat_pin", -8, -2],
	]
	var initial_luck := run.baseline_luck
	for gain: Array in gains:
		var room := generator.environment_test_result(run, {"archetype_id": gain[0], "scenario_id": gain[1]})
		if not room.get("ok", false):
			failures.append("Could not install souvenir scene %s: %s" % [gain[1], room.get("errors", [])])
			return
		var event := EventModule.new()
		event.setup(library.event(gain[2]), library)
		var cash_before := run.bankroll
		var luck_before := run.baseline_luck
		var result := event.resolve(run, run.current_environment, gain[3])
		var deltas: Dictionary = result.get("deltas", {})
		# At zero Heat the game reports the floored change and retains the authored delta.
		var authored_heat := int(deltas.get("base_suspicion_delta", deltas.get("suspicion_delta", 0)))
		if not result.get("ok", false) or not run.carries_item(gain[4]) \
				or run.baseline_luck != luck_before + 1 or run.bankroll != cash_before + gain[5] \
				or int(deltas.get("baseline_luck_delta", 0)) != 1 or authored_heat != gain[6]:
			failures.append("Souvenir scene %s: %s (cash %+d, luck %+d, authored Heat %+d, carried %s)." % [
				gain[1], result.get("message", ""), run.bankroll - cash_before, run.baseline_luck - luck_before,
				authored_heat, run.carries_item(gain[4]),
			])
			return
		var repeated := event.resolve(run, run.current_environment, gain[3])
		if repeated.get("ok", false) or run.baseline_luck != luck_before + 1:
			failures.append("Resolving the same souvenir choice twice granted extra luck.")

	var saved := run.to_dict()
	var restored := RunState.new()
	restored.from_dict(saved)
	if restored.baseline_luck != initial_luck + 2:
		failures.append("The two earned souvenir bonuses did not survive Save and Continue.")
	for gain: Array in gains:
		if not restored.carries_item(gain[4]) or restored.scene_item_acquisition_luck(gain[4]) != 0:
			failures.append("Restoring a carried souvenir made it eligible for another acquisition bonus.")

	# Preserve earned luck when loading older inventory.
	saved["baseline_luck"] = initial_luck
	restored.from_dict(saved)
	if restored.baseline_luck != initial_luck:
		failures.append("Loading older souvenir inventory replayed the scene's luck reward.")


func _check_scenario_dispatch(failures: Array[String]) -> void:
	var projection := {"scenario_id": "room", "active_stages": ["arrival"]}
	for id in ["shops_streets", "roadside_shelter", "bars_road", "punchline_clubs", "queen_public", ""]:
		var definition := {"sequence_handler_pack": id, "sequence_renderer_id": id}
		var result := ScenarioExtensionDispatch.prepare_render(definition, {}, projection)
		if not result.get("ok", false) or result.get("renderer_id") != ("semantic_v1" if id == "" else id) \
				or not ScenarioExtensionDispatch.command_errors(definition, {"payload": {}}).is_empty():
			failures.append("Scenario dispatch rejected a registered room family: " + id)
			continue
		result.active_stages.clear()
		if projection.active_stages != ["arrival"]:
			failures.append("Rendering a room mutated its scenario projection.")
	var unknown := {"sequence_handler_pack": "unknown", "sequence_renderer_id": "unknown"}
	if ScenarioExtensionDispatch.command_errors(unknown, {}).is_empty() \
			or ScenarioExtensionDispatch.command_errors({}, {"payload": []}).is_empty() \
			or ScenarioExtensionDispatch.prepare_render(unknown, {}, projection).get("ok", false) \
			or ScenarioExtensionDispatch.validate_package_extensions("env06_7_bars_road", "bars_road", "queen_public").is_empty():
		failures.append("Scenario dispatch accepted an invalid command, renderer or package pairing.")


func _check_shelter_signage(library: ContentLibrary, failures: Array[String]) -> void:
	var shelter_data := library.scenario("gas_station_storm_shelter")
	var mutations: Dictionary = shelter_data.get("mutations", {})
	var environment := {
		"scenario_presentation": mutations.get("presentation", {}),
		"scenario_sequence_state": {"status": "active"},
	}
	if not ScenarioEngine.active_presentation(environment).has("signage_line"):
		failures.append("An active shelter lost its scenario sign.")
	environment["scenario_sequence_state"] = {"status": "cleaned"}
	if ScenarioEngine.active_presentation(environment).has("signage_line"):
		failures.append("An expired shelter still advertised its active situation.")


func _check_shelter_window(library: ContentLibrary, failures: Array[String]) -> void:
	const VENUE := "gas_station_casino"
	const SHELTER := "gas_station_storm_shelter"
	var run := RunState.new()
	run.start_new("CORE-STORM-SHELTER")
	run.challenge_config["modifiers"] = {"scenario_pins": {VENUE: SHELTER}}
	var generator := RunGenerator.new(library)
	generator.next_environment(run, VENUE, true)
	if str(run.current_environment.get("scenario_id", "")) != SHELTER:
		failures.append("Could not enter the pinned Gas Station shelter: %s" % str(generator.environment_install_failure_snapshot()))
		return
	var started := run.game_clock_minutes
	var deadline := int(run.environment_situation_cycle(VENUE).get("closes_at", -1))
	if deadline != started + 120:
		failures.append("The shelter did not receive a two-hour window.")
		return
	var games: Array = run.current_environment.get("game_ids", []).duplicate()
	if games.is_empty():
		failures.append("The open shelter left the Gas Station with no casino games.")
		return
	var turn := run.advance_environment_turns(1)
	var sequence: Dictionary = run.current_environment.get("scenario_sequence_state", {})
	if not bool(turn.get("ok", false)) or str(sequence.get("status", "")) != "active":
		failures.append("One town action ended the shelter or failed: %s" % str(turn))
		return
	var restored := RunState.new()
	restored.from_dict(run.to_dict())
	var finalized := restored.scenario_finalize_installed_environment(library)
	if not bool(finalized.get("ok", false)):
		failures.append("Could not restore the shelter before its deadline: %s" % str(finalized))
		return
	restored.advance_game_clock_minutes(deadline - restored.game_clock_minutes - 1)
	var before := generator.refresh_current_venue_scenario_cycle(restored)
	if not bool(before.get("ok", false)) or str(restored.current_environment.get("scenario_id", "")) != SHELTER \
			or int(restored.environment_situation_cycle(VENUE).get("closes_at", -1)) != deadline:
		failures.append("Continue changed or ended the shelter window before its deadline: %s" % str(before))
		return
	restored.advance_game_clock_minutes(1)
	var expired := await generator.refresh_venue_in_steps(restored, process_frame)
	var archetype := library.environment_archetype(VENUE)
	if not bool(expired.get("ok", false)) or not str(restored.current_environment.get("scenario_id", "")).is_empty() \
			or not restored.scenario_for_node(VENUE).is_empty():
		failures.append("Shelter stayed available at its deadline: %s" % str(expired))
	if not EnvironmentHours.environment_open_at(archetype, restored.game_minute_of_day()) \
			or restored.current_environment.get("game_ids", []) != games:
		failures.append("The shelter deadline changed ordinary casino access.")
	if not generator._select_scenario(restored, VENUE, restored.create_rng("same_day")).is_empty():
		failures.append("The shelter could reopen in the same daily cycle.")
	restored.advance_game_clock_minutes(1440 - 120)
	var next := generator._select_scenario(restored, VENUE, restored.create_rng("next_day"))
	if str(next.get("id", "")) != SHELTER:
		failures.append("The shelter could not be selected again the next day.")


func _check_reward_packs_stay_out_of_ordinary_shops(library: ContentLibrary, failures: Array[String]) -> void:
	var stock := library.shop_item_pool_for_challenge([])
	if stock.is_empty():
		failures.append("Reward-only items left ordinary shops with no stock.")
	for group_id in ["scenario_souvenirs", "crew_gear"]:
		var pack := library.content_group(group_id)
		for item_id in pack.get("item_ids", []):
			if not library.item_enabled_for_challenge(str(item_id)) or stock.has(item_id):
				failures.append("Reward-only item %s is disabled or offered in ordinary shops." % str(item_id))
