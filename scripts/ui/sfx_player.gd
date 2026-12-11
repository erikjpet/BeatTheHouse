class_name SfxPlayer
extends Node

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

const WebAudioBridgeScript := preload("res://scripts/ui/web_audio_bridge.gd")
const SurfaceSfxManifestScript := preload("res://scripts/core/surface_sfx_manifest.gd")

# Central procedural SFX router for game surfaces and environment UI.
#
# The rest of the app should call the generic play/sync methods below and pass
# cue ids from surface_audio specs. To redesign or add sounds later, keep the
# app-facing cue ids stable and update this file's cue routes, event aliases, or
# procedural samples in one place.

signal music_cue_requested(cue_id: String, context: Dictionary)
signal audio_status_changed(message: String)

const SFX_BUS := "SFX"
const MONEY_FEEDBACK_INTERVAL_MSEC := 780
static var _last_money_feedback_msec := -1000
static var _last_existing_money_cue_msec := -1000
const SAMPLE_RATE := 22050
const TELEPHONE_SAMPLE_RATE := 4000
const WEB_DELIVERY_ROOT := "res://assets/audio/sfx_web"
const CRAPS_FELT_STREAMS := {
	"craps_felt_release": preload("res://assets/audio/craps/release.wav"),
	"craps_felt_rail": preload("res://assets/audio/craps/rail.wav"),
	"craps_felt_felt": preload("res://assets/audio/craps/felt.wav"),
	"craps_felt_rest": preload("res://assets/audio/craps/rest.wav"),
	"craps_felt_chips": preload("res://assets/audio/craps/chips.wav"),
	"craps_felt_collect": preload("res://assets/audio/craps/collect.wav"),
	"craps_felt_payout": preload("res://assets/audio/craps/payout.wav"),
	"craps_felt_switch": preload("res://assets/audio/craps/switch.wav"),
}
const NATIVE_DELIVERY_ROOT := "res://assets/audio/sfx_native"
const PCM_BYTES_PER_FRAME := 2
const SLOT_CLASSIC_REEL_STOP_TIMES := [1.05, 1.55, 2.15]
const SLOT_POST_REEL_BONUS_DELAY := 0.40
const SLOT_BONUS_STEP_TIME := 0.72
const ONE_SHOT_PLAYER_COUNT := 10
const WEB_SURFACE_LOOP_ID := "sfx:surface_loop"
const WEB_LOOP_RETRY_LIMIT := 2
const WEB_FAILURE_WARNING_THRESHOLD := 3
const CRT_PREWARM_EVENTS := ["crt_move", "crt_select"]
# WEB_DELIVERY_EVENT_IDS lists the on-disk .bthsfx bank. These tiny
# original cues instead deliver cached, pre-encoded shared procedural PCM.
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
	"button", "button_pinball", "button_buffalo", "button_digital",
	"drink_consumed", "phone_call", "phone_out_of_service", "heat_gain", "scratch_paper_foley_loop", "scratch_box_pop",
	"lever", "lever_buffalo", "lever_digital", "nudge", "nudge_pinball", "nudge_buffalo", "nudge_digital",
	"reel_loop", "reel_loop_pinball", "reel_loop_buffalo", "reel_loop_digital",
	"reel_stop", "reel_stop_pinball", "reel_stop_buffalo", "reel_stop_digital",
	"gold_coin_tease", "double_gold_coin_tease",
	"bonus_start", "bonus_start_pinball", "bonus_start_buffalo", "bonus_start_digital",
	"bumper", "pinball_money_ding", "bonus_step_buffalo", "bonus_step_digital",
	"jackpot_hit", "jackpot_hit_buffalo", "jackpot_hit_digital", "payout", "payout_digital",
	"bonus_total", "bonus_total_buffalo", "bonus_total_digital", "jackpot", "jackpot_buffalo", "jackpot_digital", "lose",
	"pull_tab_click", "pull_tab_thump", "paper_peek", "paper_peel",
	"blackjack_card", "blackjack_chip", "blackjack_felt", "blackjack_payout", "blackjack_bust", "blackjack_peek", "blackjack_count", "blackjack_distraction",
	"video_poker_button", "video_poker_deal", "video_poker_hold", "video_poker_draw", "video_poker_cheat", "video_poker_cheat_beat", "video_poker_double", "video_poker_win",
	"roulette_chip_select", "roulette_chip_place", "roulette_chip_lift", "roulette_chip_stack", "roulette_chip_sweep", "roulette_rotor_launch",
	"roulette_ball_loop", "roulette_ball_rim_tick", "roulette_ball_roll", "roulette_ball_drop", "roulette_ball_scatter", "roulette_ball_bounce", "roulette_ball_pocket", "roulette_dolly_tap", "roulette_payout",
	"coin_pusher_motor", "coin_pusher_coin_metal", "coin_pusher_coin_stack", "coin_pusher_slide", "coin_pusher_fall", "coin_pusher_topple", "coin_pusher_ledge_tip", "coin_pusher_tray", "coin_pusher_gutter", "coin_pusher_shake", "coin_pusher_tell_rock", "coin_pusher_chirp", "coin_pusher_alarm",
]
const NATIVE_SLOT_DELIVERY_EVENTS := {
	"button": true, "button_pinball": true, "button_buffalo": true, "button_digital": true,
	"lever": true, "lever_buffalo": true, "lever_digital": true,
	"nudge": true, "nudge_pinball": true, "nudge_buffalo": true, "nudge_digital": true,
	"reel_loop": true, "reel_loop_pinball": true, "reel_loop_buffalo": true, "reel_loop_digital": true,
	"reel_stop": true, "reel_stop_pinball": true, "reel_stop_buffalo": true, "reel_stop_digital": true,
	"gold_coin_tease": true, "double_gold_coin_tease": true,
	"bonus_start": true, "bonus_start_pinball": true, "bonus_start_buffalo": true, "bonus_start_digital": true,
	"bumper": true, "pinball_money_ding": true, "bonus_step_buffalo": true, "bonus_step_digital": true,
	"jackpot_hit": true, "jackpot_hit_buffalo": true, "jackpot_hit_digital": true,
	"payout": true, "payout_digital": true,
	"bonus_total": true, "bonus_total_buffalo": true, "bonus_total_digital": true,
	"jackpot": true, "jackpot_buffalo": true, "jackpot_digital": true,
	"lose": true,
	# These cabinet sounds use the same native PCM master bank as Slots.
	"coin_pusher_coin_metal": true, "coin_pusher_tray": true, "coin_pusher_chirp": true,
}
const ROULETTE_RIM_TIMES := [0.42, 0.82, 1.26, 1.78, 2.34, 2.94, 3.32]
const ROULETTE_SCATTER_TIMES := [3.66, 3.86, 4.08, 4.32]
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
	"baccarat_read_shoe": "baccarat",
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
var _roulette_spin_id: String = ""
var _roulette_payout_id: String = ""
var _baccarat_deal_id: String = ""
var _baccarat_payout_id: String = ""
var _coin_pusher_action_id: String = ""
var _coin_pusher_action_observed_active := false
var _coin_pusher_audio_baseline_initialized := false
var _coin_pusher_silent_baseline_action_id := ""
var _coin_pusher_live_event_serial := -1
var _debug_coin_pusher_motor_rate := 1.0
var _debug_coin_pusher_motor_pitch := 0.0
var _debug_coin_pusher_motor_volume_db := 0.0
var _debug_coin_pusher_motor_running := false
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
	# The host owns this opaque capability. Presentation dictionaries are
	# intentionally insufficient authority because they are caller-forgeable.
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
	# Slot cabinets retain their existing family-aware mechanical synthesis. The
	# manifest still declares the public class and validates its bounds, while
	# the existing cabinet resolver chooses the correct physical family sample.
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
	# Queue the profile's finite palette into the existing incremental prewarm
	# path. No profile parses its manifest or decodes an asset per frame.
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
	var method := str(sync_spec.get("method", ""))
	match method:
		"reel_machine_state":
			var channel_id := str(sync_spec.get("animation_channel", ""))
			var feature_channel_id := str(sync_spec.get("feature_animation_channel", "slot_feature"))
			var nudge_chain_channel_id := str(sync_spec.get("nudge_chain_channel", "slot_nudge_chain"))
			var slot_timing := {
				"spin_elapsed": _timing_elapsed(timing, "animation_channel"),
				"spin_active": _timing_active(timing, "animation_channel"),
				"spin_active_id": _timing_active_id(timing, "animation_channel"),
				"feature_elapsed": _timing_elapsed(timing, "feature_animation_channel"),
				"feature_active": _timing_active(timing, "feature_animation_channel"),
				"feature_active_id": _timing_active_id(timing, "feature_animation_channel"),
				"nudge_chain_elapsed": _timing_elapsed(timing, "nudge_chain_channel"),
				"nudge_chain_active": _timing_active(timing, "nudge_chain_channel"),
				"nudge_chain_active_id": _timing_active_id(timing, "nudge_chain_channel"),
				"spin_channel_id": channel_id,
				"feature_channel_id": feature_channel_id,
				"nudge_chain_channel_id": nudge_chain_channel_id,
			}
			var slot_elapsed := _timing_elapsed(timing, "animation_channel")
			var slot_active := _timing_active(timing, "animation_channel")
			if bool(surface_state.get("slot_nudge_chain_active", false)):
				slot_elapsed = _timing_elapsed(timing, "nudge_chain_channel")
				slot_active = _timing_active(timing, "nudge_chain_channel")
			# Pass timing beside the immutable surface snapshot. The previous shallow
			# duplicate copied the entire Slot surface solely to attach this transient
			# dictionary on every active audio frame.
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
			_sync_manifest_timed_events(
				"bar_dice_table",
				_timing_active_id(timing, "tumble_channel"),
				_timing_elapsed(timing, "tumble_channel"),
				_timing_active(timing, "tumble_channel"),
				surface_state,
				[["cup_shake", 0.0], ["cup_slam", 0.18], ["cup_lift", 0.48], ["dice_reveal", 0.70]]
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


func sync_coin_pusher_state(surface_state: Dictionary, elapsed: float, animation_active: bool, active_id: String, suppress_physical_playback: bool = false) -> void:
	var profile := _surface_sfx_profile("coin_pusher")
	if profile.is_empty():
		return
	if surface_state.has("coin_pusher_audio_serial"):
		_sync_live_coin_pusher_state(surface_state, profile, suppress_physical_playback)
		return
	var snapshot := _dict(surface_state.get("coin_pusher_snapshot", {}))
	var motor: Dictionary = _dict(profile.get("motor_loop", {}))
	var motor_event := str(motor.get("event_id", "coin_pusher_motor"))
	# Incremental Coin Pusher action views retain the canvas-owned dense body
	# arrays while publishing the authoritative post-action count separately.
	# Full/legacy snapshots continue to derive the same value from `bodies`.
	var body_count := int(snapshot.get("body_count", 0)) if snapshot.has("body_count") \
		else JsonCoerceScript._dictionary_array(snapshot.get("bodies", [])).size()
	var loaded := body_count >= 80
	var phase_milli := int(snapshot.get("lower_phase_milli", 0))
	var phase_domain_milli := maxi(1, int(snapshot.get("phase_domain_milli", 8000)))
	var phase_energy := absf(sin(float(phase_milli) / float(phase_domain_milli) * TAU))
	var motor_volume := float(motor.get("loaded_volume_db", -13.0) if loaded else motor.get("idle_volume_db", -18.0))
	var motor_pitch := float(motor.get("loaded_pitch", 0.96) if loaded else motor.get("idle_pitch", 0.88)) + phase_energy * 0.035
	if _surface_loop_event_id != motor_event or (_loop_player != null and not _loop_player.playing and not _web_surface_loop_active):
		_start_reel_loop(motor_event, motor_volume, motor_pitch, suppress_physical_playback)
	elif _loop_player != null:
		_loop_player.volume_db = motor_volume
		_loop_player.pitch_scale = motor_pitch
	if not _coin_pusher_audio_baseline_initialized:
		# The first observed snapshot may be a restored, already-complete action.
		# Establish state without replaying it. Every later action id is live and
		# may legitimately arrive as a reduced-motion terminal jump.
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
		# Once the initial snapshot has established the baseline, a new action id
		# is itself the action boundary. Reduced motion can publish it already at
		# terminal time, so it must be eligible without an intermediate frame.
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
			float(context.get("pitch", 1.0)),
			suppress_physical_playback
		)


func _sync_live_coin_pusher_state(surface_state: Dictionary, profile: Dictionary, suppress_physical_playback: bool) -> void:
	var motor: Dictionary = _dict(profile.get("motor_loop", {}))
	var motor_event := str(motor.get("event_id", "coin_pusher_motor"))
	var body_count := maxi(0, int(surface_state.get("coin_pusher_body_count", 0)))
	var loaded := body_count >= 80
	# Ridge Run is an authored 2x physical motor state. Preserve that rate in
	# audio rather than flattening it to the normal loop, so the faster machine
	# has a correspondingly faster/higher live cabinet sound.
	var motor_rate := clampf(float(int(surface_state.get("coin_pusher_motor_rate_fp", 1000))) / 1000.0, 0.0, 2.0)
	var locked := bool(surface_state.get("coin_pusher_locked", false))
	var motor_volume := float(motor.get("loaded_volume_db", -13.0) if loaded else motor.get("idle_volume_db", -18.0)) + lerpf(-7.0, 0.0, motor_rate)
	var base_pitch := float(motor.get("loaded_pitch", 0.96) if loaded else motor.get("idle_pitch", 0.88))
	var motor_pitch := lerpf(0.48, base_pitch, motor_rate)
	_debug_coin_pusher_motor_rate = motor_rate
	_debug_coin_pusher_motor_pitch = motor_pitch
	_debug_coin_pusher_motor_volume_db = motor_volume
	_debug_coin_pusher_motor_running = not locked and motor_rate > 0.001
	if locked or motor_rate <= 0.001:
		if _surface_loop_event_id == motor_event:
			_stop_reel_loop()
	else:
		if _surface_loop_event_id != motor_event or (_loop_player != null and not _loop_player.playing and not _web_surface_loop_active):
			_start_reel_loop(motor_event, motor_volume, motor_pitch, suppress_physical_playback)
		elif _loop_player != null:
			_loop_player.volume_db = motor_volume
			_loop_player.pitch_scale = motor_pitch
	var serial := int(surface_state.get("coin_pusher_audio_serial", 0))
	if serial <= _coin_pusher_live_event_serial:
		return
	_coin_pusher_live_event_serial = serial
	var event_classes: Dictionary = _dict(profile.get("event_classes", {}))
	var events := JsonCoerceScript._dictionary_array(surface_state.get("coin_pusher_audio_events", []))
	for index in range(events.size()):
		var event: Dictionary = events[index]
		if not _coin_pusher_event_is_audio_primary(event):
			continue
		var cue := _coin_pusher_event_cue(event, event_classes)
		if cue.is_empty():
			continue
		var intensity := clampf(float(int(event.get("intensity_milli", 500))) / 1000.0, 0.0, 1.0)
		var context := _coin_pusher_event_mix(event, intensity)
		_trigger("coin_pusher_live_%d_%d" % [serial, index], true, cue, float(context.get("volume_db", -5.0)), float(context.get("pitch", 1.0)), suppress_physical_playback)


func debug_coin_pusher_motor_sync(surface_state: Dictionary) -> Dictionary:
	# Exercise the production live-state synchronizer without emitting physical
	# audio. Reduced motion is intentionally ignored by this audio path.
	_sync_live_coin_pusher_state(surface_state, _surface_sfx_profile("coin_pusher"), true)
	return {
		"rate": _debug_coin_pusher_motor_rate,
		"pitch": _debug_coin_pusher_motor_pitch,
		"volume_db": _debug_coin_pusher_motor_volume_db,
		"running": _debug_coin_pusher_motor_running,
		"loop_event_id": _surface_loop_event_id,
	}


func _coin_pusher_event_cue(event: Dictionary, event_classes: Dictionary) -> String:
	var kind := str(event.get("kind", ""))
	if kind == "impact":
		var metadata := _dict(event.get("metadata", {}))
		var impact_class := "impact_stack" if str(metadata.get("material", "")) == "coin_on_coin" else "impact_metal"
		return str(event_classes.get(impact_class, ""))
	return str(event_classes.get(kind, ""))


func _coin_pusher_event_is_audio_primary(event: Dictionary) -> bool:
	# A tray cascade is one payout gesture whose weight comes from the actual
	# physical fall count. Individual landing events remain in the snapshot for
	# particles and future renderers, but only the first starts the cascade bed.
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
				_trigger_cue(incoming_id, start_cue, true, profile, float(profile.get("start_volume_db", 0.0)), float(profile.get("start_pitch", 1.0)))
			else:
				var start_event := str(profile.get("nudge_event", "nudge")) if bool(slot_state.get("slot_nudge_applied", false)) else str(profile.get("lever_event", "lever"))
				_play(start_event, float(profile.get("start_volume_db", 0.0)), float(profile.get("start_pitch", 1.0)))
			var loop_cue := _cue_by_phase(cue_stream, "spin_loop")
			var loop_event := _cue_id(loop_cue, str(profile.get("loop_event", "reel_loop"))) if not loop_cue.is_empty() else str(profile.get("loop_event", "reel_loop"))
			_start_reel_loop(loop_event, float(profile.get("loop_volume_db", -13.0)), float(profile.get("loop_pitch", 1.0)))

	var stop_cues := _cues_by_phase(cue_stream, "reel_stop")
	if not stop_cues.is_empty():
		for cue in stop_cues:
			var reel_index := int(cue.get("reel_index", 0))
			var pitch := float(profile.get("stop_pitch", 1.0)) + float(reel_index) * float(profile.get("stop_pitch_step", -0.035))
			var volume := float(profile.get("stop_volume_db", -2.5)) + minf(0.9, float(reel_index) * 0.12)
			_trigger_cue(incoming_id, cue, elapsed >= _cue_time(cue, 0.0), profile, volume, pitch)
	else:
		for index in range(reel_stop_times.size()):
			var stop_time := float(reel_stop_times[index])
			var pitch := float(profile.get("stop_pitch", 1.0)) + float(index) * float(profile.get("stop_pitch_step", -0.035))
			var volume := float(profile.get("stop_volume_db", -2.5)) + minf(0.9, float(index) * 0.12)
			_trigger("reel_stop_%d" % index, elapsed >= stop_time, str(profile.get("stop_event", "reel_stop")), volume, pitch)
	if elapsed >= last_stop_time or not animation_active:
		_stop_reel_loop()

	if not cue_stream.is_empty():
		_sync_slot_audio_cues(incoming_id, cue_stream, elapsed, profile)

	if feature_active:
		_sync_feature_music(feature_scene, profile)
		_sync_feature_scene_cues(slot_state, profile, elapsed, timing)
		return
	if not _feature_music_id.is_empty():
		_feature_music_id = ""

	var bonus_steps := JsonCoerceScript._dictionary_array(slot_state.get("slot_bonus_steps", []))
	if cue_stream.is_empty() and not bonus_steps.is_empty():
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
	if cue_stream.is_empty() and animation_active and elapsed >= final_time:
		_trigger_final(slot_state, profile)


func play_slot_button(action: String = "", slot_state: Dictionary = {}) -> void:
	if not audio_enabled or _running_headless():
		return
	_ensure_players()
	var profile := _slot_audio_profile(slot_state)
	var event_id := str(profile.get("nudge_button_event", "nudge")) if action == "slot_nudge" else str(profile.get("button_event", "button"))
	var pitch := float(profile.get("button_pitch", 1.0))
	if action == "slot_nudge":
		pitch = float(profile.get("nudge_button_pitch", 0.86))
	_play(event_id, -5.0, pitch)


func play_slot_event(event_id: String, volume_db: float = -3.0, pitch: float = 1.0) -> void:
	if not audio_enabled or _running_headless():
		return
	if _emit_music_director_cue(event_id, {"volume_db": volume_db, "pitch": pitch}):
		return
	_ensure_players()
	_play(event_id, volume_db, pitch)


# Uses existing encoded/native cues and the normal SFX/Web bus gain path. One
# shared cadence across player instances prevents rapid changes stacking cues.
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


# A restrained UI consequence cue: a soft radio chirp and muted pulse rather
# than a siren or impact. Volume and pitch rise gently with the applied amount.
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
		"pull_tab_peek":
			_play("paper_peek", -5.0, 0.92)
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
			_play("roulette_chip_sweep", -4.0, 0.94)
		"roulette_rebet", "roulette_double", "roulette_max_bet", "surface_stake_max":
			_play("roulette_chip_stack", -3.8, 1.0)
		"roulette_spin":
			_play("roulette_dolly_tap", -4.8, 1.02)
		"roulette_read_wheel":
			_play("roulette_dolly_tap", -5.2, 0.92)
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
		"baccarat_read_shoe":
			_play("blackjack_peek", -5.0, 0.88)
		"baccarat_payout":
			_play("blackjack_payout", -3.0, 0.98)
		_:
			_play("button", -6.0, 1.0)


func sync_pull_tab_dispense(surface_state: Dictionary, elapsed: float, animation_active: bool, active_id: String) -> void:
	if not audio_enabled or _running_headless():
		return
	if active_id.is_empty():
		_animation_id = ""
		_played_markers.clear()
		return
	_ensure_players()
	if active_id != _animation_id:
		_animation_id = active_id
		_played_markers.clear()
	if not animation_active:
		return
	var events := JsonCoerceScript._dictionary_array(surface_state.get("pull_tab_dispense_events", []))
	for event_value in events:
		var event: Dictionary = event_value
		var marker := "pull_tab_thud_%s" % str(event.get("ticket_id", event.get("sequence_index", events.find(event_value))))
		var thud_time := float(maxi(0, int(event.get("start_msec", 0)) + int(event.get("drop_start_msec", 240)))) / 1000.0
		_trigger(marker, elapsed >= thud_time, "pull_tab_thump", -3.5, 0.96 + float(int(event.get("deal_index", 0))) * 0.035)


func sync_scratch_dispense(surface_state: Dictionary, elapsed: float, animation_active: bool, active_id: String) -> void:
	if not audio_enabled or _running_headless():
		return
	if active_id.is_empty():
		_animation_id = ""
		_played_markers.clear()
		return
	_ensure_players()
	if active_id != _animation_id:
		_animation_id = active_id
		_played_markers.clear()
	if not animation_active:
		return
	var events := JsonCoerceScript._dictionary_array(surface_state.get("scratch_dispense_events", []))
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
	if deal_active_id.is_empty() or not deal_animation_active:
		_blackjack_deal_id = ""
	else:
		if deal_active_id != _blackjack_deal_id:
			_blackjack_deal_id = deal_active_id
			_clear_markers_with_prefix("blackjack_deal_")
		var events := JsonCoerceScript._dictionary_array(surface_state.get("deal_animation_events", []))
		for i in range(events.size()):
			var event: Dictionary = events[i]
			var delay := float(maxi(0, int(event.get("delay_msec", 0)))) / 1000.0
			var target := str(event.get("target", ""))
			var pitch := 0.94 + float(i % 5) * 0.035
			if target == "dealer":
				pitch -= 0.04
			elif target == "patron":
				pitch += 0.04
			_trigger("blackjack_deal_%s_%d" % [deal_active_id, i], deal_elapsed >= delay, "blackjack_card", -4.2, pitch)
	if payout_active_id.is_empty() or not payout_animation_active:
		_blackjack_payout_id = ""
		return
	if payout_active_id != _blackjack_payout_id:
		_blackjack_payout_id = payout_active_id
		_clear_markers_with_prefix("blackjack_payout_")
	var result: Dictionary = surface_state.get("last_result", {}) if typeof(surface_state.get("last_result", {})) == TYPE_DICTIONARY else {}
	var delta := int(result.get("bankroll_delta", 0))
	var caught := bool(result.get("caught", false)) or int(result.get("suspicion_delta", 0)) >= 40
	var event_id := "blackjack_felt"
	if caught or delta < 0:
		event_id = "blackjack_bust"
	elif delta > 0:
		event_id = "blackjack_payout"
	_trigger("blackjack_payout_%s" % payout_active_id, payout_elapsed >= 0.08, event_id, -3.2 if delta > 0 else -5.2, 1.0)


func sync_roulette_state(surface_state: Dictionary, spin_elapsed: float, spin_animation_active: bool, spin_active_id: String, payout_elapsed: float, payout_animation_active: bool, payout_active_id: String) -> void:
	if not audio_enabled or _running_headless():
		return
	_ensure_players()
	if spin_active_id.is_empty() or not spin_animation_active:
		_stop_reel_loop()
		_stop_one_shot_loops()
		_roulette_spin_id = ""
	else:
		if spin_active_id != _roulette_spin_id:
			_roulette_spin_id = spin_active_id
			_clear_markers_with_prefix("roulette_spin_")
			_start_reel_loop("roulette_ball_loop", -18.5, 1.0)
		if spin_elapsed >= 3.42:
			_stop_reel_loop()
		_trigger("roulette_spin_start_%s" % spin_active_id, spin_elapsed >= 0.02, "roulette_rotor_launch", -2.4, 0.96)
		for i in range(ROULETTE_RIM_TIMES.size()):
			_trigger(
				"roulette_spin_rim_%s_%d" % [spin_active_id, i],
				spin_elapsed >= float(ROULETTE_RIM_TIMES[i]),
				"roulette_ball_rim_tick",
				-8.8 + float(i) * 0.25,
				1.18 - float(i) * 0.035
			)
		_trigger("roulette_spin_ball_drop_%s" % spin_active_id, spin_elapsed >= 3.36, "roulette_ball_drop", -5.4, 0.98)
		for i in range(ROULETTE_SCATTER_TIMES.size()):
			_trigger(
				"roulette_spin_ball_scatter_%s_%d" % [spin_active_id, i],
				spin_elapsed >= float(ROULETTE_SCATTER_TIMES[i]),
				"roulette_ball_scatter",
				-4.8 + float(i) * 0.35,
				1.02 - float(i) * 0.045
			)
		_trigger("roulette_spin_ball_bounce_%s" % spin_active_id, spin_elapsed >= 4.72, "roulette_ball_bounce", -3.4, 0.94)
		_trigger("roulette_spin_ball_pocket_%s" % spin_active_id, spin_elapsed >= 5.14, "roulette_ball_pocket", -2.8, 0.98)
	if payout_active_id.is_empty() or not payout_animation_active:
		_roulette_payout_id = ""
		return
	if payout_active_id != _roulette_payout_id:
		_roulette_payout_id = payout_active_id
		_clear_markers_with_prefix("roulette_payout_")
	var last_result: Dictionary = _dict(surface_state.get("last_result", {}))
	var delta := int(last_result.get("bankroll_delta", 0))
	var payout_event := "roulette_chip_sweep"
	if delta > 0:
		payout_event = "roulette_payout"
	_trigger("roulette_payout_collect_%s" % payout_active_id, payout_elapsed >= 0.08, "roulette_chip_sweep", -5.0 if delta > 0 else -4.3, 0.90)
	if delta > 0:
		_trigger("roulette_payout_pay_%s" % payout_active_id, payout_elapsed >= 0.22, payout_event, -3.0, 0.96)
		_trigger("roulette_payout_stack_%s" % payout_active_id, payout_elapsed >= 0.58, "roulette_chip_stack", -4.2, 1.06)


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
		var events := JsonCoerceScript._dictionary_array(surface_state.get("deal_animation_events", []))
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
	_roulette_spin_id = ""
	_roulette_payout_id = ""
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


func debug_normalized_event_id(event_id: String) -> String:
	return _normalized_event_id(event_id)


func debug_coin_pusher_event_schedule(surface_state: Dictionary) -> Array:
	var profile := _surface_sfx_profile("coin_pusher")
	var event_classes: Dictionary = _dict(profile.get("event_classes", {}))
	var result: Array = []
	var snapshot := _dict(surface_state.get("coin_pusher_snapshot", {}))
	var events := JsonCoerceScript._dictionary_array(surface_state.get("coin_pusher_audio_events", []))
	if events.is_empty():
		events = JsonCoerceScript._dictionary_array(snapshot.get("events", []))
	for event_value in events:
		var event: Dictionary = event_value
		if not _coin_pusher_event_is_audio_primary(event):
			continue
		var intensity := clampf(float(int(event.get("intensity_milli", 500))) / 1000.0, 0.0, 1.0)
		var mix := _coin_pusher_event_mix(event, intensity)
		result.append({
			"kind": str(event.get("kind", "")),
			"cue": _coin_pusher_event_cue(event, event_classes),
			"time": float(clampi(int(event.get("tick_offset", 0)), 0, 48)) / 60.0,
			"volume_db": float(mix.get("volume_db", -5.0)),
			"pitch": float(mix.get("pitch", 1.0)),
		})
	return result


func debug_music_director_cue_ids() -> Array:
	var result: Array = []
	for cue_value in MUSIC_DIRECTOR_CUES.keys():
		result.append(str(cue_value))
	result.sort()
	return result


func debug_slot_final_cue_armed(slot_state: Dictionary, elapsed: float, animation_active: bool) -> bool:
	var timing := _dict(slot_state.get("_surface_audio_timing", {}))
	var feature_scene := _dict(slot_state.get("slot_feature_scene", {}))
	if _active_slot_audio_id(slot_state, feature_scene, timing).is_empty():
		return false
	if bool(feature_scene.get("active", false)):
		return false
	var cue_stream := _slot_audio_cues(slot_state)
	if not cue_stream.is_empty() or not animation_active:
		return false
	var reel_stop_times := _slot_reel_stop_times(slot_state)
	var last_stop_time := float(reel_stop_times[reel_stop_times.size() - 1]) if not reel_stop_times.is_empty() else 0.0
	var final_time := last_stop_time + 0.35
	var bonus_steps := JsonCoerceScript._dictionary_array(slot_state.get("slot_bonus_steps", []))
	if not bonus_steps.is_empty():
		var bonus_start_time := float(slot_state.get("slot_bonus_start_time", last_stop_time + SLOT_POST_REEL_BONUS_DELAY))
		final_time = bonus_start_time + float(bonus_steps.size()) * SLOT_BONUS_STEP_TIME + 0.22
	return elapsed >= final_time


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


func audio_fidelity_contract_snapshot() -> Dictionary:
	return {
		"native_sample_rate": SAMPLE_RATE,
		"web_sample_rate": SAMPLE_RATE,
		"telephone_sample_rate": TELEPHONE_SAMPLE_RATE,
		"shared_synthesis": true,
		"web_delivery_event_count": WEB_DELIVERY_EVENT_IDS.size(),
		"web_delivery_uses_preencoded_pcm": true,
		"web_procedural_delivery_event_count": WEB_PROCEDURAL_DELIVERY_EVENT_IDS.size(),
		"web_procedural_delivery_uses_preencoded_pcm": true,
		"web_incremental_prewarm": true,
		"web_native_audio_fallback": false,
		"native_slot_delivery_event_count": NATIVE_SLOT_DELIVERY_EVENTS.size(),
		"native_slot_events_avoid_runtime_synthesis": true,
	}


func _active_slot_audio_id(slot_state: Dictionary, feature_scene: Dictionary, timing: Dictionary) -> String:
	if bool(slot_state.get("slot_nudge_chain_active", false)):
		var chain_id := str(timing.get("nudge_chain_active_id", ""))
		if chain_id.strip_edges().is_empty():
			chain_id = str(slot_state.get("slot_nudge_chain_event_id", ""))
		if not chain_id.strip_edges().is_empty():
			return chain_id
	var incoming_id := str(slot_state.get("slot_animation_id", timing.get("spin_active_id", "")))
	if incoming_id.strip_edges().is_empty():
		incoming_id = str(timing.get("spin_active_id", ""))
	if incoming_id.strip_edges().is_empty() and bool(feature_scene.get("active", false)):
		incoming_id = str(timing.get("feature_active_id", feature_scene.get("scene_id", feature_scene.get("mode", ""))))
		if incoming_id.strip_edges().is_empty():
			incoming_id = "feature:%s" % str(feature_scene.get("scene_id", feature_scene.get("mode", "")))
	return incoming_id


func _sync_slot_audio_cues(active_id: String, cues: Array, elapsed: float, profile: Dictionary) -> void:
	for cue in cues:
		var phase := str(cue.get("phase", cue.get("id", "")))
		if phase in ["spin_start", "spin_loop", "reel_stop"]:
			continue
		var default_pitch := float(profile.get("bonus_pitch", profile.get("final_pitch", 1.0)))
		var default_volume := -2.5
		if phase == "final_loss":
			default_volume = -6.0
		elif phase == "jackpot":
			default_volume = -1.0
		_trigger_cue(active_id, cue, elapsed >= _cue_time(cue, 0.0), profile, default_volume, default_pitch)


func _trigger_cue(active_id: String, cue: Dictionary, condition: bool, _profile: Dictionary, volume_db: float, pitch: float) -> void:
	_trigger(_cue_marker(active_id, cue), condition, _cue_id(cue), float(cue.get("volume_db", volume_db)), float(cue.get("pitch", pitch)))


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


func _cues_by_phase(cues: Array, phase: String) -> Array:
	var result: Array = []
	for cue in cues:
		if typeof(cue) == TYPE_DICTIONARY and str((cue as Dictionary).get("phase", "")) == phase:
			result.append(cue)
	return result


func _cue_id(cue: Dictionary, fallback: String = "") -> String:
	return str(cue.get("cue_id", cue.get("id", fallback)))


func _cue_time(cue: Dictionary, fallback: float) -> float:
	return float(cue.get("time_sec", cue.get("cue_time", fallback)))


func _cue_marker(active_id: String, cue: Dictionary) -> String:
	var cue_id := _cue_id(cue)
	var scene_id := str(cue.get("scene_id", "base"))
	var stage_id := str(cue.get("stage_id", cue.get("phase", "")))
	var marker := str(cue.get("marker", cue_id))
	return "%s|%s|%s|%s" % [active_id, scene_id, stage_id, marker]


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


func _trigger(marker: String, condition: bool, event_id: String, volume_db: float = 0.0, pitch: float = 1.0, suppress_physical_playback: bool = false) -> void:
	if not condition or bool(_played_markers.get(marker, false)):
		return
	_played_markers[marker] = true
	if suppress_physical_playback:
		return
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
	var cues := JsonCoerceScript._dictionary_array(scene.get("audio_cues", []))
	for cue in cues:
		var stage_index := int(cue.get("stage_index", 0))
		var cue_time := 0.0
		if cue.has("time_sec") or cue.has("cue_time"):
			cue_time = _cue_time(cue, 0.0)
		elif stage_index >= 0 and stage_index < start_times.size():
			cue_time = float(start_times[stage_index])
		var cue_id := str(cue.get("cue_id", cue.get("id", "")))
		var marker := _cue_marker(_animation_id, cue)
		var pitch := float(profile.get("bonus_pitch", 1.0)) + float(maxi(0, stage_index % 4)) * 0.035
		var volume_db := float(cue.get("volume_db", -2.5))
		_trigger(marker, elapsed >= cue_time, cue_id, volume_db, pitch)


func _start_reel_loop(event_id: String = "reel_loop", volume_db: float = -13.0, pitch: float = 1.0, suppress_physical_playback: bool = false) -> void:
	_surface_loop_event_id = _normalized_event_id(event_id)
	if suppress_physical_playback:
		return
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
		# Godot 4.6's no-threads Web audio worklet can retain streamed native
		# playback until its MessagePort exhausts memory. The bridge is the sole
		# Web transport; a miss is retried and then reported, never handed to a
		# second native AudioStreamPlayer transport.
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
			return # The same settlement already has its quiet wallet cue.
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


func debug_web_delivery_contract(results: Array) -> Dictionary:
	_stop_reel_loop()
	_web_delivery_attempts = 0
	_web_delivery_failure_count = 0
	_web_fallback_count = 0
	_web_dropped_cue_count = 0
	_audio_status_message = ""
	_debug_web_delivery_results = results.duplicate()
	_debug_web_delivery_active = true
	_ensure_players()
	_start_reel_loop("reel_loop", -13.0, 1.0)
	while not _pending_web_loop_retry.is_empty() and _web_loop_retry_count < WEB_LOOP_RETRY_LIMIT:
		_retry_pending_web_surface_loop()
	_debug_web_delivery_active = false
	return {
		"loop_active": _web_surface_loop_active,
		"attempts": _web_delivery_attempts,
		"retry_count": _web_loop_retry_count,
		"failure_count": _web_delivery_failure_count,
		"fallback_count": _web_fallback_count,
		"dropped_cue_count": _web_dropped_cue_count,
		"status": _audio_status_message,
	}


func _next_player(profile_id: String = "", max_voices: int = ONE_SHOT_PLAYER_COUNT) -> AudioStreamPlayer:
	_ensure_players()
	var first_idle: AudioStreamPlayer = null
	var active_voices: Array = []
	for index in range(_players.size()):
		var player_value: Variant = _players[index]
		if not (player_value is AudioStreamPlayer):
			continue
		var player := player_value as AudioStreamPlayer
		if not player.playing:
			if first_idle == null:
				first_idle = player
			continue
		active_voices.append({
			"source_index": index,
			"profile_id": str(player.get_meta("surface_profile_id", "")),
			"serial": int(player.get_meta("surface_voice_serial", 0)),
		})
	if _players.is_empty():
		return null
	var decision := SurfaceSfxManifestScript.voice_slot_decision(active_voices, profile_id, max_voices, ONE_SHOT_PLAYER_COUNT)
	if str(decision.get("kind", "")) == "allocate_idle":
		return first_idle
	var source_index := int(decision.get("source_index", -1))
	return _players[source_index] as AudioStreamPlayer if source_index >= 0 and source_index < _players.size() else null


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
			if CRAPS_FELT_STREAMS.has(delivery_event_id):
				WebAudioBridgeScript.prepare_pcm_stream_for_bridge(CRAPS_FELT_STREAMS[delivery_event_id])
				return
			var delivery_stream := _web_delivery_event_stream(delivery_event_id)
			if delivery_stream != null:
				_stream_cache[delivery_event_id] = delivery_stream
			elif WEB_PROCEDURAL_DELIVERY_EVENT_IDS.has(delivery_event_id):
				# The console's tiny original cues use shared synthesis rather than
				# an asset pack. Retain the existing Web sample/frame budget.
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
	while _prewarm_active_frame_cursor < chunk_limit:
		var frame := _prewarm_active_frame_cursor
		var t := float(frame) / float(_prewarm_active_sample_rate)
		_write_i16(
			_prewarm_active_data,
			frame * PCM_BYTES_PER_FRAME,
			_soft_limit(_event_sample(_prewarm_active_event_id, t, frame, _prewarm_active_seconds))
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
		NATIVE_SLOT_DELIVERY_EVENTS.has(event_id) or ROULETTE_PREWARM_EVENTS.has(event_id)
	)


func _event_stream(event_id: String) -> AudioStreamWAV:
	if CRAPS_FELT_STREAMS.has(event_id):
		var felt: AudioStreamWAV = CRAPS_FELT_STREAMS[event_id]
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
	if normalized == _prewarm_active_event_id:
		_clear_prewarm_event()
	var seconds := _event_seconds(normalized)
	var sample_rate := _event_sample_rate(normalized)
	var frames := maxi(1, int(seconds * float(sample_rate)))
	var data := _synthesize_event_pcm(normalized, seconds, sample_rate, frames)
	return _audio_stream_from_pcm(normalized, sample_rate, frames, data)


func _synthesize_event_pcm(event_id: String, seconds: float, sample_rate: int, frames: int) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(frames * PCM_BYTES_PER_FRAME)
	for i in range(frames):
		var t := float(i) / float(sample_rate)
		_write_i16(data, i * PCM_BYTES_PER_FRAME, _soft_limit(_event_sample(event_id, t, i, seconds)))
	return data


func _native_delivery_event_stream(event_id: String) -> AudioStreamWAV:
	var path := "%s/%s.bthpcm" % [NATIVE_DELIVERY_ROOT, event_id]
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 18 or bytes.slice(0, 4).get_string_from_ascii() != "BTHP" or int(bytes[4]) != 1 or int(bytes[5]) != 1:
		return null
	var sample_rate := bytes.decode_u32(8)
	var frames := bytes.decode_u32(12)
	var pcm := bytes.slice(16)
	if sample_rate <= 0 or frames <= 0 or pcm.size() != frames * PCM_BYTES_PER_FRAME:
		return null
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if (int(bytes[6]) & 1) != 0 else AudioStreamWAV.LOOP_DISABLED
	stream.loop_begin = 0
	stream.loop_end = frames
	return stream


func _web_delivery_event_stream(event_id: String) -> AudioStreamWAV:
	var path := "%s/%s.bthsfx" % [WEB_DELIVERY_ROOT, event_id]
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var header := file.get_line().split("|")
	var remaining_bytes := maxi(0, file.get_length() - file.get_position())
	var encoded := file.get_buffer(remaining_bytes).get_string_from_ascii().strip_edges()
	file.close()
	if header.size() != 3 or header[0] != "BTHA64" or header[1] != "1" or encoded.is_empty():
		return null
	var data := Marshalls.base64_to_raw(encoded)
	if data.size() < 19 or data.slice(0, 4).get_string_from_ascii() != "BTHA" or int(data[4]) != 1:
		return null
	var sample_rate := data.decode_u32(8)
	var frames := data.decode_u32(12)
	if sample_rate <= 0 or frames <= 0:
		return null
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_IMA_ADPCM
	stream.mix_rate = sample_rate
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if header[2] == "1" else AudioStreamWAV.LOOP_DISABLED
	stream.loop_begin = 0
	stream.loop_end = frames
	stream.set_meta(WebAudioBridgeScript.PCM_BASE64_META, encoded)
	return stream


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
	if _surface_sfx_manifest.has(profile_id):
		return _dict(_surface_sfx_manifest.get(profile_id, {}))
	for candidate_value in _surface_sfx_manifest.keys():
		var candidate := str(candidate_value)
		if candidate.ends_with("*") and profile_id.begins_with(candidate.trim_suffix("*")):
			return _dict(_surface_sfx_manifest.get(candidate, {}))
	return {}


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
	var selected := SurfaceSfxManifestScript.select_event(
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
		return _normalized_family_event(family_event, {
			"spin_start": "lever",
			"spin_loop": "reel_loop_pinball",
			"reel_stop": "reel_stop_pinball",
			"near_miss": "reel_stop_pinball",
			"returned": "payout",
			"true_win": "bonus_total",
			"feature_transition": "bonus_start_pinball",
			"jackpot": "jackpot",
			"loss": "lose",
		})
	if family_event.begins_with("pinball_5x3_arcade_"):
		return _normalized_family_event(family_event, {
			"spin_start": "lever_digital",
			"spin_loop": "reel_loop_digital",
			"reel_stop": "reel_stop_digital",
			"near_miss": "reel_stop_digital",
			"returned": "payout_digital",
			"true_win": "bonus_total_digital",
			"feature_transition": "bonus_start_digital",
			"jackpot": "jackpot_digital",
			"loss": "lose",
		})
	if family_event.begins_with("video_pinball_table_"):
		return _normalized_family_event(family_event, {
			"spin_start": "lever_digital",
			"spin_loop": "reel_loop_digital",
			"reel_stop": "reel_stop_digital",
			"near_miss": "reel_stop_digital",
			"returned": "payout_digital",
			"true_win": "bonus_total_digital",
			"feature_transition": "bonus_start_digital",
			"jackpot": "jackpot_digital",
			"loss": "lose",
		})
	if family_event.begins_with("classic_buffalo_heritage_"):
		return _normalized_family_event(family_event, {
			"spin_start": "lever_buffalo",
			"spin_loop": "reel_loop_buffalo",
			"reel_stop": "reel_stop_buffalo",
			"near_miss": "reel_stop_buffalo",
			"returned": "payout",
			"true_win": "bonus_total_buffalo",
			"feature_transition": "bonus_start_buffalo",
			"jackpot": "jackpot_buffalo",
			"loss": "lose",
		})
	if family_event.begins_with("buffalo_5x4_stampede_gold_"):
		return _normalized_family_event(family_event, {
			"spin_start": "lever_buffalo",
			"spin_loop": "reel_loop_buffalo",
			"reel_stop": "reel_stop_buffalo",
			"near_miss": "reel_stop_buffalo",
			"returned": "payout_digital",
			"true_win": "bonus_total_buffalo",
			"feature_transition": "bonus_start_buffalo",
			"jackpot": "jackpot_buffalo",
			"loss": "lose",
		})
	if family_event.begins_with("video_buffalo_hold_spin_wheel_"):
		return _normalized_family_event(family_event, {
			"spin_start": "lever_digital",
			"spin_loop": "reel_loop_digital",
			"reel_stop": "reel_stop_digital",
			"near_miss": "reel_stop_digital",
			"returned": "payout_digital",
			"true_win": "bonus_total_buffalo",
			"feature_transition": "bonus_start_buffalo",
			"jackpot": "jackpot_buffalo",
			"loss": "lose",
		})
	if CRT_PREWARM_EVENTS.has(family_event):
		return family_event
	if family_event == "drink_consumed" or family_event in ["phone_call", "phone_out_of_service"] or family_event == "heat_gain":
		return family_event
	if family_event == "alarm_chirp":
		return "heat_gain"
	if family_event == "scratch_paper_foley_loop" or family_event == "scratch_box_pop":
		return family_event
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
		"button", "button_pinball", "button_buffalo", "button_digital", "lever", "lever_buffalo", "lever_digital", "nudge", "nudge_pinball", "nudge_buffalo", "nudge_digital", "reel_loop", "reel_loop_pinball", "reel_loop_buffalo", "reel_loop_digital", "reel_stop", "reel_stop_pinball", "reel_stop_buffalo", "reel_stop_digital", "gold_coin_tease", "double_gold_coin_tease", "bonus_start", "bonus_start_pinball", "bonus_start_buffalo", "bonus_start_digital", "bumper", "pinball_money_ding", "bonus_step_buffalo", "bonus_step_digital", "jackpot_hit", "jackpot_hit_buffalo", "jackpot_hit_digital", "payout", "payout_digital", "bonus_total", "bonus_total_buffalo", "bonus_total_digital", "jackpot", "jackpot_buffalo", "jackpot_digital", "lose", "pull_tab_click", "pull_tab_thump", "paper_peek", "paper_peel", "blackjack_card", "blackjack_chip", "blackjack_felt", "blackjack_payout", "blackjack_bust", "blackjack_peek", "blackjack_count", "blackjack_distraction", "video_poker_button", "video_poker_deal", "video_poker_hold", "video_poker_draw", "video_poker_cheat", "video_poker_cheat_beat", "video_poker_double", "video_poker_win", "roulette_chip_select", "roulette_chip_place", "roulette_chip_lift", "roulette_chip_stack", "roulette_chip_sweep", "roulette_rotor_launch", "roulette_ball_loop", "roulette_ball_rim_tick", "roulette_ball_roll", "roulette_ball_drop", "roulette_ball_scatter", "roulette_ball_bounce", "roulette_ball_pocket", "roulette_dolly_tap", "roulette_payout", "coin_pusher_motor", "coin_pusher_coin_metal", "coin_pusher_coin_stack", "coin_pusher_slide", "coin_pusher_fall", "coin_pusher_topple", "coin_pusher_ledge_tip", "coin_pusher_tray", "coin_pusher_gutter", "coin_pusher_shake", "coin_pusher_tell_rock", "coin_pusher_chirp", "coin_pusher_alarm":
			return event_id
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


func _normalized_family_event(event_id: String, mapping: Dictionary) -> String:
	var phases := ["feature_transition", "spin_start", "spin_loop", "reel_stop", "near_miss", "true_win", "returned", "jackpot", "loss"]
	for phase in phases:
		if event_id.ends_with("_%s" % phase):
			return str(mapping.get(phase, "button"))
	return "button"


func _event_seconds(event_id: String) -> float:
	match event_id:
		"crt_move":
			return 0.095
		"crt_select":
			return 0.380
		"button", "button_pinball", "button_buffalo", "button_digital":
			return 0.09
		"drink_consumed":
			return 0.56
		"phone_call":
			return 1.08
		"phone_out_of_service":
			return 1.72
		"heat_gain":
			return 0.30
		"coin_pusher_motor":
			return 0.64
		"coin_pusher_coin_metal", "coin_pusher_coin_stack", "coin_pusher_ledge_tip":
			return 0.30
		"coin_pusher_slide":
			return 0.48
		"coin_pusher_fall", "coin_pusher_topple", "coin_pusher_shake", "coin_pusher_tell_rock":
			return 0.42
		"coin_pusher_tray":
			return 0.82
		"coin_pusher_gutter":
			return 0.38
		"coin_pusher_chirp":
			return 0.24
		"coin_pusher_alarm":
			return 1.10
		"scratch_paper_foley_loop":
			return 0.28
		"scratch_box_pop":
			return 0.16
		"lever", "lever_buffalo", "lever_digital":
			return 0.34
		"nudge", "nudge_pinball", "nudge_buffalo", "nudge_digital":
			return 0.30
		"reel_loop", "reel_loop_pinball", "reel_loop_buffalo", "reel_loop_digital":
			return 0.52
		"reel_stop", "reel_stop_pinball", "reel_stop_buffalo", "reel_stop_digital":
			return 0.20
		"gold_coin_tease":
			return 0.52
		"double_gold_coin_tease":
			return 0.68
		"bonus_start", "bonus_start_pinball", "bonus_start_buffalo", "bonus_start_digital":
			return 0.44
		"bumper", "bonus_step_buffalo", "bonus_step_digital":
			return 0.22
		"pinball_money_ding":
			return 0.36
		"jackpot_hit", "jackpot_hit_buffalo", "jackpot_hit_digital":
			return 0.46
		"payout", "payout_digital":
			return 0.72
		"bonus_total", "bonus_total_buffalo", "bonus_total_digital":
			return 0.92
		"jackpot", "jackpot_buffalo", "jackpot_digital":
			return 1.35
		"lose":
			return 0.22
		"pull_tab_click":
			return 0.16
		"pull_tab_thump":
			return 0.24
		"paper_peek":
			return 0.18
		"paper_peel":
			return 0.30
		"blackjack_card":
			return 0.18
		"blackjack_chip":
			return 0.32
		"blackjack_felt":
			return 0.18
		"blackjack_payout":
			return 0.72
		"blackjack_bust":
			return 0.36
		"blackjack_peek":
			return 0.24
		"blackjack_count":
			return 0.16
		"blackjack_distraction":
			return 0.44
		"video_poker_button":
			return 0.10
		"video_poker_deal":
			return 0.30
		"video_poker_hold":
			return 0.14
		"video_poker_draw":
			return 0.48
		"video_poker_cheat":
			return 0.42
		"video_poker_cheat_beat":
			return 0.22
		"video_poker_double":
			return 0.34
		"video_poker_win":
			return 0.78
		"roulette_chip_select":
			return 0.14
		"roulette_chip_place":
			return 0.28
		"roulette_chip_lift":
			return 0.20
		"roulette_chip_stack":
			return 0.42
		"roulette_chip_sweep":
			return 0.48
		"roulette_rotor_launch":
			return 0.54
		"roulette_ball_loop":
			return 0.72
		"roulette_ball_rim_tick":
			return 0.16
		"roulette_ball_roll":
			return 0.62
		"roulette_ball_drop":
			return 0.38
		"roulette_ball_scatter":
			return 0.46
		"roulette_ball_bounce":
			return 0.56
		"roulette_ball_pocket":
			return 0.42
		"roulette_dolly_tap":
			return 0.22
		"roulette_payout":
			return 0.78
		_:
			return 0.12


func _event_sample(event_id: String, t: float, frame: int, seconds: float) -> float:
	match event_id:
		"crt_move":
			return _sample_crt_move(t, seconds)
		"crt_select":
			return _sample_crt_select(t, seconds)
		"button", "button_pinball":
			return _sample_button(t, frame, seconds)
		"button_buffalo":
			return _sample_buffalo_button(t, frame, seconds)
		"button_digital":
			return _sample_digital_button(t, frame, seconds)
		"drink_consumed":
			return _sample_drink_consumed(t, frame, seconds)
		"phone_call":
			return _sample_phone_call(t, frame, seconds)
		"phone_out_of_service":
			return _sample_phone_out_of_service(t, frame, seconds)
		"heat_gain":
			return _sample_heat_gain(t, frame, seconds)
		"coin_pusher_motor":
			return _sample_coin_pusher_motor(t, frame, seconds)
		"coin_pusher_coin_metal":
			return _sample_coin_pusher_impact(t, frame, seconds, false)
		"coin_pusher_coin_stack":
			return _sample_coin_pusher_impact(t, frame, seconds, true)
		"coin_pusher_slide":
			return _sample_coin_pusher_slide(t, frame, seconds)
		"coin_pusher_fall":
			return _sample_coin_pusher_fall(t, frame, seconds)
		"coin_pusher_topple":
			return _sample_coin_pusher_topple(t, frame, seconds)
		"coin_pusher_ledge_tip":
			return _sample_coin_pusher_ledge_tip(t, frame, seconds)
		"coin_pusher_tray":
			return _sample_coin_pusher_tray(t, frame, seconds)
		"coin_pusher_gutter":
			return _sample_coin_pusher_gutter(t, frame, seconds)
		"coin_pusher_shake", "coin_pusher_tell_rock":
			return _sample_coin_pusher_shake(t, frame, seconds)
		"coin_pusher_chirp":
			return _sample_coin_pusher_chirp(t, frame, seconds)
		"coin_pusher_alarm":
			return _sample_coin_pusher_alarm(t, frame, seconds)
		"scratch_paper_foley_loop":
			return _sample_scratch_paper_foley_loop(t, frame, seconds)
		"scratch_box_pop":
			return _sample_scratch_box_pop(t, frame, seconds)
		"lever":
			return _sample_lever(t, frame, seconds)
		"lever_buffalo":
			return _sample_lever(t, frame, seconds) * 0.55 + _sample_buffalo_reel_stop(t, frame, seconds) * 0.55
		"lever_digital":
			return _sample_digital_button(t, frame, seconds) * 0.70 + _sample_bonus_start_digital(t, frame, seconds) * 0.35
		"nudge", "nudge_pinball":
			return _sample_nudge(t, frame, seconds)
		"nudge_buffalo":
			return _sample_nudge(t, frame, seconds) * 0.45 + _sample_buffalo_reel_stop(t, frame, seconds) * 0.80
		"nudge_digital":
			return _sample_digital_glitch(t, frame, seconds)
		"reel_loop", "reel_loop_pinball":
			return _sample_reel_loop(t, frame, seconds)
		"reel_loop_buffalo":
			return _sample_buffalo_reel_loop(t, frame, seconds)
		"reel_loop_digital":
			return _sample_digital_reel_loop(t, frame, seconds)
		"reel_stop", "reel_stop_pinball":
			return _sample_reel_stop(t, frame, seconds)
		"reel_stop_buffalo":
			return _sample_buffalo_reel_stop(t, frame, seconds)
		"reel_stop_digital":
			return _sample_digital_reel_stop(t, frame, seconds)
		"gold_coin_tease":
			return _sample_gold_coin_tease(t, frame, seconds)
		"double_gold_coin_tease":
			return _sample_double_gold_coin_tease(t, frame, seconds)
		"bonus_start", "bonus_start_pinball":
			return _sample_bonus_start(t, frame, seconds)
		"bonus_start_buffalo":
			return _sample_bonus_start_buffalo(t, frame, seconds)
		"bonus_start_digital":
			return _sample_bonus_start_digital(t, frame, seconds)
		"bumper":
			return _sample_bumper(t, frame, seconds)
		"pinball_money_ding":
			return _sample_pinball_money_ding(t, frame, seconds)
		"bonus_step_buffalo":
			return _sample_bonus_step_buffalo(t, frame, seconds)
		"bonus_step_digital":
			return _sample_bonus_step_digital(t, frame, seconds)
		"jackpot_hit":
			return _sample_jackpot_hit(t, frame, seconds)
		"jackpot_hit_buffalo":
			return _sample_bonus_start_buffalo(t, frame, seconds) * 0.55 + _sample_coin_cascade(t, frame, seconds, 5) * 0.50
		"jackpot_hit_digital":
			return _sample_jackpot_hit(t, frame, seconds) * 0.45 + _sample_bonus_step_digital(t, frame, seconds) * 0.85
		"payout":
			return _sample_coin_cascade(t, frame, seconds, 7)
		"payout_digital":
			return _sample_coin_cascade(t, frame, seconds, 5) * 0.65 + _sample_bonus_step_digital(t, frame, seconds) * 0.45
		"bonus_total":
			return _sample_bonus_total(t, frame, seconds)
		"bonus_total_buffalo":
			return _sample_bonus_start_buffalo(t, frame, seconds) * 0.42 + _sample_coin_cascade(t, frame, seconds, 10) * 0.68
		"bonus_total_digital":
			return _sample_bonus_total(t, frame, seconds) * 0.45 + _sample_bonus_start_digital(t, frame, seconds) * 0.85
		"jackpot":
			return _sample_jackpot(t, frame, seconds)
		"jackpot_buffalo":
			return _sample_bonus_start_buffalo(t, frame, seconds) * 0.54 + _sample_jackpot(t, frame, seconds) * 0.62
		"jackpot_digital":
			return _sample_jackpot(t, frame, seconds) * 0.42 + _sample_bonus_start_digital(t, frame, seconds) * 0.95
		"lose":
			return _sample_lose(t, frame, seconds)
		"pull_tab_click":
			return _sample_pull_tab_click(t, frame, seconds)
		"pull_tab_thump":
			return _sample_pull_tab_thump(t, frame, seconds)
		"paper_peek":
			return _sample_paper_peek(t, frame, seconds)
		"paper_peel":
			return _sample_paper_peel(t, frame, seconds)
		"blackjack_card":
			return _sample_blackjack_card(t, frame, seconds)
		"blackjack_chip":
			return _sample_blackjack_chip(t, frame, seconds)
		"blackjack_felt":
			return _sample_blackjack_felt(t, frame, seconds)
		"blackjack_payout":
			return _sample_blackjack_payout(t, frame, seconds)
		"blackjack_bust":
			return _sample_blackjack_bust(t, frame, seconds)
		"blackjack_peek":
			return _sample_blackjack_peek(t, frame, seconds)
		"blackjack_count":
			return _sample_blackjack_count(t, frame, seconds)
		"blackjack_distraction":
			return _sample_blackjack_distraction(t, frame, seconds)
		"video_poker_button":
			return _sample_button(t, frame, seconds) * 0.72 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.35
		"video_poker_deal":
			return _sample_blackjack_card(t, frame, seconds) * 0.70 + _sample_blackjack_card(t - 0.090, frame + 31, maxf(0.01, seconds - 0.090)) * 0.50 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.35
		"video_poker_hold":
			return _sample_rounded_cabinet_click(t, frame, seconds)
		"video_poker_draw":
			return _sample_blackjack_card(t, frame, seconds) * 0.60 + _sample_blackjack_card(t - 0.105, frame + 37, maxf(0.01, seconds - 0.105)) * 0.52 + _sample_blackjack_card(t - 0.220, frame + 71, maxf(0.01, seconds - 0.220)) * 0.44 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.22
		"video_poker_cheat":
			return _sample_bonus_start_digital(t, frame, seconds) * 0.38 + _sample_blackjack_peek(t, frame, seconds) * 0.65
		"video_poker_cheat_beat":
			return _sample_bonus_step_digital(t, frame, seconds) * 0.45 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.55
		"video_poker_double":
			return _sample_gold_coin_tease(t, frame, seconds) * 0.42 + _sample_rounded_cabinet_click(t, frame, seconds) * 0.45
		"video_poker_win":
			return _sample_coin_cascade(t, frame, seconds, 7) * 0.60 + _sample_bonus_total(t, frame, seconds) * 0.35
		"roulette_chip_select":
			return _sample_roulette_chip_select(t, frame, seconds)
		"roulette_chip_place":
			return _sample_roulette_chip_place(t, frame, seconds)
		"roulette_chip_lift":
			return _sample_roulette_chip_lift(t, frame, seconds)
		"roulette_chip_stack":
			return _sample_roulette_chip_stack(t, frame, seconds)
		"roulette_chip_sweep":
			return _sample_roulette_chip_sweep(t, frame, seconds)
		"roulette_rotor_launch":
			return _sample_roulette_rotor_launch(t, frame, seconds)
		"roulette_ball_loop":
			return _sample_roulette_ball_loop(t, frame, seconds)
		"roulette_ball_rim_tick":
			return _sample_roulette_ball_rim_tick(t, frame, seconds)
		"roulette_ball_roll":
			return _sample_roulette_ball_roll(t, frame, seconds)
		"roulette_ball_drop":
			return _sample_roulette_ball_drop(t, frame, seconds)
		"roulette_ball_scatter":
			return _sample_roulette_ball_scatter(t, frame, seconds)
		"roulette_ball_bounce":
			return _sample_roulette_ball_bounce(t, frame, seconds)
		"roulette_ball_pocket":
			return _sample_roulette_ball_pocket(t, frame, seconds)
		"roulette_dolly_tap":
			return _sample_roulette_dolly_tap(t, frame, seconds)
		"roulette_payout":
			return _sample_roulette_payout(t, frame, seconds)
		_:
			return 0.0


func _sample_crt_move(t: float, seconds: float) -> float:
	# A short original A5 -> E6 cursor pulse. Each note has its own rounded
	# envelope; the four-millisecond gap keeps rapid movement articulate.
	return _crt_console_note(t, 880.0, 0.039, 0.20, 9.0) \
		+ _crt_console_note(t - 0.043, 1318.510228, seconds - 0.043, 0.18, 9.0)


func _sample_crt_select(t: float, seconds: float) -> float:
	# A5 / C6 / E6 acknowledges an accepted launch in the console's own A-minor
	# color. This is a one-shot SFX, independent of the music director and RNG.
	return _crt_console_note(t, 880.0, 0.085, 0.20, 4.5) \
		+ _crt_console_note(t - 0.090, 1046.502261, 0.085, 0.19, 4.5) \
		+ _crt_console_note(t - 0.180, 1318.510228, seconds - 0.180, 0.18, 4.5)


func _crt_console_note(local: float, frequency: float, seconds: float, strength: float, decay: float) -> float:
	if local < 0.0 or local >= seconds or seconds <= 0.0:
		return 0.0
	# A softened pulse with finite odd harmonics stays below Nyquist at 22 kHz.
	# Unlike a hard square wave, this retains console character without a sharp
	# click or an aliased edge; no random stream or mutable synthesis state.
	var phase := TAU * frequency * local
	var pulse := (sin(phase) + sin(phase * 3.0) * 0.20 + sin(phase * 5.0) * 0.06) / 1.26
	var envelope := _decay_env(local, seconds, 0.002, minf(0.055, seconds * 0.40))
	return pulse * envelope * exp(-local * decay) * strength


func _sample_button(t: float, frame: int, seconds: float) -> float:
	var press := _cabinet_button_click(t, frame, 3, 0.92)
	var return_tick := _cabinet_button_click(t - 0.052, frame + 17, 19, 0.38)
	return (press + return_tick) * _decay_env(t, seconds, 0.001, 0.070)


func _sample_drink_consumed(t: float, frame: int, seconds: float) -> float:
	var glass_lift := _glass_tick(t, frame, 1709, 0.60)
	var sip_window := _pulse_window(t, 0.055, 0.270)
	var liquid := (_soft_noise(frame, 1711, 3) - _soft_noise(frame, 1721, 17)) * 0.075 * _pulse_train(t, 18.0, 0.70) * sip_window
	var pour := _warm_tone(t, lerpf(260.0, 122.0, clampf(t / 0.30, 0.0, 1.0)), 0.28) * 0.030 * sip_window
	var bubbles := _rounded_bell(t, 520.0 + 70.0 * sin(TAU * 4.7 * t), 0.09, 0.008) * 0.040 * _pulse_train(t, 13.0, 0.22) * sip_window
	var swallow_t := t - 0.270
	var swallow := 0.0
	if swallow_t >= 0.0:
		var swallow_progress := clampf(swallow_t / 0.24, 0.0, 1.0)
		var swallow_frequency := lerpf(175.0, 82.0, swallow_progress)
		var swallow_env := _decay_env(swallow_t, 0.25, 0.018, 0.13)
		swallow = (_warm_tone(swallow_t, swallow_frequency, 0.40) * 0.15 + _soft_noise(frame, 1913, 19) * 0.020) * swallow_env
	var settle := _glass_tick(t - 0.455, frame + 29, 1741, 0.45)
	return glass_lift + liquid + pour + bubbles + swallow + settle


func _sample_phone_call(t: float, frame: int, seconds: float) -> float:
	var dial_click := 0.0
	if t <= 0.040:
		var click_env := 1.0 - clampf(t / 0.040, 0.0, 1.0)
		dial_click = (sin(TAU * 880.0 * t) * 0.060 + _noise(frame, 6029) * 0.035) * click_env
	var ring_one := _telephone_ring_segment(t, frame, 0.025, 0.315)
	var ring_two := _telephone_ring_segment(t, frame + 2300, 0.425, 0.315)
	var line_hiss := _noise(frame, 6043) * 0.004 * _pulse_window(t, 0.04, seconds - 0.04)
	var cradle_tail_t := t - 0.96
	var cradle := 0.0
	if cradle_tail_t >= 0.0 and cradle_tail_t <= 0.12:
		var cradle_env := 1.0 - clampf(cradle_tail_t / 0.12, 0.0, 1.0)
		cradle = (sin(TAU * 135.0 * cradle_tail_t) * 0.060 + _noise(frame, 6053) * 0.012) * cradle_env
	return dial_click + ring_one + ring_two + line_hiss + cradle


func _sample_phone_out_of_service(t: float, frame: int, seconds: float) -> float:
	# Preserve the established call sound up to the unanswered line, then replace
	# its pickup/cradle tail with the three rising tones of a disconnected line.
	var dial_click := 0.0
	if t <= 0.040:
		var click_env := 1.0 - clampf(t / 0.040, 0.0, 1.0)
		dial_click = (sin(TAU * 880.0 * t) * 0.060 + _noise(frame, 6101) * 0.035) * click_env
	var ring_one := _telephone_ring_segment(t, frame, 0.025, 0.315)
	var ring_two := _telephone_ring_segment(t, frame + 2300, 0.425, 0.315)
	var line_hiss := _noise(frame, 6113) * 0.004 * _pulse_window(t, 0.04, 0.76)
	var disconnect_local := t - 0.775
	var disconnect_click := 0.0
	if disconnect_local >= 0.0 and disconnect_local <= 0.055:
		var click_decay := 1.0 - clampf(disconnect_local / 0.055, 0.0, 1.0)
		disconnect_click = (_noise(frame, 6121) * 0.050 + sin(TAU * 165.0 * disconnect_local) * 0.045) * click_decay
	var service_tone := _telephone_out_of_service_tone(t - 0.840, frame)
	return dial_click + ring_one + ring_two + line_hiss + disconnect_click + service_tone


func _telephone_out_of_service_tone(local: float, frame: int) -> float:
	if local < 0.0:
		return 0.0
	var tone_duration := 0.245
	var gap_duration := 0.035
	var segment_duration := tone_duration + gap_duration
	var tone_index := int(floor(local / segment_duration))
	if tone_index < 0 or tone_index >= 3:
		return 0.0
	var tone_local := local - float(tone_index) * segment_duration
	if tone_local < 0.0 or tone_local > tone_duration:
		return 0.0
	var frequencies := [950.0, 1400.0, 1800.0]
	var frequency := float(frequencies[tone_index])
	var attack := clampf(tone_local / 0.012, 0.0, 1.0)
	var release := clampf((tone_duration - tone_local) / 0.025, 0.0, 1.0)
	var envelope := minf(attack, release)
	var fundamental := sin(TAU * frequency * tone_local)
	var telephone_grit := sin(TAU * frequency * 0.5 * tone_local + 0.23) * 0.11 + _noise(frame, 6131 + tone_index * 17) * 0.008
	return (fundamental * 0.155 + telephone_grit) * envelope


func _sample_scratch_paper_foley_loop(t: float, frame: int, seconds: float) -> float:
	var coin_grit := _scratch_coin_grit(t, frame, seconds, 2719, 0.85)
	var latex_drag := _warm_tone(t, 72.0 + 12.0 * sin(TAU * 2.4 * t), 0.18) * 0.020
	return coin_grit + latex_drag


func _sample_scratch_box_pop(t: float, frame: int, seconds: float) -> float:
	var foil_snap := _pulse_window(t, 0.0, 0.038) * (_soft_noise(frame, 4547, 3) * 0.100 + _body_thump(t, seconds, 240.0, 0.16) * 0.16)
	var coin_lift := _inharmonic_coin_ping(t - 0.018, frame, 4561, 680.0, 0.26)
	var dust := _scratch_coin_grit(t, frame + 53, seconds, 4567, 0.34) * _pulse_window(t, 0.012, 0.100)
	return foil_snap + coin_lift + dust


func _sample_lever(t: float, frame: int, seconds: float) -> float:
	var handle_pull := _pulse_window(t, 0.0, 0.145) * _warm_tone(t, lerpf(96.0, 45.0, clampf(t / 0.145, 0.0, 1.0)), 0.30) * 0.28
	var ratchet := 0.0
	for i in range(5):
		var local := t - (0.032 + float(i) * 0.034)
		ratchet += _clay_chip_clack(local, frame + i * 41, 11 + i * 13, 0.34)
	var spring_local := t - 0.170
	var spring := 0.0
	if spring_local >= 0.0:
		spring = sin(TAU * lerpf(18.0, 8.0, clampf(spring_local / 0.14, 0.0, 1.0)) * spring_local) * _rounded_bell(spring_local, 360.0, 0.16, 0.003) * 0.090
	var return_clunk := _pulse_window(t, 0.255, 0.075) * (_body_thump(t - 0.255, 0.10, 92.0, 0.45) + _soft_noise(frame, 31, 5) * 0.080)
	return (handle_pull + ratchet + spring + return_clunk) * _decay_env(t, seconds, 0.004, 0.260)


func _sample_nudge(t: float, frame: int, seconds: float) -> float:
	var thump := _body_thump(t, seconds, 72.0, 0.38) * 0.92
	var rattle := _soft_noise(frame, 29, 5) * 0.12 * _pulse_train(t, 20.0, 0.45) * _decay_env(t, seconds, 0.012, 0.260)
	var buzz := _warm_tone(t, 104.0, 0.25) * 0.060 * _decay_env(t, seconds, 0.012, 0.240)
	return thump + rattle + buzz


func _sample_reel_loop(t: float, frame: int, seconds: float) -> float:
	var local := fposmod(t, seconds)
	var motor := _warm_tone(t, 58.0, 0.34) * 0.044 + _warm_tone(t, 116.0, 0.20) * 0.020
	var tick_phase := fposmod(local * 18.0, 1.0)
	var detent := _pulse_window(tick_phase, 0.0, 0.115) * (_clay_chip_clack(tick_phase * 0.035, frame, 41, 0.28) + _soft_noise(frame, 43, 5) * 0.018)
	var belt := (_soft_noise(frame, 53, 17) - _soft_noise(frame, 59, 29)) * 0.016
	return motor + detent + belt


func _sample_reel_stop(t: float, frame: int, seconds: float) -> float:
	var brake := _clay_chip_clack(t, frame, 61, 0.92)
	var detent := _clay_chip_clack(t - 0.055, frame + 23, 67, 0.56)
	var lock := _pulse_window(t, 0.070, 0.110) * _warm_tone(t - 0.070, lerpf(190.0, 82.0, clampf((t - 0.070) / 0.11, 0.0, 1.0)), 0.28) * 0.16
	return (brake + detent + lock) * _decay_env(t, seconds, 0.001, 0.170)


func _sample_buffalo_button(t: float, frame: int, seconds: float) -> float:
	var click := _sample_button(t, frame, seconds) * 0.60
	var wood := _body_thump(t, seconds, 120.0, 0.22) * 0.55
	return click + wood + _soft_noise(frame, 211, 7) * 0.025 * _pulse_window(t, 0.0, 0.050)


func _sample_digital_button(t: float, frame: int, seconds: float) -> float:
	var plastic := _cabinet_button_click(t, frame, 223, 0.55)
	var chirp := _rounded_bell(t, 760.0, 0.050, 0.004) * 0.050 * _pulse_window(t, 0.0, 0.045)
	return plastic + chirp + _soft_noise(frame, 229, 5) * 0.010


func _sample_buffalo_reel_loop(t: float, frame: int, seconds: float) -> float:
	var rumble := _warm_tone(t, 38.0, 0.40) * 0.052 + _warm_tone(t, 76.0, 0.25) * 0.025
	var hoof_phase := fposmod(t * 7.0, 1.0)
	var hoof := _pulse_window(hoof_phase, 0.0, 0.22) * (_body_thump(t, seconds, 108.0, 0.18) * 0.34 + _soft_noise(frame, 233, 5) * 0.040)
	var belt := _sample_reel_loop(t, frame, seconds) * 0.28
	return rumble + hoof + belt


func _sample_digital_reel_loop(t: float, frame: int, seconds: float) -> float:
	var carrier := _warm_tone(t, 138.0, 0.30) * 0.034 + _warm_tone(t, 276.0, 0.20) * 0.020
	var shimmer := _rounded_bell(t, 620.0 + 52.0 * sin(TAU * 1.4 * t), 0.20, 0.010) * 0.022
	var data_tick := _pulse_train(t, 18.0, 0.48) * (_rounded_bell(t, 680.0, 0.08, 0.004) * 0.036 + _soft_noise(frame, 241, 7) * 0.020)
	return carrier + shimmer + data_tick


func _sample_buffalo_reel_stop(t: float, frame: int, seconds: float) -> float:
	var thud := _body_thump(t, seconds, 88.0, 0.44) * _decay_env(t, seconds, 0.002, 0.150)
	var latch := _pulse_window(t, 0.055, 0.13) * (_soft_noise(frame, 251, 5) * 0.11 + _warm_tone(t, 180.0, 0.28) * 0.15)
	var dust := _soft_noise(frame, 257, 11) * 0.040 * _decay_env(t, seconds, 0.010, 0.180)
	return thud + latch + dust


func _sample_gold_coin_tease(t: float, frame: int, seconds: float) -> float:
	var coin := _inharmonic_coin_ping(t, frame, 269, 610.0, 1.0)
	var table := _body_thump(t, seconds, 110.0, 0.18) * _decay_env(t, seconds, 0.002, 0.180)
	return coin + table


func _sample_double_gold_coin_tease(t: float, frame: int, seconds: float) -> float:
	var first := _sample_gold_coin_tease(t, frame, seconds) * 0.82
	var local := t - 0.13
	var second := 0.0
	if local >= 0.0:
		second = _sample_gold_coin_tease(local, frame + 17, maxf(0.01, seconds - 0.13)) * 1.05
	var rise := _rounded_bell(t, lerpf(240.0, 520.0, clampf(t / seconds, 0.0, 1.0)), 0.52, 0.020) * 0.085
	return first + second + rise


func _sample_digital_reel_stop(t: float, frame: int, seconds: float) -> float:
	var zip := _rounded_bell(t, lerpf(760.0, 360.0, clampf(t / 0.09, 0.0, 1.0)), 0.10, 0.004) * 0.13
	var lock := _pulse_window(t, 0.060, 0.060) * _rounded_bell(t, 540.0, 0.08, 0.004) * 0.10
	var static_tick := _soft_noise(frame, 263, 5) * 0.045 * _pulse_window(t, 0.018, 0.070)
	return zip + lock + static_tick


func _sample_bonus_start_buffalo(t: float, frame: int, seconds: float) -> float:
	var horn := _warm_tone(t, lerpf(150.0, 92.0, clampf(t / seconds, 0.0, 1.0)), 0.44) * 0.20 * _decay_env(t, seconds, 0.020, 0.360)
	var stampede := _pulse_train(t, 10.0, 0.62) * (_warm_tone(t, 78.0, 0.34) * 0.14 + _soft_noise(frame, 271, 7) * 0.065) * _decay_env(t, seconds, 0.012, 0.380)
	var token := _rounded_bell(t, 520.0, 0.14, 0.006) * 0.060 * _pulse_window(t, 0.22, 0.12)
	return horn + stampede + token


func _sample_bonus_start_digital(t: float, frame: int, seconds: float) -> float:
	var sweep := _rounded_bell(t, lerpf(260.0, 760.0, clampf(t / seconds, 0.0, 1.0)), 0.34, 0.014) * 0.15
	var glitch := _sample_digital_glitch(t, frame, seconds) * 0.32
	var gate := _pulse_train(t, 14.0, 0.48) * _rounded_bell(t, 640.0, 0.10, 0.006) * 0.030
	return sweep + glitch + gate


func _sample_bonus_step_buffalo(t: float, frame: int, seconds: float) -> float:
	var hoof := _sample_buffalo_reel_stop(t, frame, seconds) * 0.62
	var token := _rounded_bell(t, 460.0, 0.16, 0.006) * 0.090 * _decay_env(t, seconds, 0.004, 0.150)
	return hoof + token


func _sample_bonus_step_digital(t: float, frame: int, seconds: float) -> float:
	var arpeggio := 0.0
	var notes := [523.25, 659.25, 783.99]
	for i in range(notes.size()):
		var local := t - float(i) * 0.045
		if local >= 0.0:
			arpeggio += _rounded_bell(local, float(notes[i]), 0.20, 0.006) * 0.080 * _decay_env(local, 0.18, 0.004, 0.130)
	return arpeggio + _soft_noise(frame, 281, 7) * 0.012 * _decay_env(t, seconds, 0.006, 0.180)


func _sample_digital_glitch(t: float, frame: int, seconds: float) -> float:
	var gate := _pulse_train(t, 22.0, 0.56)
	var bit := _rounded_bell(t, 360.0 + float((frame * 37) % 220), 0.08, 0.004) * 0.060
	var snap := _pulse_window(t, 0.0, 0.050) * (_soft_noise(frame, 293, 3) * 0.12 + _rounded_bell(t, 720.0, 0.07, 0.004) * 0.060)
	return (bit * gate + snap) * _decay_env(t, seconds, 0.002, 0.210)


func _sample_bonus_start(t: float, frame: int, seconds: float) -> float:
	var plunger := _pulse_window(t, 0.0, 0.25) * _rounded_bell(t, lerpf(180.0, 520.0, clampf(t / 0.25, 0.0, 1.0)), 0.30, 0.012) * 0.15
	var spring := sin(TAU * 11.0 * t) * _rounded_bell(t, 560.0, 0.32, 0.014) * 0.070
	var launch := _pulse_window(t, 0.24, 0.12) * (_soft_noise(frame, 71, 5) * 0.11 + _rounded_bell(t, 640.0, 0.12, 0.006) * 0.080)
	return plunger + spring + launch


func _sample_bumper(t: float, frame: int, seconds: float) -> float:
	var solenoid := _body_thump(t, seconds, 155.0, 0.34) * _pulse_window(t, 0.0, 0.115)
	var rubber_pop := _rounded_bell(t, lerpf(760.0, 420.0, clampf(t / 0.13, 0.0, 1.0)), 0.15, 0.003) * 0.16
	var contact := _soft_noise(frame, 83, 3) * 0.055 * _pulse_window(t, 0.0, 0.040)
	var rebound := _rounded_bell(t - 0.066, 540.0, 0.11, 0.003) * 0.070
	return solenoid + rubber_pop + contact + rebound


func _sample_pinball_money_ding(t: float, frame: int, seconds: float) -> float:
	var notes := [523.25, 659.25, 783.99]
	var sample := 0.0
	for i in range(notes.size()):
		var local := t - float(i) * 0.052
		if local < 0.0:
			continue
		sample += _win_bell(local, frame + i * 13, 89 + i * 19, float(notes[i]), 0.74)
	var body := _warm_tone(t, 261.63, 0.38) * 0.045 * _decay_env(t, seconds, 0.012, 0.260)
	var strike := _soft_noise(frame, 89, 5) * 0.022 * _pulse_window(t, 0.0, 0.040)
	return (sample + body + strike) * _decay_env(t, seconds, 0.002, 0.300)


func _sample_jackpot_hit(t: float, frame: int, seconds: float) -> float:
	var bell := 0.0
	for i in range(3):
		var local := t - float(i) * 0.060
		if local >= 0.0:
			bell += _win_bell(local, frame + i * 17, 91 + i * 23, 659.25 + float(i) * 110.0, 0.70)
	var coins := _sample_coin_cascade(t, frame, seconds, 4) * 0.42
	return bell + coins


func _sample_coin_cascade(t: float, frame: int, seconds: float, count: int) -> float:
	var sample := 0.0
	for i in range(count):
		var scatter := float((i * 37) % 23) * 0.0015
		var start := 0.024 + float(i) * seconds / float(count + 1) + scatter
		var local := t - start
		if local < 0.0:
			continue
		var freq := 470.0 + float((i * 113) % 520)
		sample += _inharmonic_coin_ping(local, frame + i * 31, 97 + i * 17, freq, 0.72)
		var tabletop := _soft_noise(frame + i * 19, 101, 5) * 0.012 * _pulse_window(local, 0.030, 0.065)
		sample += tabletop
	return sample * _decay_env(t, seconds, 0.006, seconds * 0.82)


func _sample_bonus_total(t: float, frame: int, seconds: float) -> float:
	var arp_notes := [523.25, 659.25, 783.99, 1046.50]
	var sample := _sample_coin_cascade(t, frame, seconds, 9) * 0.74
	for i in range(arp_notes.size()):
		var start := float(i) * 0.085
		var local := t - start
		if local >= 0.0:
			sample += _rounded_bell(local, float(arp_notes[i]), 0.36, 0.008) * 0.080 * _decay_env(local, 0.36, 0.008, 0.280)
	return sample


func _sample_jackpot(t: float, frame: int, seconds: float) -> float:
	var notes := [392.0, 523.25, 659.25, 783.99, 1046.5, 1318.5]
	var sample := _sample_coin_cascade(t, frame, seconds, 16) * 0.58
	for i in range(notes.size()):
		var start := float(i) * 0.105
		var local := t - start
		if local < 0.0:
			continue
		sample += _win_bell(local, frame + i * 29, 121 + i * 11, float(notes[i]), 0.78)
	sample += _warm_tone(t, 196.0, 0.36) * 0.050 * _decay_env(t, seconds, 0.020, seconds * 0.90)
	return sample


func _sample_lose(t: float, frame: int, seconds: float) -> float:
	var clunk := _body_thump(t, seconds, 98.0, 0.24) * 0.62
	var cabinet := _soft_noise(frame, 113, 7) * 0.055 * _pulse_window(t, 0.0, 0.070)
	return clunk + cabinet


func _sample_pull_tab_thump(t: float, frame: int, seconds: float) -> float:
	var thump := _body_thump(t, seconds, 82.0, 0.32) * _decay_env(t, seconds, 0.004, 0.190)
	var cardboard := _paper_friction(t, frame, 127, seconds, 0.70) * _pulse_window(t, 0.010, 0.105)
	var latch := _clay_chip_clack(t - 0.026, frame, 131, 0.34)
	var drop := _pulse_window(t, 0.140, 0.090) * (_soft_noise(frame, 137, 7) * 0.060 + _body_thump(t - 0.14, 0.12, 150.0, 0.22) * 0.30)
	return thump + cardboard + latch + drop


func _sample_pull_tab_click(t: float, frame: int, seconds: float) -> float:
	var tab_snap := _pulse_window(t, 0.0, 0.050) * (_soft_noise(frame, 125, 3) * 0.095 + _rounded_bell(t, 620.0, 0.070, 0.003) * 0.060)
	var paper_tear := _paper_friction(t - 0.030, frame + 17, 129, 0.12, 0.62)
	var spring := _warm_tone(t, 108.0, 0.22) * 0.040 * _decay_env(t, seconds, 0.006, 0.120)
	return (tab_snap + paper_tear + spring) * _decay_env(t, seconds, 0.002, 0.130)


func _sample_paper_peek(t: float, frame: int, seconds: float) -> float:
	var crinkle := _paper_friction(t, frame, 137, seconds, 0.82)
	var bend := _warm_tone(t, 190.0, 0.26) * 0.034 * _decay_env(t, seconds, 0.008, 0.130)
	return crinkle + bend


func _sample_paper_peel(t: float, frame: int, seconds: float) -> float:
	var tear := _paper_friction(t, frame, 149, seconds, 1.10) * _pulse_train(t, 46.0, 0.65)
	var zipper := _warm_tone(t, lerpf(320.0, 210.0, clampf(t / seconds, 0.0, 1.0)), 0.20) * 0.038 * _decay_env(t, seconds, 0.006, 0.260)
	var snap := _pulse_window(t, 0.225, 0.055) * (_soft_noise(frame, 151, 5) * 0.070 + _rounded_bell(t, 520.0, 0.08, 0.004) * 0.040)
	return tear + zipper + snap


func _sample_blackjack_card(t: float, frame: int, seconds: float) -> float:
	var slide := _paper_friction(t, frame, 163, seconds, 0.72) * _pulse_train(t, 54.0, 0.58)
	var snap := _pulse_window(t, 0.070, 0.060) * (_rounded_bell(t, 430.0, 0.08, 0.003) * 0.060 + _soft_noise(frame, 167, 5) * 0.090)
	var felt := _warm_tone(t, lerpf(132.0, 70.0, clampf(t / seconds, 0.0, 1.0)), 0.18) * 0.038 * _decay_env(t, seconds, 0.004, 0.110)
	return slide + snap + felt


func _sample_blackjack_chip(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	for i in range(4):
		var start := 0.012 + float(i) * 0.050
		var local := t - start
		sample += _clay_chip_clack(local, frame + i * 23, 173 + i * 17, 0.62)
	var stack := _body_thump(t, seconds, 112.0, 0.18) * 0.22
	return (sample + stack) * _decay_env(t, seconds, 0.002, 0.260)


func _sample_blackjack_felt(t: float, frame: int, seconds: float) -> float:
	var tap := _body_thump(t, seconds, 118.0, 0.20) * 0.58
	var cloth := _soft_noise(frame, 181, 7) * 0.040 * _pulse_window(t, 0.0, 0.100)
	return tap + cloth


func _sample_blackjack_payout(t: float, frame: int, seconds: float) -> float:
	var chips := 0.0
	for i in range(8):
		chips += _clay_chip_clack(t - (0.030 + float(i) * 0.066), frame + i * 17, 199 + i * 11, 0.50)
	var table := _warm_tone(t, 96.0, 0.28) * 0.060 * _decay_env(t, seconds, 0.012, 0.540)
	var accent := 0.0
	for i in range(3):
		var start := 0.11 + float(i) * 0.12
		var local := t - start
		if local >= 0.0:
			accent += _clay_chip_clack(local, frame + i * 21, 211 + i * 13, 0.34)
	return chips + table + accent


func _sample_blackjack_bust(t: float, frame: int, seconds: float) -> float:
	var thud := _body_thump(t, seconds, 102.0, 0.25) * 0.70
	var scrape := _soft_noise(frame, 191, 5) * 0.080 * _pulse_train(t, 34.0, 0.48) * _decay_env(t, seconds, 0.008, 0.260)
	var low := _warm_tone(t, 42.0, 0.18) * 0.090 * _decay_env(t, seconds, 0.012, 0.320)
	return thud + scrape + low


func _sample_heat_gain(t: float, frame: int, seconds: float) -> float:
	# Rounded two-note radio acknowledgement with a quiet low-frequency pulse.
	# Avoiding sharp noise and heavy bass keeps it distinct from damage/blood SFX.
	var progress := clampf(t / maxf(0.001, seconds), 0.0, 1.0)
	var scan := _warm_tone(t, lerpf(310.0, 460.0, progress), 0.20) * 0.090 * _decay_env(t, seconds, 0.012, 0.250)
	var first := _rounded_bell(t, 430.0, 0.14, 0.012) * 0.105
	var second_local := t - 0.082
	var second := _rounded_bell(second_local, 560.0, 0.13, 0.010) * 0.070 if second_local >= 0.0 else 0.0
	var radio_texture := _soft_noise(frame, 607, 17) * 0.018 * _pulse_train(t, 25.0, 0.38) * _decay_env(t, seconds, 0.008, 0.220)
	var pulse := _body_thump(t, seconds, 78.0, 0.10) * 0.105
	return scan + first + second + radio_texture + pulse


func _sample_blackjack_peek(t: float, frame: int, seconds: float) -> float:
	var card_lift := _sample_paper_peek(t, frame, seconds) * 0.72
	var sting := _rounded_bell(t, lerpf(720.0, 430.0, clampf(t / seconds, 0.0, 1.0)), 0.16, 0.008) * 0.045
	var tension := _warm_tone(t, 72.0, 0.24) * 0.040 * _decay_env(t, seconds, 0.020, 0.210)
	return card_lift + sting + tension


func _sample_blackjack_count(t: float, frame: int, seconds: float) -> float:
	var blip := _rounded_bell(t, lerpf(420.0, 610.0, clampf(t / seconds, 0.0, 1.0)), 0.13, 0.008) * 0.085
	var tick := _pulse_window(t, 0.055, 0.040) * (_rounded_bell(t, 680.0, 0.07, 0.004) * 0.060 + _soft_noise(frame, 197, 5) * 0.030)
	return blip + tick


func _sample_blackjack_distraction(t: float, frame: int, seconds: float) -> float:
	var glass := _glass_tick(t, frame, 211, 0.62) + _glass_tick(t - 0.095, frame + 23, 223, 0.38)
	var chatter := _soft_noise(frame, 211, 11) * 0.055 * _pulse_train(t, 20.0, 0.56) * _decay_env(t, seconds, 0.012, 0.360)
	var bump := _body_thump(t, seconds, 140.0, 0.18) * 0.38
	return glass + chatter + bump


func _sample_rounded_cabinet_click(t: float, frame: int, seconds: float) -> float:
	return _cabinet_button_click(t, frame, 503, 0.72) * _decay_env(t, seconds, 0.001, 0.090)


func _sample_roulette_chip_select(t: float, frame: int, seconds: float) -> float:
	var snap := _clay_chip_clack(t, frame, 337, 0.76)
	var ceramic := _clay_chip_clack(t - 0.038, frame + 19, 347, 0.34)
	var tray := _body_thump(t, seconds, 132.0, 0.12) * 0.18
	return (snap + ceramic + tray) * _decay_env(t, seconds, 0.001, 0.120)


func _sample_roulette_chip_place(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	var starts := [0.0, 0.038, 0.082]
	for i in range(starts.size()):
		var local := t - float(starts[i])
		sample += _clay_chip_clack(local, frame + i * 19, 347 + i * 17, 0.55)
	var felt := _warm_tone(t, 88.0, 0.30) * 0.060 * _decay_env(t, seconds, 0.004, 0.210)
	return (sample + felt) * _decay_env(t, seconds, 0.001, 0.240)


func _sample_roulette_chip_lift(t: float, frame: int, seconds: float) -> float:
	var scrape := _soft_noise(frame, 359, 3) * 0.050 * _pulse_train(t, 42.0, 0.48) * _decay_env(t, seconds, 0.006, 0.140)
	var click := _clay_chip_clack(t - 0.070, frame, 367, 0.46)
	var felt := _warm_tone(t, 74.0, 0.26) * 0.038 * _decay_env(t, seconds, 0.006, 0.170)
	return scrape + click + felt


func _sample_roulette_chip_stack(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	for i in range(7):
		var local := t - (0.012 + float(i) * 0.044)
		sample += _clay_chip_clack(local, frame + i * 29, 373 + i * 17, 0.48)
	var stack_body := _warm_tone(t, 112.0, 0.28) * 0.060 * _decay_env(t, seconds, 0.006, 0.320)
	return (sample + stack_body) * _decay_env(t, seconds, 0.001, 0.360)


func _sample_roulette_chip_sweep(t: float, frame: int, seconds: float) -> float:
	var scrape := _soft_noise(frame, 389, 3) * 0.090 * _pulse_train(t, 48.0, 0.62) * _decay_env(t, seconds, 0.008, 0.380)
	var sample := scrape + _warm_tone(t, 62.0, 0.22) * 0.060 * _decay_env(t, seconds, 0.010, 0.420)
	for i in range(6):
		var local := t - (0.030 + float(i) * 0.058)
		sample += _clay_chip_clack(local, frame + i * 31, 397 + i * 19, 0.38)
	return sample


func _sample_roulette_rotor_launch(t: float, frame: int, seconds: float) -> float:
	var hand_push := _body_thump(t, seconds, 76.0, 0.28) * 0.48
	var wood := _soft_noise(frame, 409, 7) * 0.036 * _pulse_train(t, 30.0, 0.52) * _decay_env(t, seconds, 0.012, 0.420)
	var spindle := _warm_tone(t, lerpf(108.0, 156.0, clampf(t / seconds, 0.0, 1.0)), 0.26) * 0.066 * _decay_env(t, seconds, 0.024, 0.500)
	var ball_throw := _pulse_window(t, 0.240, 0.110) * (_ivory_ball_tick(t - 0.240, frame, 419, 0.62) + _soft_noise(frame, 421, 5) * 0.025)
	return hand_push + wood + spindle + ball_throw


func _sample_roulette_ball_loop(t: float, frame: int, seconds: float) -> float:
	var local := fposmod(t, seconds)
	var tick_phase := fposmod(local * 30.0, 1.0)
	var tick := _pulse_window(tick_phase, 0.0, 0.115) * (_ivory_ball_tick(tick_phase * 0.028, frame, 431, 0.22) + _soft_noise(frame, 433, 5) * 0.010)
	var rim := _warm_tone(t, 92.0, 0.16) * 0.020 + _warm_tone(t, 184.0, 0.10) * 0.011
	var air := _soft_noise(frame, 439, 23) * 0.010
	var rotor := _warm_tone(t, 37.0, 0.16) * 0.016
	return tick + rim + air + rotor


func _sample_roulette_ball_rim_tick(t: float, frame: int, seconds: float) -> float:
	var ivory := _ivory_ball_tick(t, frame, 443, 0.72)
	var rail := _warm_tone(t, 230.0, 0.24) * 0.040 * _decay_env(t, seconds, 0.004, 0.120)
	var grain := _soft_noise(frame, 443, 5) * 0.030 * _pulse_window(t, 0.0, 0.055)
	return ivory + rail + grain


func _sample_roulette_ball_roll(t: float, frame: int, seconds: float) -> float:
	var tick_rate := lerpf(33.0, 13.0, clampf(t / seconds, 0.0, 1.0))
	var tick := _pulse_train(t, tick_rate, 0.28) * (_ivory_ball_tick(t, frame, 307, 0.40) + _soft_noise(frame, 309, 5) * 0.016)
	var rim := _warm_tone(t, 84.0, 0.20) * 0.030 + _warm_tone(t, 168.0, 0.13) * 0.016
	var hiss := _soft_noise(frame, 311, 17) * 0.014
	return (tick + rim + hiss) * _decay_env(t, seconds, 0.006, 0.240)


func _sample_roulette_ball_drop(t: float, frame: int, seconds: float) -> float:
	var whirr := _warm_tone(t, lerpf(220.0, 150.0, clampf(t / seconds, 0.0, 1.0)), 0.18) * 0.030 * _decay_env(t, seconds, 0.006, 0.280)
	var rail := _sample_roulette_ball_rim_tick(t, frame, seconds) * 0.68
	var diamonds := 0.0
	for i in range(4):
		var local := t - (0.105 + float(i) * 0.052)
		diamonds += _ivory_ball_tick(local, frame + i * 23, 449 + i * 17, 0.38)
	return whirr + rail + diamonds


func _sample_roulette_ball_scatter(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	for i in range(5):
		var start := 0.018 + float(i) * 0.052
		var local := t - start
		if local < 0.0:
			continue
		var click := _ivory_ball_tick(local, frame + i * 19, 317 + i * 11, 0.66)
		var body := _warm_tone(local, 190.0 - float(i) * 14.0, 0.20) * 0.038
		sample += (click + body) * _decay_env(local, 0.13, 0.001, 0.105)
	return sample * _decay_env(t, seconds, 0.002, 0.360)


func _sample_roulette_ball_bounce(t: float, frame: int, seconds: float) -> float:
	var sample := 0.0
	var starts := [0.0, 0.090, 0.178, 0.282, 0.404]
	for i in range(starts.size()):
		var local := t - float(starts[i])
		if local < 0.0:
			continue
		var strength := pow(0.72, float(i))
		var ivory := _ivory_ball_tick(local, frame + i * 31, 331 + i * 13, 0.72)
		var pocket := _warm_tone(local, 180.0 - float(i) * 14.0, 0.26) * 0.105
		var scrape := _soft_noise(frame + i * 31, 331, 5) * 0.040
		sample += (ivory + pocket + scrape) * strength * _decay_env(local, 0.17 + float(i) * 0.025, 0.001, 0.145)
	return sample * _decay_env(t, seconds, 0.001, 0.500)


func _sample_roulette_ball_pocket(t: float, frame: int, seconds: float) -> float:
	var clack := _pulse_window(t, 0.0, 0.075) * (_ivory_ball_tick(t, frame, 461, 0.72) + _soft_noise(frame, 461, 5) * 0.035)
	var pocket := _body_thump(t, seconds, 190.0, 0.26) * 0.62
	var settle := _pulse_window(t, 0.155, 0.110) * (_ivory_ball_tick(t - 0.155, frame + 17, 467, 0.38) + _soft_noise(frame, 467, 7) * 0.020)
	return (clack + pocket + settle) * _decay_env(t, seconds, 0.001, 0.360)


func _sample_roulette_dolly_tap(t: float, frame: int, seconds: float) -> float:
	var wood := _body_thump(t, seconds, 165.0, 0.18) * 0.42
	var tap := _pulse_window(t, 0.035, 0.060) * (_clay_chip_clack(t - 0.035, frame, 479, 0.30) + _soft_noise(frame, 479, 5) * 0.018)
	var felt := _soft_noise(frame, 487, 11) * 0.024 * _pulse_window(t, 0.0, 0.090)
	return wood + tap + felt


func _sample_roulette_payout(t: float, frame: int, seconds: float) -> float:
	var chips := _sample_roulette_chip_stack(t, frame, seconds) * 0.84
	var tray := _sample_roulette_chip_sweep(t, frame, seconds) * 0.42
	var accent := 0.0
	for i in range(4):
		var local := t - (0.180 + float(i) * 0.095)
		accent += _clay_chip_clack(local, frame + i * 19, 491 + i * 13, 0.34)
	return chips + tray + accent


func _telephone_ring_segment(t: float, frame: int, start: float, duration: float) -> float:
	var local := t - start
	if local < 0.0 or local > duration:
		return 0.0
	var attack := clampf(local / 0.018, 0.0, 1.0)
	var release := clampf((duration - local) / 0.045, 0.0, 1.0)
	var envelope := minf(attack, release)
	var warble_phase := sin(TAU * 12.5 * local)
	var tremolo := 0.58 + 0.42 * absf(sin(TAU * 18.0 * local))
	var tone_a := sin(TAU * 440.0 * local + warble_phase * 0.18)
	var tone_b := sin(TAU * 480.0 * local - warble_phase * 0.12 + 0.15)
	var striker := _noise(frame, 6071) * 0.020 * (1.0 - clampf(local / 0.022, 0.0, 1.0))
	return (tone_a * 0.52 + tone_b * 0.48) * envelope * tremolo * 0.145 + striker


func _sample_coin_pusher_motor(t: float, frame: int, seconds: float) -> float:
	var cycle := fposmod(t, seconds) / maxf(0.001, seconds)
	var load := 0.74 + sin(cycle * TAU) * 0.12
	var motor := _warm_tone(t, 54.0 + load * 8.0, 0.40) * 0.058
	var belt := _soft_noise(frame, 60621, 13) * 0.016 * (0.72 + absf(sin(cycle * TAU)) * 0.28)
	var detent := _body_thump(fposmod(t, seconds), seconds, 78.0, 0.06) if cycle < 0.10 else 0.0
	return motor + belt + detent


func _sample_coin_pusher_impact(t: float, frame: int, seconds: float, on_stack: bool) -> float:
	var base := 690.0 if on_stack else 940.0
	var ping := _inharmonic_coin_ping(t, frame, 60623 if on_stack else 60629, base, 0.86 if on_stack else 1.0)
	var bed := _body_thump(t, seconds, 126.0 if on_stack else 168.0, 0.11 if on_stack else 0.16)
	return ping + bed


func _sample_coin_pusher_slide(t: float, frame: int, seconds: float) -> float:
	var grit := _scratch_coin_grit(t, frame, seconds, 60631, 0.66) * _decay_env(t, seconds, 0.012, seconds * 0.78)
	var pile := _warm_tone(t, 92.0, 0.16) * 0.028 * _decay_env(t, seconds, 0.010, seconds * 0.70)
	return grit + pile


func _sample_coin_pusher_fall(t: float, frame: int, seconds: float) -> float:
	var flight := _soft_noise(frame, 60637, 17) * 0.018 * _pulse_window(t, 0.0, 0.16)
	var landing := _sample_coin_pusher_impact(t - 0.14, frame + 37, maxf(0.10, seconds - 0.14), false)
	return flight + landing


func _sample_coin_pusher_topple(t: float, frame: int, seconds: float) -> float:
	var result := _body_thump(t, seconds, 112.0, 0.16)
	for index in range(4):
		result += _inharmonic_coin_ping(t - float(index) * 0.052, frame + index * 29, 60641 + index * 7, 640.0 + float(index) * 75.0, 0.52)
	return result


func _sample_coin_pusher_ledge_tip(t: float, frame: int, seconds: float) -> float:
	var scrape := _scratch_coin_grit(t, frame, seconds, 60671, 0.34) * _pulse_window(t, 0.0, 0.11)
	var ring := _inharmonic_coin_ping(t - 0.09, frame + 17, 60679, 780.0, 0.62)
	return scrape + ring


func _sample_coin_pusher_tray(t: float, frame: int, seconds: float) -> float:
	var result := _body_thump(t, seconds, 118.0, 0.18)
	for index in range(9):
		var delay := float(index) * 0.061 + float((index * 17) % 5) * 0.008
		result += _inharmonic_coin_ping(t - delay, frame + index * 31, 60703 + index * 13, 610.0 + float((index * 97) % 330), 0.62)
	return result


func _sample_coin_pusher_gutter(t: float, frame: int, seconds: float) -> float:
	var swallow := _body_thump(t, seconds, 74.0, 0.26)
	var flat := _soft_noise(frame, 60733, 9) * 0.030 * _decay_env(t, seconds, 0.004, seconds * 0.58)
	return swallow + flat


func _sample_coin_pusher_shake(t: float, frame: int, seconds: float) -> float:
	var wood := _body_thump(t, seconds, 86.0, 0.30)
	var glass := _rounded_bell(t, 410.0, 0.18, 0.003) * 0.045
	var rattle := _soft_noise(frame, 60757, 5) * 0.040 * _pulse_train(t, 34.0, 0.42) * _decay_env(t, seconds, 0.004, seconds * 0.72)
	return wood + glass + rattle


func _sample_coin_pusher_chirp(t: float, frame: int, seconds: float) -> float:
	var first := _rounded_bell(t, 910.0, 0.09, 0.002) * 0.095
	var second := _rounded_bell(t - 0.10, 1210.0, 0.10, 0.002) * 0.080
	var relay := _soft_noise(frame, 60773, 3) * 0.018 * _pulse_window(t, 0.0, 0.018)
	return first + second + relay


func _sample_coin_pusher_alarm(t: float, frame: int, seconds: float) -> float:
	var pulse := 0.70 + 0.30 * signf(sin(TAU * 7.0 * t))
	var siren := (_warm_tone(t, 690.0 + sin(TAU * 2.3 * t) * 120.0, 0.12) * 0.105 + _warm_tone(t, 1035.0, 0.08) * 0.055) * pulse
	var relay := _soft_noise(frame, 60781, 3) * 0.025 * _pulse_train(t, 7.0, 0.16)
	return (siren + relay) * _decay_env(t, seconds, 0.008, seconds * 0.86)


func _inharmonic_coin_ping(local: float, frame: int, seed: int, base_frequency: float, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var strike := _soft_noise(frame, seed, 3) * 0.065 * _pulse_window(local, 0.0, 0.018)
	var env := _decay_env(local, 0.30, 0.002, 0.235)
	var p1 := sin(TAU * base_frequency * local)
	var p2 := sin(TAU * base_frequency * 2.62 * local + 0.17) * 0.46
	var p3 := sin(TAU * base_frequency * 3.83 * local + 0.31) * 0.24
	var p4 := sin(TAU * base_frequency * 5.07 * local + 0.43) * 0.12
	return ((p1 + p2 + p3 + p4) * 0.105 * env + strike) * strength


func _win_bell(local: float, frame: int, seed: int, base_frequency: float, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var strike := _soft_noise(frame, seed, 3) * 0.030 * _pulse_window(local, 0.0, 0.022)
	var bell := _rounded_bell(local, base_frequency, 0.42, 0.006) * 0.092
	var shimmer := sin(TAU * base_frequency * 2.01 * local + 0.12) * 0.026 * _decay_env(local, 0.50, 0.006, 0.400)
	return (bell + shimmer + strike) * strength


func _clay_chip_clack(local: float, frame: int, seed: int, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var edge := _soft_noise(frame, seed, 3) * 0.070 * _pulse_window(local, 0.0, 0.030)
	var body := _warm_tone(local, 176.0 + float(seed % 37), 0.16) * 0.085 * _decay_env(local, 0.13, 0.001, 0.095)
	var low := _body_thump(local, 0.14, 118.0 + float(seed % 23), 0.20)
	var faint_ring := sin(TAU * (330.0 + float(seed % 71)) * local) * 0.030 * _decay_env(local, 0.16, 0.002, 0.110)
	return (edge + body + low + faint_ring) * strength


func _cabinet_button_click(local: float, frame: int, seed: int, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var cap_snap := _soft_noise(frame, seed, 3) * 0.065 * _pulse_window(local, 0.0, 0.026)
	var plunger := _body_thump(local, 0.11, 138.0 + float(seed % 19), 0.20)
	var plastic := _rounded_bell(local, 360.0 + float(seed % 90), 0.070, 0.003) * 0.035
	return (cap_snap + plunger + plastic) * _decay_env(local, 0.10, 0.001, 0.080) * strength


func _paper_friction(t: float, frame: int, seed: int, seconds: float, strength: float) -> float:
	if t < 0.0 or t > seconds:
		return 0.0
	var fibers := (_soft_noise(frame, seed, 3) - _soft_noise(frame, seed + 7, 13)) * 0.062
	var crinkle := _soft_noise(frame, seed + 17, 5) * 0.040 * _pulse_train(t, 38.0, 0.54)
	return (fibers + crinkle) * _decay_env(t, seconds, 0.006, seconds * 0.78) * strength


func _scratch_coin_grit(t: float, frame: int, seconds: float, seed: int, strength: float) -> float:
	if t < 0.0 or t > seconds:
		return 0.0
	var coarse := (_soft_noise(frame, seed, 3) - _soft_noise(frame, seed + 11, 23)) * 0.064
	var latex := _soft_noise(frame, seed + 23, 5) * 0.038 * _pulse_train(t, 54.0, 0.58)
	var foil_edge := _inharmonic_coin_ping(fposmod(t, 0.082), frame, seed + 41, 860.0, 0.16) * _pulse_train(t, 13.0, 0.20)
	return (coarse + latex + foil_edge) * strength


func _ivory_ball_tick(local: float, frame: int, seed: int, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var tick := _rounded_bell(local, 760.0 + float(seed % 80), 0.060, 0.002) * 0.075
	var hard_edge := _soft_noise(frame, seed, 3) * 0.045 * _pulse_window(local, 0.0, 0.018)
	var wheel := _warm_tone(local, 210.0 + float(seed % 30), 0.14) * 0.026 * _decay_env(local, 0.09, 0.001, 0.070)
	return (tick + hard_edge + wheel) * strength


func _glass_tick(local: float, frame: int, seed: int, strength: float) -> float:
	if local < 0.0:
		return 0.0
	var glass := _rounded_bell(local, 720.0 + float(seed % 90), 0.18, 0.006) * 0.070
	var high := _rounded_bell(local, 1180.0 + float(seed % 170), 0.12, 0.004) * 0.035
	var contact := _soft_noise(frame, seed + 5, 3) * 0.024 * _pulse_window(local, 0.0, 0.020)
	return (glass + high + contact) * strength


func _clear_markers_with_prefix(prefix: String) -> void:
	for marker in _played_markers.keys():
		if str(marker).begins_with(prefix):
			_played_markers.erase(marker)


func _decay_env(t: float, seconds: float, attack: float, release: float) -> float:
	if t < 0.0 or t > seconds:
		return 0.0
	var attack_part := 1.0 if attack <= 0.0 else clampf(t / attack, 0.0, 1.0)
	var release_part := 1.0 if release <= 0.0 else clampf((seconds - t) / release, 0.0, 1.0)
	return minf(attack_part, release_part)


func _pulse_window(t: float, start: float, duration: float) -> float:
	if t < start or t > start + duration or duration <= 0.0:
		return 0.0
	var p := clampf((t - start) / duration, 0.0, 1.0)
	return sin(p * PI)


func _pulse_train(t: float, rate: float, width: float) -> float:
	var phase := fposmod(t * rate, 1.0)
	if phase > width:
		return 0.0
	return 1.0 - phase / maxf(0.001, width)


func _warm_tone(t: float, frequency: float, harmonic_mix: float = 0.35) -> float:
	var base := sin(TAU * frequency * t)
	var second := sin(TAU * frequency * 2.0 * t + 0.18) * harmonic_mix * 0.42
	var third := sin(TAU * frequency * 3.0 * t + 0.31) * harmonic_mix * 0.16
	return (base + second + third) / (1.0 + harmonic_mix * 0.58)


func _rounded_bell(t: float, frequency: float, release: float, attack: float = 0.004) -> float:
	if t < 0.0:
		return 0.0
	var env := _decay_env(t, release, attack, release)
	var body := _warm_tone(t, frequency, 0.30)
	var soft_partial := sin(TAU * frequency * 1.498 * t + 0.2) * 0.18
	return (body + soft_partial) * env


func _body_thump(t: float, seconds: float, frequency: float, amount: float = 0.28) -> float:
	if t < 0.0:
		return 0.0
	var progress := clampf(t / maxf(0.001, seconds), 0.0, 1.0)
	var swept := lerpf(frequency, maxf(28.0, frequency * 0.42), progress)
	return _warm_tone(t, swept, 0.22) * amount * _decay_env(t, seconds, 0.004, seconds * 0.62)


func _soft_noise(frame: int, seed: int, stride: int = 5) -> float:
	var current := _noise(frame, seed)
	var previous := _noise(frame - stride, seed + 17)
	var older := _noise(frame - stride * 2, seed + 31)
	return current * 0.50 + previous * 0.32 + older * 0.18


func _noise(frame: int, seed: int) -> float:
	var n := int((frame * 1103515245 + seed * 12345) & 0x7fffffff)
	return (float(n % 2000) / 1000.0) - 1.0


func _write_i16(data: PackedByteArray, byte_index: int, value: float) -> void:
	var sample := int(clampf(value, -1.0, 1.0) * 32767.0)
	if sample < 0:
		sample += 65536
	if byte_index < 0 or byte_index + 1 >= data.size():
		return
	data[byte_index] = sample & 0xff
	data[byte_index + 1] = (sample >> 8) & 0xff


func _soft_limit(value: float) -> float:
	var amount := absf(value)
	if amount <= 0.72:
		return value
	return value / (1.0 + (amount - 0.72) * 0.80)


func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _running_headless() -> bool:
	return DisplayServer.get_name().to_lower() == "headless"
