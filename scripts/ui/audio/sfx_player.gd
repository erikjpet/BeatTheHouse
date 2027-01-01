class_name SfxPlayer
extends Node

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

const AudioDeliveryScript := preload("res://scripts/ui/audio/audio_delivery.gd")
const Shuffle := preload("res://scripts/games/cheats/shuffle.gd")
const WebAudioBridgeScript := preload("res://scripts/ui/audio/web_audio_bridge.gd")
const SurfaceSfxManifestScript := preload("res://scripts/core/surface_sfx_manifest.gd")


signal music_cue_requested(cue_id: String, context: Dictionary)
signal audio_status_changed(message: String)

const SFX_BUS := UserSettings.SFX_BUS
const MONEY_FEEDBACK_INTERVAL_MSEC := 780
static var _last_money_feedback_msec := -1000
static var _last_existing_money_cue_msec := -1000
const SAMPLE_RATE := 22050
const TELEPHONE_SAMPLE_RATE := 4000
const RouletteAudio := preload("res://scripts/games/roulette/table_audio.gd")
const CheatSfx := preload("res://scripts/ui/audio/cheat_sfx.gd")
const Samples := preload("res://scripts/ui/audio/sfx_samples.gd")
const RECORDING_PATHS := {
	"slot_token_thud": "res://assets/audio/slot_token_thud.wav",
	"slot_nudge_windup": "res://assets/audio/slot_nudge_windup.wav",
	"slot_nudge_bell": "res://assets/audio/slot_nudge_bell.wav",
	"slot_nudge_catch": "res://assets/audio/slot_nudge_catch.wav",
	"slot_nudge_miss": "res://assets/audio/slot_nudge_miss.wav",
	"craps_felt_release": "res://assets/audio/craps/release.wav",
	"craps_felt_rail": "res://assets/audio/craps/rail.wav",
	"craps_felt_felt": "res://assets/audio/craps/felt.wav",
	"craps_felt_rest": "res://assets/audio/craps/rest.wav",
	"craps_felt_chips": "res://assets/audio/craps/chips.wav",
	"craps_felt_collect": "res://assets/audio/craps/collect.wav",
	"craps_felt_payout": "res://assets/audio/craps/payout.wav",
	"craps_felt_switch": "res://assets/audio/craps/switch.wav",
}
const PCM_BYTES_PER_FRAME := AudioDeliveryScript.PCM_BYTES_PER_FRAME
const SLOT_CLASSIC_REEL_STOP_TIMES := [1.05, 1.55, 2.15]
const SLOT_POST_REEL_BONUS_DELAY := 0.40
const SLOT_BONUS_STEP_TIME := 0.72
const ONE_SHOT_PLAYER_COUNT := 10
const WEB_SURFACE_LOOP_ID := "sfx:surface_loop"
const WEB_LOOP_RETRY_LIMIT := 2
const WEB_FAILURE_WARNING_THRESHOLD := 3
const CRT_PREWARM_EVENTS := ["crt_move", "crt_select"]
const WEB_PROCEDURAL_DELIVERY_EVENT_IDS := CRT_PREWARM_EVENTS
const ROOM_GAME_AUDIO_PROFILES := {
	"baccarat": "baccarat_table", "bar_dice": "bar_dice_table",
	"blackjack": "blackjack_table", "craps": "craps_table",
	"claw_machine": "coin_pusher", "coin_pusher": "coin_pusher",
	"crew_draw_poker": "crew_cards", "pull_tabs": "pull_tab_dispenser",
	"roulette": "roulette_table", "scratch_tickets": "scratch_ticket_machine",
	"slot": "slot_machine:*", "video_poker": "video_poker_machine",
}
const BLACKJACK_PREWARM_EVENTS := [
	"blackjack_card",
	"blackjack_chip",
	"blackjack_felt",
	"blackjack_payout",
	"blackjack_bust",
	"blackjack_peek",
	"blackjack_count",
	"blackjack_distraction",
]
const ROULETTE_PREWARM_EVENTS := [
	"roulette_chip_select",
	"roulette_chip_place",
	"roulette_chip_lift",
	"roulette_chip_stack",
	"roulette_chip_sweep",
	"roulette_felt_sweep",
	"roulette_ball_roll",
	"roulette_rotor_launch",
	"roulette_ball_loop",
	"roulette_ball_rim_tick",
	"roulette_ball_drop",
	"roulette_ball_scatter",
	"roulette_ball_bounce",
	"roulette_ball_pocket",
	"roulette_dolly_tap",
	"roulette_payout",
]
const ENVIRONMENT_PREWARM_EVENTS := [
	"crt_move",
	"crt_select",
	"phone_call",
	"phone_out_of_service",
	"drink_consumed",
	"heat_gain",
	"scratch_paper_foley_loop",
	"scratch_box_pop",
]
const COIN_PUSHER_PREWARM_EVENTS := [
	"coin_pusher_motor",
	"coin_pusher_coin_metal",
	"coin_pusher_coin_stack",
	"coin_pusher_slide",
	"coin_pusher_fall",
	"coin_pusher_topple",
	"coin_pusher_ledge_tip",
	"coin_pusher_tray",
	"coin_pusher_gutter",
	"coin_pusher_shake",
	"coin_pusher_tell_rock",
	"coin_pusher_chirp",
	"coin_pusher_alarm",
]
const WEB_PREWARM_SAMPLES_PER_FRAME := 32
const NATIVE_PREWARM_BUDGET_USEC := 500
const NATIVE_PREWARM_TIME_CHECK_INTERVAL := 8
const WEB_CRITICAL_PREWARM_EVENTS := [
	"slot_token_thud", "slot_nudge_windup", "slot_nudge_bell",
	"slot_nudge_catch", "slot_nudge_miss",
	"blackjack_card",
	"blackjack_chip",
	"roulette_chip_select",
	"roulette_chip_place",
	"roulette_rotor_launch",
	"roulette_ball_loop",
	"crt_move",
	"crt_select",
]
const WEB_DELIVERY_EVENT_IDS := [
	"button", "button_buffalo", "button_digital",
	"drink_consumed", "phone_call", "phone_out_of_service", "heat_gain", "scratch_paper_foley_loop", "scratch_box_pop",
	"lever", "lever_buffalo", "lever_digital", "nudge", "nudge_buffalo", "nudge_digital",
	"reel_loop", "reel_loop_buffalo", "reel_loop_digital",
	"reel_stop", "reel_stop_buffalo", "reel_stop_digital",
	"gold_coin_tease", "double_gold_coin_tease",
	"bonus_start", "bonus_start_buffalo", "bonus_start_digital",
	"bumper", "pinball_money_ding", "bonus_step_buffalo", "bonus_step_digital",
	"jackpot_hit", "jackpot_hit_buffalo", "jackpot_hit_digital", "payout", "payout_digital",
	"bonus_total", "bonus_total_buffalo", "bonus_total_digital", "jackpot", "jackpot_buffalo", "jackpot_digital", "lose",
	"pull_tab_click", "pull_tab_thump", "paper_peek", "paper_peel",
	"blackjack_card", "blackjack_chip", "blackjack_felt", "blackjack_payout", "blackjack_bust", "blackjack_peek", "blackjack_count", "blackjack_distraction",
	"video_poker_button", "video_poker_deal", "video_poker_hold", "video_poker_draw", "video_poker_cheat", "video_poker_cheat_beat", "video_poker_double", "video_poker_win",
	"roulette_chip_select", "roulette_chip_place", "roulette_chip_lift", "roulette_chip_stack", "roulette_chip_sweep", "roulette_felt_sweep", "roulette_rotor_launch",
	"roulette_ball_loop", "roulette_ball_rim_tick", "roulette_ball_roll", "roulette_ball_drop", "roulette_ball_scatter", "roulette_ball_bounce", "roulette_ball_pocket", "roulette_dolly_tap", "roulette_payout",
	"coin_pusher_motor", "coin_pusher_coin_metal", "coin_pusher_coin_stack", "coin_pusher_slide", "coin_pusher_fall", "coin_pusher_topple", "coin_pusher_ledge_tip", "coin_pusher_tray", "coin_pusher_gutter", "coin_pusher_shake", "coin_pusher_chirp", "coin_pusher_alarm",
]
const EVENT_SECONDS := {
	"crt_move": 0.095, "crt_select": 0.380, "phone_call": 1.08, "phone_out_of_service": 1.72,
	"drink_consumed": 0.56, "heat_gain": 0.30, "scratch_paper_foley_loop": 0.28,
	"scratch_box_pop": 0.16,
	"button": 0.09, "button_pinball": 0.09, "button_buffalo": 0.09, "button_digital": 0.09,
	"lever": 0.34, "lever_buffalo": 0.34, "lever_digital": 0.34, "nudge": 0.30,
	"nudge_pinball": 0.30, "nudge_buffalo": 0.30, "nudge_digital": 0.30,
	"reel_loop": 0.52, "reel_loop_pinball": 0.52, "reel_loop_buffalo": 0.52,
	"reel_loop_digital": 0.52,
	"reel_stop": 0.20, "reel_stop_pinball": 0.20, "reel_stop_buffalo": 0.20,
	"reel_stop_digital": 0.20,
	"gold_coin_tease": 0.52, "double_gold_coin_tease": 0.68,
	"bonus_start": 0.44, "bonus_start_pinball": 0.44, "bonus_start_buffalo": 0.44,
	"bonus_start_digital": 0.44,
	"bumper": 0.22, "pinball_money_ding": 0.36, "bonus_step_buffalo": 0.22,
	"bonus_step_digital": 0.22,
	"jackpot_hit": 0.46, "jackpot_hit_buffalo": 0.46, "jackpot_hit_digital": 0.46,
	"payout": 0.72, "payout_digital": 0.72,
	"bonus_total": 0.92, "bonus_total_buffalo": 0.92, "bonus_total_digital": 0.92,
	"jackpot": 1.35, "jackpot_buffalo": 1.35, "jackpot_digital": 1.35, "lose": 0.22,
	"pull_tab_click": 0.16, "pull_tab_thump": 0.24, "paper_peek": 0.18, "paper_peel": 0.30,
	"blackjack_card": 0.18, "blackjack_chip": 0.32, "blackjack_felt": 0.18,
	"blackjack_payout": 0.72, "blackjack_bust": 0.36, "blackjack_peek": 0.24,
	"blackjack_count": 0.16, "blackjack_distraction": 0.44,
	"video_poker_button": 0.10, "video_poker_deal": 0.30, "video_poker_hold": 0.14,
	"video_poker_draw": 0.48, "video_poker_cheat": 0.42, "video_poker_cheat_beat": 0.22,
	"video_poker_double": 0.34, "video_poker_win": 0.78,
	"roulette_chip_select": 0.14, "roulette_chip_place": 0.28, "roulette_chip_lift": 0.20,
	"roulette_chip_stack": 0.42, "roulette_chip_sweep": 0.48, "roulette_felt_sweep": 0.48,
	"roulette_rotor_launch": 0.54,
	"roulette_ball_loop": 0.72, "roulette_ball_rim_tick": 0.16, "roulette_ball_roll": 0.62,
	"roulette_ball_drop": 0.38, "roulette_ball_scatter": 0.46, "roulette_ball_bounce": 0.56,
	"roulette_ball_pocket": 0.42, "roulette_dolly_tap": 0.22, "roulette_payout": 0.78,
	"coin_pusher_motor": 0.64, "coin_pusher_coin_metal": 0.30, "coin_pusher_coin_stack": 0.30,
	"coin_pusher_slide": 0.48, "coin_pusher_fall": 0.42, "coin_pusher_topple": 0.42,
	"coin_pusher_ledge_tip": 0.30, "coin_pusher_tray": 0.82, "coin_pusher_gutter": 0.38,
	"coin_pusher_shake": 0.42, "coin_pusher_tell_rock": 0.42, "coin_pusher_chirp": 0.24,
	"coin_pusher_alarm": 1.10,
}
const NATIVE_SLOT_DELIVERY_EVENTS := {
	"coin_flood": true, "coin_flood_big": true,
	"crt_move": true, "crt_select": true,
	"blackjack_card": true, "blackjack_chip": true, "blackjack_felt": true, "blackjack_payout": true,
	"blackjack_bust": true, "blackjack_peek": true, "blackjack_count": true, "blackjack_distraction": true,
	"button": true, "button_buffalo": true, "button_digital": true,
	"lever": true, "lever_buffalo": true, "lever_digital": true,
	"nudge": true, "nudge_buffalo": true, "nudge_digital": true,
	"reel_loop": true, "reel_loop_buffalo": true, "reel_loop_digital": true,
	"reel_stop": true, "reel_stop_buffalo": true, "reel_stop_digital": true,
	"gold_coin_tease": true, "double_gold_coin_tease": true,
	"bonus_start": true, "bonus_start_buffalo": true, "bonus_start_digital": true,
	"bumper": true, "pinball_money_ding": true, "bonus_step_buffalo": true, "bonus_step_digital": true,
	"jackpot_hit": true, "jackpot_hit_buffalo": true, "jackpot_hit_digital": true,
	"payout": true, "payout_digital": true,
	"bonus_total": true, "bonus_total_buffalo": true, "bonus_total_digital": true,
	"jackpot": true, "jackpot_buffalo": true, "jackpot_digital": true,
	"lose": true,
	"coin_pusher_coin_metal": true, "coin_pusher_tray": true, "coin_pusher_chirp": true,
	"coin_pusher_motor": true, "coin_pusher_coin_stack": true, "coin_pusher_slide": true,
	"coin_pusher_fall": true, "coin_pusher_topple": true, "coin_pusher_ledge_tip": true,
	"coin_pusher_gutter": true, "coin_pusher_shake": true, "coin_pusher_alarm": true,
	"video_poker_button": true, "video_poker_deal": true, "video_poker_hold": true,
	"video_poker_draw": true, "video_poker_cheat": true, "video_poker_cheat_beat": true,
	"video_poker_double": true, "video_poker_win": true,
}
const MUSIC_DIRECTOR_CUES := {
	"ticket_win": true,
	"bonus_music_buffalo": true,
	"bonus_music_pinball": true,
	"pinball_feature_intro": true,
	"pinball_multiball": true,
	"pinball_jackpot_lane": true,
	"pinball_super_jackpot": true,
	"jackpot_buffalo": true,
	"jackpot_hit_buffalo": true,
	"bonus_total_buffalo": true,
	"buffalo_gateway_jackpot_boost": true,
	"buffalo_grand_escalation": true,
	"buffalo_retrigger": true,
	"buffalo_spin_reset": true,
}
const SURFACE_CUE_ROUTES := {
	"machine_button": "slot_button",
	"ticket_dispenser": "pull_tab",
	"ticket_peel": "pull_tab",
	"ticket_navigation": "pull_tab",
	"blackjack_deal": "blackjack",
	"blackjack_hit": "blackjack",
	"blackjack_stand": "blackjack",
	"blackjack_double": "blackjack",
	"blackjack_split": "blackjack",
	"blackjack_surrender": "blackjack",
	"blackjack_side_bet": "blackjack",
	"blackjack_chip": "blackjack",
	"blackjack_patron_bet": "blackjack",
	"blackjack_clear_bet": "blackjack",
	"blackjack_max_bet": "blackjack",
	"blackjack_distraction": "blackjack",
	"blackjack_patron_cover": "blackjack",
	"blackjack_peek": "blackjack",
	"blackjack_count": "blackjack",
	"blackjack_count_toggle": "blackjack",
	"blackjack_count_icon": "blackjack",
	"baccarat_bet": "baccarat",
	"baccarat_chip": "baccarat",
	"baccarat_patron_bet": "baccarat",
	"baccarat_clear": "baccarat",
	"baccarat_undo": "baccarat",
	"baccarat_rebet": "baccarat",
	"baccarat_max_bet": "baccarat",
	"baccarat_deal": "baccarat",
	"roulette_bet": "roulette",
	"roulette_chip": "roulette",
	"roulette_patron_bet": "roulette",
	"roulette_clear": "roulette",
	"roulette_undo": "roulette",
	"roulette_rebet": "roulette",
	"roulette_double": "roulette",
	"roulette_max_bet": "roulette",
	"roulette_spin": "roulette",
	"roulette_read_wheel": "roulette",
	"surface_stake_up": "surface",
	"surface_stake_down": "surface",
	"surface_stake_max": "surface",
}

var audio_enabled: bool = true

var _players: Array = []
var _loop_player: AudioStreamPlayer
var _stream_cache: Dictionary = {}
var _animation_id: String = ""
var _feature_scene_audio_id: String = ""
var _feature_music_id: String = ""
var _blackjack_deal_id: String = ""
var _blackjack_payout_id: String = ""
var _blackjack_lift := -1
var _blackjack_turn := -1
var _roulette_audio := RouletteAudio.new()
var _baccarat_deal_id: String = ""
var _baccarat_payout_id: String = ""
var _coin_pusher_action_id: String = ""
var _coin_pusher_action_observed_active := false
var _coin_pusher_audio_baseline_initialized := false
var _coin_pusher_silent_baseline_action_id := ""
var _coin_pusher_live_event_serial := -1
var _web_surface_loop_active := false
var _pending_web_loop_retry: Dictionary = {}
var _web_loop_retry_count := 0
var _web_delivery_attempts := 0
var _web_delivery_failure_count := 0
var _web_fallback_count := 0
var _web_dropped_cue_count := 0
var _audio_status_message := ""
var _debug_web_delivery_results: Array = []
var _debug_web_delivery_active := false
var _surface_loop_event_id := ""
var _surface_loop_fade_tween: Tween
var _surface_activity_paused := false
var _surface_pause_transition_serial := 0
var _played_markers: Dictionary = {}
var _normalized_event_cache: Dictionary = {}
var _prewarm_queue: Array[String] = []
var _prewarm_event_override: Array[String] = []
var _prewarm_started := false
var _prewarm_active_event_id := ""
var _prewarm_active_seconds := 0.0
var _prewarm_active_sample_rate := 0
var _prewarm_active_frame_count := 0
var _prewarm_active_frame_cursor := 0
var _prewarm_active_data := PackedByteArray()
var _heat_gain_prewarm_thread: Thread
var _pending_heat_gain_cues: Array[int] = []
var _surface_sfx_manifest: Dictionary = {}
var _prewarmed_surface_profiles: Dictionary = {}
var _surface_cue_occurrences: Dictionary = {}
var _surface_last_variation_step: Dictionary = {}
var _surface_selection_trace: Array = []
var _surface_voice_serial := 0
var _slot_audio_profile_cache_key := ""
var _slot_audio_profile_cache: Dictionary = {}
var _surface_audio_authority: RefCounted
var _surface_audio_authority_bound := false
var _rejected_surface_authority_calls := 0


func bind_surface_audio_authority(authority: RefCounted) -> void:
	# Only the host can authorize playback.
	if authority == null or _surface_audio_authority_bound:
		return
	_surface_audio_authority = authority
	_surface_audio_authority_bound = true


func _has_surface_audio_authority(authority: Variant) -> bool:
	var accepted: bool = _surface_audio_authority != null and authority is RefCounted and authority == _surface_audio_authority
	if not accepted:
		_rejected_surface_authority_calls += 1
	return accepted


func set_prewarm_events(event_ids: Array) -> void:
	_prewarm_event_override.clear()
	for event_id in event_ids:
		var normalized := _normalized_event_id(str(event_id))
		if not normalized.is_empty() and not _prewarm_event_override.has(normalized):
			_prewarm_event_override.append(normalized)
	if _prewarm_started:
		_prewarm_started = false
		_clear_prewarm_event()
		_begin_incremental_prewarm()


func _ready() -> void:
	if WebAudioBridgeScript.available():
		WebAudioBridgeScript.ensure()
	if not _running_headless():
		set_process(false)
		_ensure_players()
		if _prewarm_event_override.has("heat_gain"):
			_start_native_heat_gain_prewarm()
		call_deferred("_begin_incremental_prewarm")


func _process(_delta: float) -> void:
	_poll_native_heat_gain_prewarm()
	_process_prewarm_chunk()
	if _heat_gain_prewarm_thread != null:
		set_process(true)


func _exit_tree() -> void:
	if _heat_gain_prewarm_thread != null:
		_heat_gain_prewarm_thread.wait_to_finish()
		_heat_gain_prewarm_thread = null
	_pending_heat_gain_cues.clear()


func play_surface_cue(cue_id: String, context: Dictionary = {}, surface_state: Dictionary = {}, authority: Variant = null) -> void:
	if not _has_surface_audio_authority(authority):
		return
	if _surface_activity_paused:
		return
	if not audio_enabled or _running_headless():
		return
	var normalized_cue := cue_id.strip_edges()
	if normalized_cue.is_empty():
		return
	if _emit_music_director_cue(normalized_cue, context):
		return
	_ensure_players()
	var action := str(context.get("action", normalized_cue))
	var audio := _dict(surface_state.get("surface_audio", {}))
	var profile_id := str(context.get("profile_id", audio.get("profile_id", ""))).strip_edges()
	var manifest_event := _resolve_manifest_surface_event(profile_id, normalized_cue, context, surface_state)
	if not manifest_event.is_empty() and not (profile_id.begins_with("slot_machine:") and normalized_cue == "machine_button"):
		_play(
			str(manifest_event.get("event_id", normalized_cue)),
			float(context.get("volume_db", -3.0)) + float(manifest_event.get("volume_db_offset", 0.0)),
			float(context.get("pitch", 1.0)) + float(manifest_event.get("pitch_offset", 0.0)),
			profile_id,
			int(manifest_event.get("max_voices", ONE_SHOT_PLAYER_COUNT))
		)
		return
	var route := str(context.get("route", SURFACE_CUE_ROUTES.get(normalized_cue, SURFACE_CUE_ROUTES.get(action, ""))))
	match route:
		"slot_button":
			play_slot_button(action, surface_state)
		"pull_tab":
			play_pull_tab_event(action)
		"blackjack":
			play_blackjack_event(action)
		"baccarat":
			play_baccarat_event(action)
		"roulette":
			play_roulette_event(action)
		"surface":
			_play_surface_stake_event(action, surface_state)
		_:
			if normalized_cue.begins_with("blackjack_"):
				play_blackjack_event(action)
			elif normalized_cue.begins_with("baccarat_"):
				play_baccarat_event(action)
			elif normalized_cue.begins_with("roulette_") and not _is_known_event(normalized_cue):
				play_roulette_event(action)
			else:
				_play(normalized_cue, float(context.get("volume_db", -3.0)), float(context.get("pitch", 1.0)))


func prewarm_surface_profile(profile_id: String, authority: Variant = null) -> void:
	if not _has_surface_audio_authority(authority):
		return
	var normalized_profile := profile_id.strip_edges()
	if not WebAudioBridgeScript.available() or normalized_profile.is_empty() \
			or bool(_prewarmed_surface_profiles.get(normalized_profile, false)):
		return
	var profile := _surface_sfx_profile(normalized_profile)
	for event_value in _dict(profile.get("event_classes", {})).values():
		_queue_prewarm_event(_normalized_event_id(str(event_value)))
	var motor := _dict(profile.get("motor_loop", {}))
	if not str(motor.get("event_id", "")).is_empty():
		_queue_prewarm_event(_normalized_event_id(str(motor.get("event_id", ""))))
	_prewarmed_surface_profiles[normalized_profile] = true


func prepare_travel_audio(game_ids: Array, environment_only: bool, authority: Variant = null) -> void:
	if not _has_surface_audio_authority(authority) or not WebAudioBridgeScript.available():
		return
	if environment_only:
		for event_id in ENVIRONMENT_PREWARM_EVENTS:
			_queue_prewarm_event(event_id)
		return
	for game_id in game_ids:
		var profile := str(ROOM_GAME_AUDIO_PROFILES.get(game_id, ""))
		if not profile.is_empty():
			prewarm_surface_profile(profile, authority)


func start_surface_loop(cue_id: String, volume_db: float = -10.0, pitch: float = 1.0, authority: Variant = null) -> void:
	if not _has_surface_audio_authority(authority):
		return
	if _surface_activity_paused:
		return
	if not audio_enabled or _running_headless():
		return
	var clean_cue := cue_id.strip_edges()
	if clean_cue.is_empty():
		return
	var normalized_cue := _normalized_event_id(clean_cue)
	_ensure_players()
	if normalized_cue == _surface_loop_event_id and ((_loop_player != null and _loop_player.playing) or _web_surface_loop_active):
		if _surface_loop_fade_tween != null and _surface_loop_fade_tween.is_valid():
			_surface_loop_fade_tween.kill()
		if _loop_player != null:
			_loop_player.volume_db = volume_db
			_loop_player.pitch_scale = pitch
		return
	_stop_reel_loop()
	_start_reel_loop(normalized_cue, volume_db, pitch)


func stop_surface_loop(cue_id: String = "", authority: Variant = null) -> void:
	if not _has_surface_audio_authority(authority):
		return
	var normalized_cue := _normalized_event_id(cue_id.strip_edges()) if not cue_id.strip_edges().is_empty() else ""
	if not normalized_cue.is_empty() and normalized_cue != _surface_loop_event_id:
		return
	if _surface_loop_event_id == "scratch_paper_foley_loop" and not _web_surface_loop_active and _loop_player != null and _loop_player.playing:
		if _surface_loop_fade_tween != null and _surface_loop_fade_tween.is_valid():
			_surface_loop_fade_tween.kill()
		_surface_loop_fade_tween = create_tween()
		_surface_loop_fade_tween.tween_property(_loop_player, "volume_db", -36.0, 0.07)
		_surface_loop_fade_tween.tween_callback(Callable(self, "_stop_reel_loop"))
		return
	_stop_reel_loop()


func sync_surface_state(surface_state: Dictionary, sync_spec: Dictionary, timing: Dictionary, authority: Variant = null) -> void:
	if not _has_surface_audio_authority(authority):
		return
	if _surface_activity_paused:
		return
	if not audio_enabled or _running_headless():
		return
	var cheat_beat := _dict(surface_state.get("cheat_beat", {}))
	var shuffle := _dict(surface_state.get("shuffle", {}))
	if shuffle.has("pause"):
		# Blackjack's shuffle runs on the canvas clock after the payout.
		shuffle = shuffle.merged({"at": int(surface_state.payout_started_msec) + int(shuffle.pause)}, true)
		cheat_beat = Shuffle.beat(shuffle, int(timing.get("now_msec", 0)))
	if not cheat_beat.is_empty():
		_trigger("cheat|%s" % cheat_beat.get("id", ""), true, str(cheat_beat.get("cue", "")), -3.0)
	var method := str(sync_spec.get("method", ""))
	match method:
		"reel_machine_state":
			var channel_id := str(sync_spec.get("animation_channel", ""))
			var feature_channel_id := str(sync_spec.get("feature_animation_channel", "slot_feature"))
			var slot_timing := {
				"spin_elapsed": _timing_elapsed(timing, "animation_channel"),
				"spin_active": _timing_active(timing, "animation_channel"),
				"spin_active_id": _timing_active_id(timing, "animation_channel"),
				"feature_elapsed": _timing_elapsed(timing, "feature_animation_channel"),
				"feature_active": _timing_active(timing, "feature_animation_channel"),
				"feature_active_id": _timing_active_id(timing, "feature_animation_channel"),
				"spin_channel_id": channel_id,
				"feature_channel_id": feature_channel_id,
			}
			var slot_elapsed := _timing_elapsed(timing, "animation_channel")
			var slot_active := _timing_active(timing, "animation_channel")
			# Pass timing separately from the sealed snapshot.
			sync_slot_state(surface_state, slot_elapsed, slot_active, slot_timing)
		"pull_tab_dispense_state":
			sync_pull_tab_dispense(
				surface_state,
				_timing_elapsed(timing, "animation_channel"),
				_timing_active(timing, "animation_channel"),
				_timing_active_id(timing, "animation_channel")
			)
		"scratch_dispense_state":
			sync_scratch_dispense(
				surface_state,
				_timing_elapsed(timing, "animation_channel"),
				_timing_active(timing, "animation_channel"),
				_timing_active_id(timing, "animation_channel")
			)
		"blackjack_table_state":
			sync_blackjack_state(
				surface_state,
				_timing_elapsed(timing, "deal_animation_channel"),
				_timing_active(timing, "deal_animation_channel"),
				_timing_active_id(timing, "deal_animation_channel"),
				_timing_elapsed(timing, "payout_animation_channel"),
				_timing_active(timing, "payout_animation_channel"),
				_timing_active_id(timing, "payout_animation_channel")
			)
		"roulette_table_state":
			sync_roulette_state(
				surface_state,
				_timing_elapsed(timing, "spin_animation_channel"),
				_timing_active(timing, "spin_animation_channel"),
				_timing_active_id(timing, "spin_animation_channel"),
				_timing_elapsed(timing, "payout_animation_channel"),
				_timing_active(timing, "payout_animation_channel"),
				_timing_active_id(timing, "payout_animation_channel")
			)
		"baccarat_table_state":
			sync_baccarat_state(
				surface_state,
				_timing_elapsed(timing, "deal_animation_channel"),
				_timing_active(timing, "deal_animation_channel"),
				_timing_active_id(timing, "deal_animation_channel"),
				_timing_elapsed(timing, "payout_animation_channel"),
				_timing_active(timing, "payout_animation_channel"),
				_timing_active_id(timing, "payout_animation_channel")
			)
		"craps_felt_state":
			var reduced := bool(surface_state.get("reduce_motion", false))
			var times: Array = surface_state.get("craps_contact_times", [0.16, 0.55, 0.83, 1.13])
			var beats := [["rest", 0.04]] if reduced else [["release", times[0]], ["rail", times[1]], ["felt", times[2]], ["rest", times[3]]]
			var chip_beat := 0.12 if reduced else float(times[3]) + 0.10
			var paid := int(surface_state.get("last_payout", 0)) > 0
			var lost := int(surface_state.get("last_lost_stake", 0)) > 0
			if lost:
				beats.append(["chip_collect", chip_beat])
			if paid:
				beats.append(["payout", chip_beat + (0.13 if lost else 0.0)])
			_sync_manifest_timed_events(
				"craps_felt",
				_timing_active_id(timing, "roll_animation_channel"),
				_timing_elapsed(timing, "roll_animation_channel"),
				_timing_active(timing, "roll_animation_channel"),
				surface_state,
				beats
			)
		"craps_table_state":
			_sync_manifest_timed_events(
				"craps_table",
				_timing_active_id(timing, "roll_animation_channel"),
				_timing_elapsed(timing, "roll_animation_channel"),
				_timing_active(timing, "roll_animation_channel"),
				surface_state,
				[["dice_shake", 0.0], ["dice_offer", 0.12], ["dice_roll", 0.24], ["table_contact", 0.46], ["dice_settle", 0.68], ["public_call", 0.78]]
			)
		"bar_dice_table_state":
			var dice_events := [["cup_shake", 0.0], ["cup_lift", 0.09], ["cup_slam", 0.30], ["dice_reveal", 0.49]]
			if surface_state.get("phase") == "settled":
				dice_events = [["cup_shake", 0.0], ["cup_lift", 0.14], ["cup_slam", 0.47], ["dice_reveal", 0.73]]
				dice_events.append(["payout" if surface_state.get("outcome") == "win" else "cash_bar", 0.82])
			_sync_manifest_timed_events(
				"bar_dice_table",
				_timing_active_id(timing, "tumble_channel"),
				_timing_elapsed(timing, "tumble_channel"),
				_timing_active(timing, "tumble_channel"),
				surface_state,
				dice_events
			)
		"coin_pusher_state":
			sync_coin_pusher_state(
				surface_state,
				_timing_elapsed(timing, "animation_channel"),
				_timing_active(timing, "animation_channel"),
				_timing_active_id(timing, "animation_channel")
			)


func _sync_manifest_timed_events(profile_id: String, active_id: String, elapsed: float, animation_active: bool, surface_state: Dictionary, events: Array) -> void:
	if active_id.is_empty():
		return
	for event_value in events:
		if typeof(event_value) != TYPE_ARRAY or (event_value as Array).size() < 2:
			continue
		var event: Array = event_value
		var event_class := str(event[0])
		var threshold := float(event[1])
		var marker := "surface_manifest|%s|%s|%s" % [profile_id, active_id, event_class]
		if bool(_played_markers.get(marker, false)) or not (animation_active and elapsed >= threshold):
			continue
		var selected := _resolve_manifest_surface_event(profile_id, event_class, {
			"action": event_class,
			"authority_token": active_id,
			"boundary": "animation_fact",
		}, surface_state)
		if selected.is_empty():
			continue
		_played_markers[marker] = true
		_play(
			str(selected.get("event_id", "")),
			-3.0 + float(selected.get("volume_db_offset", 0.0)),
			1.0 + float(selected.get("pitch_offset", 0.0)),
			profile_id,
			int(selected.get("max_voices", ONE_SHOT_PLAYER_COUNT))
		)


func sync_coin_pusher_state(surface_state: Dictionary, elapsed: float, animation_active: bool, active_id: String) -> void:
	var profile := _surface_sfx_profile("coin_pusher")
	if profile.is_empty():
		return
	if surface_state.has("coin_pusher_audio_serial"):
		_sync_live_coin_pusher_state(surface_state, profile)
		return
	var snapshot := _dict(surface_state.get("coin_pusher_snapshot", {}))
	var motor: Dictionary = _dict(profile.get("motor_loop", {}))
	var motor_event := str(motor.get("event_id", "coin_pusher_motor"))
	var body_count := int(snapshot.get("body_count", 0)) if snapshot.has("body_count") \
		else JsonCoerceScript._dictionary_array(snapshot.get("bodies", [])).size()
	var loaded := body_count >= 80
	var phase_milli := int(snapshot.get("lower_phase_milli", 0))
	var phase_domain_milli := maxi(1, int(snapshot.get("phase_domain_milli", 8000)))
	var phase_energy := absf(sin(float(phase_milli) / float(phase_domain_milli) * TAU))
	var motor_volume := float(motor.get("loaded_volume_db", -13.0) if loaded else motor.get("idle_volume_db", -18.0))
	var motor_pitch := float(motor.get("loaded_pitch", 0.96) if loaded else motor.get("idle_pitch", 0.88)) + phase_energy * 0.035
	if _surface_loop_event_id != motor_event or (_loop_player != null and not _loop_player.playing and not _web_surface_loop_active):
		_start_reel_loop(motor_event, motor_volume, motor_pitch)
	elif _loop_player != null:
		_loop_player.volume_db = motor_volume
		_loop_player.pitch_scale = motor_pitch
	if not _coin_pusher_audio_baseline_initialized:
		_coin_pusher_audio_baseline_initialized = true
		_coin_pusher_action_id = active_id
		_coin_pusher_action_observed_active = animation_active
		_coin_pusher_silent_baseline_action_id = active_id
		_clear_markers_with_prefix("coin_pusher_event_")
		return
	if active_id.is_empty():
		_coin_pusher_action_id = ""
		_coin_pusher_action_observed_active = false
		return
	if active_id != _coin_pusher_action_id:
		_coin_pusher_action_id = active_id
		# Each new action ID starts a cue.
		_coin_pusher_action_observed_active = true
		if active_id != _coin_pusher_silent_baseline_action_id:
			_coin_pusher_silent_baseline_action_id = ""
		_clear_markers_with_prefix("coin_pusher_event_")
	elif animation_active:
		_coin_pusher_action_observed_active = true
	if not _coin_pusher_silent_baseline_action_id.is_empty() and active_id == _coin_pusher_silent_baseline_action_id:
		return
	if not animation_active and not _coin_pusher_action_observed_active:
		return
	var event_classes: Dictionary = _dict(profile.get("event_classes", {}))
	var events := JsonCoerceScript._dictionary_array(snapshot.get("events", []))
	for index in range(events.size()):
		var event: Dictionary = events[index]
		if not _coin_pusher_event_is_audio_primary(event):
			continue
		var tick_offset := clampi(int(event.get("tick_offset", 0)), 0, 48)
		var event_time := float(tick_offset) / 60.0
		var cue := _coin_pusher_event_cue(event, event_classes)
		if cue.is_empty():
			continue
		var intensity := clampf(float(int(event.get("intensity_milli", 500))) / 1000.0, 0.0, 1.0)
		var context := _coin_pusher_event_mix(event, intensity)
		_trigger(
			"coin_pusher_event_%s_%d" % [active_id, index],
			not animation_active or elapsed >= event_time,
			cue,
			float(context.get("volume_db", -5.0)),
			float(context.get("pitch", 1.0))
		)


func _sync_live_coin_pusher_state(surface_state: Dictionary, profile: Dictionary) -> void:
	var motor: Dictionary = _dict(profile.get("motor_loop", {}))
	var motor_event := str(motor.get("event_id", "coin_pusher_motor"))
	var body_count := maxi(0, int(surface_state.get("coin_pusher_body_count", 0)))
	var loaded := body_count >= 80
	var motor_rate := clampf(float(int(surface_state.get("coin_pusher_motor_rate_fp", 1000))) / 1000.0, 0.0, 2.0)
	var locked := bool(surface_state.get("coin_pusher_locked", false))
	var motor_volume := float(motor.get("loaded_volume_db", -13.0) if loaded else motor.get("idle_volume_db", -18.0)) + lerpf(-7.0, 0.0, motor_rate)
	var base_pitch := float(motor.get("loaded_pitch", 0.96) if loaded else motor.get("idle_pitch", 0.88))
	var motor_pitch := lerpf(0.48, base_pitch, motor_rate)
	if locked or motor_rate <= 0.001:
		if _surface_loop_event_id == motor_event:
			_stop_reel_loop()
	else:
		if _surface_loop_event_id != motor_event or (_loop_player != null and not _loop_player.playing and not _web_surface_loop_active):
			_start_reel_loop(motor_event, motor_volume, motor_pitch)
		elif _loop_player != null:
			_loop_player.volume_db = motor_volume
			_loop_player.pitch_scale = motor_pitch
	var serial := int(surface_state.get("coin_pusher_audio_serial", 0))
	if serial <= _coin_pusher_live_event_serial:
		return
	# The serial deduplicates the whole batch, so individual cues need no saved markers.
	_coin_pusher_live_event_serial = serial
	var event_classes: Dictionary = _dict(profile.get("event_classes", {}))
	var events: Variant = surface_state.get("coin_pusher_audio_events")
	if not events is Array:
		return
	var index := -1
	for value in events:
		if not value is Dictionary:
			continue
		index += 1
		var event: Dictionary = value
		if not _coin_pusher_event_is_audio_primary(event):
			continue
		var cue := _coin_pusher_event_cue(event, event_classes)
		if cue.is_empty():
			continue
		var intensity := clampf(float(int(event.get("intensity_milli", 500))) / 1000.0, 0.0, 1.0)
		var context := _coin_pusher_event_mix(event, intensity)
		_play_marked_cue("coin_pusher_live_%d_%d" % [serial, index], cue, float(context.get("volume_db", -5.0)), float(context.get("pitch", 1.0)))


func _coin_pusher_event_cue(event: Dictionary, event_classes: Dictionary) -> String:
	var kind := str(event.get("kind", ""))
	if kind == "impact":
		var metadata := _dict(event.get("metadata", {}))
		var impact_class := "impact_stack" if str(metadata.get("material", "")) == "coin_on_coin" else "impact_metal"
		return str(event_classes.get(impact_class, ""))
	return str(event_classes.get(kind, ""))


func _coin_pusher_event_is_audio_primary(event: Dictionary) -> bool:
	return str(event.get("kind", "")) != "tray_landing" or int(_dict(event.get("metadata", {})).get("group_index", 0)) == 0


func _coin_pusher_event_mix(event: Dictionary, intensity: float) -> Dictionary:
	var kind := str(event.get("kind", ""))
	var metadata := _dict(event.get("metadata", {}))
	var volume_db := lerpf(-11.0, -1.5, intensity)
	var pitch := 0.92 + intensity * 0.16
	match kind:
		"impact":
			var stack_depth := maxi(0, int(metadata.get("stack_depth", 0)))
			var fall_height := clampf(float(int(metadata.get("fall_height_milli", 0))) / 1000.0, 0.0, 6.0)
			volume_db += minf(3.0, fall_height * 0.65)
			pitch += minf(0.12, fall_height * 0.025)
			pitch += minf(0.16, float(stack_depth) * 0.035)
			if str(metadata.get("material", "")) == "coin_on_metal":
				pitch += 0.10
		"plinko_cup":
			# Climb a major chord through consecutive catches, resolve on the octave.
			var interval := 12 if metadata.get("complete", false) else int([0, 4, 7, 9][clampi(int(metadata.get("depth", 0)), 0, 3)])
			pitch = 0.82 * pow(2.0, interval / 12.0)
			volume_db = -3.5 if interval == 12 else -6.0
		"tray_landing":
			var cascade_count := maxi(1, int(metadata.get("group_count", 1)))
			volume_db = lerpf(-7.0, 0.0, intensity) + minf(4.0, log(float(cascade_count)) / log(2.0) * 1.2)
			pitch = 0.92 + intensity * 0.10 + minf(0.08, float(cascade_count - 1) * 0.012)
		"gutter_loss":
			volume_db = lerpf(-8.0, -2.0, intensity)
			pitch = 0.76 + intensity * 0.06
		"mass_slide":
			volume_db = lerpf(-16.0, -7.0, intensity)
			pitch = 0.72 + intensity * 0.12
		"plate_clink":
			volume_db = lerpf(-10.0, -3.0, intensity)
			pitch = 1.02 + intensity * 0.12
		"alarm":
			volume_db = -0.5
			pitch = 1.0
		"tell_chirp", "attendant_glance":
			pitch = 0.92 + float(maxi(0, int(metadata.get("tell_rung", 1)) - 1)) * 0.16
	return {"volume_db": volume_db, "pitch": pitch}


func _play_surface_stake_event(action: String, surface_state: Dictionary) -> void:
	var audio := _dict(surface_state.get("surface_audio", {}))
	var profile_id := str(audio.get("profile_id", ""))
	if profile_id == "roulette_table":
		play_roulette_event(action)
	elif profile_id == "baccarat_table":
		play_baccarat_event(action)
	elif profile_id == "blackjack_table":
		play_blackjack_event(action)
	else:
		_play("button", -6.0, 1.0)


func _timing_entry(timing: Dictionary, key: String) -> Dictionary:
	return _dict(timing.get(key, {}))


func _timing_elapsed(timing: Dictionary, key: String) -> float:
	return float(_timing_entry(timing, key).get("elapsed", 999.0))


func _timing_active(timing: Dictionary, key: String) -> bool:
	return bool(_timing_entry(timing, key).get("active", false))


func _timing_active_id(timing: Dictionary, key: String) -> String:
	return str(_timing_entry(timing, key).get("active_id", ""))


func _is_known_event(event_id: String) -> bool:
	return _normalized_event_id(event_id) == event_id


func _emit_music_director_cue(cue_id: String, context: Dictionary = {}) -> bool:
	var raw_cue := cue_id.strip_edges()
	if raw_cue.is_empty():
		return false
	var normalized := _normalized_event_id(raw_cue)
	if not bool(MUSIC_DIRECTOR_CUES.get(raw_cue, false)) and not bool(MUSIC_DIRECTOR_CUES.get(normalized, false)):
		return false
	var payload := context.duplicate(true)
	payload["cue_id"] = raw_cue
	payload["normalized_event_id"] = normalized
	music_cue_requested.emit(raw_cue, payload)
	return true


func sync_slot_state(slot_state: Dictionary, elapsed: float, animation_active: bool, audio_timing: Dictionary = {}) -> void:
	if not audio_enabled or _running_headless():
		return
	var timing := audio_timing if not audio_timing.is_empty() else _dict(slot_state.get("_surface_audio_timing", {}))
	var feature_scene := _dict(slot_state.get("slot_feature_scene", {}))
	var feature_active := bool(feature_scene.get("active", false))
	var incoming_id := _active_slot_audio_id(slot_state, feature_scene, timing)
	if incoming_id.is_empty():
		_stop_reel_loop()
		_stop_one_shot_loops()
		_animation_id = ""
		_feature_scene_audio_id = ""
		_feature_music_id = ""
		_played_markers.clear()
		return
	_ensure_players()
	var profile := _slot_audio_profile(slot_state)
	var cue_stream := _slot_audio_cues(slot_state)
	var reel_stop_times := _slot_reel_stop_times(slot_state)
	var last_stop_time := float(reel_stop_times[reel_stop_times.size() - 1]) if not reel_stop_times.is_empty() else 0.0
	var bonus_start_time := float(slot_state.get("slot_bonus_start_time", last_stop_time + SLOT_POST_REEL_BONUS_DELAY))
	var spin_audio_active := animation_active or bool(timing.get("spin_active", false))
	if feature_active:
		_stop_reel_loop()
		_stop_one_shot_loops()
	if incoming_id != _animation_id:
		_animation_id = incoming_id
		_played_markers.clear()
		if spin_audio_active and not feature_active:
			var start_cue := _cue_by_phase(cue_stream, "spin_start")
			if not start_cue.is_empty():
				_trigger_cue(_cue_marker(incoming_id, start_cue), start_cue, float(profile.get("start_volume_db", 0.0)), float(profile.get("start_pitch", 1.0)))
			else:
				var start_event := str(profile.get("lever_event", "lever"))
				_play(start_event, float(profile.get("start_volume_db", 0.0)), float(profile.get("start_pitch", 1.0)))
			var loop_cue := _cue_by_phase(cue_stream, "spin_loop")
			var loop_event := _cue_id(loop_cue, str(profile.get("loop_event", "reel_loop"))) if not loop_cue.is_empty() else str(profile.get("loop_event", "reel_loop"))
			if not slot_state.get("slot_animation_plan", {}).has("nudge"):
				_start_reel_loop(loop_event, float(profile.get("loop_volume_db", -13.0)), float(profile.get("loop_pitch", 1.0)))

	var has_stop_cues := false
	for cue: Dictionary in cue_stream:
		if str(cue.get("phase", "")) != "reel_stop":
			continue
		has_stop_cues = true
		if not (elapsed >= _cue_time(cue, 0.0)):
			continue
		var marker := _cue_marker(incoming_id, cue)
		if _played_markers.has(marker):
			continue
		var reel_index := int(cue.get("reel_index", 0))
		var pitch := float(profile.get("stop_pitch", 1.0)) + float(reel_index) * float(profile.get("stop_pitch_step", -0.035))
		var volume := float(profile.get("stop_volume_db", -2.5)) + minf(0.9, float(reel_index) * 0.12)
		_trigger_cue(marker, cue, volume, pitch)
	if not has_stop_cues:
		for index in range(reel_stop_times.size()):
			var stop_time := float(reel_stop_times[index])
			var pitch := float(profile.get("stop_pitch", 1.0)) + float(index) * float(profile.get("stop_pitch_step", -0.035))
			var volume := float(profile.get("stop_volume_db", -2.5)) + minf(0.9, float(index) * 0.12)
			_trigger("reel_stop_%d" % index, elapsed >= stop_time, str(profile.get("stop_event", "reel_stop")), volume, pitch)
	var peek: Dictionary = slot_state.get("slot_animation_plan", {}).get("spring", {})
	var hold := not peek.is_empty() and elapsed >= float(peek.get("start",0))*0.001
	if elapsed >= last_stop_time or hold or not animation_active:
		_stop_reel_loop()

	if not cue_stream.is_empty():
		_sync_slot_audio_cues(incoming_id, cue_stream, elapsed, profile)

	if feature_active:
		_sync_feature_music(feature_scene, profile)
		_sync_feature_scene_cues(slot_state, profile, elapsed, timing)
		return
	if not _feature_music_id.is_empty():
		_feature_music_id = ""

	# Only slots without a cue stream use the bonus history for audio.
	if not cue_stream.is_empty():
		return
	var bonus_steps := JsonCoerceScript._dictionary_array(slot_state.get("slot_bonus_steps", []))
	if not bonus_steps.is_empty():
		_trigger("bonus_start", elapsed >= bonus_start_time, str(profile.get("bonus_start_event", "bonus_start")), -1.0, float(profile.get("bonus_pitch", 1.0)))
		for i in range(bonus_steps.size()):
			var step: Dictionary = bonus_steps[i]
			var step_time := bonus_start_time + float(i) * SLOT_BONUS_STEP_TIME + 0.28
			var event_id := str(profile.get("jackpot_step_event", "jackpot_hit")) if bool(step.get("jackpot", false)) else str(profile.get("step_event", "bumper"))
			var pitch := float(profile.get("step_pitch", 0.92)) + float(i % 4) * float(profile.get("step_pitch_delta", 0.08))
			_trigger("bonus_step_%d" % i, elapsed >= step_time, event_id, -2.0, pitch)

	var final_time := last_stop_time + 0.35
	if not bonus_steps.is_empty():
		final_time = bonus_start_time + float(bonus_steps.size()) * SLOT_BONUS_STEP_TIME + 0.22
	if animation_active and elapsed >= final_time:
		_trigger_final(slot_state, profile)


func play_slot_button(action: String = "", slot_state: Dictionary = {}) -> void:
	# The nudge result already includes a physical strike on the first frame.
	if not audio_enabled or _running_headless() or action == "slot_nudge":
		return
	_ensure_players()
	var profile := _slot_audio_profile(slot_state)
	_play(str(profile.get("button_event", "button")), -5.0, float(profile.get("button_pitch", 1.0)))


func play_slot_event(event_id: String, volume_db: float = -3.0, pitch: float = 1.0) -> void:
	if not audio_enabled or _running_headless():
		return
	if _emit_music_director_cue(event_id, {"volume_db": volume_db, "pitch": pitch}):
		return
	_ensure_players()
	_play(event_id, volume_db, pitch)


func play_money_feedback(amount: int) -> bool:
	if amount == 0 or not audio_enabled or (_running_headless() and not _debug_web_delivery_active):
		return false
	for bus_name in ["Master", SFX_BUS]:
		var bus := AudioServer.get_bus_index(bus_name)
		if bus >= 0 and (AudioServer.is_bus_mute(bus) or AudioServer.get_bus_volume_db(bus) <= -60.0):
			return false
	var now := Time.get_ticks_msec()
	if now - _last_money_feedback_msec < MONEY_FEEDBACK_INTERVAL_MSEC or now - _last_existing_money_cue_msec < MONEY_FEEDBACK_INTERVAL_MSEC:
		return false
	_last_money_feedback_msec = now
	var profile := money_feedback_audio_profile(amount)
	_ensure_players()
	_play(str(profile.get("event_id", "")), float(profile.get("volume_db", -18.0)), float(profile.get("pitch", 1.0)), "wallet_feedback", 1)
	return true


func money_feedback_audio_profile(amount: int) -> Dictionary:
	if amount == 0:
		return {}
	return {
		"event_id": "payout" if amount > 0 else "coin_pusher_chirp",
		"volume_db": -18.0 if amount > 0 else -20.0,
		"pitch": 1.0 if amount > 0 else 0.72,
		"max_voices": 1,
	}


func play_heat_gain(applied_amount: int) -> void:
	if applied_amount <= 0 or not audio_enabled or _running_headless():
		return
	if not _stream_cache.has("heat_gain") and _start_native_heat_gain_prewarm():
		_pending_heat_gain_cues.append(applied_amount)
		return
	var profile := heat_gain_audio_profile(applied_amount)
	_ensure_players()
	_play("heat_gain", float(profile.get("volume_db", -15.0)), float(profile.get("pitch", 1.0)))


func _start_native_heat_gain_prewarm() -> bool:
	if OS.get_name() != "Windows" or not is_inside_tree() or _stream_cache.has("heat_gain"):
		return false
	if _heat_gain_prewarm_thread != null:
		return true
	var seconds := _event_seconds("heat_gain")
	var rate := _event_sample_rate("heat_gain")
	var frames := maxi(1, int(seconds * float(rate)))
	var worker := Thread.new()
	if worker.start(_synthesize_event_pcm.bind("heat_gain", seconds, rate, frames), Thread.PRIORITY_LOW) != OK:
		return false
	_heat_gain_prewarm_thread = worker
	_remove_from_prewarm_queue("heat_gain")
	if _prewarm_active_event_id == "heat_gain":
		_clear_prewarm_event()
	set_process(true)
	return true


func _poll_native_heat_gain_prewarm() -> void:
	if _heat_gain_prewarm_thread == null or _heat_gain_prewarm_thread.is_alive():
		return
	var data: PackedByteArray = _heat_gain_prewarm_thread.wait_to_finish()
	_heat_gain_prewarm_thread = null
	var rate := _event_sample_rate("heat_gain")
	_stream_cache["heat_gain"] = _audio_stream_from_pcm("heat_gain", rate, int(data.size() / PCM_BYTES_PER_FRAME), data)
	var cues := _pending_heat_gain_cues
	_pending_heat_gain_cues = []
	for amount in cues:
		play_heat_gain(amount)


func heat_gain_audio_profile(applied_amount: int) -> Dictionary:
	var amount := clampi(applied_amount, 0, 100)
	var intensity := 0.0
	if amount > 0:
		intensity = pow(clampf(float(amount - 1) / 19.0, 0.0, 1.0), 0.62)
	return {
		"event_id": "heat_gain",
		"amount": amount,
		"intensity": intensity,
		"volume_db": lerpf(-16.0, -10.5, intensity),
		"pitch": lerpf(0.92, 1.04, intensity),
		"duration_sec": _event_seconds("heat_gain"),
	}


func play_pull_tab_event(action: String = "") -> void:
	if not audio_enabled or _running_headless():
		return
	_ensure_players()
	match action:
		"pull_tab_buy", "pull_tab_buy_all", "scratch_buy":
			_play("pull_tab_click", -4.5, 1.0)
		"pull_tab_reveal_next":
			_play("paper_peel", -4.0, 1.0)
		_:
			_play("button", -6.0, 1.0)


func play_blackjack_event(action: String = "") -> void:
	if not audio_enabled or _running_headless():
		return
	_ensure_players()
	match action:
		"blackjack_deal":
			_play("blackjack_chip", -5.0, 0.92)
			_play("blackjack_card", -4.0, 1.0)
		"blackjack_hit":
			_play("blackjack_card", -3.5, 1.04)
		"blackjack_double":
			_play("blackjack_chip", -4.2, 1.08)
			_play("blackjack_card", -3.8, 0.96)
		"blackjack_split":
			_play("blackjack_chip", -4.6, 0.95)
			_play("blackjack_card", -3.8, 1.12)
		"blackjack_stand", "blackjack_surrender":
			_play("blackjack_felt", -5.0, 1.0)
		"blackjack_side_bet", "blackjack_chip", "surface_stake_up", "surface_stake_down", "surface_stake_max", "blackjack_clear_bet", "blackjack_max_bet":
			_play("blackjack_chip", -4.5, 1.0)
		"blackjack_peek":
			_play("blackjack_peek", -5.0, 0.96)
		"blackjack_count", "blackjack_count_toggle":
			_play("blackjack_count", -5.0, 1.0)
		"blackjack_count_icon":
			_play("blackjack_count", -4.8, 1.18)
		"blackjack_distraction", "blackjack_patron_cover":
			_play("blackjack_distraction", -4.8, 1.0)
		"blackjack_card":
			_play("blackjack_card", -3.8, 1.0)
		"blackjack_payout":
			_play("blackjack_payout", -3.0, 1.0)
		"blackjack_bust":
			_play("blackjack_bust", -5.2, 1.0)
		_:
			_play("button", -6.0, 1.0)


func play_roulette_event(action: String = "") -> void:
	if not audio_enabled or _running_headless():
		return
	_ensure_players()
	match action:
		"roulette_bet":
			_play("roulette_chip_place", -4.0, 0.98)
		"roulette_chip", "surface_stake_up":
			_play("roulette_chip_select", -5.0, 1.02)
		"roulette_undo", "surface_stake_down":
			_play("roulette_chip_lift", -5.2, 0.96)
		"roulette_clear":
			_play("roulette_felt_sweep", -4.0, 0.94)
		"roulette_rebet", "roulette_double", "roulette_max_bet", "surface_stake_max":
			_play("roulette_chip_stack", -3.8, 1.0)
		"roulette_spin":
			_play("roulette_dolly_tap", -4.8, 1.02)
		"roulette_read_wheel":
			_play("roulette_dolly_tap", -5.2, 0.92)
		"roulette_nudge":
			_play("roulette_dolly_tap", -3.0, 0.74)
			_play("roulette_ball_bounce", -5.5, 1.12)
		"roulette_payout":
			_play("roulette_payout", -3.0, 0.96)
		_:
			_play("button", -6.0, 0.95)


func play_baccarat_event(action: String = "") -> void:
	if not audio_enabled or _running_headless():
		return
	_ensure_players()
	match action:
		"baccarat_bet", "baccarat_chip", "baccarat_clear", "baccarat_undo", "baccarat_rebet", "baccarat_max_bet", "surface_stake_up", "surface_stake_down", "surface_stake_max":
			_play("blackjack_chip", -4.5, 1.02)
		"baccarat_deal":
			_play("blackjack_chip", -5.0, 0.95)
			_play("blackjack_card", -3.8, 0.92)
		"baccarat_payout":
			_play("blackjack_payout", -3.0, 0.98)
		_:
			_play("button", -6.0, 1.0)


# The mixer only reads timing and cue fields. Keep ticket art and other
# nested payloads in the published frame and preserve filtered indices.
func _audio_event_views(value: Variant) -> Array:
	var events: Array = []
	if value is Array:
		for event in value:
			if event is Dictionary:
				events.append(event)
	return events


func _prepare_dispense_audio(active_id: String, animation_active: bool) -> bool:
	if not audio_enabled or _running_headless():
		return false
	if active_id.is_empty():
		_animation_id = ""
		_played_markers.clear()
		return false
	_ensure_players()
	if active_id != _animation_id:
		_animation_id = active_id
		_played_markers.clear()
	return animation_active


func sync_pull_tab_dispense(surface_state: Dictionary, elapsed: float, animation_active: bool, active_id: String) -> void:
	const Spec := preload("res://scripts/games/pull_tab_machine_spec.gd")
	if not _prepare_dispense_audio(active_id, animation_active):
		return
	var events := _audio_event_views(surface_state.get("pull_tab_dispense_events"))
	for event_value in events:
		var event: Dictionary = event_value
		var key := str(event.ticket_id) if event.has("ticket_id") else str(event.get("sequence_index", events.find(event_value)))
		var marker := "pull_tab_thud_%s" % key
		var start := int(event.start_msec)
		var pitch := 0.96 + float(event.deal_index) * 0.035
		_trigger("feed_" + marker, elapsed >= start / 1000.0, "paper_peek", -12.0, pitch)
		_trigger(marker, elapsed >= (start + Spec.dispense_impact_msec(event)) / 1000.0, "pull_tab_thump", -3.5, pitch)


func sync_scratch_dispense(surface_state: Dictionary, elapsed: float, animation_active: bool, active_id: String) -> void:
	if not _prepare_dispense_audio(active_id, animation_active):
		return
	var events := _audio_event_views(surface_state.get("scratch_dispense_events"))
	for index in range(events.size()):
		var event: Dictionary = events[index]
		var key := str(event.get("ticket_id", index))
		var start := float(maxi(0, int(event.get("start_msec", index * 1500)))) / 1000.0
		var lift_arrive := float(maxi(0, int(event.get("lift_arrive_msec", 470)))) / 1000.0
		var pickup := float(maxi(0, int(event.get("pickup_msec", 650)))) / 1000.0
		var lower_start := float(maxi(0, int(event.get("lower_start_msec", 720)))) / 1000.0
		var tray_land := float(maxi(0, int(event.get("tray_land_msec", 1360)))) / 1000.0
		var pitch_step := float(int(event.get("slot", 0)) % 4) * 0.018
		_trigger("scratch_lift_%s" % key, elapsed >= start, "lever", -6.0, 0.82 + pitch_step)
		_trigger("scratch_lift_stop_%s" % key, elapsed >= start + lift_arrive, "button", -8.0, 0.88)
		_trigger("scratch_pick_%s" % key, elapsed >= start + pickup, "paper_peek", -4.8, 0.92 + pitch_step)
		_trigger("scratch_lower_%s" % key, elapsed >= start + lower_start, "nudge", -6.5, 0.78 + pitch_step)
		_trigger("scratch_tray_%s" % key, elapsed >= start + tray_land, "pull_tab_thump", -3.2, 0.94 + pitch_step)


func sync_blackjack_state(surface_state: Dictionary, deal_elapsed: float, deal_animation_active: bool, deal_active_id: String, payout_elapsed: float, payout_animation_active: bool, payout_active_id: String) -> void:
	if not audio_enabled or _running_headless():
		return
	_ensure_players()
	# Only public motions make sound. Do not inspect cards, even for pitch.
	var peek: Dictionary = surface_state.get("peek", {})
	var lift := int(peek.get("started", -1))
	var turn := int(peek.get("turned", -1))
	if lift != _blackjack_lift and lift >= 0:
		_play("paper_peel", -10, 0.85, "blackjack_table", 6)
	if turn != _blackjack_turn and turn >= 0:
		_play("blackjack_peek", -5, 1.04, "blackjack_table", 6)
	elif lift < 0 and _blackjack_lift >= 0:
		_play("blackjack_felt", -9, 1.18, "blackjack_table", 6)
	_blackjack_lift = lift
	_blackjack_turn = turn
	if deal_active_id.is_empty() or not deal_animation_active:
		_blackjack_deal_id = ""
	else:
		if deal_active_id != _blackjack_deal_id:
			_blackjack_deal_id = deal_active_id
			_clear_markers_with_prefix("blackjack_deal_")
		var events: Array = surface_state.get("deal_animation_events", [])
		for i in range(events.size()):
			var event: Dictionary = events[i]
			var age := deal_elapsed - float(event.get("delay_msec", 0)) * 0.001
			var duration := float(event.get("duration_msec", 520)) * 0.001
			var zone := str(event.get("zone", "player"))
			var flip := str(event.get("label", "")) == "hole reveal"
			var pitch := 0.92 + float(i % 5) * 0.035
			var level := -11.0 if zone == "patron" else -6.0
			if zone == "dealer":
				pitch -= 0.06
			var marker := "blackjack_deal_%d" % i
			_blackjack_contact(marker, age, "paper_peel" if flip else "blackjack_card", level, pitch)
			if flip:
				_blackjack_contact(marker + "_turn", age - duration * 0.47, "blackjack_peek", -7, 0.9)
			_blackjack_contact(marker + "_land", age - duration * 0.87, "blackjack_felt", level - 1.5, pitch + 0.06)
	if payout_active_id.is_empty() or not payout_animation_active or deal_animation_active:
		_blackjack_payout_id = ""
		return
	if payout_active_id != _blackjack_payout_id:
		_blackjack_payout_id = payout_active_id
		_clear_markers_with_prefix("blackjack_payout_")
	var result: Dictionary = surface_state.get("last_result", {})
	var delta := int(result.get("round_net_delta", result.get("bankroll_delta", 0)))
	var caught := bool(result.get("caught", false)) or int(result.get("suspicion_delta", 0)) >= 40
	var cue := "blackjack_bust" if caught or delta < 0 else "blackjack_payout" if delta > 0 else "blackjack_felt"
	_blackjack_contact("blackjack_payout_result", payout_elapsed - 0.08, cue, -4.5, 1.0)
	_blackjack_contact("blackjack_payout_slide", payout_elapsed - 0.32, "roulette_felt_sweep", -10, 1.14)
	_blackjack_contact("blackjack_payout_contact", payout_elapsed - 0.52, "roulette_chip_place", -6, 0.94)
	_blackjack_contact("blackjack_payout_stack", payout_elapsed - 0.77, "blackjack_chip", -7, 1.08 if delta > 0 else 0.9)


func _blackjack_contact(marker: String, age: float, event: String, level: float, pitch: float) -> void:
	# Suppress missed transients on resume instead of playing the entire deal at once.
	if age >= 0.0 and age < 0.16 and not _played_markers.has(marker):
		_played_markers[marker] = true
		_play(event, level, pitch, "blackjack_table", 6)


func sync_roulette_state(surface_state: Dictionary, spin_elapsed: float, spin_animation_active: bool, spin_active_id: String, payout_elapsed: float, payout_animation_active: bool, payout_active_id: String) -> void:
	if not audio_enabled or _running_headless():
		return
	_ensure_players()
	var spinning := spin_animation_active and not spin_active_id.is_empty()
	if _surface_loop_event_id == "roulette_ball_loop" and (not spinning or spin_elapsed >= RouletteAudio.LOOP_END):
		_stop_reel_loop()
	if spinning:
		var nudged := bool(surface_state.get("last_result", {}).get("nudged", false))
		var cue_id := spin_active_id + "/nudge" if nudged else spin_active_id
		if nudged and cue_id != _roulette_audio.channel:
			_roulette_audio.redirect(cue_id, surface_state, spin_elapsed)
		elif cue_id != _roulette_audio.channel:
			_roulette_audio.spin(cue_id, surface_state)
			if spin_elapsed < RouletteAudio.DROP:
				_start_reel_loop("roulette_ball_loop", -11.5, 1.0)
		_roulette_audio.advance(spin_elapsed, _play_roulette_cue)
	elif payout_animation_active and not payout_active_id.is_empty():
		if payout_active_id != _roulette_audio.channel:
			_roulette_audio.payout(payout_active_id, _dict(surface_state.get("last_result", {})))
		_roulette_audio.advance(payout_elapsed, _play_roulette_cue)
	elif not _roulette_audio.channel.is_empty():
		_roulette_audio.reset()


func _play_roulette_cue(event: String, volume: float, pitch: float) -> void:
	_play(event, volume, pitch, "roulette_table", 8)


func sync_baccarat_state(surface_state: Dictionary, deal_elapsed: float, deal_animation_active: bool, deal_active_id: String, payout_elapsed: float, payout_animation_active: bool, payout_active_id: String) -> void:
	if not audio_enabled or _running_headless():
		return
	_ensure_players()
	if deal_active_id.is_empty() or not deal_animation_active:
		_baccarat_deal_id = ""
	else:
		if deal_active_id != _baccarat_deal_id:
			_baccarat_deal_id = deal_active_id
			_clear_markers_with_prefix("baccarat_deal_")
		var events := _audio_event_views(surface_state.get("deal_animation_events"))
		for i in range(events.size()):
			var event: Dictionary = events[i]
			if str(event.get("type", "card")) != "card":
				continue
			var delay := float(maxi(0, int(event.get("delay_msec", 0)))) / 1000.0
			var zone := str(event.get("zone", ""))
			var pitch := 0.92 + float(i % 4) * 0.04
			if zone == "banker":
				pitch -= 0.035
			_trigger("baccarat_deal_%s_%d" % [deal_active_id, i], deal_elapsed >= delay, "blackjack_card", -4.0, pitch)
		_trigger("baccarat_marker_%s" % deal_active_id, deal_elapsed >= 3.55, "blackjack_felt", -4.8, 0.92)
	if payout_active_id.is_empty() or not payout_animation_active:
		_baccarat_payout_id = ""
		return
	if payout_active_id != _baccarat_payout_id:
		_baccarat_payout_id = payout_active_id
		_clear_markers_with_prefix("baccarat_payout_")
	var last_result: Dictionary = _dict(surface_state.get("last_result", {}))
	var delta := int(last_result.get("bankroll_delta", 0))
	var event_id := "blackjack_chip"
	if delta > 0:
		event_id = "blackjack_payout"
	elif delta < 0:
		event_id = "blackjack_felt"
	_trigger("baccarat_payout_%s" % payout_active_id, payout_elapsed >= 0.08, event_id, -3.0 if delta > 0 else -5.0, 1.0)


func stop_all() -> void:
	_stop_reel_loop()
	_animation_id = ""
	_feature_scene_audio_id = ""
	_feature_music_id = ""
	_blackjack_deal_id = ""
	_blackjack_payout_id = ""
	_blackjack_lift = -1
	_blackjack_turn = -1
	_roulette_audio.reset()
	_baccarat_deal_id = ""
	_baccarat_payout_id = ""
	_coin_pusher_action_id = ""
	_coin_pusher_action_observed_active = false
	_coin_pusher_audio_baseline_initialized = false
	_coin_pusher_silent_baseline_action_id = ""
	_coin_pusher_live_event_serial = -1
	_played_markers.clear()
	for player in _players:
		if player is AudioStreamPlayer:
			var audio_player := player as AudioStreamPlayer
			audio_player.stop()
			audio_player.stream = null


func preview_event_stream(event_id: String) -> AudioStreamWAV:
	return _event_stream(event_id)


func render_event_master_stream(event_id: String) -> AudioStreamWAV:
	return _synthesized_event_stream(_normalized_event_id(event_id))


func debug_soak_snapshot() -> Dictionary:
	return {
		"player_count": _players.size(),
		"has_loop_player": _loop_player != null,
		"stream_cache_size": _stream_cache.size(),
		"normalized_event_cache_size": _normalized_event_cache.size(),
		"played_marker_count": _played_markers.size(),
		"prewarm_queue_size": _prewarm_queue.size(),
		"prewarm_active": not _prewarm_active_event_id.is_empty(),
		"prewarm_active_frame_cursor": _prewarm_active_frame_cursor,
		"prewarm_active_frame_count": _prewarm_active_frame_count,
		"surface_selection_trace_size": _surface_selection_trace.size(),
		"surface_profile_count": _surface_sfx_manifest.size(),
		"surface_loop_event_id": _surface_loop_event_id,
		"surface_activity_paused": _surface_activity_paused,
		"surface_pause_transition_serial": _surface_pause_transition_serial,
		"surface_loop_phase": _loop_player.get_playback_position() if _loop_player != null and _loop_player.playing else 0.0,
		"rejected_surface_authority_calls": _rejected_surface_authority_calls,
		"web_delivery_attempts": _web_delivery_attempts,
		"web_delivery_failure_count": _web_delivery_failure_count,
		"web_loop_retry_count": _web_loop_retry_count,
		"web_fallback_count": _web_fallback_count,
		"web_dropped_cue_count": _web_dropped_cue_count,
		"audio_status": _audio_status_message,
	}


func set_surface_activity_paused(paused: bool, authority: Variant = null) -> void:
	if not _has_surface_audio_authority(authority) or _surface_activity_paused == paused:
		return
	_surface_activity_paused = paused
	_surface_pause_transition_serial += 1
	if _surface_loop_fade_tween != null and _surface_loop_fade_tween.is_valid():
		_surface_loop_fade_tween.kill()
		_surface_loop_fade_tween = null
	if WebAudioBridgeScript.available() and _web_surface_loop_active:
		WebAudioBridgeScript.set_loop_paused(WEB_SURFACE_LOOP_ID, paused)
	if _loop_player != null and _loop_player.playing:
		_loop_player.stream_paused = paused


func _active_slot_audio_id(slot_state: Dictionary, feature_scene: Dictionary, timing: Dictionary) -> String:
	var incoming_id := str(slot_state.get("slot_animation_id", timing.get("spin_active_id", "")))
	if incoming_id.strip_edges().is_empty():
		incoming_id = str(timing.get("spin_active_id", ""))
	if incoming_id.strip_edges().is_empty() and bool(feature_scene.get("active", false)):
		incoming_id = str(timing.get("feature_active_id", feature_scene.get("scene_id", feature_scene.get("mode", ""))))
		if incoming_id.strip_edges().is_empty():
			incoming_id = "feature:%s" % str(feature_scene.get("scene_id", feature_scene.get("mode", "")))
	return incoming_id


func _sync_slot_audio_cues(active_id: String, cues: Array, elapsed: float, profile: Dictionary) -> void:
	for cue: Dictionary in cues:
		var phase := str(cue.get("phase", cue.get("id", "")))
		if phase == "reel_stop" or phase == "spin_start" or phase == "spin_loop":
			continue
		if cue.has("expires_sec") and elapsed > float(cue.expires_sec):
			continue
		if not (elapsed >= _cue_time(cue, 0.0)):
			continue
		var marker := _cue_marker(active_id, cue)
		if _played_markers.has(marker):
			continue
		var default_pitch := float(profile.get("bonus_pitch", profile.get("final_pitch", 1.0)))
		var default_volume := -2.5
		if phase == "final_loss":
			default_volume = -6.0
		elif phase == "jackpot":
			default_volume = -1.0
		_trigger_cue(marker, cue, default_volume, default_pitch)


func _trigger_cue(marker: String, cue: Dictionary, volume_db: float, pitch: float) -> void:
	_trigger(marker, true, _cue_id(cue), float(cue.get("volume_db", volume_db)), float(cue.get("pitch", pitch)))


func _slot_audio_cues(slot_state: Dictionary) -> Array:
	var raw: Variant = slot_state.get("slot_audio_cues", [])
	if typeof(raw) != TYPE_ARRAY:
		return []
	var source: Array = raw as Array
	var normalization_required := false
	for entry in source:
		if typeof(entry) != TYPE_DICTIONARY:
			normalization_required = true
			break
	if not normalization_required:
		return source
	var result: Array = []
	for entry in source:
		if typeof(entry) == TYPE_DICTIONARY:
			result.append(entry)
		elif typeof(entry) == TYPE_STRING:
			var cue_id := str(entry)
			result.append({"id": cue_id, "cue_id": cue_id, "phase": cue_id, "marker": cue_id, "scene_id": "string_cue", "stage_id": cue_id})
	return result


func _cue_by_phase(cues: Array, phase: String) -> Dictionary:
	for cue in cues:
		if typeof(cue) == TYPE_DICTIONARY and str((cue as Dictionary).get("phase", "")) == phase:
			return cue as Dictionary
	return {}


func _cue_id(cue: Dictionary, fallback: String = "") -> String:
	return str(cue.get("cue_id", cue.get("id", fallback)))


func _cue_time(cue: Dictionary, fallback: float) -> float:
	return float(cue.get("time_sec", cue.get("cue_time", fallback)))


func _cue_marker(active_id: String, cue: Dictionary) -> String:
	var scene_id := str(cue.get("scene_id", "base"))
	var stage_id := str(cue.get("stage_id", cue.get("phase", "")))
	var marker := str(cue.marker) if cue.has("marker") else _cue_id(cue)
	return active_id + "|" + scene_id + "|" + stage_id + "|" + marker


func _slot_reel_stop_times(slot_state: Dictionary) -> Array:
	var raw: Variant = slot_state.get("slot_reel_stop_times", [])
	var reel_count := maxi(1, int(slot_state.get("slot_reel_count", 3)))
	if typeof(raw) == TYPE_ARRAY:
		var source: Array = raw as Array
		if source.size() == reel_count:
			var normalized := true
			for value in source:
				if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
					normalized = false
					break
			if normalized:
				return source
	var result: Array = []
	if typeof(raw) == TYPE_ARRAY:
		for value in raw as Array:
			result.append(float(value))
	while result.size() < reel_count:
		if result.is_empty():
			result.append(float(SLOT_CLASSIC_REEL_STOP_TIMES[0]))
		else:
			result.append(float(result[result.size() - 1]) + 0.42)
	if result.size() > reel_count:
		result = result.slice(0, reel_count)
	return result


func _slot_audio_profile(slot_state: Dictionary) -> Dictionary:
	var format_id := str(slot_state.get("slot_format_id", "classic_3_reel"))
	var type_id := str(slot_state.get("slot_type_id", "pinball"))
	var math_id := str(slot_state.get("slot_math_variant_id", "standard"))
	var bonus_id := str(slot_state.get("slot_bonus_variant_id", "plain"))
	var cabinet_id := str(slot_state.get("slot_cabinet_variant_id", ""))
	var cache_key := "\u001f".join([format_id, type_id, math_id, bonus_id, cabinet_id])
	if cache_key == _slot_audio_profile_cache_key and not _slot_audio_profile_cache.is_empty():
		return _slot_audio_profile_cache
	var pitch_bias := 0.0
	match math_id:
		"steady":
			pitch_bias -= 0.04
		"volatile":
			pitch_bias += 0.07
	match bonus_id:
		"jackpot_chase":
			pitch_bias += 0.04
		"skill_window":
			pitch_bias += 0.02
		"retrigger":
			pitch_bias -= 0.02
	match cabinet_id:
		"cyan_gold", "toxic_teal":
			pitch_bias += 0.025
		"hot_orange":
			pitch_bias -= 0.025
		"blacklight":
			pitch_bias += 0.045
	var profile := {
		"button_event": "button_pinball",
		"nudge_button_event": "nudge_pinball",
		"lever_event": "lever",
		"nudge_event": "nudge_pinball",
		"loop_event": "reel_loop_pinball",
		"stop_event": "reel_stop_pinball",
		"bonus_start_event": "bonus_start_pinball",
		"step_event": "bumper",
		"jackpot_step_event": "jackpot_hit",
		"payout_event": "payout",
		"bonus_total_event": "bonus_total",
		"jackpot_event": "jackpot",
		"lose_event": "lose",
		"button_pitch": 1.0 + pitch_bias,
		"nudge_button_pitch": 0.86 + pitch_bias,
		"start_pitch": 1.0 + pitch_bias,
		"loop_pitch": 1.0 + pitch_bias * 0.50,
		"stop_pitch": 1.08 + pitch_bias,
		"stop_pitch_step": -0.045,
		"step_pitch": 0.92 + pitch_bias,
		"step_pitch_delta": 0.08,
		"bonus_pitch": 1.0 + pitch_bias,
		"final_pitch": 1.0 + pitch_bias,
		"loop_volume_db": -13.0,
		"stop_volume_db": -3.0,
		"start_volume_db": 0.0,
	}
	if type_id == "buffalo":
		profile.merge({
			"button_event": "button_buffalo",
			"nudge_button_event": "nudge_buffalo",
			"lever_event": "lever_buffalo",
			"nudge_event": "nudge_buffalo",
			"loop_event": "reel_loop_buffalo",
			"stop_event": "reel_stop_buffalo",
			"bonus_start_event": "bonus_start_buffalo",
			"step_event": "bonus_step_buffalo",
			"jackpot_step_event": "jackpot_hit_buffalo",
			"bonus_total_event": "bonus_total_buffalo",
			"jackpot_event": "jackpot_buffalo",
			"button_pitch": 0.92 + pitch_bias,
			"nudge_button_pitch": 0.82 + pitch_bias,
			"loop_pitch": 0.88 + pitch_bias * 0.35,
			"stop_pitch": 0.92 + pitch_bias,
			"stop_pitch_step": 0.025,
			"step_pitch": 0.86 + pitch_bias,
			"step_pitch_delta": 0.055,
			"loop_volume_db": -12.0,
			"stop_volume_db": -2.4,
		}, true)
	if format_id == "video_feature":
		profile.merge({
			"button_event": "button_digital",
			"nudge_button_event": "nudge_digital",
			"lever_event": "lever_digital",
			"nudge_event": "nudge_digital",
			"loop_event": "reel_loop_digital",
			"stop_event": "reel_stop_digital",
			"bonus_start_event": "bonus_start_digital",
			"step_event": "bonus_step_digital" if type_id != "buffalo" else "bonus_step_buffalo",
			"jackpot_step_event": "jackpot_hit_digital" if type_id != "buffalo" else "jackpot_hit_buffalo",
			"payout_event": "payout_digital",
			"bonus_total_event": "bonus_total_digital" if type_id != "buffalo" else "bonus_total_buffalo",
			"jackpot_event": "jackpot_digital" if type_id != "buffalo" else "jackpot_buffalo",
			"button_pitch": 1.14 + pitch_bias,
			"nudge_button_pitch": 0.98 + pitch_bias,
			"loop_pitch": 1.08 + pitch_bias * 0.55,
			"stop_pitch": 1.18 + pitch_bias,
			"stop_pitch_step": -0.025,
			"step_pitch": 1.04 + pitch_bias,
			"step_pitch_delta": 0.10,
			"loop_volume_db": -14.0,
			"stop_volume_db": -3.6,
		}, true)
	elif format_id == "line_5x3":
		profile["loop_pitch"] = float(profile.get("loop_pitch", 1.0)) * 0.97
		profile["stop_pitch_step"] = float(profile.get("stop_pitch_step", -0.04)) - 0.010
		profile["bonus_pitch"] = float(profile.get("bonus_pitch", 1.0)) + 0.03
	_slot_audio_profile_cache_key = cache_key
	_slot_audio_profile_cache = profile
	return _slot_audio_profile_cache


func _trigger(marker: String, condition: bool, event_id: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not condition or bool(_played_markers.get(marker, false)):
		return
	_played_markers[marker] = true
	_play_marked_cue(marker, event_id, volume_db, pitch)


func _play_marked_cue(marker: String, event_id: String, volume_db: float, pitch: float) -> void:
	if _emit_music_director_cue(event_id, {"marker": marker, "volume_db": volume_db, "pitch": pitch}):
		return
	_play(event_id, volume_db, pitch)


func _trigger_final(slot_state: Dictionary, profile: Dictionary = {}) -> void:
	if bool(_played_markers.get("final", false)):
		return
	_played_markers["final"] = true
	var payout := int(slot_state.get("slot_payout", slot_state.get("last_payout", 0)))
	var stake_cost := maxi(1, int(slot_state.get("slot_stake_cost", slot_state.get("selected_stake", 1))))
	var bonus_total := int(slot_state.get("slot_bonus_total", 0))
	if bool(slot_state.get("slot_jackpot_won", false)):
		_play(str(profile.get("jackpot_event", "jackpot")), -1.0, float(profile.get("final_pitch", 1.0)))
	elif bonus_total > 0 or payout >= stake_cost * 4:
		_play(str(profile.get("bonus_total_event", "bonus_total")), -2.0, float(profile.get("final_pitch", 1.0)))
	elif payout > 0:
		_play(str(profile.get("payout_event", "payout")), -3.0, float(profile.get("final_pitch", 1.0)))
	else:
		_play(str(profile.get("lose_event", "lose")), -6.0, float(profile.get("final_pitch", 1.0)))


func _sync_feature_music(feature_scene: Dictionary, profile: Dictionary) -> void:
	var music: Dictionary = _dict(feature_scene.get("feature_music", {}))
	if music.is_empty() or not bool(music.get("loop", false)):
		if not _feature_music_id.is_empty():
			_feature_music_id = ""
		return
	var event_id := str(music.get("cue_id", "bonus_music_buffalo"))
	var music_id := "%s|%s" % [str(feature_scene.get("scene_id", feature_scene.get("mode", ""))), event_id]
	if music_id == _feature_music_id:
		return
	_feature_music_id = music_id
	_emit_music_director_cue(event_id, {
		"feature_scene": feature_scene.duplicate(true),
		"feature_music": music.duplicate(true),
		"profile": profile.duplicate(true),
		"volume_db": float(music.get("volume_db", profile.get("loop_volume_db", -13.0))),
		"pitch": float(music.get("pitch", profile.get("bonus_pitch", 1.0))),
	})


func _sync_feature_scene_cues(slot_state: Dictionary, profile: Dictionary, fallback_elapsed: float, audio_timing: Dictionary = {}) -> void:
	var scene := _dict(slot_state.get("slot_feature_scene", {}))
	var scene_id := str(scene.get("scene_id", scene.get("mode", "")))
	if scene_id.is_empty():
		return
	if scene_id != _feature_scene_audio_id:
		_feature_scene_audio_id = scene_id
		_clear_markers_with_prefix("feature_scene_")
	var timing := audio_timing if not audio_timing.is_empty() else _dict(slot_state.get("_surface_audio_timing", {}))
	var elapsed := float(timing.get("feature_elapsed", fallback_elapsed))
	var stages: Array = scene.get("stages", []) if typeof(scene.get("stages", [])) == TYPE_ARRAY else []
	var start_times: Array = []
	var cursor := 0.0
	for stage_value in stages:
		start_times.append(cursor)
		if typeof(stage_value) == TYPE_DICTIONARY:
			cursor += float(maxi(1, int((stage_value as Dictionary).get("duration_msec", 1)))) / 1000.0
	var cues: Variant = scene.get("audio_cues")
	if not cues is Array:
		return
	for cue in cues:
		if not cue is Dictionary:
			continue
		var marker := _cue_marker(_animation_id, cue)
		if _played_markers.has(marker):
			continue
		var stage_index := int(cue.get("stage_index", 0))
		var cue_time := 0.0
		if cue.has("time_sec") or cue.has("cue_time"):
			cue_time = _cue_time(cue, 0.0)
		elif stage_index >= 0 and stage_index < start_times.size():
			cue_time = float(start_times[stage_index])
		var cue_id := str(cue.get("cue_id", cue.get("id", "")))
		var pitch := float(profile.get("bonus_pitch", 1.0)) + float(maxi(0, stage_index % 4)) * 0.035
		var volume_db := float(cue.get("volume_db", -2.5))
		_trigger(marker, elapsed >= cue_time, cue_id, volume_db, pitch)


func _start_reel_loop(event_id: String = "reel_loop", volume_db: float = -13.0, pitch: float = 1.0) -> void:
	_surface_loop_event_id = _normalized_event_id(event_id)
	var stream := _event_stream(event_id)
	if _web_audio_delivery_available():
		_web_delivery_attempts += 1
		if _deliver_web_stream(stream, "sfx:%s" % _normalized_event_id(event_id), volume_db, pitch, WEB_SURFACE_LOOP_ID, true):
			_web_surface_loop_active = true
			_pending_web_loop_retry = {}
			_web_loop_retry_count = 0
			return
		_record_web_delivery_failure()
		_pending_web_loop_retry = {"stream": stream, "stream_id": "sfx:%s" % _normalized_event_id(event_id), "volume_db": volume_db, "pitch": pitch}
		_web_loop_retry_count = 0
		if is_inside_tree() and not _debug_web_delivery_active:
			call_deferred("_retry_pending_web_surface_loop")
		# Avoid accumulating streamed voices in the Web worklet.
		return
	if _loop_player == null:
		if not _pending_web_loop_retry.is_empty():
			_web_dropped_cue_count += 1
		return
	if not _pending_web_loop_retry.is_empty():
		_web_fallback_count += 1
	_loop_player.stream = stream
	_loop_player.volume_db = volume_db
	_loop_player.pitch_scale = pitch
	if _loop_player.is_inside_tree():
		_loop_player.play()


func _stop_reel_loop() -> void:
	if _surface_loop_fade_tween != null and _surface_loop_fade_tween.is_valid():
		_surface_loop_fade_tween.kill()
	_surface_loop_fade_tween = null
	if WebAudioBridgeScript.available() and _web_surface_loop_active:
		WebAudioBridgeScript.stop_loop(WEB_SURFACE_LOOP_ID)
	_web_surface_loop_active = false
	if _loop_player != null:
		if _loop_player.playing:
			_loop_player.stop()
		_loop_player.stream = null
	_surface_loop_event_id = ""
	_pending_web_loop_retry = {}
	_web_loop_retry_count = 0


func _stop_one_shot_loops() -> void:
	for player in _players:
		if not (player is AudioStreamPlayer):
			continue
		var audio_player := player as AudioStreamPlayer
		if not audio_player.playing or not (audio_player.stream is AudioStreamWAV):
			continue
		var wav := audio_player.stream as AudioStreamWAV
		if wav.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			audio_player.stop()


func _play(event_id: String, volume_db: float = 0.0, pitch: float = 1.0, profile_id: String = "", max_voices: int = ONE_SHOT_PLAYER_COUNT) -> void:
	if profile_id != "wallet_feedback" and event_id in ["payout", "payout_digital", "blackjack_payout", "roulette_payout", "video_poker_win", "ticket_win", "lose"]:
		var now := Time.get_ticks_msec()
		if now - _last_money_feedback_msec < MONEY_FEEDBACK_INTERVAL_MSEC:
			return  # The wallet already played this cue.
		_last_existing_money_cue_msec = now
	_remove_from_prewarm_queue(_normalized_event_id(event_id))
	var stream := _event_stream(event_id)
	if _web_audio_delivery_available():
		_web_delivery_attempts += 1
		if _deliver_web_stream(stream, "sfx:%s" % _normalized_event_id(event_id), volume_db, pitch, "", false, profile_id, max_voices):
			return
		_record_web_delivery_failure()
		_web_dropped_cue_count += 1
		return
	var player := _next_player(profile_id, max_voices)
	if player == null:
		_web_dropped_cue_count += 1
		return
	if _web_audio_delivery_available():
		_web_fallback_count += 1
	player.stop()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	_surface_voice_serial += 1
	player.set_meta("surface_profile_id", profile_id)
	player.set_meta("surface_voice_serial", _surface_voice_serial)
	player.play()


func _web_audio_delivery_available() -> bool:
	return _debug_web_delivery_active or WebAudioBridgeScript.available()


func _deliver_web_stream(stream: AudioStream, stream_id: String, volume_db: float, pitch: float, loop_id: String, force_loop: bool, profile_id: String = "", max_voices: int = ONE_SHOT_PLAYER_COUNT) -> bool:
	if _debug_web_delivery_active:
		if _debug_web_delivery_results.is_empty():
			return false
		return bool(_debug_web_delivery_results.pop_front())
	return WebAudioBridgeScript.play_stream(stream, stream_id, volume_db, pitch, loop_id, force_loop, profile_id, max_voices)


func _retry_pending_web_surface_loop() -> void:
	if _pending_web_loop_retry.is_empty() or _web_surface_loop_active:
		return
	_web_loop_retry_count += 1
	_web_delivery_attempts += 1
	var request := _pending_web_loop_retry
	if _deliver_web_stream(request.get("stream") as AudioStream, str(request.get("stream_id", "")), float(request.get("volume_db", -13.0)), float(request.get("pitch", 1.0)), WEB_SURFACE_LOOP_ID, true):
		_web_surface_loop_active = true
		_pending_web_loop_retry = {}
		if _loop_player != null and _loop_player.playing:
			_loop_player.stop()
		if _loop_player != null:
			_loop_player.stream = null
		return
	_record_web_delivery_failure()
	if _web_loop_retry_count < WEB_LOOP_RETRY_LIMIT:
		if is_inside_tree() and not _debug_web_delivery_active:
			call_deferred("_retry_pending_web_surface_loop")
		return
	_pending_web_loop_retry = {}
	_web_dropped_cue_count += 1
	_publish_audio_unavailable_status()


func _record_web_delivery_failure() -> void:
	_web_delivery_failure_count += 1
	if _web_delivery_failure_count >= WEB_FAILURE_WARNING_THRESHOLD:
		_publish_audio_unavailable_status()


func _publish_audio_unavailable_status() -> void:
	var message := "Audio unavailable. Gameplay will continue; check browser audio permissions or reload."
	if _audio_status_message == message:
		return
	_audio_status_message = message
	audio_status_changed.emit(message)


func _next_player(profile_id: String = "", max_voices: int = ONE_SHOT_PLAYER_COUNT) -> AudioStreamPlayer:
	_ensure_players()
	var first_idle: AudioStreamPlayer = null
	var oldest: AudioStreamPlayer = null
	var oldest_matching: AudioStreamPlayer = null
	var oldest_serial := 0
	var matching_serial := 0
	var active_count := 0
	var matching_count := 0
	# Scan in slot order so equal serials keep the lower slot.
	for player_value in _players:
		if not (player_value is AudioStreamPlayer):
			continue
		var player := player_value as AudioStreamPlayer
		if not player.playing:
			if first_idle == null:
				first_idle = player
			continue
		active_count += 1
		var serial := int(player.get_meta("surface_voice_serial", 0))
		if oldest == null or serial < oldest_serial:
			oldest = player
			oldest_serial = serial
		if not profile_id.is_empty() and str(player.get_meta("surface_profile_id", "")) == profile_id:
			matching_count += 1
			if oldest_matching == null or serial < matching_serial:
				oldest_matching = player
				matching_serial = serial
	if matching_count >= clampi(max_voices, 1, ONE_SHOT_PLAYER_COUNT):
		return oldest_matching
	return first_idle if active_count < ONE_SHOT_PLAYER_COUNT else oldest


func _ensure_players() -> void:
	if _loop_player != null:
		return
	for _i in range(ONE_SHOT_PLAYER_COUNT):
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_players.append(player)
	_loop_player = AudioStreamPlayer.new()
	_loop_player.bus = SFX_BUS
	add_child(_loop_player)


func _begin_incremental_prewarm() -> void:
	if _running_headless():
		return
	if _prewarm_started:
		return
	_prewarm_started = true
	_prewarm_queue.clear()
	if _prewarm_event_override.is_empty():
		if OS.has_feature("web"):
			for event_id in WEB_CRITICAL_PREWARM_EVENTS:
				_queue_prewarm_event(str(event_id))
		else:
			for event_id in BLACKJACK_PREWARM_EVENTS:
				_queue_prewarm_event(str(event_id))
			for event_id in ROULETTE_PREWARM_EVENTS:
				_queue_prewarm_event(str(event_id))
			for event_id in ENVIRONMENT_PREWARM_EVENTS:
				_queue_prewarm_event(str(event_id))
			for event_id in COIN_PUSHER_PREWARM_EVENTS:
				_queue_prewarm_event(str(event_id))
	else:
		for event_id in _prewarm_event_override:
			_queue_prewarm_event(str(event_id))
	if not _prewarm_queue.is_empty():
		set_process(true)


func _process_prewarm_chunk() -> void:
	if OS.has_feature("web") and _prewarm_active_event_id.is_empty():
		while not _prewarm_queue.is_empty():
			var delivery_event_id := str(_prewarm_queue.pop_front())
			if _stream_cache.has(delivery_event_id):
				continue
			if RECORDING_PATHS.has(delivery_event_id):
				WebAudioBridgeScript.prepare_pcm_stream_for_bridge(_recorded_stream(delivery_event_id))
				return
			var delivery_stream := _web_delivery_event_stream(delivery_event_id)
			if delivery_stream != null:
				_stream_cache[delivery_event_id] = delivery_stream
			elif WEB_PROCEDURAL_DELIVERY_EVENT_IDS.has(delivery_event_id):
				_begin_prewarm_event(delivery_event_id)
				break
			return
		if _prewarm_active_event_id.is_empty():
			set_process(false)
			return
	if _prewarm_active_event_id.is_empty():
		while not _prewarm_queue.is_empty():
			var event_id := str(_prewarm_queue.pop_front())
			if _stream_cache.has(event_id):
				continue
			if RECORDING_PATHS.has(event_id):
				_recorded_stream(event_id)
				return
			if _has_native_event_master(event_id):
				var native_stream := _native_delivery_event_stream(event_id)
				if native_stream != null:
					_stream_cache[event_id] = native_stream
					return
			_begin_prewarm_event(event_id)
			break
	if _prewarm_active_event_id.is_empty():
		set_process(false)
		return
	var started_usec := Time.get_ticks_usec()
	var web_prewarm := OS.has_feature("web")
	var chunk_limit := mini(
		_prewarm_active_frame_cursor + WEB_PREWARM_SAMPLES_PER_FRAME,
		_prewarm_active_frame_count
	) if web_prewarm else _prewarm_active_frame_count
	var sample := Samples.event_sampler(_prewarm_active_event_id)
	while _prewarm_active_frame_cursor < chunk_limit:
		var frame := _prewarm_active_frame_cursor
		var t := float(frame) / float(_prewarm_active_sample_rate)
		AudioDeliveryScript.write_pcm_sample(
			_prewarm_active_data,
			frame * PCM_BYTES_PER_FRAME,
			_soft_limit(sample.call(t, frame, _prewarm_active_seconds))
		)
		_prewarm_active_frame_cursor += 1
		if (
			not web_prewarm
			and _prewarm_active_frame_cursor % NATIVE_PREWARM_TIME_CHECK_INTERVAL == 0
			and Time.get_ticks_usec() - started_usec >= NATIVE_PREWARM_BUDGET_USEC
		):
			break
	if _prewarm_active_frame_cursor < _prewarm_active_frame_count:
		return
	var completed_stream := _audio_stream_from_pcm(
		_prewarm_active_event_id,
		_prewarm_active_sample_rate,
		_prewarm_active_frame_count,
		_prewarm_active_data
	)
	if web_prewarm:
		WebAudioBridgeScript.prepare_pcm_stream_for_bridge(completed_stream)
	_stream_cache[_prewarm_active_event_id] = completed_stream
	_clear_prewarm_event()


func _begin_prewarm_event(event_id: String) -> void:
	_prewarm_active_event_id = _normalized_event_id(event_id)
	_prewarm_active_seconds = _event_seconds(_prewarm_active_event_id)
	_prewarm_active_sample_rate = _event_sample_rate(_prewarm_active_event_id)
	_prewarm_active_frame_count = maxi(1, int(_prewarm_active_seconds * float(_prewarm_active_sample_rate)))
	_prewarm_active_frame_cursor = 0
	_prewarm_active_data = PackedByteArray()
	_prewarm_active_data.resize(_prewarm_active_frame_count * PCM_BYTES_PER_FRAME)


func _clear_prewarm_event() -> void:
	_prewarm_active_event_id = ""
	_prewarm_active_seconds = 0.0
	_prewarm_active_sample_rate = 0
	_prewarm_active_frame_count = 0
	_prewarm_active_frame_cursor = 0
	_prewarm_active_data = PackedByteArray()


func _queue_prewarm_event(event_id: String) -> void:
	var normalized := _normalized_event_id(event_id)
	if _stream_cache.has(normalized) or _prewarm_queue.has(normalized) \
			or (normalized == "heat_gain" and _heat_gain_prewarm_thread != null):
		return
	_prewarm_queue.append(normalized)
	if _prewarm_started and not _running_headless():
		set_process(true)


func _remove_from_prewarm_queue(event_id: String) -> void:
	if _prewarm_queue.is_empty():
		return
	var index := _prewarm_queue.find(_normalized_event_id(event_id))
	if index >= 0:
		_prewarm_queue.remove_at(index)


func _has_native_event_master(event_id: String) -> bool:
	return not OS.has_feature("web") and (
		NATIVE_SLOT_DELIVERY_EVENTS.has(AudioDeliveryScript.master_id(event_id)) or ROULETTE_PREWARM_EVENTS.has(event_id)
	)


func _recorded_stream(event_id: String) -> AudioStreamWAV:
	if not _stream_cache.has(event_id):
		_stream_cache[event_id] = load(RECORDING_PATHS[event_id]) as AudioStreamWAV
	return _stream_cache[event_id]


func _event_stream(event_id: String) -> AudioStreamWAV:
	if RECORDING_PATHS.has(event_id):
		var felt := _recorded_stream(event_id)
		if OS.has_feature("web"):
			WebAudioBridgeScript.prepare_pcm_stream_for_bridge(felt)
		return felt
	var normalized := _normalized_event_id(event_id)
	if _stream_cache.has(normalized):
		return _stream_cache[normalized]
	if _has_native_event_master(normalized):
		var native_delivery_stream := _native_delivery_event_stream(normalized)
		if native_delivery_stream != null:
			_stream_cache[normalized] = native_delivery_stream
			return native_delivery_stream
	if OS.has_feature("web"):
		var delivery_stream := _web_delivery_event_stream(normalized)
		if delivery_stream != null:
			_stream_cache[normalized] = delivery_stream
			return delivery_stream
	var synthesized := _synthesized_event_stream(normalized)
	if OS.has_feature("web"):
		WebAudioBridgeScript.prepare_pcm_stream_for_bridge(synthesized)
	_stream_cache[normalized] = synthesized
	return synthesized


func _synthesized_event_stream(normalized: String) -> AudioStreamWAV:
	var data := PackedByteArray()
	var first_frame := 0
	if normalized == _prewarm_active_event_id:
		# The cue was requested mid-prewarm. Take its buffer before clearing
		# the cursor and finish only the samples that are still missing.
		data = _prewarm_active_data
		first_frame = _prewarm_active_frame_cursor
		_clear_prewarm_event()
	var seconds := _event_seconds(normalized)
	var sample_rate := _event_sample_rate(normalized)
	var frames := maxi(1, int(seconds * float(sample_rate)))
	data = _synthesize_event_pcm(normalized, seconds, sample_rate, frames, data, first_frame)
	return _audio_stream_from_pcm(normalized, sample_rate, frames, data)


func _synthesize_event_pcm(event_id: String, seconds: float, sample_rate: int, frames: int, data := PackedByteArray(), first_frame := 0) -> PackedByteArray:
	data.resize(frames * PCM_BYTES_PER_FRAME)
	var sample := Samples.event_sampler(event_id)
	for i in range(first_frame, frames):
		var t := float(i) / float(sample_rate)
		AudioDeliveryScript.write_pcm_sample(data, i * PCM_BYTES_PER_FRAME, _soft_limit(sample.call(t, i, seconds)))
	return data


func _native_delivery_event_stream(event_id: String) -> AudioStreamWAV:
	return AudioDeliveryScript.load_native(event_id)


func _web_delivery_event_stream(event_id: String) -> AudioStreamWAV:
	# Keep the original 16-bit samples and the same bridge payload as synthesis.
	if event_id in ["coin_flood", "coin_flood_big"] or CRT_PREWARM_EVENTS.has(event_id):
		var stream := _native_delivery_event_stream(event_id)
		if stream != null:
			WebAudioBridgeScript.prepare_pcm_stream_for_bridge(stream)
		return stream
	return AudioDeliveryScript.load_web(event_id)


func _audio_stream_from_pcm(event_id: String, sample_rate: int, frames: int, data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if event_id.begins_with("reel_loop") or event_id in ["roulette_ball_loop", "scratch_paper_foley_loop", "coin_pusher_motor"] else AudioStreamWAV.LOOP_DISABLED
	stream.loop_begin = 0
	stream.loop_end = frames
	return stream


func _event_sample_rate(event_id: String) -> int:
	if event_id in ["phone_call", "phone_out_of_service"]:
		return TELEPHONE_SAMPLE_RATE
	return SAMPLE_RATE


func _surface_sfx_profile(profile_id: String) -> Dictionary:
	if _surface_sfx_manifest.is_empty():
		_surface_sfx_manifest = SurfaceSfxManifestScript.profile_map()
	return SurfaceSfxManifestScript.resolve_profile(profile_id, _surface_sfx_manifest)


func _resolve_manifest_surface_event(profile_id: String, event_class: String, context: Dictionary, surface_state: Dictionary) -> Dictionary:
	if profile_id.is_empty():
		return {}
	var profile := _surface_sfx_profile(profile_id)
	if profile.is_empty():
		push_error("Unknown surface SFX profile: %s" % profile_id)
		return {}
	var classes := _dict(profile.get("event_classes", {}))
	if not classes.has(event_class):
		push_error("Unknown surface SFX event class %s for profile %s" % [event_class, profile_id])
		return {}
	var occurrence_key := "%s|%s" % [profile_id, event_class]
	var occurrence := int(context.get("occurrence", _surface_cue_occurrences.get(occurrence_key, 0)))
	var audio := _dict(surface_state.get("surface_audio", {}))
	var selection_seed := int(context.get("selection_seed", audio.get("selection_seed", surface_state.get("seed_value", 1))))
	var selected := SurfaceSfxManifestScript.select_profile_event(
		profile,
		profile_id,
		event_class,
		selection_seed,
		occurrence,
		int(_surface_last_variation_step.get(occurrence_key, -1))
	)
	if selected.is_empty():
		return {}
	_surface_cue_occurrences[occurrence_key] = occurrence + 1
	_surface_last_variation_step[occurrence_key] = int(selected.get("variation_step", -1))
	var trace_entry := selected.duplicate(true)
	trace_entry["authority_token"] = str(context.get("authority_token", context.get("action", event_class)))
	trace_entry["boundary"] = str(context.get("boundary", "action"))
	_surface_selection_trace.append(trace_entry)
	if _surface_selection_trace.size() > 256:
		_surface_selection_trace.pop_front()
	return selected


func _normalized_event_id(event_id: String) -> String:
	var cached: Variant = _normalized_event_cache.get(event_id)
	if typeof(cached) == TYPE_STRING:
		return str(cached)
	var normalized := _normalized_event_id_uncached(event_id)
	if _normalized_event_cache.size() > 512:
		_normalized_event_cache.clear()
	_normalized_event_cache[event_id] = normalized
	return normalized


func _normalized_event_id_uncached(event_id: String) -> String:
	var family_event := event_id.strip_edges()
	if family_event.begins_with("classic_pinball_mechanical_"):
		return _normalized_family_event(family_event, "pinball", "pinball", "payout")
	if family_event.begins_with("pinball_5x3_arcade_") or family_event.begins_with("video_pinball_table_"):
		return _normalized_family_event(family_event, "digital", "digital", "payout_digital")
	if family_event.begins_with("classic_buffalo_heritage_"):
		return _normalized_family_event(family_event, "buffalo", "buffalo", "payout")
	if family_event.begins_with("buffalo_5x4_stampede_gold_"):
		return _normalized_family_event(family_event, "buffalo", "buffalo", "payout_digital")
	if family_event.begins_with("video_buffalo_hold_spin_wheel_"):
		return _normalized_family_event(family_event, "digital", "buffalo", "payout_digital")
	if RECORDING_PATHS.has(family_event) or CRT_PREWARM_EVENTS.has(family_event) or CheatSfx.SECONDS.has(family_event):
		return family_event
	if family_event == "drink_consumed" or family_event in ["phone_call", "phone_out_of_service"] or family_event == "heat_gain":
		return family_event
	if family_event == "alarm_chirp":
		return "heat_gain"
	if family_event == "scratch_paper_foley_loop" or family_event == "scratch_box_pop":
		return family_event
	if EVENT_SECONDS.has(family_event):
		return event_id
	match family_event:
		"dice_cup_shake":
			return "nudge"
		"chip_offer", "cash_bar":
			return "blackjack_chip"
		"dice_throw", "dice_table_contact", "dice_curb":
			return "coin_pusher_coin_metal"
		"dice_settle", "street_game":
			return "coin_pusher_tray"
		"dealer_call", "crowd_swell":
			return "bonus_total"
		"crowd_drop", "silent_alley":
			return "blackjack_felt"
		"shoe_slide", "card_squeeze", "ticket_rattle", "evidence_bag":
			return "paper_peel"
		"dealer_procedure", "appraisal_stamp", "record_stamp", "lotto_counter":
			return "pull_tab_thump"
		"breaker_snap", "scanner_beep", "shop_bell":
			return "button"
		"crate_latch", "shutter_scrape":
			return "coin_pusher_ledge_tip"
		"estate_floor":
			return "coin_pusher_slide"
		"police_radio", "sightline_tension":
			return "heat_gain"
		"slot_reel_spin_loop":
			return "reel_loop"
		"slot_bonus_transition":
			return "bonus_start"
		"slot_tease_slow_roll":
			return "reel_stop_digital"
		"slot_tease_resolve", "slot_returned_soft", "slot_true_win_countup":
			return "payout"
		"slot_jackpot_escalation":
			return "jackpot"
		"pinball_plunger", "pinball_plunger_charge", "pinball_feature_intro", "pinball_bonus_trigger":
			return "bonus_start_pinball"
		"pinball_flipper", "pinball_cup_hit", "pinball_shot_counter", "pinball_lane_lit", "pinball_history_tick", "pinball_peg_tick", "pinball_bumper_pop", "pinball_target_hit", "pinball_gate_chime":
			return "bumper"
		"pinball_award", "pinball_good_hit", "pinball_money":
			return "pinball_money_ding"
		"pinball_launcher_fire", "pinball_multiball":
			return "bonus_start_pinball"
		"pinball_tilt", "pinball_drain":
			return "nudge_pinball"
		"pinball_jackpot_lane", "pinball_super_jackpot":
			return "jackpot_hit"
		"buffalo_start_feature", "buffalo_bonus_trigger", "buffalo_free_games_intro", "buffalo_hold_spin_intro", "buffalo_meter_feature", "buffalo_gateway_wheel_spin":
			return "bonus_start_buffalo"
		"buffalo_cash_lock", "buffalo_stampede_step", "buffalo_feature_advance", "buffalo_quick_advance":
			return "bonus_step_buffalo"
		"buffalo_retrigger", "buffalo_spin_reset", "buffalo_gateway_choice_reveal":
			return "bonus_total_buffalo"
		"buffalo_gateway_jackpot_boost", "buffalo_grand_escalation":
			return "jackpot_buffalo"
		_:
			return "button"


func _normalized_family_event(event_id: String, reels: String, bonus: String, payout: String) -> String:
	if event_id.ends_with("_feature_transition"):
		return "bonus_start_" + bonus
	if event_id.ends_with("_spin_start"):
		return "lever" if reels == "pinball" else "lever_" + reels
	if event_id.ends_with("_spin_loop"):
		return "reel_loop_" + reels
	if event_id.ends_with("_reel_stop") or event_id.ends_with("_near_miss"):
		return "reel_stop_" + reels
	if event_id.ends_with("_true_win"):
		return "bonus_total" if bonus == "pinball" else "bonus_total_" + bonus
	if event_id.ends_with("_returned"):
		return payout
	if event_id.ends_with("_jackpot"):
		return "jackpot" if bonus == "pinball" else "jackpot_" + bonus
	if event_id.ends_with("_loss"):
		return "lose"
	return "button"


func _event_seconds(event_id: String) -> float:
	return float(EVENT_SECONDS.get(event_id, CheatSfx.SECONDS.get(event_id, 0.12)))


func _clear_markers_with_prefix(prefix: String) -> void:
	for marker in _played_markers.keys():
		if str(marker).begins_with(prefix):
			_played_markers.erase(marker)


func _soft_limit(value: float) -> float:
	var amount := absf(value)
	if amount <= 0.72:
		return value
	return value / (1.0 + (amount - 0.72) * 0.80)


func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _running_headless() -> bool:
	return DisplayServer.get_name().to_lower() == "headless"
