extends SceneTree

const ProceduralMusicPlayerScript := preload("res://scripts/ui/procedural_music_player.gd")
const ARCHETYPES_PATH := "res://data/environments/archetypes.json"
const PCM_ROOT := "res://.tmp/web_procedural_music_pcm"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PCM_ROOT))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARCHETYPES_PATH))
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Environment archetypes are not an array: %s" % ARCHETYPES_PATH)
		quit(1)
		return
	var player = ProceduralMusicPlayerScript.new()
	# Web cannot generate the menu tour at runtime, and unlike venue themes it is
	# not present in archetypes.json. Treat the synthetic menu environment as a
	# first-class prebuilt target so the Web export always ships the same theme
	# that desktop generates on the main menu.
	var environments: Array = (parsed as Array).duplicate(true)
	environments.append(player.main_menu_theme_environment())
	player.free()
	ProceduralMusicPlayerScript.MusicStateLayersScript.load_config()
	var layers_only := OS.get_cmdline_user_args().has("--layers-only")
	var rooms := []
	for environment in environments:
		if not environment is Dictionary or str(environment.get("id", "")).strip_edges().is_empty():
			continue
		if str(environment.get("music_profile", {}).get("authored_track_id", "")).is_empty():
			rooms.append(environment)
	var results := []
	results.resize(rooms.size())
	var render := func(index: int) -> void:
		var renderer := ProceduralMusicPlayerScript.new()
		results[index] = _render_room(renderer, rooms[index], layers_only)
		renderer.free()
	var task := WorkerThreadPool.add_group_task(render, rooms.size(), 3, true, "Web music masters")
	WorkerThreadPool.wait_for_group_task_completion(task)
	var rendered := []
	for files in results:
		if not files is Array or files.is_empty():
			quit(1)
			return
		rendered.append_array(files)
	print(JSON.stringify({"count": rendered.size(), "files": rendered}))
	quit(0)


func _render_room(player: ProceduralMusicPlayer, source: Dictionary, layers_only: bool) -> Array:
	var environment := source.duplicate(true)
	var id := str(environment.id)
	environment["archetype_id"] = id
	var profile := player._music_profile_from_environment(environment, 0)
	var token := player._current_generation_token()
	var output_base := "%s/%s" % [PCM_ROOT, id]
	var rendered := []
	var context := player._ambient_generation_context(profile)
	if OS.get_cmdline_user_args().has("--fills-only"):
		var rate := ProceduralMusicPlayerScript.SAMPLE_RATE
		var fill := player._state_fill_stream(context.beat_period, rate, token, player._state_noise(rate))
		if not _save_stream(fill, output_base + ".state_fill", id, "fill", rendered):
			return []
		return rendered
	if not layers_only:
		# The desktop generator repeats each sample across one render stride.
		# Store each distinct sample once and keep the complete arrangement.
		var parts := player._ambient_stem_pcm_data(context, token)
		var stride := ProceduralMusicPlayerScript.AMBIENT_RENDER_STRIDE_FRAMES
		var rate := int(ProceduralMusicPlayerScript.SAMPLE_RATE / stride)
		var frames := int(context.frames / stride)
		for role in player.MUSIC_STEM_PLAYBACK_ROLES:
			var source_pcm: PackedByteArray = parts[role]
			var packed := PackedByteArray()
			packed.resize(frames * 2)
			for i in range(frames):
				packed.encode_s16(i * 2, source_pcm.decode_s16(i * stride * 2))
			var stream := player._ambient_stream_from_data_with_rate(packed, frames, rate)
			if not _save_stream(stream, "%s.part_%s" % [output_base, role], id, role, rendered):
				return []
		if OS.get_cmdline_user_args().has("--parts-only"):
			print("Rendered ", id)
			return rendered
	var layers := player._state_layer_pcm_data(context, token, true)
	if not _save_stream(layers.get("fill"), output_base + ".state_fill", id, "fill", rendered):
		return []
	for role in player.MUSIC_STATE_LAYER_ROLES + [player.STATE_SIREN] + player.WEB_PERCUSSION:
		if not _save_stream(layers.get(role), "%s.%s" % [output_base, role], id, role, rendered):
			return []
	return rendered


func _save_stream(stream: AudioStreamWAV, path: String, id: String, role: String, rendered: Array) -> bool:
	if stream == null or stream.format != AudioStreamWAV.FORMAT_16_BITS or stream.data.is_empty():
		push_error("Could not render Web music master: %s" % path)
		return false
	var error := stream.save_to_wav(path)
	if error != OK:
		push_error("Could not save Web music master: %s (%s)" % [path, error_string(error)])
		return false
	rendered.append({
		"archetype_id": id,
		"role": role,
		"frames": stream.loop_end,
		"sample_rate": stream.mix_rate,
		"path": "%s.wav" % path,
	})
	return true
