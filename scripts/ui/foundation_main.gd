class_name FoundationMain
extends Control

const CoachGuidance := preload("res://scripts/ui/foundation/coach_guidance.gd")
const GameAudio := preload("res://scripts/ui/foundation/game_audio.gd")
const InputPolicy := preload("res://scripts/ui/foundation/input_policy.gd")
const MainMenu := preload("res://scripts/ui/foundation/main_menu.gd")
const NumbersDesk := preload("res://scripts/ui/foundation/numbers_desk.gd")
const ObjectPanel := preload("res://scripts/ui/foundation/object_panel.gd")
const PopupChoices := preload("res://scripts/ui/foundation/popup_choices.gd")
const Practice := preload("res://scripts/ui/foundation/practice.gd")
const RoomWorkshop := preload("res://scripts/ui/foundation/room_workshop.gd")
const RunConfiguration := preload("res://scripts/ui/foundation/run_configuration.gd")
const SceneOverlays := preload("res://scripts/ui/foundation/scene_overlays.gd")
const ScriptLoader := preload("res://scripts/ui/foundation/script_loader.gd")
const Settings := preload("res://scripts/ui/foundation/settings.gd")
const StatusHud := preload("res://scripts/ui/foundation/status_hud.gd")
const UiRecovery := preload("res://scripts/ui/foundation/ui_recovery.gd")
const UiStyle := preload("res://scripts/ui/foundation/ui_style.gd")
const ViewSnapshots := preload("res://scripts/ui/foundation/view_snapshots.gd")

const ItemIconArt := preload("res://scripts/ui/item_icon_art.gd")

const PersistencePathsScript := preload("res://scripts/core/persistence_paths.gd")

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const GameModuleRegistryScript := preload("res://scripts/core/game_module_registry.gd")
const GameRitualRuntimeScript := preload("res://scripts/core/game_ritual_runtime.gd")
const MoneyFeedbackViewModelScript := preload("res://scripts/ui/money_feedback_view_model.gd")
const WebSaveDurabilityBridgeScript := preload("res://scripts/ui/web_save_durability_bridge.gd")
const NightBusSelector := preload("res://scripts/ui/night_bus_selector.gd")
const TravelJourneyReceiptScript := preload("res://scripts/core/travel_journey_receipt.gd")
const TravelCinematicOverlayScript := preload("res://scripts/ui/travel_cinematic_overlay.gd")
const CharacterAppearanceSnapshotScript := preload("res://scripts/ui/character_appearance_snapshot.gd")

const ScenarioSemanticViewModelScript := preload("res://scripts/ui/scenario_semantic_view_model.gd")
const PlayerTextScript := preload("res://scripts/ui/player_text.gd")
const SupportDiagnosticsScript := preload("res://scripts/ui/support_diagnostics.gd")
const BuildIdentityScript := preload("res://scripts/core/build_identity.gd")
const CharacterOfferModelScript := preload("res://scripts/core/character_offer_model.gd")

const DEFAULT_SEED := "FOUNDATION-UI-SEED"
const AUTOSAVE_SLOT := "foundation_ui_autosave"
const TERMINAL_RESUME_CHECKPOINT_FLAG := "terminal_resume_checkpoint_saved"
const TERMINAL_PERSISTENCE_RECEIPT_FLAG := "_terminal_persistence_receipt"
const ACTION_CATEGORY_GAMES := "games"
const ACTION_CATEGORY_EVENTS := "events"
const ACTION_CATEGORY_ITEMS := "items"
const ACTION_CATEGORY_TRAVEL := "travel"
const TICKET_CASHIERS := {
	"pull_tabs": {"hook_id": "ticket_redeemer", "action_id": "redeem_pull_tab_winners"},
	"scratch_tickets": {"hook_id": "scratch_ticket_clerk", "action_id": "redeem_scratch_winners"},
}
const ScratchVendorTermsScript := preload("res://scripts/core/scratch_vendor_terms.gd")
const WEB_GAME_SCRIPT_BUNDLE_PATH := "res://scripts/core/web_game_script_bundle.gd"
const SCRATCH_TICKETS_MODULE_PATH := "res://scripts/games/scratch_tickets.gd"
const WEB_CABINET_LOAD_ORDER := {
	"slot": GameModuleRegistryScript.SLOT_MODULE_LOAD_ORDER,
	"scratch_tickets": [
		"res://scripts/games/scratch_ticket_region_model.gd",
		"res://scripts/games/scratch_ticket_mask.gd",
		"res://scripts/games/scratch_ticket_background_renderer.gd",
		"res://scripts/games/playing_card_renderer.gd",
		"res://scripts/games/scratch_ticket_icon_renderer.gd",
		"res://scripts/games/scratch_ticket_foil_renderer.gd",
		"res://scripts/games/scratch_ticket_machine_renderer.gd",
		SCRATCH_TICKETS_MODULE_PATH,
	],
	"pull_tabs": [
		"res://scripts/games/pull_tab_renderer.gd",
		"res://scripts/games/pull_tabs.gd",
	],
	"video_poker": [
		"res://scripts/games/playing_card_renderer.gd",
		"res://scripts/games/video_poker_renderer.gd",
		"res://scripts/games/video_poker.gd",
	],
}
const SCREEN_START := "START"
const SCREEN_CRT := "CRT"
const BarPoolNight := preload("res://scripts/core/bar_pool_night.gd")
const SCREEN_ENVIRONMENT := "ENVIRONMENT"
const SCREEN_GAME := "GAME"
const SCREEN_RESULT := "RESULT"
const SCREEN_FAILURE := "FAILURE"
const SCREEN_VICTORY := "VICTORY"
const SCREEN_EVENT := "EVENT"
const SCREEN_ITEMS := "ITEMS"
const SCREEN_TRAVEL := "TRAVEL"
const CONTEXT_MODE_ROOM := "room"
const CONTEXT_MODE_GAME := "game"
const CONTEXT_MODE_EVENT := "event"
const CONTEXT_MODE_ITEM := "item"
const CONTEXT_MODE_TRAVEL := "travel"
const CONTEXT_MODE_SERVICE := "service"
const CONTEXT_MODE_LENDER := "lender"
const CONTEXT_MODE_SHOPKEEPER := "shopkeeper"
const CONTEXT_MODE_GAME_HOOK := "game_hook"
const CONTEXT_MODE_DIALOGUE := "dialogue"
const CONTEXT_MODE_CASINO_FIXTURE := "casino_fixture"
const CONTEXT_MODE_HOME_TENURE := "home_tenure"
const CONTEXT_MODE_HOME_SLEEP := "home_sleep"
const CONTEXT_MODE_HOME_CONSOLE := "home_console"
const CONTEXT_MODE_HOME_STORAGE := "home_storage"
const CONTEXT_MODE_HOME_CONTAINER := "home_container"
const CONTEXT_MODE_ENVIRONMENT_LAYER := "environment_layer"
const CONTEXT_MODE_META_BAG := "meta_bag"
const CONTEXT_MODE_META_UPGRADE := "meta_upgrade"
const CONTEXT_MODE_META_TRADE_UP := "meta_trade_up"
const CONTEXT_MODE_META_PAWN_COUNTER := "meta_pawn_counter"
const CONTEXT_MODE_META_SAL_SHELF := "meta_sal_shelf"
const CONTEXT_MODE_META_SAL_TALK := "meta_sal_talk"
const CONTEXT_MODE_NUMBERS := "numbers"
const CONTEXT_MODE_DELIVERY := "delivery"
const CONTEXT_MODE_SCENARIO := "scenario"
const CONTEXT_MODE_SCENARIO_SEQUENCE := "scenario_sequence"
const META_LOCATION_HOME := "home"
const META_LOCATION_START_RUN := "start_run"
const RUN_INFO_MIN_HEIGHT := 72.0
const ENVIRONMENT_CANVAS_MIN_SIZE := Vector2.ZERO
const GAME_SURFACE_FOCUSED_MIN_SIZE := Vector2.ZERO
const GAME_SURFACE_PREVIEW_MIN_SIZE := Vector2.ZERO
const GAME_SURFACE_REALTIME_REFRESH_HZ := 60
const AUTOSAVE_INTERACTION_DEBOUNCE_MSEC := 250
const AUTOSAVE_GAME_INTERACTION_DEBOUNCE_MSEC := 400
const AUTOSAVE_MAX_DEFER_MSEC := 1500
const WEB_BLACKJACK_AUTOSAVE_PRESENTATION_WAIT_FRAMES := 2
const ENVIRONMENT_RUNTIME_AUTOSAVE_DEBOUNCE_MSEC := 4000
const ENVIRONMENT_RUNTIME_AUTOSAVE_MAX_DEFER_MSEC := 6000
const AUTOSAVE_RETRY_BASE_MSEC := 1000
const AUTOSAVE_RETRY_MAX_MSEC := 30000
const AUTOSAVE_TRANSIENT_RETRY_LIMIT := 5
const GAME_CLOCK_REAL_SECONDS_PER_GAME_HOUR := RunState.REAL_SECONDS_PER_GAME_HOUR
const GAME_CLOCK_MINUTES_PER_REAL_SECOND := 60.0 / GAME_CLOCK_REAL_SECONDS_PER_GAME_HOUR
const WEB_STORED_GRAND_CASINO_RUNTIME_INTERVAL_MSEC := 1500
const TRAVEL_CLOCK_MINUTES_PER_BLOCK := 6
const WALK_CLOCK_MINUTES_PER_BLOCK := 10
const TALK_IGNORE_HEAT_DELTA := 5
const CLOSING_TIME_DIALOGUE_ID := "venue_closing_notice"
const CLOSING_TIME_TALK_EVENT_ID := "dialogue:venue_closing_notice"
const CLOSING_TIME_TALK_CHOICE_ID := "head_out"
const TUTORIAL_PAL_DIALOGUE_ID := "tutorial_pal_guidance"
const TUTORIAL_HEAT_DIALOGUE_NODE := "heat_99"
const TUTORIAL_DRUNK_COFFEE_DIALOGUE_NODE := "drunk_coffee"
const TUTORIAL_DRUNK_COFFEE_REPEAT_DIALOGUE_NODE := "drunk_coffee_repeat"
const TUTORIAL_DRUNK_COFFEE_USED_DIALOGUE_NODE := "drunk_coffee_used"
const TUTORIAL_HOST_DIALOGUE_ID := "tutorial_host_guidance"
const NORMAL_GRAND_HOST_DIALOGUE_ID := "normal_grand_host_greeting"
const NORMAL_GRAND_HOST_TALK_EVENT_ID := "dialogue:normal_grand_host_greeting"
const NORMAL_GRAND_HOST_SOURCE := "grand_casino_entry"
const NORMAL_GRAND_HOST_SOURCE_OBJECT_ID := "casino_fixture:host_desk"
const TUTORIAL_LINDA_BUY_CHIPS_REMINDER_NODE := "buy_chips_reminder"
const TUTORIAL_LINDA_CLAIM_CARD_REMINDER_NODE := "claim_card_reminder"
const TUTORIAL_LINDA_COLLECT_CARD_REMINDER_NODE := "collect_card_reminder"
const TUTORIAL_META_HOME_CHALLENGE_ID := "tutorial_meta_home_handoff"
const TUTORIAL_META_HOME_CARD_LESSON_ID := "tutorial_meta_home_card"
const ENVIRONMENT_RUNTIME_STATE_KEY_CACHE_LIMIT := 64
const RESULT_FEEDBACK_WIDTH := 340.0
const RESULT_FEEDBACK_HEIGHT := 72.0
const ACCESSIBILITY_BASE_FONT_META := "accessibility_base_font_size"
const ACCESSIBILITY_BASE_MIN_SIZE_META := "accessibility_base_min_size"
const DEFAULT_CONTROL_FONT_SIZE := 13
const MIN_NATIVE_TOUCH_TARGET_HEIGHT := 40.0
const EVENT_CHOICE_POPUP_BASE_SIZE := Vector2(460, 320)
const CONFIRMATION_DIALOG_SIZE := Vector2i(704, 176)
const EVENT_CHOICE_TEXT_MAX_LINES := 2
const EVENT_CHOICE_SUMMARY_MAX_LINES := 3
const EVENT_CHOICE_TEXT_MIN_HEIGHT := 34.0
const EVENT_CHOICE_SUMMARY_MIN_HEIGHT := 48.0
const GAME_SURFACE_UI_PREFERENCE_KEYS := [
	"selected_chip",
	"selected_stake",
	"selected_stake_index",
	"bet_level",
	"denomination_index",
]
const SEALED_ACTION_HOST_SKIP_ENVIRONMENT_TURN_ALLOWLIST := {
	"slot": ["slot_handpay_acknowledge"],
}
const UserSettingsScript := preload("res://scripts/core/user_settings.gd")
const DeveloperPlacementStoreScript := preload("res://scripts/core/developer_placement_store.gd")
const ProfileInventoryScript := preload("res://scripts/core/profile_inventory.gd")
const TutorialFlowScript := preload("res://scripts/core/tutorial_flow.gd")
const MetaCollectionServiceScript := preload("res://scripts/core/meta_collection_service.gd")
const CollectionDropServiceScript := preload("res://scripts/core/collection_drop_service.gd")
const CollectionItemResolverScript := preload("res://scripts/core/collection_item_resolver.gd")
const ModalFocusScopeScript := preload("res://scripts/ui/modal_focus_scope.gd")
const PixelSceneCanvasScript := preload("res://scripts/ui/pixel_scene_canvas.gd")
const FoundationWidgetsScript := preload("res://scripts/ui/foundation_widgets.gd")
const UIArtScript := preload("res://scripts/ui/ui_art.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")
const MobileViewportPolicyScript := preload("res://scripts/ui/mobile_viewport_policy.gd")
const AttributeBadgeRowScript := preload("res://scripts/ui/attribute_badge_row.gd")
const MainMenuRoomScript := preload("res://scripts/ui/main_menu_room.gd")
const FoundationScreenBuilderScript := preload("res://scripts/ui/foundation_screen_builder.gd")
const MetaSessionControllerScript := preload("res://scripts/ui/meta_session_controller.gd")
const PERF_TELEMETRY_OVERLAY_PATH := "res://scripts/ui/perf_telemetry_overlay.gd"
const NullPerfSinkScript := preload("res://scripts/ui/null_perf_sink.gd")
const SealedActionHostScript := preload("res://scripts/ui/sealed_action_host.gd")
const RunTerminalEvaluatorScript := preload("res://scripts/core/run_terminal_evaluator.gd")
const RunActionServiceScript := preload("res://scripts/core/run_action_service.gd")
const AttributeBadgesScript := preload("res://scripts/core/attribute_badges.gd")
const ItemEffectScript := preload("res://scripts/core/item_effect.gd")
const WorldMapScript := preload("res://scripts/core/world_map.gd")
const CharacterRosterScript := preload("res://scripts/core/character_roster.gd")
const EnvironmentRuntimeSchedulerScript := preload("res://scripts/core/environment_runtime_scheduler.gd")

const RUN_UI_SCRIPT_PATHS := {
	"GameSurfaceCanvasScript": "res://scripts/ui/game_surface_canvas.gd",
	"WorldMapCanvasScript": "res://scripts/ui/city/playable_city_map.gd",
	"RunInventoryScreenScript": "res://scripts/ui/run_inventory_screen.gd",
	"MetaItemInteractionScreenScript": "res://scripts/ui/meta_item_interaction_screen.gd",
	"BagOpenReelScript": "res://scripts/ui/bag_open_reel.gd",
	"RunReportViewModelScript": "res://scripts/ui/run_report_view_model.gd",
	"RunReportScreenScript": "res://scripts/ui/run_report_screen.gd",
	"FoundationHudBarScript": "res://scripts/ui/foundation_hud_bar.gd",
	"HeatGainFeedbackOverlayScript": "res://scripts/ui/heat_gain_feedback_overlay.gd",
	"EnvironmentHeaderScript": "res://scripts/ui/environment_header.gd",
	"WorldMapOverlayControllerScript": "res://scripts/ui/world_map_overlay_controller.gd",
	"TalkDockScript": "res://scripts/ui/talk_dock.gd",
	"ItemFoundPopupScript": "res://scripts/ui/item_found_popup.gd",
	"CoachViewModelScript": "res://scripts/ui/coach_view_model.gd",
	"CoachOverlayScript": "res://scripts/ui/coach_overlay.gd",
	"SfxPlayerScript": "res://scripts/ui/sfx_player.gd",
	"EnvironmentInteractionViewModelScript": "res://scripts/ui/environment_interaction_view_model.gd",
	"EnvironmentInteractionControllerScript": "res://scripts/ui/environment_interaction_controller.gd",
	"FoundationActionViewModelScript": "res://scripts/ui/foundation_action_view_model.gd",
	"TerminalConsequenceViewModelScript": "res://scripts/ui/terminal_consequence_view_model.gd",
	"FoundationHudViewModelScript": "res://scripts/ui/foundation_hud_view_model.gd",
	"CageCounterViewModelScript": "res://scripts/ui/cage_counter_view_model.gd",
	"CageAtmViewModelScript": "res://scripts/ui/cage_atm_view_model.gd",
	"WagerConfirmationControllerScript": "res://scripts/ui/wager_confirmation_controller.gd",
	"RunInventoryViewModelScript": "res://scripts/ui/run_inventory_view_model.gd",
	"MetaItemInteractionViewModelScript": "res://scripts/ui/meta_item_interaction_view_model.gd",
	"BagOpenReelViewModelScript": "res://scripts/ui/bag_open_reel_view_model.gd",
	"RunJournalViewModelScript": "res://scripts/ui/run_journal_view_model.gd",
	"FoundationTravelViewModelScript": "res://scripts/ui/foundation_travel_view_model.gd",
}
const RUN_UI_UNAVAILABLE_MESSAGE := "The run interface is unavailable. Restart the game and try again."

var GameSurfaceCanvasScript: Script
var WorldMapCanvasScript: Script
var RunInventoryScreenScript: Script
var MetaItemInteractionScreenScript: Script
var BagOpenReelScript: Script
var RunReportViewModelScript: Script
var RunReportScreenScript: Script
var FoundationHudBarScript: Script
var HeatGainFeedbackOverlayScript: Script
var EnvironmentHeaderScript: Script
var WorldMapOverlayControllerScript: Script
var TalkDockScript: Script
var ItemFoundPopupScript: Script
var CoachViewModelScript: Script
var CoachOverlayScript: Script
var SfxPlayerScript: Script
var EnvironmentInteractionViewModelScript: Script
var EnvironmentInteractionControllerScript: Script
var FoundationActionViewModelScript: Script
var TerminalConsequenceViewModelScript: Script
var FoundationHudViewModelScript: Script
var CageCounterViewModelScript: Script
var CageAtmViewModelScript: Script
var WagerConfirmationControllerScript: Script
var RunInventoryViewModelScript: Script
var MetaItemInteractionViewModelScript: Script
var BagOpenReelViewModelScript: Script
var RunJournalViewModelScript: Script
var FoundationTravelViewModelScript: Script

var ActionAuthorityScript: Script:
	get:
		if current_game == null:
			return null
		return current_game.sealed_action_authority_script()

var action_authority_contract: Dictionary:
	get:
		if current_game == null:
			return {}
		return current_game.sealed_action_authority_contract()

var user_settings: UserSettings
var profile_inventory: ProfileInventory
var meta_collection_service: MetaCollectionService
var meta_session_controller: MetaSessionController
var collection_drop_service: CollectionDropService
var library: ContentLibrary
var run_state: RunState
var generator: RunGenerator
var save_service: SaveService
var run_action_service: RunActionService
var current_game: GameModule
var game_exit_settle_active := false
var last_game_exit_final_projection_rendered := false
var last_game_result: Dictionary = {}
var money_feedback_pending: Dictionary = {}
var money_feedback_push_currency := ""
var money_feedback_run_id := 0
var last_music_outcome_schedule: Dictionary = {}
var last_environment_runtime_result: Dictionary = {}
var immediate_environment_acknowledgement := ""
var selected_action_id: String = ""
var selected_action_kind: String = ""
var selected_action_label: String = ""
var selected_stake: int = 0
var selected_travel_target_id: String = ""
var selected_travel_label: String = ""
var selected_event_id: String = ""
var selected_event_choice_id: String = ""
var selected_event_label: String = ""
var selected_event_choice_label: String = ""
var selected_item_offer_id: String = ""
var selected_item_offer_label: String = ""
var selected_item_offer_price: int = 0
var last_item_result: Dictionary = {}
var selected_service_hook_id: String = ""
var selected_service_hook_label: String = ""
var service_hook_resolution_locked: bool = false
var event_choice_resolution_pending := false
var _event_response_transaction: Dictionary = {}
var _event_response_dispatch_active := false
var _event_response_generation := 0
var _rourke_resolution: Dictionary = {}
var _rourke_resolution_dispatch_active := false
var _rourke_resolution_generation := 0
var scenario_sequence_action_pending := false
var selected_lender_hook_id: String = ""
var selected_lender_hook_label: String = ""
var last_hook_result: Dictionary = {}
var pending_post_purchase_affinity_result: Dictionary = {}
var save_status_message: String = ""
var selected_action_category: String = ACTION_CATEGORY_GAMES
var current_screen: String = SCREEN_START
var hover_target_id: String = ""
var focus_target_id: String = ""
var selected_object_id: String = ""
var camera_focus_rect: Rect2 = Rect2()
var camera_focus_point: Vector2 = Vector2(0.5, 0.5)
var current_context_mode: String = CONTEXT_MODE_ROOM
var game_surface_ui_state: Dictionary = {}
var game_module_cache: Dictionary = {}
var room_game_source_cache: Dictionary = {}
var game_module_script_cache: Dictionary = {}
var _web_game_script_bundle: Script
var game_module_script_prewarm_requests: Dictionary = {}
var run_ui_script_prewarm_results: Dictionary = {}
var script_prewarm_terminal_results: Dictionary = {}
var script_prewarm_thread: Thread
var script_prewarm_stopping := false
var _pending_cabinet_open: Dictionary = {}
var _blackjack_surface_opened := false
var _abandoned_cabinet_art_paths: Array[String] = []
var _scratch_cabinet_entry_art: Array = []
var _presentation_reading := false
var _presentation_reads := {}
var _game_prewarm_context_ids: Array = []
var _cabinet_loading_overlay: CenterContainer
var _cabinet_loading_label: Label
var triggered_event_module_cache: Dictionary = {}
var triggered_event_module_cache_library: ContentLibrary = null
var triggered_event_module_cache_generation := -1
var current_game_state_key: String = ""
var pending_event_choice_popup_event_id: String = ""
var pending_event_choice_popup_focus_choice_id: String = ""
var pending_event_choice_popup_snapshot: Dictionary = {}
var character_offer_ride_preview_cache_key: String = ""
var character_offer_ride_preview_cache: Dictionary = {}
var pending_wager_confirm_action_id: String = ""
var pending_wager_confirm_skip_stake_validation := false
var pending_wager_confirm_preserve_surface_ui_state := false
var pending_wager_confirm_stake: int = 0
var pending_wager_confirm_source_game_id: String = ""
var pending_wager_confirm_source_game_state_key: String = ""
var pending_slot_auto_wager_context: Dictionary = {}
var pending_all_in_result_terminal_check := false
const TERMINAL_GAME_RESULT_READ_MSEC := 1200
var terminal_game_result_presentation: Dictionary = {}
var terminal_game_result_ready_msec := -1
var deferred_coach_refresh_active_generation := 0
var tutorial_action_resume_active_generation := 0
var embedded_full_snapshot_fallback_count := 0
var deferred_embedded_refresh_generation := 0
var deferred_embedded_refresh_pending := false
var deferred_embedded_refresh_run_state: RunState
var deferred_embedded_refresh_game: GameModule
var deferred_embedded_refresh_environment: Dictionary = {}
var deferred_embedded_refresh_result: Dictionary = {}
var deferred_embedded_refresh_canvas: Control
var deferred_embedded_refresh_game_state_key := ""
var deferred_embedded_refresh_surface_session_generation := 0
var game_surface_session_generation := 0
var deferred_embedded_refresh_blocked_surface_input_count := 0
var suppress_completed_tutorial_acknowledgement_clear := false
var presented_bankroll_hold_active := false
var presented_bankroll_game_id := ""
var presented_bankroll_action_id := ""
var presented_money_withheld: Dictionary = {}
var presented_money_feedback: Dictionary = {}
var presented_money_push_currency := ""
var financial_hud_dirty := false
var financial_hud_refresh_callable: Callable
var _process_frame_delta := 0.0
var _apply_run_screen_layout_callable: Callable
var ticket_desk
var _advance_run_game_clock_callable: Callable
var _scenario_cycle_publication_failed := false
var _advance_game_surface_frame_callable: Callable
var _advance_game_surface_automation_callable: Callable
var _advance_game_surface_realtime_callable: Callable
var _advance_presented_bankroll_callable: Callable
var _advance_environment_game_runtime_callable: Callable
var _flush_pending_autosave_callable: Callable
var pending_active_item_id: String = ""
var run_inventory_popup_mode: String = ""
var _inventory_inspection_room_stamp := PackedInt64Array()
var run_inventory_context_container_id: String = ""
var selected_run_inventory_item_id: String = ""
var selected_run_inventory_item_source: String = ""
var travel_presentation_active := false
var travel_presentation_journey_id := ""
var travel_cinematic_overlay: Control
var _travel_run_screen_covered := false
var _travel_run_screen_modulate := Color.WHITE
var travel_presentation_return_focus: WeakRef
var _pending_player_map_travel: Dictionary = {}
var _player_map_travel_thread: Thread
var _native_travel_publish_frame := -1
var _player_map_travel_staged := false
var _exit_after_staged_map_travel := false
var _player_map_travel_completion: Callable
var travel_destination_preparation: Dictionary = {}
var travel_destination_reuse_on_refresh := false
var travel_transition_active := false
var travel_transition_target_id: String = ""
var travel_transition_target_label: String = ""
var prepared_travel_lifecycle_rollback: Dictionary = {}
var travel_transition_force_web_runtime_for_test := false
var game_surface_auto_resolving := false
var foreground_game_action_runtime_quiet_pending := false
var _web_blackjack_presentation_work_frame := -1
var _web_blackjack_autosave_waited_frames := 0
var environment_runtime_quiet_frames := 0
var environment_runtime_state_key_cache: Dictionary = {}
var environment_runtime_active_keys_scratch: Dictionary = {}
var environment_runtime_scheduler = EnvironmentRuntimeSchedulerScript.new()
var next_game_surface_realtime_refresh_units := 0
var last_game_surface_realtime_work_frame := -1
var game_surface_realtime_ui_state_scratch: Dictionary = {}
var surface_feature_music_active := false
var surface_feature_music_ducking := false
var drunk_time_anchor_real_msec := 0
var drunk_time_anchor_scaled_msec := 0
var drunk_time_last_scale := 1.0
var continuous_environment_clock_enabled := true
var environment_pause_started_msec := 0
var environment_paused_total_msec := 0
var environment_clock_epoch_offset_msec := 0
var environment_clock_fractional_minutes := 0.0
var stored_grand_casino_runtime_last_msec := -100000
var dev_game_test_mode := false
var crt_practice_origin: Dictionary = {}
var _crt_launch_waiting_for_prewarm := false
var _crt_entry_wait_run: RunState
var dev_environment_test_mode := false
var meta_session_active := false
var meta_session_location_id: String = ""
var meta_last_panel_message: String = ""
const STORE_SAVE_PENDING_MESSAGE := "Not saved yet. Keep this game open; saving will retry."
const META_STORE_RETRY_SECONDS := 3.0
var _pending_store_saves: Dictionary = {}
var _meta_store_retry_scheduled := false

var show_game_library_launcher: bool:
	get:
		return not PersistencePathsScript.distribution_build()
var autosave_slot_id := AUTOSAVE_SLOT
var pending_autosave := false
var pending_autosave_status_text := "Autosaved."
var pending_autosave_after_frame := -1
var pending_autosave_not_before_msec := 0
var pending_autosave_first_queued_msec := 0
var autosave_dirty_generation := 0
var autosave_inflight_generation := 0
var autosave_completed_generation := 0
var autosave_loadable_available := false
var autosave_failure_generation := 0
var autosave_failure_count := 0
var autosave_last_error: Error = OK
var autosave_last_error_code := ""
var autosave_retry_blocked := false
var autosave_warning_active := false
var autosave_blocked_notice_shown := false
var room_publication_generation := 0
var room_publication_checked_generation := 0
var room_recovery_generation := 0
var room_recovery_identity := ""
var tutorial_meta_home_handoff_scheduled := false

var start_screen: Control
var run_screen: Control
var screen_stack_root: Control
var run_ui_built := false
var run_ui_build_stage := 0
var run_ui_build_in_progress := false
var run_ui_build_failure_reason := ""
var main_menu_panel: PanelContainer
var main_menu_logo: TextureRect
var start_menu_controls: VBoxContainer
var start_menu_intro: VBoxContainer
var start_menu_stack: VBoxContainer
var portrait_start_actions: VBoxContainer
var portrait_start_layout: Dictionary = {}
var portrait_run_layout: Dictionary = {}
var run_hud_layout_settle_queued := false
var portrait_menu_pointer_cancelled := false
var portrait_hud_pointer_cancelled := false
var run_config_button: Button
var run_config_panel: PanelContainer
var run_config_content_stack: VBoxContainer
var run_config_start_button: Button
var delete_saved_run_button: Button
var new_run_confirmation: ConfirmationDialog
var first_lesson_choice: ConfirmationDialog
var first_lesson_skip_button: Button
var _pending_new_run_start := Callable()
var _pending_player_start := Callable()
var _player_start_content_thread: Thread
var _player_start_room_thread: Thread
var _player_continue_staged := false
var _exit_after_staged_continue := false
var _player_start_room_completed := Callable()
var _player_start_finished := Callable()
var _player_start_presentation_stage := -1
var _player_start_request_frame := 0
var save_delete_confirmation: ConfirmationDialog
var leave_without_saving_confirmation: ConfirmationDialog
var leave_without_saving_action := ""
var release_version_label: Label
var main_menu_background: MainMenuRoomScript
var career_stats_screen: CareerStatsScreen
var game_test_menu: VBoxContainer
var game_library_button: Button
var game_test_status_label: Label
var game_test_seed_input: LineEdit
var game_test_bankroll_input: SpinBox
var game_test_stake_floor_input: SpinBox
var game_test_stake_ceiling_input: SpinBox
var game_test_security_option: OptionButton
var game_test_generation_overrides_text: TextEdit
var environment_test_menu: NightBusSelector
var environment_library_button: Button
var environment_test_seed_input: LineEdit
var environment_test_archetype_option: OptionButton
var environment_test_scenario_option: OptionButton
var environment_test_layer_option: OptionButton
var environment_test_back_button: Button
var career_button: Button
var inventory_button: Button
var collections_button: Button
var run_item_icon_texture_cache: Dictionary = {}
var seed_input: LineEdit
var content_group_config_button: Button
var content_group_panel: PanelContainer
var content_group_status_label: Label
var selected_home_type_id: String = RunState.HOME_SELECTION_RANDOM
var challenge_select_button: Button
var challenge_panel: PanelContainer
var challenge_status_label: Label
var selected_challenge_id: String = ""
var start_status_label: Label
var seed_status_label: Label
var content_validation_status_message: String = ""
var content_validation_error_count := 0
var new_run_button: Button
var daily_run_button: Button
var continue_button: Button
var replay_tutorial_button: Button
var settings_button: Button
var exit_game_button: Button
var top_menu_button: Button
var top_settings_button: Button
var top_inventory_button: Button
var active_item_button: Button
var delivery_action_button: Button
var crew_delivery_event_modules: Dictionary = {}
var crew_delivery_event_run_ref: WeakRef
var crew_delivery_event_context: String = ""
var run_menu_overlay: Control
var run_menu_scroll: ScrollContainer
var run_menu_action_controls: Array[Control] = []
var run_menu_status_label: Label
var run_menu_resume_button: Button
var run_menu_save_button: Button
var run_menu_load_button: Button
var run_menu_journal_button: Button
var run_menu_settings_button: Button
var run_menu_abandon_button: Button
var run_menu_main_menu_button: Button
var run_menu_skip_tutorial_button: Button
var run_menu_family_repay_button: Button
var _web_manual_save_pending := false
var _web_manual_save_writing := false
var _web_manual_save_slow := false
var _web_manual_save_reconciling := false
var _manual_save_error := ""
var _desktop_manual_save_generation := 0
var _desktop_manual_save_after_frame := 0
var _exit_after_desktop_manual_save := false
var _web_save_durability_bridge: Variant = null
var _web_lifecycle_callback: Variant = null
var _web_lifecycle_document: Variant = null
var _web_lifecycle_window: Variant = null
var _lifecycle_save_flush_active := false
var tutorial_skip_dialog: ConfirmationDialog
var settings_overlay: Control
var settings_margin: MarginContainer
var settings_menu: SettingsMenu
var procedural_music_player: ProceduralMusicPlayer
var environment_sfx_player: Node
var _game_surface_audio_authority := RefCounted.new()
var _environment_audio_authority := RefCounted.new()
var perf_telemetry_overlay: Variant = null
var _foundation_perf_sink: Variant = NullPerfSinkScript.new()
var _sealed_action_host: RefCounted
var boot_telemetry_events: Array = []
var boot_start_msec := 0
var event_choice_popup_overlay: Control
var rourke_call_scrim: ColorRect
var event_choice_popup_panel: PanelContainer
var event_choice_popup_title_label: Label
var event_choice_popup_summary_label: Label
var event_choice_popup_scroll: ScrollContainer
var event_choice_popup_content_stack: VBoxContainer
var event_choice_popup_choices_list: VBoxContainer
var event_choice_popup_activation_serial := 0
var event_choice_popup_previous_focus_owner: Control
var numbers_surface_source_id: String = ""
var numbers_digit_options: Array = []
var numbers_stake_input: SpinBox
var numbers_play_type_option: OptionButton
var numbers_surface_allocation_inputs: Dictionary = {}
var numbers_slip_submit_button: Button
var numbers_runner_button: Button
var numbers_fix_button: Button
var numbers_allocation_submit_button: Button
var talk_dock
var talk_dock_avoid_sync_active := false
var item_found_popup
var coach_overlay
var item_found_talk_dock_suspended := false
var conclusion_animation_overlay: Control
var conclusion_animation_snapshot: Dictionary = {}
var conclusion_animation_tweens: Array[Tween] = []
var run_inventory_screen
var run_inventory_overlay: Control
var meta_item_interaction_screen
var bag_open_reel
var meta_item_interaction_mode := ""
var selected_meta_item_key := ""
var meta_trade_selected_instance_ids: Array = []
var run_journal_overlay: Control
var run_journal_panel: PanelContainer
var run_journal_header: Control
var run_journal_scroll: ScrollContainer
var run_journal_close_button: Button
var run_journal_summary_label: Label
var run_journal_list: VBoxContainer
var travel_transition_overlay: Control
var travel_transition_panel: PanelContainer
var travel_transition_title_label: Label
var travel_transition_body_label: Label
var world_map_overlay: Control
var world_map_holder: Control
var world_map_nodes_layer: Control
const MapVenueCard := preload("res://scripts/ui/city/map_venue_card.gd")

var city_destinations_menu: MenuButton
var city_view_menu: MenuButton
var city_overview_button: Button
var world_map_title_label: Label
var world_map_detail_popup: MapVenueCard
var world_map_detail_label: Label
var world_map_badge_slot: VBoxContainer
var world_map_confirm_button: Button
var world_map_close_button: Button
var world_map_overlay_controller
var world_map_previous_focus_owner: Control
var _world_map_room_stamp := PackedInt64Array()
var modal_focus_scope: RefCounted = ModalFocusScopeScript.new()
var wager_confirmation_controller
var selected_world_map_node_id: String = ""
var crew_room_recovery_button: Button
var room_recovery_map_button: Button
var world_map_button_relayout_deferred := false
var travel_target_ids_cache_key: String = ""
var travel_target_ids_cache: Array = []
var travel_choice_cache_key: String = ""
var travel_choice_cache: Array = []
var world_route_cache_map: Dictionary = {}
var world_route_cache_library: ContentLibrary
var world_route_cache_revision: int = -1
var world_route_path_query: Dictionary = {}
var world_route_cache: Dictionary = {}
var world_map_snapshot_cache_key: String = ""
var world_map_snapshot_cache: Dictionary = {}
var world_map_layout_snapshot: Dictionary = {}
var _world_map_selection_revision := 0
var _world_map_detail_pending := false
var _city_destination_rows: Array[String] = []
var _world_map_topology_key := ""
var _world_map_topology_snapshot: Dictionary = {}
var _travel_availability_memo: Dictionary = {}
var _travel_choice_projection_clock := -1
var world_map_canvas_snapshot_key: String = ""
var world_map_detail_badges_key: String = "__unset__"
var rendered_environment_snapshot_signature := PackedByteArray()
var rendered_character_offer_presence_stamp: int = 0
var action_panel_refresh_scheduled := false
var action_panel_refresh_generation_counter := 0
var action_panel_refresh_active_generation := 0
var game_coach_refresh_scheduled := false
var game_coach_refresh_delay_frames := 0
var game_coach_transition_wait_frames := 0
var game_coach_refresh_phase := 0
var pending_action_panel_object: Dictionary = {}
var _room_catalog_publication: Array = []
var _room_catalog_owner := ""
var interactable_object_catalog_cache: Array = []
var interactable_object_catalog_cache_valid := false
var interactable_object_catalog_cache_key := ""
var interactable_object_view_cache: Array = []
var interactable_object_view_cache_valid := false
var interactable_object_view_cache_key := ""
var run_hud_panel: Panel
var structured_hud
const CrystalBallServiceScript := preload("res://scripts/core/crystal_ball/crystal_ball_service.gd")
var crystal_ball_service: RefCounted
var _crystal_ball_presented_tip := false
const PAR_READING_EVENT_ID := "par_reading:response"
var _par_reading: Dictionary = {}
var crystal_ball_reveal: Control
var heat_gain_feedback_overlay
var environment_header
var visual_panel_container: PanelContainer
var title_label: Label
var summary_label: Label
var environment_result_panel: PanelContainer
var environment_result_title_label: Label
var environment_result_body_label: Label
var run_report_screen
const VictoryCheckoutScript := preload("res://scripts/ui/victory_checkout.gd")
var victory_checkout: VictoryCheckoutScript
var victory_prize_intro_run_id := 0
const LossCloseoutScript := preload("res://scripts/ui/run_loss_closeout.gd")
var loss_closeout: LossCloseoutScript
var run_report_model: Dictionary = {}
var run_report_model_key := ""
var status_label: Label
var objective_label: Label
var message_label: Label
var save_status_label: Label
var consequence_panel: PanelContainer
var consequence_heading_label: Label
var consequence_state_label: Label
var consequence_result_label: Label
var consequence_story_label: Label
var consequence_cards_scroll: ScrollContainer
var consequence_cards_list: BoxContainer
var action_panel_container: PanelContainer
var action_heading_label: Label
var action_hint_label: Label
var actions_list: VBoxContainer
const RoomFocusStage := preload("res://scripts/ui/room_focus_stage.gd")
var room_focus_stage: RoomFocusStage
var environment_canvas: PixelSceneCanvas
var game_surface_canvas
var run_layout_dirty := true
var run_layout_last_screen_size := Vector2(-1.0, -1.0)
var accessibility_tree_transform_active := false

var coach_guidance: CoachGuidance = CoachGuidance.new(self)
var game_audio: GameAudio = GameAudio.new(self)
var input_policy: InputPolicy = InputPolicy.new(self)
var main_menu: MainMenu = MainMenu.new(self)
var numbers_desk: NumbersDesk = NumbersDesk.new(self)
var object_panel: ObjectPanel = ObjectPanel.new(self)
var popup_choices: PopupChoices = PopupChoices.new(self)
var practice: Practice = Practice.new(self)
var room_workshop: RoomWorkshop = RoomWorkshop.new(self)
var run_configuration: RunConfiguration = RunConfiguration.new(self)
var scene_overlays: SceneOverlays = SceneOverlays.new(self)
var script_loader: ScriptLoader = ScriptLoader.new(self)
var settings: Settings = Settings.new(self)
var status_hud: StatusHud = StatusHud.new(self)
var ui_recovery: UiRecovery = UiRecovery.new(self)
var ui_style: UiStyle = UiStyle.new(self)
var view_snapshots: ViewSnapshots = ViewSnapshots.new(self)


func _init() -> void:
	_sealed_action_host = SealedActionHostScript.new(self)
	financial_hud_refresh_callable = Callable(self, "_refresh_financial_hud_if_dirty")
	_apply_run_screen_layout_callable = Callable(self, "_apply_run_screen_layout")
	_advance_run_game_clock_callable = Callable(self, "_advance_run_game_clock_for_frame")
	_advance_game_surface_frame_callable = Callable(self, "_advance_game_surface_frame")
	_advance_game_surface_automation_callable = Callable(self, "_advance_game_surface_automation")
	_advance_game_surface_realtime_callable = Callable(self, "_advance_game_surface_realtime_state")
	_advance_presented_bankroll_callable = Callable(self, "_advance_presented_bankroll")
	_advance_environment_game_runtime_callable = Callable(self, "_advance_environment_game_runtime")
	_flush_pending_autosave_callable = Callable(self, "_flush_pending_autosave_if_ready")


func _ready() -> void:
	var shared_font := ThemeDB.fallback_font
	if shared_font != null:
		shared_font.set_cache_capacity(2048, 128)
	get_tree().auto_accept_quit = false
	boot_start_msec = Time.get_ticks_msec()
	boot_telemetry_events = []
	_mark_boot_event("engine_ready_start", {"autoload_count": _project_autoload_count()})
	settings.initialize_user_settings()
	settings.initialize_mobile_viewport_policy()
	_mark_boot_event("user_settings_ready")
	_mark_boot_event("music_deferred")
	_initialize_profile_inventory()
	_mark_boot_event("profile_inventory_ready")
	collection_drop_service = CollectionDropServiceScript.new()
	_mark_boot_event("meta_collection_deferred")
	_initialize_foundation()
	_mark_boot_event("foundation_ready")
	if _uses_web_startup_bundle():
		_web_game_script_bundle = load(WEB_GAME_SCRIPT_BUNDLE_PATH) as Script
		_mark_boot_event("web_game_scripts_ready")
	_build_ui()
	_mark_boot_event("ui_built")
	settings.surface_user_settings_load_outcome()
	settings.surface_durable_load_outcome("Profile progress", profile_inventory.last_load_result())
	_refresh()
	_mark_boot_event("main_menu_interactive", {
		"screen": current_screen,
		"continue_available": continue_button != null and not continue_button.disabled,
		"challenge_count": library.challenges.size() if library != null else 0,
	})
	_initialize_perf_telemetry()
	_install_web_lifecycle_callbacks()
	if OS.has_feature("web") and show_game_library_launcher and JavaScriptBridge.eval("new URLSearchParams(location.search).get('room_trial') === '1'"):
		room_workshop.start_room_reading_trial.call_deferred()


func _process(delta: float) -> void:
	if _player_continue_staged:
		return
	if _player_start_room_thread != null:
		_advance_player_start_room()
		return
	if _player_start_presentation_stage >= 0:
		_advance_player_start_presentation()
		return
	if _player_map_travel_thread != null:
		_finish_player_map_travel()
		return
	if _player_map_travel_staged:
		return
	_poll_abandoned_cabinet_art()
	if not _pending_cabinet_open.is_empty():
		_advance_cabinet_open()
		return
	script_loader.poll_script_prewarm_worker()
	if _pending_player_start.is_valid():
		_advance_player_start()
		return
	if not _pending_player_map_travel.is_empty():
		_advance_player_map_travel()
		return
	_advance_game_coach_refresh_after_draw()
	input_policy.sync_simulation_pause_owners()
	if _crt_entry_wait_run != null:
		practice.advance_crt_entry_save()
		return
	# Canvases schedule their own idle redraws.
	if not _event_response_transaction.is_empty() or not _rourke_resolution.is_empty():
		return
	_advance_travel_destination_preparation()
	_foundation_perf_sink.call("begin_foundation_frame")
	if run_layout_dirty:
		_timed("layout", _apply_run_screen_layout_callable)
	_process_frame_delta = delta
	_timed("environment_runtime", _advance_run_game_clock_callable)
	if current_screen == SCREEN_GAME:
		_timed("snapshot_builds", _advance_game_surface_frame_callable)
		if not _rourke_resolution.is_empty():
			return
	if financial_hud_dirty:
		_timed("snapshot_builds", financial_hud_refresh_callable)
	if presented_bankroll_hold_active:
		_timed("snapshot_builds", _advance_presented_bankroll_callable)
	if (current_screen == SCREEN_ENVIRONMENT or current_screen == SCREEN_GAME) and not meta_session_active:
		_timed("environment_runtime", _advance_environment_game_runtime_callable)
	if _desktop_manual_save_generation > 0 or pending_autosave or (save_service != null and save_service.async_save_in_flight()):
		_timed("autosave_flush", _flush_pending_autosave_callable)
	status_hud.flush_money_feedback()
	_advance_terminal_game_result_presentation()
	input_policy.maybe_present_rourke_call()


func _advance_game_surface_frame() -> void:
	_timed("surface_automation", _advance_game_surface_automation_callable)
	if not _rourke_resolution.is_empty():
		return
	_timed("surface_realtime", _advance_game_surface_realtime_callable)


func _timed(name: String, operation: Callable) -> void:
	if not bool(_foundation_perf_sink.call("is_live")):
		operation.call()
		return
	var started_usec := Time.get_ticks_usec()
	operation.call()
	_foundation_perf_sink.call("record_foundation_subsystem_usec", name, Time.get_ticks_usec() - started_usec)


func _advance_run_game_clock_for_frame() -> void:
	_advance_run_game_clock(_process_frame_delta)


func _advance_run_game_clock(delta: float) -> void:
	if not continuous_environment_clock_enabled:
		return
	if run_state == null or run_state.is_terminal() or meta_session_active:
		return
	if current_screen == SCREEN_START:
		return
	var tree_paused := is_inside_tree() and get_tree().paused
	if input_policy.simulation_progression_paused() or tree_paused:
		return
	var scratch_env := run_state.current_environment
	var scratch_machine: Dictionary = scratch_env.get("game_states", {}).get("scratch_tickets", {})
	var at_cabinet := current_screen == SCREEN_GAME and current_game != null and current_game.get_id() == "scratch_tickets"
	var room_refresh_needed := false
	if not scratch_machine.is_empty():
		var game := _game_module_for_id("scratch_tickets")
		var old_collected := int(scratch_machine.get("scalper_cleared_count", 0))
		var old_delivery := int(scratch_machine.get("restock_event_count", 0))
		var old_line := str(scratch_machine.get("line", ""))
		var old_heat := run_state.suspicion_level()
		var queue_update: Dictionary = game.call("advance_line_update", run_state, scratch_env, delta, at_cabinet, _current_game_surface_input_time_msec() if at_cabinet else 0) if game != null else {}
		if not queue_update.is_empty():
			var heat_milestone := at_cabinet and floori(old_heat / 5.0) != floori(run_state.suspicion_level() / 5.0)
			if old_collected != int(scratch_machine.get("scalper_cleared_count", 0)) \
					or old_delivery != int(scratch_machine.get("restock_event_count", 0)) \
					or old_line != str(scratch_machine.get("line", "")) or heat_milestone:
				_autosave_foundation_run("Ticket machine saved.")
			if at_cabinet and not heat_milestone and queue_update.has("queue_heat") and not run_state.is_tutorial_run():
				_refresh_foundation(0, false, queue_update)
			elif at_cabinet or current_screen == SCREEN_ENVIRONMENT:
				_refresh_run_boundary()
				room_refresh_needed = true
	environment_clock_fractional_minutes += maxf(0.0, delta) * GAME_CLOCK_MINUTES_PER_REAL_SECOND
	var elapsed_minutes := int(floor(environment_clock_fractional_minutes))
	if elapsed_minutes <= 0:
		if room_refresh_needed:
			_invalidate_run_screen_layout()
			_finish_foundation_refresh()
		return
	var previous_cage_marker := run_state.grand_casino_atm_debt()
	var previous_room_revision := run_state.room_presentation_revision()
	var next_supply_check := int(scratch_machine.get("next_restock_absolute_minute", -1))
	var watching_from_floor := current_screen == SCREEN_ENVIRONMENT and next_supply_check > run_state.game_clock_minutes
	var previous_ball_bucket := CrystalBallServiceScript.clock_bucket(run_state.game_clock_minutes)
	var clock_result := run_state.advance_game_clock_minutes(elapsed_minutes)
	if not bool(clock_result.get("ok", false)):
		if room_refresh_needed:
			_invalidate_run_screen_layout()
			_finish_foundation_refresh()
		return
	if watching_from_floor and run_state.game_clock_minutes >= next_supply_check:
		var cabinet := _game_module_for_id("scratch_tickets")
		_show_message("Ticket machine · " + str(cabinet.call("restock_notice", run_state, run_state.current_environment)))
	if CrystalBallServiceScript.clock_bucket(run_state.game_clock_minutes) != previous_ball_bucket:
		_request_crystal_ball_refresh()
	environment_clock_fractional_minutes -= float(elapsed_minutes)
	for node: Dictionary in run_state.world_map.get("nodes", []):
		var stored: Dictionary = node.get("environment", {})
		if node.get("id") == ScratchVendorTermsScript.GAS and scratch_env.get("archetype_id") != ScratchVendorTermsScript.GAS \
				and not stored.get("game_states", {}).has("scratch_tickets"):
			if ScratchVendorTermsScript.needs_unvisited_gas_tick(run_state):
				var gas_game := _game_module_for_id("scratch_tickets")
				if gas_game != null:
					gas_game.call("advance_unvisited_gas", run_state, elapsed_minutes / GAME_CLOCK_MINUTES_PER_REAL_SECOND)
			continue
		if stored.get("id", "") == scratch_env.get("id", "") or not stored.get("game_states", {}).has("scratch_tickets"):
			continue
		var scratch_game := _game_module_for_id("scratch_tickets")
		if scratch_game != null:
			scratch_game.call("advance_line", run_state, stored, elapsed_minutes / GAME_CLOCK_MINUTES_PER_REAL_SECOND, false, 0)
	if structured_hud != null and run_state.narrative_flags.has("scratch_schedules"):
		structured_hud.update_ticket_schedule(FoundationHudViewModelScript.ticket_schedule(run_state))

	if ticket_desk != null:
		var watching_table := environment_canvas != null and environment_canvas.ticket_desk_mode == "Swap Table"
		ticket_desk.receive_vendor_return(run_state,watching_table)
		if watching_table: ticket_desk.sync_vendor_trip(run_state)
		if watching_table or ticket_desk.table_open(): ticket_desk.tick_market(run_state)
	if not run_state.pending_talk_event("vince_swap_offer").is_empty():
		_refresh_talk_dock()
	if environment_canvas != null and environment_canvas.environment_id == "punchline_back_room":
		environment_canvas.update_ticket_monitors(run_state)
	elif environment_canvas != null and environment_canvas.environment_id == "apartment":
		environment_canvas.update_apartment_clock(run_state.game_clock_minutes)
	var scenario_cycle_changed := _refresh_venue_scenario_cycle_at_boundary()
	if scenario_cycle_changed:
		_autosave_foundation_run("Venue situation changed.")
		_refresh_run_boundary()
		room_refresh_needed = true
	if _crew_hourly_room_boundary_ready() and run_state.crew_package_solicitation_available():
		var before_attempt := int(run_state.narrative_flags.get("crew_package_last_attempt_hour", -1))
		var queued := run_state.enqueue_triggered_event("crew_favor_delivery", "crew_hourly", {}, _triggered_entry_overrides(library.event("crew_favor_delivery")))
		if before_attempt != int(run_state.narrative_flags.get("crew_package_last_attempt_hour", -1)):
			_autosave_foundation_run("Crew request timing saved.")
		if queued:
			_refresh_run_boundary()
			room_refresh_needed = true
	if bool(clock_result.get("delivery_resolved", false)):
		_show_message(str(run_state.active_delivery_run.get("receipt", {}).get("failure_message", "The delivery window closed before the handoff.")))
		_autosave_foundation_run("Delivery deadline saved.")
		_refresh()
		return
	if bool(clock_result.get("delivery_window_opened", false)):
		_refresh()
		return
	var boundary_changed := _apply_closing_time_clock_boundary()
	if structured_hud != null:
		structured_hud.render_clock(FoundationHudViewModelScript.clock_model(run_state))
	if boundary_changed or (previous_room_revision != run_state.room_presentation_revision() \
			and _room_catalog_owner != _current_room_catalog_owner()):
		_refresh()
	elif room_refresh_needed:
		_invalidate_run_screen_layout()
		_finish_foundation_refresh()
	else:
		_refresh_character_offer_visibility()
		if previous_cage_marker != run_state.grand_casino_atm_debt() \
				and current_screen == SCREEN_ENVIRONMENT \
				and str(run_state.current_environment.get("archetype_id", "")) == RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID \
				and talk_dock != null and talk_dock.conversation_active:
			var entry := run_state.next_pending_talk_event()
			if str(entry.get("dialogue_id", "")) == "linda_cage_services":
				_refresh_talk_dock()


func _crew_hourly_room_boundary_ready() -> bool:
	return library != null and current_screen == SCREEN_ENVIRONMENT \
		and _event_response_transaction.is_empty() and _rourke_resolution.is_empty() \
		and input_policy.blocking_modal_message().is_empty() \
		and (talk_dock == null or not talk_dock.conversation_active)


func _refresh_character_offer_visibility() -> void:
	if environment_canvas == null or run_state == null:
		return
	EnvironmentInteractionControllerScript.prepare_character_offers_at_boundary(self)
	if _character_offer_visible_cache_stamp() != rendered_character_offer_presence_stamp:
		_render_environment_canvas_snapshot()


func _character_offer_visible_cache_stamp() -> int:
	var eligibility := func(offer: Dictionary) -> bool:
		return str(offer.get("ride_target_node_id", "")).is_empty() or not _character_offer_route_preview(offer).is_empty()
	return CharacterOfferModelScript.visible_cache_stamp(run_state, library, eligibility)


func _advance_environment_turns_checked(amount: int = 1, debug_timing: Dictionary = {}) -> bool:
	var result := run_state.advance_environment_turns(amount, not debug_timing.is_empty())
	if not debug_timing.is_empty() and typeof(result.get("debug_turn_transaction_usec", {})) == TYPE_DICTIONARY:
		debug_timing["host_turn_transaction_usec"] = (result.get("debug_turn_transaction_usec", {}) as Dictionary).duplicate(true)
	if bool(result.get("ok", false)):
		return true
	_show_message(str(JsonCoerceScript._copy_array(result.get("errors", []))[0]) if not JsonCoerceScript._copy_array(result.get("errors", [])).is_empty() else "The world boundary could not advance safely.")
	_refresh_runtime_environment_views()
	return false


func _input(event: InputEvent) -> void:
	if crystal_ball_reveal != null and crystal_ball_reveal.is_open():
		if event.is_action_pressed("ui_cancel"):
			crystal_ball_reveal.close()
			get_viewport().set_input_as_handled()
		return
	if loss_closeout != null and loss_closeout.is_visible_in_tree():
		get_viewport().set_input_as_handled()
		loss_closeout.handle_input(event)
		return
	if run_report_screen != null and run_report_screen.is_visible_in_tree() and run_report_screen.expanded_map and event.is_action_pressed("ui_cancel"):
		run_report_screen.toggle_map_size()
		get_viewport().set_input_as_handled()
		return
	if not _pending_cabinet_open.is_empty():
		if event.is_action_pressed("ui_cancel") and not _pending_cabinet_open.has("presentation_stage"):
			_clear_cabinet_open()
		get_viewport().set_input_as_handled()
		return
	if _pending_player_start.is_valid() or _player_start_room_thread != null or _player_continue_staged or _player_start_presentation_stage >= 0 or _player_map_travel_staged or not _pending_player_map_travel.is_empty():
		if not is_instance_valid(travel_cinematic_overlay) or not travel_cinematic_overlay.departure_pending():
			get_viewport().set_input_as_handled()
		return
	if _player_map_travel_thread != null:
		if not is_instance_valid(travel_cinematic_overlay) or not travel_cinematic_overlay.departure_pending():
			get_viewport().set_input_as_handled()
		return
	if (new_run_confirmation != null and new_run_confirmation.visible) or (first_lesson_choice != null and first_lesson_choice.visible):
		return
	if _crt_entry_wait_run != null:
		if event.is_action_pressed("ui_cancel"):
			practice.finish_crt_entry_wait()
		get_viewport().set_input_as_handled()
		return
	if _desktop_manual_save_generation > 0:
		get_viewport().set_input_as_handled()
		return
	if _web_manual_save_pending:
		if event.is_action_pressed("ui_cancel"):
			_cancel_web_manual_save_wait()
			get_viewport().set_input_as_handled()
			return
		if run_menu_save_button != null and run_menu_save_button.visible \
				and not run_menu_save_button.disabled:
			var cancel_pointer := false
			if event is InputEventMouseButton:
				cancel_pointer = run_menu_save_button.get_global_rect().has_point((event as InputEventMouseButton).position)
			elif event is InputEventScreenTouch:
				cancel_pointer = run_menu_save_button.get_global_rect().has_point((event as InputEventScreenTouch).position)
			if cancel_pointer:
				return
			if event.is_action("ui_accept") and run_menu_save_button.has_focus():
				return
		get_viewport().set_input_as_handled()
		return
	if input_policy.hud_details_is_visible():
		return
	settings.cancel_portrait_start_pointer(event)
	settings.cancel_portrait_hud_pointer(event)
	if not _event_response_transaction.is_empty() or not _rourke_resolution.is_empty():
		get_viewport().set_input_as_handled()
		return
	if game_audio.is_web_audio_unlock_gesture(event):
		if procedural_music_player != null and procedural_music_player.has_method("web_audio_user_gesture"):
			procedural_music_player.web_audio_user_gesture()
		game_audio.schedule_web_audio_unlock_refresh()
	if _crt_practice_active() and current_screen == SCREEN_CRT:
		if event.is_action_pressed("ui_cancel"):
			if game_test_menu == null or not game_test_menu.has_method("consume_back") or not bool(game_test_menu.call("consume_back")):
				practice.close_game_test_menu()
			get_viewport().set_input_as_handled()
		return
	if environment_test_menu != null and environment_test_menu.visible:
		if environment_test_menu.departing:
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_cancel"):
			if not environment_test_menu.leave_fixture():
				room_workshop.close_environment_test_menu()
			get_viewport().set_input_as_handled()
		elif not (environment_test_seed_input.has_focus() and event is InputEventKey and event.keycode in [KEY_LEFT, KEY_RIGHT]) and modal_focus_scope != null:
			if modal_focus_scope.call("handle_input", event):
				get_viewport().set_input_as_handled()
		return
	if event.is_pressed() and input_policy.maybe_present_rourke_call():
		get_viewport().set_input_as_handled()
		return
	if room_workshop.handle_environment_test_random_scenario_hotkey(event):
		get_viewport().set_input_as_handled()
		return
	if room_workshop.handle_environment_test_refresh_hotkey(event):
		get_viewport().set_input_as_handled()
		return
	if modal_focus_scope != null and bool(modal_focus_scope.call("handle_input", event)):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and popup_choices.route_topmost_modal_cancel():
		get_viewport().set_input_as_handled()
		return
	if _event_choice_popup_is_visible() and popup_choices.trap_event_choice_popup_focus(event):
		get_viewport().set_input_as_handled()
		return
	if current_screen == SCREEN_GAME and current_game != null and current_game.has_method("cabinet_key") and event is InputEventKey and not input_policy.simulation_progression_paused():
		var key_action: Array = current_game.call("cabinet_key", event, run_state.current_environment, game_surface_canvas)
		if not key_action.is_empty():
			get_viewport().set_input_as_handled()
			if key_action[0] != "focus": _on_game_surface_action(key_action[0], key_action[1])
			return
	if talk_dock != null and not input_policy.talk_dock_input_is_blocked() and talk_dock.handle_hotkey(event):
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		script_loader.drain_script_prewarm_requests_for_shutdown()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		input_policy.set_application_pause_owner("focus_out", true)
		_flush_pending_autosave_for_lifecycle()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		input_policy.set_application_pause_owner("focus_out", false)
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		input_policy.set_application_pause_owner("application_paused", true)
		_flush_pending_autosave_for_lifecycle()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		input_policy.set_application_pause_owner("application_paused", false)
	elif what == NOTIFICATION_RESIZED:
		if DisplayServer.get_name() != "headless":
			input_policy.set_application_pause_owner("window_minimized", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED)
		_invalidate_run_screen_layout()
		_apply_mobile_start_layout()
		_apply_run_screen_layout()
		scene_overlays.layout_world_map_panel()
		scene_overlays.layout_run_menu_panel()
		scene_overlays.layout_run_journal_panel()
		scene_overlays.layout_settings_overlay()
		if _event_choice_popup_is_visible():
			call_deferred("_position_event_choice_popup")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if leave_without_saving_confirmation != null and leave_without_saving_confirmation.visible:
			leave_without_saving_action = "exit"
			main_menu.confirm_leave_without_saving()
		else:
			main_menu.exit_game()


func _flush_pending_autosave_for_lifecycle() -> bool:
	if _lifecycle_save_flush_active or save_service == null or _player_start_room_thread != null or _player_continue_staged or _player_start_presentation_stage >= 0:
		return false
	if _desktop_manual_save_generation > 0 or (_web_manual_save_pending and not _web_manual_save_writing) or _web_manual_save_reconciling:
		return false
	if not pending_autosave and not save_service.async_save_in_flight() and not _web_manual_save_writing:
		return false
	if not _event_response_transaction.is_empty() or not _rourke_resolution.is_empty():
		return false
	_lifecycle_save_flush_active = true
	var saved := _write_foundation_run_save("Saving to Resume Slot...", true) if _web_manual_save_writing \
		else _autosave_foundation_run("Autosaved before backgrounding.", true)
	if saved and OS.has_feature("web"):
		if _web_save_durability_bridge == null:
			_web_save_durability_bridge = WebSaveDurabilityBridgeScript.new()
		if not _web_save_durability_bridge.request_lifecycle_sync():
			_record_autosave_failure(ERR_UNAVAILABLE, "browser_sync_request_failed", autosave_dirty_generation)
			saved = false
	_lifecycle_save_flush_active = false
	return saved


func _install_web_lifecycle_callbacks() -> void:
	if not OS.has_feature("web") or _web_lifecycle_callback != null:
		return
	_web_lifecycle_document = JavaScriptBridge.get_interface("document")
	_web_lifecycle_window = JavaScriptBridge.get_interface("window")
	_web_lifecycle_callback = JavaScriptBridge.create_callback(_on_web_lifecycle_flush)
	_web_lifecycle_document.addEventListener("visibilitychange", _web_lifecycle_callback)
	_web_lifecycle_window.addEventListener("pagehide", _web_lifecycle_callback)


func _on_web_lifecycle_flush(args: Array) -> void:
	if not is_inside_tree() or args.is_empty():
		return
	var kind := str(args[0].type)
	if kind == "pagehide" or (kind == "visibilitychange" and bool(_web_lifecycle_document.hidden)):
		_flush_pending_autosave_for_lifecycle()


func _remove_web_lifecycle_callbacks() -> void:
	if _web_lifecycle_callback == null:
		return
	_web_lifecycle_document.removeEventListener("visibilitychange", _web_lifecycle_callback)
	_web_lifecycle_window.removeEventListener("pagehide", _web_lifecycle_callback)
	_web_lifecycle_callback = null
	_web_lifecycle_document = null
	_web_lifecycle_window = null


func _exit_tree() -> void:
	_remove_web_lifecycle_callbacks()
	_cancel_rourke_resolution(false)
	_cancel_travel_presentation()
	if modal_focus_scope != null and modal_focus_scope.has_method("clear"):
		modal_focus_scope.call("clear")
	script_loader.drain_script_prewarm_requests_for_shutdown()
	if save_service != null and save_service.async_save_in_flight():
		var save_error := save_service.wait_for_async_save()
		if save_error != OK:
			push_error("Pending run save failed during scene exit: %s" % error_string(save_error))


func _load_script_prewarm_path_on_worker(script_path: String) -> Variant:
	# Workers receive paths only.
	return ResourceLoader.load(script_path)


func _initialize_perf_telemetry() -> void:
	if PersistencePathsScript.distribution_build() or perf_telemetry_overlay != null or not _perf_telemetry_requested():
		return
	var overlay_script: Script = load(PERF_TELEMETRY_OVERLAY_PATH)
	if overlay_script == null or not bool(overlay_script.call("runtime_enabled")):
		return
	perf_telemetry_overlay = overlay_script.new()
	add_child(perf_telemetry_overlay)
	perf_telemetry_overlay.configure(self)
	_foundation_perf_sink = perf_telemetry_overlay


func _perf_telemetry_requested() -> bool:
	for arg_value in OS.get_cmdline_user_args():
		if str(arg_value).find("bth_perf") != -1:
			return true
	return OS.has_feature("web") and str(JavaScriptBridge.eval("window.location.search", true)).find("bth_perf") != -1


func start_foundation_run(seed_text: String = DEFAULT_SEED, challenge_config: Dictionary = {}, include_meta_home_modifiers: bool = true) -> bool:
	return _begin_foundation_run(seed_text, challenge_config, include_meta_home_modifiers, false)


func _begin_foundation_run(seed_text: String, challenge_config: Dictionary, include_meta_home_modifiers: bool, player_request: bool, finished: Callable = Callable(), real_run_preset: String = "") -> bool:
	if _player_start_room_thread != null or _player_start_presentation_stage >= 0 or not script_loader.ensure_run_ui_built() or not _settle_terminal_meta_before_replacement(true):
		return false
	if library == null:
		_initialize_foundation()
	_ensure_full_content_library_loaded()
	script_loader.settle_script_prewarm_before_runtime()
	var resolved_seed := seed_text.strip_edges()
	if resolved_seed.is_empty():
		resolved_seed = DEFAULT_SEED
	var resolved_challenge_config := main_menu.challenge_with_meta_home_for_run(resolved_seed, challenge_config) if include_meta_home_modifiers else RunState.normalize_challenge(resolved_seed, challenge_config)
	var starting_run := RunState.new()
	starting_run.start_new(resolved_seed, resolved_challenge_config)
	starting_run.narrative_flags["scratch_run_token"] = Crypto.new().generate_random_bytes(16).hex_encode()
	if profile_inventory != null:
		starting_run.narrative_flags["scratch_ticket_types_discovered"] = profile_inventory.scratch_ticket_types_discovered.duplicate()
	MetaCollectionService.TicketCollection.Trade.choose_favorite(starting_run, starting_run.narrative_flags.get("scratch_ticket_types_discovered", []), library.scratch_ticket_types)
	if real_run_preset.is_empty():
		main_menu.apply_meta_collection_loadout_to_run(starting_run)
	starting_run.begin_act(1)
	var starting_generator := RunGenerator.new(library)
	script_loader.publish_cached_game_module_scripts_to_generator(starting_generator)
	var generate := starting_generator.next_environment.bind(starting_run)
	if not real_run_preset.is_empty():
		generate = starting_generator.prepare_environment_real_run.bind(starting_run, real_run_preset)
	var staged := player_request and current_screen == SCREEN_START
	if staged and not OS.has_feature("web"):
		if _start_player_room_worker(
			generate,
			_accept_generated_foundation_run.bind(starting_run, starting_generator, true, finished, include_meta_home_modifiers, real_run_preset)
		):
			if start_status_label != null:
				start_status_label.text = "Preparing the first room..."
			return true
	return _accept_generated_foundation_run(generate.call(), starting_run, starting_generator, staged, finished, include_meta_home_modifiers, real_run_preset)


func _start_player_room_worker(work: Callable, completed: Callable) -> bool:
	var worker := Thread.new()
	if worker.start(work) != OK:
		return false
	_player_start_room_thread = worker
	_player_start_room_completed = completed
	return true


func _advance_player_start_room(wait: bool = false) -> void:
	if not wait and _player_start_room_thread.is_alive():
		return
	var loaded: Variant = _player_start_room_thread.wait_to_finish()
	var completed := _player_start_room_completed
	_player_start_room_thread = null
	_player_start_room_completed = Callable()
	completed.call(loaded)


func _accept_generated_foundation_run(result: Variant, starting_run: RunState, starting_generator: RunGenerator, staged: bool, finished: Callable, include_meta_home_modifiers: bool, real_run_preset: String) -> bool:
	if not real_run_preset.is_empty():
		var setup := JsonCoerceScript._copy_dict(result)
		if not bool(setup.get("ok", false)) or not _environment_is_playable(starting_run):
			var errors := JsonCoerceScript._raw_string_array(setup.get("errors", []))
			if start_status_label != null:
				start_status_label.text = ""
			environment_test_menu.set_real_run_status(errors[0] if not errors.is_empty() else "Could not prepare this run.")
			return false
	var accepted := _accept_foundation_run_start(starting_run, starting_generator, staged, finished, include_meta_home_modifiers)
	if not real_run_preset.is_empty() and staged and accepted:
		room_workshop.close_environment_selector_for_real_run()
	return accepted


func _accept_foundation_run_start(starting_run: RunState, starting_generator: RunGenerator, staged: bool, finished: Callable, include_meta_home_modifiers: bool) -> bool:
	if staged and start_status_label != null:
		start_status_label.text = "Preparing the first room..."
	var accepted := _finish_foundation_run_start(starting_run, starting_generator, staged, include_meta_home_modifiers)
	if accepted and staged:
		_player_start_finished = finished
		return true
	if staged and start_status_label != null:
		start_status_label.text = ""
		main_menu.refresh_start_screen()
	return bool(finished.call(accepted)) if finished.is_valid() else accepted


func _discard_player_start_room() -> void:
	if _player_start_room_thread == null:
		return
	_player_start_room_thread.wait_to_finish()
	_player_start_room_thread = null
	_player_start_room_completed = Callable()


func _finish_foundation_run_start(starting_run: RunState, starting_generator: RunGenerator, staged: bool, include_meta_home_modifiers: bool) -> bool:
	if not main_menu.settle_replaced_ticket_loans(run_state):
		return false
	game_audio.clear_run_audio_caches()
	_finish_conclusion_animation()
	if structured_hud != null:
		structured_hud.reset_wallet_delta()
	meta_session_active = false
	meta_session_location_id = ""
	meta_last_panel_message = ""
	pending_all_in_result_terminal_check = false
	status_hud.sync_presented_bankroll_to_actual()
	pending_autosave = false
	pending_autosave_status_text = "Autosaved."
	pending_autosave_after_frame = -1
	pending_autosave_not_before_msec = 0
	pending_autosave_first_queued_msec = 0
	_clear_autosave_failure_state()
	environment_clock_fractional_minutes = 0.0
	stored_grand_casino_runtime_last_msec = -100000
	environment_runtime_state_key_cache.clear()
	environment_runtime_active_keys_scratch.clear()
	environment_runtime_scheduler.clear()
	last_environment_runtime_result = {}
	run_report_model = {}
	run_report_model_key = ""
	if run_report_screen != null:
		run_report_screen.clear_report()
	if loss_closeout != null:
		loss_closeout.reset()
	run_item_icon_texture_cache.clear()
	close_content_group_config()
	close_challenge_selection()
	input_policy.clear_input_guard_modal_state()
	_reset_game_surface_runtime_state()
	environment_clock_epoch_offset_msec = 0
	run_state = starting_run
	generator = starting_generator
	_manual_save_error = ""
	status_hud.bind_run_state_presentation_signals()
	coach_guidance.configure_coach_for_run()
	status_hud.sync_presented_bankroll_to_actual()
	dev_game_test_mode = false
	dev_environment_test_mode = false
	if not _environment_is_playable(run_state) and not _recover_unplayable_environment():
		var failed_seed := run_state.seed_text
		run_state = null
		_set_current_screen(SCREEN_START)
		_show_message("Could not create a playable first room for seed %s. Choose another seed and try again." % failed_seed)
		main_menu.refresh_start_screen()
		return false
	_refresh_run_action_service()
	current_game = null
	last_game_result = {}
	last_item_result = {}
	last_hook_result = {}
	pending_post_purchase_affinity_result = {}
	save_status_message = "Run not saved yet."
	selected_action_category = ACTION_CATEGORY_GAMES
	_queue_room_publication_check()
	_set_current_screen(SCREEN_ENVIRONMENT)
	input_policy.clear_input_guard_modal_state()
	if talk_dock != null:
		talk_dock.clear_entry()
	if item_found_popup != null:
		item_found_popup.clear_all()
	_clear_room_selections()
	clear_interaction_focus(false, false)
	if environment_canvas != null:
		environment_canvas.settle_person_transits()
		environment_canvas.set_selected_object("", true)
	if include_meta_home_modifiers and run_state.meta_collection_enabled_for_run() and meta_collection_service != null:
		var shelf: Dictionary = meta_collection_service.ticket_shelf()
		if not shelf.packed.is_empty() or not shelf.container_packed.is_empty():
			MetaCollectionService.TicketCollection.check_out(shelf, run_state, maxi(0, meta_collection_service.carry_capacity() - meta_collection_service.carried_instance_ids().size()))
			var remaining := meta_collection_service.carry_capacity() - meta_collection_service.carried_instance_ids().size() - int(run_state.narrative_flags.scratch_loans.size())
			MetaCollectionService.ContainerCarry.check_out(meta_collection_service, run_state, remaining)
			if not run_state.narrative_flags.scratch_loans.is_empty() or not run_state.narrative_flags.sealed_container_loans.is_empty():
				if save_service.save_run(run_state, autosave_slot_id) != OK:
					for id in run_state.narrative_flags.scratch_loans:
						MetaCollectionService.TicketCollection.Trade.take(run_state, id)
					run_state.narrative_flags.scratch_loans = []
					run_state.narrative_flags.sealed_container_loans = []
					run_state.narrative_flags.sealed_container_cargo = {}
					meta_collection_service.load()
				elif meta_collection_service.save() != OK:
					meta_collection_service.load()
					run_state = null
					_set_current_screen(SCREEN_START)
					_show_message("The run was saved. Continue to finish checking out your tickets.")
					_refresh()
					return false
	_show_message("The run begins.")
	_autosave_foundation_run("Autosaved.")
	if staged:
		_player_start_presentation_stage = 0
	else:
		_refresh()
		_prewarm_world_map_overlay_for_run()
		script_loader.queue_current_room_game_scripts()
	return true


func _advance_player_start_presentation(wait_for_city_shaders: bool = true) -> void:
	var stage := _player_start_presentation_stage
	_player_start_presentation_stage += 1
	match stage:
		0:
			_refresh_run_boundary()
		1:
			var finalize_scenario := _room_presentation_requires_scenario_finalization()
			if _should_stage_player_continue() and _player_start_finished == _complete_loaded_foundation_presentation:
				var restoring_run := run_state
				run_state = null
				_stage_continue_room_catalog(restoring_run, finalize_scenario)
				return
			if finalize_scenario:
				var restoring_run := run_state
				var layout_context := JsonCoerceScript._copy_dict(restoring_run.current_environment.get("scenario_layout_context", {}))
				if not OS.has_feature("web"):
					run_state = null
					if _start_player_room_worker(
						restoring_run.scenario_finalize_installed_environment.bind(library, layout_context),
						_finish_player_room_catalog.bind(restoring_run)
					):
						return
					run_state = restoring_run
			_prepare_room_presentation_at_boundary()
		2:
			if money_feedback_run_id != run_state.get_instance_id():
				status_hud.bind_run_state_presentation_signals()
				status_hud.sync_presented_bankroll_to_actual()
			_render_prepared_environment_header(false)
			_render_prepared_environment_details()
		3:
			_render_foundation_snapshots()
		4:
			_render_prepared_environment_overlays()
			_prewarm_world_map_overlay_for_run()
		5:
			if wait_for_city_shaders and world_map_nodes_layer.has_method("preparing_city_shaders") \
					and world_map_nodes_layer.preparing_city_shaders():
				_player_start_presentation_stage = stage
				return
			start_screen.hide()
			run_screen.show()
			_finish_run_refresh_controls()
			_player_start_presentation_stage = -1
			if start_status_label != null:
				start_status_label.text = ""
			var finished := _player_start_finished
			_player_start_finished = Callable()
			if finished.is_valid():
				finished.call(true)
			script_loader.queue_current_room_game_scripts()


func _finish_player_room_catalog(finalized: Dictionary, restored_run: RunState) -> void:
	run_state = restored_run
	_prepare_room_presentation_at_boundary(finalized)


func start_daily_challenge_run(player_request: bool = false) -> bool:
	return main_menu.request_new_run_start(_start_daily_challenge_run_confirmed.bind(player_request))


func _start_daily_challenge_run_confirmed(player_request: bool = false) -> bool:
	var today: Dictionary = Time.get_datetime_dict_from_system()
	var day := int(today.get("day", 1))
	var month := int(today.get("month", 1))
	var seed_text := _daily_challenge_seed_for_date(day, month, int(today.get("year", 1)))
	var daily_id := _daily_challenge_id_for_datetime(today)
	var challenge_config: Dictionary = RunState.daily_challenge(daily_id, seed_text, true)
	return _begin_foundation_run(seed_text, challenge_config, true, player_request, _complete_started_daily)


func _complete_started_daily(accepted: bool) -> bool:
	if not accepted:
		return false
	_show_message("Daily challenge begins. The seed is hidden.")
	_refresh()
	return true


func _daily_challenge_seed_for_date(day: int, month: int, year: int) -> String:
	var safe_day := maxi(1, day)
	var safe_month := maxi(1, month)
	var safe_year := maxi(1, year)
	var local_date := "%04d-%02d-%02d" % [safe_year, safe_month, safe_day]
	return ("BTH-DAILY|" + local_date).sha256_text().left(12)


func _daily_challenge_id_for_datetime(datetime: Dictionary) -> String:
	var year := int(datetime.get("year", 0))
	var month := maxi(1, int(datetime.get("month", 1)))
	var day := maxi(1, int(datetime.get("day", 1)))
	if year <= 0:
		return "daily-%02d-%02d" % [month, day]
	return "%04d-%02d-%02d" % [year, month, day]


func enter_first_available_game() -> void:
	if run_state == null:
		return
	var game_ids := JsonCoerceScript._raw_string_array(run_state.current_environment.get("game_ids", []))
	if game_ids.is_empty():
		_show_message("No game is available in this environment.")
		return
	enter_game(game_ids[0])


func enter_game(game_id: String, state_key: String = "", from_room_input: bool = false) -> bool:
	if run_state != null and run_state.grand_casino_duel_active(run_state.current_environment):
		return _enter_grand_casino_duel_surface()
	var clean_game_id := game_id.strip_edges()
	var clean_state_key := state_key.strip_edges()
	if clean_state_key.is_empty():
		clean_state_key = clean_game_id
	var object_id := "game:%s" % clean_state_key
	if input_policy.guard_player_input_route(false, object_id):
		return false
	return _enter_game_after_input_guard(clean_game_id, clean_state_key, object_id, from_room_input)


func _enter_game_after_input_guard(clean_game_id: String, clean_state_key: String, object_id: String, from_room_input: bool = false, prepared_room_revision: int = 0, stage_cabinet_presentation: bool = false) -> bool:
	var definition := library.game(clean_game_id)
	if definition.is_empty():
		_show_message("Game definition is missing.")
		return false
	var load_paths: Array = WEB_CABINET_LOAD_ORDER.get(clean_game_id, [])
	var module_path := str(definition.get("module_path", ""))
	if from_room_input and not load_paths.is_empty() and module_path == load_paths.back() \
			and _should_stage_cabinet_open() and not game_module_cache.has(clean_game_id) \
			and _cabinet_is_available(clean_game_id, object_id):
		if ResourceLoader.has_cached(module_path):
			return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, [], _game_display_name(clean_game_id))
		if not script_prewarm_terminal_results.has(module_path):
			return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, load_paths, _game_display_name(clean_game_id))
	if from_room_input and clean_game_id == "blackjack" and not _blackjack_surface_opened \
			and _cabinet_is_available(clean_game_id, object_id):
		var script_paths := [] if ResourceLoader.has_cached(module_path) else load_paths
		return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, script_paths, _game_display_name(clean_game_id))
	if from_room_input and clean_game_id == "scratch_tickets" \
			and _cabinet_is_available(clean_game_id, object_id):
		var scratch_module: GameModule = game_module_cache.get(clean_game_id)
		if scratch_module == null:
			var script_paths := [] if ResourceLoader.has_cached(module_path) else load_paths
			return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, script_paths, _game_display_name(clean_game_id))
		var art_paths := _cold_scratch_cabinet_art_paths(scratch_module)
		if not art_paths.is_empty():
			return _queue_cabinet_open(clean_game_id, clean_state_key, object_id, [], _game_display_name(clean_game_id))
	var game_module := _game_module_for_id(clean_game_id)
	if game_module == null:
		_show_message("This game is not ready here.")
		return false
	_clear_recent_result_feedback()
	_reset_game_surface_runtime_state()
	_set_active_game_binding(clean_game_id)
	current_game = game_module
	current_game_state_key = clean_state_key
	current_game.set_transient_state_key_context(clean_state_key)
	var slot_wager_recovery := _recover_stranded_slot_wager_on_entry()
	if _current_game_uses_action_authority() and bool(action_authority_contract.get("automatic_pending_recovery", false)):
		var entry_recovery := _sealed_action_host_rollback_pending_delivery()
		if not bool(entry_recovery.get("ok", false)):
			push_error("Blackjack could not restore its prior table state on entry: %s" % str(entry_recovery.get("diagnostic_detail", entry_recovery.get("error_code", "unknown"))))
	_invalidate_environment_runtime_schedule(run_state.current_environment)
	status_hud.sync_presented_bankroll_to_actual()
	selected_action_category = ACTION_CATEGORY_GAMES
	_set_current_screen(SCREEN_GAME)
	focus_interactable_object(object_id, false)
	_clear_selected_game_action()
	var result := current_game.enter(run_state, run_state.current_environment)
	last_game_result = result.duplicate(true)
	status_hud.queue_settled_push_feedback(result)
	_reset_selected_stake()
	_store_current_game_surface_ui_state(current_game.restored_surface_ui_state(run_state, run_state.current_environment))
	var restored_surface_wager := current_game.restored_surface_stake(game_surface_ui_state)
	if restored_surface_wager > 0:
		selected_stake = restored_surface_wager
	_show_message(str(result.get("message", "")))
	if bool(slot_wager_recovery.get("handled", false)):
		_show_message(str(slot_wager_recovery.get("message", "")))
		_autosave_foundation_run("Autosaved recovered wager.")
	if stage_cabinet_presentation:
		_pending_cabinet_open = {
			"run": run_state, "environment": run_state.current_environment, "game": game_module,
			"simulation_msec": _environment_simulation_time_msec(), "presentation_stage": 0,
			"prepared_room_revision": prepared_room_revision, "restored_stake": restored_surface_wager,
		}
		return true
	if prepared_room_revision != 0:
		_refresh_foundation(prepared_room_revision)
	else:
		_refresh()
	_clear_selected_stake()
	if restored_surface_wager > 0:
		selected_stake = restored_surface_wager
	var opened := current_screen == SCREEN_GAME and current_game == game_module
	if opened and clean_game_id == "blackjack":
		_blackjack_surface_opened = true
	return opened


func _should_stage_cabinet_open() -> bool:
	return OS.has_feature("web") and OS.has_feature("nothreads")


func _queue_cabinet_open(game_id: String, state_key: String, object_id: String, load_paths: Array, display_name: String) -> bool:
	if run_state == null or current_game != null or current_screen not in [SCREEN_ENVIRONMENT, SCREEN_RESULT]:
		return false
	_pending_cabinet_open = {
		"run": run_state, "environment": run_state.current_environment, "screen": current_screen,
		"game_id": game_id, "state_key": state_key, "object_id": object_id, "load_paths": load_paths, "step": 0,
		"first_frame": Engine.get_process_frames() + 2, "simulation_msec": _environment_simulation_time_msec(),
	}
	if _cabinet_loading_overlay == null:
		_cabinet_loading_overlay = CenterContainer.new()
		_cabinet_loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_cabinet_loading_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var panel := _panel_container(VisualStyle.DARK_2, VisualStyle.CYAN)
		_cabinet_loading_label = _label("", VisualStyle.TYPE_BODY_LARGE)
		_cabinet_loading_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		panel.add_child(_cabinet_loading_label)
		_cabinet_loading_overlay.add_child(panel)
		add_child(_cabinet_loading_overlay)
	_cabinet_loading_label.text = "Opening %s…" % display_name
	_cabinet_loading_overlay.show()
	_cabinet_loading_overlay.move_to_front()
	return true


func _advance_cabinet_open() -> void:
	var opening := _pending_cabinet_open
	if opening.has("presentation_stage"):
		_advance_cabinet_open_presentation(opening)
		return
	if run_state == null or run_state != opening["run"] or current_screen != opening["screen"] \
			or current_game != null or not is_same(run_state.current_environment, opening["environment"]):
		_clear_cabinet_open()
		return
	if Engine.get_process_frames() < int(opening["first_frame"]):
		return
	var step := int(opening["step"])
	var load_paths: Array = opening["load_paths"]
	if step < load_paths.size() and not _should_stage_cabinet_open():
		var module_path: String = load_paths.back()
		if script_prewarm_thread != null:
			if script_prewarm_thread.is_alive():
				return
			script_loader.join_active_script_prewarm_worker()
		if not ResourceLoader.has_cached(module_path) and not script_prewarm_terminal_results.has(module_path):
			var pending_requests := game_module_script_prewarm_requests
			pending_requests.erase(module_path)
			game_module_script_prewarm_requests = {module_path: true}
			script_loader.start_next_script_prewarm_worker()
			game_module_script_prewarm_requests.merge(pending_requests)
			return
		step = load_paths.size() - 1
	while step < load_paths.size():
		var path: String = load_paths[step]
		var already_loaded := ResourceLoader.has_cached(path)
		var module_step := step == load_paths.size() - 1
		if script_loader.load_and_publish_script_prewarm_path(path, false, module_step) == null:
			_clear_cabinet_open()
			_show_message("This game is not ready here.")
			return
		step += 1
		opening["step"] = step
		if not already_loaded:
			return
	var object_id := str(opening["object_id"])
	var game_id := str(opening["game_id"])
	if game_id == "scratch_tickets" and not bool(opening.get("art_ready", false)):
		if _advance_scratch_cabinet_art(opening):
			opening["art_ready"] = true
		return
	if game_id in ["pull_tabs", "scratch_tickets", "video_poker"] and not opening.has("prepared_room_revision"):
		_prepare_room_presentation_at_boundary()
		opening["prepared_room_revision"] = run_state.room_presentation_revision()
		return
	_clear_cabinet_open()
	if not _room_action_authority_available() or input_policy.guard_player_input_route(false, object_id, false):
		return
	if _cabinet_is_available(game_id, object_id):
		_scratch_cabinet_entry_art = opening.get("art_resources", [])
		var stage_presentation := game_id == "scratch_tickets" or (game_id == "blackjack" and not _blackjack_surface_opened)
		if not _enter_game_after_input_guard(game_id, str(opening["state_key"]), object_id, false, int(opening.get("prepared_room_revision", 0)), stage_presentation):
			_scratch_cabinet_entry_art.clear()
		elif stage_presentation:
			_cabinet_loading_overlay.show()


func _advance_cabinet_open_presentation(opening: Dictionary) -> void:
	if current_game != opening["game"] or run_state != opening["run"] \
			or not is_same(run_state.current_environment, opening["environment"]):
		_clear_cabinet_open()
		return
	var stage := int(opening["presentation_stage"])
	opening["presentation_stage"] = stage + 1
	match stage:
		0:
			_invalidate_run_screen_layout()
			var room_unchanged := _refresh_run_boundary()
			if not room_unchanged or run_state.room_presentation_revision() != int(opening["prepared_room_revision"]) \
					or _room_catalog_publication.is_empty():
				_prepare_room_presentation_at_boundary()
		1:
			_render_prepared_environment_header()
			_render_prepared_environment_details()
		2:
			opening["game_snapshot"] = _game_view_snapshot(true)
		3:
			_render_foundation_snapshots({}, opening["game_snapshot"])
			opening.erase("game_snapshot")
		4:
			_render_prepared_environment_overlays()
			_finish_run_refresh_controls()
			_clear_selected_stake()
			if int(opening["restored_stake"]) > 0:
				selected_stake = int(opening["restored_stake"])
			if current_game.get_id() == "blackjack":
				_blackjack_surface_opened = true
			_clear_cabinet_open()


func _cold_scratch_cabinet_art_paths(game: GameModule) -> PackedStringArray:
	var paths := PackedStringArray()
	for path: String in game.call("cabinet_art_paths", run_state, run_state.current_environment):
		if not ResourceLoader.has_cached(path):
			paths.append(path)
	return paths


func _advance_scratch_cabinet_art(opening: Dictionary) -> bool:
	if not _abandoned_cabinet_art_paths.is_empty():
		return false
	if not opening.has("art_paths"):
		var game := _game_module_for_id("scratch_tickets")
		opening["art_paths"] = _cold_scratch_cabinet_art_paths(game) if game != null else PackedStringArray()
		opening["art_cursor"] = 0
		opening["art_resources"] = []
		var requested: Array[String] = []
		opening["art_requested"] = requested
		if not _should_stage_cabinet_open():
			for path: String in opening["art_paths"]:
				if ResourceLoader.load_threaded_request(path) == OK:
					requested.append(path)
			return requested.is_empty()
	if not _should_stage_cabinet_open():
		var requested: Array[String] = opening["art_requested"]
		_collect_cabinet_art(requested, opening["art_resources"])
		return requested.is_empty()
	var paths: PackedStringArray = opening["art_paths"]
	var cursor := int(opening["art_cursor"])
	if cursor >= paths.size():
		return true
	var path := paths[cursor]
	var loaded := ResourceLoader.load(path) if ResourceLoader.exists(path) else null
	if loaded != null:
		opening["art_resources"].append(loaded)
	opening["art_cursor"] = cursor + 1
	return false


func _cabinet_is_available(game_id: String, object_id: String) -> bool:
	var cabinet := _interactable_object(object_id)
	return str(cabinet.get("object_type", "")) == CONTEXT_MODE_GAME and str(cabinet.get("source_id", "")) == game_id \
		and bool(cabinet.get("enabled", true)) and bool(cabinet.get("interactive", true))


func _poll_abandoned_cabinet_art() -> void:
	if not _abandoned_cabinet_art_paths.is_empty():
		_collect_cabinet_art(_abandoned_cabinet_art_paths, [])


func _collect_cabinet_art(requested: Array[String], resources: Array) -> void:
	for index in range(requested.size() - 1, -1, -1):
		var path := requested[index]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			var loaded := ResourceLoader.load_threaded_get(path)
			if loaded != null:
				resources.append(loaded)
		requested.remove_at(index)


func _clear_cabinet_open() -> void:
	_abandoned_cabinet_art_paths.append_array(_pending_cabinet_open.get("art_requested", []))
	if not _pending_cabinet_open.is_empty() and run_state == _pending_cabinet_open["run"] \
			and is_same(run_state.current_environment, _pending_cabinet_open["environment"]):
		environment_clock_epoch_offset_msec += int(_pending_cabinet_open["simulation_msec"]) - _environment_simulation_time_msec()
	_pending_cabinet_open = {}
	if is_instance_valid(_cabinet_loading_overlay):
		_cabinet_loading_overlay.hide()


func _recover_stranded_slot_wager_on_entry() -> Dictionary:
	if run_state == null or current_game == null or current_game.get_id() != "slot":
		return {}
	var ledger := _sealed_action_host_ledger(run_state, false, true)
	if ledger.is_empty():
		return {}
	var pending: Dictionary = ledger.get("pending_delivery", {})
	if pending.is_empty() or str(pending.get("action_id", "")) != "spin":
		return {}
	var cost := current_game.wager_cost_for_context("spin", 0, run_state, run_state.current_environment)
	var capacity := run_state.wager_capacity_for_game("slot", run_state.current_environment)
	if cost <= 0 or int(pending.get("stake", 0)) != cost or capacity <= 0 or capacity > cost:
		return {}
	var request_key := str(pending.get("request_key", ""))
	if request_key.is_empty() or (ledger.get("request_cache", {}) as Dictionary).has(request_key):
		return {}
	for entry_value in ledger.get("journal", []):
		if typeof(entry_value) == TYPE_DICTIONARY and str((entry_value as Dictionary).get("request_key", "")) == request_key:
			return {}
	var canceled := _sealed_action_host_surface_intent("slot_cancel_pending", 0, false, _current_game_surface_input_time_msec())
	if not bool(canceled.get("handled", false)):
		return {}
	current_game.surface_pause_repeating_action_for_confirmation({}, run_state, run_state.current_environment)
	return {"handled": true, "message": "Unfinished Auto wager canceled. Choose a bet to continue."}


func _set_active_game_binding(game_id: String = "") -> void:
	if run_state == null:
		return
	var clean_game_id := game_id.strip_edges()
	if clean_game_id.is_empty():
		run_state.current_environment.erase("active_game_id")
	else:
		run_state.current_environment["active_game_id"] = clean_game_id


func _enter_grand_casino_duel_surface() -> bool:
	if run_state == null or not run_state.grand_casino_duel_active(run_state.current_environment):
		return false
	var rollback := ui_recovery.capture()
	if str(run_state.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID:
		var room_result := generator.enter_grand_casino_room_result(run_state, RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID)
		if not bool(room_result.get("ok", false)):
			ui_recovery.restore(rollback)
			var room_errors := JsonCoerceScript._copy_array(room_result.get("errors", []))
			_show_message(str(room_errors[0]) if not room_errors.is_empty() else "The back room could not be entered safely.")
			_refresh()
			return false
	var prepared_surface := _prepare_grand_casino_duel_surface()
	if prepared_surface.is_empty():
		ui_recovery.restore(rollback)
		return false
	_enter_prepared_grand_casino_duel_surface(prepared_surface)
	return true


func _prepare_grand_casino_duel_surface() -> Dictionary:
	if run_state == null or not run_state.grand_casino_duel_active(run_state.current_environment):
		return {}
	var duel_game_ids := JsonCoerceScript._raw_string_array(run_state.current_environment.get("game_ids", []))
	var local_flags := JsonCoerceScript._copy_dict(run_state.current_environment.get("local_narrative_flags", {}))
	var duel_game_id := str(local_flags.get("showdown_game_id", "")).strip_edges()
	if duel_game_id.is_empty() or not duel_game_ids.has(duel_game_id):
		return {}
	var game_module := _game_module_for_id(duel_game_id)
	if game_module == null:
		return {}
	return {"game_id": duel_game_id, "module": game_module}


func _enter_prepared_grand_casino_duel_surface(prepared_surface: Dictionary) -> void:
	var duel_game_id: String = prepared_surface["game_id"]
	var game_module: GameModule = prepared_surface["module"]
	_reset_game_surface_runtime_state()
	_set_active_game_binding(duel_game_id)
	current_game = game_module
	current_game_state_key = duel_game_id
	current_game.set_transient_state_key_context(duel_game_id)
	status_hud.sync_presented_bankroll_to_actual()
	selected_action_category = ACTION_CATEGORY_GAMES
	_set_current_screen(SCREEN_GAME)
	focus_interactable_object("game:%s" % duel_game_id)
	_clear_selected_game_action()
	var result := current_game.enter(run_state, run_state.current_environment)
	last_game_result = result.duplicate(true)
	status_hud.queue_settled_push_feedback(result)
	var duel := run_state.grand_casino_duel_status()
	selected_stake = maxi(1, int(duel.get("ante", 20)))
	_show_message(str(result.get("message", "Rourke cuts the cards.")))
	_autosave_foundation_run("Duel autosaved.")
	if game_surface_canvas != null:
		game_surface_canvas.call_deferred("grab_focus")
	_refresh()


func back_to_environment() -> void:
	if not terminal_game_result_presentation.is_empty():
		return
	_drain_rourke_resolution()
	if not pending_slot_auto_wager_context.is_empty():
		cancel_pending_wager_confirmation()
	if _resolve_pending_all_in_terminal_result():
		return
	if run_state != null and current_game != null and run_state.grand_casino_duel_active(run_state.current_environment):
		_show_message("Rourke keeps the Back Room door shut until the duel ends.")
		_refresh()
		return
	if input_policy.guard_blocking_decision_or_transition():
		return
	if game_exit_settle_active:
		return
	if current_game != null and current_game.has_method("request_exit") and not current_game.call("request_exit", run_state.current_environment):
		_refresh()
		return
	if current_game != null and run_state != null and current_game.requires_chunked_exit_settle(run_state, run_state.current_environment):
		_invalidate_deferred_embedded_action_refresh()
		_set_game_exit_settle_active(true)
		_show_message("Leaving...")
		last_game_exit_final_projection_rendered = false
		var begin := current_game.begin_chunked_exit_settle(run_state, run_state.current_environment)
		if not bool(begin.get("done", false)):
			call_deferred("_finish_chunked_game_exit")
			return
		_set_game_exit_settle_active(false)
	_complete_back_to_environment()


func _set_game_exit_settle_active(active: bool) -> void:
	game_exit_settle_active = active
	if game_surface_canvas != null:
		game_surface_canvas.set_surface_exit_pending(active)


func _finish_chunked_game_exit() -> void:
	var settling_game := current_game
	var settling_run_state := run_state
	if settling_game == null or settling_run_state == null:
		_set_game_exit_settle_active(false)
		return
	while game_exit_settle_active and current_game == settling_game and run_state == settling_run_state:
		var result := settling_game.advance_chunked_exit_settle(settling_run_state, settling_run_state.current_environment, 8)
		var patch: Dictionary = result.get("surface_state_patch", {}) if typeof(result.get("surface_state_patch", {})) == TYPE_DICTIONARY else {}
		if not patch.is_empty() and game_surface_canvas != null:
			game_surface_canvas.apply_surface_state_patch(patch)
		if bool(result.get("done", false)):
			await get_tree().process_frame
			var rendered: Dictionary = game_surface_canvas.realtime_surface_state() if game_surface_canvas != null else {}
			last_game_exit_final_projection_rendered = not patch.is_empty() \
					and int(rendered.get("coin_pusher_phase_fp", -1)) == int(patch.get("coin_pusher_phase_fp", -2))
			await get_tree().process_frame
			break
		await get_tree().process_frame
	if not game_exit_settle_active or current_game != settling_game or run_state != settling_run_state:
		_set_game_exit_settle_active(false)
		return
	settling_game.finalize_chunked_exit_settle(settling_run_state, settling_run_state.current_environment)
	_set_game_exit_settle_active(false)
	_complete_back_to_environment()


func _complete_back_to_environment() -> void:
	if current_game != null and current_game.get_id()=="scratch_tickets" and run_state != null:
		var machine: Dictionary = run_state.current_environment.get("game_states",{}).get("scratch_tickets",{})
		machine["line"] = ""
		machine["player_pickup_priority"] = false
		if not machine.get("tray_stack",[]).is_empty(): machine["deliver_to_wallet"] = true
	var glide_back := current_game != null and current_game.uses_room_focus()
	if _crt_practice_active():
		practice.return_to_crt_selector()
		return
	status_hud.sync_presented_bankroll_to_actual()
	_reset_game_surface_runtime_state()
	_set_active_game_binding()
	current_game = null
	_invalidate_environment_runtime_schedule(run_state.current_environment if run_state != null else {})
	_clear_recent_result_feedback()
	_queue_room_publication_check()
	_set_current_screen(SCREEN_ENVIRONMENT)
	input_policy.clear_input_guard_modal_state()
	_clear_selected_game_action()
	_clear_selected_stake()
	clear_interaction_focus(glide_back, false)
	if environment_canvas != null:
		environment_canvas.set_selected_object("", not glide_back)
	if not pending_post_purchase_affinity_result.is_empty():
		_focus_post_purchase_affinity(pending_post_purchase_affinity_result)
		pending_post_purchase_affinity_result = {}
	_show_message("Choose a game, answer trouble, buy gear, or move on.")
	_refresh()


func _environment_is_playable(candidate: RunState) -> bool:
	if candidate == null or candidate.current_environment.is_empty():
		return false
	var environment_id := str(candidate.current_environment.get("id", candidate.current_environment.get("archetype_id", ""))).strip_edges()
	if environment_id.is_empty():
		return false
	if not candidate.has_world_map():
		return true
	var current_node_id := candidate.current_world_node_id()
	return not current_node_id.is_empty() and not WorldMapScript.neighbor_ids(candidate.world_map, current_node_id).is_empty()


func _queue_room_publication_check() -> void:
	room_publication_generation += 1
	room_recovery_generation = 0
	room_recovery_identity = ""
	if is_instance_valid(room_recovery_map_button):
		room_recovery_map_button.hide()


func _room_publication_identity() -> String:
	if run_state == null:
		return ""
	var environment := run_state.current_environment
	return "%s|%s|%s|%s" % [
		run_state.seed_text,
		run_state.current_world_node_id(),
		str(environment.get("id", "")),
		str(environment.get("current_layer_id", "")),
	]


func _room_recovery_active_for_current_room() -> bool:
	return run_state != null and room_recovery_generation > 0 \
		and room_recovery_generation == room_publication_generation \
		and room_recovery_identity == _room_publication_identity()


func _room_publication_save_blocked() -> bool:
	if run_state == null or run_state.is_terminal() or _is_meta_session() \
			or dev_game_test_mode or dev_environment_test_mode or _is_environment_test_session():
		return false
	return room_publication_generation > room_publication_checked_generation \
		or _room_recovery_active_for_current_room()


func _check_published_room_once() -> void:
	if _travel_destination_preparation_is_current() and not bool(travel_destination_preparation.get("ready", false)):
		return
	if room_publication_generation <= room_publication_checked_generation:
		return
	if run_state == null or run_state.is_terminal() or _is_meta_session() \
			or dev_game_test_mode or dev_environment_test_mode or _is_environment_test_session():
		room_publication_checked_generation = room_publication_generation
		return
	if current_screen not in [SCREEN_ENVIRONMENT, SCREEN_RESULT] \
			or current_game != null or travel_transition_active or game_exit_settle_active:
		return
	if run_state.current_environment.is_empty():
		room_publication_checked_generation = room_publication_generation
		return
	var active_count := 0
	var scene_objects: Array = environment_canvas.foundation_scene_objects if environment_canvas != null and environment_canvas.uses_foundation_snapshot else []
	for value in scene_objects:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var object_data: Dictionary = value
		if not bool(object_data.get("interactive", false)) or bool(object_data.get("decorative", false)) \
				or bool(object_data.get("disabled", false)):
			continue
		var object_id := str(object_data.get("id", "")).strip_edges()
		if object_id.is_empty():
			continue
		active_count += 1
	room_publication_checked_generation = room_publication_generation
	if active_count > 0:
		return
	room_recovery_generation = room_publication_generation
	room_recovery_identity = _room_publication_identity()
	save_status_message = "Room unavailable; existing save retained."
	call_deferred("_present_room_recovery", room_recovery_generation)


func _room_recovery_map_has_route() -> bool:
	if run_state == null or not run_state.has_world_map():
		return false
	for value in _travel_choice_view_list():
		if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("enabled", false)):
			return true
	return false


func _present_room_recovery(expected_generation: int) -> void:
	if expected_generation != room_recovery_generation or not _room_recovery_active_for_current_room():
		return
	if not input_policy.blocking_modal_message().is_empty():
		return
	if _room_recovery_map_has_route() and open_world_map(true, true):
		_show_message("This room could not be displayed. Your saved run was kept; choose a safe destination on the map.")
		return
	_return_to_preserved_save_menu("This room and its routes could not be displayed. Your existing save, if any, was not replaced.")


func _return_to_preserved_save_menu(message: String) -> void:
	pending_autosave = false
	pending_autosave_after_frame = -1
	pending_autosave_not_before_msec = 0
	pending_autosave_first_queued_msec = 0
	input_policy.clear_input_guard_modal_state()
	run_state = null
	_set_current_screen(SCREEN_START)
	_refresh()
	_show_message(message)


func _refresh_room_recovery_map_control() -> void:
	var needed := _room_recovery_active_for_current_room() \
		and current_screen in [SCREEN_ENVIRONMENT, SCREEN_RESULT] \
		and not input_policy.world_map_overlay_is_visible()
	if not needed:
		if is_instance_valid(room_recovery_map_button):
			room_recovery_map_button.hide()
		return
	if not is_instance_valid(room_recovery_map_button):
		room_recovery_map_button = _button("Room unavailable - Open map", Callable(self, "_open_room_recovery_map"))
		room_recovery_map_button.name = "RoomRecoveryMap"
		room_recovery_map_button.z_index = 100
		run_screen.add_child(room_recovery_map_button)
		room_recovery_map_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		room_recovery_map_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		room_recovery_map_button.position.y = 120
	room_recovery_map_button.show()
	run_screen.move_child(room_recovery_map_button, -1)


func _open_room_recovery_map() -> bool:
	if not _room_recovery_active_for_current_room():
		return false
	_present_room_recovery(room_recovery_generation)
	return input_policy.world_map_overlay_is_visible()


func _recover_unplayable_environment() -> bool:
	if _environment_is_playable(run_state):
		return true
	if run_state == null:
		return false
	var failure: Dictionary = generator.environment_install_failure_snapshot() if generator != null and generator.has_method("environment_install_failure_snapshot") else {}
	var failed_scenario_id := str(failure.get("scenario_id", "")).strip_edges()
	var failed_target_id := str(failure.get("target_id", "")).strip_edges()
	if run_state.current_environment.is_empty() and not failed_scenario_id.is_empty() and not failed_target_id.is_empty() and _suppress_failed_standard_scenario(failure):
		generator = RunGenerator.new(library)
		script_loader.publish_cached_game_module_scripts_to_generator()
		generator.next_environment(run_state)
		if _environment_is_playable(run_state):
			return true
	if not run_state.has_world_map():
		return false
	generator = RunGenerator.new(library)
	script_loader.publish_cached_game_module_scripts_to_generator()
	var target_node_id := run_state.current_world_node_id()
	generator.next_environment(run_state, target_node_id, true)
	return _environment_is_playable(run_state)


func _suppress_failed_standard_scenario(failure: Dictionary, expected_target_id: String = "") -> bool:
	if run_state == null or run_state.is_tutorial_run() or str(run_state.challenge_config.get("mode", "standard")).strip_edges().to_lower() != "standard":
		return false
	var failed_scenario_id := str(failure.get("scenario_id", "")).strip_edges()
	var failed_target_id := str(failure.get("target_id", "")).strip_edges()
	if failed_scenario_id.is_empty() or failed_target_id.is_empty() or (not expected_target_id.is_empty() and failed_target_id != expected_target_id):
		return false
	var challenge := run_state.challenge_config.duplicate(true)
	var modifiers: Dictionary = challenge.get("modifiers", {}) if typeof(challenge.get("modifiers", {})) == TYPE_DICTIONARY else {}
	var pins: Dictionary = modifiers.get("scenario_pins", {}) if typeof(modifiers.get("scenario_pins", {})) == TYPE_DICTIONARY else {}
	if not bool(modifiers.get("scenario_pins_apply_mutations", true)) and str(pins.get(failed_target_id, "")) == failed_scenario_id:
		return false
	pins[failed_target_id] = failed_scenario_id
	modifiers["scenario_pins"] = pins
	modifiers["scenario_pins_apply_mutations"] = false
	challenge["modifiers"] = modifiers
	run_state.challenge_config = challenge
	return true


func _clear_recent_result_feedback() -> void:
	last_game_result = {}
	last_environment_runtime_result = {}
	last_item_result = {}
	last_hook_result = {}
	immediate_environment_acknowledgement = ""


func select_game_action(action_id: String, action_kind: String, input_route_guarded: bool = false, refresh_presentation: bool = true) -> void:
	if current_game == null:
		_show_message("Enter a game before choosing an action.")
		return
	if _deferred_embedded_refresh_blocks_current_surface_input():
		deferred_embedded_refresh_blocked_surface_input_count += 1
		return
	if not input_route_guarded and input_policy.guard_player_input_route(false, "game_action:%s" % action_id):
		return
	var action := _available_game_action(action_id, action_kind)
	if action.is_empty():
		_show_message("That move is closed from here. Pick a lit action on the table.")
		return
	selected_action_id = str(action.get("id", ""))
	selected_action_kind = action_kind
	selected_action_label = _action_label(action)
	_set_current_screen(SCREEN_GAME)
	_show_message("Selected %s action: %s." % [_action_kind_label(action_kind), selected_action_label])
	if refresh_presentation:
		_refresh_after_game_selection()


func _on_game_surface_action(action: String, index: int, confirm_requested: bool = false) -> void:
	if current_game != null and current_game.get_id()=="scratch_tickets" and action in ["open_inventory_scratch","scratch_wait"]:
		if input_policy.guard_blocking_decision_or_transition(): return
		if action=="open_inventory_scratch": ticket_desk.open_inventory(false)
		else: back_to_environment()
		return
	if current_game == null:
		_show_message("Choose a game first.")
		_refresh()
		return
	if action != "surface_back" and _deferred_embedded_refresh_blocks_current_surface_input():
		deferred_embedded_refresh_blocked_surface_input_count += 1
		return
	if action == "cash_in_tickets":
		var game_id := current_game.get_id()
		if current_screen == SCREEN_GAME and TICKET_CASHIERS.has(game_id):
			var cashier: Dictionary = TICKET_CASHIERS[game_id]
			var action_id := "cash_cabinet_winners" if game_id == "scratch_tickets" else str(cashier.action_id)
			use_game_environment_hook(game_id, cashier.hook_id, action_id, true)
		return
	if input_policy.guard_player_input_route(false, action):
		return
	if action == "surface_back":
		back_to_environment()
		return
	if _surface_action_uses_game_binding(action):
		var bound_action := _current_game_bound_surface_action(action, index)
		if str(bound_action.get("action", action)) != action or int(bound_action.get("index", index)) != index:
			if _handle_module_surface_action(str(bound_action.get("action", action)), int(bound_action.get("index", index)), confirm_requested, true):
				return
	match action:
		"surface_stake_down":
			_adjust_surface_stake(-1, true)
			return
		"surface_stake_up":
			_adjust_surface_stake(1, true)
			return
		"surface_stake_max":
			_set_surface_stake_to_bound("max", true)
			return
	if _handle_module_surface_action(action, index, confirm_requested, true):
		return
	match action:
		"surface_legal":
			if _select_or_resolve_surface_game_action("legal", index, confirm_requested, true):
				return
		"surface_cheat":
			if _select_or_resolve_surface_game_action("cheat", index, confirm_requested, true):
				return
	if game_surface_canvas != null:
		game_surface_canvas.set_selected_index(index)
	_show_message("That part of the game is only visual right now.")
	_refresh()


func _surface_action_uses_game_binding(action: String) -> bool:
	return action == "surface_legal" \
		or action == "surface_cheat" \
		or action == "surface_stake_down" \
		or action == "surface_stake_up" \
		or action == "surface_stake_max"


func _current_game_bound_surface_action(action: String, index: int) -> Dictionary:
	if current_game == null or run_state == null:
		return {"action": action, "index": index}
	var surface_state: Dictionary = {}
	if game_surface_canvas != null:
		var rendered_state: Dictionary = game_surface_canvas.realtime_surface_state()
		if str(rendered_state.get("game_id", "")) == current_game.get_id():
			surface_state = rendered_state
	if surface_state.is_empty():
		surface_state = current_game.surface_state(run_state, run_state.current_environment, _current_game_surface_ui_state())
	var bindings: Dictionary = surface_state.get("surface_action_bindings", {}) if typeof(surface_state.get("surface_action_bindings", {})) == TYPE_DICTIONARY else {}
	var binding_value: Variant = bindings.get(action, {})
	if typeof(binding_value) != TYPE_DICTIONARY or (binding_value as Dictionary).is_empty():
		return {"action": action, "index": index}
	var binding: Dictionary = binding_value
	var resolved_action := str(binding.get("action", action))
	if resolved_action.is_empty():
		resolved_action = action
	return {
		"action": resolved_action,
		"index": int(binding.get("index", index)),
	}


func _on_game_surface_action_blocked(_action: String, reason: String) -> void:
	var message := reason.strip_edges()
	if message.is_empty():
		message = "That move is closed from here. Try a lit control."
	_show_message(message)
	_refresh()


func _on_game_surface_pointer_action(action: String, index: int, phase: String, board_position: Vector2) -> void:
	var notify_coach := phase != "move"
	if _deferred_embedded_refresh_blocks_current_surface_input():
		deferred_embedded_refresh_blocked_surface_input_count += 1
		return
	if current_game == null or input_policy.guard_player_input_route(false, action, notify_coach):
		return
	var lightweight_state := current_game.surface_pointer_uses_lightweight_ui_state(action)
	var ui_state := game_surface_ui_state.duplicate(false) if lightweight_state else _current_game_surface_ui_state()
	ui_state["selected_action_id"] = selected_action_id
	ui_state["selected_action_kind"] = selected_action_kind
	ui_state["selected_stake"] = int(game_surface_ui_state.get("selected_stake", selected_stake)) if lightweight_state else _current_selected_stake()
	var provider_contract: Dictionary = action_authority_contract if _current_game_uses_action_authority() else {}
	var command: Dictionary
	if bool(provider_contract.get("host_pointer_intent", false)):
		command = _sealed_action_host_pointer_intent(action, index, phase, board_position, ui_state)
	else:
		command = current_game.surface_pointer_command(action, index, phase, board_position, ui_state, run_state, run_state.current_environment)
	var surface_intent_key := str(provider_contract.get("surface_intent_key", ""))
	var surface_intent_index_key := str(provider_contract.get("surface_intent_index_key", ""))
	if not surface_intent_key.is_empty() and command.has(surface_intent_key):
		command = _sealed_action_host_surface_intent(
			str(command.get(surface_intent_key, "")),
			int(command.get(surface_intent_index_key, index)),
			false,
			_current_game_surface_input_time_msec()
		)
	command["_resolved_surface_ui_state"] = ui_state
	_apply_game_surface_command(command, index, false, notify_coach, true)


func _handle_module_surface_action(action: String, index: int, confirm_requested: bool, input_route_guarded: bool = false) -> bool:
	if current_game == null:
		return false
	var debug_coin_pusher_outer := bool(game_surface_ui_state.get("coin_pusher_debug_profile_stages", false))
	var debug_outer_started_usec := Time.get_ticks_usec() if debug_coin_pusher_outer else 0
	var debug_outer_stage_started_usec := debug_outer_started_usec
	var ui_state: Dictionary = {}
	if current_game.surface_action_uses_lightweight_ui_state(action):
		for key_value in current_game.surface_action_ui_state_keys():
			var key := str(key_value)
			if not key.is_empty() and game_surface_ui_state.has(key):
				ui_state[key] = game_surface_ui_state[key]
	else:
		ui_state = _current_game_surface_ui_state()
	var debug_outer_ui_state_usec := Time.get_ticks_usec() - debug_outer_stage_started_usec if debug_coin_pusher_outer else 0
	ui_state["selected_action_id"] = selected_action_id
	ui_state["selected_action_kind"] = selected_action_kind
	ui_state["selected_stake"] = _current_selected_stake()
	debug_outer_stage_started_usec = Time.get_ticks_usec() if debug_coin_pusher_outer else 0
	var preflight_actions_value: Variant = action_authority_contract.get("player_wager_preflight_actions", {})
	if typeof(preflight_actions_value) == TYPE_DICTIONARY:
		var preflight_action_id := str((preflight_actions_value as Dictionary).get(action, ""))
		if not preflight_action_id.is_empty():
			var preflight_cost := current_game.wager_cost_for_context(preflight_action_id, _current_selected_stake(), run_state, run_state.current_environment, ui_state)
			var player_funding_preview := run_state.preview_grand_casino_wager_funding(current_game.get_id(), preflight_cost, run_state.current_environment)
			if not bool(player_funding_preview.get("ok", false)):
				_show_message(str(player_funding_preview.get("message", "You do not have enough bankroll for that wager.")))
				_refresh()
				return true
	var command: Dictionary
	if _current_game_uses_action_authority():
		command = _sealed_action_host_surface_intent(action, index, confirm_requested, _current_game_surface_input_time_msec())
	else:
		command = current_game.surface_action_command(action, index, confirm_requested, ui_state, run_state, run_state.current_environment)
	var debug_outer_command_usec := Time.get_ticks_usec() - debug_outer_stage_started_usec if debug_coin_pusher_outer else 0
	command["_resolved_surface_ui_state"] = ui_state
	debug_outer_stage_started_usec = Time.get_ticks_usec() if debug_coin_pusher_outer else 0
	var handled := _apply_game_surface_command(command, index, confirm_requested, true, input_route_guarded)
	if debug_coin_pusher_outer and typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY:
		var debug_host_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {})
		debug_host_timing["outer_ui_state"] = debug_outer_ui_state_usec
		debug_host_timing["outer_surface_command"] = debug_outer_command_usec
		debug_host_timing["outer_apply_command"] = Time.get_ticks_usec() - debug_outer_stage_started_usec
		debug_host_timing["outer_total"] = Time.get_ticks_usec() - debug_outer_started_usec
	return handled


func _current_game_uses_action_authority() -> bool:
	if current_game == null:
		return false
	var authority_script: Script = ActionAuthorityScript
	if authority_script == null:
		return false
	var contract: Dictionary = action_authority_contract
	var resolve_method := StringName(contract.get("resolve_proposal_method", &""))
	var wager_method := StringName(contract.get("wager_cost_proposal_method", &""))
	if contract.is_empty() or resolve_method.is_empty() or wager_method.is_empty():
		return false
	var game_id := current_game.get_id()
	var canonical: Variant = game_module_cache.get(game_id, null)
	return not game_id.is_empty() \
		and canonical is GameModule \
		and current_game == canonical \
		and current_game.has_method(resolve_method) \
		and current_game.has_method(wager_method)


func _current_game_surface_input_time_msec() -> int:
	if game_surface_canvas != null and current_game != null and game_surface_canvas.is_visible_in_tree():
		var rendered_surface: Dictionary = game_surface_canvas.realtime_surface_state()
		if str(rendered_surface.get("game_id", "")) == current_game.get_id():
			return game_surface_canvas.surface_simulation_time_msec()
	return _environment_simulation_time_msec()


func _sealed_action_host_table_binding(environment: Dictionary = {}) -> String:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_table_binding(environment)


func _sealed_action_host_state_key() -> String:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_state_key()


func _sealed_action_host_ledger(candidate: RunState, create: bool = true, reconcile_checkpoint: bool = true) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_ledger(candidate, create, reconcile_checkpoint)


func _sealed_action_host_store_ledger(candidate: RunState, ledger: Dictionary) -> void:
	_sealed_action_host.bind(self)
	_sealed_action_host._sealed_action_host_store_ledger(candidate, ledger)


func _sealed_action_host_compact_evidence_method() -> StringName:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_compact_evidence_method()


func _sealed_action_host_compact_evidence_allowed(candidate: RunState, action_id: String, stake: int, session: Dictionary) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_compact_evidence_allowed(candidate, action_id, stake, session)


func _sealed_action_host_compact_evidence(candidate: RunState, action_id: String, stake: int, session: Dictionary) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_compact_evidence(candidate, action_id, stake, session)


func _sealed_action_host_trusted_context(candidate: RunState, stake: int, action_id: String = "") -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_trusted_context(candidate, stake, action_id)


func _sealed_action_host_transient_run_snapshot(candidate: RunState) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_transient_run_snapshot(candidate)


func _sealed_action_host_detached() -> RunState:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_detached()


func _sealed_action_host_can_commit_in_place(action_id: String = "") -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_can_commit_in_place(action_id)


func _sealed_action_host_transaction_candidate(action_id: String = "") -> RunState:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_transaction_candidate(action_id)


func _sealed_action_host_delivery_stake(command: Dictionary, session: Dictionary) -> int:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_delivery_stake(command, session)


func _sealed_action_host_in_place_session_intent_allowed(surface_action: String) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_in_place_session_intent_allowed(surface_action)


func _sealed_action_host_in_place_ledger() -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_in_place_ledger()


func _sealed_action_host_store_in_place_ledger(ledger: Dictionary) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_store_in_place_ledger(ledger)


func _sealed_action_host_in_place_session_intent(surface_action: String, index: int, confirm_requested: bool, surface_time_msec: int) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_in_place_session_intent(surface_action, index, confirm_requested, surface_time_msec)


func _sealed_action_host_restored_candidate(snapshot: Dictionary, layout_context: Dictionary = {}, trusted_environment: Dictionary = {}) -> RunState:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_restored_candidate(snapshot, layout_context, trusted_environment)


func _sealed_action_host_publish(candidate: RunState, action_id: String = "") -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_publish(candidate, action_id)


func _sealed_action_host_rollback_pending_delivery() -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_rollback_pending_delivery()


func _sealed_action_host_rejection(error_code: String, message: String, request_key: String = "") -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_rejection(error_code, message, request_key)


func _sealed_action_host_surface_intent(surface_action: String, index: int, confirm_requested: bool = false, surface_time_msec: int = -1) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_surface_intent(surface_action, index, confirm_requested, surface_time_msec)


func _sealed_action_host_surface_intent_impl(surface_action: String, index: int, confirm_requested: bool = false, surface_time_msec: int = -1) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_surface_intent_impl(surface_action, index, confirm_requested, surface_time_msec)


func _sealed_action_host_pointer_intent(surface_action: String, index: int, phase: String, board_position: Vector2, ui_state: Dictionary) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_pointer_intent(surface_action, index, phase, board_position, ui_state)


func _sealed_action_host_needs_auto_tick(surface_time_msec: int) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_needs_auto_tick(surface_time_msec)


func _sealed_action_host_auto_intent(surface_time_msec: int) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_auto_intent(surface_time_msec)


func _sealed_action_host_preview_wager_cost(action_id: String, stake: int) -> int:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_preview_wager_cost(action_id, stake)


func _sealed_action_host_prepare_delivery(action_id: String, stake: int, delivery_claim: Dictionary = {}) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_prepare_delivery(action_id, stake, delivery_claim)


func _sealed_action_host_is_canonical_replay(result: Dictionary) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_is_canonical_replay(result)


func _sealed_action_host_cached_replay(delivery_claim: Dictionary) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_cached_replay(delivery_claim)


func _sealed_action_host_present_cached_replay(result: Dictionary) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_present_cached_replay(result)


func _sealed_action_host_proposal_valid(proposal: Dictionary, proposal_input: Dictionary) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_proposal_valid(proposal, proposal_input)


func _sealed_action_host_candidate_proposal(resolve_method: StringName, action_id: String, stake: int, base_candidate: RunState, input_ledger: Dictionary, proposal_input: Dictionary, proposal_input_fingerprint: String, session: Dictionary, use_base_candidate: bool = false, compact_evidence: bool = false, fingerprint_output: bool = true) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_candidate_proposal(resolve_method, action_id, stake, base_candidate, input_ledger, proposal_input, proposal_input_fingerprint, session, use_base_candidate, compact_evidence, fingerprint_output)


func _sealed_action_host_candidate_proposals_match(first: Dictionary, replay: Dictionary, proposal_input: Dictionary, first_authority_evidence: Dictionary = {}, replay_authority_evidence: Dictionary = {}) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_candidate_proposals_match(first, replay, proposal_input, first_authority_evidence, replay_authority_evidence)


func _sealed_action_host_snapshot_ledger(snapshot: Dictionary) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_snapshot_ledger(snapshot)


func _sealed_action_host_snapshot_with_ledger(snapshot: Dictionary, ledger: Dictionary) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_snapshot_with_ledger(snapshot, ledger)


func _sealed_action_host_compact_proposal_ledger(ledger: Dictionary) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_compact_proposal_ledger(ledger)


func _sealed_action_host_expand_proposal_ledger(full_input: Dictionary, compact_input: Dictionary, compact_output: Dictionary) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_expand_proposal_ledger(full_input, compact_input, compact_output)


func _sealed_action_host_public_run_snapshot(value: Variant) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_public_run_snapshot(value)


func _sealed_action_host_proposal_fingerprints(proposal: Dictionary, proposal_input: Dictionary, compact_authority_evidence: Dictionary = {}, compact_component_fingerprints: Dictionary = {}) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_proposal_fingerprints(proposal, proposal_input, compact_authority_evidence, compact_component_fingerprints)


func _sealed_action_host_advance_environment_turn(candidate: RunState) -> Dictionary:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_advance_environment_turn(candidate)


func _sealed_action_host_resolve_intent(action_id: String, stake: int, delivery_claim: Dictionary = {}, prepared_claim: Dictionary = {}) -> Dictionary:
	if _rourke_resolution_dispatch_active and int(_rourke_resolution.get("step", -1)) in [4, 5]:
		var command: Dictionary = _rourke_resolution.get("command", {})
		var delivery: Dictionary = command.get("_sealed_action_host_delivery", {})
		if action_id == str(command.get("action_id", "")) and stake == int(delivery.get("stake", -1)) \
				and GameRitualRuntimeScript.canonical_json(delivery_claim) == GameRitualRuntimeScript.canonical_json(delivery):
			if int(_rourke_resolution["step"]) == 4:
				return _sealed_action_host.advance_rourke_owned_resolution(_rourke_resolution["authority"])
			return _rourke_resolution.get("result", {})
		return _sealed_action_host_rejection("stale_boundary", "Rourke result no longer matches its pending action.")
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_resolve_intent(action_id, stake, delivery_claim, prepared_claim)


func _sealed_action_host_normalize_result_authority(result: Dictionary, provider_contract: Dictionary) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_normalize_result_authority(result, provider_contract)


func _sealed_action_host_normalize_environment_turn(result: Dictionary, action_id: String) -> bool:
	_sealed_action_host.bind(self)
	return _sealed_action_host._sealed_action_host_normalize_environment_turn(result, action_id)


func _apply_game_surface_command(command: Dictionary, index: int = -1, confirm_requested: bool = false, notify_coach: bool = true, input_route_guarded: bool = false) -> bool:
	if command.is_empty() or not bool(command.get("handled", false)):
		return false
	if _deferred_embedded_refresh_blocks_current_surface_input():
		deferred_embedded_refresh_blocked_surface_input_count += 1
		return true
	if not game_surface_auto_resolving and not input_route_guarded and input_policy.guard_player_input_route(false, "ui:any", notify_coach):
		return true
	if not _rourke_resolution_dispatch_active and _rourke_resolution_uses_frames(command):
		_begin_rourke_resolution(command, index, confirm_requested, notify_coach)
		return true
	var preference_patch_value: Variant = command.get("surface_ui_preference_patch", {})
	if command.has("surface_ui_preference_patch") and typeof(preference_patch_value) == TYPE_DICTIONARY:
		var merged_preferences := game_surface_ui_state.duplicate(false)
		for preference_key in (preference_patch_value as Dictionary).keys():
			merged_preferences[preference_key] = (preference_patch_value as Dictionary)[preference_key]
		_store_current_game_surface_ui_state(merged_preferences, false)
	elif command.has("ui_state") and typeof(command.get("ui_state")) == TYPE_DICTIONARY:
		var command_ui_state: Dictionary = command.get("ui_state", {})
		if not command_ui_state.is_empty():
			_store_current_game_surface_ui_state(command_ui_state, not bool(command.get("surface_transient", false)))
	if command.has("selected_index") and game_surface_canvas != null:
		game_surface_canvas.set_selected_index(int(command.get("selected_index", index)))
	var direct_resolve := bool(command.get("direct_resolve", false))
	var skip_stake_validation := bool(command.get("skip_stake_validation", false))
	var direct_stake_override := int(command.get("set_stake", 0)) if direct_resolve and command.has("set_stake") else 0
	if command.has("stake_multiplier"):
		var multiplied_stake := _current_selected_stake() * int(command.get("stake_multiplier", 1))
		set_selected_stake(multiplied_stake, true)
	if command.has("set_stake") and not direct_resolve:
		set_selected_stake(int(command.get("set_stake", 0)), true)
	_play_surface_command_audio(command, index)
	var environment_changed := bool(command.get("environment_changed", false))
	if bool(command.get("request_wager_confirmation", false)):
		var confirmation_action_id := str(command.get("wager_confirmation_action_id", ""))
		var confirmation_stake := int(command.get("wager_confirmation_stake", 0))
		var confirmation_cost := _wager_cost_for_action(confirmation_action_id, confirmation_stake)
		if environment_changed:
			_autosave_foundation_run("Autosaved.")
		_refresh()
		if _wager_needs_final_bankroll_confirmation(current_game, confirmation_action_id, confirmation_stake, confirmation_cost):
			_show_wager_confirmation_popup(confirmation_action_id, confirmation_stake, confirmation_cost, false, false)
			pending_slot_auto_wager_context = {
				"run": run_state, "game": current_game,
				"environment_id": str(run_state.current_environment.get("id", "")),
				"state_key": current_game_state_key, "session": game_surface_session_generation,
				"bankroll": run_state.bankroll, "cost": confirmation_cost,
			}
		return true
	var action_id := str(command.get("action_id", ""))
	var action_kind := str(command.get("action_kind", ""))
	var resolved_surface_ui_state := _surface_command_resolution_ui_state(command)
	var authority_delivery: Dictionary = (command.get("_sealed_action_host_delivery", {}) as Dictionary).duplicate(true)
	var authority_prepared: Dictionary = (command.get("_sealed_action_host_prepared", {}) as Dictionary).duplicate(false) if typeof(command.get("_sealed_action_host_prepared", {})) == TYPE_DICTIONARY else {}
	if direct_resolve and not action_id.is_empty():
		_resolve_game_action(action_id, skip_stake_validation, bool(command.get("preserve_surface_ui_state", false)), false, resolved_surface_ui_state, true, direct_stake_override, authority_delivery, authority_prepared)
		return true
	if not action_id.is_empty() and not action_kind.is_empty():
		var already_selected := selected_action_id == action_id and selected_action_kind == action_kind
		var resolves_now := bool(command.get("resolve", false)) or confirm_requested or already_selected
		if not already_selected:
			var selection_patch: Variant = command.get("surface_state_patch", {})
			var has_selection_patch := typeof(selection_patch) == TYPE_DICTIONARY and not (selection_patch as Dictionary).is_empty()
			var prepared_settlement := resolves_now and skip_stake_validation \
				and action_id != "deal_baccarat" and not authority_prepared.is_empty() and not authority_delivery.is_empty() \
				and run_state != null and not run_state.is_tutorial_run()
			select_game_action(action_id, action_kind, true, not has_selection_patch and not prepared_settlement)
		if resolves_now:
			_resolve_game_action(action_id, skip_stake_validation, bool(command.get("preserve_surface_ui_state", false)), false, resolved_surface_ui_state, true, 0, authority_delivery, authority_prepared)
			return true
	elif command.has("message"):
		_show_message(str(command.get("message", "")))
	var surface_patch_value: Variant = command.get("surface_state_patch", {})
	if typeof(surface_patch_value) == TYPE_DICTIONARY and not (surface_patch_value as Dictionary).is_empty() and game_surface_canvas != null:
		game_surface_canvas.apply_surface_state_patch(surface_patch_value as Dictionary)
		if run_state != null and run_state.is_tutorial_run():
			coach_guidance.defer_boundary_refresh()
		return true
	if environment_changed:
		_autosave_foundation_run("Autosaved.")
	_refresh()
	return true


func _rourke_resolution_uses_frames(command: Dictionary) -> bool:
	if current_game == null or not is_inside_tree():
		return false
	var predicate := StringName(action_authority_contract.get("prepared_surface_direct_resolve_predicate_method", &""))
	return bool(command.get("direct_resolve", false)) and command.has("_sealed_action_host_prepared") \
		and not predicate.is_empty() and current_game.has_method(predicate) \
		and bool(current_game.call(predicate, run_state, str(command.get("action_id", ""))))


func _begin_rourke_resolution(command: Dictionary, index: int, confirm_requested: bool, notify_coach: bool) -> void:
	if not _rourke_resolution.is_empty():
		return
	_rourke_resolution_generation += 1
	_rourke_resolution = {"step": 0, "generation": _rourke_resolution_generation,
		"last_step_frame": Engine.get_process_frames(), "command": command.duplicate(false),
		"run": run_state, "game": current_game, "state_key": current_game_state_key,
		"index": index, "confirm": confirm_requested, "notify_coach": notify_coach}
	_show_message("Settling hand...")
	get_tree().process_frame.connect(Callable(self, "_advance_rourke_resolution").bind(true, _rourke_resolution_generation), CONNECT_ONE_SHOT)


func _advance_rourke_resolution(schedule_next: bool = true, generation: int = -1) -> void:
	if _rourke_resolution.is_empty() or (generation >= 0 and generation != int(_rourke_resolution.get("generation", -1))):
		return
	var transaction := _rourke_resolution
	var step := int(transaction["step"])
	if transaction.get("run") != run_state or (step <= 5 and (transaction.get("game") != current_game or str(transaction.get("state_key", "")) != current_game_state_key)):
		_end_rourke_resolution()
		return
	if schedule_next and int(transaction.get("last_step_frame", -1)) == Engine.get_process_frames():
		get_tree().process_frame.connect(Callable(self, "_advance_rourke_resolution").bind(true, int(transaction["generation"])), CONNECT_ONE_SHOT)
		return
	transaction["last_step_frame"] = Engine.get_process_frames()
	_rourke_resolution_dispatch_active = true
	match step:
		0:
			var command: Dictionary = transaction["command"]
			var delivery: Dictionary = command.get("_sealed_action_host_delivery", {})
			var authority: Dictionary = _sealed_action_host.begin_rourke_owned_resolution(str(command.get("action_id", "")),
				int(delivery.get("stake", 0)), delivery, command.get("_sealed_action_host_prepared", {}))
			if not authority.has("owned_step"):
				transaction["result"] = authority
				transaction["step"] = 5
			else:
				transaction["authority"] = authority
				transaction["step"] = 1
		1, 2, 3:
			var result: Dictionary = _sealed_action_host.advance_rourke_owned_resolution(transaction["authority"])
			if result.is_empty(): transaction["step"] = step + 1
			else:
				transaction["result"] = result
				transaction["step"] = 5
		4:
			var command: Dictionary = transaction["command"]
			var delivery: Dictionary = command.get("_sealed_action_host_delivery", {})
			var context: Dictionary = _sealed_action_host._sealed_action_host_trusted_context(run_state, int(delivery.get("stake", 0)), str(command.get("action_id", "")))
			if GameRitualRuntimeScript.canonical_fingerprint(context) != str(delivery.get("trusted_context_fingerprint", "")):
				transaction["result"] = _sealed_action_host_rejection("stale_boundary", "Rourke state changed while the hand was pending.")
			else:
				transaction["result"] = _sealed_action_host_resolve_intent(str(command.get("action_id", "")), int(delivery.get("stake", 0)), delivery, command.get("_sealed_action_host_prepared", {}))
			transaction["step"] = 5
		5:
			_apply_game_surface_command(transaction["command"], int(transaction["index"]), bool(transaction["confirm"]), bool(transaction["notify_coach"]), true)
			transaction["step"] = 6
		6:
			if transaction.has("terminal_profile_result"):
				_record_profile_run_result_once(transaction["terminal_profile_result"])
			transaction["step"] = 7
		7:
			if bool(transaction.get("terminal_presentation_pending", false)):
				if terminal_game_result_presentation.is_empty():
					_present_terminal_run_screen()
			elif bool(transaction.get("refresh_requested", false)):
				_finish_foundation_refresh()
			transaction["step"] = 8
		8:
			_end_rourke_resolution()
			return
	_rourke_resolution_dispatch_active = false
	if schedule_next:
		get_tree().process_frame.connect(Callable(self, "_advance_rourke_resolution").bind(true, int(transaction["generation"])), CONNECT_ONE_SHOT)


func _end_rourke_resolution() -> void:
	_clear_pending_rourke_terminal_surface()
	_rourke_resolution = {}
	_rourke_resolution_dispatch_active = false
	input_policy.sync_simulation_pause_owners()
	_request_crystal_ball_refresh()


func _clear_pending_rourke_terminal_surface() -> void:
	if not bool(_rourke_resolution.get("terminal_surface_cleanup_pending", false)):
		return
	_rourke_resolution.erase("terminal_surface_cleanup_pending")
	if game_surface_canvas != null:
		game_surface_canvas.clear_runtime_state()


func _drain_rourke_resolution() -> void:
	if _rourke_resolution_dispatch_active:
		return
	for _step in range(9):
		if _rourke_resolution.is_empty():
			return
		_advance_rourke_resolution(false)


func _cancel_rourke_resolution(refresh_view: bool = true) -> bool:
	if _rourke_resolution.is_empty():
		return true
	if bool(_rourke_resolution.get("result", {}).get(ActionAuthorityScript.HOST_COMMITTED_KEY, false)):
		if refresh_view: _drain_rourke_resolution()
		else: _end_rourke_resolution()
		return false
	if _rourke_resolution.get("run") != run_state or _rourke_resolution.get("game") != current_game:
		_end_rourke_resolution()
		return true
	var recovered := _sealed_action_host_rollback_pending_delivery()
	if not bool(recovered.get("ok", false)):
		return false
	if typeof(recovered.get("ui_state")) == TYPE_DICTIONARY:
		_store_current_game_surface_ui_state(recovered["ui_state"])
	_end_rourke_resolution()
	if refresh_view: _refresh()
	return true


func _surface_command_resolution_ui_state(command: Dictionary) -> Dictionary:
	var resolved_state: Dictionary = command.get("_resolved_surface_ui_state", {}) if typeof(command.get("_resolved_surface_ui_state", {})) == TYPE_DICTIONARY else {}
	var command_state: Dictionary = command.get("ui_state", {}) if typeof(command.get("ui_state", {})) == TYPE_DICTIONARY else {}
	if command_state.is_empty():
		return resolved_state
	if resolved_state.is_empty():
		return command_state
	var merged_state := resolved_state.duplicate(false)
	for key in command_state:
		merged_state[key] = command_state[key]
	return merged_state


func _deferred_embedded_refresh_blocks_current_surface_input() -> bool:
	return deferred_embedded_refresh_pending \
			and current_game != null \
			and current_game == deferred_embedded_refresh_game


func _play_surface_command_audio(command: Dictionary, fallback_index: int) -> void:
	if game_surface_canvas == null:
		return
	game_audio.bind_game_surface_audio_authority()
	if current_game != null and current_game.get_id() == "scratch_tickets":
		if game_surface_canvas.play_scratch_material(command,_game_surface_audio_authority): return
	var loop_stop := str(command.get("surface_audio_loop_stop", "")).strip_edges()
	if not loop_stop.is_empty():
		game_surface_canvas.surface_stop_audio_loop(loop_stop, _game_surface_audio_authority)
	var loop_start := str(command.get("surface_audio_loop_start", "")).strip_edges()
	if not loop_start.is_empty():
		game_surface_canvas.surface_start_audio_loop(loop_start, float(command.get("surface_audio_loop_volume_db", -10.0)), float(command.get("surface_audio_loop_pitch", 1.0)), _game_surface_audio_authority)
	var cue_id := str(command.get("surface_audio_cue", "")).strip_edges()
	if cue_id.is_empty():
		return
	var context: Dictionary = command.get("surface_audio_context", {}) if typeof(command.get("surface_audio_context", {})) == TYPE_DICTIONARY else {}
	context = context.duplicate(true)
	if not context.has("index"):
		context["index"] = int(command.get("selected_index", fallback_index))
	if not context.has("action"):
		context["action"] = str(command.get("surface_audio_action", ""))
	game_surface_canvas.surface_play_audio_cue(cue_id, context, _game_surface_audio_authority)


func _select_or_resolve_surface_game_action(action_kind: String, index: int, confirm_requested: bool, input_route_guarded: bool = false) -> bool:
	var actions := _game_action_view_list(action_kind)
	if index < 0 or index >= actions.size():
		_show_message("That table spot is only scenery. Pick a lit action.")
		return false
	var action: Dictionary = actions[index]
	var action_id := str(action.get("id", ""))
	if action_id.is_empty():
		_show_message("That table spot is only scenery. Pick a lit action.")
		return false
	if game_surface_canvas != null:
		game_surface_canvas.set_selected_index(index)
	var already_selected := selected_action_id == action_id and selected_action_kind == action_kind
	if already_selected or confirm_requested:
		if not already_selected:
			select_game_action(action_id, action_kind, input_route_guarded, false)
		_resolve_game_action(action_id, false, false, false, {}, input_route_guarded)
		return true
	select_game_action(action_id, action_kind, input_route_guarded)
	return true


func _adjust_surface_stake(delta: int, input_route_guarded: bool = false) -> bool:
	var current_stake := _current_selected_stake()
	var changed := set_selected_stake(current_stake + delta, input_route_guarded)
	_refresh()
	return changed


func _set_surface_stake_to_bound(bound_name: String, input_route_guarded: bool = false) -> bool:
	var range := _stake_range()
	if not bool(range.get("has_valid", false)):
		_show_message("No valid stake is available.")
		_refresh()
		return false
	var stake := int(range.get(bound_name, range.get("default", 1)))
	var changed := set_selected_stake(stake, input_route_guarded)
	_refresh()
	return changed


func _advance_game_surface_automation() -> void:
	if not terminal_game_result_presentation.is_empty():
		return
	if game_surface_auto_resolving or run_state == null or current_game == null:
		return
	if input_policy.simulation_progression_paused():
		return
	if _current_game_uses_action_authority():
		var surface_time_msec := _environment_simulation_time_msec()
		if not _sealed_action_host_needs_auto_tick(surface_time_msec):
			return
		var authority_ui_state := _current_game_surface_auto_tick_state()
		var authority_command := _sealed_action_host_auto_intent(surface_time_msec)
		_apply_game_surface_automation_command(authority_command, authority_ui_state)
		return
	if not current_game.surface_uses_auto_tick():
		return
	if not current_game.surface_auto_tick_may_be_active(game_surface_ui_state):
		return
	var tick_state := _current_game_surface_auto_tick_state()
	var ui_state := tick_state
	if not current_game.surface_needs_auto_tick(tick_state, run_state, run_state.current_environment):
		return
	if not current_game.surface_auto_action_uses_lightweight_ui_state():
		ui_state = _current_game_surface_ui_state()
	if not is_same(ui_state, tick_state) and not current_game.surface_needs_auto_tick(ui_state, run_state, run_state.current_environment):
		return
	var command := current_game.surface_auto_action_command(ui_state, run_state, run_state.current_environment, {})
	_apply_game_surface_automation_command(command, ui_state)


func _apply_game_surface_automation_command(command: Dictionary, ui_state: Dictionary) -> void:
	if command.is_empty() or not bool(command.get("handled", false)):
		return
	command["_resolved_surface_ui_state"] = ui_state
	game_surface_auto_resolving = true
	_apply_game_surface_command(command, -1, false)
	game_surface_auto_resolving = false


func _advance_game_surface_realtime_state() -> void:
	if game_surface_auto_resolving or run_state == null or current_game == null or game_surface_canvas == null:
		return
	if input_policy.simulation_progression_paused():
		return
	if current_screen != SCREEN_GAME or not game_surface_canvas.visible or not game_surface_canvas.is_visible_in_tree():
		return
	if not game_surface_canvas.surface_realtime_state_refresh_enabled():
		return
	var now_msec := _environment_simulation_time_msec()
	var now_units := now_msec * GAME_SURFACE_REALTIME_REFRESH_HZ
	if now_units + GAME_SURFACE_REALTIME_REFRESH_HZ < next_game_surface_realtime_refresh_units:
		return
	if next_game_surface_realtime_refresh_units > 0:
		var overdue_units := maxi(0, now_units - next_game_surface_realtime_refresh_units)
		next_game_surface_realtime_refresh_units += overdue_units - (overdue_units % 1000) + 1000
	else:
		next_game_surface_realtime_refresh_units = now_units + 1000
	last_game_surface_realtime_work_frame = Engine.get_process_frames()
	var patch := _game_surface_realtime_state_patch(now_msec)
	if patch.is_empty():
		return
	if perf_telemetry_overlay != null and typeof(patch.get("coin_pusher_last_step_metrics", {})) == TYPE_DICTIONARY:
		var native_metrics: Dictionary = patch.get("coin_pusher_last_step_metrics", {})
		if int(native_metrics.get("fixed_ticks", 0)) > 0:
			perf_telemetry_overlay.record_foundation_subsystem_usec("coin_pusher_native_step", maxi(0, int(native_metrics.get("elapsed_usec", 0))))
	game_surface_canvas.apply_surface_state_patch(patch)


func _advance_presented_bankroll() -> void:
	status_hud.advance_presented_bankroll()


func _presented_bankroll() -> int:
	if run_state == null:
		return 0
	return run_state.bankroll - int(presented_money_withheld.get("cash", 0)) if presented_bankroll_hold_active else run_state.bankroll


func _presented_chips() -> int:
	if run_state == null:
		return 0
	return run_state.grand_casino_chips - int(presented_money_withheld.get("chips", 0)) if presented_bankroll_hold_active else run_state.grand_casino_chips


func _presented_game_funds() -> int:
	if run_state != null and current_game != null and run_state.grand_casino_game_uses_chips(current_game.get_id(), run_state.current_environment):
		return _presented_bankroll() + _presented_chips()
	return _presented_bankroll()


func _visible_recent_bankroll_delta(bankroll_delta: int) -> int:
	return 0 if presented_bankroll_hold_active else bankroll_delta


func _advance_environment_game_runtime() -> void:
	if foreground_game_action_runtime_quiet_pending:
		foreground_game_action_runtime_quiet_pending = false
		return
	if environment_runtime_quiet_frames > 0:
		environment_runtime_quiet_frames -= 1
		return
	if game_surface_auto_resolving or run_state == null or library == null or run_state.is_terminal():
		return
	if (current_screen != SCREEN_ENVIRONMENT and current_screen != SCREEN_GAME) or meta_session_active:
		return
	if _foreground_game_blocks_environment_runtime():
		return
	if input_policy.simulation_progression_paused():
		return
	var now_msec := _environment_simulation_time_msec()
	var scanned := _advance_environment_game_runtime_for_environment(run_state.current_environment, now_msec)
	if run_state.is_terminal() or input_policy.simulation_progression_paused():
		return
	if not scanned:
		scanned = _advance_grand_casino_stored_main_floor_slot_runtime(now_msec)
	if scanned:
		environment_runtime_quiet_frames = 1


func _advance_environment_game_runtime_for_environment(environment_data: Dictionary, now_msec: int, game_ids_override: Array = []) -> bool:
	var game_ids_value: Variant = game_ids_override if not game_ids_override.is_empty() else environment_data.get("game_ids", [])
	if typeof(game_ids_value) != TYPE_ARRAY or (game_ids_value as Array).is_empty():
		return false
	var current_environment_id := str(run_state.current_environment.get("id", ""))
	var environment_id := str(environment_data.get("id", ""))
	var same_environment := current_environment_id == environment_id
	if environment_id.is_empty():
		return false
	if environment_runtime_scheduler.needs_reconcile(environment_id, now_msec, int(environment_data.get("environment_runtime_revision", 0))):
		_rebuild_environment_runtime_schedule(environment_data, game_ids_value as Array, now_msec, same_environment)
	var due := environment_runtime_scheduler.take_due(environment_id, now_msec)
	if due.is_empty():
		return false
	var game_id := str(due.get("game_id", ""))
	var state_key := str(due.get("state_key", ""))
	var game := _game_module_for_id(game_id)
	if game == null or not game.environment_runtime_enabled():
		return false
	if _environment_runtime_state_is_foreground(environment_data, game_id, state_key, same_environment):
		return false
	var previous_state_key_context := game.transient_state_key_context()
	game.set_transient_state_key_context(state_key)
	var compact_action_rollback := game.host_action_rollback_snapshot("spin", run_state, environment_data) if same_environment else {}
	var uses_compact_action_rollback := bool(compact_action_rollback.get("supported", false))
	var boundary_rollback_run := run_state.capture_runtime_rollback() if same_environment and not uses_compact_action_rollback else {}
	var active_keys_value: Variant = environment_data.get("active_game_state_keys", null)
	var using_scratch_active_keys := typeof(active_keys_value) != TYPE_DICTIONARY
	var active_keys: Dictionary
	if using_scratch_active_keys:
		environment_runtime_active_keys_scratch.clear()
		active_keys = environment_runtime_active_keys_scratch
		environment_data["active_game_state_keys"] = active_keys
	else:
		active_keys = active_keys_value as Dictionary
	var had_active_key := active_keys.has(game_id)
	var previous_active_key: Variant = active_keys.get(game_id)
	active_keys[game_id] = state_key
	var runtime_wager_cost := maxi(0, game.wager_cost_for_context("spin", 0, run_state, environment_data, {}))
	if _wager_needs_final_bankroll_confirmation(game, "spin", 0, runtime_wager_cost, {}, environment_data):
		_pause_environment_runtime_for_wager_confirmation(game, game_id, environment_data)
		_reschedule_environment_runtime_fixture(environment_data, game, game_id, state_key, now_msec)
		_show_wager_confirmation_popup("spin", runtime_wager_cost, runtime_wager_cost, true, false, game_id, state_key)
		_show_message("%s autoplay needs your approval before risking your last cash." % game.get_display_name())
		_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
		game.set_transient_state_key_context(previous_state_key_context)
		_refresh_runtime_environment_views()
		return true
	var rng := run_state.create_rng()
	var command := game.environment_runtime_tick(run_state, environment_data, rng, now_msec)
	_reschedule_environment_runtime_fixture(environment_data, game, game_id, state_key, now_msec)
	if command.is_empty() or not bool(command.get("handled", false)):
		_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
		game.set_transient_state_key_context(previous_state_key_context)
		return true
	if not same_environment:
		_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
		game.set_transient_state_key_context(previous_state_key_context)
		_commit_offscreen_environment_runtime_command(command, rng)
		return true
	var audio_cue := str(command.get("audio_cue", ""))
	if not audio_cue.is_empty():
		game_audio.play_environment_cue(audio_cue, float(command.get("audio_cue_volume_db", -1.0)))
	var result: Dictionary = command.get("result", {})
	if not result.is_empty():
		if bool(result.get("ok", false)):
			if not _advance_environment_turns_checked(1):
				if uses_compact_action_rollback:
					if not game.restore_host_action_rollback(compact_action_rollback, run_state, environment_data):
						push_error("Game module failed to restore its background runtime rollback token.")
				else:
					run_state.restore_runtime_rollback(boundary_rollback_run)
				_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
				game.set_transient_state_key_context(previous_state_key_context)
				_refresh_runtime_environment_views()
				return false
			if bool(result.get("host_apply_result", false)):
				GameModule.apply_result(run_state, result, rng)
			_evaluate_run_terminal_state()
			if run_state.is_terminal():
				_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
				game.set_transient_state_key_context(previous_state_key_context)
				_render_environment_screen()
				return true
		var receipt := _environment_runtime_result_receipt(result)
		last_environment_runtime_result = receipt
		if current_game == null:
			last_game_result = receipt.duplicate(true)
			status_hud.queue_settled_push_feedback(receipt)
			last_item_result = {}
			last_hook_result = {}
			_show_message(str(result.get("message", "")))
		elif bool(command.get("attention", false)) or bool(result.get("slot_pending_feature", false)):
			_show_message(str(result.get("message", command.get("message", ""))))
		_patch_environment_game_runtime_presentation(game, state_key)
		_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
		game.set_transient_state_key_context(previous_state_key_context)
		_advance_alcohol_absorption()
		if current_game != null:
			if not current_game.foundation_save_ready(run_state, run_state.current_environment):
				_autosave_foundation_run("Autosaved.")
			else:
				_prepare_foundation_run_save()
				_queue_environment_runtime_autosave()
		else:
			_queue_environment_runtime_autosave()
	elif command.has("message"):
		_show_message(str(command.get("message", "")))
		_refresh_runtime_environment_views()
	_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, using_scratch_active_keys)
	game.set_transient_state_key_context(previous_state_key_context)
	return true


func _patch_environment_game_runtime_presentation(game: GameModule, state_key: String) -> void:
	if game == null or run_state == null or environment_canvas == null:
		return
	var state_value: Variant
	if game.has_method("environment_object_state_for_state_key"):
		state_value = game.call("environment_object_state_for_state_key", run_state, run_state.current_environment, state_key)
	else:
		state_value = game.environment_object_state(run_state, run_state.current_environment)
	if typeof(state_value) != TYPE_DICTIONARY:
		return
	var object_state := state_value as Dictionary
	if object_state.is_empty():
		return
	var object_id := "game:%s" % state_key
	if interactable_object_catalog_cache_valid:
		for index in range(interactable_object_catalog_cache.size()):
			var object_value: Variant = interactable_object_catalog_cache[index]
			if typeof(object_value) != TYPE_DICTIONARY or str(object_value.get("object_id", "")) != object_id:
				continue
			var object_record := (object_value as Dictionary).duplicate(false)
			object_record["status_summary"] = str(object_state.get("status_summary", ""))
			object_record["state_badge"] = str(object_state.get("state_badge", ""))
			object_record["runtime_state"] = JsonCoerceScript._copy_dict(object_state.get("runtime_state", {}))
			object_record["visual_state"] = JsonCoerceScript._copy_dict(object_state.get("visual_state", {}))
			interactable_object_catalog_cache = interactable_object_catalog_cache.duplicate()
			interactable_object_catalog_cache[index] = object_record
			interactable_object_view_cache_valid = false
			break
	environment_canvas.apply_interactable_object_state_patch(object_id, object_state)
	if structured_hud != null:
		structured_hud.render_bankroll(_presented_bankroll())
		structured_hud.render_clock(FoundationHudViewModelScript.clock_model(run_state))
	_refresh_character_offer_visibility()


func _rebuild_environment_runtime_schedule(environment_data: Dictionary, game_ids: Array, now_msec: int, same_environment: bool) -> void:
	var environment_id := str(environment_data.get("id", ""))
	var entries: Array = []
	var active_keys_value: Variant = environment_data.get("active_game_state_keys", null)
	var using_scratch_active_keys := typeof(active_keys_value) != TYPE_DICTIONARY
	var active_keys: Dictionary
	if using_scratch_active_keys:
		environment_runtime_active_keys_scratch.clear()
		active_keys = environment_runtime_active_keys_scratch
		environment_data["active_game_state_keys"] = active_keys
	else:
		active_keys = active_keys_value as Dictionary
	var order_index := 0
	for game_id_value in game_ids:
		var game_id := str(game_id_value)
		var game := _room_game_source_for_id(game_id)
		if game == null or not game.environment_runtime_enabled():
			continue
		var previous_state_key_context := game.transient_state_key_context()
		var had_active_key := active_keys.has(game_id)
		var previous_active_key: Variant = active_keys.get(game_id)
		for state_key_value in _environment_runtime_state_keys(environment_data, game_id):
			var state_key := str(state_key_value)
			if _environment_runtime_state_is_foreground(environment_data, game_id, state_key, same_environment):
				continue
			game.set_transient_state_key_context(state_key)
			active_keys[game_id] = state_key
			var due_msec := game.environment_runtime_next_due_msec(run_state, environment_data, now_msec)
			if due_msec >= 0:
				entries.append({
					"game_id": game_id,
					"state_key": state_key,
					"due_msec": due_msec,
					"tie_key": "%04d|%s|%s" % [order_index, game_id, state_key],
				})
			order_index += 1
		_restore_environment_runtime_active_key(environment_data, active_keys, game_id, had_active_key, previous_active_key, false)
		game.set_transient_state_key_context(previous_state_key_context)
	if using_scratch_active_keys:
		environment_data.erase("active_game_state_keys")
		environment_runtime_active_keys_scratch.clear()
	environment_runtime_scheduler.replace(environment_id, entries, now_msec, int(environment_data.get("environment_runtime_revision", 0)))


func _reschedule_environment_runtime_fixture(environment_data: Dictionary, game: GameModule, game_id: String, state_key: String, now_msec: int) -> void:
	var environment_id := str(environment_data.get("id", ""))
	if environment_id.is_empty() or game == null:
		return
	var due_msec := game.environment_runtime_next_due_msec(run_state, environment_data, now_msec)
	environment_runtime_scheduler.upsert(environment_id, {
		"game_id": game_id,
		"state_key": state_key,
		"due_msec": due_msec,
		"tie_key": "%s|%s" % [game_id, state_key],
	}, int(environment_data.get("environment_runtime_revision", 0)))


func _invalidate_environment_runtime_schedule(environment_data: Dictionary = {}) -> void:
	var source := environment_data if not environment_data.is_empty() else (run_state.current_environment if run_state != null else {})
	var environment_id := str(source.get("id", ""))
	if not environment_id.is_empty():
		environment_runtime_scheduler.invalidate(environment_id)


func _environment_runtime_result_receipt(result: Dictionary) -> Dictionary:
	var receipt := result.duplicate(false)
	for key in [
		"slot_animation_plan",
		"slot_reel_timeline",
		"slot_reel_stop_times",
		"slot_grid",
		"slot_reel_stops",
		"slot_active_bonus",
		"slot_bonus_step",
	]:
		receipt.erase(key)
	if receipt.has("deltas") and typeof(receipt.get("deltas")) == TYPE_DICTIONARY:
		receipt["deltas"] = (receipt.get("deltas") as Dictionary).duplicate(true)
	return receipt


func _advance_grand_casino_stored_main_floor_slot_runtime(now_msec: int) -> bool:
	var current_archetype_id := str(run_state.current_environment.get("archetype_id", "")).strip_edges()
	if not [
		RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID,
		RunState.GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID,
	].has(current_archetype_id):
		return false
	if OS.has_feature("web") and now_msec - stored_grand_casino_runtime_last_msec < WEB_STORED_GRAND_CASINO_RUNTIME_INTERVAL_MSEC:
		return false
	var main_floor := run_state.peek_grand_casino_room_environment(RunState.GRAND_CASINO_ARCHETYPE_ID)
	var main_floor_slot_id := _main_floor_slot_game_id()
	if main_floor_slot_id.is_empty() or main_floor.is_empty() or not JsonCoerceScript._raw_string_array(main_floor.get("game_ids", [])).has(main_floor_slot_id):
		return false
	stored_grand_casino_runtime_last_msec = now_msec
	var scanned := _advance_environment_game_runtime_for_environment(main_floor, now_msec, [main_floor_slot_id])
	if scanned:
		run_state.store_grand_casino_room_environment(main_floor)
	return scanned


func _commit_offscreen_environment_runtime_command(command: Dictionary, rng: RngStream) -> void:
	var result_value: Variant = command.get("result", {})
	var result: Dictionary = result_value as Dictionary if typeof(result_value) == TYPE_DICTIONARY else {}
	if result.is_empty():
		return
	if bool(result.get("ok", false)):
		_apply_background_game_result(result, rng)
		_evaluate_run_terminal_state()
	if bool(command.get("attention", false)) or bool(result.get("slot_pending_feature", false)):
		last_environment_runtime_result = _environment_runtime_result_receipt(result)
	_queue_environment_runtime_autosave()


func _apply_background_game_result(result: Dictionary, rng: RngStream) -> void:
	var deltas_value: Variant = result.get("deltas", {})
	var deltas: Dictionary = (deltas_value as Dictionary).duplicate(false) if typeof(deltas_value) == TYPE_DICTIONARY else {}
	deltas = run_state.route_grand_casino_game_currency(result, deltas)
	var bankroll_delta := int(deltas.get("bankroll_delta", 0))
	if bankroll_delta != 0:
		run_state.change_bankroll(bankroll_delta)
	var chips_delta := int(deltas.get("chips_delta", 0))
	if chips_delta != 0:
		run_state.change_grand_casino_chips(chips_delta)
	if rng != null:
		run_state.save_rng(rng)
	run_state.record_background_game_result(result)
	if bool(result.get("slot_feature_triggered", false)):
		var story_value: Variant = deltas.get("story_log", [])
		if typeof(story_value) == TYPE_ARRAY:
			for entry_value in story_value as Array:
				if typeof(entry_value) == TYPE_DICTIONARY:
					run_state.log_story(entry_value as Dictionary)


func _main_floor_slot_game_id() -> String:
	if library == null:
		return ""
	for game_value in library.games:
		if typeof(game_value) != TYPE_DICTIONARY:
			continue
		var game_def := game_value as Dictionary
		if str(game_def.get("module_path", "")).ends_with("scripts/games/slot.gd"):
			return str(game_def.get("id", "")).strip_edges()
	return ""


func _environment_runtime_state_keys(environment_data: Dictionary, game_id: String) -> Array:
	var environment_id := str(environment_data.get("id", ""))
	var environment_cache_value: Variant = environment_runtime_state_key_cache.get(environment_id)
	if typeof(environment_cache_value) == TYPE_DICTIONARY:
		var environment_cache: Dictionary = environment_cache_value
		var cached_value: Variant = environment_cache.get(game_id)
		if typeof(cached_value) == TYPE_ARRAY:
			return cached_value as Array
	var result: Array = [game_id]
	var layout_value: Variant = environment_data.get("layout", {})
	var layout: Dictionary = layout_value as Dictionary if typeof(layout_value) == TYPE_DICTIONARY else {}
	var fixture_counts_value: Variant = layout.get("game_fixture_counts", {})
	var fixture_counts: Dictionary = fixture_counts_value as Dictionary if typeof(fixture_counts_value) == TYPE_DICTIONARY else {}
	var fixture_count := maxi(1, int(fixture_counts.get(game_id, 1)))
	for fixture_index in range(1, fixture_count):
		result.append("%s:%d" % [game_id, fixture_index + 1])
	var game_states_value: Variant = environment_data.get("game_states", {})
	var game_states: Dictionary = game_states_value as Dictionary if typeof(game_states_value) == TYPE_DICTIONARY else {}
	for key_value in game_states:
		var key := str(key_value)
		if key.begins_with("%s:" % game_id) and not result.has(key):
			result.append(key)
	if environment_runtime_state_key_cache.size() >= ENVIRONMENT_RUNTIME_STATE_KEY_CACHE_LIMIT and not environment_runtime_state_key_cache.has(environment_id):
		environment_runtime_state_key_cache.clear()
	if not environment_runtime_state_key_cache.has(environment_id):
		environment_runtime_state_key_cache[environment_id] = {}
	(environment_runtime_state_key_cache[environment_id] as Dictionary)[game_id] = result
	return result


func _restore_environment_runtime_active_key(environment_data: Dictionary, active_keys: Dictionary, game_id: String, had_active_key: bool, previous_active_key: Variant, using_scratch_active_keys: bool) -> void:
	if had_active_key:
		active_keys[game_id] = previous_active_key
	else:
		active_keys.erase(game_id)
	if using_scratch_active_keys:
		environment_data.erase("active_game_state_keys")
		environment_runtime_active_keys_scratch.clear()


func _set_environment_active_game_state_key(environment_data: Dictionary, game_id: String, state_key: String) -> void:
	var active_keys := JsonCoerceScript._copy_dict(environment_data.get("active_game_state_keys", {}))
	active_keys[game_id] = state_key
	environment_data["active_game_state_keys"] = active_keys


func _environment_active_game_state_key(environment_data: Dictionary, game_id: String) -> String:
	var clean_game_id := game_id.strip_edges()
	var active_keys := JsonCoerceScript._copy_dict(environment_data.get("active_game_state_keys", {}))
	var state_key := str(active_keys.get(clean_game_id, clean_game_id)).strip_edges()
	return state_key if not state_key.is_empty() else clean_game_id


func _environment_runtime_state_is_foreground(environment_data: Dictionary, game_id: String, state_key: String, same_environment: bool) -> bool:
	if not same_environment or current_game == null:
		return false
	if game_id != current_game.get_id():
		return false
	var foreground_state_key := current_game_state_key.strip_edges()
	if foreground_state_key.is_empty():
		foreground_state_key = _environment_active_game_state_key(environment_data, game_id)
	return state_key == foreground_state_key


func _restore_environment_active_game_state_keys(environment_data: Dictionary, active_keys: Dictionary) -> void:
	if active_keys.is_empty():
		environment_data.erase("active_game_state_keys")
	else:
		environment_data["active_game_state_keys"] = active_keys.duplicate(true)


func _foreground_game_blocks_environment_runtime() -> bool:
	if current_game == null:
		return false
	if current_game.foreground_blocks_environment_runtime_during_surface_presentation() and status_hud.game_surface_presentation_active():
		return true
	return current_game.foreground_blocks_environment_runtime(run_state, run_state.current_environment, game_surface_ui_state)


func _advance_alcohol_absorption() -> void:
	if run_state == null or run_state.is_terminal():
		return
	var progress := run_state.update_drunk_absorption()
	if int(progress.get("applied", 0)) <= 0:
		return
	_refresh_runtime_environment_views()
	_render_foundation_snapshots()


func _refresh_runtime_environment_views() -> void:
	_request_crystal_ball_refresh()
	_evaluate_run_terminal_state()
	_prepare_room_presentation_at_boundary()
	_refresh_world_header()
	if status_label != null:
		status_label.text = status_hud.hud_status_text()
	if objective_label != null:
		objective_label.text = status_hud.objective_hud_text()
	if save_status_label != null:
		save_status_label.text = status_hud.save_status_text()
	_style_hud_for_recent_consequence()
	_refresh_environment_result_feedback()
	_render_run_report()
	_render_result_panel()
	_render_foundation_snapshots()


func _current_game_surface_status() -> Dictionary:
	if game_surface_canvas == null:
		return {}
	return game_surface_canvas.surface_runtime_status()


func _current_game_surface_auto_tick_state() -> Dictionary:
	var ui_state: Dictionary = {
		"selected_action_id": selected_action_id,
		"selected_action_kind": selected_action_kind,
	}
	# Per-frame presentation borrows live state read-only.
	var auto_tick_keys: Array = current_game.surface_auto_tick_state_keys() if current_game != null else []
	if auto_tick_keys.has("selected_stake"):
		ui_state["selected_stake"] = _current_selected_stake()
	for key_value in auto_tick_keys:
		var key := str(key_value)
		if not key.is_empty() and game_surface_ui_state.has(key):
			ui_state[key] = game_surface_ui_state[key]
	return _apply_game_surface_time_fields(ui_state)


func _current_game_surface_realtime_ui_state(now_msec: int) -> Dictionary:
	var lightweight := current_game != null and current_game.surface_realtime_uses_lightweight_ui_state()
	if lightweight:
		game_surface_realtime_ui_state_scratch.clear()
		var ui_state := game_surface_realtime_ui_state_scratch
		var requested_keys := current_game.surface_realtime_ui_state_keys()
		for key_value in requested_keys:
			var key := str(key_value)
			if not key.is_empty() and game_surface_ui_state.has(key):
				ui_state[key] = game_surface_ui_state[key]
		ui_state["selected_action_id"] = selected_action_id
		ui_state["selected_action_kind"] = selected_action_kind
		if requested_keys.has("selected_stake"):
			ui_state["selected_stake"] = _current_selected_stake()
		if requested_keys.has("surface_runtime_status"):
			ui_state["surface_runtime_status"] = game_surface_canvas.surface_realtime_ui_status() if game_surface_canvas != null else {}
		if requested_keys.has("focused_talk_speaker"):
			ui_state["focused_talk_speaker"] = _focused_talk_speaker_snapshot()
		return _apply_game_surface_time_fields(ui_state, now_msec)
	var ui_state := game_surface_ui_state.duplicate(false)
	ui_state["selected_action_id"] = selected_action_id
	ui_state["selected_action_kind"] = selected_action_kind
	ui_state["selected_stake"] = _current_selected_stake()
	if not lightweight:
		ui_state["surface_runtime_status"] = game_surface_canvas.surface_realtime_ui_status() if game_surface_canvas != null else {}
		ui_state["focused_talk_speaker"] = _focused_talk_speaker_snapshot()
	return _apply_game_surface_time_fields(ui_state, now_msec)


func _game_surface_realtime_state_patch(now_msec: int, current_surface_state_override: Dictionary = {}) -> Dictionary:
	if current_game == null or run_state == null or game_surface_canvas == null:
		return {}
	if game_exit_settle_active:
		return {}
	var realtime_ui_started_usec := Time.get_ticks_usec()
	var ui_state := _current_game_surface_realtime_ui_state(now_msec)
	ui_state["reduce_motion"] = _reduce_motion_enabled()
	if perf_telemetry_overlay != null:
		perf_telemetry_overlay.record_foundation_subsystem_usec("surface_realtime_ui", Time.get_ticks_usec() - realtime_ui_started_usec)
	var current_surface_state: Dictionary = current_surface_state_override \
			if not current_surface_state_override.is_empty() \
			else game_surface_canvas.realtime_surface_state()
	if current_game.has_method("surface_realtime_state_patch"):
		var realtime_module_started_usec := Time.get_ticks_usec()
		var module_patch: Variant = current_game.surface_realtime_state_patch(run_state, run_state.current_environment, ui_state, current_surface_state)
		if perf_telemetry_overlay != null:
			perf_telemetry_overlay.record_foundation_subsystem_usec("surface_realtime_module", Time.get_ticks_usec() - realtime_module_started_usec)
		if typeof(module_patch) == TYPE_DICTIONARY:
			var typed_patch: Dictionary = module_patch
			if bool(typed_patch.get("request_foundation_autosave", false)):
				typed_patch.erase("request_foundation_autosave")
				call_deferred("_autosave_foundation_run", "Autosaved.", false)
			if str(typed_patch.get("coin_pusher_settlement_outcome", "")) == "no_payout" and not run_state.has_liquid_run_funds():
				call_deferred("_evaluate_run_terminal_state")
			var realtime_augment_started_usec := Time.get_ticks_usec()
			_augment_game_surface_realtime_patch(typed_patch, ui_state)
			if perf_telemetry_overlay != null:
				perf_telemetry_overlay.record_foundation_subsystem_usec("surface_realtime_augment", Time.get_ticks_usec() - realtime_augment_started_usec)
			return typed_patch
	var module_surface_state: Variant = current_game.surface_state(run_state, run_state.current_environment, ui_state)
	if typeof(module_surface_state) != TYPE_DICTIONARY:
		return {}
	var patch: Dictionary = module_surface_state
	_augment_game_surface_realtime_patch(patch, ui_state)
	return patch


func _game_surface_realtime_entry_anchor_patch(now_msec: int, current_surface_state: Dictionary) -> Dictionary:
	if current_game != null and current_game.has_method("surface_realtime_entry_anchor_patch"):
		var ui_state := _current_game_surface_realtime_ui_state(now_msec)
		var module_patch: Variant = current_game.surface_realtime_entry_anchor_patch(run_state, run_state.current_environment, ui_state, current_surface_state)
		if typeof(module_patch) == TYPE_DICTIONARY and not (module_patch as Dictionary).is_empty():
			var anchor_patch: Dictionary = module_patch
			anchor_patch["surface_time_msec"] = now_msec
			return anchor_patch
	return _game_surface_realtime_state_patch(now_msec, current_surface_state)


func _augment_game_surface_realtime_patch(patch: Dictionary, ui_state: Dictionary) -> void:
	game_audio.sync_surface_feature_music_state(patch)
	patch["surface_time_msec"] = int(ui_state["surface_time_msec"]) if ui_state.has("surface_time_msec") else _environment_simulation_time_msec()
	if current_game != null and current_game.surface_realtime_patch_preserves_host_state():
		return
	if patch.has("surface_renderer"):
		var surface_renderer := str(patch.get("surface_renderer", ""))
		patch["surface_life"] = str(patch.get("surface_life", _surface_life_for_renderer(surface_renderer)))
		patch["surface_cast"] = str(patch.get("surface_cast", _surface_cast_for_renderer(surface_renderer)))
	patch["bankroll"] = _presented_bankroll()
	patch["suspicion_level"] = run_state.suspicion_level()
	patch["drunk_level"] = run_state.drunk_level
	patch["drunk_time_scale"] = float(ui_state.get("drunk_time_scale", _current_drunk_time_scale()))
	patch["drunk_time_scale_percent"] = int(ui_state.get("drunk_time_scale_percent", 100))
	patch["drunk_world_speed_percent"] = int(ui_state.get("drunk_world_speed_percent", 100))
	patch["pending_drunk_absorption"] = run_state.pending_drunk_absorption_amount()
	patch["drunk_distortion_suppression_turns"] = run_state.drunk_distortion_suppression_turns
	patch["drunk_effect_mode"] = settings.drunk_effect_mode()
	patch["reduce_motion"] = _reduce_motion_enabled()
	patch["selected_action_id"] = selected_action_id
	patch["selected_action_kind"] = selected_action_kind
	patch["selected_action_label"] = selected_action_label
	patch["selected_stake"] = int(ui_state.get("selected_stake", _current_selected_stake()))


func _checkpoint_current_game_surface_ui_state() -> void:
	if current_game != null and run_state != null and not run_state.current_environment.is_empty() and not game_surface_ui_state.is_empty():
		current_game.checkpoint_surface_ui_state(_current_game_surface_ui_state(), run_state, run_state.current_environment)


func _reset_game_surface_runtime_state(checkpoint_source: bool = true, preserve_terminal_surface: bool = false) -> void:
	terminal_game_result_presentation = {}
	terminal_game_result_ready_msec = -1
	if not pending_slot_auto_wager_context.is_empty():
		popup_choices.hide_event_choice_popup()
	game_surface_session_generation += 1
	_invalidate_deferred_embedded_action_refresh()
	if checkpoint_source:
		_checkpoint_current_game_surface_ui_state()
	if game_exit_settle_active:
		if current_game != null:
			current_game.cancel_chunked_exit_settle()
		_set_game_exit_settle_active(false)
	if current_game != null:
		current_game.set_transient_state_key_context("")
	if game_surface_canvas != null:
		if preserve_terminal_surface:
			game_surface_canvas.stop_surface_audio()
			_rourke_resolution["terminal_surface_cleanup_pending"] = true
		else:
			game_surface_canvas.clear_runtime_state()
	game_audio.stop_surface_feature_music()
	game_surface_ui_state = {}
	game_surface_auto_resolving = false
	next_game_surface_realtime_refresh_units = 0
	last_game_surface_realtime_work_frame = -1
	_reset_drunk_time_surface_clock()


func _reset_drunk_time_surface_clock() -> void:
	drunk_time_anchor_real_msec = 0
	drunk_time_anchor_scaled_msec = 0
	drunk_time_last_scale = 1.0


func _current_drunk_time_scale() -> float:
	if run_state == null:
		return 1.0
	return clampf(run_state.drunk_time_scale(), RunState.DRUNK_TIME_SCALE_MIN, 1.0)


func _apply_game_surface_time_fields(ui_state: Dictionary, real_time_msec: int = -1) -> Dictionary:
	var now_msec := _environment_simulation_time_msec() if real_time_msec < 0 else real_time_msec
	var presentation_msec := now_msec
	if game_surface_canvas != null and current_game != null:
		var rendered_surface: Dictionary = game_surface_canvas.realtime_surface_state()
		if str(rendered_surface.get("game_id", "")) == current_game.get_id():
			presentation_msec = maxi(now_msec, game_surface_canvas.surface_presentation_time_msec())
	var time_scale := _current_drunk_time_scale()
	var speed_percent := clampi(int(round(time_scale * 100.0)), int(round(RunState.DRUNK_TIME_SCALE_MIN * 100.0)), 100)
	ui_state["surface_time_msec"] = now_msec
	ui_state["surface_presentation_time_msec"] = presentation_msec
	ui_state["drunk_time_scale"] = time_scale
	ui_state["drunk_time_scale_percent"] = speed_percent
	ui_state["drunk_world_speed_percent"] = speed_percent
	ui_state["drunk_scaled_surface_time_msec"] = _drunk_scaled_surface_time_msec(now_msec, time_scale)
	return ui_state


func _drunk_scaled_surface_time_msec(real_time_msec: int = -1, scale_value: float = -1.0) -> int:
	var now_msec := _environment_simulation_time_msec() if real_time_msec < 0 else real_time_msec
	var time_scale := clampf(scale_value if scale_value > 0.0 else _current_drunk_time_scale(), RunState.DRUNK_TIME_SCALE_MIN, 1.0)
	if drunk_time_anchor_real_msec <= 0:
		drunk_time_anchor_real_msec = now_msec
		drunk_time_anchor_scaled_msec = now_msec
		drunk_time_last_scale = time_scale
	if absf(time_scale - drunk_time_last_scale) > 0.001:
		drunk_time_anchor_scaled_msec += int(round(float(maxi(0, now_msec - drunk_time_anchor_real_msec)) * drunk_time_last_scale))
		drunk_time_anchor_real_msec = now_msec
		drunk_time_last_scale = time_scale
	return drunk_time_anchor_scaled_msec + int(round(float(maxi(0, now_msec - drunk_time_anchor_real_msec)) * time_scale))


func resolve_selected_game_action() -> void:
	if selected_action_id.is_empty():
		_show_message("Select a game action first.")
		return
	if input_policy.guard_player_input_route(false, "game_action:%s" % selected_action_id):
		return
	_resolve_game_action(selected_action_id, false, false, false, {}, true)


func set_selected_stake(stake: int, input_route_guarded: bool = false) -> bool:
	if not input_route_guarded and input_policy.guard_player_input_route():
		return false
	var range := _stake_range()
	if not bool(range.get("has_valid", false)):
		_show_message("No valid stake is available.")
		return false
	var min_stake := int(range.get("min", 1))
	var max_stake := int(range.get("max", min_stake))
	if stake < min_stake or stake > max_stake:
		_show_message("Stake must be between %d and %d." % [min_stake, max_stake])
		return false
	selected_stake = stake
	_show_message("Stake set to %d." % selected_stake)
	return true


func select_travel_option(target_id: String) -> bool:
	if input_policy.guard_player_input_route():
		return false
	var choice := _travel_choice(target_id)
	if choice.is_empty():
		_show_message("No open route leads there from this room.")
		return false
	selected_action_category = ACTION_CATEGORY_TRAVEL
	_set_current_screen(SCREEN_TRAVEL)
	var choice_target_id := str(choice.get("id", ""))
	focus_interactable_object("travel:leave")
	selected_world_map_node_id = choice_target_id
	if not bool(choice.get("enabled", true)):
		_show_message(str(choice.get("disabled_reason", "Route closed. Check hours or pick another stop.")))
		_refresh_world_map_overlay()
		_refresh_after_environment_selection()
		return false
	selected_travel_target_id = choice_target_id
	selected_travel_label = str(choice.get("label", selected_travel_target_id))
	_show_message("Route marked: %s." % selected_travel_label)
	_refresh_world_map_overlay()
	_refresh_after_environment_selection()
	return true


func confirm_selected_travel(require_immediate_result: bool = false, prepared_lifecycle_rollback: Dictionary = {}) -> bool:
	var caller_rollback := prepared_lifecycle_rollback if not prepared_lifecycle_rollback.is_empty() else ui_recovery.capture()
	ui_recovery.protect_coach_attention(caller_rollback)
	var result := _confirm_selected_travel_with_lifecycle_snapshot(require_immediate_result, caller_rollback)
	if not bool(result.get("preparing", false)):
		ui_recovery.commit_coach_attention(caller_rollback)
	return bool(result.get("ok", false))


func _confirm_selected_travel_with_lifecycle_snapshot(require_immediate_result: bool, caller_rollback: Dictionary) -> Dictionary:
	if not _room_action_authority_available():
		return {"ok": false}
	if run_state == null:
		return {"ok": false}
	if input_policy.guard_player_input_route(_closing_time_blocks_environment_actions()):
		return {"ok": false}
	if selected_travel_target_id.is_empty():
		_show_message("Select a travel destination first.")
		return {"ok": false}
	var choice := _travel_choice(selected_travel_target_id)
	if travel_transition_active or travel_presentation_active:
		_show_message("Travel is already in progress.")
		return {"ok": false}
	if choice.is_empty():
		_show_message("No open route leads there from this room.")
		_clear_selected_travel()
		_refresh()
		return {"ok": false}
	if not bool(choice.get("enabled", true)):
		_show_message(str(choice.get("disabled_reason", "Route closed. Check hours or pick another stop.")))
		_refresh()
		return {"ok": false}
	choice = choice.duplicate(true)
	choice["presentation_from_travel_menu"] = true
	var prepare_for_player := not require_immediate_result and is_inside_tree()
	return _travel_to_with_lifecycle_snapshot(str(choice.get("id", "")),
		str(choice.get("label", choice.get("id", ""))), choice, require_immediate_result, caller_rollback, prepare_for_player)


func wait_out_police_sweep() -> bool:
	if run_state == null or input_policy.guard_player_input_route(false, "sweep_wait"):
		return false
	var result := run_state.perform_sweep_wait_action()
	_show_message(str(result.get("message", "There is no sweep to wait out.")))
	if not bool(result.get("ok", false)):
		_refresh()
		return false
	_autosave_foundation_run("Autosaved.")
	if _apply_post_action_environment_interrupt("sweep_wait"):
		_refresh()
		return true
	_refresh()
	return true


func open_world_map(force_closing_allowed: bool = false, emergency_room_recovery: bool = false) -> bool:
	if run_state == null:
		return false
	if _is_environment_test_session():
		room_workshop.open_environment_test_menu()
		return true
	if emergency_room_recovery:
		if not _room_recovery_active_for_current_room() or not input_policy.blocking_modal_message().is_empty():
			return false
	elif input_policy.guard_player_input_route(force_closing_allowed, "map"):
		return false
	var previous_room := _read_only_room_stamp(current_screen)
	world_map_previous_focus_owner = get_viewport().gui_get_focus_owner() if modal_focus_scope == null else null
	clear_interaction_focus(false, false)
	if environment_canvas != null:
		environment_canvas.set_selected_object("")
	selected_action_category = ACTION_CATEGORY_TRAVEL
	_set_current_screen(SCREEN_TRAVEL)
	_clear_world_map_selection(false)
	if world_map_overlay != null:
		world_map_overlay.visible = true
		world_map_overlay.move_to_front()
	scene_overlays.layout_world_map_panel()
	coach_guidance.sync_coach_focus_visibility()
	_request_world_map_button_relayout()
	if previous_room.is_empty():
		_refresh()
	else:
		_invalidate_run_screen_layout()
		if _refresh_run_boundary() and previous_room == _read_only_room_stamp(SCREEN_TRAVEL) \
				and not _environment_canvas_snapshot_is_stale():
			_render_prepared_environment_header()
			_render_prepared_environment_overlays()
			_finish_run_refresh_controls()
		else:
			_finish_foundation_refresh()
	if world_map_nodes_layer.has_method("show_all_stops"):
		world_map_nodes_layer.show_all_stops(false)
	_world_map_room_stamp = _read_only_room_stamp(SCREEN_TRAVEL)
	if modal_focus_scope != null and world_map_overlay != null:
		var map_controls := _world_map_focus_controls()
		var initial_focus: Control = map_controls[0] if not map_controls.is_empty() else world_map_close_button
		modal_focus_scope.call("push_scope", world_map_overlay, initial_focus, null, map_controls)
	call_deferred("_focus_world_map_entry")
	return true


func _prewarm_world_map_overlay_for_run() -> void:
	if run_state == null or world_map_overlay == null:
		return
	if not run_state.has_world_map() and not _is_meta_session():
		return
	var was_visible := world_map_overlay.visible
	_clear_world_map_selection(false)
	world_map_overlay.visible = true
	_refresh_world_map_overlay()
	_set_world_map_detail_badges(_world_map_detail_badge_prewarm_sample())
	_set_world_map_detail_badges([])
	world_map_overlay.visible = was_visible


func close_world_map() -> void:
	var previous_room := _world_map_room_stamp
	var reuse_room := not previous_room.is_empty() and previous_room == _read_only_room_stamp(SCREEN_TRAVEL) \
		and input_policy.world_map_overlay_is_visible()
	_world_map_room_stamp = PackedInt64Array()
	if world_map_overlay_controller != null:
		world_map_overlay_controller.cancel_navigation_gesture()
	_clear_world_map_selection(false)
	if world_map_overlay != null:
		if modal_focus_scope != null:
			modal_focus_scope.call("pop_scope", world_map_overlay)
		world_map_overlay.visible = false
	coach_guidance.sync_coach_focus_visibility()
	if current_screen == SCREEN_TRAVEL:
		_set_current_screen(SCREEN_ENVIRONMENT)
		if reuse_room and _settle_read_only_room_return(previous_room):
			environment_canvas.clear_world_map_snapshot()
			_render_prepared_environment_header()
			_render_prepared_environment_overlays()
			_finish_run_refresh_controls()
		else:
			_refresh()
	if modal_focus_scope == null:
		call_deferred("_restore_world_map_focus")
	else:
		world_map_previous_focus_owner = null


func _focus_world_map_entry() -> void:
	if not input_policy.world_map_overlay_is_visible():
		return
	scene_overlays.ensure_world_map_overlay_controller()
	world_map_overlay_controller.focus_first_available(world_map_close_button)
	_refresh_world_map_focus_scope()


func _world_map_focus_controls() -> Array[Control]:
	var controls: Array[Control] = []
	if world_map_overlay_controller == null or not world_map_overlay_controller.has_method("focus_controls"):
		return controls
	if is_instance_valid(city_destinations_menu) and city_destinations_menu.is_visible_in_tree() and not city_destinations_menu.disabled:
		controls.append(city_destinations_menu)
	if is_instance_valid(city_view_menu) and city_view_menu.is_visible_in_tree():
		controls.append(city_overview_button)
		controls.append(city_view_menu)
	for value in world_map_overlay_controller.call("focus_controls"):
		var control := value as Control
		if control != null:
			controls.append(control)
	return controls


func _refresh_world_map_focus_scope() -> void:
	if world_map_overlay == null or not world_map_overlay.visible:
		return
	if modal_focus_scope == null or modal_focus_scope.call("active_root") != world_map_overlay:
		if world_map_overlay_controller != null:
			world_map_overlay_controller.refresh_focus_neighbors()
		return
	# The active modal handles keyboard and controller traversal itself.
	# Moving a pin does not also need four Godot spatial-neighbor searches.
	var controls := _world_map_focus_controls()
	var preferred: Control = controls[0] if not controls.is_empty() else world_map_close_button
	modal_focus_scope.call("refresh_scope", world_map_overlay, preferred, controls)


func _restore_world_map_focus() -> void:
	if is_instance_valid(world_map_previous_focus_owner) and world_map_previous_focus_owner.is_visible_in_tree():
		world_map_previous_focus_owner.grab_focus()
	world_map_previous_focus_owner = null


func _hide_world_map_overlay() -> void:
	_world_map_room_stamp = PackedInt64Array()
	_clear_world_map_selection(false)
	if world_map_overlay != null:
		if modal_focus_scope != null:
			modal_focus_scope.call("pop_scope", world_map_overlay)
		world_map_overlay.visible = false
	world_map_previous_focus_owner = null


func _clear_world_map_selection(refresh_overlay: bool = true) -> void:
	scene_overlays.ensure_world_map_overlay_controller()
	world_map_overlay_controller.clear_selection()
	scene_overlays.sync_world_map_overlay_controller_to_host()
	if refresh_overlay:
		_refresh_world_map_overlay()


func select_world_map_node(node_id: String) -> bool:
	if input_policy.guard_blocking_decision_or_transition():
		return false
	var clean_id := node_id.strip_edges()
	if clean_id.is_empty():
		return false
	scene_overlays.sync_world_map_overlay_controller_from_host()
	if _is_meta_session():
		return _select_meta_world_map_node(clean_id)
	if run_state != null and run_state.has_world_map() and not WorldMapScript.is_node_visible(run_state.world_map, clean_id):
		_show_message("That stop is not on your map yet.")
		_refresh_world_map_overlay()
		return false
	var choice := _travel_choice(clean_id)
	var current_node_id := run_state.current_world_node_id() if run_state != null else ""
	var visible_node_ids := _world_map_node_ids(_world_map_snapshot())
	if not choice.is_empty() and not visible_node_ids.has(clean_id):
		visible_node_ids.append(clean_id)
	var result: Dictionary = world_map_overlay_controller.select_run_node(clean_id, current_node_id, visible_node_ids, choice)
	scene_overlays.sync_world_map_overlay_controller_to_host()
	var message := str(result.get("message", ""))
	if not message.is_empty():
		_show_message(message)
	if bool(result.get("refresh", false)):
		if OS.has_feature("web") and input_policy.world_map_overlay_is_visible() and world_map_layout_snapshot.has("city_seed"):
			_present_web_city_selection(choice)
		else:
			_refresh_world_map_overlay(choice)
	if bool(result.get("ok", false)) and bool(choice.get("enabled", false)) and not OS.has_feature("web"):
		var departure := _map_departure_quote(clean_id, choice)
		if not departure.is_empty():
			_build_travel_cinematic_overlay()
			travel_cinematic_overlay.queue_departure_art(departure)
	return bool(result.get("ok", false))


func _queue_player_map_travel() -> void:
	if not _pending_player_map_travel.is_empty() or input_policy.guard_blocking_decision_or_transition():
		return
	var choice := _travel_choice(selected_world_map_node_id)
	if _is_meta_session() or not bool(choice.get("enabled", false)):
		confirm_world_map_travel()
		return
	var departure := _map_departure_quote(selected_world_map_node_id, choice)
	_pending_player_map_travel = {"run": run_state, "target_id": selected_world_map_node_id,
		"frame": Engine.get_process_frames(), "departure": departure}
	if OS.has_feature("web") and not departure.is_empty():
		_build_travel_cinematic_overlay()
		travel_cinematic_overlay.queue_departure_art(departure)
	if not _should_use_atomic_web_travel_transition():
		game_module_script_prewarm_requests.clear()
	world_map_confirm_button.text = "Preparing..."
	world_map_confirm_button.disabled = true


func _advance_player_map_travel() -> void:
	if is_instance_valid(world_map_nodes_layer) and bool(world_map_nodes_layer.get("loading")):
		return
	var frames_waited := Engine.get_process_frames() - int(_pending_player_map_travel["frame"])
	if frames_waited < 2:
		return
	if not bool(_pending_player_map_travel.get("departure_started", false)):
		var departure: Dictionary = _pending_player_map_travel["departure"]
		if not departure.is_empty() and is_instance_valid(travel_cinematic_overlay) \
				and not travel_cinematic_overlay.poll_departure_art():
			return
		_pending_player_map_travel["departure_started"] = true
		if _pending_player_map_travel["run"] == run_state:
			_begin_quoted_map_departure(departure)
		return
	if script_prewarm_thread != null or not game_module_script_prewarm_requests.is_empty():
		return
	var pending := _pending_player_map_travel
	_pending_player_map_travel = {}
	world_map_confirm_button.text = "Travel"
	if pending["run"] != run_state or str(pending["target_id"]) != selected_world_map_node_id:
		_cancel_quoted_map_departure()
		_refresh_world_map_overlay()
		return
	world_map_confirm_button.disabled = false
	var result := _confirm_world_map_travel(true)
	if bool(result.get("preparing", false)):
		_pending_player_map_travel = pending
	elif not bool(result.get("ok", false)):
		_cancel_quoted_map_departure()


func _map_departure_quote(target_id: String, choice: Dictionary) -> Dictionary:
	if run_state == null or (user_settings != null and user_settings.reduce_motion):
		return {}
	var route: Dictionary = choice.get("route", {})
	var method := str(choice.get("travel_method_kind", ""))
	if bool(choice.get("local_casino_room", false)) or bool(choice.get("local_door", false)) \
			or method not in TravelJourneyReceiptScript.STANDARD_METHOD_KINDS \
			or bool(run_state.travel_route_risk(route, target_id).get("triggered", false)):
		return {}
	var target := WorldMapScript.node_metadata_by_id(run_state.world_map, target_id)
	var archetype := str(target.get("archetype_id", target_id))
	var source_archetype := str(run_state.current_environment.get("archetype_id", ""))
	return {
		"origin_archetype_id": source_archetype,
		"departed_game_clock_minutes": run_state.game_clock_minutes,
		"presentation_key": TravelJourneyReceiptScript.PRESENTATION_KEY if source_archetype == "back_alley" and archetype == "bar" else TravelJourneyReceiptScript.STANDARD_PRESENTATION_KEY,
		"travel_method_kind": method, "travel_method_label": WorldMapScript.travel_method_label(method),
		"base_minutes": int(choice.get("travel_minutes", 0)), "quoted_departure_fare": int(choice.get("cost", 0)),
		"origin_label": str(run_state.current_environment.get("display_name", "")),
		"effective_destination_archetype_id": archetype, "destination_label": str(choice.get("label", target_id)),
	}


func _begin_quoted_map_departure(quote: Dictionary) -> void:
	if quote.is_empty():
		return
	_build_travel_cinematic_overlay()
	var contrast := user_settings != null and user_settings.high_contrast
	var text_scale := user_settings.text_scale() * user_settings.ui_scale if user_settings != null else 1.0
	var appearance := CharacterAppearanceSnapshotScript.from_run(run_state, library)
	travel_cinematic_overlay.city_map = world_map_nodes_layer
	travel_cinematic_overlay.present_departure(quote, contrast, text_scale, appearance)


func _cancel_quoted_map_departure() -> void:
	if is_instance_valid(travel_cinematic_overlay) and travel_cinematic_overlay.departure_pending():
		travel_cinematic_overlay.cancel()


func confirm_world_map_travel() -> Dictionary:
	return _confirm_world_map_travel(false)


func _confirm_world_map_travel(prepare_for_player: bool) -> Dictionary:
	var caller_rollback := ui_recovery.capture()
	if input_policy.guard_blocking_decision_or_transition():
		return {"ok": false, "errors": ["Travel is currently blocked."]}
	scene_overlays.sync_world_map_overlay_controller_from_host()
	var confirmed_target_id := selected_world_map_node_id
	if confirmed_target_id.is_empty() and not selected_travel_target_id.is_empty():
		confirmed_target_id = selected_travel_target_id
	if confirmed_target_id.is_empty():
		_show_message("Select a map stop first.")
		ui_recovery.restore(caller_rollback)
		return {"ok": false, "errors": ["Select a map stop first."]}
	if _is_meta_session():
		var meta_result := _confirm_meta_world_map_travel()
		if not bool(meta_result.get("ok", false)):
			ui_recovery.restore(caller_rollback)
		return meta_result
	var coach_travel_action := "travel:%s" % confirmed_target_id
	var choice := _travel_choice(confirmed_target_id)
	var result: Dictionary = world_map_overlay_controller.confirm_run_selection(choice)
	scene_overlays.sync_world_map_overlay_controller_to_host()
	if str(result.get("action", "")) != "travel":
		var message := str(result.get("message", ""))
		if not message.is_empty():
			_show_message(message)
		if bool(result.get("refresh", false)):
			_refresh_world_map_overlay()
		ui_recovery.restore(caller_rollback)
		return {"ok": false, "errors": [message if not message.is_empty() else "Map travel is not available."]}
	if world_map_overlay != null:
		if modal_focus_scope != null:
			modal_focus_scope.call("pop_scope", world_map_overlay)
		world_map_overlay.visible = false
	coach_guidance.sync_coach_focus_visibility()
	ui_recovery.protect_coach_attention(caller_rollback)
	if coach_overlay != null:
		var completed_lesson_id: String = coach_overlay.active_lesson_id()
		if coach_overlay.notify_action(coach_travel_action) and not completed_lesson_id.is_empty():
			coach_guidance.advance_completed_tutorial_action_dialogue(completed_lesson_id)
	var travel_choice := JsonCoerceScript._copy_dict(result.get("choice", {}))
	travel_choice["_caller_presents_travel_failure"] = true
	travel_choice["presentation_from_travel_menu"] = true
	var travel_result := _travel_to_with_lifecycle_snapshot(str(result.get("target_id", "")), str(result.get("label", result.get("target_id", ""))), travel_choice, true, caller_rollback, prepare_for_player)
	if not bool(travel_result.get("preparing", false)):
		_settle_world_map_travel_confirmation(travel_result, caller_rollback)
	return travel_result


func _settle_world_map_travel_confirmation(travel_result: Dictionary, caller_rollback: Dictionary) -> void:
	if bool(travel_result.get("ok", false)):
		ui_recovery.commit_coach_attention(caller_rollback)
	else:
		var travel_errors := JsonCoerceScript._copy_array(travel_result.get("errors", []))
		var rejection := str(travel_errors[0]) if not travel_errors.is_empty() else "The trip could not be completed safely."
		_show_environment_action_acknowledgement(rejection)
		ui_recovery.refresh_after_rollback(caller_rollback)


func _select_meta_world_map_node(node_id: String) -> bool:
	var choice := _meta_travel_choice(node_id)
	var result: Dictionary = world_map_overlay_controller.select_meta_node(node_id, meta_session_location_id, _meta_map_node_ids(), choice)
	scene_overlays.sync_world_map_overlay_controller_to_host()
	var message := str(result.get("message", ""))
	if not message.is_empty():
		_show_message(message)
	if bool(result.get("refresh", false)):
		_refresh_world_map_overlay()
	return bool(result.get("ok", false))


func _confirm_meta_world_map_travel() -> Dictionary:
	var caller_rollback := ui_recovery.capture()
	var choice := _meta_travel_choice(selected_world_map_node_id)
	var result: Dictionary = world_map_overlay_controller.confirm_meta_selection(meta_session_location_id, choice)
	scene_overlays.sync_world_map_overlay_controller_to_host()
	if str(result.get("action", "")) != "meta_travel":
		var message := str(result.get("message", ""))
		if not message.is_empty():
			_show_message(message)
		if bool(result.get("refresh", false)):
			_refresh_world_map_overlay()
		ui_recovery.restore(caller_rollback)
		return {"ok": false, "errors": [message if not message.is_empty() else "Meta travel is not available."]}
	if world_map_overlay != null:
		if modal_focus_scope != null:
			modal_focus_scope.call("pop_scope", world_map_overlay)
		world_map_overlay.visible = false
	var target_id := str(result.get("target_id", META_LOCATION_HOME))
	if target_id == META_LOCATION_START_RUN:
		start_meta_quick_run()
		return {"ok": true, "errors": []}
	var meta_result := _enter_meta_location(target_id)
	if not bool(meta_result.get("ok", false)):
		ui_recovery.restore(caller_rollback)
	return meta_result


func select_event_choice(event_id: String, choice_id: String, refresh_presentation: bool = true) -> bool:
	var visible_popup_choice := _event_choice_popup_is_visible() and input_policy.event_choice_popup_allows_event_resolution(event_id)
	if not visible_popup_choice and input_policy.guard_player_input_route():
		return false
	var event_option := _eligible_event_option(event_id)
	if event_option.is_empty():
		_show_message("Event is not available.")
		return false
	var choice := _event_choice(event_option, choice_id)
	if choice.is_empty():
		_show_message("Event choice is not available.")
		return false
	selected_event_id = event_id
	selected_event_choice_id = choice_id
	selected_event_label = str(event_option.get("display_name", event_id))
	selected_event_choice_label = str(choice.get("label", choice_id))
	selected_action_category = ACTION_CATEGORY_EVENTS
	_set_current_screen(SCREEN_EVENT)
	var event_object_id := "event:%s" % selected_event_id
	if not refresh_presentation and selected_object_id == event_object_id \
			and focus_target_id == event_object_id and current_context_mode == CONTEXT_MODE_EVENT \
			and run_state != null and environment_canvas != null \
			and environment_canvas.selected_object_id == event_object_id \
			and not str(run_state.current_environment.get("id", "")).is_empty() \
			and str(environment_canvas.foundation_snapshot.get("id", "")) == str(run_state.current_environment.get("id", "")) \
			and str(environment_canvas.foundation_snapshot.get("current_layer_id", "")) == str(run_state.current_environment.get("current_layer_id", "")):
		_acknowledge_interactable_object_focus(event_object_id)
	else:
		focus_interactable_object(event_object_id)
	_show_message("Selected event choice: %s." % selected_event_choice_label)
	if refresh_presentation:
		_refresh_after_environment_selection()
	return true


func confirm_selected_event_choice(lifecycle_rollback: Dictionary = {}) -> Dictionary:
	if selected_event_id.is_empty() or selected_event_choice_id.is_empty():
		_show_message("Select an event choice first.")
		return {"ok": false, "errors": ["Select an event choice first."]}
	return resolve_event_choice(selected_event_id, selected_event_choice_id, lifecycle_rollback)


func activate_event_choice_action(event_id: String, choice_id: String) -> bool:
	if not _event_response_transaction.is_empty():
		return false
	var caller_rollback := _begin_event_choice_action(event_id, choice_id)
	if caller_rollback.is_empty():
		return false
	return _finish_event_choice_action(caller_rollback, confirm_selected_event_choice(caller_rollback))


func _begin_event_choice_action(event_id: String, choice_id: String, lifecycle_rollback: Dictionary = {}) -> Dictionary:
	var caller_rollback := lifecycle_rollback if not lifecycle_rollback.is_empty() and lifecycle_rollback.get("run_state_ref") == run_state else ui_recovery.capture()
	ui_recovery.protect_coach_attention(caller_rollback)
	coach_guidance.record_tutorial_action_if_authored("event:%s" % event_id)
	if coach_overlay != null:
		var completed_lesson_id: String = coach_overlay.active_lesson_id()
		if coach_overlay.notify_action("event:%s" % event_id) and not completed_lesson_id.is_empty():
			coach_guidance.consume_recorded_tutorial_action("event:%s" % event_id)
			coach_guidance.advance_completed_tutorial_action_dialogue(completed_lesson_id)
	if not select_event_choice(event_id, choice_id, false):
		ui_recovery.restore(caller_rollback)
		return {}
	return caller_rollback


func _finish_event_choice_action(caller_rollback: Dictionary, event_result: Dictionary) -> bool:
	if not bool(event_result.get("ok", false)):
		ui_recovery.restore(caller_rollback)
		_present_event_resolution_failure(event_result)
		ui_recovery.refresh_after_rollback(caller_rollback)
		return false
	ui_recovery.commit_coach_attention(caller_rollback)
	return true


func _present_event_resolution_failure(result: Dictionary) -> void:
	var errors := JsonCoerceScript._copy_array(result.get("errors", []))
	var message := str(result.get("message", errors[0] if not errors.is_empty() else "The event could not be resolved safely."))
	if bool(result.get("crew_offer_requote", false)):
		crew_delivery_event_modules.erase("crew_favor_delivery")
		message += " Review the new route and confirm again."
	_show_environment_action_acknowledgement(message)


func resolve_event_choice(event_id: String, choice_id: String, lifecycle_rollback: Dictionary = {}) -> Dictionary:
	if not _event_response_transaction.is_empty():
		return {"ok": false, "errors": ["An event response is already completing."]}
	var prepared := _prepare_event_choice_resolution(event_id, choice_id, lifecycle_rollback)
	if prepared.has("terminal_result"):
		return prepared["terminal_result"]
	return _complete_event_choice_resolution(prepared, _resolve_prepared_event_choice(prepared))


func _crew_delivery_event_module(event_definition: Dictionary) -> EventModule:
	var event_id := str(event_definition.get("id", ""))
	var kind := str(JsonCoerceScript._copy_dict(event_definition.get("payload", {})).get("kind", ""))
	var quoted_offer := event_id == "crew_favor_delivery" or kind in ["crew_job_board", "crew_contact"]
	if quoted_offer and run_state != null:
		var context := "%s:%s:%d" % [str(run_state.current_environment.get("id", "")), str(run_state.current_environment.get("current_layer_id", "")), run_state.crew_job_sequence]
		if crew_delivery_event_run_ref == null or crew_delivery_event_run_ref.get_ref() != run_state or crew_delivery_event_context != context:
			crew_delivery_event_modules.clear()
			crew_delivery_event_run_ref = weakref(run_state)
			crew_delivery_event_context = context
		if crew_delivery_event_modules.has(event_id): return crew_delivery_event_modules[event_id]
	var event_module := EventModule.new()
	event_module.setup(event_definition, library)
	if quoted_offer: crew_delivery_event_modules[event_id] = event_module
	return event_module


func _prepare_event_choice_resolution(event_id: String, choice_id: String, lifecycle_rollback: Dictionary) -> Dictionary:
	if travel_transition_active or travel_presentation_active:
		_show_message("Travel is already in progress.")
		input_policy.refresh_modal_contract_owner()
		return {"terminal_result": {"ok": false, "errors": ["Travel is already in progress."]}}
	if _event_choice_popup_is_visible() and not input_policy.event_choice_popup_allows_event_resolution(event_id):
		_show_message("Finish the current prompt first.")
		input_policy.refresh_modal_contract_owner()
		return {"terminal_result": {"ok": false, "errors": ["Finish the current prompt first."]}}
	var talk_entry := _pending_talk_event_entry(event_id)
	if not _event_choice_popup_is_visible() and not talk_entry.is_empty() and not str(talk_entry.get("dialogue_id", "")).strip_edges().is_empty():
		_resolve_dialogue_choice(talk_entry, choice_id)
		return {"terminal_result": {"ok": true, "delegated": true, "errors": []}}
	var resolving_talk := not _event_choice_popup_is_visible() and not talk_entry.is_empty()
	if not _event_choice_popup_is_visible() and not resolving_talk and input_policy.guard_player_input_route():
		return {"terminal_result": {"ok": false, "errors": ["Player input is currently blocked."]}}
	var tutorial_forced_choice := _tutorial_forced_event_choice(event_id)
	if not tutorial_forced_choice.is_empty() and tutorial_forced_choice != choice_id:
		_show_message("Your pal points you back to the highlighted choice.")
		return {"terminal_result": {"ok": false, "errors": ["The tutorial requires a different event choice."]}}
	var event_definition := library.event(event_id)
	if event_definition.is_empty():
		_show_message("Event definition is missing.")
		return {"terminal_result": {"ok": false, "errors": ["Event definition is missing."]}}
	var event_module := _crew_delivery_event_module(event_definition)
	var event_context := _pending_event_trigger_context(event_id)
	if resolving_talk:
		event_context = JsonCoerceScript._copy_dict(talk_entry.get("context", {}))
	var event_environment := _event_environment_for_context(event_context)
	if not event_module.can_trigger(run_state, event_environment, event_context):
		_show_message("Event cannot trigger right now.")
		if resolving_talk and run_state != null and not _event_is_person_conversation(event_id):
			run_state.complete_talk_event_resolution(event_id)
			_refresh_talk_dock()
		return {"terminal_result": {"ok": false, "errors": ["Event cannot trigger right now."]}}
	var popup_rect := _talk_dock_panel_rect() if resolving_talk else event_choice_popup_panel.get_global_rect() if event_choice_popup_panel != null else Rect2()
	var had_event_popup := bool(pending_event_choice_popup_snapshot.get("visible", false))
	var popup_type := str(pending_event_choice_popup_snapshot.get("popup_type", ""))
	var was_triggered_popup := popup_type == "triggered_event"
	var return_to_game_after_event := current_game != null
	var inventory_before := _run_inventory_id_set()
	var caller_owns_event_rollback := not lifecycle_rollback.is_empty()
	var event_rollback := lifecycle_rollback if caller_owns_event_rollback else ui_recovery.capture()
	return {
		"event_id": event_id, "choice_id": choice_id, "module": event_module,
		"environment": event_environment, "context": event_context,
		"popup_rect": popup_rect, "had_event_popup": had_event_popup,
		"was_triggered_popup": was_triggered_popup, "return_to_game": return_to_game_after_event,
		"resolving_talk": resolving_talk, "inventory_before": inventory_before,
		"caller_owns_rollback": caller_owns_event_rollback, "rollback": event_rollback,
	}


func _resolve_prepared_event_choice(prepared: Dictionary) -> Dictionary:
	return prepared["module"].resolve(run_state, prepared["environment"], str(prepared["choice_id"]), true)


func _complete_event_choice_resolution(prepared: Dictionary, result: Dictionary) -> Dictionary:
	var event_id: String = prepared["event_id"]
	var popup_rect: Rect2 = prepared["popup_rect"]
	var had_event_popup: bool = prepared["had_event_popup"]
	var was_triggered_popup: bool = prepared["was_triggered_popup"]
	var return_to_game_after_event: bool = prepared["return_to_game"]
	var resolving_talk: bool = prepared["resolving_talk"]
	var inventory_before: Dictionary = prepared["inventory_before"]
	var caller_owns_event_rollback: bool = prepared["caller_owns_rollback"]
	var event_rollback: Dictionary = prepared["rollback"]
	if not bool(result.get("ok", false)):
		if not caller_owns_event_rollback:
			ui_recovery.restore(event_rollback)
			_present_event_resolution_failure(result)
			ui_recovery.refresh_after_rollback(event_rollback)
		return result
	var result_deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	var layer_discovery: Dictionary = result_deltas.get("environment_layer_discovery", {}) if typeof(result_deltas.get("environment_layer_discovery", {})) == TYPE_DICTIONARY else {}
	var discovered_layer_id := str(layer_discovery.get("layer_id", "")).strip_edges()
	var entered_layer := false
	var prepared_duel_surface: Dictionary = {}
	if bool(result.get("ok", false)) and bool(layer_discovery.get("enter", false)) and not discovered_layer_id.is_empty():
		var layer_entry := generator.enter_environment_layer(run_state, discovered_layer_id, false)
		if not bool(layer_entry.get("ok", false)):
			if not caller_owns_event_rollback:
				ui_recovery.restore(event_rollback)
				_show_message(str(layer_entry.get("message", "The event could not enter its destination room safely.")))
				_refresh()
			return {"ok": false, "errors": [str(layer_entry.get("message", "The event could not enter its destination room safely."))]}
		entered_layer = true
	var duel_ready := bool(result.get("duel_ready", false))
	var takes_chair := event_id == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID and str(result.get("choice_id", "")) == "face_rourke"
	var in_back_room := str(run_state.current_environment.get("archetype_id", "")) == RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID
	if (duel_ready or takes_chair) and not in_back_room:
		var room_result := generator.enter_grand_casino_room_result(run_state, RunState.GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID)
		if not bool(room_result.get("ok", false)):
			var room_errors := JsonCoerceScript._copy_array(room_result.get("errors", []))
			var room_error := str(room_errors[0]) if not room_errors.is_empty() else "The back room could not be entered safely."
			if not caller_owns_event_rollback:
				ui_recovery.restore(event_rollback)
				_show_message(room_error)
				_refresh()
			return {"ok": false, "errors": [room_error]}
	if duel_ready:
		prepared_duel_surface = _prepare_grand_casino_duel_surface()
		if prepared_duel_surface.is_empty():
			var surface_failure := {"ok": false, "errors": ["Rourke's Back Room table could not open."]}
			if not caller_owns_event_rollback:
				ui_recovery.restore(event_rollback)
				_present_event_resolution_failure(surface_failure)
				ui_recovery.refresh_after_rollback(event_rollback)
			return surface_failure
	if bool(result.get("ok", false)):
		if event_id != "eye_in_the_sky" or not return_to_game_after_event:
			last_game_result = {}
		last_item_result = {}
		last_hook_result = result.duplicate(true)
		immediate_environment_acknowledgement = ""
	var showdown_continues := (
		event_id == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
		and run_state != null
		and bool(run_state.narrative_flags.get("grand_casino_showdown_active", false))
		and not run_state.is_terminal()
	)
	if entered_layer and not bool(result.get("duel_ready", false)) \
			and not showdown_continues and not return_to_game_after_event:
		_queue_room_publication_check()
	_show_item_found_popups(result, inventory_before)
	_start_conclusion_animation(result, popup_rect)
	game_audio.play_result_environment_audio_cue(result)
	game_audio.play_result_drink_audio_cue(result)
	if was_triggered_popup and run_state != null:
		run_state.complete_triggered_event_resolution(event_id)
	if resolving_talk and run_state != null and bool(result.get("ok", false)):
		run_state.complete_talk_event_resolution(event_id)
	var resolved_event_deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	var resolved_event_flags: Dictionary = resolved_event_deltas.get("flags_set", {}) if typeof(resolved_event_deltas.get("flags_set", {})) == TYPE_DICTIONARY else {}
	if run_state != null and run_state.is_tutorial_run() and bool(result.get("ok", false)) and bool(resolved_event_flags.get("brother_in_law_loan_used", false)):
		run_state.narrative_flags["tutorial_family_loan_dialogue_resolved"] = true
	if had_event_popup and run_state != null:
		run_state.event_cadence_note_modal_closed()
	popup_choices.hide_event_choice_popup()
	_clear_selected_event_choice()
	_show_message(_result_presentation_message(result))
	_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	_refresh_talk_dock()
	if bool(result.get("duel_ready", false)):
		_enter_prepared_grand_casino_duel_surface(prepared_duel_surface)
		return result
	if showdown_continues:
		_set_current_screen(SCREEN_EVENT)
		_refresh()
		if not _show_interactable_event_popup(event_id):
			_show_message("Rourke's next showdown beat could not open.")
		return result
	if return_to_game_after_event and current_game != null and not run_state.is_terminal() and not entered_layer:
		_set_current_screen(SCREEN_GAME)
	if bool(result.get("delivery_started", false)):
		_hide_run_inventory_popup()
		_hide_run_journal_popup()
		_set_current_screen(SCREEN_GAME if current_game != null and not run_state.is_terminal() and not entered_layer else SCREEN_ENVIRONMENT)
		_refresh()
		return result
	var forced_travel_just_armed := int(resolved_event_flags.get("health_inspector_closing_actions", 0)) > 0
	if bool(result.get("ok", false)) and _apply_post_action_environment_interrupt("event", forced_travel_just_armed):
		_refresh()
		return result
	if resolving_talk:
		_refresh()
		return result
	_hide_run_inventory_popup()
	_hide_run_journal_popup()
	if return_to_game_after_event and current_game != null and run_state != null and not run_state.is_terminal() and not entered_layer:
		_set_current_screen(SCREEN_GAME)
	else:
		_set_current_screen(SCREEN_RESULT)
	_refresh()
	return result


func _on_talk_dock_choice_requested(event_id: String, choice_id: String) -> void:
	if run_state == null or talk_dock == null or str(talk_dock.entry.get("event_id", "")) != event_id:
		return
	if event_id == PAR_READING_EVENT_ID:
		_par_reading.clear()
		_refresh_talk_dock()
		return
	if choice_id == TalkDock.NEUTRAL_CLOSE_CHOICE_ID \
			or event_id == "chain06_cass_first_contact" and choice_id == "keep_counting":
		_close_talk_without_effect(event_id)
		return
	if event_id == CLOSING_TIME_TALK_EVENT_ID:
		_acknowledge_closing_time_talk(choice_id)
		return
	var lender_entry := _pending_talk_event_entry(event_id)
	if lender_entry.get("context",{}).get("type") == "ticket_haggle":
		ticket_desk.resolve_haggle(lender_entry,choice_id)
		return
	if _is_lender_conversation_entry(lender_entry):
		_resolve_lender_conversation_choice(lender_entry, choice_id)
		return
	var authored_choice := _event_choice(_eligible_event_option(event_id), choice_id)
	if not authored_choice.is_empty() and bool(authored_choice.get("enabled", true)) and bool(authored_choice.get("dismissal", false)):
		_close_talk_without_effect(event_id)
		return
	if _talk_choice_is_ignore(choice_id) and not _is_authored_talk_choice(event_id, choice_id) and _ignore_talk_event(event_id, "choice"):
		_refresh()
		return
	resolve_event_choice(event_id, choice_id)


func _is_authored_talk_choice(event_id: String, choice_id: String) -> bool:
	if library == null:
		return false
	var entry := run_state.pending_talk_event(event_id) if run_state != null else {}
	if str(entry.get("type", "")) == "dialogue":
		var dialogue := library.dialogue(str(entry.get("dialogue_id", "")))
		var node := _dialogue_node(dialogue, str(entry.get("current_node", dialogue.get("start", ""))))
		return not _dialogue_choice_definition(node, choice_id).is_empty()
	for row in JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(library.event(event_id).get("payload", {})).get("choices", [])):
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) == choice_id:
			return true
	return false


func _close_talk_without_effect(event_id: String) -> bool:
	if run_state == null or not _event_response_transaction.is_empty() or talk_dock == null \
			or str(talk_dock.entry.get("event_id", "")) != event_id:
		return false
	if not run_state.dismiss_talk_event_without_effect(event_id):
		return false
	_clear_selected_event_choice()
	_show_environment_action_acknowledgement("Conversation closed. No effect.")
	_queue_pending_autosave("Conversation closed.", 1)
	_refresh_talk_dock()
	_refresh()
	return true


func _apply_post_action_environment_interrupt(source: String, forced_travel_just_armed: bool = false) -> bool:
	if run_state == null or library == null or run_state.is_terminal():
		return false
	var practice_flags_value: Variant = run_state.current_environment.get("local_narrative_flags", {})
	var practice_flags: Dictionary = practice_flags_value if typeof(practice_flags_value) == TYPE_DICTIONARY else {}
	if OS.has_feature("web") and dev_game_test_mode \
			and str(run_state.current_environment.get("id", "")).begins_with("practice_") \
			and bool(practice_flags.get("practice_session", false)):
		return false
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	var debug_enabled := not debug_timing.is_empty() and current_game != null
	var debug_stage_started_usec := 0
	debug_stage_started_usec = Time.get_ticks_usec() if debug_enabled else 0
	var talk_advanced := _advance_talk_event_action_boundary(source)
	if debug_enabled:
		debug_timing["interrupt_advance_talk"] = Time.get_ticks_usec() - debug_stage_started_usec
	if talk_advanced:
		return true
	debug_stage_started_usec = Time.get_ticks_usec() if debug_enabled else 0
	var closing_applied := _apply_closing_time_action_boundary(source)
	if debug_enabled:
		debug_timing["interrupt_closing_time"] = Time.get_ticks_usec() - debug_stage_started_usec
	if closing_applied:
		return true
	debug_stage_started_usec = Time.get_ticks_usec() if debug_enabled else 0
	var forced_travel := {"ok": true, "applied": false}
	if not forced_travel_just_armed:
		forced_travel = _apply_forced_environment_travel(source)
	var travel_applied := bool(forced_travel.get("ok", false)) and bool(forced_travel.get("applied", false))
	if debug_enabled:
		debug_timing["interrupt_forced_travel"] = Time.get_ticks_usec() - debug_stage_started_usec
	if not bool(forced_travel.get("ok", false)) or travel_applied:
		return true
	debug_stage_started_usec = Time.get_ticks_usec() if debug_enabled else 0
	var talk_enqueued := _enqueue_talk_events_for_action_boundary(source)
	if debug_enabled:
		debug_timing["interrupt_enqueue_talk"] = Time.get_ticks_usec() - debug_stage_started_usec
	if talk_enqueued:
		_autosave_foundation_run("Autosaved.")
		_refresh_talk_dock()
		return true
	debug_stage_started_usec = Time.get_ticks_usec() if debug_enabled else 0
	var unavoidable_triggered := _maybe_trigger_unavoidable_event(source)
	if debug_enabled:
		debug_timing["interrupt_unavoidable_event"] = Time.get_ticks_usec() - debug_stage_started_usec
	return unavoidable_triggered


func _apply_closing_time_action_boundary(_source: String) -> bool:
	if run_state == null or library == null or run_state.current_environment.is_empty():
		return false
	if dev_game_test_mode and CrapsGame.is_table_practice(run_state.current_environment):
		return false
	var current_archetype := _current_environment_archetype()
	var open_status := _environment_open_status(current_archetype)
	var closing_matches_current := input_policy.closing_time_state_matches_current_environment()
	if bool(open_status.get("open", true)):
		if closing_matches_current:
			run_state.clear_closing_time_state()
		return false
	if _current_wager_activity_incomplete():
		if not run_state.closing_time_active() or not closing_matches_current:
			var deferred := run_state.begin_closing_time(run_state.current_environment, run_state.game_minute_of_day())
			run_state.log_story({
				"type": "closing_time",
				"environment_id": str(run_state.current_environment.get("id", "")),
				"environment_archetype_id": str(run_state.current_environment.get("archetype_id", "")),
				"game_clock_minutes": run_state.game_clock_minutes,
				"message": str(deferred.get("message", "The venue is closing.")),
			})
			_show_message("Closing time. Finish the wager already in progress.")
		_invalidate_travel_view_cache()
		return false
	if run_state.closing_time_forced_travel_required() and closing_matches_current:
		_ensure_closing_time_departure_talk()
		return true
	if run_state.closing_time_active() and closing_matches_current:
		var spent := run_state.spend_closing_time_grace_action()
		_show_message(str(spent.get("message", input_policy.closing_time_disabled_reason())))
		if run_state.closing_time_forced_travel_required():
			_ensure_closing_time_departure_talk()
			return true
		_invalidate_travel_view_cache()
		return false
	var started := run_state.begin_closing_time(run_state.current_environment, run_state.game_minute_of_day())
	run_state.log_story({
		"type": "closing_time",
		"environment_id": str(run_state.current_environment.get("id", "")),
		"environment_archetype_id": str(run_state.current_environment.get("archetype_id", "")),
		"game_clock_minutes": run_state.game_clock_minutes,
		"message": str(started.get("message", "The venue is closing.")),
	})
	_show_message(str(started.get("message", "The venue is closing.")))
	_invalidate_travel_view_cache()
	return false


func _apply_closing_time_clock_boundary() -> bool:
	if run_state == null or library == null or run_state.current_environment.is_empty():
		return false
	if dev_game_test_mode and CrapsGame.is_table_practice(run_state.current_environment):
		return false
	var open_status := _environment_open_status(_current_environment_archetype())
	var closing_matches_current := input_policy.closing_time_state_matches_current_environment()
	if bool(open_status.get("open", true)):
		if closing_matches_current:
			run_state.clear_closing_time_state()
			_invalidate_travel_view_cache()
			_autosave_foundation_run("Reopening time autosaved.")
			return true
		return false
	if run_state.closing_time_active() and closing_matches_current:
		return false
	var started := run_state.begin_closing_time(run_state.current_environment, run_state.game_minute_of_day())
	run_state.log_story({
		"type": "closing_time",
		"environment_id": str(run_state.current_environment.get("id", "")),
		"environment_archetype_id": str(run_state.current_environment.get("archetype_id", "")),
		"game_clock_minutes": run_state.game_clock_minutes,
		"message": str(started.get("message", "The venue is closing.")),
	})
	if _current_wager_activity_incomplete():
		_show_message("Closing time. Finish the wager already in progress.")
	else:
		_show_message(str(started.get("message", "The venue is closing.")))
	_invalidate_travel_view_cache()
	_autosave_foundation_run("Closing time autosaved.")
	return true


func _current_wager_activity_incomplete() -> bool:
	if current_game == null or run_state == null or run_state.current_environment.is_empty():
		return false
	return current_game.wager_activity_incomplete(run_state, run_state.current_environment, _current_game_surface_ui_state())


func _ensure_closing_time_departure_talk(manual_reopen: bool = false) -> bool:
	if run_state == null or library == null:
		return false
	if not run_state.pending_talk_event(CLOSING_TIME_TALK_EVENT_ID).is_empty():
		_refresh_talk_dock()
		return true
	var dialogue := library.dialogue(CLOSING_TIME_DIALOGUE_ID)
	if dialogue.is_empty():
		return false
	var context := {
		"trigger": "closing_time",
		"type": "dialogue",
		"dialogue_id": CLOSING_TIME_DIALOGUE_ID,
		"source": "event_object" if manual_reopen else "closing_time",
		"environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment),
	}
	var start_node := str(dialogue.get("start", "notice")).strip_edges()
	var speaker := _closing_time_talk_speaker(dialogue)
	if not run_state.enqueue_dialogue(CLOSING_TIME_DIALOGUE_ID, CLOSING_TIME_TALK_EVENT_ID, speaker, start_node, "closing_time", context):
		return false
	_refresh_talk_dock()
	_show_message("Someone from the room lets you know it is time to leave.")
	_autosave_foundation_run("Autosaved.")
	return true


func _closing_time_talk_speaker(dialogue: Dictionary) -> Dictionary:
	var fallback: Dictionary = dialogue.get("speaker", {}).duplicate(true) if typeof(dialogue.get("speaker", {})) == TYPE_DICTIONARY else {}
	if run_state != null:
		var room_name := str(run_state.current_environment.get("display_name", "Room")).strip_edges()
		fallback["name"] = "%s Host" % room_name
		fallback["behavior"] = "closing the room"
	return _resolve_character_speaker(
		_normalized_talk_speaker(fallback),
		str(dialogue.get("id", CLOSING_TIME_DIALOGUE_ID)),
		str(fallback.get("voice_line_key", "closing_notice"))
	)


func _acknowledge_closing_time_talk(choice_id: String) -> void:
	if choice_id != CLOSING_TIME_TALK_CHOICE_ID or run_state == null:
		_show_message("Choose how to respond.")
		return
	if run_state.pending_talk_event(CLOSING_TIME_TALK_EVENT_ID).is_empty():
		return
	if _closing_time_blocks_environment_actions() \
			and str(run_state.current_environment.get("archetype_id", "")) == "delta_queen" \
			and str(run_state.current_environment.get("travel_lock_source", "")).is_empty():
		var docking_actions := run_state.current_travel_lock_remaining()
		if docking_actions > 0 and not _advance_environment_turns_checked(docking_actions):
			return
	run_state.complete_talk_event_resolution(CLOSING_TIME_TALK_EVENT_ID)
	_refresh_talk_dock()
	_show_message(input_policy.closing_time_disabled_reason())
	_autosave_foundation_run("Autosaved.")
	call_deferred("open_world_map", true)


func _advance_talk_event_action_boundary(_source: String) -> bool:
	if run_state == null:
		return false
	var focused_event_expires := run_state.focused_talk_event_expires()
	var expired := run_state.advance_focused_talk_event_actions(1)
	if expired.is_empty():
		if not focused_event_expires:
			return false
		_refresh_talk_dock()
		return false
	var timing: Dictionary = expired.get("timing", {}) if typeof(expired.get("timing", {})) == TYPE_DICTIONARY else {}
	var timeout_choice_id := str(timing.get("timeout_choice_id", "")).strip_edges()
	var event_id := str(expired.get("event_id", "")).strip_edges()
	if timeout_choice_id.is_empty() or event_id.is_empty():
		_refresh_talk_dock()
		return false
	_ignore_talk_event(event_id, "timeout")
	return true


func _enqueue_talk_events_for_action_boundary(source: String) -> bool:
	if run_state == null or library == null:
		return false
	if run_state.is_tutorial_run():
		return false
	var enqueued := false
	if _enqueue_heat_threshold_talk_events(source):
		enqueued = true
	if _enqueue_table_approach_talk_events(source):
		enqueued = true
	return enqueued


func _apply_forced_environment_travel(_source: String) -> Dictionary:
	if run_state == null:
		return {"ok": false, "applied": false, "errors": ["Forced travel requires an active run."]}
	if not run_state.reconcile_health_inspector_venue_scope():
		return {"ok": true, "applied": false, "errors": []}
	var closing_actions := int(run_state.narrative_flags.get("health_inspector_closing_actions", 0))
	if closing_actions <= 0:
		return {"ok": true, "applied": false, "errors": []}
	var rollback := ui_recovery.capture()
	closing_actions -= 1
	run_state.narrative_flags["health_inspector_closing_actions"] = closing_actions
	if closing_actions > 0:
		return {"ok": true, "applied": false, "errors": []}
	var choices := _travel_choice_view_list()
	for choice_value in choices:
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choice_value
		if bool(choice.get("enabled", false)):
			run_state.narrative_flags["health_inspector_forced_travel"] = true
			_show_message("The Health Inspector shuts the room down. You have to move.")
			var travel_result := _travel_to_with_lifecycle_snapshot(str(choice.get("id", "")), str(choice.get("label", choice.get("id", ""))), choice, true, rollback)
			if not bool(travel_result.get("ok", false)):
				var travel_errors := JsonCoerceScript._copy_array(travel_result.get("errors", []))
				var travel_error := str(travel_errors[0]) if not travel_errors.is_empty() else "Forced travel could not be completed safely."
				_show_message(travel_error)
				return {"ok": false, "applied": false, "errors": [travel_error]}
			return {"ok": true, "applied": true, "errors": []}
	run_state.narrative_flags["health_inspector_closing_actions"] = 1
	return {"ok": true, "applied": false, "errors": []}


func _maybe_trigger_unavoidable_event(source: String) -> bool:
	if travel_presentation_active or _event_choice_popup_is_visible() or run_state == null or library == null:
		return false
	if _show_next_pending_triggered_event():
		return true
	if not _source_allows_action_triggered_events(source):
		return false
	var context := _event_action_trigger_context(source)
	var before_attempt := int(run_state.narrative_flags.get("crew_package_last_attempt_hour", -1))
	var queued := _enqueue_triggered_events_for_context(source, context, run_state.current_environment)
	if queued or before_attempt != int(run_state.narrative_flags.get("crew_package_last_attempt_hour", -1)):
		_autosave_foundation_run("Autosaved.")
	if queued: return _show_next_pending_triggered_event()
	return false


func _source_allows_action_triggered_events(source: String) -> bool:
	var normalized := source.strip_edges().to_lower()
	return normalized != "lender"


func _enqueue_triggered_events_for_context(source: String, context: Dictionary, environment: Dictionary) -> bool:
	if run_state == null or library == null:
		return false
	var local_flags_value: Variant = environment.get("local_narrative_flags", {})
	var local_flags: Dictionary = local_flags_value if typeof(local_flags_value) == TYPE_DICTIONARY else {}
	if dev_game_test_mode and str(environment.get("id", "")).begins_with("practice_") and bool(local_flags.get("practice_session", false)):
		return false
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	var debug_enabled := not debug_timing.is_empty()
	var debug_stage_started_usec := Time.get_ticks_usec() if debug_enabled else 0
	if run_state.is_tutorial_run():
		return false
	var ordered_candidates := library.action_trigger_event_candidates_for_context_readonly(source, context, environment)
	if debug_enabled:
		debug_timing["interrupt_event_shortlist"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	if ordered_candidates.is_empty():
		return false
	var candidates: Array = []
	var enqueued := false
	var cadence_rng := run_state.create_event_cadence_rng()
	if debug_enabled:
		debug_timing["interrupt_event_rng_create"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	for event_definition_value in ordered_candidates:
		if typeof(event_definition_value) != TYPE_DICTIONARY:
			continue
		var event_definition: Dictionary = event_definition_value
		var event_id := str(event_definition.get("id", ""))
		var trigger: Dictionary = event_definition.get("trigger", {}) if typeof(event_definition.get("trigger", {})) == TYPE_DICTIONARY else {}
		var trigger_type := str(trigger.get("type", "manual"))
		if not run_state.event_cadence_allows_world_event(event_id, trigger_type, source, event_definition):
			continue
		var event_module := _cached_triggered_event_module(event_definition)
		if event_module == null:
			continue
		if not event_module.can_trigger(run_state, environment, context):
			continue
		if event_id == "crew_favor_delivery":
			if run_state.enqueue_triggered_event(event_id, source, context, _triggered_entry_overrides(event_definition), environment):
				enqueued = true
				break
			continue
		if trigger_type == "random":
			candidates.append({"id": event_id, "trigger": trigger, "event": event_definition})
		elif ["timed", "travel"].has(trigger_type):
			if trigger_type == "travel":
				var travel_chance := clampi(int(trigger.get("chance_percent", 100)), 0, 100)
				if travel_chance <= 0:
					continue
				if travel_chance < 100 and cadence_rng.randi_range(1, 100) > travel_chance:
					continue
			if run_state.enqueue_triggered_event(event_id, source, context, _triggered_entry_overrides(event_definition), environment):
				run_state.event_cadence_note_event_enqueued(event_id, not run_state.event_cadence_event_bypasses_budget(event_id, trigger_type, source, event_definition))
				enqueued = true
				break
	if enqueued:
		candidates.clear()
	if not candidates.is_empty():
		var rolled: Array = []
		for candidate_value in candidates:
			var candidate: Dictionary = candidate_value
			var trigger: Dictionary = candidate.get("trigger", {})
			var chance := clampi(int(trigger.get("chance_percent", 100)), 0, 100)
			var roll := cadence_rng.randi_range(1, 100)
			if roll <= chance:
				rolled.append(candidate)
		if not rolled.is_empty():
			var picked := _weighted_triggered_event_pick(rolled, cadence_rng)
			var picked_id := str(picked.get("id", ""))
			var picked_event: Dictionary = picked.get("event", {}) if typeof(picked.get("event", {})) == TYPE_DICTIONARY else {}
			if run_state.enqueue_triggered_event(picked_id, source, context, _triggered_entry_overrides(picked_event), environment):
				run_state.event_cadence_note_event_enqueued(picked_id, not run_state.event_cadence_event_bypasses_budget(picked_id, "random", source, picked_event))
				enqueued = true
	if debug_enabled:
		debug_timing["interrupt_event_candidates"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	run_state.save_event_cadence_rng(cadence_rng)
	if debug_enabled:
		debug_timing["interrupt_event_rng_save"] = Time.get_ticks_usec() - debug_stage_started_usec
	return enqueued


func _rebuild_triggered_event_module_cache() -> void:
	triggered_event_module_cache = {}
	if library == null:
		triggered_event_module_cache_library = null
		triggered_event_module_cache_generation = -1
		return
	var candidate_views := [
		library.action_trigger_event_candidates_readonly(),
		library.heat_threshold_talk_event_candidates_readonly(),
		library.table_approach_talk_event_candidates_readonly(),
	]
	for candidates_value in candidate_views:
		if typeof(candidates_value) != TYPE_ARRAY:
			continue
		for event_definition_value in candidates_value:
			if typeof(event_definition_value) != TYPE_DICTIONARY:
				continue
			var event_definition: Dictionary = event_definition_value
			var event_id := str(event_definition.get("id", "")).strip_edges()
			if event_id.is_empty() or triggered_event_module_cache.has(event_id):
				continue
			var event_module := EventModule.new()
			event_module.setup(event_definition, library)
			triggered_event_module_cache[event_id] = event_module
	triggered_event_module_cache_library = library
	triggered_event_module_cache_generation = library.trigger_event_index_full_pack_scan_count()


func _cached_triggered_event_module(event_definition: Dictionary) -> EventModule:
	if library == null or event_definition.is_empty():
		return null
	var current_generation := library.trigger_event_index_full_pack_scan_count()
	if not is_same(triggered_event_module_cache_library, library) \
			or current_generation != triggered_event_module_cache_generation:
		_rebuild_triggered_event_module_cache()
	var event_id := str(event_definition.get("id", "")).strip_edges()
	var cached_value: Variant = triggered_event_module_cache.get(event_id)
	if cached_value is EventModule:
		return cached_value as EventModule
	var event_module := EventModule.new()
	event_module.setup(event_definition, library)
	if not event_id.is_empty():
		triggered_event_module_cache[event_id] = event_module
	return event_module


func _enqueue_heat_threshold_talk_events(source: String) -> bool:
	var result := _recent_result_readonly()
	var deltas_value: Variant = result.get("deltas", {})
	var deltas: Dictionary = deltas_value if typeof(deltas_value) == TYPE_DICTIONARY else {}
	var applied_delta := int(result.get("suspicion_delta", deltas.get("suspicion_delta", 0)))
	if applied_delta <= 0:
		return false
	var current_level := run_state.suspicion_level()
	var previous_level := clampi(current_level - applied_delta, 0, 100)
	var enqueued := false
	for event_definition_value in library.heat_threshold_talk_event_candidates_readonly():
		if typeof(event_definition_value) != TYPE_DICTIONARY:
			continue
		var event_definition: Dictionary = event_definition_value
		var trigger: Dictionary = event_definition.get("trigger", {}) if typeof(event_definition.get("trigger", {})) == TYPE_DICTIONARY else {}
		var threshold := int(trigger.get("level", 0))
		if threshold <= 0 or previous_level >= threshold or current_level < threshold:
			continue
		var seen_flag := "talk_heat_threshold_%d_seen" % threshold
		if bool(run_state.narrative_flags.get(seen_flag, false)):
			continue
		var event_id := str(event_definition.get("id", ""))
		var context := {
			"trigger": "heat_threshold",
			"type": "heat_threshold",
			"source": source,
			"threshold": threshold,
			"previous_suspicion": previous_level,
			"current_suspicion": current_level,
			"environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment),
		}
		var event_module := _cached_triggered_event_module(event_definition)
		if event_module == null:
			continue
		if not event_module.can_trigger(run_state, run_state.current_environment, context):
			continue
		if run_state.enqueue_triggered_event(event_id, "heat_threshold", context, _triggered_entry_overrides(event_definition)):
			run_state.narrative_flags[seen_flag] = true
			enqueued = true
	return enqueued


func _enqueue_table_approach_talk_events(source: String) -> bool:
	if current_game == null or not ["game_action", "game_hook", "environment_game"].has(source):
		return false
	var game_id := current_game.get_id()
	if game_id.is_empty():
		return false
	if not library.has_table_approach_talk_event_for_game(game_id):
		return false
	var surface_state: Variant
	if current_game.has_method("table_approach_talk_snapshot"):
		surface_state = current_game.call("table_approach_talk_snapshot", run_state, run_state.current_environment, _current_game_surface_ui_state())
	else:
		surface_state = current_game.surface_state(run_state, run_state.current_environment, _current_game_surface_ui_state())
	if typeof(surface_state) != TYPE_DICTIONARY:
		return false
	var state: Dictionary = surface_state
	var patrons := JsonCoerceScript._copy_array(state.get("patrons", []))
	if patrons.is_empty():
		return false
	var hands_played := int(state.get("hands_played", state.get("rounds_played", 0)))
	var cadence_rng := run_state.create_event_cadence_rng()
	var enqueued := false
	for event_definition_value in library.table_approach_talk_event_candidates_readonly():
		if typeof(event_definition_value) != TYPE_DICTIONARY:
			continue
		var event_definition: Dictionary = event_definition_value
		var trigger: Dictionary = event_definition.get("trigger", {}) if typeof(event_definition.get("trigger", {})) == TYPE_DICTIONARY else {}
		var chance := clampf(float(trigger.get("chance", 1.0)), 0.0, 1.0)
		var roll := cadence_rng.randi_range(0, 9999)
		var context := {
			"trigger": "table_approach",
			"type": "table_approach",
			"source": source,
			"game_id": game_id,
			"hands_played": hands_played,
			"roll": roll,
			"chance": chance,
		}
		var event_module := _cached_triggered_event_module(event_definition)
		if event_module == null:
			continue
		if not event_module.can_trigger(run_state, run_state.current_environment, context):
			continue
		if roll >= int(round(chance * 10000.0)):
			continue
		var patron_index := cadence_rng.randi_range(0, patrons.size() - 1)
		var patron: Dictionary = patrons[patron_index] if typeof(patrons[patron_index]) == TYPE_DICTIONARY else {}
		if patron.is_empty():
			continue
		var overrides := _triggered_entry_overrides(event_definition, _talk_speaker_from_patron(patron, patron_index, event_definition))
		if run_state.enqueue_triggered_event(str(event_definition.get("id", "")), "table_approach", context, overrides, run_state.current_environment):
			enqueued = true
			break
	run_state.save_event_cadence_rng(cadence_rng)
	return enqueued


func _triggered_entry_overrides(event_definition: Dictionary, speaker_override: Dictionary = {}) -> Dictionary:
	var payload: Dictionary = event_definition.get("payload", {}) if typeof(event_definition.get("payload", {})) == TYPE_DICTIONARY else {}
	var speaker := speaker_override.duplicate(true) if not speaker_override.is_empty() else JsonCoerceScript._copy_dict(event_definition.get("speaker", {}))
	speaker = _resolve_character_speaker(
		_normalized_talk_speaker(speaker),
		str(event_definition.get("id", "")),
		str(speaker.get("voice_line_key", ""))
	)
	return {
		"presentation": str(event_definition.get("presentation", "modal")),
		"speaker": speaker,
		"timing": _triggered_entry_timing(payload),
	}


func _triggered_entry_timing(payload: Dictionary) -> Dictionary:
	var timing: Dictionary = payload.get("timing", {}) if typeof(payload.get("timing", {})) == TYPE_DICTIONARY else {}
	var expires := bool(timing.get("expires", false))
	var duration_actions := maxi(0, int(timing.get("duration_actions", 0)))
	var timeout_choice_id := str(timing.get("timeout_choice_id", "")).strip_edges()
	if not expires or duration_actions <= 0 or timeout_choice_id.is_empty():
		return {
			"expires": false,
			"duration_actions": 0,
			"remaining_actions": 0,
			"timeout_choice_id": "",
		}
	return {
		"expires": true,
		"duration_actions": duration_actions,
		"remaining_actions": duration_actions,
		"timeout_choice_id": timeout_choice_id,
	}


func _talk_speaker_from_patron(patron: Dictionary, patron_index: int, event_definition: Dictionary) -> Dictionary:
	var definition_speaker: Dictionary = event_definition.get("speaker", {}) if typeof(event_definition.get("speaker", {})) == TYPE_DICTIONARY else {}
	return {
		"role": "patron",
		"name": str(patron.get("name", definition_speaker.get("name", "Patron"))),
		"mood": str(patron.get("mood", "")),
		"behavior": str(patron.get("behavior", "")),
		"silhouette": str(patron.get("silhouette", definition_speaker.get("silhouette", "coat"))),
		"bind": "table_patron",
		"patron_index": patron_index,
		"hair_color": str(patron.get("hair_color", patron.get("hair", ""))),
		"jacket_color": str(patron.get("jacket_color", patron.get("jacket", ""))),
		"tell": str(patron.get("tell", "")),
		"character_id": str(definition_speaker.get("character_id", "")).strip_edges(),
		"character_pool_id": str(definition_speaker.get("character_pool_id", "")).strip_edges(),
		"character_identity_key": str(definition_speaker.get("character_identity_key", "")).strip_edges(),
		"voice_line_key": str(definition_speaker.get("voice_line_key", "")).strip_edges(),
	}


func _normalized_talk_speaker(speaker: Dictionary) -> Dictionary:
	var role := str(speaker.get("role", "stranger")).strip_edges().to_lower()
	if not ["patron", "staff", "stranger", "lender"].has(role):
		role = "stranger"
	var bind := str(speaker.get("bind", "none")).strip_edges().to_lower()
	if not ["table_patron", "none"].has(bind):
		bind = "none"
	var presentation := str(speaker.get("presentation", "")).strip_edges().to_lower()
	if presentation != "faceless_silhouette":
		presentation = ""
	return {
		"role": role,
		"name": str(speaker.get("name", "")).strip_edges(),
		"mood": str(speaker.get("mood", "")).strip_edges(),
		"behavior": str(speaker.get("behavior", "")).strip_edges(),
		"silhouette": str(speaker.get("silhouette", "")).strip_edges(),
		"bind": bind,
		"patron_index": maxi(-1, int(speaker.get("patron_index", -1))),
		"hair_color": str(speaker.get("hair_color", "")).strip_edges(),
		"jacket_color": str(speaker.get("jacket_color", "")).strip_edges(),
		"tell": str(speaker.get("tell", "")).strip_edges(),
		"presentation": presentation,
		"environment_actor": bool(speaker.get("environment_actor", true)),
		"face_layers": JsonCoerceScript._copy_array(speaker.get("face_layers", [])),
		"portrait_count": clampi(int(speaker.get("portrait_count", 1)), 1, 3),
		"character_id": str(speaker.get("character_id", "")).strip_edges(),
		"character_pool_id": str(speaker.get("character_pool_id", "")).strip_edges(),
		"character_identity_key": str(speaker.get("character_identity_key", "")).strip_edges(),
		"voice_line_key": str(speaker.get("voice_line_key", "")).strip_edges(),
		"voice_line": str(speaker.get("voice_line", "")).strip_edges(),
		"speaking_character_id": str(speaker.get("speaking_character_id", "")).strip_edges(),
		"speaking_character_name": str(speaker.get("speaking_character_name", "")).strip_edges(),
		"speaking_character_title": str(speaker.get("speaking_character_title", "")).strip_edges(),
		"members": JsonCoerceScript._copy_array(speaker.get("members", [])),
		"encounter": JsonCoerceScript._copy_dict(speaker.get("encounter", {})),
		"lender_terms": JsonCoerceScript._copy_dict(speaker.get("lender_terms", {})),
	}


func _resolve_character_speaker(speaker: Dictionary, encounter_id: String, fallback_line_key: String = "") -> Dictionary:
	return CharacterRosterScript.resolve_speaker(speaker, library, run_state, encounter_id, fallback_line_key)


func _weighted_triggered_event_pick(candidates: Array, rng: RngStream) -> Dictionary:
	if candidates.is_empty():
		return {}
	var total_weight := 0
	for candidate_value in candidates:
		if typeof(candidate_value) != TYPE_DICTIONARY:
			continue
		var candidate: Dictionary = candidate_value
		total_weight += maxi(1, run_state.event_cadence_weight_for_event(str(candidate.get("id", ""))))
	if total_weight <= 0:
		return (candidates[0] as Dictionary).duplicate(true)
	var roll := rng.randi_range(1, total_weight)
	var cursor := 0
	for candidate_value in candidates:
		if typeof(candidate_value) != TYPE_DICTIONARY:
			continue
		var candidate: Dictionary = candidate_value
		cursor += maxi(1, run_state.event_cadence_weight_for_event(str(candidate.get("id", ""))))
		if roll <= cursor:
			return candidate
	return (candidates[candidates.size() - 1] as Dictionary).duplicate(true)


func _event_environment_for_context(context: Dictionary, copy_snapshot: bool = true) -> Dictionary:
	if typeof(context.get("environment_snapshot", {})) == TYPE_DICTIONARY:
		var environment: Dictionary = context.get("environment_snapshot", {}) as Dictionary
		if not environment.is_empty():
			return environment.duplicate(true) if copy_snapshot else environment
	return run_state.current_environment if run_state != null else {}


func _show_next_pending_triggered_event() -> bool:
	if travel_presentation_active or _event_choice_popup_is_visible() or run_state == null or library == null:
		return false
	if not run_state.event_cadence_can_open_modal():
		return false
	var entry := run_state.active_triggered_event.duplicate(true)
	if entry.is_empty():
		entry = run_state.next_pending_triggered_event()
		if entry.is_empty():
			return false
		entry = run_state.begin_triggered_event_resolution(entry)
	if entry.is_empty():
		return false
	return _show_triggered_event_popup(entry)


func _show_triggered_event_popup(entry: Dictionary) -> bool:
	var event_id := str(entry.get("event_id", ""))
	var event_definition := library.event(event_id)
	if event_definition.is_empty() or event_choice_popup_overlay == null or event_choice_popup_choices_list == null:
		return false
	var event_module := _crew_delivery_event_module(event_definition)
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var event_environment := _event_environment_for_context(context)
	if not event_module.can_trigger(run_state, event_environment, context):
		run_state.complete_triggered_event_resolution(event_id)
		return false
	var event_option := _eligible_event_option_with_context(event_id, context, event_environment)
	if event_option.is_empty():
		run_state.complete_triggered_event_resolution(event_id)
		return false
	pending_event_choice_popup_event_id = event_id
	pending_event_choice_popup_focus_choice_id = ""
	pending_event_choice_popup_snapshot = {
		"visible": true,
		"blocking": true,
		"popup_type": "triggered_event",
		"interaction_kind": "event",
		"dismissible": false,
		"event_id": event_id,
		"trigger_context": context,
		"summary": str(event_option.get("summary", "")),
		"choices": JsonCoerceScript._copy_array(event_option.get("choices", [])),
	}
	if event_choice_popup_title_label != null:
		event_choice_popup_title_label.text = str(event_option.get("display_name", event_id))
	if event_choice_popup_summary_label != null:
		event_choice_popup_summary_label.text = str(event_option.get("summary", "Something interrupts the room."))
	popup_choices.clear_event_choice_popup_choices()
	for choice_value in JsonCoerceScript._copy_array(event_option.get("choices", [])):
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choice_value
		_add_wager_confirmation_card(
			str(choice.get("label", choice.get("id", ""))),
			str(choice.get("text", "")),
			str(choice.get("consequence_summary", "")),
			Callable(self, "resolve_event_choice").bind(event_id, str(choice.get("id", ""))),
			false,
			choice.get("attribute_badges", []),
			event_id,
			str(choice.get("id", ""))
		)
	popup_choices.present_event_choice_popup()
	return true


func _refresh_talk_dock() -> void:
	if talk_dock == null:
		return
	if run_state == null or library == null:
		talk_dock.clear_entry()
		return
	if run_state.is_terminal():
		talk_dock.clear_entry()
		item_found_talk_dock_suspended = false
		return
	if travel_presentation_active or input_policy.blocking_decision_popup_is_visible() or _tutorial_talk_suspended_by_modal():
		talk_dock.visible = false
		return
	if not suppress_completed_tutorial_acknowledgement_clear:
		_clear_completed_tutorial_action_acknowledgements()
	if not _par_reading.is_empty():
		if _par_reading.get("run") == run_state and _par_reading.get("room") == run_state.current_world_node_id():
			talk_dock.set_entry(
				{"event_id": PAR_READING_EVENT_ID, "speaker": _par_reading.speaker},
				{"summary": _par_reading.text, "choices": [{"id": "continue", "label": "Continue", "enabled": true}]},
				1
			)
			return
		_par_reading.clear()
	var entry := run_state.next_pending_talk_event()
	if entry.get("event_id", "") == "vince_swap_offer" and entry.context.get("page", "") == "receipt" \
			and ticket_desk != null and ticket_desk.purchase_delivered(run_state, entry.context):
		run_state.complete_talk_event_resolution("vince_swap_offer")
		entry = run_state.next_pending_talk_event()
	if entry.is_empty():
		talk_dock.clear_entry()
		return
	var event_id := str(entry.get("event_id", ""))
	var dialogue_id := str(entry.get("dialogue_id", "")).strip_edges()
	if dialogue_id.is_empty() and _event_uses_canonical_popup_choice_surface(event_id):
		talk_dock.clear_entry()
		return
	var option := _dialogue_option_for_entry(entry) if not dialogue_id.is_empty() else {}
	if entry.get("context",{}).get("type") == "ticket_haggle" and ticket_desk != null:
		option = ticket_desk.haggle_option(entry)
		if MetaCollectionService.TicketCollection.Trade.Terms.trip(run_state) >= 0:
			entry = entry.duplicate()
			entry["speaker"] = {"name":"Floor regular","role":"patron","presentation":"animated_character_model"}
	if option.is_empty() and _is_lender_conversation_entry(entry):
		option = _lender_conversation_option(entry)
	if option.is_empty():
		var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
		var event_environment := _event_environment_for_context(context, false)
		option = _eligible_event_option_with_context(event_id, context, event_environment)
	if option.is_empty():
		run_state.complete_talk_event_resolution(event_id)
		talk_dock.clear_entry()
		return
	var entry_speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
	var entry_context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var summary_override := str(entry_context.get("summary_override", "")).strip_edges()
	var summary_tracks_live_conditions := bool(entry_context.get("summary_tracks_live_conditions", false)) \
		or _event_summary_tracks_live_conditions(event_id)
	if not summary_override.is_empty() and not summary_tracks_live_conditions:
		option = option.duplicate(true)
		option["summary"] = summary_override
	var voice_line := str(entry_speaker.get("voice_line", "")).strip_edges()
	var authored_guide_dialogue := bool(option.get("authored_guide_dialogue", false)) or dialogue_id == "linda_cage_services"
	var pushy_crew_request := event_id == "crew_favor_delivery" and bool(run_state.narrative_flags.get("crew_delivery_post_miss", false))
	var authored_dialogue_summary: bool = (not dialogue_id.is_empty() or entry_context.get("type") == "ticket_haggle") and not str(option.get("summary", "")).strip_edges().is_empty()
	if not voice_line.is_empty() and not authored_guide_dialogue and not authored_dialogue_summary and not pushy_crew_request and summary_override.is_empty():
		option = option.duplicate(true)
		var voice_name := str(entry_speaker.get("speaking_character_name", "")).strip_edges()
		var spoken_summary := "%s: \"%s\"" % [voice_name, voice_line] if not voice_name.is_empty() else voice_line
		var precise_summary := str(option.get("summary", "")).strip_edges()
		var obligation_summary := _talk_option_obligation_summary(option)
		if not obligation_summary.is_empty() and not precise_summary.contains(obligation_summary):
			precise_summary = "%s\n%s" % [precise_summary, obligation_summary] if not precise_summary.is_empty() else obligation_summary
		if not precise_summary.is_empty() and (dialogue_id == "sal_starter_offer" or not obligation_summary.is_empty()):
			option["summary"] = "%s\n%s" % [spoken_summary, precise_summary]
		else:
			option["summary"] = spoken_summary
	talk_dock_avoid_sync_active = true
	if event_id == "chain06_cass_first_contact":
		option = option.duplicate(true)
		var cass_choices := JsonCoerceScript._copy_array(option.get("choices", []))
		for index in range(cass_choices.size()):
			var choice:Variant=cass_choices[index]
			if typeof(choice) == TYPE_DICTIONARY and str(choice.get("id", "")) == "keep_counting":
				choice["enabled"] = true
				choice["disabled_reason"] = ""
				choice["requires_confirm"] = false
				choice["consequences"] = {}
				choice["check"] = {}
				choice["consequence_summary"] = "No effect"
				choice["text"] = "End the conversation. You can speak to Cass again later."
				cass_choices[index]=choice
		option["choices"]=cass_choices
	talk_dock.set_entry(entry, option, run_state.pending_talk_event_count())
	talk_dock_avoid_sync_active = false
	coach_guidance.sync_coach_panel_for_talk_dock()
	coach_guidance.sync_talk_dock_coach_avoid_rect()
	if item_found_popup != null and item_found_popup.is_open():
		item_found_talk_dock_suspended = true
		talk_dock.visible = false
	elif input_policy.world_map_overlay_is_visible():
		talk_dock.move_to_front()


func _talk_option_obligation_summary(option: Dictionary) -> String:
	for choice_value in JsonCoerceScript._copy_array(option.get("choices", [])):
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choice_value
		var terms: Dictionary = choice.get("loan_terms", {}) if typeof(choice.get("loan_terms", {})) == TYPE_DICTIONARY else {}
		var summary := str(terms.get("summary", "")).strip_edges()
		if not summary.is_empty():
			return summary
	return ""


func _tutorial_talk_suspended_by_modal() -> bool:
	return _run_menu_is_visible() \
		or settings_overlay != null and settings_overlay.visible \
		or _run_inventory_popup_is_visible()


func _clear_completed_tutorial_action_acknowledgements() -> void:
	if run_state == null or library == null or not run_state.is_tutorial_run():
		return
	var completed: Dictionary = run_state.narrative_flags.get("tutorial_lessons_completed", {}) if typeof(run_state.narrative_flags.get("tutorial_lessons_completed", {})) == TYPE_DICTIONARY else {}
	for _index in range(8):
		var entry := run_state.next_pending_talk_event()
		if entry.is_empty():
			return
		var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
		var lesson_id := str(context.get("tutorial_lesson_id", "")).strip_edges()
		if lesson_id.is_empty() or not bool(completed.get(lesson_id, false)):
			return
		var dialogue := library.dialogue(str(entry.get("dialogue_id", "")).strip_edges())
		var node_id := str(entry.get("current_node", dialogue.get("start", ""))).strip_edges()
		var node := _dialogue_node(dialogue, node_id)
		var choices: Array = node.get("choices", []) if typeof(node.get("choices", [])) == TYPE_ARRAY else []
		if choices.size() != 1 or typeof(choices[0]) != TYPE_DICTIONARY:
			return
		var choice: Dictionary = choices[0]
		if not bool(choice.get("end", false)) or not _dialogue_choice_effects(choice).is_empty():
			return
		run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))


func _pending_talk_event_entry(event_id: String) -> Dictionary:
	if run_state == null:
		return {}
	return run_state.pending_talk_event(event_id)


func start_dialogue(dialogue_id: String, source_data: Dictionary = {}, manual_room_request: bool = false) -> bool:
	if run_state == null or library == null:
		return false
	var clean_id := dialogue_id.strip_edges()
	var dialogue := library.dialogue(clean_id)
	if dialogue.is_empty():
		_show_message("Dialogue is not available.")
		_refresh()
		return false
	_clear_recent_result_feedback()
	var event_id := str(source_data.get("event_id", "")).strip_edges()
	if event_id.is_empty():
		event_id = "dialogue:%s" % clean_id
	if not run_state.pending_talk_event(event_id).is_empty():
		_refresh_talk_dock()
		_show_message("Conversation is already open.")
		_refresh()
		return true
	var context := {
		"trigger": "dialogue",
		"type": "dialogue",
		"dialogue_id": clean_id,
		"source": str(source_data.get("source", "dialogue")),
		"source_object_id": str(source_data.get("object_id", source_data.get("source_object_id", ""))),
		"environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment),
	}
	var tutorial_lesson_id := str(source_data.get("tutorial_lesson_id", "")).strip_edges()
	if not tutorial_lesson_id.is_empty():
		context["tutorial_lesson_id"] = tutorial_lesson_id
	var source_event_id := str(source_data.get("source_event_id", source_data.get("event_id", ""))).strip_edges()
	if not source_event_id.is_empty():
		context["source_event_id"] = source_event_id
	var summary_override := str(source_data.get("dialogue_summary", "")).strip_edges()
	if not summary_override.is_empty():
		context["summary_override"] = summary_override
	var speaker := JsonCoerceScript._copy_dict(dialogue.get("speaker", {}))
	var speaker_override := JsonCoerceScript._copy_dict(source_data.get("dialogue_speaker_override", {}))
	for override_key in speaker_override.keys():
		speaker[override_key] = speaker_override[override_key]
	speaker = _resolve_character_speaker(_normalized_talk_speaker(speaker), clean_id, str(speaker.get("voice_line_key", "")))
	var start_node := str(source_data.get("start_node", dialogue.get("start", ""))).strip_edges()
	var queue_source := "event_object" if manual_room_request else "dialogue"
	if not run_state.enqueue_dialogue(clean_id, event_id, speaker, start_node, queue_source, context):
		_show_message("Conversation is already queued.")
		_refresh()
		return false
	if clean_id == "scratch_ticket_scalper_knows":
		var scratch := _scratch_scalper_game_module()
		if scratch != null:
			var machine: Dictionary = scratch.call("_ensure_machine_state", run_state, run_state.current_environment, true)
			if machine.get("scalper_knows_schedule", false):
				scratch.call("learn_schedule", run_state, run_state.current_environment, machine)
	_refresh_talk_dock()
	_show_message("Talking to %s." % str(speaker.get("name", dialogue.get("display_name", "the room"))))
	_autosave_foundation_run("Autosaved.")
	_refresh()
	return true


func _enqueue_tutorial_dialogue_without_refresh(dialogue_id: String, node_id: String, event_id: String, source: String, speaker_name: String = "", advance_existing: bool = false) -> bool:
	if run_state == null or library == null or not run_state.is_tutorial_run():
		return false
	var pending_event := run_state.pending_talk_event(event_id)
	if advance_existing and not pending_event.is_empty():
		if str(pending_event.get("dialogue_id", "")) != dialogue_id:
			return false
		return run_state.update_pending_talk_dialogue_node(event_id, node_id)
	var dialogue := library.dialogue(dialogue_id)
	if dialogue.is_empty() or not pending_event.is_empty():
		return false
	var speaker: Dictionary = dialogue.get("speaker", {}) if typeof(dialogue.get("speaker", {})) == TYPE_DICTIONARY else {}
	speaker = _resolve_character_speaker(_normalized_talk_speaker(speaker), dialogue_id, str(speaker.get("voice_line_key", "")))
	if not speaker_name.strip_edges().is_empty():
		speaker["name"] = speaker_name.strip_edges()
	var context := {
		"trigger": source,
		"type": "dialogue",
		"dialogue_id": dialogue_id,
		"source": source,
		"source_object_id": "guide:runtime_intervention",
		"environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment),
	}
	return run_state.enqueue_dialogue(dialogue_id, event_id, speaker, node_id, source, context)


func _enqueue_crew_poker_table_talk(request: Dictionary) -> bool:
	var request_game_id := str(request.get("game_id", "")).strip_edges()
	if run_state == null or library == null or current_game == null or request_game_id.is_empty() or current_game.get_id() != request_game_id:
		return false
	var member_id := str(request.get("member_id", "")).strip_edges()
	var event_id := str(request.get("event_id", "")).strip_edges()
	var line_key := str(request.get("line_key", "")).strip_edges()
	var node_id := str(request.get("node_id", "big_pot")).strip_edges()
	if member_id.is_empty() or event_id.is_empty() or line_key.is_empty() or not run_state.pending_talk_event(event_id).is_empty():
		return false
	var dialogue := library.dialogue("crew_poker_table_talk")
	if dialogue.is_empty():
		return false
	var speaker := _normalized_talk_speaker({
		"role": "patron",
		"name": str(request.get("member_name", "Crew")),
		"character_id": member_id,
		"character_identity_key": event_id,
		"voice_line_key": line_key,
		"mood": "competitive",
		"behavior": "playing a live Hold'em hand",
		"bind": "none",
		"patron_index": int(request.get("seat_index", -1)),
		"environment_actor": false,
	})
	speaker = _resolve_character_speaker(speaker, event_id, line_key)
	speaker["role"] = "patron"
	var context := {
		"trigger": "game_action",
		"type": "dialogue",
		"dialogue_id": "crew_poker_table_talk",
		"source": "crew_poker_table_talk",
		"source_object_id": "game:%s" % request_game_id,
		"environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment),
		"ignore_penalty_heat": 0,
		"speaker_seat_index": int(request.get("seat_index", -1)),
		"speaker_seat_count": int(request.get("seat_count", 3)),
		"phase": str(request.get("phase", "")),
		"action": str(request.get("action", "")),
		"pot": int(request.get("pot", 0)),
		"hand_number": int(request.get("hand_number", 0)),
		"heads_up": bool(request.get("heads_up", false)),
	}
	var queued := run_state.enqueue_dialogue("crew_poker_table_talk", event_id, speaker, node_id, "game_action", context)
	if queued:
		_refresh_talk_dock()
	return queued


func _enqueue_craps_table_talk(request: Dictionary) -> bool:
	var request_game_id := str(request.get("game_id", "")).strip_edges()
	if run_state == null or library == null or current_game == null or request_game_id.is_empty() or current_game.get_id() != request_game_id:
		return false
	var event_id := str(request.get("event_id", "")).strip_edges()
	var node_id := str(request.get("node_id", "number")).strip_edges()
	var patron_id := str(request.get("patron_id", "")).strip_edges()
	var voice_line := str(request.get("voice_line", "")).strip_edges()
	if event_id.is_empty() or patron_id.is_empty() or voice_line.is_empty() or not run_state.pending_talk_event(event_id).is_empty():
		return false
	if library.dialogue("craps_table_talk").is_empty():
		return false
	var speaker := _normalized_talk_speaker({
		"role": "patron",
		"name": str(request.get("patron_name", "Table player")),
		"character_identity_key": patron_id,
		"voice_line": voice_line,
		"mood": str(request.get("mood", request.get("reaction", "animated"))),
		"behavior": "reacting at a live craps table",
		"silhouette": str(request.get("silhouette", "coat")),
		"tell": str(request.get("tell", "watches the dice")),
		"bind": "none",
		"patron_index": int(request.get("seat_index", -1)),
		"environment_actor": false,
	})
	var context := {
		"trigger": "game_action",
		"type": "dialogue",
		"dialogue_id": "craps_table_talk",
		"source": "craps_table_talk",
		"source_object_id": "game:%s" % request_game_id,
		"environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment),
		"ignore_penalty_heat": 0,
		"speaker_seat_index": int(request.get("seat_index", -1)),
		"craps_variant_id": str(request.get("variant_id", "casino_craps")),
		"reaction": str(request.get("reaction", "number")),
		"roll_total": int(request.get("roll_total", 0)),
		"shooter_id": str(request.get("shooter_id", "")),
		"address": str(request.get("address", "table")),
	}
	var queued := run_state.enqueue_dialogue("craps_table_talk", event_id, speaker, node_id, "game_action", context)
	if queued:
		_refresh_talk_dock()
	return queued


func _start_event_dialogue(event_id: String) -> bool:
	if library == null:
		return false
	var event_definition := library.event(event_id)
	var dialogue_id := str(event_definition.get("dialogue_id", "")).strip_edges()
	if dialogue_id.is_empty():
		return false
	var event_option := _eligible_event_option(event_id)
	if event_option.is_empty():
		_show_message("Nothing is happening here right now.")
		_refresh()
		return false
	return start_dialogue(dialogue_id, {
		"event_id": event_id,
		"source_event_id": event_id,
		"source": "event_object",
		"source_object_id": "event:%s" % event_id,
	})


func _event_is_person_conversation(event_id: String, inspect_live_object: bool = false) -> bool:
	if library == null:
		return false
	var event_definition := library.event(event_id)
	if event_definition.is_empty():
		return false
	if EventModule.is_person_conversation_definition(event_definition):
		return true
	if inspect_live_object:
		var object_data := _interactable_object("event:%s" % event_id)
		return str(object_data.get("visual_type", "")) == "character"
	return false


func _event_summary_tracks_live_conditions(event_id: String) -> bool:
	if library == null:
		return false
	var event_payload := JsonCoerceScript._copy_dict(library.event(event_id).get("payload", {}))
	return not str(event_payload.get("active_count_missing_line", "")).strip_edges().is_empty()


func _start_person_event_conversation(event_id: String) -> bool:
	if run_state == null or library == null:
		return false
	var event_definition := library.event(event_id)
	if event_definition.is_empty():
		return false
	var dialogue_id := str(event_definition.get("dialogue_id", "")).strip_edges()
	if not dialogue_id.is_empty():
		return _start_event_dialogue(event_id)
	var event_option := _eligible_event_option(event_id)
	if event_option.is_empty():
		_show_message("Nothing is happening here right now.")
		_refresh()
		return false
	if not run_state.pending_talk_event(event_id).is_empty():
		_refresh_talk_dock()
		_show_message("Conversation is already open.")
		_refresh()
		return true
	_clear_recent_result_feedback()
	var speaker: Dictionary = event_option.get("speaker", {}) if typeof(event_option.get("speaker", {})) == TYPE_DICTIONARY else {}
	if speaker.is_empty() and typeof(event_definition.get("speaker", {})) == TYPE_DICTIONARY:
		speaker = (event_definition.get("speaker", {}) as Dictionary).duplicate(true)
	if speaker.is_empty():
		speaker = {
			"role": "stranger",
			"name": str(event_option.get("display_name", event_id)),
			"bind": "none",
		}
	speaker = _resolve_character_speaker(
		_normalized_talk_speaker(speaker),
		event_id,
		str(speaker.get("voice_line_key", ""))
	)
	var context := {
		"trigger": "event_object",
		"type": "event_conversation",
		"source": "event_object",
		"source_object_id": "event:%s" % event_id,
		"environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment),
		"summary_override": str(event_option.get("summary", "")).strip_edges(),
		"summary_tracks_live_conditions": _event_summary_tracks_live_conditions(event_id),
	}
	if not run_state.enqueue_triggered_event(event_id, "event_object", context, {
		"presentation": "talk",
		"speaker": speaker,
	}):
		_show_message("Conversation is already queued.")
		_refresh()
		return false
	_refresh_talk_dock()
	_show_message("Talking to %s." % str(speaker.get("name", event_option.get("display_name", "the room"))))
	_autosave_foundation_run("Autosaved.")
	_refresh()
	return true


func _dialogue_option_for_entry(entry: Dictionary) -> Dictionary:
	if library == null:
		return {}
	var dialogue_id := str(entry.get("dialogue_id", "")).strip_edges()
	if dialogue_id.is_empty():
		return {}
	var dialogue := library.dialogue(dialogue_id)
	if dialogue.is_empty():
		return {}
	var node_id := str(entry.get("current_node", "")).strip_edges()
	if node_id.is_empty():
		node_id = str(dialogue.get("start", "")).strip_edges()
	var node := _dialogue_node(dialogue, node_id)
	if node.is_empty():
		return {}
	var choices := _dialogue_choice_views(dialogue_id, node)
	if choices.is_empty():
		choices.append({
			"id": "continue",
			"label": "...",
			"text": "Continue.",
			"consequences": {},
			"event_type": "social",
			"consequence_summary": "No immediate cost",
			"requires_confirm": false,
			"enabled": true,
			"attribute_badges": [],
		})
	var summary := str(node.get("tutorial_text", node.get("text", ""))) if run_state != null and run_state.is_tutorial_run() else str(node.get("text", ""))
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var summary_override := str(context.get("summary_override", "")).strip_edges()
	if not summary_override.is_empty():
		summary = summary_override
	if dialogue_id == "linda_cage_services" and (run_state == null or not run_state.is_tutorial_run()):
		summary = CageCounterViewModelScript.service_summary(run_state, node_id)
	elif dialogue_id == "sal_starter_offer":
		summary = _sal_starter_offer_summary()
	elif dialogue_id == "sal_starter_mocking_relist" and meta_collection_service != null:
		for row_value in meta_collection_service.sal_shelf_rows():
			var row := JsonCoerceScript._copy_dict(row_value)
			if str(row.get("listing_mode", "")) != MetaCollectionServiceScript.LISTING_MODE_MOCKING_RELIST:
				continue
			var relist_quote := JsonCoerceScript._copy_dict(row.get("quote_basis", {}))
			summary = "Same exact item. Pawn quote %d gold; asking price ceil(%d × 10) = %d gold." % [int(relist_quote.get("pawn_quote", 0)), int(relist_quote.get("pawn_quote", 0)), int(row.get("asking_price", 0))]
			break
	return {
		"id": str(entry.get("event_id", "dialogue:%s" % dialogue_id)),
		"dialogue_id": dialogue_id,
		"display_name": str(dialogue.get("display_name", dialogue_id.replace("_", " ").capitalize())),
		"type": "dialogue",
		"interaction_mode": "triggered",
		"authored_guide_dialogue": bool(dialogue.get("authored_guide_dialogue", false)),
		"summary": summary,
		"choices": choices,
	}


func _dialogue_node(dialogue: Dictionary, node_id: String) -> Dictionary:
	var nodes := _dialogue_nodes_map(dialogue.get("nodes", {}))
	if nodes.has(node_id):
		var node_value: Variant = nodes.get(node_id, {})
		if typeof(node_value) == TYPE_DICTIONARY:
			return (node_value as Dictionary).duplicate(true)
	return {}


func _dialogue_nodes_map(value: Variant) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return (value as Dictionary).duplicate(true)
	if typeof(value) != TYPE_ARRAY:
		return {}
	var result := {}
	for node_value in value as Array:
		if typeof(node_value) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_value
		var node_id := str(node.get("id", "")).strip_edges()
		if not node_id.is_empty():
			result[node_id] = node.duplicate(true)
	return result


func _dialogue_choice_views(dialogue_id: String, node: Dictionary) -> Array:
	var result: Array = []
	var choices: Array = node.get("choices", []) if typeof(node.get("choices", [])) == TYPE_ARRAY else []
	for choice_value in choices:
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choice_value
		var choice_id := str(choice.get("id", "")).strip_edges()
		if choice_id.is_empty():
			continue
		var requirement := _dialogue_choice_requirement(choice)
		if dialogue_id == "sal_shop_talk" and choice_id == "sal_redeem_tickets":
			if not meta_session_active or meta_session_location_id != _meta_pawn_location_id():
				continue
		if dialogue_id in ["scratch_ticket_scalper_knows", "scratch_ticket_scalper_oblivious"] and choice_id == "give_unscratched_ticket":
			var gift_status := _scratch_scalper_gift_status()
			requirement = {
				"enabled": bool(gift_status.get("available", false)),
				"reason": str(gift_status.get("reason", "That ticket trade is unavailable.")),
			}
		elif dialogue_id == "silas_crow_numbers" and choice_id in ["silas_buy_route_tip", "silas_buy_today_handle"]:
			requirement = _silas_dialogue_choice_status(choice_id == "silas_buy_today_handle")
		if not bool(requirement.get("enabled", true)) and bool(choice.get("hide_when_unmet", false)):
			continue
		var effects := _dialogue_choice_effects(choice)
		var option_choice := {
			"id": choice_id,
			"label": str(choice.get("label", choice_id)),
			"text": str(choice.get("text", "")),
			"event_type": "social",
			"dialogue_id": dialogue_id,
			"consequences": effects,
			"check": JsonCoerceScript._copy_dict(effects.get("check", {})),
			"effects_hidden": bool(choice.get("effects_hidden", false)),
			"consequence_summary": "Hidden" if bool(choice.get("effects_hidden", false)) else _event_choice_consequence_summary({"consequences": effects}),
			"requires_confirm": _event_choice_requires_confirmation({"consequences": effects}),
			"enabled": bool(requirement.get("enabled", true)),
			"disabled_reason": str(requirement.get("reason", "")),
		}
		if dialogue_id == "linda_cage_services":
			var service_status := _linda_cage_choice_status(choice_id)
			if not service_status.is_empty():
				option_choice["enabled"] = bool(service_status.get("enabled", true))
				option_choice["disabled_reason"] = str(service_status.get("reason", ""))
				if not bool(option_choice.get("enabled", true)) and bool(choice.get("hide_when_unmet", false)):
					continue
		elif dialogue_id == "sal_starter_offer" and choice_id == "sal_starter_sell_back":
			var pending_offer := meta_collection_service.pending_starter_buyback() if meta_collection_service != null else {}
			option_choice["label"] = "Sell it back · %d gold" % int(pending_offer.get("offer_price", 0))
			option_choice["consequence_summary"] = "Exact one-time buyback"
		elif dialogue_id == "sal_starter_offer" and choice_id == "sal_starter_keep":
			option_choice["consequence_summary"] = "Keep the exact item"
		elif dialogue_id == "silas_crow_numbers" and choice_id in ["silas_buy_route_tip", "silas_buy_today_handle"]:
			option_choice["consequence_summary"] = "Spend $24 for today's handle" if choice_id == "silas_buy_today_handle" else "Spend $12 for a route tip"
		option_choice["attribute_badges"] = [] if bool(choice.get("effects_hidden", false)) else AttributeBadgesScript.for_event_choice(option_choice)
		result.append(option_choice)
	return result


func _silas_dialogue_choice_status(today_number: bool) -> Dictionary:
	if run_state == null or not run_state.numbers_silas_is_here():
		return {"enabled": false, "reason": "Silas is drinking somewhere else."}
	var status := run_state.numbers_silas_status()
	if not today_number and not bool(status.get("tip_available", false)):
		return {"enabled": false, "reason": "Silas already sold you that route."}
	if today_number and not bool(status.get("handle_available", false)):
		return {"enabled": false, "reason": "Silas has no handle for you."}
	var price := 24 if today_number else 12
	if run_state.bankroll < price:
		return {"enabled": false, "reason": "Silas does not extend credit."}
	return {"enabled": true, "reason": ""}


func _dialogue_choice_requirement(choice: Dictionary) -> Dictionary:
	if run_state == null:
		return {"enabled": false, "reason": "No active run."}
	var requires: Dictionary = choice.get("requires", choice.get("conditions", {})) if typeof(choice.get("requires", choice.get("conditions", {}))) == TYPE_DICTIONARY else {}
	if requires.is_empty():
		return {"enabled": true, "reason": ""}
	var story_flags: Dictionary = requires.get("story_flags", requires.get("requires_story_flags", {})) if typeof(requires.get("story_flags", requires.get("requires_story_flags", {}))) == TYPE_DICTIONARY else {}
	for key in story_flags.keys():
		if _dialogue_story_flag_value(str(key)) != story_flags[key]:
			return {"enabled": false, "reason": "Requires story lead."}
	if requires.has("min_bankroll") and run_state.bankroll < int(requires.get("min_bankroll", 0)):
		return {"enabled": false, "reason": "Needs $%d." % int(requires.get("min_bankroll", 0))}
	if requires.has("max_bankroll") and run_state.bankroll > int(requires.get("max_bankroll", 0)):
		return {"enabled": false, "reason": "Too much cash showing."}
	var heat := run_state.suspicion_level()
	if requires.has("min_heat") and heat < int(requires.get("min_heat", 0)):
		return {"enabled": false, "reason": "Heat is too low."}
	if requires.has("max_heat") and heat > int(requires.get("max_heat", 0)):
		return {"enabled": false, "reason": "Heat is too high."}
	return {"enabled": true, "reason": ""}


func _dialogue_story_flag_value(flag_id: String) -> Variant:
	if run_state == null:
		return null
	if run_state.story_flags.has(flag_id):
		return run_state.story_flags.get(flag_id)
	return run_state.narrative_flags.get(flag_id, null)


func _dialogue_choice_effects(choice: Dictionary) -> Dictionary:
	var effects_value: Variant = choice.get("effects", choice.get("consequences", {}))
	if typeof(effects_value) != TYPE_DICTIONARY:
		return {}
	return (effects_value as Dictionary).duplicate(true)


func _resolve_dialogue_choice(entry: Dictionary, choice_id: String) -> void:
	if travel_transition_active or travel_presentation_active:
		_show_message("Travel is already in progress.")
		input_policy.refresh_modal_contract_owner()
		return
	if str(entry.get("dialogue_id", "")) == "linda_cage_services" and choice_id.begins_with("cage_"):
		_resolve_linda_cage_service_choice(entry, choice_id)
		return
	if str(entry.get("dialogue_id", "")) == "sal_starter_offer" and choice_id in ["sal_starter_sell_back", "sal_starter_keep"]:
		_resolve_sal_starter_dialogue_choice(entry, choice_id)
		return
	if str(entry.get("dialogue_id", "")) in ["scratch_ticket_scalper_knows", "scratch_ticket_scalper_oblivious"] and choice_id == "give_unscratched_ticket":
		_resolve_scratch_scalper_gift(entry)
		return
	if str(entry.get("dialogue_id", "")) == "silas_crow_numbers" and choice_id in ["silas_buy_route_tip", "silas_buy_today_handle"]:
		_resolve_silas_numbers_dialogue_choice(choice_id == "silas_buy_today_handle")
		return
	var option := _dialogue_option_for_entry(entry)
	var option_choice := _event_choice(option, choice_id)
	if option_choice.is_empty():
		_show_message("Dialogue choice is not available.")
		return
	if not bool(option_choice.get("enabled", true)):
		_show_message(str(option_choice.get("disabled_reason", "Dialogue choice is locked.")))
		return
	var dialogue_id := str(entry.get("dialogue_id", "")).strip_edges()
	var dialogue := library.dialogue(dialogue_id)
	var node_id := str(entry.get("current_node", dialogue.get("start", ""))).strip_edges()
	var node := _dialogue_node(dialogue, node_id)
	var choice_definition := _dialogue_choice_definition(node, choice_id)
	if choice_definition.is_empty() and choice_id == "continue":
		choice_definition = {"id": "continue", "label": "...", "effects": {}, "end": true}
	if choice_definition.is_empty():
		_show_message("Dialogue choice is not available.")
		return
	var effects := _dialogue_choice_effects(choice_definition)
	if effects.is_empty() and (choice_definition.has("goto") or bool(choice_definition.get("end", false))):
		var goto_id := str(choice_definition.get("goto", "")).strip_edges()
		if not goto_id.is_empty():
			if not run_state.update_pending_talk_dialogue_node(str(entry.get("event_id", "")), goto_id):
				_show_message("Dialogue page is unavailable.")
			else:
				_show_message("")
			_refresh_talk_dock()
			_refresh()
			return
		var source_context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
		var source_event_id := str(source_context.get("source_event_id", "")).strip_edges()
		if not source_event_id.is_empty():
			run_state.resolve_event(source_event_id)
		run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
		if (dialogue_id == "linda_cage_services" and choice_id == "leave_counter") \
				or (dialogue_id == "tutorial_linda_bronze_finish" and choice_id == "walk_away_card"):
			_queue_tutorial_linda_exit_guardrail()
		_notify_tutorial_guide_dialogue_finished(entry, choice_definition, true)
		_show_message("")
		_refresh_talk_dock()
		_refresh()
		if dialogue_id == "sal_shop_talk" and choice_id == "sal_redeem_tickets":
			ticket_desk.open_sal_ticket_counter()
		return
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var event_environment := _event_environment_for_context(context)
	var event_module := EventModule.new()
	event_module.setup(_dialogue_choice_event_definition(entry, option, choice_definition, effects), library)
	var inventory_before := _run_inventory_id_set()
	var result := event_module.resolve(run_state, event_environment, choice_id)
	_show_item_found_popups(result, inventory_before)
	_start_conclusion_animation(result, _talk_dock_panel_rect())
	game_audio.play_result_drink_audio_cue(result)
	if bool(result.get("ok", false)):
		var goto_id := str(choice_definition.get("goto", "")).strip_edges()
		if not goto_id.is_empty():
			run_state.update_pending_talk_dialogue_node(str(entry.get("event_id", "")), goto_id)
		else:
			var source_event_id := str(context.get("source_event_id", "")).strip_edges()
			if not source_event_id.is_empty():
				run_state.resolve_event(source_event_id)
			run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
			_notify_tutorial_guide_dialogue_finished(entry, choice_definition, true)
	_show_message(str(result.get("message", "")))
	_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	_refresh_talk_dock()
	if bool(result.get("ok", false)) and _apply_post_action_environment_interrupt("dialogue"):
		_refresh()
		return
	_refresh()


func _resolve_silas_numbers_dialogue_choice(today_number: bool) -> void:
	if run_state == null:
		_show_message("Silas is not here.")
		return
	var result: Dictionary = run_state.numbers_buy_silas_tip(today_number)
	if bool(result.get("ok", false)):
		_autosave_foundation_run("Silas exchange saved.")
		_refresh_world_header()
	var message := str(result.get("message", "Silas folds the paper away."))
	if bool(result.get("ok", false)) and today_number and not str(result.get("number", "")).is_empty():
		message = "%s Today's handle: %s." % [message, str(result.get("number", ""))]
	result["message"] = message
	numbers_desk.publish_numbers_result(result, "buy_today_handle" if today_number else "buy_route_tip", "silas")
	_refresh_talk_dock()
	_refresh()


func _scratch_scalper_gift_status() -> Dictionary:
	if run_state == null:
		return {"available": false, "reason": "No active run."}
	var game := _scratch_scalper_game_module()
	if game == null or not game.has_method("scalper_gift_status"):
		return {"available": false, "reason": "That ticket trade is unavailable."}
	return game.call("scalper_gift_status", run_state, run_state.current_environment)


func _scratch_scalper_game_module() -> GameModule:
	if library == null:
		return null
	for definition_value in library.games:
		if typeof(definition_value) != TYPE_DICTIONARY:
			continue
		var game_definition: Dictionary = definition_value
		if str(game_definition.get("module_path", "")).ends_with("/scratch_tickets.gd"):
			return _game_module_for_id(str(game_definition.get("id", "")))
	return null


func _resolve_scratch_scalper_gift(entry: Dictionary) -> void:
	if run_state == null:
		_show_message("No active run.")
		return
	var game := _scratch_scalper_game_module()
	var gift_status := _scratch_scalper_gift_status()
	if game == null or not game.has_method("resolve_scalper_gift") or not bool(gift_status.get("available", false)):
		_show_message(str(gift_status.get("reason", "That ticket trade is unavailable.")))
		_refresh_talk_dock()
		_refresh()
		return
	var rollback_run := run_state.capture_runtime_rollback()
	var inventory_before := _run_inventory_id_set()
	var rng := run_state.create_rng()
	var result: Dictionary = game.call("resolve_scalper_gift", run_state, run_state.current_environment, rng)
	if not bool(result.get("ok", false)):
		_show_message(str(result.get("message", "That ticket trade is unavailable.")))
		_refresh_talk_dock()
		_refresh()
		return
	if not _advance_environment_turns_checked(1):
		run_state.restore_runtime_rollback(rollback_run)
		_refresh_talk_dock()
		_refresh()
		return
	GameModule.apply_result(run_state, result, rng)
	last_hook_result = result.duplicate(true)
	last_game_result = {}
	_show_item_found_popups(result, inventory_before)
	_start_conclusion_animation(result, _talk_dock_panel_rect())
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var source_event_id := str(context.get("source_event_id", "")).strip_edges()
	if not source_event_id.is_empty():
		run_state.resolve_event(source_event_id)
	run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
	_show_message(str(result.get("message", "")))
	_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	_refresh_talk_dock()
	if _apply_post_action_environment_interrupt("dialogue"):
		_refresh()
		return
	_refresh()


func _notify_tutorial_guide_dialogue_finished(entry: Dictionary, choice_definition: Dictionary, ok: bool) -> void:
	if not ok or not bool(choice_definition.get("end", false)) or coach_overlay == null:
		return
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var lesson_id := str(context.get("tutorial_lesson_id", "")).strip_edges()
	if lesson_id.is_empty():
		return
	coach_overlay.notify_dialogue_completed(lesson_id)


func _sal_starter_offer_summary() -> String:
	if meta_collection_service == null:
		return "Sal's offer is unavailable."
	var pending := meta_collection_service.pending_starter_buyback()
	if pending.is_empty():
		return "Sal has already closed the offer."
	var channel := str(pending.get("rare_channel", "edge")).replace("_", " ").capitalize()
	return "Sal taps the %s reading: %.2f%%. ‘Edge sample. I'll pay %d gold right now. Sell it back?’" % [
		channel,
		float(pending.get("rare_value", 0.0)) * 100.0,
		int(pending.get("offer_price", 0)),
	]


func _sal_starter_offer_is_pending() -> bool:
	return meta_collection_service != null and not meta_collection_service.pending_starter_buyback().is_empty()


func _resume_sal_starter_offer(manual_room_request: bool = false) -> bool:
	if not _sal_starter_offer_is_pending():
		return false
	popup_choices.hide_event_choice_popup()
	return start_dialogue("sal_starter_offer", {
		"event_id": "dialogue:sal_starter_offer",
		"source": "sal_resale_tutorial",
		"source_object_id": "meta_sal:talk",
	}, manual_room_request)


func _talk_to_sal() -> bool:
	if _sal_starter_offer_is_pending():
		return _resume_sal_starter_offer(true)
	return start_dialogue("sal_shop_talk", {
		"source": "sal_pawn_shop",
		"source_object_id": "meta_sal:talk",
	}, true)


func _start_sal_routine_dialogue(kind: String) -> bool:
	if meta_collection_service == null:
		return false
	var snapshot := meta_collection_service.snapshot()
	var pool: Array[String] = ["sal_purchase_1", "sal_purchase_2"]
	var count := JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(snapshot.get("sal_resale", {})).get("purchase_history", [])).size()
	if kind == "sale":
		pool = ["sal_sale_1", "sal_sale_2"]
		count = JsonCoerceScript._copy_array(snapshot.get("sale_history", [])).size()
	var index := posmod(maxi(0, count - 1), pool.size())
	return start_dialogue(pool[index], {
		"source": "sal_%s" % kind,
		"source_object_id": "meta_sal:talk",
	})


func _resolve_sal_starter_dialogue_choice(entry: Dictionary, choice_id: String) -> void:
	var choice := "sell_back" if choice_id == "sal_starter_sell_back" else "keep"
	var result: Dictionary = meta_collection_service.resolve_starter_buyback(choice)
	if not bool(result.get("ok", false)):
		_show_message(str(result.get("message", "Sal's offer could not be resolved.")))
		_refresh_talk_dock()
		_refresh()
		return
	var save_error := meta_collection_service.save()
	if save_error != OK:
		meta_collection_service.load()
		_show_message("Sal's offer could not be saved, so nothing changed.")
		_refresh_talk_dock()
		_refresh()
		return
	var environment_applied := _apply_meta_environment(meta_session_location_id)
	if not bool(environment_applied.get("ok", false)):
		_refresh_talk_dock()
		_refresh()
		return
	run_state.complete_talk_event_resolution(str(entry.get("event_id", "dialogue:sal_starter_offer")))
	_refresh_meta_item_interaction()
	_refresh_talk_dock()
	_show_message(str(result.get("message", "Sal's offer is closed.")))
	var continuation := "sal_starter_mocking_relist" if choice == "sell_back" else "sal_starter_kept"
	start_dialogue(continuation, {
		"source": "sal_resale_tutorial",
		"source_object_id": "meta_sal:talk",
	})
	_refresh()


func _dialogue_choice_definition(node: Dictionary, choice_id: String) -> Dictionary:
	var choices: Array = node.get("choices", []) if typeof(node.get("choices", [])) == TYPE_ARRAY else []
	for choice_value in choices:
		if typeof(choice_value) == TYPE_DICTIONARY and str((choice_value as Dictionary).get("id", "")) == choice_id:
			return (choice_value as Dictionary).duplicate(true)
	return {}


func _dialogue_choice_event_definition(entry: Dictionary, option: Dictionary, choice: Dictionary, effects: Dictionary) -> Dictionary:
	var choice_id := str(choice.get("id", "")).strip_edges()
	return {
		"id": str(entry.get("event_id", "dialogue")),
		"display_name": str(option.get("display_name", "Talk")),
		"type": "social",
		"interaction_mode": "triggered",
		"scopes": ["any"],
		"trigger": {"type": "manual"},
		"payload": {
			"summary": str(option.get("summary", "")),
			"choices": [{
				"id": choice_id,
				"label": str(choice.get("label", choice_id)),
				"text": str(choice.get("text", choice.get("label", choice_id))),
				"consequences": effects,
			}],
		},
	}


func _talk_dock_panel_rect() -> Rect2:
	if talk_dock == null:
		return Rect2()
	var snapshot: Dictionary = talk_dock.current_snapshot()
	var rect_value: Variant = snapshot.get("panel_rect", Rect2())
	if typeof(rect_value) == TYPE_RECT2:
		return rect_value
	return Rect2()


func _talk_choice_is_ignore(choice_id: String) -> bool:
	var clean_id := choice_id.strip_edges().to_lower()
	return clean_id.begins_with("ignore")


func _pending_talk_entries() -> Array:
	var entries: Array = []
	if run_state == null:
		return entries
	while true:
		var entry := run_state.next_pending_talk_event()
		if entry.is_empty():
			break
		entries.append(entry.duplicate(true))
		run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
	return entries


func _talk_entries_abandoned_on_travel(entries: Array, target_id: String) -> Array:
	if run_state == null or not run_state.is_tutorial_run() or library == null:
		return entries
	var abandoned: Array = []
	for entry_value in entries:
		if typeof(entry_value) == TYPE_DICTIONARY:
			var entry: Dictionary = entry_value
			var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
			var lesson_id := str(context.get("tutorial_lesson_id", "")).strip_edges()
			if not lesson_id.is_empty() and str(entry.get("event_id", "")) == "tutorial_guide:%s" % lesson_id:
				var lesson := library.tutorial_lesson(lesson_id)
				if not lesson.is_empty() and str(lesson.get("scope", "")) == "tutorial_run" \
						and CoachViewModelScript.completion_matches(lesson, "travel:%s" % target_id):
					continue
		abandoned.append(entry_value)
	return abandoned


func _ignore_talk_event(event_id: String, reason: String) -> bool:
	if run_state == null:
		return false
	var entry := run_state.pending_talk_event(event_id)
	if entry.is_empty():
		return false
	run_state.complete_talk_event_resolution(event_id)
	_apply_talk_ignore_penalty([entry], reason)
	if str(entry.get("dialogue_id", "")) in ["linda_cage_services", "tutorial_linda_bronze_finish"]:
		_queue_tutorial_linda_exit_guardrail()
	_refresh_talk_dock()
	_show_message(_talk_ignore_message([entry], reason))
	_autosave_foundation_run("Autosaved.")
	return true


func _apply_talk_ignore_penalty(entries: Array, reason: String) -> int:
	if run_state == null or entries.is_empty():
		return 0
	var story_entries: Array = []
	for entry_value in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
		var entry_heat := _talk_ignore_heat(entry)
		story_entries.append({
			"type": "talk_ignored",
			"event_id": str(entry.get("event_id", "")),
			"dialogue_id": str(entry.get("dialogue_id", "")),
			"speaker": str(speaker.get("name", speaker.get("role", "Someone"))),
			"reason": reason,
			"environment_id": str(entry.get("environment_id", run_state.current_environment.get("id", ""))),
			"suspicion_delta": entry_heat,
			"message": _talk_ignore_story_message(entry, reason),
		})
	if story_entries.is_empty():
		return 0
	var total_heat := 0
	for story_value in story_entries:
		total_heat += int((story_value as Dictionary).get("suspicion_delta", 0))
	var deltas := GameModule.empty_result_deltas()
	deltas["suspicion_delta"] = total_heat
	deltas["story_log"] = story_entries
	deltas["messages"] = [_talk_ignore_message(entries, reason)]
	var result := GameModule.build_action_result({
		"ok": true,
		"type": "talk_ignore",
		"source_id": "talk",
		"action_id": "ignore_%s" % reason,
		"action_kind": "risky",
		"environment_id": str(run_state.current_environment.get("id", "")),
		"environment_archetype_id": str(run_state.current_environment.get("archetype_id", "")),
		"suspicion_delta": total_heat,
		"deltas": deltas,
		"message": str(deltas["messages"][0]),
	})
	GameModule.apply_result(run_state, result)
	return total_heat


func _talk_ignore_message(entries: Array, reason: String) -> String:
	var count := entries.size()
	var total_heat := 0
	for entry_value in entries:
		if typeof(entry_value) == TYPE_DICTIONARY:
			total_heat += _talk_ignore_heat(entry_value as Dictionary)
	if total_heat == 0:
		if count <= 1:
			var quiet_entry: Dictionary = entries[0] if count == 1 and typeof(entries[0]) == TYPE_DICTIONARY else {}
			var quiet_speaker: Dictionary = quiet_entry.get("speaker", {}) if typeof(quiet_entry.get("speaker", {})) == TYPE_DICTIONARY else {}
			return "%s lets the table talk pass." % str(quiet_speaker.get("name", "The Crew"))
		return "The table talk passes without consequence."
	if count <= 1:
		var entry: Dictionary = entries[0] if count == 1 and typeof(entries[0]) == TYPE_DICTIONARY else {}
		var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
		var speaker_name := str(speaker.get("name", speaker.get("role", "Someone"))).strip_edges()
		if speaker_name.is_empty():
			speaker_name = "Someone"
		return "%s notices you ignored them. Heat +%d." % [speaker_name, total_heat]
	var verb := "left hanging" if reason == "travel" else "ignored"
	return "%d conversations %s. Heat +%d." % [count, verb, total_heat]


func _talk_ignore_heat(entry: Dictionary) -> int:
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	return maxi(0, int(context.get("ignore_penalty_heat", TALK_IGNORE_HEAT_DELTA)))


func _talk_ignore_story_message(entry: Dictionary, reason: String) -> String:
	var speaker: Dictionary = entry.get("speaker", {}) if typeof(entry.get("speaker", {})) == TYPE_DICTIONARY else {}
	var speaker_name := str(speaker.get("name", speaker.get("role", "Someone"))).strip_edges()
	if speaker_name.is_empty():
		speaker_name = "Someone"
	if reason == "travel":
		return "You left %s mid-conversation." % speaker_name
	if reason == "timeout":
		return "%s gives up waiting for your answer." % speaker_name
	return "You ignored %s." % speaker_name


func _event_action_trigger_context(source: String) -> Dictionary:
	var context := {
		"trigger": "action",
		"type": "action",
		"source": source,
		"turns": int(run_state.current_environment.get("turns", 0)) if run_state != null else 0,
	}
	if ["game_action", "game_hook", "environment_game"].has(source):
		var result := _recent_result_readonly()
		var game_id := str(result.get("game_id", result.get("source_id", ""))).strip_edges()
		if game_id.is_empty() and current_game != null:
			game_id = current_game.get_id()
		var game_family := ""
		if current_game != null and current_game.get_id() == game_id:
			game_family = current_game.get_family()
		elif library != null and not game_id.is_empty():
			var game_definition := library.game(game_id)
			game_family = str(game_definition.get("family", "")).strip_edges()
		context["game_id"] = game_id
		context["game_family"] = game_family
		context["action_id"] = str(result.get("action_id", selected_action_id)).strip_edges()
		context["action_kind"] = str(result.get("action_kind", selected_action_kind)).strip_edges()
	return context


func _pending_event_trigger_context(event_id: String) -> Dictionary:
	var popup_type := str(pending_event_choice_popup_snapshot.get("popup_type", ""))
	if ["triggered_event", "unavoidable_event"].has(popup_type) and str(pending_event_choice_popup_snapshot.get("event_id", "")) == event_id:
		var context: Dictionary = pending_event_choice_popup_snapshot.get("trigger_context", {}) if typeof(pending_event_choice_popup_snapshot.get("trigger_context", {})) == TYPE_DICTIONARY else {}
		return context.duplicate(true)
	var talk_entry := _pending_talk_event_entry(event_id)
	if not talk_entry.is_empty():
		return JsonCoerceScript._copy_dict(talk_entry.get("context", {}))
	return {}


func select_item_offer(item_id: String) -> bool:
	if input_policy.guard_player_input_route():
		return false
	return _select_item_offer_after_input_guard(item_id)


func _select_item_offer_after_input_guard(item_id: String) -> bool:
	var offer := _item_offer(item_id)
	if offer.is_empty():
		_show_message("Item offer is not available.")
		return false
	selected_item_offer_id = item_id
	selected_item_offer_label = str(offer.get("display_name", item_id))
	selected_item_offer_price = int(offer.get("price", 0))
	selected_action_category = ACTION_CATEGORY_ITEMS
	_set_current_screen(SCREEN_ITEMS)
	focus_interactable_object(str(offer.get("object_id", "item:%s" % selected_item_offer_id)))
	_show_message("Selected item: %s." % selected_item_offer_label)
	_refresh_after_environment_selection()
	return true


func confirm_selected_item_offer() -> bool:
	if selected_item_offer_id.is_empty():
		_show_message("Select an item offer first.")
		return false
	return apply_item_offer(selected_item_offer_id)


func apply_item_offer(item_id: String) -> bool:
	if not _room_action_authority_available():
		return false
	if input_policy.guard_player_input_route(false, "item:%s" % item_id):
		return false
	return _apply_item_offer_after_input_guard(item_id)


func _apply_item_offer_after_input_guard(item_id: String) -> bool:
	_refresh_run_action_service()
	var resolved := run_action_service.buy_item_offer(item_id)
	if not bool(resolved.get("ok", false)):
		_show_message(str(resolved.get("message", "Item offer is not available.")))
		return false
	var result: Dictionary = resolved.get("result", {})
	_present_item_purchase_result(result)
	_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	if _apply_post_action_environment_interrupt("item_purchase"):
		_refresh()
		return true
	_refresh()
	return true


func _present_item_purchase_result(result: Dictionary) -> void:
	last_item_result = result.duplicate(true)
	game_audio.play_result_drink_audio_cue(result)
	last_game_result = {}
	last_hook_result = {}
	_clear_selected_item_offer()
	clear_interaction_focus(false, false)
	pending_post_purchase_affinity_result = result.duplicate(false)
	_set_current_screen(SCREEN_RESULT)
	_show_message(str(result.get("message", "")))


func _focus_post_purchase_affinity(result: Dictionary) -> void:
	var game_id := str(result.get("highlight_game_id", "")).strip_edges()
	if game_id.is_empty():
		return
	var object_id := "game:%s" % game_id
	if focus_interactable_object(object_id):
		return
	var fixture_prefix := "%s:" % object_id
	for object_value in _interactable_object_view_list():
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object: Dictionary = object_value
		var candidate_id := str(object.get("object_id", ""))
		if candidate_id == object_id or candidate_id.begins_with(fixture_prefix):
			focus_interactable_object(candidate_id)
			return


func confirm_home_tenure_action() -> bool:
	if input_policy.guard_player_input_route():
		return false
	if run_state == null:
		_show_message("No active home.")
		return false
	var result := run_state.pay_home_tenure()
	if not bool(result.get("ok", false)):
		_show_message(str(result.get("message", "Home payment is not available.")))
		_refresh()
		return false
	last_item_result = {
		"ok": true,
		"type": "home_tenure",
		"message": str(result.get("message", "")),
		"bankroll_delta": int(result.get("bankroll_delta", 0)),
	}
	_show_message(str(result.get("message", "Home payment complete.")))
	_autosave_foundation_run("Autosaved.")
	_refresh()
	return true


func confirm_home_sleep_action() -> bool:
	if input_policy.guard_player_input_route():
		return false
	if run_state == null:
		_show_message("No active home.")
		return false
	var result := run_state.sleep_at_home()
	if not bool(result.get("ok", false)):
		_show_message(str(result.get("message", "Sleep is not available.")))
		_refresh()
		return false
	last_item_result = result.duplicate(true)
	last_game_result = {}
	last_hook_result = {}
	_show_message(str(result.get("message", "You wake up rested.")))
	_autosave_foundation_run("Autosaved.")
	if _apply_post_action_environment_interrupt("home_sleep"):
		_refresh()
		return true
	_refresh()
	return true


func _show_place_container_popup() -> bool:
	if run_state == null:
		return false
	var options := _held_container_item_options()
	if options.is_empty():
		_show_message("Carry a container before placing home storage.")
		_refresh()
		return false
	popup_choices.hide_event_choice_popup()
	_hide_run_journal_popup()
	_open_run_inventory_popup("place_container")
	return true


func _place_home_container_from_popup(item_id: String) -> void:
	var option := RunActionServiceScript.container_item_option(library, item_id)
	var result: Dictionary = run_state.place_home_container(item_id, str(option.get("display_name", item_id.replace("_", " ").capitalize())), int(option.get("capacity", 0))) if run_state != null else {"ok": false, "message": "No active home."}
	_show_message(str(result.get("message", "Container placement failed.")))
	_autosave_foundation_run("Autosaved.")
	if bool(result.get("ok", false)):
		_open_run_inventory_popup("home_container", str(result.get("container_id", "")))
		return
	if _run_inventory_popup_is_visible():
		_open_run_inventory_popup("place_container")
	_refresh()


func _show_home_container_popup(container_id: String) -> bool:
	if run_state == null:
		return false
	var container := RunActionServiceScript.home_container_by_id(run_state, container_id)
	if container.is_empty():
		_show_message("Container is no longer available.")
		_refresh()
		return false
	popup_choices.hide_event_choice_popup()
	_hide_run_journal_popup()
	_open_run_inventory_popup("home_container", container_id)
	return true


func _store_home_container_item_from_popup(container_id: String, item_id: String) -> void:
	var result: Dictionary = run_state.transfer_item_to_home_container(container_id, item_id) if run_state != null else {"ok": false, "message": "No active home."}
	_show_message(str(result.get("message", "Transfer failed.")))
	_autosave_foundation_run("Autosaved.")
	if _run_inventory_popup_is_visible():
		_open_run_inventory_popup("home_container", container_id)
		return
	_refresh()


func _take_home_container_item_from_popup(container_id: String, item_id: String) -> void:
	var result: Dictionary = run_state.transfer_item_from_home_container(container_id, item_id) if run_state != null else {"ok": false, "message": "No active home."}
	_show_message(str(result.get("message", "Transfer failed.")))
	_autosave_foundation_run("Autosaved.")
	if _run_inventory_popup_is_visible():
		_open_run_inventory_popup("home_container", container_id)
		return
	_refresh()


func _transfer_home_container_item_from_popup(from_container_id: String, to_container_id: String, item_id: String) -> void:
	var result: Dictionary = run_state.transfer_item_between_home_containers(from_container_id, to_container_id, item_id) if run_state != null else {"ok": false, "message": "No active home."}
	_show_message(str(result.get("message", "Transfer failed.")))
	_autosave_foundation_run("Autosaved.")
	if _run_inventory_popup_is_visible():
		_open_run_inventory_popup("home_container", str(result.get("to_container_id", to_container_id)) if bool(result.get("ok", false)) else from_container_id)
		return
	_refresh()


func open_run_inventory() -> void:
	if run_state == null:
		_show_message("No active run to inspect.")
		return
	if input_policy.guard_player_input_route(false, "inventory"):
		return
	_reset_game_surface_runtime_state()
	_hide_run_journal_popup()
	_open_run_inventory_popup("inspect")
	_refresh_talk_dock()
	_inventory_inspection_room_stamp = _read_only_room_stamp(SCREEN_ENVIRONMENT)


func close_run_inventory() -> void:
	var previous_room := _inventory_inspection_room_stamp
	var reuse_room := not previous_room.is_empty() and previous_room == _read_only_room_stamp(SCREEN_ENVIRONMENT) \
		and run_inventory_popup_mode == "inspect" and _run_inventory_popup_is_visible()
	_hide_run_inventory_popup()
	if reuse_room and _settle_read_only_room_return(previous_room):
		_refresh_talk_dock()
		_finish_run_refresh_controls()
		return
	_refresh()


func _read_only_room_stamp(expected_screen: String) -> PackedInt64Array:
	if run_state == null or current_screen != expected_screen or current_game != null or environment_canvas == null \
			or run_state.is_terminal() or run_state.is_tutorial_run() or _is_meta_session() \
			or _room_catalog_publication.is_empty() or _room_catalog_owner != _current_room_catalog_owner() \
			or not _event_response_transaction.is_empty() or not _rourke_resolution.is_empty() \
			or environment_canvas.developer_placement_mode or environment_canvas.developer_slot_placement_mode:
		return PackedInt64Array()
	return PackedInt64Array([
		run_state.get_instance_id(), run_state.room_presentation_revision(), run_state.inventory_presentation_revision(),
		run_state.money_revision(), run_state.game_clock_minutes, run_state.suspicion_level(),
	])


func _settle_read_only_room_return(previous_room: PackedInt64Array) -> bool:
	return _refresh_run_boundary() and previous_room == _read_only_room_stamp(SCREEN_ENVIRONMENT) \
		and not _environment_canvas_snapshot_is_stale()


func open_run_journal() -> void:
	if _web_manual_save_pending:
		return
	if run_state == null:
		_show_message("No active run to review.")
		return
	if input_policy.guard_blocking_decision_or_transition():
		return
	if input_policy.world_map_overlay_is_visible() or _run_inventory_popup_is_visible():
		_show_message(input_policy.blocking_modal_message())
		input_policy.refresh_modal_contract_owner()
		return
	_hide_run_inventory_popup()
	_open_run_journal_popup()
	coach_guidance.sync_coach_focus_visibility()


func close_run_journal() -> void:
	_hide_run_journal_popup()
	coach_guidance.sync_coach_focus_visibility()


func use_active_item_slot() -> bool:
	if run_state == null:
		_show_message("No active run.")
		return false
	if input_policy.guard_player_input_route():
		return false
	_refresh_run_action_service()
	var item := run_action_service.active_item_detail()
	if item.is_empty():
		_show_message("No active item equipped. Open inventory to choose one.")
		_open_run_inventory_popup("inspect")
		return false
	_show_active_item_confirmation_popup(item)
	return true


func select_active_inventory_item(item_id: String) -> bool:
	_refresh_run_action_service()
	var resolved := run_action_service.set_active_item(item_id)
	if not bool(resolved.get("ok", false)):
		_show_message(str(resolved.get("message", "That item cannot be equipped.")))
		_refresh()
		return false
	_show_message(str(resolved.get("message", "Active item equipped.")))
	_autosave_foundation_run("Autosaved.")
	_refresh_active_item_slot()
	if _run_inventory_popup_is_visible():
		_render_run_inventory_popup_contents()
	return true


func confirm_pending_active_item_use() -> void:
	if pending_active_item_id.is_empty():
		popup_choices.hide_event_choice_popup()
		return
	var item_id := pending_active_item_id
	pending_active_item_id = ""
	popup_choices.hide_event_choice_popup()
	_use_active_item(item_id)


func cancel_pending_active_item_use() -> void:
	pending_active_item_id = ""
	popup_choices.hide_event_choice_popup()
	_show_message("Active item canceled.")
	_refresh()


func _use_active_item(item_id: String) -> bool:
	if run_state == null:
		_show_message("No active run.")
		return false
	_refresh_run_action_service()
	var detail := run_action_service.inventory_item_detail(item_id)
	if detail.is_empty() or not bool(detail.get("active_item", false)):
		_show_message("That active item is no longer available.")
		_refresh()
		return false
	var active_target := str(detail.get("active_target", ""))
	if active_target == "global" or active_target == "run":
		return _use_global_active_item(item_id, detail)
	if current_game == null:
		_show_environment_action_acknowledgement("That active item needs a game surface.")
		_refresh_environment_result_feedback()
		return false
	var boundary_rollback_run := run_state.capture_runtime_rollback()
	var command: Dictionary = current_game.active_item_command(item_id, run_state, run_state.current_environment, run_state.create_rng("active_item:%s" % item_id))
	if not bool(command.get("handled", false)):
		_show_message("%s has no use here." % str(detail.get("display_name", item_id)))
		_refresh()
		return false
	var result: Dictionary = command.get("result", {})
	if not result.is_empty():
		if bool(result.get("ok", false)):
			if not _advance_environment_turns_checked(1):
				run_state.restore_runtime_rollback(boundary_rollback_run)
				_refresh_runtime_environment_views()
				return false
		GameModule.apply_result(run_state, result, run_state.create_rng("active_item_apply:%s" % item_id))
		game_audio.play_result_drink_audio_cue(result)
		last_item_result = result.duplicate(true)
		last_game_result = {}
		last_hook_result = {}
	if bool(command.get("environment_changed", false)) or not result.is_empty():
		_advance_alcohol_absorption()
		_autosave_foundation_run("Autosaved.")
	var message := str(command.get("message", result.get("message", "Active item used.")))
	if not message.is_empty():
		_show_message(message)
	_set_current_screen(SCREEN_GAME)
	_apply_post_action_environment_interrupt("active_item")
	_refresh()
	return true


func _use_global_active_item(item_id: String, detail: Dictionary) -> bool:
	var definition := library.item(item_id) if library != null else {}
	if definition.is_empty():
		_show_message("Item definition is missing.")
		_refresh()
		return false
	if not _advance_environment_turns_checked(1): return false
	var item_effect := ItemEffectScript.new()
	item_effect.setup(definition)
	var result := item_effect.apply({
		"domain": str(definition.get("domain", "global")),
		"domains": [str(definition.get("domain", "global")), "global"],
		"environment_id": str(run_state.current_environment.get("id", "")),
		"action_id": "use_active_item",
		"action_kind": "item",
	}, run_state)
	game_audio.play_result_drink_audio_cue(result)
	last_item_result = result.duplicate(true)
	last_game_result = {}
	last_hook_result = {}
	_select_first_active_item_from_result(result)
	var display_name := str(detail.get("display_name", item_id))
	var message := str(result.get("message", ""))
	if message.is_empty():
		var messages := JsonCoerceScript._copy_array(result.get("messages", result.get("deltas", {}).get("messages", [])))
		message = str(messages[0]) if not messages.is_empty() else "%s used." % display_name
	if bool(item_effect.effect_data().get("crystal_hint", false)):
		_request_crystal_ball_refresh()
		if crystal_ball_service != null:
			message = str(crystal_ball_service.refresh_now().get("cookie", message))
	_show_message(message)
	_set_current_screen(SCREEN_RESULT)
	_advance_alcohol_absorption()
	_queue_tutorial_coffee_use_acknowledgement(item_id)
	_autosave_foundation_run("Autosaved.")
	_apply_post_action_environment_interrupt("active_item")
	_refresh()
	return true


func _select_first_active_item_from_result(result: Dictionary) -> void:
	if run_state == null or run_action_service == null:
		return
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	for item_id in JsonCoerceScript._raw_string_array(deltas.get("inventory_add", [])):
		var detail := run_action_service.inventory_item_detail(item_id)
		if not detail.is_empty() and bool(detail.get("active_item", false)):
			run_state.set_active_item(item_id)
			return


func _show_active_item_confirmation_popup(item: Dictionary) -> void:
	if event_choice_popup_overlay == null or event_choice_popup_choices_list == null:
		_use_active_item(str(item.get("id", "")))
		return
	var item_id := str(item.get("id", ""))
	pending_active_item_id = item_id
	pending_wager_confirm_action_id = ""
	var display_name := str(item.get("display_name", item_id))
	var mode := str(item.get("active_mode", ""))
	var target := str(item.get("active_target", ""))
	var description := str(item.get("description", ""))
	var summary := description
	if not target.is_empty():
		summary = "%s Target: %s." % [summary, target.replace("_", " ").capitalize()] if not summary.is_empty() else "Target: %s." % target.replace("_", " ").capitalize()
	pending_event_choice_popup_event_id = ""
	pending_event_choice_popup_focus_choice_id = ""
	pending_event_choice_popup_snapshot = {
		"visible": true,
		"blocking": true,
		"popup_type": "active_item_confirmation",
		"interaction_kind": "blocking_decision",
		"dismissible": false,
		"item_id": item_id,
		"item_label": display_name,
		"summary": summary,
	}
	if event_choice_popup_title_label != null:
		event_choice_popup_title_label.text = "Use %s" % display_name
	if event_choice_popup_summary_label != null:
		event_choice_popup_summary_label.text = summary
	popup_choices.clear_event_choice_popup_choices()
	var impact := "Toggles this item." if mode == "toggle" else "Consumes this item." if mode == "consumable" else "Uses this item."
	_add_wager_confirmation_card("Use Item", "Activate %s now." % display_name, impact, Callable(self, "confirm_pending_active_item_use"), true)
	_add_wager_confirmation_card("Cancel", "Keep the item ready.", "No change.", Callable(self, "cancel_pending_active_item_use"), false)
	popup_choices.present_event_choice_popup()


func talk_to_shopkeeper() -> bool:
	if not _shopkeeper_available():
		_show_message("No merchant is working here.")
		_refresh()
		return false
	return open_shopkeeper_sale_page()


func open_shopkeeper_sale_page() -> bool:
	if not _shopkeeper_available():
		_show_message("You need a merchant to sell items.")
		_refresh()
		return false
	_open_run_inventory_popup("merchant_sale")
	return true


func sell_inventory_item(item_id: String) -> bool:
	if run_state == null or library == null:
		return false
	_refresh_run_action_service()
	var resolved := run_action_service.sell_inventory_item(item_id)
	if not bool(resolved.get("ok", false)):
		_show_message(str(resolved.get("message", "You need a merchant to sell items.")))
		_refresh()
		return false
	return _present_merchant_item_result(resolved.get("result", {}))


func repair_inventory_item(item_id: String) -> bool:
	if run_state == null or library == null:
		return false
	_refresh_run_action_service()
	var resolved := run_action_service.repair_inventory_item(item_id)
	if not bool(resolved.get("ok", false)):
		_show_message(str(resolved.get("message", "That item cannot be repaired.")))
		_refresh()
		return false
	return _present_merchant_item_result(resolved.get("result", {}))


func _present_merchant_item_result(result: Dictionary) -> bool:
	last_item_result = result.duplicate(true)
	last_game_result = {}
	last_hook_result = {}
	_set_current_screen(SCREEN_RESULT)
	_show_message(str(result.get("message", "")))
	_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	_refresh()
	if _run_inventory_popup_is_visible():
		_open_run_inventory_popup("merchant_sale")
	return true


func select_service_hook(service_id: String) -> bool:
	if input_policy.guard_player_input_route():
		return false
	if service_hook_resolution_locked:
		return false
	var option := _service_hook(service_id)
	if option.is_empty():
		_show_message("That service is not available.")
		return false
	selected_service_hook_id = service_id
	selected_service_hook_label = str(option.get("display_name", service_id))
	selected_action_category = ACTION_CATEGORY_ITEMS
	_set_current_screen(SCREEN_ITEMS)
	focus_interactable_object("service:%s" % selected_service_hook_id)
	_show_message("%s: %s" % [selected_service_hook_label, str(option.get("status", ""))])
	_refresh_after_environment_selection()
	return true


func confirm_selected_service_hook() -> bool:
	if selected_service_hook_id.is_empty():
		_show_message("Select a service first.")
		return false
	return use_service_hook(selected_service_hook_id)


func use_service_hook(service_id: String) -> bool:
	if not _room_action_authority_available():
		return false
	if input_policy.guard_player_input_route():
		return false
	if service_hook_resolution_locked:
		return false
	var option := _service_hook(service_id)
	if option.is_empty():
		_show_message("That service is not available.")
		return false
	if not bool(option.get("mutation_supported", false)):
		_show_message(str(option.get("status", "This service is not usable yet.")))
		_refresh()
		return false
	if not bool(option.get("enabled", true)):
		_show_message(str(option.get("disabled_reason", "Service cannot be used right now.")))
		_refresh()
		return false
	service_hook_resolution_locked = true
	call_deferred("_clear_service_hook_resolution_lock")
	_refresh_run_action_service()
	var inventory_before := _run_inventory_id_set()
	var resolved := run_action_service.use_hook("service", service_id)
	if not bool(resolved.get("ok", false)):
		_show_message(str(resolved.get("message", "This service is only informational right now.")))
		_refresh()
		return false
	var result: Dictionary = resolved.get("result", {})
	_show_item_found_popups(result, inventory_before)
	game_audio.play_result_environment_audio_cue(result)
	game_audio.play_result_drink_audio_cue(result)
	last_hook_result = result.duplicate(true)
	_clear_selected_service_hook()
	_set_current_screen(SCREEN_RESULT)
	_show_message(str(result.get("message", "")))
	_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	if _apply_post_action_environment_interrupt("service"):
		_refresh()
		return true
	_refresh()
	return true


func _clear_service_hook_resolution_lock() -> void:
	service_hook_resolution_locked = false


func select_lender_hook(lender_id: String) -> bool:
	if input_policy.guard_player_input_route():
		return false
	var option := _lender_hook(lender_id)
	if option.is_empty():
		_show_message("That lender is not available.")
		return false
	var focus_object := _interactable_object("lender:%s" % lender_id)
	selected_lender_hook_id = lender_id
	selected_lender_hook_label = str(option.get("display_name", lender_id))
	selected_action_category = ACTION_CATEGORY_ITEMS
	_set_current_screen(SCREEN_ITEMS)
	if not focus_object.is_empty():
		_focus_interactable_object_with_data("lender:%s" % selected_lender_hook_id, focus_object)
	else:
		focus_interactable_object("lender:%s" % selected_lender_hook_id)
	_show_message("%s: %s" % [selected_lender_hook_label, str(option.get("status", ""))])
	_refresh_after_environment_selection()
	return true


func confirm_selected_lender_hook() -> bool:
	if selected_lender_hook_id.is_empty():
		_show_message("Select a lender first.")
		return false
	return _start_lender_conversation(
		selected_lender_hook_id,
		"pawn" if _lender_is_pawn_counter(selected_lender_hook_id) else "borrow",
		true
	)


func use_lender_hook(lender_id: String) -> bool:
	if input_policy.guard_player_input_route():
		return false
	return _use_lender_hook_after_input_guard(lender_id)


func _use_lender_hook_after_input_guard(lender_id: String, completed_talk_event_id: String = "") -> bool:
	var option := _lender_hook(lender_id)
	if option.is_empty():
		_show_message("That lender is not available.")
		return false
	if not bool(option.get("mutation_supported", false)):
		_show_message(str(option.get("status", "This lender is not usable yet.")))
		_refresh()
		return false
	if not bool(option.get("enabled", true)):
		_show_message(str(option.get("disabled_reason", "Lender cannot be used right now.")))
		_refresh()
		return false
	if run_state.scenario_sequence_present():
		var finalized := run_state.scenario_finalize_installed_environment(
			library,
			JsonCoerceScript._copy_dict(run_state.current_environment.get("scenario_layout_context", {}))
		)
		if not bool(finalized.get("ok", false)):
			var finalization_errors := JsonCoerceScript._copy_array(finalized.get("errors", []))
			_show_message(str(finalization_errors[0]) if not finalization_errors.is_empty() else "The room changed before the deal could close. Try again.")
			_refresh()
			return false
	_refresh_run_action_service()
	var resolved := run_action_service.use_hook("lender", lender_id)
	if not bool(resolved.get("ok", false)):
		_show_message(str(resolved.get("message", "This lender is only informational right now.")))
		_refresh()
		return false
	var result: Dictionary = resolved.get("result", {})
	var talk_event_id := completed_talk_event_id.strip_edges()
	if not talk_event_id.is_empty():
		run_state.complete_talk_event_resolution(talk_event_id)
		_refresh_talk_dock()
	last_hook_result = result.duplicate(true)
	_start_conclusion_animation(result, _conclusion_animation_source_rect("lender:%s" % lender_id))
	_clear_selected_lender_hook()
	_set_current_screen(SCREEN_RESULT)
	_show_message(str(result.get("message", "")))
	_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	if _apply_post_action_environment_interrupt("lender"):
		_refresh()
		return true
	_refresh()
	return true


func repay_lender_debt(lender_id: String) -> bool:
	if run_state == null:
		return false
	if input_policy.guard_player_input_route():
		return false
	var status := run_state.lender_repayment_status(lender_id)
	if not bool(status.get("available", false)):
		_show_message(str(status.get("disabled_reason", "No active loan to repay.")))
		_refresh()
		return false
	if not bool(status.get("enabled", false)):
		_show_message(str(status.get("disabled_reason", "Not enough bankroll to repay this loan.")))
		_refresh()
		return false
	return _start_lender_conversation(lender_id, "repay", true)


func _execute_lender_repayment(lender_id: String) -> bool:
	if run_state == null:
		return false
	var status := run_state.lender_repayment_status(lender_id)
	if not bool(status.get("available", false)) or not bool(status.get("enabled", false)):
		_show_message(str(status.get("disabled_reason", "This loan cannot be repaid right now.")))
		_refresh()
		return false
	var result := run_state.repay_debt(str(status.get("debt_id", "")))
	if not bool(result.get("ok", false)):
		_show_message(str(result.get("message", "Could not settle this loan.")))
		_refresh()
		return false
	_clear_selected_lender_hook()
	_show_environment_action_acknowledgement(str(result.get("message", "Loan settled.")))
	_autosave_foundation_run("Autosaved.")
	_refresh()
	return true


func open_pawn_counter(lender_id: String = "") -> bool:
	if run_state == null:
		return false
	if input_policy.guard_player_input_route(false, "lender:%s" % lender_id):
		return false
	return _open_pawn_counter_after_input_guard(lender_id)


func _open_pawn_counter_after_input_guard(lender_id: String = "") -> bool:
	_refresh_run_action_service()
	if lender_id.strip_edges().is_empty():
		lender_id = _first_current_pawn_lender_id()
	var option := _lender_hook(lender_id)
	if option.is_empty() or not _lender_is_pawn_counter(lender_id):
		_show_message("Pawn counter is not available.")
		_refresh()
		return false
	selected_lender_hook_id = lender_id
	selected_lender_hook_label = str(option.get("display_name", lender_id))
	_open_run_inventory_popup("pawn_counter", lender_id)
	_refresh()
	return true


func _pawn_counter_pawn_item(lender_id: String, item_id: String) -> void:
	_refresh_run_action_service()
	var resolved := run_action_service.pawn_inventory_item(item_id, lender_id)
	if not bool(resolved.get("ok", false)):
		_show_message(str(resolved.get("message", "Could not pawn that item.")))
		_open_pawn_counter_after_input_guard(lender_id)
		return
	var result: Dictionary = resolved.get("result", {}) if typeof(resolved.get("result", {})) == TYPE_DICTIONARY else {}
	status_hud.sync_presented_bankroll_to_actual()
	last_hook_result = result.duplicate(true)
	_start_conclusion_animation(result, _conclusion_animation_source_rect("lender:%s" % lender_id))
	_show_message(str(result.get("message", "Pawn ticket opened.")))
	_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	if _apply_post_action_environment_interrupt("lender"):
		if _run_inventory_popup_is_visible():
			_render_run_inventory_popup_contents()
		_refresh()
		return
	_open_pawn_counter_after_input_guard(lender_id)


func _pawn_counter_redeem_ticket(lender_id: String, debt_id: String) -> void:
	if run_state == null:
		return
	var result := run_state.repay_debt(debt_id)
	if not bool(result.get("ok", false)):
		_show_message(str(result.get("message", "Could not redeem that ticket.")))
		_open_pawn_counter_after_input_guard(lender_id)
		return
	status_hud.sync_presented_bankroll_to_actual()
	_show_message(str(result.get("message", "Ticket redeemed.")))
	_autosave_foundation_run("Autosaved.")
	_open_pawn_counter_after_input_guard(lender_id)


func use_game_environment_hook(game_id: String, hook_id: String, action_id: String = "", keep_game_open: bool = false) -> bool:
	if run_state == null or library == null:
		return false
	var recovery_game := _game_module_for_id(game_id)
	var ticket_redemption := recovery_game != null and recovery_game.environment_hook_is_recovery(hook_id, action_id)
	if input_policy.guard_player_input_route(ticket_redemption, "game_hook:%s:%s" % [game_id, hook_id]):
		return false
	var game := _game_module_for_id(game_id)
	if game == null:
		_show_message("That game contact is not available.")
		_refresh()
		return false
	var resolved_action_id := action_id
	if resolved_action_id.is_empty():
		resolved_action_id = _game_environment_hook_action_id(game, hook_id)
	if resolved_action_id.is_empty():
		_show_message("That contact has nothing to do right now.")
		_refresh()
		return false
	var boundary_rollback_run := run_state.capture_runtime_rollback()
	var rng := run_state.create_rng()
	var command := game.environment_action_command(hook_id, resolved_action_id, run_state, run_state.current_environment, rng)
	if command.is_empty() or not bool(command.get("handled", false)):
		_show_message("That contact is not usable right now.")
		_refresh()
		return false
	var result: Dictionary = command.get("result", {})
	if result.is_empty():
		_show_message(str(command.get("message", "Nothing happens.")))
		_refresh()
		return true
	if bool(result.get("ok", false)):
		if not _advance_environment_turns_checked(1):
			run_state.restore_runtime_rollback(boundary_rollback_run)
			_refresh_runtime_environment_views()
			return false
		GameModule.apply_result(run_state, result, rng)
		_enqueue_game_hook_followup_dialogue(result, game_id, hook_id)
		game_audio.play_result_drink_audio_cue(result)
		_advance_alcohol_absorption()
	last_hook_result = result.duplicate(true)
	last_game_result = {}
	last_item_result = {}
	if not keep_game_open:
		_set_current_screen(SCREEN_RESULT)
	_show_message(str(result.get("message", "")))
	_autosave_foundation_run("Autosaved.")
	if bool(result.get("ok", false)) and _apply_post_action_environment_interrupt("game_hook"):
		_refresh()
		return true
	_refresh()
	return true


func _enqueue_game_hook_followup_dialogue(result: Dictionary, game_id: String, hook_id: String) -> bool:
	if run_state == null or library == null or not bool(result.get("ok", false)):
		return false
	var request := JsonCoerceScript._copy_dict(result.get("followup_dialogue", {}))
	var dialogue_id := str(request.get("dialogue_id", "")).strip_edges()
	var event_id := str(request.get("event_id", "")).strip_edges()
	if dialogue_id.is_empty() or event_id.is_empty() or not run_state.pending_talk_event(event_id).is_empty():
		return false
	var dialogue := library.dialogue(dialogue_id)
	if dialogue.is_empty():
		return false
	var speaker := JsonCoerceScript._copy_dict(dialogue.get("speaker", {}))
	var speaker_override := JsonCoerceScript._copy_dict(request.get("speaker", {}))
	for override_key in speaker_override.keys():
		speaker[override_key] = speaker_override[override_key]
	speaker = _resolve_character_speaker(_normalized_talk_speaker(speaker), event_id, str(speaker.get("voice_line_key", "")))
	var source_object_id := str(request.get("source_object_id", "")).strip_edges()
	var context := {
		"trigger": "game_hook_followup",
		"type": "dialogue",
		"dialogue_id": dialogue_id,
		"source": "game_hook:%s:%s" % [game_id, hook_id],
		"source_object_id": source_object_id,
		"environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment),
	}
	var start_node := str(request.get("start_node", dialogue.get("start", ""))).strip_edges()
	return run_state.enqueue_dialogue(dialogue_id, event_id, speaker, start_node, "game_hook_followup", context)


func _autosave_foundation_run(status_text: String = "Autosaved.", force: bool = false) -> bool:
	var readiness := _prepare_run_save_request(status_text, force)
	if readiness != OK:
		return readiness == ERR_BUSY and not force
	if not force:
		_queue_pending_autosave(status_text, 1)
		return true
	_mark_autosave_dirty()
	return _write_foundation_run_save(status_text, true)


func _prepare_run_save_request(status_text: String, force: bool) -> Error:
	if _crt_practice_active():
		return ERR_UNAVAILABLE
	if run_state == null:
		return ERR_UNAVAILABLE
	if run_state.is_terminal() and not _settle_terminal_meta_outcome(run_state):
		return ERR_UNAVAILABLE
	if _is_meta_session():
		return ERR_UNAVAILABLE
	if dev_game_test_mode:
		save_status_message = "Practice sessions are not autosaved."
		return ERR_UNAVAILABLE
	if current_game != null and not current_game.foundation_save_ready(run_state, run_state.current_environment):
		_mark_autosave_dirty()
		save_status_message = PlayerTextScript.support_message("Save waits for the live machine to settle.") if force else status_text
		return ERR_BUSY
	_prepare_foundation_run_save()
	if run_state.is_terminal() and not _settle_terminal_meta_outcome(run_state):
		return ERR_UNAVAILABLE
	return OK


func _prepare_foundation_run_save() -> void:
	if current_game != null and run_state != null and not run_state.current_environment.is_empty():
		var checkpoint_ui_state: Dictionary = {}
		if current_game.checkpoint_surface_ui_state_for_save_requires_ui_state():
			checkpoint_ui_state = _current_game_surface_ui_state()
		current_game.checkpoint_surface_ui_state_for_save(checkpoint_ui_state, run_state, run_state.current_environment)
	if run_state != null:
		run_state.surface_clock_checkpoint_msec = maxi(run_state.surface_clock_checkpoint_msec, _current_game_surface_input_time_msec())
	_evaluate_run_terminal_state()
	if procedural_music_player != null:
		run_state.remember_music_tempo_state(procedural_music_player.adaptive_tempo_save_state())
		run_state.remember_music_choreography_state(procedural_music_player.music_choreography_save_state())


func _write_foundation_run_save(status_text: String = "Autosaved.", synchronous: bool = false) -> bool:
	if _crt_practice_active():
		return false
	if run_state == null:
		return false
	if save_service == null:
		save_status_message = "Autosave unavailable."
		return false
	if _room_publication_save_blocked():
		if synchronous:
			save_status_message = PlayerTextScript.support_message("Room check pending; existing save retained.")
		return false
	if synchronous and save_service.async_save_in_flight():
		var pending_error := save_service.wait_for_async_save()
		if pending_error != OK:
			save_service.last_async_failure_outcome = save_service.last_save_outcome.duplicate(true)
			save_service.last_async_failure_outcome["drained_for"] = "foundation_explicit_save"
			_record_autosave_failure(pending_error, "async_wait_failed", autosave_inflight_generation)
			autosave_inflight_generation = 0
	var requested_generation := autosave_dirty_generation
	var error := save_service.save_run(run_state, autosave_slot_id) if synchronous else save_service.begin_save_run(run_state, autosave_slot_id)
	if error == OK:
		var warning_cleared := synchronous and autosave_warning_active
		if synchronous:
			autosave_completed_generation = maxi(autosave_completed_generation, requested_generation)
			autosave_inflight_generation = 0
			autosave_loadable_available = true
			_clear_autosave_failure_state()
		else:
			autosave_inflight_generation = requested_generation
		pending_autosave = autosave_dirty_generation > requested_generation
		pending_autosave_status_text = "Autosaved."
		pending_autosave_after_frame = Engine.get_process_frames() + 1 if pending_autosave else -1
		if not pending_autosave:
			pending_autosave_not_before_msec = 0
			pending_autosave_first_queued_msec = 0
		save_status_message = status_text if synchronous else "Autosave writing."
		if save_status_label != null:
			save_status_label.text = status_hud.save_status_text()
		if warning_cleared:
			_publish_autosave_warning_hud()
		if current_screen == SCREEN_START:
			main_menu.refresh_start_screen()
		return true
	if error == ERR_BUSY:
		_record_autosave_failure(error, "save_service_busy", requested_generation)
		return not synchronous
	_record_autosave_failure(error, "save_start_failed", requested_generation)
	return false


func _flush_pending_autosave_if_ready() -> void:
	if _crt_practice_active():
		return
	if _desktop_manual_save_generation > 0:
		_advance_desktop_manual_save()
		return
	if _web_manual_save_pending or _web_manual_save_reconciling:
		return
	if _defer_web_blackjack_autosave_for_presentation(Engine.get_process_frames()):
		return
	_poll_async_foundation_save()
	if not pending_autosave:
		return
	if _room_publication_save_blocked():
		return
	if autosave_retry_blocked:
		return
	if pending_autosave_after_frame >= 0 and Engine.get_process_frames() < pending_autosave_after_frame:
		return
	if _game_surface_autosave_blocked():
		return
	if pending_autosave_not_before_msec > 0 and Time.get_ticks_msec() < pending_autosave_not_before_msec:
		return
	_write_foundation_run_save(pending_autosave_status_text)


func _note_web_blackjack_presentation_work() -> void:
	if OS.has_feature("web") and OS.has_feature("nothreads") \
			and current_screen == SCREEN_GAME and current_game != null and current_game.get_id() == "blackjack":
		_web_blackjack_presentation_work_frame = Engine.get_process_frames()


func _defer_web_blackjack_autosave_for_presentation(frame: int) -> bool:
	if _web_blackjack_presentation_work_frame < 0 \
			or frame > _web_blackjack_presentation_work_frame + 1 \
			or _web_blackjack_autosave_waited_frames >= WEB_BLACKJACK_AUTOSAVE_PRESENTATION_WAIT_FRAMES:
		_web_blackjack_autosave_waited_frames = 0
		return false
	_web_blackjack_autosave_waited_frames += 1
	return true


func _poll_async_foundation_save() -> void:
	if _crt_practice_active():
		return
	if save_service == null or not save_service.async_save_in_flight():
		return
	var result := save_service.poll_async_save()
	if not bool(result.get("completed", false)):
		return
	var warning_cleared := false
	if int(result.get("error", FAILED)) == OK:
		warning_cleared = autosave_warning_active
		autosave_completed_generation = maxi(autosave_completed_generation, autosave_inflight_generation)
		autosave_inflight_generation = 0
		autosave_loadable_available = true
		_clear_autosave_failure_state()
		pending_autosave = autosave_dirty_generation > autosave_completed_generation
		if pending_autosave:
			pending_autosave_after_frame = Engine.get_process_frames() + 1
		else:
			save_status_message = "Autosaved."
			pending_autosave_not_before_msec = 0
			pending_autosave_first_queued_msec = 0
	else:
		var failed_generation := autosave_inflight_generation
		var result_error: Error = int(result.get("error", FAILED))
		autosave_inflight_generation = 0
		if failed_generation == autosave_dirty_generation and _terminal_checkpoint_uses_web_phases():
			run_state.narrative_flags.erase(TERMINAL_RESUME_CHECKPOINT_FLAG)
		_record_autosave_failure(
			result_error,
			str(result.get("error_code", "async_save_failed")),
			failed_generation
		)
	if save_status_label != null:
		save_status_label.text = status_hud.save_status_text()

	if warning_cleared:
		_publish_autosave_warning_hud()


func _queue_environment_runtime_autosave() -> void:
	_queue_pending_autosave(
		"Autosaved.",
		1,
		ENVIRONMENT_RUNTIME_AUTOSAVE_DEBOUNCE_MSEC,
		ENVIRONMENT_RUNTIME_AUTOSAVE_MAX_DEFER_MSEC
	)


func _queue_pending_autosave(status_text: String, defer_frames: int, debounce_override_msec: int = -1, max_defer_override_msec: int = -1) -> void:
	if _crt_practice_active():
		return
	var now_msec := Time.get_ticks_msec()
	if not pending_autosave or pending_autosave_first_queued_msec <= 0:
		pending_autosave_first_queued_msec = now_msec
	_mark_autosave_dirty()
	pending_autosave = true
	pending_autosave_status_text = status_text
	pending_autosave_after_frame = maxi(pending_autosave_after_frame, Engine.get_process_frames() + maxi(0, defer_frames))
	var debounce_msec := debounce_override_msec if debounce_override_msec >= 0 else AUTOSAVE_GAME_INTERACTION_DEBOUNCE_MSEC if current_screen == SCREEN_GAME else AUTOSAVE_INTERACTION_DEBOUNCE_MSEC
	var max_defer_msec := max_defer_override_msec if max_defer_override_msec >= 0 else AUTOSAVE_MAX_DEFER_MSEC
	var max_deadline_msec := pending_autosave_first_queued_msec + max_defer_msec
	pending_autosave_not_before_msec = mini(now_msec + debounce_msec, max_deadline_msec)
	save_status_message = "Autosave pending."
	if save_status_label != null:
		save_status_label.text = status_hud.save_status_text()


func _mark_autosave_dirty() -> void:
	autosave_dirty_generation += 1
	if autosave_dirty_generation > autosave_failure_generation:
		_clear_autosave_failure_state(false)


func _record_autosave_failure(error: Error, error_code: String, failed_generation: int) -> void:
	var warning_was_active := autosave_warning_active
	autosave_warning_active = true
	var generation := maxi(0, failed_generation)
	if generation <= 0:
		generation = autosave_dirty_generation
	if generation != autosave_failure_generation:
		autosave_failure_count = 0
	autosave_failure_generation = generation
	autosave_failure_count += 1
	autosave_last_error = error
	autosave_last_error_code = error_code
	pending_autosave = true
	var transient := _autosave_error_is_transient(error)
	var newer_dirty_generation := autosave_dirty_generation > generation
	if transient and autosave_failure_count <= AUTOSAVE_TRANSIENT_RETRY_LIMIT:
		var delay_msec := _autosave_retry_delay_msec(autosave_failure_count)
		autosave_retry_blocked = false
		pending_autosave_after_frame = Engine.get_process_frames() + 1
		pending_autosave_not_before_msec = Time.get_ticks_msec() + delay_msec
		save_status_message = "Autosave retry scheduled in %.1f seconds." % (float(delay_msec) / 1000.0)
	elif newer_dirty_generation:
		autosave_retry_blocked = false
		pending_autosave_after_frame = Engine.get_process_frames() + 1
		save_status_message = "Earlier autosave failed. Newer changes remain queued."
	else:
		autosave_retry_blocked = true
		pending_autosave_after_frame = -1
		pending_autosave_not_before_msec = 0
		save_status_message = "Autosave failed. Retry from Run Menu or after another action."

	if autosave_retry_blocked and not autosave_blocked_notice_shown:
		autosave_blocked_notice_shown = true
		var notice_text := "Not saving - open Run Menu to retry."
		_show_message(notice_text)
		if structured_hud != null:
			structured_hud.show_save_warning_notice(notice_text)
	if not warning_was_active:
		_publish_autosave_warning_hud()


func _autosave_save_failed() -> bool:
	return autosave_warning_active or autosave_retry_blocked or autosave_last_error != OK


func _publish_autosave_warning_hud() -> void:
	if structured_hud == null or run_state == null:
		return
	structured_hud.render_save_status(
		FoundationHudViewModelScript.save_status_icon(_autosave_save_failed(), status_hud.save_status_text()),
		_autosave_save_failed()
	)


func _autosave_error_is_transient(error: Error) -> bool:
	return error == ERR_BUSY or error == ERR_TIMEOUT


func _autosave_retry_delay_msec(failure_count: int) -> int:
	var exponent := mini(maxi(0, failure_count - 1), 20)
	return mini(AUTOSAVE_RETRY_BASE_MSEC * (1 << exponent), AUTOSAVE_RETRY_MAX_MSEC)


func _clear_autosave_failure_state(clear_warning: bool = true) -> void:
	if clear_warning:
		autosave_warning_active = false
		autosave_blocked_notice_shown = false
		if structured_hud != null:
			structured_hud.hide_save_warning_notice()
	autosave_failure_generation = 0
	autosave_failure_count = 0
	autosave_last_error = OK
	autosave_last_error_code = ""
	autosave_retry_blocked = false


func _should_defer_autosave_for_game_surface() -> bool:
	return current_screen == SCREEN_GAME and current_game != null and not _run_menu_is_visible()


func _game_surface_autosave_blocked() -> bool:
	if not _should_defer_autosave_for_game_surface():
		return false
	if game_surface_canvas == null:
		return false
	return game_surface_canvas.surface_transition_animation_active()


func load_foundation_run() -> bool:
	return _load_foundation_run_from_slot(true)


func _load_foundation_run_from_slot(return_to_start_on_missing: bool, player_request: bool = false) -> bool:
	if _player_continue_staged or _crt_practice_active():
		return false
	if _desktop_manual_save_generation > 0 or _web_manual_save_pending:
		return false
	if run_state != null and run_state.is_terminal() and not _settle_terminal_meta_outcome(run_state):
		_show_message(save_status_message)
		return false
	if not script_loader.ensure_run_ui_built():
		return false
	if save_service == null:
		save_status_message = "Save service unavailable."
		_show_message("Save service unavailable.")
		status_hud.refresh_run_menu()
		return false
	_ensure_full_content_library_loaded()
	script_loader.settle_script_prewarm_before_runtime()
	if player_request and current_screen == SCREEN_START and _should_stage_player_continue():
		_stage_player_continue(return_to_start_on_missing)
		return true
	if player_request and current_screen == SCREEN_START and not OS.has_feature("web"):
		if _start_player_room_worker(save_service.load_run.bind(autosave_slot_id), _apply_loaded_foundation_run.bind(return_to_start_on_missing, true)):
			if start_status_label != null:
				start_status_label.text = "Loading the saved run..."
			return true
	var loaded: Variant = save_service.load_run(autosave_slot_id)
	return _apply_loaded_foundation_run(loaded, return_to_start_on_missing, player_request and current_screen == SCREEN_START)


func _should_stage_player_continue() -> bool:
	return OS.has_feature("web") and OS.has_feature("nothreads")


func _stage_player_continue(return_to_start_on_missing: bool) -> void:
	var frame_boundary := get_tree().process_frame
	var service := save_service
	var slot_id := autosave_slot_id
	_player_continue_staged = true
	if start_status_label != null:
		start_status_label.text = "Loading the saved run..."
	await frame_boundary
	if not _player_continue_staged:
		return
	var loaded: Variant = await service.load_run_in_steps(slot_id, frame_boundary)
	if loaded is RunState and not loaded.is_terminal():
		for game_id in JsonCoerceScript._raw_string_array(loaded.current_environment.get("game_ids", [])):
			if not _player_continue_staged or _exit_after_staged_continue:
				break
			await GameModuleRegistryScript.prepare_room_source_in_steps(library.game(game_id), frame_boundary, loaded.current_environment)
	await frame_boundary
	if not _finish_staged_continue():
		return
	if service == save_service and slot_id == autosave_slot_id and current_screen == SCREEN_START:
		_apply_loaded_foundation_run(loaded, return_to_start_on_missing, true)


func _stage_continue_room_catalog(restoring_run: RunState, finalize_scenario: bool) -> void:
	_player_continue_staged = true
	var frame_boundary := get_tree().process_frame
	await frame_boundary
	var finalized: Dictionary = {}
	if finalize_scenario and not _exit_after_staged_continue:
		var layout_context := JsonCoerceScript._copy_dict(restoring_run.current_environment.get("scenario_layout_context", {}))
		finalized = await restoring_run.finalize_installed_scenario_in_steps(library, layout_context, frame_boundary)
		await frame_boundary
	var sources_ready := false
	if _player_continue_staged and not _exit_after_staged_continue:
		run_state = restoring_run
		sources_ready = _prepare_room_presentation_sources(finalized) and _prepare_room_presentation_game_sources()
		run_state = null
	if sources_ready:
		await frame_boundary
		if _player_continue_staged and not _exit_after_staged_continue:
			run_state = restoring_run
			_publish_room_presentation_catalog()
			run_state = null
	await frame_boundary
	if _finish_staged_continue():
		run_state = restoring_run


func _finish_staged_continue() -> bool:
	if not _player_continue_staged:
		return false
	_player_continue_staged = false
	if _exit_after_staged_continue:
		_exit_after_staged_continue = false
		_player_start_presentation_stage = -1
		_player_start_finished = Callable()
		exit_game.call_deferred()
		return false
	return true


func _apply_loaded_foundation_run(loaded: Variant, return_to_start_on_missing: bool, staged: bool) -> bool:
	if staged and start_status_label != null:
		start_status_label.text = ""
	var load_result := save_service.last_load_result()
	if loaded == null:
		var found_corrupt_save := bool(load_result.get("primary_exists", false)) or bool(load_result.get("backup_exists", false))
		autosave_loadable_available = false
		save_status_message = "Saved run is corrupt." if found_corrupt_save else "No saved run is available."
		_show_message("Saved run is corrupt and no backup could be loaded." if found_corrupt_save else "No saved run found.")
		if return_to_start_on_missing:
			_set_current_screen(SCREEN_START)
			main_menu.refresh_start_screen()
			if run_state != null:
				_refresh()
		else:
			status_hud.refresh_run_menu()
		return false
	_reset_game_surface_runtime_state()
	pending_all_in_result_terminal_check = false
	pending_autosave = false
	pending_autosave_status_text = "Autosaved."
	pending_autosave_after_frame = -1
	pending_autosave_not_before_msec = 0
	pending_autosave_first_queued_msec = 0
	environment_clock_fractional_minutes = 0.0
	run_item_icon_texture_cache.clear()
	environment_runtime_state_key_cache.clear()
	environment_runtime_active_keys_scratch.clear()
	environment_runtime_scheduler.clear()
	if not loaded.narrative_flags.has("scratch_run_token"):
		loaded.narrative_flags["scratch_run_token"] = "legacy-%s" % str(loaded.seed_text + "/" + autosave_slot_id).sha256_text()
	if meta_collection_service != null:
		var cargo_changed := MetaCollectionService.ContainerCarry.reconcile(meta_collection_service, loaded)
		if MetaCollectionService.TicketCollection.reconcile_loans(meta_collection_service.ticket_shelf(), loaded) or cargo_changed:
			if meta_collection_service.save() != OK:
				meta_collection_service.load()
				_show_message("Could not reserve the packed tickets. Retry loading the run.")
				return false
	run_state = loaded
	_manual_save_error = ""
	environment_clock_epoch_offset_msec = 0
	if meta_collection_service != null:
		MetaCollectionService.TicketCollection.remove_returned_copies(meta_collection_service.ticket_shelf(), run_state)
	MetaCollectionService.TicketCollection.Trade.register_surviving_copies(run_state)
	var saved_line := str(loaded.current_environment.get("game_states", {}).get("scratch_tickets", {}).get("line", ""))
	var loaded_terminal := run_state.is_terminal()
	var recovered_broken_environment := false
	var broken_environment_requires_map := false
	if not loaded_terminal:
		recovered_broken_environment = not _environment_is_playable(run_state)
		broken_environment_requires_map = recovered_broken_environment and not _recover_unplayable_environment()
	if loaded_terminal or broken_environment_requires_map:
		current_game = null
	else:
		_set_active_game_binding()
	if not staged or loaded_terminal or broken_environment_requires_map:
		status_hud.bind_run_state_presentation_signals()
	coach_guidance.configure_coach_for_run()
	status_hud.sync_presented_bankroll_to_actual()
	dev_game_test_mode = false
	dev_environment_test_mode = false
	_refresh_run_action_service()
	current_game = null
	_clear_recent_result_feedback()
	last_game_result = _saved_scenario_action_feedback_from_story_log(run_state.story_log)
	if last_game_result.is_empty():
		last_game_result = _saved_world_sequence_feedback_from_story_log(run_state.story_log)
	if last_game_result.is_empty():
		last_game_result = _saved_players_card_comp_feedback_from_story_log(run_state.story_log)
	if last_game_result.is_empty():
		last_game_result = _game_result_from_story_log(run_state.story_log)
	last_item_result = {}
	last_hook_result = {}
	pending_post_purchase_affinity_result = {}
	if item_found_popup != null:
		item_found_popup.clear_all()
	input_policy.clear_input_guard_modal_state()
	_clear_room_selections()
	clear_interaction_focus(false, not staged)
	var loaded_from_backup := str(load_result.get("outcome", "")) == SaveService.LOAD_OUTCOME_BACKUP
	autosave_loadable_available = true
	if loaded_terminal:
		save_status_message = "Loaded completed backup." if loaded_from_backup else "Loaded completed run."
	else:
		save_status_message = "Loaded backup save." if loaded_from_backup else "Loaded run."
	if procedural_music_player != null:
		procedural_music_player.sync_authored_arrangement_state(run_state.music_arrangement_state)
		procedural_music_player.sync_adaptive_tempo_state(run_state.music_tempo_state)
		procedural_music_player.sync_music_choreography_state(run_state.music_choreography_state)
	if loaded_terminal:
		run_report_model = {}
		run_report_model_key = ""
		if run_state.run_status == RunState.RUN_STATUS_ENDED:
			_persist_victory_bag_claim("", true)
			_persist_victory_container_claim("", true)
			_route_ended_run_if_needed({}, true)
		else:
			_route_failed_run_if_needed({}, true)
		return true
	run_state.reconcile_current_environment_object_manifest()
	run_state.current_environment["layout"] = EnvironmentInstance.ensure_generated_layout(run_state.current_environment, library)
	if not broken_environment_requires_map:
		_queue_room_publication_check()
	_set_current_screen(SCREEN_TRAVEL if broken_environment_requires_map else SCREEN_ENVIRONMENT)
	if broken_environment_requires_map:
		saved_line = ""
	if broken_environment_requires_map:
		_show_message("That saved room was incomplete. Choose a safe destination on the map.")
	else:
		_show_message("Recovered an incomplete saved room: %s." % str(run_state.current_environment.get("display_name", "Environment")) if recovered_broken_environment else "%s: %s." % ["Recovered run from backup" if loaded_from_backup else "Run loaded", str(run_state.current_environment.get("display_name", "Environment"))])
	if recovered_broken_environment and not broken_environment_requires_map:
		_autosave_foundation_run("Recovered room autosaved.")
	if broken_environment_requires_map:
		if _room_recovery_map_has_route() and open_world_map(true):
			return true
		_return_to_preserved_save_menu("That saved room has no usable map route. Your previous save was kept unchanged.")
		return false
	if environment_canvas != null:
		environment_canvas.settle_person_transits()
		if staged:
			environment_canvas.set_selected_object("", true)
	_begin_travel_presentation(run_state.travel_journey_receipt, true)
	if staged and not travel_presentation_active:
		if start_status_label != null:
			start_status_label.text = "Restoring the room..."
		_player_start_finished = _complete_loaded_foundation_presentation.bind(saved_line)
		_player_start_presentation_stage = 0
		return true
	if staged:
		status_hud.bind_run_state_presentation_signals()
	_refresh()
	return _complete_loaded_foundation_presentation(true, saved_line)


func _complete_loaded_foundation_presentation(_accepted: bool, saved_line: String = "") -> bool:
	_restore_loaded_surface_clock_epoch()
	script_loader.queue_current_room_game_scripts()
	var machine: Dictionary = run_state.current_environment.get("game_states", {}).get("scratch_tickets", {})
	if saved_line in ["front", "behind", "checkout"] and not machine.is_empty() and current_screen == SCREEN_ENVIRONMENT:
		machine["line"] = saved_line
		if enter_game("scratch_tickets"):
			return true
		machine["line"] = ""
	if run_state.grand_casino_duel_active(run_state.current_environment):
		if _enter_grand_casino_duel_surface():
			return true
	if bool(run_state.narrative_flags.get("grand_casino_showdown_active", false)) and not run_state.is_terminal():
		var event_id := RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
		if not _eligible_event_option(event_id).is_empty():
			return _activate_event_object(event_id)
	if _show_next_pending_triggered_event():
		_refresh()
	return true


func open_run_menu() -> void:
	if run_menu_overlay == null or current_screen == SCREEN_START:
		return
	if game_exit_settle_active:
		_show_message("Leaving...")
		return
	if input_policy.guard_blocking_decision_or_transition():
		return
	if input_policy.world_map_overlay_is_visible() or _run_inventory_popup_is_visible() or _run_journal_popup_is_visible():
		_show_message(input_policy.blocking_modal_message())
		input_policy.refresh_modal_contract_owner()
		return
	game_audio.stop_surface_feature_music()
	status_hud.refresh_run_menu()
	run_menu_overlay.visible = true
	run_menu_overlay.move_to_front()
	scene_overlays.layout_run_menu_panel()
	call_deferred("_settle_run_menu_panel_layout")
	if modal_focus_scope != null:
		modal_focus_scope.call("push_scope", run_menu_overlay, run_menu_resume_button)
	coach_guidance.sync_coach_focus_visibility()
	_refresh_talk_dock()


func close_run_menu() -> void:
	if _desktop_manual_save_generation > 0 or _web_manual_save_pending:
		return
	status_hud.hide_run_menu()
	coach_guidance.sync_coach_focus_visibility()
	_refresh()


func _family_loan_menu_repayment_status() -> Dictionary:
	if run_state == null or run_state.is_terminal():
		return {}
	if not JsonCoerceScript._string_array(run_state.current_environment.get("lender_hooks", [])).has("brother_in_law"):
		return {}
	return run_state.lender_repayment_status("brother_in_law")


func repay_family_loan_from_menu() -> void:
	if _web_manual_save_pending:
		return
	if not _run_menu_is_visible():
		return
	var status := _family_loan_menu_repayment_status()
	if not bool(status.get("available", false)) or not bool(status.get("enabled", false)):
		status_hud.refresh_run_menu()
		return
	close_run_menu()
	repay_lender_debt("brother_in_law")


func save_run_from_menu() -> void:
	if _crt_practice_active() or _desktop_manual_save_generation > 0:
		return
	if _web_manual_save_pending:
		_cancel_web_manual_save_wait()
		return
	if _web_manual_save_reconciling:
		_manual_save_error = "Previous Save is not confirmed. Wait for storage to settle before retrying."
		save_status_message = _manual_save_error
		status_hud.refresh_run_menu()
		return
	_manual_save_error = ""
	if run_state == null:
		save_status_message = "No active run to save."
		_manual_save_error = "Not saved. " + save_status_message
		_show_message("No active run to save.")
		status_hud.refresh_run_menu()
		return
	var web_save := is_inside_tree() and OS.has_feature("web")
	if is_inside_tree():
		if _prepare_run_save_request("Saving to Resume Slot...", true) != OK:
			_show_manual_save_failure()
			return
		_mark_autosave_dirty()
		if not web_save:
			_desktop_manual_save_generation = autosave_dirty_generation
			_desktop_manual_save_after_frame = Engine.get_process_frames() + 1
			status_hud.refresh_run_menu()
			return
	elif not _autosave_foundation_run("Saved to Resume Slot.", true):
		_show_manual_save_failure()
		return
	if web_save:
		var saved_run := run_state
		var saved_slot := autosave_slot_id
		var saved_dirty_generation := autosave_dirty_generation
		_web_manual_save_pending = true
		_web_manual_save_writing = true
		_web_manual_save_slow = false
		status_hud.refresh_run_menu()
		var write_result := await _await_web_manual_save_write(saved_run, saved_slot, saved_dirty_generation)
		_web_manual_save_writing = false
		if write_result != OK:
			_web_manual_save_pending = false
			if is_inside_tree():
				if write_result == ERR_SKIP:
					save_status_message = "Save was interrupted. Choose Save to retry."
				_show_manual_save_failure()
			return
		var saved_digest := save_service.begin_web_manual_durability_fence(saved_slot)
		if saved_digest.is_empty():
			_web_manual_save_pending = false
			_manual_save_error = "Could not confirm this save. Keep this tab open and choose Save to retry."
			save_status_message = _manual_save_error
			status_hud.refresh_run_menu()
			_show_message(save_status_message)
			return
		var saved_generation := "%s:%s:%s:%s" % [saved_slot, str(saved_run.get_instance_id()),
			str(saved_dirty_generation), saved_digest]
		status_hud.refresh_run_menu()
		if _web_save_durability_bridge == null:
			_web_save_durability_bridge = WebSaveDurabilityBridgeScript.new()
		var result: Dictionary = _web_save_durability_bridge.begin(saved_generation)
		while bool(result.get("pending", false)):
			await get_tree().process_frame
			if not is_inside_tree():
				_web_save_durability_bridge.cancel()
				save_service.end_web_manual_durability_fence()
				_web_manual_save_pending = false
				_web_manual_save_slow = false
				return
			result = _web_save_durability_bridge.poll()
			if bool(result.get("cancelled", false)) and not _web_manual_save_reconciling:
				_web_manual_save_pending = false
				_web_manual_save_reconciling = true
				_manual_save_error = "Save not confirmed. Storage is still finishing; retry when it settles."
				save_status_message = _manual_save_error
				status_hud.refresh_run_menu()
			if bool(result.get("pending", false)) and bool(result.get("slow", false)) \
					and not _web_manual_save_slow and not _web_manual_save_reconciling:
				_web_manual_save_slow = true
				status_hud.refresh_run_menu()
		var fenced_bytes_unchanged := save_service.web_manual_durability_fence_matches(saved_slot, saved_digest)
		save_service.end_web_manual_durability_fence()
		_web_manual_save_pending = false
		_web_manual_save_slow = false
		_web_manual_save_reconciling = false
		if bool(result.get("cancelled", false)):
			_manual_save_error = "Save not confirmed. Storage settled; choose Save to retry."
			save_status_message = _manual_save_error
			status_hud.refresh_run_menu()
			return
		if run_state != saved_run or autosave_slot_id != saved_slot \
				or autosave_dirty_generation != saved_dirty_generation \
				or (bool(result.get("ok", false)) \
					and (str(result.get("generation", "")) != saved_generation or not fenced_bytes_unchanged)):
			_manual_save_error = "Save was interrupted. Choose Save to retry."
			save_status_message = _manual_save_error
			status_hud.refresh_run_menu()
			return
		if not bool(result.get("ok", false)):
			_manual_save_error = "Could not finish saving. Keep this tab open and choose Save to retry."
			save_status_message = _manual_save_error
			status_hud.refresh_run_menu()
			_show_message(save_status_message)
			_refresh()
			return
		save_status_message = "Saved to Resume Slot."
	input_policy.clear_input_guard_modal_state()
	_refresh()


func _advance_desktop_manual_save() -> void:
	if Engine.get_process_frames() < _desktop_manual_save_after_frame:
		return
	var error := _advance_explicit_save_write(_desktop_manual_save_generation)
	if error != ERR_BUSY:
		_finish_desktop_manual_save(error == OK)


func _await_web_manual_save_write(saved_run: RunState, saved_slot: String, generation: int) -> Error:
	var tree := get_tree()
	while is_inside_tree():
		await tree.process_frame
		if not is_inside_tree() or run_state != saved_run or autosave_slot_id != saved_slot or autosave_dirty_generation != generation:
			return ERR_SKIP
		var error := _advance_explicit_save_write(generation)
		if error != ERR_BUSY:
			return error
	return ERR_SKIP


func _advance_explicit_save_write(generation: int) -> Error:
	_poll_async_foundation_save()
	if autosave_completed_generation >= generation:
		return OK
	if autosave_failure_generation >= generation:
		return FAILED
	if save_service != null and save_service.async_save_in_flight():
		return ERR_BUSY
	if _room_publication_save_blocked():
		save_status_message = PlayerTextScript.support_message("Room check pending; existing save retained.")
		return ERR_UNAVAILABLE
	return ERR_BUSY if _write_foundation_run_save() else FAILED


func _finish_desktop_manual_save(saved: bool) -> void:
	_desktop_manual_save_generation = 0
	_desktop_manual_save_after_frame = 0
	if saved:
		save_status_message = "Saved to Resume Slot."
		input_policy.clear_input_guard_modal_state()
		_refresh()
	else:
		_show_manual_save_failure()
	if _exit_after_desktop_manual_save:
		_exit_after_desktop_manual_save = false
		exit_game.call_deferred()


func _show_manual_save_failure() -> void:
	_manual_save_error = "Not saved. " + save_status_message
	if current_game != null and not current_game.foundation_save_ready(run_state, run_state.current_environment):
		_manual_save_error = "Not saved. Resume, then Leave the machine and save from the floor."
	_show_message(save_status_message)
	_refresh()


func _cancel_web_manual_save_wait() -> void:
	if _web_manual_save_pending and not _web_manual_save_writing and _web_save_durability_bridge != null:
		_web_save_durability_bridge.cancel()


func load_run_from_menu() -> void:
	_load_foundation_run_from_slot(false)


func abandon_run_from_menu() -> void:
	if _crt_practice_active() or _desktop_manual_save_generation > 0:
		return
	if _web_manual_save_pending:
		return
	if run_state == null:
		_show_message("No active run to abandon.")
		status_hud.refresh_run_menu()
		return
	if run_state.run_status != RunState.RUN_STATUS_ACTIVE:
		status_hud.hide_run_menu()
		_refresh()
		return
	run_state.log_story({
		"type": "run_abandoned",
		"environment_id": str(run_state.current_environment.get("id", "")),
		"message": RunState.ABANDONED_FAILURE_MESSAGE,
	})
	run_state.fail_run(RunState.FAILURE_ABANDONED, RunState.ABANDONED_FAILURE_MESSAGE)
	save_status_message = "Run abandoned."
	status_hud.hide_run_menu()
	_route_failed_run_if_needed({"message": RunState.ABANDONED_FAILURE_MESSAGE})
	_refresh()


func _travel_to_with_lifecycle_snapshot(target_id: String, target_label: String, choice_data: Dictionary, require_immediate_result: bool, lifecycle_rollback: Dictionary, prepare_for_player: bool = false) -> Dictionary:
	var previous_rollback := prepared_travel_lifecycle_rollback
	prepared_travel_lifecycle_rollback = lifecycle_rollback
	var result := _travel_to(target_id, target_label, choice_data, require_immediate_result, prepare_for_player)
	prepared_travel_lifecycle_rollback = previous_rollback
	if not bool(result.get("ok", false)):
		ui_recovery.restore(lifecycle_rollback)
		_cancel_quoted_map_departure()
	return result


func _travel_to(target_id: String, target_label: String, choice_data: Dictionary = {}, require_immediate_result: bool = false, prepare_for_player: bool = false) -> Dictionary:
	var present_failure := not bool(choice_data.get("_caller_presents_travel_failure", false))
	if run_state == null:
		return {"ok": false, "errors": ["Travel requires an active run."]}
	if travel_transition_active or travel_presentation_active:
		if present_failure:
			_show_message("Travel is already in progress.")
			input_policy.refresh_modal_contract_owner()
		return {"ok": false, "errors": ["Travel is already in progress."]}
	script_loader.settle_script_prewarm_before_runtime()
	var perf_corner_store_timing: bool = perf_telemetry_overlay != null \
		and perf_telemetry_overlay.travel_stage_timing_enabled(target_id)
	var perf_corner_store_total_started_usec := Time.get_ticks_usec() if perf_corner_store_timing else 0
	var perf_corner_store_stage_started_usec := perf_corner_store_total_started_usec
	var perf_corner_store_stages := {}
	var caller_owns_lifecycle_rollback := not prepared_travel_lifecycle_rollback.is_empty()
	var lifecycle_rollback := prepared_travel_lifecycle_rollback if caller_owns_lifecycle_rollback else ui_recovery.capture()
	ui_recovery.protect_coach_attention(lifecycle_rollback)
	_clear_recent_result_feedback()
	if perf_corner_store_timing:
		perf_corner_store_stages["lifecycle_snapshot_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var ignored_talk_entries: Array = []
	if choice_data.is_empty():
		choice_data = _travel_choice(target_id)
	var route := JsonCoerceScript._copy_dict(choice_data.get("route", {}))
	if route.is_empty():
		route = _world_route_for_target(target_id)
	if route.is_empty():
		route = library.route(target_id) if library != null else {}
	if not bool(choice_data.get("enabled", true)):
		var disabled_reason := str(choice_data.get("disabled_reason", "Route closed. Check hours or pick another stop."))
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		if present_failure:
			_show_message(disabled_reason)
			ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [disabled_reason]}
	if _is_meta_session():
		var meta_target_id := target_id.strip_edges()
		if meta_target_id == META_LOCATION_START_RUN:
			start_meta_quick_run()
			ui_recovery.commit_coach_attention(lifecycle_rollback)
			return {"ok": true, "errors": []}
		var meta_result := _enter_meta_location(meta_target_id)
		if not bool(meta_result.get("ok", false)):
			if not caller_owns_lifecycle_rollback:
				ui_recovery.restore(lifecycle_rollback)
			return meta_result
		ui_recovery.commit_coach_attention(lifecycle_rollback)
		return meta_result
	var local_casino_room_move := bool(choice_data.get("local_casino_room", false))
	var raw_presentation_method := str(route.get("travel_method", route.get("method", ""))).strip_edges().to_lower()
	route["presentation_world_travel"] = not local_casino_room_move and not bool(choice_data.get("local_door", false)) and raw_presentation_method not in ["door", "inside", "begin"]
	if local_casino_room_move and (not run_state.is_grand_casino_environment() or _environment_archetype(target_id).is_empty()):
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		if present_failure:
			_show_message("That interior casino door is not available.")
			ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": ["That interior casino door is not available."]}
	var departure_source_id := str(run_state.current_environment.get("archetype_id", "")).strip_edges() if local_casino_room_move else run_state.current_world_node_id()
	var departure_kind := "grand_room" if local_casino_room_move else "world"
	var departure_preflight := run_state.scenario_preflight_environment_change(departure_source_id, target_id, departure_kind)
	if not bool(departure_preflight.get("ok", false)):
		var departure_errors := JsonCoerceScript._copy_array(departure_preflight.get("errors", []))
		var departure_error := str(departure_errors[0]) if not departure_errors.is_empty() else "Travel could not begin safely."
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		if present_failure:
			_show_message(departure_error)
			ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [departure_error]}
	var expected_offer_target_id := str(choice_data.get("expected_offer_target_node_id", "")).strip_edges()
	var offer_route_fare := maxi(0, int(choice_data.get("offer_route_fare", 0)))
	if not expected_offer_target_id.is_empty():
		var offer_route_status := _character_offer_destination_route_status(run_state, route, target_id, offer_route_fare)
		if expected_offer_target_id != target_id or not bool(offer_route_status.get("available", false)):
			if not caller_owns_lifecycle_rollback:
				ui_recovery.restore(lifecycle_rollback)
			return {"ok": false, "errors": ["The offered ride route is no longer available."]}
	input_policy.clear_input_guard_modal_state(prepare_for_player)
	_checkpoint_current_game_surface_ui_state()
	var previous_environment := RunState.environment_context_snapshot(run_state.current_environment)
	ignored_talk_entries = _talk_entries_abandoned_on_travel(_pending_talk_entries(), target_id)
	if world_map_overlay != null:
		world_map_overlay.visible = false
	var detached_install := prepare_for_player and (local_casino_room_move or run_state.has_world_map())
	var web_atomic_travel := require_immediate_result or _should_use_atomic_web_travel_transition()
	if web_atomic_travel or detached_install:
		travel_transition_active = true
		travel_transition_target_id = target_id
		travel_transition_target_label = target_label
		if travel_transition_overlay != null:
			travel_transition_overlay.visible = false
	else:
		_show_travel_transition(target_id, target_label, "Leaving %s..." % str(previous_environment.get("display_name", "this room")))
	_show_message("Traveling to %s..." % target_label)
	if not web_atomic_travel:
		if detached_install:
			_refresh_run_boundary()
		else:
			_refresh()
	if perf_corner_store_timing:
		perf_corner_store_stages["route_preflight_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var route_risk := {} if local_casino_room_move else run_state.travel_route_risk(route, target_id)
	var travel_run := run_state.detached_world_travel_candidate() if detached_install else run_state
	var travel_heat := travel_run.begin_travel_suspicion_decay(route, target_id)
	var force_walk := bool(choice_data.get("force_walk_fallback", false))
	var travel_method_kind := WorldMapScript.TRAVEL_METHOD_WALK if force_walk else WorldMapScript.travel_method_kind(route, str(choice_data.get("distance", route.get("distance", ""))))
	route["travel_method_kind"] = travel_method_kind
	route["travel_method"] = WorldMapScript.travel_method_label(travel_method_kind)
	if str(route.get("method", "")).strip_edges().is_empty() or force_walk:
		route["method"] = str(route.get("travel_method", ""))
	var departure_route_status := run_state.travel_route_status(route)
	if not expected_offer_target_id.is_empty():
		departure_route_status = _character_offer_destination_route_status(run_state, route, target_id, offer_route_fare)
	var travel_minutes := maxi(1, int(choice_data.get("travel_minutes", _travel_clock_minutes_for_route(route, force_walk))))
	var departed_game_clock_minutes := maxi(0, run_state.game_clock_minutes)
	route["travel_minutes"] = travel_minutes
	route["force_walk_fallback"] = force_walk
	route["departed_game_clock_minutes"] = departed_game_clock_minutes
	previous_environment["departed_game_clock_minutes"] = departed_game_clock_minutes
	travel_run.current_environment["departed_game_clock_minutes"] = departed_game_clock_minutes
	var expected_home_node_id := str(choice_data.get("expected_active_home_node_id", "")).strip_edges()
	var defer_midnight_clock := detached_install \
		and expected_home_node_id.is_empty() and expected_offer_target_id.is_empty() \
		and travel_run.game_minute_of_day() + travel_minutes >= EnvironmentHours.MINUTES_PER_DAY
	var clock_result := {} if defer_midnight_clock else travel_run.advance_game_clock_minutes(travel_minutes)
	if not defer_midnight_clock and not bool(clock_result.get("ok", false)):
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		var clock_errors := JsonCoerceScript._copy_array(clock_result.get("errors", []))
		var clock_error := str(clock_errors[0]) if not clock_errors.is_empty() else "Travel time could not advance safely."
		if present_failure:
			_show_message(clock_error)
			ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [clock_error]}
	if not expected_home_node_id.is_empty() and not _character_offer_home_matches(travel_run, expected_home_node_id):
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["Home access will not last through arrival."]}
	if not expected_offer_target_id.is_empty():
		var offer_arrival_status := _character_offer_destination_route_status(travel_run, route, target_id, offer_route_fare)
		var offer_destination_node := WorldMapScript.node_metadata_by_id(travel_run.world_map, expected_offer_target_id)
		var offer_destination := _environment_archetype(str(offer_destination_node.get("archetype_id", expected_offer_target_id)))
		if offer_destination.is_empty() or not bool(offer_arrival_status.get("available", false)) \
				or not TutorialFlowScript.environment_open_at(travel_run, offer_destination, travel_run.game_minute_of_day()):
			if not caller_owns_lifecycle_rollback:
				ui_recovery.restore(lifecycle_rollback)
			return {"ok": false, "errors": ["The offered destination will not be available on arrival."]}
	if not defer_midnight_clock:
		route["arrived_game_clock_minutes"] = maxi(departed_game_clock_minutes, travel_run.game_clock_minutes)
	if perf_corner_store_timing:
		perf_corner_store_stages["route_clock_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var finish := _finish_travel_to.bind(target_id, target_label, choice_data, route, require_immediate_result,
		lifecycle_rollback, caller_owns_lifecycle_rollback, present_failure, local_casino_room_move,
		web_atomic_travel, previous_environment, ignored_talk_entries, route_risk, travel_heat,
		travel_method_kind, departure_route_status, travel_minutes, expected_home_node_id, expected_offer_target_id,
		perf_corner_store_timing, perf_corner_store_total_started_usec, perf_corner_store_stage_started_usec, perf_corner_store_stages)
	if detached_install:
		if bool(choice_data.get("presentation_from_travel_menu", false)) and bool(route["presentation_world_travel"]):
			var target := WorldMapScript.node_metadata_by_id(run_state.world_map, target_id)
			var destination_archetype := str(target.get("archetype_id", target_id))
			_build_travel_cinematic_overlay()
			travel_cinematic_overlay.queue_departure_art({
				"effective_destination_archetype_id": destination_archetype,
				"travel_method_kind": travel_method_kind,
				"presentation_key": TravelJourneyReceiptScript.PRESENTATION_KEY if previous_environment.get("archetype_id") == "back_alley" and destination_archetype == "bar" else TravelJourneyReceiptScript.STANDARD_PRESENTATION_KEY,
				"route_risk": route_risk,
			}, _should_use_atomic_web_travel_transition())
		var offered_ride := not expected_home_node_id.is_empty() or not expected_offer_target_id.is_empty()
		var staged_clock_minutes := travel_minutes if defer_midnight_clock else 0
		if _should_use_atomic_web_travel_transition():
			if not is_instance_valid(travel_cinematic_overlay) or not travel_cinematic_overlay.departure_pending():
				_show_travel_transition(target_id, target_label, "Leaving %s..." % str(previous_environment.get("display_name", "this room")))
			_player_map_travel_staged = true
			_stage_player_map_travel(target_id, run_state, travel_run, finish, lifecycle_rollback,
				local_casino_room_move, offered_ride, route, staged_clock_minutes)
			return {"ok": true, "preparing": true}
		var trip_generator := RunGenerator.new(library)
		script_loader.publish_cached_game_module_scripts_to_generator(trip_generator)
		var prepare := _prepare_native_travel_with_modules.bind(trip_generator, travel_run, target_id,
			local_casino_room_move, route, staged_clock_minutes)
		_player_map_travel_thread = Thread.new()
		var worker_error := _player_map_travel_thread.start(prepare, Thread.PRIORITY_LOW)
		if worker_error == OK:
			_player_map_travel_completion = _complete_player_map_travel.bind(run_state, travel_run, finish, lifecycle_rollback, offered_ride, trip_generator)
			_native_travel_publish_frame = Engine.get_process_frames() + 2
			_show_travel_transition(target_id, target_label, "Leaving %s..." % str(previous_environment.get("display_name", "this room")))
			return {"ok": true, "preparing": true}
		_player_map_travel_thread = null
		var clock_failure: Dictionary = _prepare_detached_travel_clock.call(travel_run, route, staged_clock_minutes)
		if not clock_failure.is_empty():
			if not caller_owns_lifecycle_rollback:
				ui_recovery.restore(lifecycle_rollback)
			if present_failure:
				_show_message(str(clock_failure["errors"][0]))
				ui_recovery.refresh_after_rollback(lifecycle_rollback)
			return clock_failure
		var fallback := trip_generator.enter_grand_casino_room_result_with_caller_rollback(travel_run, target_id) \
			if local_casino_room_move else trip_generator.travel_environment_result_with_caller_rollback(travel_run, target_id, true)
		generator = trip_generator
		if bool(fallback.get("ok", false)):
			run_state.publish_world_travel_candidate(travel_run)
		return finish.call(fallback)
	var install_result := generator.enter_grand_casino_room_result_with_caller_rollback(run_state, target_id) \
		if local_casino_room_move else generator.travel_environment_result_with_caller_rollback(run_state, target_id, true)
	return finish.call(install_result)


func _stage_player_map_travel(target_id: String, source_run: RunState, candidate: RunState, finish: Callable,
		lifecycle_rollback: Dictionary, local_casino_room_move: bool, offered_ride: bool,
		route: Dictionary, staged_clock_minutes: int) -> void:
	var travel_generator := generator
	var frame_boundary := get_tree().process_frame
	await frame_boundary
	# Web shares one thread for decoding and room setup.
	while _player_map_travel_staged and is_inside_tree() and is_instance_valid(travel_cinematic_overlay) \
			and not travel_cinematic_overlay.poll_departure_art():
		await frame_boundary
	if not _player_map_travel_staged or not is_inside_tree():
		return
	var result := await _prepare_detached_travel_clock(candidate, route, staged_clock_minutes, frame_boundary)
	if not _player_map_travel_staged or not is_inside_tree():
		return
	if result.is_empty():
		if local_casino_room_move:
			result = await travel_generator.prepare_staged_player_grand_casino_room(candidate, target_id, frame_boundary)
		else:
			result = await travel_generator.prepare_staged_player_world_travel(candidate, target_id, frame_boundary)
	if bool(result.get("ok", false)):
		await _prewarm_travel_modules_in_steps(candidate.current_environment, frame_boundary)
	await frame_boundary
	if not _player_map_travel_staged or not is_inside_tree():
		return
	_player_map_travel_staged = false
	_pending_player_map_travel = {}
	_complete_player_map_travel(result, source_run, candidate, finish, lifecycle_rollback, offered_ride)
	if _exit_after_staged_map_travel:
		_exit_after_staged_map_travel = false
		exit_game.call_deferred()


func _travel_prewarm_module_paths(environment: Dictionary) -> Array[String]:
	var paths: Array[String] = []
	for id in JsonCoerceScript._raw_string_array(environment.get("game_ids", [])):
		var path := str(library.game(id).get("module_path", ""))
		if not path.is_empty() and not path.ends_with("_ui.gd") and not path.begins_with("res://data/runtime/") and not paths.has(path):
			paths.append(path)
	return paths


func _prepare_detached_travel_clock(candidate: RunState, route: Dictionary, minutes: int, frame_boundary: Signal = Signal()) -> Dictionary:
	if minutes <= 0:
		return {}
	var clock_result := await candidate.advance_game_clock_minutes_in_steps(minutes, frame_boundary)
	if not bool(clock_result.get("ok", false)):
		var errors := JsonCoerceScript._copy_array(clock_result.get("errors", []))
		var reason := str(errors[0]) if not errors.is_empty() else "Travel time could not advance safely."
		return {"ok": false, "clock_failed": true, "errors": [reason]}
	route["arrived_game_clock_minutes"] = maxi(int(route["departed_game_clock_minutes"]), candidate.game_clock_minutes)
	return {}


func _prepare_native_travel_with_modules(travel_generator: RunGenerator, candidate: RunState, target_id: String,
		local_move: bool, route: Dictionary, worker_clock_minutes: int) -> Dictionary:
	var clock_failure: Dictionary = _prepare_detached_travel_clock.call(candidate, route, worker_clock_minutes)
	if not clock_failure.is_empty():
		return clock_failure
	var result := travel_generator.enter_grand_casino_room_result_with_caller_rollback(candidate, target_id) if local_move \
		else travel_generator.prepare_player_world_travel(candidate, target_id)
	if not bool(result.get("ok", false)):
		return result
	var scripts := {}
	for path in _travel_prewarm_module_paths(candidate.current_environment):
		var script := ResourceLoader.load(path) as Script
		if script != null:
			scripts[path] = script
	result["prewarmed_game_scripts"] = scripts
	return result


func _prewarm_travel_modules_in_steps(environment: Dictionary, frame_boundary: Signal) -> void:
	for module_path in _travel_prewarm_module_paths(environment):
		if game_module_script_cache.has(module_path):
			continue
		var paths: Array = [module_path]
		for order: Array in WEB_CABINET_LOAD_ORDER.values():
			if order.back() == module_path:
				paths = order
				break
		for path: String in paths:
			if not ResourceLoader.has_cached(path):
				await frame_boundary
			if not is_inside_tree() or not _player_map_travel_staged:
				return
			script_loader.load_and_publish_script_prewarm_path(path, false, path == module_path)


func _finish_player_map_travel(wait: bool = false) -> void:
	if _player_map_travel_thread == null:
		return
	if not wait and Engine.get_process_frames() < _native_travel_publish_frame:
		return
	if is_instance_valid(travel_cinematic_overlay) and not travel_cinematic_overlay.poll_departure_art(wait):
		return
	if not wait and _player_map_travel_thread.is_alive():
		return
	var worker_result: Variant = _player_map_travel_thread.wait_to_finish()
	_player_map_travel_thread = null
	_pending_player_map_travel = {}
	var completion := _player_map_travel_completion
	_player_map_travel_completion = Callable()
	var install_result: Dictionary = worker_result if worker_result is Dictionary else {
		"ok": false, "errors": ["The destination preparation ended without a travel result."],
	}
	completion.call(install_result)


func _complete_player_map_travel(install_result: Dictionary, source_run: RunState, candidate: RunState, finish: Callable, lifecycle_rollback: Dictionary, offered_ride: bool, trip_generator: RunGenerator = null) -> void:
	if source_run != run_state:
		_hide_travel_transition()
		_cancel_quoted_map_departure()
		return
	if trip_generator != null:
		generator = trip_generator
	if bool(install_result.get("ok", false)):
		var scripts: Dictionary = install_result.get("prewarmed_game_scripts", {})
		for path: String in scripts:
			script_loader.cache_game_module_script(path, scripts[path])
		run_state.publish_world_travel_candidate(candidate)
	var result: Dictionary = install_result if bool(install_result.get("clock_failed", false)) else finish.call(install_result)
	if not bool(result.get("ok", false)):
		ui_recovery.restore(lifecycle_rollback)
		_cancel_quoted_map_departure()
		if offered_ride:
			_character_offer_response_error("The ride could not reach its destination safely. Nothing was spent.")
			return
	_settle_world_map_travel_confirmation(result, lifecycle_rollback)


func _finish_travel_to(install_result: Dictionary, target_id: String, target_label: String,
		choice_data: Dictionary, route: Dictionary, require_immediate_result: bool,
		lifecycle_rollback: Dictionary, caller_owns_lifecycle_rollback: bool, present_failure: bool,
		local_casino_room_move: bool, web_atomic_travel: bool, previous_environment: Dictionary,
		ignored_talk_entries: Array, route_risk: Dictionary, travel_heat: Dictionary,
		travel_method_kind: String, departure_route_status: Dictionary, travel_minutes: int,
		expected_home_node_id: String, expected_offer_target_id: String, perf_corner_store_timing: bool,
		perf_corner_store_total_started_usec: int, perf_corner_store_stage_started_usec: int,
		perf_corner_store_stages: Dictionary) -> Dictionary:
	if local_casino_room_move:
		if not bool(install_result.get("ok", false)):
			if not caller_owns_lifecycle_rollback:
				ui_recovery.restore(lifecycle_rollback)
			var room_errors := JsonCoerceScript._copy_array(install_result.get("errors", []))
			var room_error := str(room_errors[0]) if not room_errors.is_empty() else "The interior casino room could not be prepared."
			if present_failure:
				_show_message(room_error)
				ui_recovery.refresh_after_rollback(lifecycle_rollback)
			return {"ok": false, "errors": [room_error]}
		if bool(choice_data.get("high_limit_buy_in", false)):
			run_state.narrative_flags["grand_casino_high_limit_access"] = true
			run_state.narrative_flags["grand_casino_high_limit_access_method"] = "cash_buy_in"
	else:
		if not bool(install_result.get("ok", false)):
			var retry_result := _retry_travel_without_invalid_scenario(target_id, target_label, choice_data, require_immediate_result, lifecycle_rollback)
			if not retry_result.is_empty():
				return retry_result
			if not caller_owns_lifecycle_rollback:
				ui_recovery.restore(lifecycle_rollback)
			var install_errors := JsonCoerceScript._copy_array(install_result.get("errors", []))
			var install_error := str(install_errors[0]) if not install_errors.is_empty() else "Travel destination could not be installed."
			if present_failure:
				_show_message(install_error)
				ui_recovery.refresh_after_rollback(lifecycle_rollback)
			return {"ok": false, "errors": [install_error]}
	var destination_finalization := {"ok": true, "inactive": true, "errors": []}
	if not bool(install_result.get("scenario_finalized", false)):
		destination_finalization = run_state.scenario_finalize_installed_environment(
			library,
			JsonCoerceScript._copy_dict(run_state.current_environment.get("scenario_layout_context", {}))
		)
	if not bool(destination_finalization.get("ok", false)):
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		var finalization_errors := JsonCoerceScript._copy_array(destination_finalization.get("errors", []))
		var finalization_error := str(finalization_errors[0]) if not finalization_errors.is_empty() else "The arrived room could not be finalized safely."
		if present_failure:
			_show_message(finalization_error)
			ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [finalization_error]}
	if perf_corner_store_timing:
		perf_corner_store_stages["destination_generation_install_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var delivery_arrival := run_state.delivery_resolve_travel_arrival(route, route_risk) if run_state.delivery_has_active_run() else {}
	if not delivery_arrival.is_empty() and not bool(delivery_arrival.get("ok", false)):
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		var delivery_errors := JsonCoerceScript._copy_array(delivery_arrival.get("errors", []))
		var delivery_error := str(delivery_errors[0]) if not delivery_errors.is_empty() else str(delivery_arrival.get("message", "Delivery arrival could not be resolved safely."))
		if present_failure:
			_show_message(delivery_error)
			ui_recovery.refresh_after_rollback(lifecycle_rollback)
		return {"ok": false, "errors": [delivery_error]}
	if not expected_home_node_id.is_empty() and (not _character_offer_home_matches(run_state, expected_home_node_id) \
			or run_state.current_world_node_id() != expected_home_node_id or not run_state.is_current_home_environment()):
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["The active home could not be installed safely."]}
	if not expected_offer_target_id.is_empty() and run_state.current_world_node_id() != expected_offer_target_id:
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["The offered destination could not be installed safely."]}
	popup_choices.hide_event_choice_popup()
	_hide_run_inventory_popup()
	_hide_run_journal_popup()
	if coach_overlay != null:
		var completed_travel_lesson_id: String = coach_overlay.active_lesson_id()
		if coach_overlay.notify_action("travel:%s" % target_id) and not completed_travel_lesson_id.is_empty():
			coach_guidance.advance_completed_tutorial_action_dialogue(completed_travel_lesson_id)
	_reset_game_surface_runtime_state(false)
	_set_active_game_binding()
	if not local_casino_room_move:
		var numbers_travel_actions := run_state.advance_numbers_past_post_travel_actions(travel_minutes)
		if numbers_travel_actions > 0:
			route["numbers_past_post_travel_actions"] = numbers_travel_actions
	run_state.clear_closing_time_state()
	var travel_decay := run_state.finish_travel_suspicion_decay(travel_heat)
	if _should_use_atomic_web_travel_transition():
		call_deferred("_update_procedural_music")
	else:
		game_audio.update_music()
	current_game = null
	last_game_result = {}
	last_item_result = {}
	last_hook_result = {}
	_clear_room_selections()
	clear_interaction_focus(false, false)
	if environment_canvas != null:
		environment_canvas.set_selected_object("", true)
	var destination_name := str(run_state.current_environment.get("display_name", target_label))
	var travel_result := _travel_result(target_id, destination_name, route, previous_environment, run_state.current_environment, travel_decay, route_risk, departure_route_status)
	var delivery_resolution_message := str(delivery_arrival.get("message", "")).strip_edges()
	if bool(delivery_arrival.get("resolved", false)) and not delivery_resolution_message.is_empty():
		travel_result["message"] = "%s %s" % [str(travel_result.get("message", "")), delivery_resolution_message]
		var delivery_resolution_deltas: Dictionary = travel_result.get("deltas", {}) if typeof(travel_result.get("deltas", {})) == TYPE_DICTIONARY else {}
		delivery_resolution_deltas["messages"] = [str(travel_result.get("message", ""))]
		travel_result["deltas"] = delivery_resolution_deltas
	if not local_casino_room_move:
		run_state.crew_rook_finish_ride()
	if bool(delivery_arrival.get("handoff_ready", false)):
		var delivery_message := " " + str(delivery_arrival.get("message", "The marked hand is waiting inside."))
		travel_result["message"] = "%s%s" % [str(travel_result.get("message", "")), delivery_message]
		var delivery_deltas: Dictionary = travel_result.get("deltas", {}) if typeof(travel_result.get("deltas", {})) == TYPE_DICTIONARY else {}
		delivery_deltas["messages"] = [str(travel_result.get("message", ""))]
		travel_result["deltas"] = delivery_deltas
	var grand_casino_entry_cue := run_state.consume_grand_casino_entry_cue()
	if not grand_casino_entry_cue.is_empty():
		var cue_message := str(grand_casino_entry_cue.get("message", "")).strip_edges()
		if not cue_message.is_empty():
			travel_result["message"] = "%s %s" % [str(travel_result.get("message", "")), cue_message]
			var cue_deltas: Dictionary = travel_result.get("deltas", {}) if typeof(travel_result.get("deltas", {})) == TYPE_DICTIONARY else {}
			cue_deltas["messages"] = [str(travel_result.get("message", ""))]
			travel_result["deltas"] = cue_deltas
	if not ignored_talk_entries.is_empty():
		var ignore_message := _talk_ignore_message(ignored_talk_entries, "travel")
		travel_result["message"] = "%s %s" % [str(travel_result.get("message", "")), ignore_message]
		var travel_deltas: Dictionary = travel_result.get("deltas", {}) if typeof(travel_result.get("deltas", {})) == TYPE_DICTIONARY else {}
		travel_deltas["messages"] = [str(travel_result.get("message", ""))]
		travel_result["deltas"] = travel_deltas
	if perf_corner_store_timing:
		perf_corner_store_stages["destination_postprocess_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	travel_result["defer_bankroll_zero_failure"] = true
	var applied_travel_result := GameModule.apply_result(run_state, travel_result)
	if bool(applied_travel_result.get("ok", false)):
		run_state.evaluate_immediate_terminal_state(false)
	if not ignored_talk_entries.is_empty():
		_apply_talk_ignore_penalty(ignored_talk_entries, "travel")
	if not expected_home_node_id.is_empty() and (not bool(applied_travel_result.get("ok", false)) \
			or not _character_offer_home_matches(run_state, expected_home_node_id) \
			or run_state.current_world_node_id() != expected_home_node_id or not run_state.is_current_home_environment()):
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["The home arrival consequences could not settle safely."]}
	if not expected_offer_target_id.is_empty() and (not bool(applied_travel_result.get("ok", false)) \
			or run_state.current_world_node_id() != expected_offer_target_id):
		if not caller_owns_lifecycle_rollback:
			ui_recovery.restore(lifecycle_rollback)
		return {"ok": false, "errors": ["The offered arrival consequences could not settle safely."]}
	run_state.travel_journey_receipt = TravelJourneyReceiptScript.build(run_state, previous_environment, run_state.current_environment, target_id, route, departure_route_status, route_risk, travel_result) if bool(applied_travel_result.get("ok", false)) else {}
	if perf_corner_store_timing:
		perf_corner_store_stages["result_publish_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var menu_confirmed: bool = typeof(choice_data.get("presentation_from_travel_menu")) == TYPE_BOOL and choice_data.get("presentation_from_travel_menu") == true
	if menu_confirmed:
		if not _begin_travel_presentation(run_state.travel_journey_receipt):
			_cancel_quoted_map_departure()
	elif not run_state.travel_journey_receipt.is_empty():
		run_state.acknowledge_travel_journey_receipt(str(run_state.travel_journey_receipt.get("journey_id", "")))
	last_hook_result = travel_result.duplicate(true)
	_queue_room_publication_check()
	_set_current_screen(SCREEN_RESULT)
	_show_message(str(travel_result.get("message", "Travel complete: %s." % destination_name)))
	_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	if perf_corner_store_timing:
		perf_corner_store_stages["result_present_save_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_corner_store_stage_started_usec = Time.get_ticks_usec()
	var defer_arrival_render := web_atomic_travel and _should_use_atomic_web_travel_transition()
	if not web_atomic_travel:
		_invalidate_run_screen_layout()
		_refresh_run_boundary()
		if travel_transition_active:
			_update_travel_transition("Arrived at %s" % destination_name, "The room is ready.")
	if not defer_arrival_render or travel_presentation_active:
		_hide_travel_transition()
	_queue_normal_grand_host_greeting(previous_environment)
	var travel_context := {
		"trigger": "travel",
		"type": "travel",
		"source": "travel",
		"target_id": target_id,
		"travel_method_kind": travel_method_kind,
		"travel_method": WorldMapScript.travel_method_label(travel_method_kind),
		"turns": int(previous_environment.get("turns", 0)),
	}
	var queued_events := _enqueue_triggered_events_for_context("travel", travel_context, previous_environment)
	if queued_events:
		_autosave_foundation_run("Autosaved.")
		if not _show_next_pending_triggered_event():
			_refresh_talk_dock()
	if not web_atomic_travel:
		if queued_events:
			_refresh_run_boundary()
		_finish_foundation_refresh()
	else:
		if defer_arrival_render:
			call_deferred("_refresh_after_atomic_travel", run_state, str(run_state.travel_journey_receipt.get("journey_id", "")), travel_presentation_active, run_state.current_environment)
		else:
			_refresh()
	if perf_corner_store_timing:
		perf_corner_store_stages["triggered_events_refresh_ms"] = float(Time.get_ticks_usec() - perf_corner_store_stage_started_usec) / 1000.0
		perf_telemetry_overlay.mark_event("corner_store_travel_stage_timing", {
			"target_id": target_id,
			"stages": perf_corner_store_stages,
			"total_ms": float(Time.get_ticks_usec() - perf_corner_store_total_started_usec) / 1000.0,
		})
	ui_recovery.commit_coach_attention(lifecycle_rollback)
	return {"ok": true, "errors": [], "travel_result": travel_result.duplicate(true)}


func _retry_travel_without_invalid_scenario(target_id: String, target_label: String, choice_data: Dictionary, require_immediate_result: bool, lifecycle_rollback: Dictionary) -> Dictionary:
	if bool(choice_data.get("scenario_install_retry", false)):
		return {}
	if not str(choice_data.get("expected_offer_target_node_id", "")).strip_edges().is_empty() \
			or not str(choice_data.get("expected_active_home_node_id", "")).strip_edges().is_empty():
		return {}
	if generator == null or not generator.has_method("environment_install_failure_snapshot"):
		return {}
	var failure: Dictionary = generator.environment_install_failure_snapshot()
	if str(failure.get("target_id", "")).strip_edges() != target_id or str(failure.get("scenario_id", "")).strip_edges().is_empty():
		return {}
	ui_recovery.restore(lifecycle_rollback)
	if not _suppress_failed_standard_scenario(failure, target_id):
		return {}
	generator = RunGenerator.new(library)
	script_loader.publish_cached_game_module_scripts_to_generator()
	var retry_choice := choice_data.duplicate(true)
	retry_choice["scenario_install_retry"] = true
	return _travel_to(target_id, target_label, retry_choice, require_immediate_result)


func _queue_normal_grand_host_greeting(previous_environment: Dictionary) -> void:
	if run_state == null or run_state.is_tutorial_run():
		return
	if str(run_state.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_ARCHETYPE_ID:
		return
	if run_state.is_grand_casino_environment(previous_environment):
		return
	if bool(run_state.narrative_flags.get("grand_host_greeting_seen", false)):
		return
	if _enqueue_normal_grand_host_greeting_without_refresh(true):
		run_state.narrative_flags["grand_host_greeting_seen"] = true


func _enqueue_normal_grand_host_greeting_without_refresh(preserve_recent_result_feedback: bool = false) -> bool:
	if run_state == null or library == null or run_state.is_terminal():
		return false
	var dialogue := library.dialogue(NORMAL_GRAND_HOST_DIALOGUE_ID)
	if dialogue.is_empty():
		return false
	var pending := run_state.pending_talk_event(NORMAL_GRAND_HOST_TALK_EVENT_ID)
	if not pending.is_empty():
		var pending_speaker: Dictionary = pending.get("speaker", {}) if typeof(pending.get("speaker", {})) == TYPE_DICTIONARY else {}
		var pending_context: Dictionary = pending.get("context", {}) if typeof(pending.get("context", {})) == TYPE_DICTIONARY else {}
		if str(pending.get("dialogue_id", "")) != NORMAL_GRAND_HOST_DIALOGUE_ID \
				or str(pending.get("source", "")) != "dialogue" \
				or str(pending_context.get("source", "")) != NORMAL_GRAND_HOST_SOURCE \
				or str(pending_context.get("source_object_id", "")) != NORMAL_GRAND_HOST_SOURCE_OBJECT_ID \
				or str(pending_speaker.get("character_id", "")) != "vivienne_grand_host":
			return false
		_refresh_talk_dock()
		_show_message("Conversation is already open.")
		return true
	if not preserve_recent_result_feedback:
		_clear_recent_result_feedback()
	var speaker: Dictionary = dialogue.get("speaker", {}) if typeof(dialogue.get("speaker", {})) == TYPE_DICTIONARY else {}
	speaker = _resolve_character_speaker(_normalized_talk_speaker(speaker), NORMAL_GRAND_HOST_DIALOGUE_ID, str(speaker.get("voice_line_key", "")))
	var start_node := str(dialogue.get("start", "")).strip_edges()
	var scenario_transition_message := _consume_scenario_transitions()
	if not scenario_transition_message.is_empty():
		_show_message(scenario_transition_message)
		_autosave_foundation_run("Room presentation saved.")
	var context := {
		"trigger": "dialogue",
		"type": "dialogue",
		"dialogue_id": NORMAL_GRAND_HOST_DIALOGUE_ID,
		"source": NORMAL_GRAND_HOST_SOURCE,
		"source_object_id": NORMAL_GRAND_HOST_SOURCE_OBJECT_ID,
		"environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment),
	}
	if not run_state.enqueue_dialogue(NORMAL_GRAND_HOST_DIALOGUE_ID, NORMAL_GRAND_HOST_TALK_EVENT_ID, speaker, start_node, "dialogue", context):
		return false
	_refresh_talk_dock()
	_show_message("Talking to %s." % str(speaker.get("name", dialogue.get("display_name", "the room"))))
	return true


func _linda_cage_choice_status(choice_id: String) -> Dictionary:
	if run_state == null:
		return {"enabled": false, "reason": "No active run."}
	var model: Dictionary = CageCounterViewModelScript.build(run_state)
	var balance: Dictionary = model.get("balance", {}) if typeof(model.get("balance", {})) == TYPE_DICTIONARY else {}
	var card: Dictionary = model.get("card", {}) if typeof(model.get("card", {})) == TYPE_DICTIONARY else {}
	match choice_id:
		"cage_buy_25":
			var cost_25 := 25 * maxi(1, int(balance.get("rate", 1)))
			return {"enabled": run_state.bankroll >= cost_25, "reason": "Needs $%d cash." % cost_25}
		"cage_buy_50":
			var cost_50 := 50 * maxi(1, int(balance.get("rate", 1)))
			return {"enabled": run_state.bankroll >= cost_50, "reason": "Needs $%d cash." % cost_50}
		"cage_cashout_all":
			return {"enabled": run_state.grand_casino_chips > 0, "reason": "No chips to redeem."}
		"cage_claim_card":
			return {"enabled": bool(card.get("can_claim", false)), "reason": str(card.get("review_detail", "No tier is ready."))}
		"cage_finish_tutorial_card":
			var can_finish := run_state.is_tutorial_run() \
				and str(run_state.demo_objective_status().get("players_card_tier", "")) == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE \
				and not bool(run_state.narrative_flags.get("demo_victory", false))
			return {"enabled": can_finish, "reason": "Linda has not issued a tutorial card to collect."}
		"cage_comp_drink":
			var drink_status := run_state.grand_casino_players_card_comp_result("drink")
			return {"enabled": bool(drink_status.get("ok", false)), "reason": str(drink_status.get("message", "No drink comp is ready."))}
		"cage_comp_suite":
			var suite_status := run_state.grand_casino_players_card_comp_result("suite_rest")
			return {"enabled": bool(suite_status.get("ok", false)), "reason": str(suite_status.get("message", "No suite rest is ready."))}
		"cage_comp_look_away":
			return {"enabled": bool(run_state.narrative_flags.get("grand_casino_linda_look_away_available", false)), "reason": "Linda has no look-away ready."}
	return {}


func _resolve_linda_cage_service_choice(entry: Dictionary, choice_id: String) -> void:
	var status := _linda_cage_choice_status(choice_id)
	if not bool(status.get("enabled", true)):
		_show_message(str(status.get("reason", "That counter action is unavailable.")))
		_refresh_talk_dock()
		_refresh()
		return
	match choice_id:
		"cage_buy_25":
			if _buy_cage_chips(25) and run_state.is_tutorial_run():
				run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
		"cage_buy_50":
			_buy_cage_chips(50)
		"cage_cashout_all":
			_cash_out_cage_chips()
		"cage_claim_card":
			run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
			_refresh_talk_dock()
			_complete_cage_players_card_review()
		"cage_finish_tutorial_card":
			run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
			_refresh_talk_dock()
			_resume_tutorial_linda_bronze_finish(true)
		"cage_comp_drink":
			_use_cage_players_card_comp("drink")
		"cage_comp_suite":
			_use_cage_players_card_comp("suite_rest")
		"cage_comp_look_away":
			_show_message("Linda will look away automatically from the next small heat gain. It is ready now.")
		"cage_ambient":
			run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
			_refresh_talk_dock()
			_start_linda_ambient_dialogue({"object_id": "casino_fixture:cage_counter"})
	_refresh_talk_dock()
	_refresh()


func _resume_tutorial_linda_bronze_finish(manual_room_request: bool = false) -> bool:
	if run_state == null or not run_state.is_tutorial_run() \
			or bool(run_state.narrative_flags.get("demo_victory", false)) \
			or str(run_state.demo_objective_status().get("players_card_tier", "")) != RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE:
		return false
	return start_dialogue("tutorial_linda_bronze_finish", {
		"event_id": "dialogue:tutorial_linda_bronze_finish",
		"source": "tutorial_bronze_review_resume",
		"source_object_id": "casino_fixture:cage_counter",
	}, manual_room_request)


func _queue_tutorial_linda_exit_guardrail() -> bool:
	var node_id := _tutorial_linda_exit_guardrail_node()
	if node_id.is_empty():
		return false
	var serial := maxi(0, int(run_state.narrative_flags.get("tutorial_linda_exit_guardrail_serial", 0))) + 1
	var queued := _enqueue_tutorial_dialogue_without_refresh(
		TUTORIAL_HOST_DIALOGUE_ID,
		node_id,
		"tutorial_intervention:linda_exit:%d" % serial,
		"tutorial_linda_exit_guardrail"
	)
	if queued:
		run_state.narrative_flags["tutorial_linda_exit_guardrail_serial"] = serial
	return queued


func _tutorial_linda_exit_guardrail_node() -> String:
	if run_state == null or not run_state.is_tutorial_run():
		return ""
	var completed: Dictionary = run_state.narrative_flags.get("tutorial_lessons_completed", {}) if typeof(run_state.narrative_flags.get("tutorial_lessons_completed", {})) == TYPE_DICTIONARY else {}
	var objective := run_state.demo_objective_status()
	if str(objective.get("players_card_tier", "")) == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE \
			and not bool(run_state.narrative_flags.get("demo_victory", false)):
		return TUTORIAL_LINDA_COLLECT_CARD_REMINDER_NODE
	if bool(completed.get("tutorial_reopen_linda", false)) \
			and not bool(completed.get("tutorial_claim_bronze", false)) \
			and bool(objective.get("players_card_ready_to_claim", false)):
		return TUTORIAL_LINDA_CLAIM_CARD_REMINDER_NODE
	if bool(completed.get("tutorial_open_linda", false)) \
			and not bool(completed.get("tutorial_buy_cage_chips", false)) \
			and run_state.grand_casino_chips <= 0:
		return TUTORIAL_LINDA_BUY_CHIPS_REMINDER_NODE
	return ""


func _travel_result(target_id: String, destination_name: String, route: Dictionary, previous_environment: Dictionary, destination_environment: Dictionary, travel_decay: Dictionary = {}, route_risk: Dictionary = {}, departure_route_status: Dictionary = {}) -> Dictionary:
	var route_status := departure_route_status.duplicate(true) if not departure_route_status.is_empty() else run_state.travel_route_status(route)
	return FoundationTravelViewModelScript.travel_result(target_id, destination_name, route, previous_environment,
		destination_environment, travel_decay, route_risk, route_status, run_state.game_clock_minutes, run_state.drunk_level)


func _show_travel_transition(target_id: String, target_label: String, detail: String = "") -> void:
	travel_transition_active = true
	travel_transition_target_id = target_id
	travel_transition_target_label = target_label
	_update_travel_transition("Traveling to %s" % target_label, detail)
	if travel_transition_overlay != null:
		travel_transition_overlay.visible = true
		travel_transition_overlay.move_to_front()


func _update_travel_transition(title: String, detail: String = "") -> void:
	if travel_transition_title_label != null:
		travel_transition_title_label.text = title
	if travel_transition_body_label != null:
		travel_transition_body_label.text = detail if not detail.strip_edges().is_empty() else "Building the next room..."


func _hide_travel_transition() -> void:
	travel_transition_active = false
	travel_transition_target_id = ""
	travel_transition_target_label = ""
	if travel_transition_overlay != null:
		travel_transition_overlay.visible = false


func _should_use_atomic_web_travel_transition() -> bool:
	return travel_transition_force_web_runtime_for_test or OS.has_feature("web") or OS.get_name() == "Web"


func _build_travel_cinematic_overlay() -> void:
	if travel_cinematic_overlay != null:
		return
	travel_cinematic_overlay = TravelCinematicOverlayScript.new()
	travel_cinematic_overlay.name = "TravelCinematic"
	travel_cinematic_overlay.focus_scope = modal_focus_scope
	travel_cinematic_overlay.completion_ready = _travel_destination_preparation_ready_for_acknowledgement
	travel_cinematic_overlay.street_playback_ready = _web_street_playback_ready
	add_child(travel_cinematic_overlay)
	travel_cinematic_overlay.visibility_changed.connect(_sync_travel_run_screen_cover)
	travel_cinematic_overlay.completed.connect(_on_travel_presentation_completed)


func _web_street_playback_ready() -> bool:
	if not OS.has_feature("nothreads") or save_service == null:
		return true
	# The accepted trip owns an autosave. The Web worker stages its projection,
	# validation and install on this same thread, so finish that work before
	# playing the ride. Receipt acknowledgement and save recovery stay independent.
	if save_service.async_save_in_flight():
		return false
	return not pending_autosave or autosave_retry_blocked or _room_publication_save_blocked()


func _sync_travel_run_screen_cover() -> void:
	if not is_instance_valid(run_screen):
		return
	var covered := travel_cinematic_overlay.is_visible_in_tree()
	if covered == _travel_run_screen_covered:
		return
	_travel_run_screen_covered = covered
	_sync_room_paint_cover()
	if covered:
		_travel_run_screen_modulate = run_screen.modulate
		var transparent := _travel_run_screen_modulate
		transparent.a = 0.0
		run_screen.modulate = transparent
	else:
		run_screen.modulate = _travel_run_screen_modulate


func _sync_room_paint_cover() -> void:
	if not is_instance_valid(environment_canvas):
		return
	var city_map_open := input_policy.world_map_overlay_is_visible() and run_state != null and run_state.has_world_map()
	environment_canvas.set_room_paint_cover(_travel_run_screen_covered, city_map_open)


func _begin_travel_presentation(receipt: Dictionary, receipt_only: bool = false) -> bool:
	if run_state == null or run_state.is_terminal() or not bool(receipt.get("receipt_pending", false)):
		return false
	if receipt.is_empty() or not is_inside_tree():
		return false
	_build_travel_cinematic_overlay()
	var focus := get_viewport().gui_get_focus_owner()
	travel_presentation_return_focus = weakref(focus) if focus != null else null
	travel_presentation_active = true
	travel_presentation_journey_id = str(receipt.get("journey_id", ""))
	_queue_arrival_preparation(travel_presentation_journey_id)
	if talk_dock != null:
		talk_dock.visible = false
	if coach_overlay != null:
		coach_overlay.set_presentation_suspended(true)
	var reduced := user_settings != null and user_settings.reduce_motion
	var contrast := user_settings != null and user_settings.high_contrast
	var text_scale := user_settings.text_scale() * user_settings.ui_scale if user_settings != null else 1.0
	travel_cinematic_overlay.city_map = world_map_nodes_layer
	var presentation_receipt := receipt.duplicate(true)
	var matches_arrival := str(receipt.get("effective_destination_environment_id", "")) == str(run_state.current_environment.get("id", "")) \
		and str(receipt.get("effective_destination_node_id", "")) == run_state.current_world_node_id() \
		and int(receipt.get("travel_count", -1)) == run_state.environment_travel_count()
	if not matches_arrival:
		presentation_receipt["presentation_key"] = "static_receipt"
		presentation_receipt["arrival_context_current"] = false
	if receipt_only or not matches_arrival or not travel_cinematic_overlay.confirm_departure(presentation_receipt):
		var player_appearance := CharacterAppearanceSnapshotScript.from_run(run_state, library)
		travel_cinematic_overlay.present(presentation_receipt, reduced, contrast, text_scale, receipt_only or not matches_arrival, player_appearance)
	input_policy.sync_simulation_pause_owners()
	return true


func _on_travel_presentation_completed(journey_id: String) -> void:
	if not travel_presentation_active or journey_id != travel_presentation_journey_id:
		return
	if not bool(travel_destination_preparation.get("requested", false)):
		_refresh()
	for _stage in range(16 + library.games.size()):
		if not _travel_destination_preparation_is_current() or bool(travel_destination_preparation.get("ready", false)):
			break
		_advance_travel_destination_preparation(true)
	travel_destination_reuse_on_refresh = _travel_destination_preparation_is_current() \
		and bool(travel_destination_preparation.get("ready", false))
	if run_state != null and run_state.acknowledge_travel_journey_receipt(journey_id):
		_autosave_foundation_run("Journey receipt saved.")
	travel_presentation_active = false
	travel_presentation_journey_id = ""
	if coach_overlay != null:
		coach_overlay.set_presentation_suspended(false)
	input_policy.sync_simulation_pause_owners()
	_check_published_room_once()
	if not _show_next_pending_triggered_event():
		_refresh_talk_dock()
	_refresh()
	travel_destination_reuse_on_refresh = false
	_release_arrival_preparation_inputs()
	var focus: Variant = travel_presentation_return_focus.get_ref() if travel_presentation_return_focus != null else null
	travel_presentation_return_focus = null
	if is_instance_valid(focus) and focus is Control and focus.is_visible_in_tree() and focus.focus_mode != Control.FOCUS_NONE:
		focus.grab_focus()
	else:
		get_viewport().gui_release_focus()


func _cancel_travel_presentation() -> void:
	travel_destination_preparation = {}
	travel_destination_reuse_on_refresh = false
	travel_presentation_active = false
	travel_presentation_journey_id = ""
	travel_presentation_return_focus = null
	if is_instance_valid(travel_cinematic_overlay):
		travel_cinematic_overlay.cancel()
	if is_instance_valid(coach_overlay):
		coach_overlay.set_presentation_suspended(false)
	if is_inside_tree():
		input_policy.sync_simulation_pause_owners()


func _refresh_after_atomic_travel(expected_run: RunState, journey_id: String, presentation_was_active: bool, expected_environment: Dictionary) -> void:
	await get_tree().process_frame
	if run_state != expected_run or not is_same(run_state.current_environment, expected_environment) \
			or str(run_state.travel_journey_receipt.get("journey_id", "")) != journey_id:
		return
	if presentation_was_active and not travel_presentation_active:
		return
	if not presentation_was_active and travel_transition_active:
		if current_screen in [SCREEN_ENVIRONMENT, SCREEN_RESULT] and current_game == null:
			_queue_arrival_preparation(journey_id, true)
		else:
			_hide_travel_transition()
	_refresh()


func _queue_arrival_preparation(journey_id: String, local_transition: bool = false) -> void:
	travel_destination_preparation = {
		"run": run_state, "environment": run_state.current_environment,
		"journey_id": journey_id, "local_transition": local_transition,
		"stage": 0, "requested": false, "ready": false, "start_frame": Engine.get_process_frames(),
		"next_frame": Engine.get_process_frames() + 2, "stages": [],
		"started_usec": Time.get_ticks_usec(), "snapshot": {}, "signature": PackedByteArray(), "canvas_publications": 0,
	}


func _release_arrival_preparation_inputs() -> void:
	for key in ["run", "environment", "snapshot", "signature", "catalog_inputs", "catalog_records", "game_source_preparation", "room_art_paths", "room_art"]:
		travel_destination_preparation.erase(key)


func _travel_destination_preparation_matches_room() -> bool:
	return not travel_destination_preparation.is_empty() and run_state != null \
		and run_state == travel_destination_preparation.get("run") \
		and is_same(run_state.current_environment, travel_destination_preparation.get("environment")) \
		and current_screen in [SCREEN_ENVIRONMENT, SCREEN_RESULT] and current_game == null


func _travel_destination_preparation_is_current() -> bool:
	if not _travel_destination_preparation_matches_room():
		return false
	if travel_presentation_active:
		return travel_presentation_journey_id == str(travel_destination_preparation.get("journey_id", ""))
	return travel_transition_active and bool(travel_destination_preparation.get("local_transition", false))


func _travel_destination_preparation_ready_for_acknowledgement() -> bool:
	return not _travel_destination_preparation_is_current() \
		or not bool(travel_destination_preparation.get("requested", false)) \
		or bool(travel_destination_preparation.get("ready", false))


func _advance_travel_destination_preparation(drain: bool = false) -> void:
	if not _travel_destination_preparation_is_current() \
			or not bool(travel_destination_preparation.get("requested", false)) \
			or bool(travel_destination_preparation.get("ready", false)):
		return
	if not drain and Engine.get_process_frames() < int(travel_destination_preparation["next_frame"]):
		return
	var stage := int(travel_destination_preparation["stage"])
	var started := Time.get_ticks_usec()
	var label := ""
	var next_stage := stage + 1
	match stage:
		0:
			label = "room_authority"
			if not script_loader.ensure_run_ui_built():
				return
			travel_destination_preparation["catalog_sources_ready"] = _prepare_room_presentation_sources()
			travel_destination_preparation["game_source_index"] = 0
			if not OS.has_feature("web"):
				next_stage = 2
		1:
			label = "room_web_audio"
			_prepare_destination_web_audio()
		2:
			label = "room_game_sources"
			if bool(travel_destination_preparation.get("catalog_sources_ready", false)):
				var game_ids := JsonCoerceScript._raw_string_array(run_state.current_environment.get("game_ids", []))
				var index := int(travel_destination_preparation["game_source_index"])
				if index < game_ids.size():
					var game_id := str(game_ids[index])
					label = "room_game_source:%s" % game_id
					var preparation := _advance_arrival_game_source(game_id)
					if preparation.has("candidate"):
						travel_destination_preparation["game_source_preparation"] = preparation
						next_stage = stage
					else:
						travel_destination_preparation.erase("game_source_preparation")
						var ready := _accept_room_game_source_preparation(preparation)
						travel_destination_preparation["catalog_sources_ready"] = ready
						travel_destination_preparation["game_source_index"] = index + 1
						if ready and index + 1 < game_ids.size():
							next_stage = stage
		3:
			label = "room_catalog_sources"
			if bool(travel_destination_preparation.get("catalog_sources_ready", false)):
				travel_destination_preparation["catalog_inputs"] = _with_presentation_reads(
					EnvironmentInteractionControllerScript.begin_room_catalog_at_boundary.bind(self))
		4:
			label = "room_catalog_projection"
			if travel_destination_preparation.has("catalog_inputs"):
				var records: Array = EnvironmentInteractionControllerScript.finish_room_catalog_at_boundary(self, travel_destination_preparation["catalog_inputs"])
				records = EnvironmentInteractionViewModelScript.deduplicated_scenario_instruction_records(records)
				_install_room_catalog(records)
				travel_destination_preparation.erase("catalog_inputs")
				travel_destination_preparation["catalog_records"] = records
		5:
			label = "room_character_offers"
			if travel_destination_preparation.has("catalog_records"):
				EnvironmentInteractionControllerScript.prepare_character_offers_at_boundary(self, travel_destination_preparation["catalog_records"])
				travel_destination_preparation.erase("catalog_records")
		6:
			label = "environment_header"
			_render_prepared_environment_header()
		7:
			label = "environment_details"
			_render_prepared_environment_details()
		8:
			label = "environment_model"
			travel_destination_preparation["snapshot"] = _with_presentation_reads(_environment_view_snapshot)
			travel_destination_preparation["signature"] = _environment_snapshot_signature()
			if _should_use_atomic_web_travel_transition() and not drain:
				travel_destination_preparation["room_art_paths"] = _arrival_room_art_paths(travel_destination_preparation["snapshot"])
				travel_destination_preparation["room_art"] = []
		9:
			if not drain and _preload_arrival_room_texture():
				label = "room_art"
				next_stage = stage
			else:
				if travel_destination_preparation["signature"] != _environment_snapshot_signature():
					travel_destination_preparation["stage"] = 0
					travel_destination_preparation["snapshot"] = {}
					travel_destination_preparation["signature"] = PackedByteArray()
					travel_destination_preparation.erase("room_art_paths")
					travel_destination_preparation.erase("room_art")
					return
				label = "canvas_publication"
				_render_foundation_snapshots(travel_destination_preparation["snapshot"])
				travel_destination_preparation["snapshot"] = {}
		10:
			label = "overlays_and_music"
			_render_prepared_environment_overlays()
		11:
			label = "publication_check"
			travel_destination_preparation["ready"] = true
			travel_destination_preparation["ready_frame"] = Engine.get_process_frames()
			travel_destination_preparation["ready_ms"] = float(Time.get_ticks_usec() - int(travel_destination_preparation["started_usec"])) / 1000.0
			_check_published_room_once()
			_refresh_room_recovery_map_control()
			_refresh_crew_room_recovery_control()
	travel_destination_preparation["stages"].append({"name":label,
		"frame":Engine.get_process_frames(), "duration_ms":float(Time.get_ticks_usec() - started) / 1000.0,
		"drained":drain})
	travel_destination_preparation["stage"] = next_stage
	travel_destination_preparation["next_frame"] = Engine.get_process_frames() + 1
	if stage == 11:
		if bool(travel_destination_preparation.get("local_transition", false)):
			_hide_travel_transition()
			_finish_run_refresh_controls()
			_release_arrival_preparation_inputs()
		elif is_instance_valid(travel_cinematic_overlay):
			travel_cinematic_overlay.call_deferred("release_prepared_arrival")


func _arrival_room_art_paths(snapshot: Dictionary) -> Array[String]:
	var paths: Array[String] = []
	for record: Dictionary in snapshot.get("interactable_objects", []):
		if not bool(record.get("visible", true)) or str(record.get("presentation_mode", "room")) == "overflow":
			continue
		var path := str(record.get("asset_path", "")).strip_edges()
		if not path.is_empty() and not paths.has(path) and ResourceLoader.exists(path, "Texture2D"):
			paths.append(path)
			if paths.size() >= PixelSceneCanvasScript.ITEM_ICON_TEXTURE_CACHE_LIMIT:
				break
	return paths


func _preload_arrival_room_texture() -> bool:
	if not travel_destination_preparation.has("room_art_paths"):
		return false
	var paths: Array[String] = travel_destination_preparation["room_art_paths"]
	while not paths.is_empty():
		var path: String = paths.pop_front()
		var cached := ResourceLoader.has_cached(path)
		travel_destination_preparation["room_art"].append(ResourceLoader.load(path, "Texture2D"))
		if not cached:
			return true
	return false


func _prepare_destination_web_audio() -> void:
	if not OS.has_feature("web"):
		return
	game_audio.ensure_music()
	game_audio.ensure_run_music_arrangement_state()
	procedural_music_player.prepare_travel_music_bed(run_state.current_environment, run_state.suspicion_level(), game_audio.music_fx_state_snapshot())
	game_audio.ensure_environment_sfx_player()
	if environment_sfx_player != null:
		environment_sfx_player.call("prepare_travel_audio", [], true, _environment_audio_authority)
	if game_surface_canvas != null:
		game_surface_canvas.call("prepare_travel_audio", JsonCoerceScript._raw_string_array(run_state.current_environment.get("game_ids", [])))


func current_travel_presentation_snapshot() -> Dictionary:
	return travel_cinematic_overlay.snapshot() if is_instance_valid(travel_cinematic_overlay) else {"active": false, "phase": "idle"}


func _initialize_foundation() -> void:
	_mark_boot_event("foundation_init_start")
	library = ContentLibrary.new()
	_mark_boot_event("content_library_load_start")
	if _uses_web_startup_bundle():
		library.load(false)
		ScenarioSequenceCatalog.retain_default_content(library.environment_scenarios, library.scenario_sequence_catalog)
	else:
		library.load_start_menu()
	_rebuild_triggered_event_module_cache()
	_surface_content_validation_errors(library, true)
	_mark_boot_event("content_validation_deferred")
	_mark_boot_event("attribute_glyph_warm_deferred")
	_mark_boot_event("content_library_load_complete", library.load_timing_snapshot())
	game_module_cache.clear()
	room_game_source_cache.clear()
	generator = RunGenerator.new(library)
	script_loader.publish_cached_game_module_scripts_to_generator()
	_request_game_module_script_prewarm()
	save_service = SaveService.new()
	autosave_loadable_available = save_service.has_run(autosave_slot_id)
	run_action_service = RunActionServiceScript.new()
	_refresh_run_action_service()
	_mark_boot_event("foundation_init_complete")


func _uses_web_startup_bundle() -> bool:
	return OS.has_feature("web") and OS.has_feature("nothreads")


func _ensure_full_content_library_loaded() -> void:
	if library == null:
		return
	if library.is_fully_loaded():
		return
	if _player_start_content_thread != null:
		var loaded := _player_start_content_thread.wait_to_finish() as ContentLibrary
		_player_start_content_thread = null
		if loaded != null:
			library = loaded
	if not library.is_fully_loaded():
		library.load(false)
	_rebuild_triggered_event_module_cache()
	_surface_content_validation_errors(library, true)
	game_module_cache.clear()
	room_game_source_cache.clear()
	generator = RunGenerator.new(library)
	script_loader.publish_cached_game_module_scripts_to_generator()
	_request_game_module_script_prewarm()
	_refresh_run_action_service()


func _queue_player_start(action: Callable) -> void:
	if _pending_player_start.is_valid() or _player_start_room_thread != null or _player_continue_staged or _player_start_presentation_stage >= 0 or not action.is_valid():
		return
	_pending_player_start = action
	_player_start_request_frame = Engine.get_process_frames()
	if start_status_label != null:
		start_status_label.text = "Preparing the game..."
	if not OS.has_feature("web") and library != null and not library.is_fully_loaded() and _player_start_content_thread == null:
		_player_start_content_thread = Thread.new()
		if _player_start_content_thread.start(Callable(self, "_load_player_start_content")) != OK:
			_player_start_content_thread = null
	if not run_ui_built and not run_ui_build_in_progress:
		_prewarm_run_ui_after_web_start()


func _load_player_start_content() -> ContentLibrary:
	var prepared := ContentLibrary.new()
	prepared.load(false)
	return prepared


func _advance_player_start() -> void:
	if not run_ui_build_failure_reason.is_empty():
		_pending_player_start = Callable()
		script_loader.present_run_ui_unavailable()
		return
	if not run_ui_built or Engine.get_process_frames() < _player_start_request_frame + 2 \
			or (_player_start_content_thread != null and _player_start_content_thread.is_alive()) \
			or script_prewarm_thread != null:
		return
	var action := _pending_player_start
	_pending_player_start = Callable()
	if start_status_label != null and start_status_label.text == "Preparing the game...":
		start_status_label.text = ""
	_ensure_full_content_library_loaded()
	action.call()


func boot_telemetry_snapshot() -> Dictionary:
	return {
		"start_msec": boot_start_msec,
		"uptime_msec": maxi(0, Time.get_ticks_msec() - boot_start_msec),
		"events": boot_telemetry_events.duplicate(true),
		"content_library": library.load_timing_snapshot() if library != null else {},
		"content_library_stats": library.debug_soak_snapshot() if library != null else {},
	}


func _surface_content_validation_errors(source_library: ContentLibrary, emit_console: bool) -> Dictionary:
	content_validation_status_message = ""
	content_validation_error_count = 0
	if source_library == null:
		return {"error_count": 0, "message": ""}
	var errors := source_library.validation_errors.duplicate()
	content_validation_error_count = errors.size()
	if content_validation_error_count <= 0:
		return {"error_count": 0, "message": ""}
	if OS.is_debug_build():
		content_validation_status_message = "Content validation: %d errors - see console." % content_validation_error_count
	if emit_console:
		for error_value in errors:
			var message := "Content validation: %s" % str(error_value)
			if OS.is_debug_build():
				push_error(message)
			else:
				push_warning(message)
	return {
		"error_count": content_validation_error_count,
		"message": content_validation_status_message,
	}


func _mark_boot_event(event_id: String, data: Dictionary = {}) -> void:
	var now := Time.get_ticks_msec()
	if boot_start_msec <= 0:
		boot_start_msec = now
	boot_telemetry_events.append({
		"id": event_id,
		"msec": now,
		"relative_msec": maxi(0, now - boot_start_msec),
		"data": data.duplicate(true),
	})


func _project_autoload_count() -> int:
	var count := 0
	for property_info in ProjectSettings.get_property_list():
		if typeof(property_info) != TYPE_DICTIONARY:
			continue
		var property_name := str((property_info as Dictionary).get("name", ""))
		if property_name.begins_with("autoload/"):
			count += 1
	return count


func _refresh_run_action_service() -> void:
	if run_action_service == null:
		run_action_service = RunActionServiceScript.new()
	run_action_service.setup(library, run_state)


func _apply_mobile_viewport_policy() -> void:
	settings.apply_mobile_viewport_policy()


func _apply_mobile_start_layout() -> void:
	if not is_inside_tree() or portrait_start_layout.is_empty():
		return
	var canvas_size := get_viewport_rect().size
	FoundationScreenBuilderScript.apply_portrait_start_layout(self, MobileViewportPolicyScript.portrait_layout(canvas_size), canvas_size.x)


func _portrait_menu_callback(callback: Callable) -> Callable:
	return Callable(self, "_on_portrait_menu_button_pressed").bind(callback)


func _on_portrait_menu_button_pressed(callback: Callable) -> void:
	if portrait_menu_pointer_cancelled and settings.portrait_start_pointer_guard_active():
		return
	callback.call()


func _on_run_hud_content_minimum_changed() -> void:
	settings.on_run_hud_content_minimum_changed()


func _settle_run_hud_layout() -> void:
	run_hud_layout_settle_queued = false
	_invalidate_run_screen_layout()
	_apply_run_screen_layout()


func _on_portrait_hud_button_pressed(callback: Callable) -> void:
	if portrait_hud_pointer_cancelled and settings.portrait_hud_pointer_guard_active():
		return
	callback.call()


func _initialize_profile_inventory() -> void:
	profile_inventory = ProfileInventoryScript.new()
	profile_inventory.load()


func _sync_scratch_ticket_discovery_to_run() -> void:
	if run_state == null or profile_inventory == null:
		return
	run_state.narrative_flags["scratch_ticket_types_discovered"] = profile_inventory.scratch_ticket_types_discovered.duplicate()


func _persist_or_warn(store: Object, context: String, player_warning: bool = false) -> bool:
	if _crt_practice_active() and (store == profile_inventory or store == meta_collection_service):
		return false
	if store == null:
		return false
	var identity := store.get_instance_id()
	var error: Error = int(store.call("save"))
	if error == OK:
		var was_pending := _pending_store_saves.has(identity)
		_pending_store_saves.erase(identity)
		if was_pending and store == meta_collection_service:
			_meta_store_save_recovered()
		return true
	var first_failure := not _pending_store_saves.has(identity)
	_pending_store_saves[identity] = {"store": store, "context": context, "error": error}
	if first_failure:
		_log_store_save_failure(context, error)
	if player_warning:
		if first_failure:
			_show_message(STORE_SAVE_PENDING_MESSAGE)
		_schedule_meta_store_retry()
	return false


func _log_store_save_failure(context: String, error: Error) -> void:
	print("BTH support: %s save failed (%d); retry pending." % [context, int(error)])


func _meta_store_save_pending() -> bool:
	return meta_collection_service != null and _pending_store_saves.has(meta_collection_service.get_instance_id())


func _schedule_meta_store_retry() -> void:
	if _meta_store_retry_scheduled or not is_inside_tree():
		return
	_meta_store_retry_scheduled = true
	get_tree().create_timer(META_STORE_RETRY_SECONDS, true, false, true).timeout.connect(_retry_pending_meta_store)


func _retry_pending_meta_store() -> void:
	_meta_store_retry_scheduled = false
	if _crt_practice_active():
		return
	if not _meta_store_save_pending() or is_queued_for_deletion():
		return
	if not _event_response_transaction.is_empty() or not _rourke_resolution.is_empty():
		_schedule_meta_store_retry()
		return
	var pending: Dictionary = _pending_store_saves[meta_collection_service.get_instance_id()]
	_persist_or_warn(meta_collection_service, str(pending.get("context", "Collection")), true)


func _meta_store_save_recovered() -> void:
	meta_last_panel_message = meta_last_panel_message.replace("\n" + STORE_SAVE_PENDING_MESSAGE, "")
	if message_label != null and message_label.text.contains(STORE_SAVE_PENDING_MESSAGE):
		_show_message("Collection changes saved.")
	if str(pending_event_choice_popup_snapshot.get("popup_type", "")) == "meta_upgrade":
		var summary := str(pending_event_choice_popup_snapshot.get("summary", "")).replace("\n" + STORE_SAVE_PENDING_MESSAGE, "")
		pending_event_choice_popup_snapshot["summary"] = summary
		if event_choice_popup_summary_label != null:
			event_choice_popup_summary_label.text = summary
	_refresh_meta_item_interaction()
	_refresh_environment_result_feedback()


func _save_new_print_discoveries(acquired: Array) -> Array:
	if run_state == null or not run_state.meta_collection_enabled_for_run() or meta_collection_service == null:
		return []
	var discoveries := []
	if not MetaCollectionService.TicketCollection.merge_discoveries(meta_collection_service.ticket_shelf(), run_state, discoveries):
		return []
	if meta_collection_service.save() != OK:
		meta_collection_service.load()
		save_status_message = "Print discoveries will retry at the end of the run."
		return []
	var new_variants := {}
	for copy: Dictionary in discoveries:
		new_variants[MetaCollectionService.TicketCollection.Trade.variant_key(copy)] = true
	var new_prints := []
	for ticket: Dictionary in acquired:
		if new_variants.erase(MetaCollectionService.TicketCollection.Trade.variant_key(ticket)):
			new_prints.append(ticket)
	return new_prints


func _record_scratch_ticket_discovery(type_id: String) -> Dictionary:
	if _crt_practice_active():
		return {}
	var normalized := type_id.strip_edges()
	if normalized.is_empty() or profile_inventory == null:
		return {}
	var completion_event: Dictionary = {}
	var already_complete := profile_inventory.scratch_ticket_collection_complete()
	if profile_inventory.discover_scratch_ticket_type(normalized):
		if not already_complete and profile_inventory.scratch_ticket_collection_complete() and profile_inventory.mark_scratch_ticket_collection_acknowledged():
			completion_event = {
				"type": "scratch_collection_complete",
				"message": "The clerk taps the cabinet glass: full print set found. Every scratcher in the rack has been seen.",
				"collection_count": profile_inventory.scratch_ticket_discovery_count(),
				"collection_total": ProfileInventoryScript.ACTIVE_SCRATCH_TICKET_IDS.size(),
			}
			if run_state != null:
				run_state.narrative_flags["scratch_ticket_collection_completed"] = true
				var source_game_id := current_game.get_id() if current_game != null else ""
				run_state.log_story({
					"type": "scratch_collection_complete",
					"game_id": source_game_id,
					"ticket_type": normalized,
					"message": str(completion_event.get("message", "")),
					"collection_count": int(completion_event.get("collection_count", 0)),
					"collection_total": int(completion_event.get("collection_total", 0)),
				})
		_persist_or_warn(profile_inventory, "Scratch collection")
	_sync_scratch_ticket_discovery_to_run()
	return completion_event


func _initialize_meta_collection() -> void:
	meta_collection_service = MetaCollectionServiceScript.new()
	meta_collection_service.load()
	meta_collection_service.gold_delta_applied.connect(status_hud.on_meta_gold_delta_applied)
	settings.surface_durable_load_outcome("Collection progress", meta_collection_service.last_load_result())
	meta_session_controller = MetaSessionControllerScript.new()
	meta_session_controller.configure(library, meta_collection_service)
	collection_drop_service = CollectionDropServiceScript.new()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = VisualStyle.DARK
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 0)
	root.add_theme_constant_override("margin_right", 0)
	root.add_theme_constant_override("margin_top", 0)
	root.add_theme_constant_override("margin_bottom", 0)
	add_child(root)

	screen_stack_root = Control.new()
	screen_stack_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_stack_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen_stack_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(screen_stack_root)

	start_screen = Control.new()
	start_screen.clip_contents = true
	start_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	start_screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen_stack_root.add_child(start_screen)
	main_menu.build_start_screen()

	if not OS.has_feature("web"):
		script_loader.request_run_ui_script_prewarm()
	call_deferred("_prewarm_run_ui_after_web_start")
	ui_style.apply_accessibility()


func _prewarm_run_ui_after_web_start() -> void:
	if run_ui_built or run_ui_build_in_progress or not run_ui_build_failure_reason.is_empty() or screen_stack_root == null:
		return
	run_ui_build_in_progress = true
	await get_tree().process_frame
	while not run_ui_built:
		if not script_loader.run_ui_stage_scripts_ready(run_ui_build_stage):
			await get_tree().process_frame
			continue
		if not script_loader.build_next_run_ui_stage():
			return
		if not run_ui_built and script_loader.run_ui_stage_scripts_ready(run_ui_build_stage):
			if not script_loader.build_next_run_ui_stage():
				return
		if not run_ui_built:
			await get_tree().process_frame
	run_ui_build_in_progress = false


func _request_game_module_script_prewarm() -> void:
	if library == null or (OS.has_feature("web") and _game_prewarm_context_ids.is_empty()):
		return
	for definition_value in library.games:
		if typeof(definition_value) != TYPE_DICTIONARY:
			continue
		if not _game_prewarm_context_ids.is_empty() and not str(definition_value.get("id", "")) in _game_prewarm_context_ids:
			continue
		var module_path := str((definition_value as Dictionary).get("module_path", "")).strip_edges()
		if module_path.is_empty() or module_path.ends_with("_ui.gd") or module_path.begins_with("res://data/runtime/"):
			continue
		if game_module_script_cache.has(module_path):
			if generator != null:
				generator.cache_game_module_script(module_path, game_module_script_cache.get(module_path) as Script)
			continue
		var resolved_ui_script := script_prewarm_terminal_results.get(module_path) as Script
		if resolved_ui_script == null:
			resolved_ui_script = run_ui_script_prewarm_results.get(module_path) as Script
		if resolved_ui_script == null:
			resolved_ui_script = script_loader.installed_run_ui_script_for_path(module_path)
		if resolved_ui_script != null:
			script_loader.cache_game_module_script(module_path, resolved_ui_script)
			continue
		if script_prewarm_terminal_results.has(module_path):
			continue
		if game_module_script_prewarm_requests.has(module_path):
			continue
		if OS.has_feature("web"):
			var order: Array = WEB_CABINET_LOAD_ORDER.get(str(definition_value.get("id", "")), [])
			for path: String in order:
				if path != module_path and not ResourceLoader.has_cached(path):
					script_loader.queue_script_prewarm_request(game_module_script_prewarm_requests, path)
		script_loader.queue_script_prewarm_request(game_module_script_prewarm_requests, module_path)


func _ensure_main_menu_background_built() -> void:
	main_menu.ensure_main_menu_background_built()


func _prepare_main_menu_bottle_game() -> void:
	await get_tree().process_frame
	if meta_collection_service == null:
		_initialize_meta_collection()
	main_menu_background.configure_bottle_game(meta_collection_service)


func _sync_main_menu_actions() -> void:
	main_menu.sync_main_menu_actions()


func toggle_content_group_config() -> void:
	run_configuration.toggle_content_group_config()


func open_content_group_config() -> void:
	run_configuration.open_content_group_config()


func close_content_group_config() -> void:
	if content_group_panel != null:
		content_group_panel.visible = false
	if challenge_panel != null and challenge_panel.visible:
		return
	run_configuration.set_run_config_base_controls_visible(true)


func toggle_challenge_selection() -> void:
	run_configuration.toggle_challenge_selection()


func open_challenge_selection() -> void:
	run_configuration.open_challenge_selection()


func close_challenge_selection() -> void:
	if challenge_panel != null:
		challenge_panel.visible = false
	if content_group_panel != null and content_group_panel.visible:
		return
	run_configuration.set_run_config_base_controls_visible(true)


func toggle_run_configuration() -> void:
	if run_config_panel != null and run_config_panel.visible:
		run_configuration.close_run_configuration()
	else:
		run_configuration.open_run_configuration()


func open_run_configuration() -> void:
	run_configuration.open_run_configuration()


func close_run_configuration() -> void:
	run_configuration.close_run_configuration()


func _on_content_group_toggled(pressed: bool, group_id: String) -> void:
	run_configuration.on_content_group_toggled(pressed, group_id)


func _on_challenge_selected(challenge_id: String) -> void:
	selected_challenge_id = challenge_id.strip_edges()
	if not selected_challenge_id.is_empty() and library.challenge(selected_challenge_id).is_empty():
		selected_challenge_id = ""
	run_configuration.refresh_challenge_controls()
	close_challenge_selection()


func _on_talk_dock_conversation_active_changed(active: bool) -> void:
	if crystal_ball_reveal != null:
		_request_crystal_ball_refresh.call_deferred()
	input_policy.sync_simulation_pause_owners()
	coach_guidance.sync_coach_panel_for_talk_dock()


func _environment_simulation_time_msec() -> int:
	var now_msec := Time.get_ticks_msec()
	var current_pause := maxi(0, now_msec - environment_pause_started_msec) if environment_pause_started_msec > 0 else 0
	return maxi(0, now_msec - environment_paused_total_msec - current_pause + environment_clock_epoch_offset_msec)


func _restore_loaded_surface_clock_epoch() -> void:
	environment_clock_epoch_offset_msec = 0
	var checkpoint := run_state.restored_surface_clock_msec() if run_state != null else -1
	if checkpoint >= 0:
		environment_clock_epoch_offset_msec = checkpoint - _environment_simulation_time_msec()


func _on_talk_dock_occupied_rect_changed(_rect: Rect2) -> void:
	if talk_dock_avoid_sync_active:
		return
	coach_guidance.apply_talk_dock_environment_reserve()


func _crystal_ball_session_active(run: RunState) -> bool:
	return run != null and run == run_state and not run.is_terminal() and not _is_meta_session() and current_screen != SCREEN_START


func _request_crystal_ball_refresh() -> void:
	if crystal_ball_reveal == null:
		return
	if not _crystal_ball_session_active(run_state):
		crystal_ball_service = null
		_crystal_ball_presented_tip = false
		_par_reading.clear()
		_render_crystal_ball_chip()
		return
	if crystal_ball_service == null or not crystal_ball_service.owns(run_state):
		crystal_ball_service = CrystalBallServiceScript.new(self, run_state)
		crystal_ball_service.tip_changed.connect(_on_crystal_ball_tip_changed)
		_crystal_ball_presented_tip = false
	_render_crystal_ball_chip()
	crystal_ball_service.request_refresh()


func _crystal_ball_surface_stamp() -> Array:
	var phase := str(game_surface_canvas.view_data.get("phase", "")) if current_screen == SCREEN_GAME and is_instance_valid(game_surface_canvas) else ""
	var talk_id := str(talk_dock.entry.get("event_id", "")) if talk_dock != null and talk_dock.conversation_active else ""
	var reading := talk_id == PAR_READING_EVENT_ID or str(pending_event_choice_popup_snapshot.get("offer_id", "")) == "par_reading"
	# Advice memory is part of the run snapshot used to validate a pending action.
	var hold_advice := reading or not _rourke_resolution.is_empty() or not _event_response_transaction.is_empty() \
		or (current_screen == SCREEN_GAME and _current_wager_activity_incomplete())
	var talk_state := [] if talk_id.is_empty() else [
		talk_id, str(talk_dock.entry.get("current_node", "")), talk_dock.visible, talk_dock.expanded, talk_dock.typewriter_active,
	]
	var coach_state: Dictionary = coach_overlay.current_solver_snapshot() if coach_overlay != null else {}
	return [current_screen, hold_advice, phase, input_policy.world_map_overlay_is_visible(), _run_inventory_popup_is_visible(),
		str(pending_event_choice_popup_snapshot.get("event_id", pending_event_choice_popup_snapshot.get("offer_id", pending_event_choice_popup_snapshot.get("popup_type", "")))),
		talk_state, travel_choice_cache_key, coach_state, selected_world_map_node_id]


func _crystal_ball_step() -> String:
	if crystal_ball_service == null or not crystal_ball_service.owns(run_state):
		return ""
	return str(crystal_ball_service.current().get("step_hud", ""))


func _crystal_ball_can_gaze() -> bool:
	return _crystal_ball_session_active(run_state) and run_state.carries_item("crystal_ball") \
		and current_screen in [SCREEN_ENVIRONMENT, SCREEN_RESULT, SCREEN_GAME] \
		and not input_policy.modal_contract_blocks_player_input()


func _render_crystal_ball_chip() -> void:
	if structured_hud == null or structured_hud.crystal_ball_chip == null:
		return
	var chip = structured_hud.crystal_ball_chip
	var carried := _crystal_ball_session_active(run_state) and run_state.carries_item("crystal_ball")
	chip.visible = carried
	if not carried:
		_crystal_ball_presented_tip = false
	chip.disabled = not carried or not _crystal_ball_can_gaze()
	chip.set_reduce_motion(_reduce_motion_enabled())
	var hud_config: Dictionary = CrystalBallServiceScript.data("config").get("hud", {})
	var visible_width := minf(size.x, MobileViewportPolicyScript.presentation_size(get_window(), size).x)
	chip.set_icon_only(visible_width < float(hud_config.get("icon_only_below_width", 520)))
	if crystal_ball_reveal.is_open() and (not carried or travel_presentation_active or travel_transition_active or _event_choice_popup_is_visible()):
		crystal_ball_reveal.close()


func _on_crystal_ball_tip_changed(lines: Dictionary) -> void:
	var hud_config: Dictionary = CrystalBallServiceScript.data("config").get("hud", {})
	var carried := bool(lines.carried)
	var cue: bool = carried and _crystal_ball_presented_tip \
		and structured_hud.crystal_ball_chip.current_snapshot().get("tip", "") != lines.step_hud
	structured_hud.crystal_ball_chip.set_tip(str(lines.step_hud), cue and bool(hud_config.get("pulse_on_change", true)))
	if cue:
		game_audio.play_environment_cue("coin_pusher_chirp", -20.0)
	_crystal_ball_presented_tip = carried
	if objective_label != null and bool(lines.carried) and not str(lines.step_hud).is_empty():
		# The rest of the objective summary already belongs to this HUD refresh.
		var next_field := objective_label.text.rfind(" | Next: ")
		if next_field >= 0:
			objective_label.text = objective_label.text.left(next_field) + " | Next: " + str(lines.step_hud)
		else:
			objective_label.text = "Next: " + str(lines.step_hud)
	if crystal_ball_reveal.is_open():
		crystal_ball_reveal.update_model(_crystal_ball_reveal_model(lines))


func _crystal_ball_reveal_model(lines: Dictionary) -> Dictionary:
	var model := {
		"ball_text": lines.get("ball", ""), "rows": lines.get("rows", []),
		"completion_path": lines.get("completion_path", ""), "playstyle": lines.get("playstyle", ""),
	}
	var path_title := str(lines.get("path_title", ""))
	if not path_title.is_empty():
		model["title"] = path_title
	if user_settings != null and user_settings.crystal_ball_debug:
		model["debug"] = "Goal: %s %s\nDecision: %s %s\nMemory: %s" % [
			lines.get("goal", ""), lines.get("scores", {}), lines.get("intent", ""),
			lines.get("command", ""), run_state.crystal_ball_memory.keys()]
	return model


func _gaze_at_inventory_ball(item_id: String) -> void:
	if item_id == "crystal_ball":
		close_run_inventory()
		_open_crystal_ball()


func _open_crystal_ball() -> void:
	if not _crystal_ball_can_gaze() or input_policy.guard_player_input_route(true, "crystal_ball", false):
		return
	if coach_overlay != null and coach_overlay.visible and not coach_overlay.active_lesson_id().is_empty() \
			and coach_overlay.active_lesson_id() != "tutorial_crystal_ball_intro" and run_state.is_tutorial_run():
		return
	_request_crystal_ball_refresh()
	if coach_overlay != null:
		coach_overlay.notify_action("crystal_ball")
	var lines: Dictionary = crystal_ball_service.refresh_now()
	if not lines.is_empty():
		if coach_overlay != null:
			coach_overlay.set_presentation_suspended(true)
		crystal_ball_reveal.open(_crystal_ball_reveal_model(lines), _reduce_motion_enabled())
		settings.apply_mobile_viewport_policy()


func _on_crystal_ball_closed() -> void:
	settings.apply_mobile_viewport_policy()
	if coach_overlay != null:
		coach_overlay.set_presentation_suspended(false)
	if environment_canvas != null and environment_canvas.is_visible_in_tree():
		environment_canvas.grab_focus()
	coach_guidance.refresh_at_boundary()


func _on_crystal_ball_ask_again() -> void:
	if crystal_ball_service == null or not crystal_ball_service.cycle_completion_path():
		crystal_ball_reveal.replay()


func _on_item_found_display_started(_item_id: String) -> void:
	if talk_dock != null and talk_dock.visible:
		item_found_talk_dock_suspended = true
		talk_dock.visible = false
	if item_found_popup != null:
		item_found_popup.move_to_front()


func _on_item_found_display_finished() -> void:
	if not item_found_talk_dock_suspended:
		return
	item_found_talk_dock_suspended = false
	_refresh_talk_dock()


func _build_run_inventory_overlay() -> void:
	run_inventory_screen = RunInventoryScreenScript.new()
	run_inventory_screen.configure(Callable(self, "_run_item_texture_for_asset_path"), modal_focus_scope)
	run_inventory_screen.scratch_requested.connect(func(merchant: bool):
		if ticket_desk != null: ticket_desk.open_inventory(merchant))
	run_inventory_screen.close_requested.connect(Callable(self, "close_run_inventory"))
	run_inventory_screen.gaze_requested.connect(_gaze_at_inventory_ball)
	run_inventory_screen.item_selected.connect(Callable(self, "_on_run_inventory_screen_item_selected"))
	run_inventory_screen.set_active_requested.connect(Callable(self, "select_active_inventory_item"))
	run_inventory_screen.sell_requested.connect(Callable(self, "sell_inventory_item"))
	run_inventory_screen.repair_requested.connect(Callable(self, "repair_inventory_item"))
	run_inventory_screen.pawn_requested.connect(Callable(self, "_pawn_counter_pawn_item"))
	run_inventory_screen.redeem_pawn_requested.connect(Callable(self, "_pawn_counter_redeem_ticket"))
	run_inventory_screen.place_container_requested.connect(Callable(self, "_place_home_container_from_popup"))
	run_inventory_screen.store_item_requested.connect(Callable(self, "_store_home_container_item_from_popup"))
	run_inventory_screen.take_item_requested.connect(Callable(self, "_take_home_container_item_from_popup"))
	run_inventory_screen.transfer_item_requested.connect(Callable(self, "_transfer_home_container_item_from_popup"))
	add_child(run_inventory_screen)
	run_inventory_overlay = run_inventory_screen


func _build_meta_item_interaction_overlay() -> void:
	meta_item_interaction_screen = MetaItemInteractionScreenScript.new()
	meta_item_interaction_screen.configure(Callable(self, "_run_item_texture_for_asset_path"), modal_focus_scope)
	meta_item_interaction_screen.close_requested.connect(Callable(self, "close_meta_item_interaction"))
	meta_item_interaction_screen.selection_changed.connect(Callable(self, "_on_meta_item_selection_changed"))
	meta_item_interaction_screen.action_requested.connect(Callable(self, "_on_meta_item_action_requested"))
	add_child(meta_item_interaction_screen)
	bag_open_reel = BagOpenReelScript.new()
	bag_open_reel.configure(Callable(self, "_run_item_texture_for_asset_path"))
	bag_open_reel.close_requested.connect(Callable(self, "_close_bag_open_reel"))
	add_child(bag_open_reel)


func _build_run_journal_overlay() -> void:
	run_journal_overlay = Control.new()
	run_journal_overlay.visible = false
	run_journal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	run_journal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(run_journal_overlay)

	var shade := Panel.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color("#03030a", 0.78), VisualStyle.CYAN_2, 1))
	run_journal_overlay.add_child(shade)

	run_journal_panel = _panel_container(Color("#080817", 0.98), VisualStyle.TEAL)
	run_journal_panel.custom_minimum_size = Vector2.ZERO
	run_journal_panel.clip_contents = true
	run_journal_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	run_journal_overlay.add_child(run_journal_panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	run_journal_panel.add_child(stack)

	run_journal_header = HBoxContainer.new()
	run_journal_header.add_theme_constant_override("separation", 8)
	stack.add_child(run_journal_header)
	var title := _label("Run Journal", 20)
	_set_control_font_color(title, VisualStyle.YELLOW)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run_journal_header.add_child(title)
	run_journal_close_button = _button("Close", Callable(self, "close_run_journal"))
	run_journal_close_button.custom_minimum_size = Vector2(96, SmallScreenPolicyScript.CONTROL_TOUCH_TARGET_HEIGHT)
	run_journal_header.add_child(run_journal_close_button)

	run_journal_scroll = ScrollContainer.new()
	run_journal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	run_journal_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	run_journal_scroll.follow_focus = true
	run_journal_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run_journal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(run_journal_scroll)

	var scroll_stack := VBoxContainer.new()
	scroll_stack.add_theme_constant_override("separation", 8)
	scroll_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run_journal_scroll.add_child(scroll_stack)

	run_journal_summary_label = _label("", 12)
	_set_control_font_color(run_journal_summary_label, VisualStyle.CYAN)
	run_journal_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll_stack.add_child(run_journal_summary_label)

	run_journal_list = VBoxContainer.new()
	run_journal_list.add_theme_constant_override("separation", 8)
	run_journal_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_stack.add_child(run_journal_list)


func _build_travel_transition_overlay() -> void:
	travel_transition_overlay = Control.new()
	travel_transition_overlay.visible = false
	travel_transition_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	travel_transition_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(travel_transition_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.52)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	travel_transition_overlay.add_child(dim)

	travel_transition_panel = _panel_container(Color("#050611", 0.96), VisualStyle.CYAN)
	travel_transition_panel.custom_minimum_size = Vector2(420, 118)
	travel_transition_panel.anchor_left = 0.5
	travel_transition_panel.anchor_top = 0.5
	travel_transition_panel.anchor_right = 0.5
	travel_transition_panel.anchor_bottom = 0.5
	travel_transition_panel.offset_left = -210
	travel_transition_panel.offset_top = -59
	travel_transition_panel.offset_right = 210
	travel_transition_panel.offset_bottom = 59
	travel_transition_overlay.add_child(travel_transition_panel)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	travel_transition_panel.add_child(stack)
	_build_travel_cinematic_overlay()

	travel_transition_title_label = _label("Traveling", 20)
	travel_transition_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_control_font_color(travel_transition_title_label, VisualStyle.YELLOW)
	stack.add_child(travel_transition_title_label)

	travel_transition_body_label = _label("", 14)
	travel_transition_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	travel_transition_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_control_font_color(travel_transition_body_label, VisualStyle.CYAN)
	stack.add_child(travel_transition_body_label)

	var pulse := _label("Preparing the next room...", 12)
	pulse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_control_font_color(pulse, VisualStyle.SOFT)
	stack.add_child(pulse)


func _settle_run_menu_panel_layout() -> void:
	await get_tree().process_frame
	if run_menu_overlay != null and run_menu_overlay.visible:
		scene_overlays.layout_run_menu_panel()


func _on_run_menu_action_focus_entered(action: Control) -> void:
	if run_menu_scroll == null or action == null or not run_menu_scroll.is_ancestor_of(action):
		return
	run_menu_scroll.ensure_control_visible(action)
	call_deferred("_settle_run_menu_action_visibility", action)


func _settle_run_menu_action_visibility(action: Control) -> void:
	await get_tree().process_frame
	scene_overlays.clamp_run_menu_action_visibility(action)
	await get_tree().process_frame
	scene_overlays.clamp_run_menu_action_visibility(action)


func _environment_test_selected_id(option: OptionButton, fallback: String = "") -> String:
	if option == null or option.item_count <= 0 or option.selected < 0:
		return fallback
	return str(option.get_item_metadata(option.selected)).strip_edges()


func _environment_test_select_id(option: OptionButton, wanted_id: String) -> bool:
	return room_workshop.environment_test_select_id(option, wanted_id)


func _select_environment_test_layout(layout_id: String) -> bool:
	return room_workshop.select_environment_test_layout(layout_id)


func _ensure_career_stats_screen_built() -> void:
	if career_stats_screen != null:
		return
	if start_menu_stack == null:
		return
	scene_overlays.build_career_stats_screen(start_menu_stack)
	ui_style.apply_accessibility()


func open_environment_test_menu() -> void:
	room_workshop.open_environment_test_menu()


func close_environment_test_menu() -> void:
	room_workshop.close_environment_test_menu()


func start_environment_test_session(room_reading_trial: bool = false) -> Dictionary:
	return room_workshop.start_environment_test_session(room_reading_trial)


func _game_test_spin_group(label_text: String, target_id: String) -> VBoxContainer:
	return practice.game_test_spin_group(label_text, target_id)


func _build_run_screen() -> void:
	FoundationScreenBuilderScript.build_run_screen(self)
	heat_gain_feedback_overlay = HeatGainFeedbackOverlayScript.new()
	heat_gain_feedback_overlay.name = "HeatGainFeedbackOverlay"
	heat_gain_feedback_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heat_gain_feedback_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	run_screen.add_child(heat_gain_feedback_overlay)


func _bind_run_state_presentation_signals() -> void:
	status_hud.bind_run_state_presentation_signals()


func _on_run_state_heat_changed(applied_amount: int, _level: int, cue_id: String, _context: Dictionary) -> void:
	status_hud.on_run_state_heat_changed(applied_amount, _level, cue_id, _context)


func _on_run_state_money_changed(_revision: int) -> void:
	financial_hud_dirty = true


func _on_run_money_delta_applied(currency: String, amount: int, source_id: int) -> void:
	if run_state == null or source_id != run_state.get_instance_id() or current_screen == SCREEN_START or meta_session_active:
		return
	MoneyFeedbackViewModelScript.add_delta(money_feedback_pending, currency, amount)


func _refresh_financial_hud_if_dirty() -> void:
	status_hud.refresh_financial_hud_if_dirty()


func _build_run_report_screen(parent: BoxContainer) -> void:
	scene_overlays.build_run_report_screen(parent)


func _current_room_catalog_owner() -> String:
	return "%d:%d" % [run_state.get_instance_id(), run_state.room_presentation_revision()] if run_state != null else ""


func room_catalog_snapshot() -> Array:
	return _room_catalog_publication.duplicate(true) if _room_catalog_owner == _current_room_catalog_owner() else []


func _install_room_catalog(records: Array) -> void:
	_room_catalog_publication = records
	_room_catalog_owner = _current_room_catalog_owner()
	interactable_object_catalog_cache = records
	interactable_object_catalog_cache_key = _interactable_object_cache_key()
	interactable_object_catalog_cache_valid = true
	interactable_object_view_cache_valid = false


func _room_action_authority_available() -> bool:
	if _is_meta_session():
		return true
	if run_state == null:
		return false
	var proof := run_state.validate_room_action_authority()
	if not bool(proof.get("ok", false)):
		_show_message(PlayerTextScript.support_message("Room object authority is invalid."))
		return false
	return true


func _prepare_room_presentation_at_boundary(restored_scenario: Dictionary = {}) -> void:
	if run_state != null and library != null and _is_meta_session():
		_install_room_catalog(_meta_interactable_object_view_list())
		return
	if _prepare_room_presentation_sources(restored_scenario) and _prepare_room_presentation_game_sources():
		_publish_room_presentation_catalog()


func _room_presentation_requires_scenario_finalization() -> bool:
	var delivery_node_id := str(run_state.current_environment.get("world_node_id", run_state.current_environment.get("archetype_id", "")))
	var delivery_mount_pending := (not bool(run_state.current_environment.get("scenario_semantic_ready", false)) \
			or bool(run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false))) \
			and not run_state.delivery_world_sequence_owner_for_presentation(delivery_node_id).is_empty()
	var scenario_rebuild_pending := run_state.scenario_sequence_present() and (
			not bool(run_state.current_environment.get("scenario_semantic_ready", false)) \
			or bool(run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)))
	return delivery_mount_pending or scenario_rebuild_pending


func _prepare_room_presentation_sources(restored_scenario: Dictionary = {}) -> bool:
	if run_state == null or library == null or _is_meta_session():
		return false
	if not restored_scenario.is_empty() or _room_presentation_requires_scenario_finalization():
		var finalized := restored_scenario
		if finalized.is_empty():
			finalized = run_state.scenario_finalize_installed_environment(library, JsonCoerceScript._copy_dict(run_state.current_environment.get("scenario_layout_context", {})))
		if not bool(finalized.get("ok", false)):
			_install_room_catalog([])
			var errors := JsonCoerceScript._copy_array(finalized.get("errors", []))
			_show_message(str(errors[0]) if not errors.is_empty() else "The delivery room could not be prepared safely.")
			return false
	elif run_state.room_presentation_revision() == 0 \
			or bool(run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)):
		EnvironmentInteractionControllerScript.compile_room_catalog_at_boundary(self)
		run_state.publish_room_presentation()
	var cycle_changed := _refresh_venue_scenario_cycle_at_boundary()
	if _scenario_cycle_publication_failed:
		return false
	if cycle_changed:
		_autosave_foundation_run("Venue situation changed.")
	var room_events := run_state.prepare_new_room_event_membership_for_publication(library)
	if not bool(room_events.get("ok", false)):
		_install_room_catalog([])
		var event_errors := JsonCoerceScript._copy_array(room_events.get("errors", []))
		_show_message(str(event_errors[0]) if not event_errors.is_empty() else "The room's new event could not be prepared safely.")
		return false
	return true


func _prepare_room_presentation_game_sources() -> bool:
	for game_id in JsonCoerceScript._raw_string_array(run_state.current_environment.get("game_ids", [])):
		if not _prepare_room_presentation_game_source(str(game_id)):
			return false
	return true


func _prepare_room_presentation_game_source(game_id: String) -> bool:
	var game := _room_game_source_for_id(game_id)
	return game == null or _accept_room_game_source_preparation(game.prepare_environment_presentation_boundary(run_state, run_state.current_environment))


func _advance_arrival_game_source(game_id: String) -> Dictionary:
	var game := _room_game_source_for_id(game_id)
	if game == null:
		return {"ok": true}
	if not game.has_method("begin_room_presentation_boundary"):
		return game.prepare_environment_presentation_boundary(run_state, run_state.current_environment)
	if travel_destination_preparation.has("game_source_preparation"):
		return game.call("advance_room_presentation_boundary", run_state, travel_destination_preparation["game_source_preparation"])
	return game.call("begin_room_presentation_boundary", run_state, run_state.current_environment)


func _accept_room_game_source_preparation(prepared: Dictionary) -> bool:
	if not bool(prepared.get("ok", false)):
		_install_room_catalog([])
		var errors := JsonCoerceScript._copy_array(prepared.get("errors", []))
		_show_message(str(errors[0]) if not errors.is_empty() else "That room's game objects could not be prepared safely.")
		return false
	return true


func _publish_room_presentation_catalog() -> void:
	var records: Array = EnvironmentInteractionViewModelScript.deduplicated_scenario_instruction_records(
		EnvironmentInteractionControllerScript.prepare_room_catalog_at_boundary(self)
	)
	_install_room_catalog(records)
	EnvironmentInteractionControllerScript.prepare_character_offers_at_boundary(self, records)


func _refresh_venue_scenario_cycle_at_boundary() -> bool:
	_scenario_cycle_publication_failed = false
	if run_state == null or library == null or generator == null or _is_meta_session(): return false
	var changed := generator.refresh_current_venue_scenario_cycle(run_state)
	if not bool(changed.get("ok", false)):
		_scenario_cycle_publication_failed = true
		_install_room_catalog([])
		var errors := JsonCoerceScript._copy_array(changed.get("errors", []))
		_show_message(str(errors[0]) if not errors.is_empty() else "The venue situation could not change safely.")
		return false
	if not bool(changed.get("changed", false)): return false
	interactable_object_catalog_cache_valid = false
	interactable_object_view_cache_valid = false
	_invalidate_travel_view_cache()
	return true


func _refresh() -> void:
	_refresh_foundation(0)


func _refresh_foundation(parked_room_revision: int, refresh_blackjack_table_only: bool = false, scratch_queue_update: Dictionary = {}) -> void:
	if _crt_practice_active() and current_screen == SCREEN_CRT:
		return
	if not _rourke_resolution.is_empty() and not _rourke_resolution_dispatch_active:
		_rourke_resolution["refresh_requested"] = true
		return
	if not _event_response_transaction.is_empty() and not _event_response_dispatch_active:
		_event_response_transaction["refresh_requested"] = true
		return
	if scratch_queue_update.is_empty():
		_invalidate_run_screen_layout()
	_request_crystal_ball_refresh()
	var has_run := run_state != null
	if not has_run or current_screen == SCREEN_START:
		coach_guidance.clear_run_guidance_for_start_screen()
		status_hud.hide_run_menu()
		_set_current_screen(SCREEN_START)
		if not _event_response_transaction.is_empty() and int(_event_response_transaction.get("step", -1)) == 3:
			_event_response_transaction["refresh_requested"] = true
		else:
			_render_start_screen()
		return
	var room_revision := run_state.room_presentation_revision()
	var room_unchanged := _refresh_run_boundary()
	if not _event_response_transaction.is_empty() and int(_event_response_transaction.get("step", -1)) == 3:
		_event_response_transaction["refresh_requested"] = true
		return
	if not scratch_queue_update.is_empty():
		if room_unchanged and run_state.room_presentation_revision() == room_revision and _apply_scratch_queue_update(scratch_queue_update):
			return
		_invalidate_run_screen_layout()
	if refresh_blackjack_table_only and room_unchanged and status_hud.can_reuse_blackjack_room_presentation():
		# A patron can approach during Deal or Stand. Keep the prompt immediate.
		if not game_surface_auto_resolving and not input_policy.blocking_decision_popup_is_visible() \
				and not run_state.closing_time_active() and not travel_presentation_active \
				and current_game.defers_embedded_action_presentation_refresh(run_state, run_state.current_environment):
			_schedule_deferred_embedded_action_refresh(true)
		else:
			_refresh_after_embedded_game_action(true)
		_finish_run_refresh_controls()
		return
	var use_parked_catalog := parked_room_revision != 0 and current_screen in [SCREEN_ENVIRONMENT, SCREEN_RESULT, SCREEN_GAME] \
		and room_unchanged \
		and run_state.room_presentation_revision() == parked_room_revision \
		and not _room_catalog_publication.is_empty()
	_finish_foundation_refresh(use_parked_catalog)


func _apply_scratch_queue_update(patch: Dictionary) -> bool:
	if current_screen != SCREEN_GAME or run_state.is_terminal() or current_game == null \
			or current_game.get_id() != "scratch_tickets" or not is_instance_valid(game_surface_canvas):
		return false
	var view: Dictionary = game_surface_canvas.view_data
	var ritual: Dictionary = view.get("counter_ritual", {})
	var attention: Dictionary = view.get("counter_attention", {})
	if ritual.is_empty() or attention.is_empty():
		return false
	var heat := int(patch["queue_heat"])
	attention = attention.duplicate()
	attention["suspicion"] = heat
	ritual = ritual.duplicate()
	ritual["attention"] = attention
	patch["counter_attention"] = attention
	patch["counter_ritual"] = ritual
	game_surface_canvas.apply_surface_state_patch(patch)
	if environment_canvas != null:
		environment_canvas.suspicion_level = heat
	game_audio.update_music()
	return true


func _refresh_run_boundary() -> bool:
	var resumed_world_outcomes := _resume_pending_world_sequence_outcomes()
	if not bool(resumed_world_outcomes.get("ok", false)):
		var resume_errors := JsonCoerceScript._copy_array(resumed_world_outcomes.get("errors", []))
		_show_message(str(resume_errors[0]) if not resume_errors.is_empty() else "A pending Crew outcome is waiting to retry.")
	elif not bool(resumed_world_outcomes.get("inactive", false)):
		_autosave_foundation_run("Crew outcome resumed.")
	_evaluate_run_terminal_state()
	var scenario_transition_message := _consume_scenario_transitions()
	if not scenario_transition_message.is_empty():
		_show_message(scenario_transition_message)
		_autosave_foundation_run("Room presentation saved.")
	return bool(resumed_world_outcomes.get("inactive", false)) and scenario_transition_message.is_empty()


func _finish_foundation_refresh(room_prepared: bool = false) -> void:
	if _travel_destination_preparation_is_current():
		var prepared_signature: PackedByteArray = travel_destination_preparation.get("signature", PackedByteArray())
		if not prepared_signature.is_empty() and prepared_signature != _environment_snapshot_signature():
			travel_destination_preparation["stage"] = 0
			travel_destination_preparation["ready"] = false
			travel_destination_preparation["snapshot"] = {}
			travel_destination_preparation["signature"] = PackedByteArray()
		travel_destination_preparation["requested"] = true
		return
	if travel_destination_reuse_on_refresh and _travel_destination_preparation_matches_room() \
			and bool(travel_destination_preparation.get("ready", false)) \
			and travel_destination_preparation.get("signature", PackedByteArray()) == _environment_snapshot_signature():
		status_hud.refresh_financial_hud_if_dirty()
		_refresh_talk_dock()
		_refresh_room_recovery_map_control()
		_refresh_crew_room_recovery_control()
		coach_guidance.refresh_at_boundary()
		return
	if run_state == null or current_screen == SCREEN_START:
		_render_start_screen()
		return
	if not _rourke_resolution.is_empty() and int(_rourke_resolution.get("step", -1)) <= 6 and run_state.is_terminal():
		_rourke_resolution["terminal_presentation_pending"] = true
		return
	if room_prepared:
		_render_prepared_environment_screen()
	else:
		_render_environment_screen()
	_finish_run_refresh_controls()


func _finish_run_refresh_controls() -> void:
	_check_published_room_once()
	_refresh_room_recovery_map_control()
	_refresh_crew_room_recovery_control()
	if _run_menu_is_visible():
		status_hud.refresh_run_menu()
	coach_guidance.refresh_at_boundary()
	if current_screen == SCREEN_GAME and current_game != null:
		_schedule_game_coach_refresh_after_draw()


func _crew_room_needs_recovery(records: Array) -> bool:
	if run_state == null or current_screen != SCREEN_ENVIRONMENT or str(run_state.current_environment.get("archetype_id", "")) != "small_underground_casino" or str(run_state.current_environment.get("current_layer_id", "")) != "back_room":
		return false
	for record in records:
		if typeof(record) == TYPE_DICTIONARY and str(record.get("object_id", "")) == "environment_layer:casino" and str(record.get("presentation_mode", "room")) == "room" and bool(record.get("enabled", false)) and not bool(record.get("room_geometry_rejected", false)):
			return false
	return true


func _refresh_crew_room_recovery_control() -> void:
	var needed := false
	if run_state != null and current_screen == SCREEN_ENVIRONMENT and str(run_state.current_environment.get("archetype_id", "")) == "small_underground_casino" and str(run_state.current_environment.get("current_layer_id", "")) == "back_room":
		needed = _crew_room_needs_recovery(_interactable_object_view_list())
	if not needed:
		if is_instance_valid(crew_room_recovery_button): crew_room_recovery_button.hide()
		return
	if not is_instance_valid(crew_room_recovery_button):
		crew_room_recovery_button = _button("Room unavailable - Return to casino", Callable(self, "_recover_crew_room_exit"))
		crew_room_recovery_button.name = "CrewRoomRecovery"
		crew_room_recovery_button.z_index = 100
		run_screen.add_child(crew_room_recovery_button)
		crew_room_recovery_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		crew_room_recovery_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		crew_room_recovery_button.position.y = 80
	crew_room_recovery_button.show()
	run_screen.move_child(crew_room_recovery_button, -1)


func _recover_crew_room_exit() -> bool:
	if generator == null or not _crew_room_needs_recovery(_interactable_object_view_list()) or input_policy.guard_player_input_route(true, "travel"):
		return false
	var result := generator.recover_punchline_back_room_exit(run_state)
	_show_message(str(result.get("message", "The room could not be recovered; your run was kept intact.")))
	if bool(result.get("ok", false)):
		clear_interaction_focus()
		_queue_room_publication_check()
		_autosave_foundation_run("Returned to casino; progress kept.")
	_refresh()
	return bool(result.get("ok", false))


func _refresh_after_environment_selection() -> void:
	if run_state == null or current_screen == SCREEN_START or current_game != null:
		_refresh()
		return
	status_hud.apply_hud_mode_visibility()
	if run_state.is_tutorial_run():
		coach_guidance.defer_boundary_refresh()


func _refresh_after_game_selection() -> void:
	if run_state == null or current_screen != SCREEN_GAME or current_game == null:
		_refresh()
		return
	_invalidate_run_screen_layout()
	_refresh_world_header()
	status_hud.apply_hud_mode_visibility()
	_render_foundation_snapshots()
	_schedule_action_panel_refresh()
	_refresh_talk_dock()
	_schedule_game_coach_refresh_after_draw()


func _refresh_after_embedded_game_action(embeds_result_feedback: bool = false, action_boundary_preflight_complete: bool = false) -> void:
	_request_crystal_ball_refresh()
	if run_state == null or current_screen != SCREEN_GAME or current_game == null:
		_refresh()
		return
	_note_web_blackjack_presentation_work()
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	var debug_enabled := not debug_timing.is_empty()
	var debug_stage_started_usec := Time.get_ticks_usec() if debug_enabled else 0
	_invalidate_run_screen_layout()
	var world_header_context_key := _embedded_world_header_context_key()
	if not action_boundary_preflight_complete:
		_evaluate_run_terminal_state()
	if debug_enabled:
		debug_timing["refresh_terminal"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	if current_screen != SCREEN_GAME or current_game == null:
		_refresh()
		return
	if world_header_context_key != _embedded_world_header_context_key():
		_refresh_world_header()
	if not action_boundary_preflight_complete:
		_refresh_embedded_action_hud()
	if debug_enabled:
		debug_timing["refresh_hud"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	if embeds_result_feedback:
		if environment_result_panel != null:
			environment_result_panel.visible = false
	else:
		_refresh_environment_result_feedback()
	if debug_enabled:
		debug_timing["refresh_feedback"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	var incremental_snapshot_used := _render_embedded_action_snapshot_patch()
	if not incremental_snapshot_used:
		embedded_full_snapshot_fallback_count += 1
		_render_foundation_snapshots()
	if debug_enabled:
		var snapshot_refresh_usec := Time.get_ticks_usec() - debug_stage_started_usec
		debug_timing["refresh_snapshots"] = snapshot_refresh_usec
		debug_timing["refresh_snapshot_patch"] = snapshot_refresh_usec if incremental_snapshot_used else 0
		debug_timing["refresh_snapshot_full_fallback"] = 0 if incremental_snapshot_used else snapshot_refresh_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	if action_boundary_preflight_complete:
		if status_label != null:
			status_label.text = status_hud.hud_status_text()
		_schedule_deferred_embedded_secondary_refresh()
	else:
		_refresh_embedded_action_talk_music_coach(false)
	if debug_enabled:
		debug_timing["refresh_talk_music_coach"] = Time.get_ticks_usec() - debug_stage_started_usec


func _refresh_embedded_action_hud() -> void:
	var hud_model := status_hud.run_status_hud_model()
	_render_embedded_action_hud_model(hud_model)
	_refresh_active_item_slot()


func _render_embedded_action_hud_model(hud_model: Dictionary) -> void:
	if status_label != null:
		var next_status_text := str(hud_model.get("status_text", ""))
		if status_label.text != next_status_text:
			status_label.text = next_status_text
	if objective_label != null:
		var next_objective_text := str(hud_model.get("objective_text", ""))
		if objective_label.text != next_objective_text:
			objective_label.text = next_objective_text
	if structured_hud != null:
		structured_hud.set_reduce_motion(_reduce_motion_enabled())
		structured_hud.set_compact_mode(ui_style.compact_run_hud_enabled())
		structured_hud.render(hud_model)
	_style_hud_for_recent_consequence()
	if save_status_label != null:
		var next_save_text := str(hud_model.get("save_text", ""))
		if save_status_label.text != next_save_text:
			save_status_label.text = next_save_text
	status_hud.apply_hud_mode_visibility()


func _refresh_embedded_action_talk_music_coach(suppress_acknowledgement_clear: bool) -> void:
	var previous_acknowledgement_suppression := suppress_completed_tutorial_acknowledgement_clear
	if suppress_acknowledgement_clear:
		suppress_completed_tutorial_acknowledgement_clear = true
	_refresh_talk_dock()
	suppress_completed_tutorial_acknowledgement_clear = previous_acknowledgement_suppression
	game_audio.update_music()
	_schedule_game_coach_refresh_after_draw()


func _schedule_deferred_embedded_secondary_refresh() -> void:
	var generation := deferred_embedded_refresh_generation
	call_deferred("_refresh_deferred_embedded_hud_after_frame", generation, run_state, current_game, run_state.current_environment, last_game_result, game_surface_canvas, game_surface_session_generation)


func _await_deferred_embedded_quiet_frame(max_wait_frames: int = 3) -> void:
	var tree := get_tree()
	if tree == null:
		return
	for _frame_index in range(maxi(1, max_wait_frames)):
		await tree.process_frame
		if last_game_surface_realtime_work_frame != Engine.get_process_frames():
			return


func _refresh_deferred_embedded_hud_after_frame(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int) -> void:
	await _await_deferred_embedded_quiet_frame()
	if not _deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
		return
	var started_usec := Time.get_ticks_usec()
	var hud_model := status_hud.run_status_hud_model()
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	if not debug_timing.is_empty():
		debug_timing["refresh_deferred_hud_model"] = Time.get_ticks_usec() - started_usec
	call_deferred("_apply_deferred_embedded_hud_after_frame", generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation, hud_model)


func _apply_deferred_embedded_hud_after_frame(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int, hud_model: Dictionary) -> void:
	await _await_deferred_embedded_quiet_frame()
	if not _deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
		return
	var started_usec := Time.get_ticks_usec()
	if status_label != null:
		var next_status_text := str(hud_model.get("status_text", ""))
		if status_label.text != next_status_text:
			status_label.text = next_status_text
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	if not debug_timing.is_empty():
		debug_timing["refresh_deferred_hud_status"] = Time.get_ticks_usec() - started_usec
	call_deferred("_apply_deferred_embedded_objective_after_frame", generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation, hud_model)


func _apply_deferred_embedded_objective_after_frame(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int, hud_model: Dictionary) -> void:
	await _await_deferred_embedded_quiet_frame()
	if not _deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
		return
	var started_usec := Time.get_ticks_usec()
	if objective_label != null:
		var next_objective_text := str(hud_model.get("objective_text", ""))
		if objective_label.text != next_objective_text:
			objective_label.text = next_objective_text
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	if not debug_timing.is_empty():
		debug_timing["refresh_deferred_hud_objective"] = Time.get_ticks_usec() - started_usec
	call_deferred("_apply_deferred_embedded_structured_hud_after_frame", generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation, hud_model)


func _apply_deferred_embedded_structured_hud_after_frame(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int, hud_model: Dictionary) -> void:
	await _await_deferred_embedded_quiet_frame()
	if not _deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
		return
	var started_usec := Time.get_ticks_usec()
	if structured_hud != null:
		structured_hud.set_reduce_motion(_reduce_motion_enabled())
		structured_hud.set_compact_mode(ui_style.compact_run_hud_enabled())
		structured_hud.render_bankroll(int(hud_model.get("bankroll", 0)))
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	if not debug_timing.is_empty():
		debug_timing["refresh_deferred_hud_bankroll"] = Time.get_ticks_usec() - started_usec
	call_deferred("_apply_deferred_embedded_structured_hud_rest_after_frame", generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation, hud_model)


func _apply_deferred_embedded_structured_hud_rest_after_frame(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int, hud_model: Dictionary) -> void:
	await _await_deferred_embedded_quiet_frame()
	if not _deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
		return
	var started_usec := Time.get_ticks_usec()
	if structured_hud != null:
		structured_hud.render(hud_model)
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	if not debug_timing.is_empty():
		debug_timing["refresh_deferred_hud_structured_rest"] = Time.get_ticks_usec() - started_usec
	call_deferred("_finish_deferred_embedded_hud_after_frame", generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation, hud_model)


func _finish_deferred_embedded_hud_after_frame(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int, hud_model: Dictionary) -> void:
	await _await_deferred_embedded_quiet_frame()
	if not _deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
		return
	var started_usec := Time.get_ticks_usec()
	_style_hud_for_recent_consequence()
	if save_status_label != null:
		var next_save_text := str(hud_model.get("save_text", ""))
		if save_status_label.text != next_save_text:
			save_status_label.text = next_save_text
	status_hud.apply_hud_mode_visibility()
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	if not debug_timing.is_empty():
		debug_timing["refresh_deferred_hud_finish"] = Time.get_ticks_usec() - started_usec
	call_deferred("_refresh_deferred_embedded_talk_after_frame", generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation)


func _refresh_deferred_embedded_talk_after_frame(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int) -> void:
	await _await_deferred_embedded_quiet_frame()
	if not _deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
		return
	var started_usec := Time.get_ticks_usec()
	_refresh_embedded_action_talk_music_coach(true)
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	if not debug_timing.is_empty():
		debug_timing["refresh_deferred_talk_music_coach"] = Time.get_ticks_usec() - started_usec


func _deferred_embedded_secondary_identity_is_current(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int) -> bool:
	return generation == deferred_embedded_refresh_generation \
		and run_state == expected_run \
		and current_game == expected_game \
		and current_screen == SCREEN_GAME \
		and is_same(run_state.current_environment, expected_environment) \
		and is_same(last_game_result, expected_result) \
		and game_surface_canvas == expected_canvas \
		and game_surface_session_generation == expected_session_generation


func _embedded_world_header_context_key() -> String:
	return "%s|%s|%s" % [
		current_screen,
		current_game.get_id() if current_game != null else "",
		run_state.run_status if run_state != null else "",
	]


func _schedule_game_coach_refresh_after_draw() -> void:
	if game_coach_refresh_scheduled:
		return
	game_coach_refresh_scheduled = true
	game_coach_refresh_delay_frames = 2
	game_coach_transition_wait_frames = 0
	game_coach_refresh_phase = 0


func _advance_game_coach_refresh_after_draw() -> void:
	if not game_coach_refresh_scheduled:
		return
	if game_coach_refresh_delay_frames > 0:
		game_coach_refresh_delay_frames -= 1
		return
	if current_screen != SCREEN_GAME or current_game == null:
		_reset_game_coach_refresh_after_draw()
		return
	if game_coach_refresh_phase == 0:
		var transition_active: bool = game_surface_canvas != null and game_surface_canvas.surface_transition_animation_active()
		if not transition_active:
			coach_guidance.refresh_at_boundary()
			_refresh_talk_dock()
		else:
			game_coach_refresh_phase = 1
			return
	elif game_coach_refresh_phase == 1:
		if game_surface_canvas != null \
				and game_surface_canvas.surface_transition_animation_active() \
				and game_coach_transition_wait_frames < 180:
			game_coach_transition_wait_frames += 1
			return
		game_coach_refresh_phase = 2
		game_coach_refresh_delay_frames = 1
		return
	_reset_game_coach_refresh_after_draw()
	if current_screen != SCREEN_GAME or current_game == null:
		return
	coach_guidance.refresh_at_boundary(true)
	_refresh_talk_dock()


func _reset_game_coach_refresh_after_draw() -> void:
	game_coach_refresh_scheduled = false
	game_coach_refresh_delay_frames = 0
	game_coach_transition_wait_frames = 0
	game_coach_refresh_phase = 0


func _render_start_screen() -> void:
	game_audio.play_main_menu_music()
	if start_screen != null:
		start_screen.visible = true
	if run_screen != null:
		run_screen.visible = false
	main_menu.refresh_start_screen()


func _render_environment_screen() -> void:
	if not script_loader.ensure_run_ui_built():
		return
	_prepare_room_presentation_at_boundary()
	_render_prepared_environment_screen()


func _render_prepared_environment_screen() -> void:
	_render_prepared_environment_header()
	_render_prepared_environment_details()
	_render_foundation_snapshots()
	_render_prepared_environment_overlays()


func _render_prepared_environment_header(show_run: bool = true) -> void:
	if current_screen == SCREEN_START:
		_set_current_screen(SCREEN_ENVIRONMENT)
	if show_run:
		start_screen.hide()
		run_screen.show()
	var game_focus_mode := _is_game_focus_mode()
	_refresh_world_header()
	if action_panel_container != null:
		action_panel_container.visible = false
	if action_heading_label != null:
		action_heading_label.text = "Game surface" if game_focus_mode else "Room objects"
	if action_hint_label != null:
		action_hint_label.text = "Use the visible surface controls. Click the selected action again to resolve." if game_focus_mode else "Click room objects to inspect. Double-click glowing objects to act."
	var hud_model := status_hud.run_status_hud_model()
	status_label.text = str(hud_model.get("status_text", ""))
	if objective_label != null:
		objective_label.text = str(hud_model.get("objective_text", ""))
	if structured_hud != null:
		structured_hud.set_reduce_motion(_reduce_motion_enabled())
		structured_hud.set_compact_mode(ui_style.compact_run_hud_enabled())
		structured_hud.render(hud_model)
	if environment_header != null:
		var scenario_presentation := ScenarioEngine.active_presentation(run_state.current_environment)
		environment_header.render(
			run_state.current_environment,
			str(hud_model.get("goal_text", "")),
			str(scenario_presentation.get("signage_line", ""))
		)
	_style_hud_for_recent_consequence()
	if save_status_label != null:
		save_status_label.text = str(hud_model.get("save_text", ""))
	status_hud.apply_hud_mode_visibility()
	_refresh_active_item_slot()
	_apply_focus_layout()


func _render_prepared_environment_details() -> void:
	_refresh_environment_result_feedback()
	_render_run_report()
	_render_result_panel()


func _render_prepared_environment_overlays() -> void:
	_refresh_talk_dock()
	_schedule_action_panel_refresh()
	_refresh_world_map_overlay()
	game_audio.update_music()


func _refresh_world_header(selected_world_object_override: Dictionary = {}) -> void:
	if run_state == null or title_label == null or summary_label == null:
		return
	var environment := run_state.current_environment
	var game_focus_mode := _is_game_focus_mode()
	if _is_victory_screen():
		var outcome := _run_report_outcome_snapshot()
		title_label.text = str(outcome.get("title", "Victory"))
		summary_label.text = str(outcome.get("how", "The run is complete."))
		summary_label.max_lines_visible = 2
		return
	if _is_failure_screen():
		title_label.text = "Run Failed"
		var pressure := _run_pressure_view()
		summary_label.text = _pressure_status_text(pressure)
		summary_label.max_lines_visible = 2
		return
	if game_focus_mode:
		title_label.text = current_game.get_display_name()
		var game_description := _current_game_description()
		summary_label.text = game_description if not game_description.is_empty() else str(environment.get("display_name", "Game"))
	else:
		var selected_world_object := selected_world_object_override
		if selected_world_object.is_empty() or str(selected_world_object.get("object_id", "")) != selected_object_id:
			selected_world_object = _interactable_object(selected_object_id)
		if selected_world_object.is_empty():
			title_label.text = str(environment.get("display_name", environment.get("id", "Environment")))
			var room_description := str(environment.get("visual_context", {}).get("description", ""))
			summary_label.text = "%s Click objects to inspect; double-click glowing props to act." % room_description if not room_description.is_empty() else "Click objects to inspect; double-click glowing props to act."
		else:
			title_label.text = "%s / %s" % [str(environment.get("display_name", environment.get("id", "Environment"))), str(selected_world_object.get("label", "Object"))]
			summary_label.text = _world_object_summary_text(selected_world_object)
	summary_label.max_lines_visible = 1 if game_focus_mode else 2


func _render_action_panel(focused_object_override: Dictionary = {}) -> void:
	object_panel.rebuild_actions(focused_object_override)


func _schedule_action_panel_refresh(focused_object_override: Dictionary = {}) -> void:
	if not focused_object_override.is_empty():
		pending_action_panel_object = focused_object_override.duplicate(true)
	else:
		pending_action_panel_object = {}
	if action_panel_refresh_scheduled:
		return
	action_panel_refresh_scheduled = true
	action_panel_refresh_generation_counter += 1
	action_panel_refresh_active_generation = action_panel_refresh_generation_counter
	call_deferred("_flush_action_panel_refresh", action_panel_refresh_active_generation)


func _flush_action_panel_refresh(expected_generation: int) -> void:
	if expected_generation != action_panel_refresh_active_generation:
		return
	action_panel_refresh_scheduled = false
	var focused_object := pending_action_panel_object
	pending_action_panel_object = {}
	_render_action_panel(focused_object)


func _render_result_panel() -> void:
	_refresh_consequence_labels()


func _world_object_summary_text(object_data: Dictionary) -> String:
	var parts: Array[String] = []
	for key in ["short_description", "cost_summary", "risk_summary", "action_summary", "disabled_reason"]:
		var text := str(object_data.get(key, "")).strip_edges()
		if text.is_empty():
			continue
		if key == "risk_summary" and not text.begins_with("Risk:"):
			text = "Risk: %s" % text
		parts.append(text)
	if parts.is_empty():
		return "Click another object to inspect, or double-click this one to act."
	return " ".join(parts).left(180)


func _set_current_screen(screen_id: String) -> void:
	var previous_screen := current_screen
	if previous_screen == SCREEN_GAME and screen_id != SCREEN_GAME:
		_scratch_cabinet_entry_art.clear()
	if previous_screen == SCREEN_FAILURE and screen_id != SCREEN_FAILURE and loss_closeout != null:
		loss_closeout.reset()
	if previous_screen == SCREEN_GAME and screen_id != SCREEN_GAME and run_state != null:
		var machine: Dictionary = run_state.current_environment.get("game_states", {}).get("scratch_tickets", {})
		if machine.has("player_pickup_priority"):
			machine["player_pickup_priority"] = false
		if machine.has("line"):
			machine["line"] = ""
	current_screen = screen_id
	if previous_screen != screen_id:
		_request_crystal_ball_refresh()
		_invalidate_run_screen_layout()
	if screen_id == SCREEN_START and previous_screen != SCREEN_START:
		main_menu.refresh_menu_seed_text()
		game_audio.play_main_menu_music()


func _update_procedural_music() -> void:
	game_audio.update_music()


func _run_web_audio_unlock_refresh() -> void:
	game_audio.run_web_audio_unlock_refresh()


func music_fx_state_snapshot() -> Dictionary:
	return game_audio.music_fx_state_snapshot()


func _sync_surface_feature_music_state(surface_state: Dictionary) -> void:
	game_audio.sync_surface_feature_music_state(surface_state)


func _is_game_focus_mode() -> bool:
	return current_game != null


func _is_failure_screen() -> bool:
	return run_state != null and run_state.run_status == RunState.RUN_STATUS_FAILED and current_screen == SCREEN_FAILURE


func _is_victory_screen() -> bool:
	return run_state != null and run_state.run_status == RunState.RUN_STATUS_ENDED and current_screen == SCREEN_VICTORY


func _apply_focus_layout() -> void:
	_apply_run_screen_layout()
	var game_mode := _is_game_focus_mode()
	var failure_mode := _is_failure_screen()
	var victory_mode := _is_victory_screen()
	var terminal_report := failure_mode or victory_mode
	if environment_header != null:
		environment_header.visible = not terminal_report
	var room_focus := game_mode and current_game.uses_room_focus() and not terminal_report
	if room_focus_stage != null:
		room_focus_stage.visible = not terminal_report
		var target := "game:" + current_game_state_key if room_focus else ""
		if ticket_desk != null and ticket_desk.table_open():
			target = RoomFocusStage.TABLE
		elif ticket_desk != null and ticket_desk.sal_machine != null and ticket_desk.sal_machine.visible:
			target = "sal_ticket_machine"
		room_focus_stage.focus(target, _reduce_motion_enabled())
	if environment_canvas != null:
		environment_canvas.visible = (not game_mode or room_focus) and not terminal_report
		environment_canvas.custom_minimum_size = ENVIRONMENT_CANVAS_MIN_SIZE
		environment_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if game_surface_canvas != null:
		game_surface_canvas.visible = game_mode and not terminal_report
		game_surface_canvas.custom_minimum_size = GAME_SURFACE_FOCUSED_MIN_SIZE if game_mode else GAME_SURFACE_PREVIEW_MIN_SIZE
		game_surface_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if run_report_screen != null:
		run_report_screen.visible = terminal_report and not _victory_checkout_active() and not _loss_closeout_pending()
		run_report_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if terminal_report and environment_result_panel != null:
		environment_result_panel.visible = false


func _apply_run_screen_layout() -> void:
	if run_screen == null or run_hud_panel == null or visual_panel_container == null:
		return
	var screen_size := run_screen.size
	if screen_size.x <= 0.0 or screen_size.y <= 0.0:
		if not is_inside_tree():
			return
		screen_size = get_viewport_rect().size
	if screen_size.x <= 0.0 or screen_size.y <= 0.0:
		return
	if not run_layout_dirty and run_layout_last_screen_size == screen_size:
		return
	var portrait := MobileViewportPolicyScript.portrait_layout(screen_size)
	FoundationScreenBuilderScript.apply_portrait_run_layout(self, portrait, screen_size.x)
	var terminal_report := _is_failure_screen() or _is_victory_screen()
	run_hud_panel.visible = not terminal_report
	var info_height := 0.0 if terminal_report else RUN_INFO_MIN_HEIGHT
	run_hud_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	run_hud_panel.offset_left = 0.0
	run_hud_panel.offset_top = 0.0
	run_hud_panel.offset_right = 0.0
	run_hud_panel.offset_bottom = -(screen_size.y - info_height)
	run_hud_panel.custom_minimum_size = Vector2.ZERO
	run_hud_panel.size_flags_vertical = Control.SIZE_FILL
	visual_panel_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	visual_panel_container.offset_left = 0.0
	visual_panel_container.offset_top = info_height
	visual_panel_container.offset_right = 0.0
	visual_panel_container.offset_bottom = 0.0
	visual_panel_container.custom_minimum_size = Vector2.ZERO
	visual_panel_container.size_flags_vertical = Control.SIZE_FILL
	if environment_canvas != null:
		environment_canvas.custom_minimum_size = ENVIRONMENT_CANVAS_MIN_SIZE
	if game_surface_canvas != null:
		game_surface_canvas.custom_minimum_size = GAME_SURFACE_FOCUSED_MIN_SIZE
	run_layout_last_screen_size = screen_size
	run_layout_dirty = false


func _invalidate_run_screen_layout() -> void:
	run_layout_dirty = true


func _render_run_report() -> void:
	if not _rourke_resolution.is_empty() and int(_rourke_resolution.get("step", -1)) <= 6 and run_state != null and run_state.is_terminal():
		_rourke_resolution["terminal_presentation_pending"] = true
		return
	if run_report_screen == null:
		return
	var terminal := _is_failure_screen() or _is_victory_screen()
	var checkout := terminal and _victory_checkout_active()
	var loss_pending := terminal and _loss_closeout_pending()
	run_report_screen.visible = terminal and not checkout and not loss_pending
	if victory_checkout != null:
		if checkout:
			victory_checkout.show()
		elif victory_checkout.visible:
			victory_checkout.reset()
	if not terminal or run_state == null:
		return
	var bag_reward_key := JSON.stringify({
		"pending": run_state.pending_bag_markers(),
		"grants": run_state.narrative_flags.get(CollectionDropServiceScript.GRANTS_FLAG, []),
		"selected": run_state.narrative_flags.get(CollectionDropService.SELECTED_FLAG, ""),
		"flushed": run_state.narrative_flags.get(CollectionDropServiceScript.FLUSHED_FLAG, false),
		"take_home_item_extracted": run_state.narrative_flags.get(RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG, false),
		"take_home_item_id": run_state.narrative_flags.get(RunReportViewModelScript.TAKE_HOME_ITEM_ID_FLAG, ""),
		"inventory": run_state.inventory,
	})
	var key := "%s|%s|%s|%s|%d|%d|%d|%d|%d" % [run_state.seed_text, run_state.run_status, run_state.run_failure_reason, str(run_state.narrative_flags.get("demo_victory_route", "")), run_state.story_log_entry_count(), run_state.heat_history.size(), run_state.rng_state, run_state.bankroll, hash(bag_reward_key)]
	if key == run_report_model_key:
		return
	run_report_model_key = key
	var run_data: Dictionary = RunReportViewModelScript.snapshot_run(run_state)
	run_data["terminal_score"] = run_state.terminal_score_summary()
	run_report_model = RunReportViewModelScript.build(run_data, {
		"outcomes": RunReportViewModelScript.load_outcome_registry(),
		"items": RunReportViewModelScript.catalog_by_id(library.items if library != null else []),
		"games": RunReportViewModelScript.catalog_by_id(library.games if library != null else []),
	})
	if loss_pending:
		loss_closeout.present(run_report_model.outcome)
		return
	if checkout:
		var route := str(run_state.narrative_flags.get("demo_victory_route", ""))
		var prize_only := victory_prize_intro_run_id == run_state.get_instance_id()
		var reward: Dictionary = run_report_model.meta_reward
		if RunState.is_night_bus_victory(run_state.run_status, run_state.narrative_flags) or (prize_only and not reward.has("prize")):
			reward = _victory_prize_from_run(route)
		victory_checkout.present(run_state.get_instance_id(), route,
			reward, run_report_model.bag_reward.get("choices", []), run_report_model.take_home_item_reward.get("choices", []),
			_reduce_motion_enabled(), not collection_drop_service.terminal_special_outcome_pending(run_state), prize_only)
		return
	run_report_screen.set_reduce_motion(_reduce_motion_enabled())
	run_report_screen.set_small_screen_mode(ui_style.is_small_screen())
	run_report_screen.set_report(run_report_model)


func _loss_closeout_pending() -> bool:
	return _is_failure_screen() and loss_closeout != null and loss_closeout.covers_report(run_state.get_instance_id())


func _victory_checkout_active() -> bool:
	if victory_checkout == null or run_state == null or run_state.run_status != RunState.RUN_STATUS_ENDED:
		return false
	var run_id := run_state.get_instance_id()
	return _terminal_reward_selection_pending() or victory_prize_intro_run_id == run_id \
		or (victory_checkout.receipt_open and victory_checkout.run_id == run_id)


func _victory_prize_from_run(route: String) -> Dictionary:
	if route == RunState.GRAND_CASINO_SHOWDOWN_ROUTE:
		var flags := run_state.narrative_flags
		var cashed := int(flags.get("grand_casino_duel_cashed_chip_amount", 0))
		if cashed > 0:
			return {"prize": "%d Grand Casino chips" % cashed, "detail": "Cashed out by Linda at the Cage."}
		var uncashed := int(flags.get("grand_casino_uncashed_chip_amount", 0))
		if uncashed > 0:
			return {"prize": "%d Grand Casino chips" % uncashed, "detail": "Carried out uncashed through the service door."}
		var final_stack := int(run_state.grand_casino_duel_status().get("player_stack", 0))
		return {"prize": "%d duel chips" % final_stack, "detail": "Final stack at Rourke’s table."}
	return {"prize": "Gold Players Card", "detail": "Awarded by Linda at the Cage."}


func _retry_victory_checkout() -> void:
	if not _process_terminal_meta_bag_drops():
		victory_checkout.show_error(save_status_message)
		return
	run_report_model_key = ""
	_render_run_report()


func _checkout_victory_keepsake(kind: String, id: String) -> void:
	if not _terminal_reward_selection_pending() or not _process_terminal_meta_bag_drops():
		victory_checkout.show_error(save_status_message)
		return
	var result := _persist_victory_bag_claim(id) if kind == "offer" else _persist_victory_container_claim(id)
	if not result.get("ok", false) or _terminal_reward_selection_pending():
		victory_checkout.show_error(str(result.get("message", "Choose your keepsake again.")))
		return
	var kept_id := str(run_state.narrative_flags.get(RunReportViewModelScript.TAKE_HOME_ITEM_ID_FLAG, ""))
	var kept := str(library.item(kept_id).get("display_name", kept_id)) if not kept_id.is_empty() else ""
	if kept.is_empty():
		var lines: Array = run_state.narrative_flags.get(CollectionDropService.GRANTS_FLAG, [])
		kept = str(lines.front()).trim_suffix(".") if not lines.is_empty() else str(victory_checkout.selected.get("title", ""))
	victory_checkout.show_receipt(kept)
	run_report_model_key = ""


func _event_inline_response_actions(event_id: String, choices: Array) -> Array:
	return object_panel.event_inline_response_actions(event_id, choices)


func _resolve_game_action(action_id: String, skip_stake_validation: bool = false, preserve_surface_ui_state: bool = false, wager_confirmed: bool = false, resolved_surface_ui_state: Dictionary = {}, input_route_guarded: bool = false, stake_override: int = 0, authority_delivery: Dictionary = {}, authority_prepared: Dictionary = {}) -> void:
	if action_id.is_empty() or current_game == null:
		return
	var current_action_uses_authority := _current_game_uses_action_authority()
	var resolved_action_authority_script: Script = ActionAuthorityScript if current_action_uses_authority else null
	if _deferred_embedded_refresh_blocks_current_surface_input():
		deferred_embedded_refresh_blocked_surface_input_count += 1
		return
	if not wager_confirmed and not input_route_guarded and input_policy.guard_player_input_route():
		return
	if current_action_uses_authority and not authority_delivery.is_empty():
		if str(authority_delivery.get("action_id", "")) != action_id:
			_sealed_action_host_rollback_pending_delivery()
			var mismatch_message := PlayerTextScript.resolve("sealed_action.stale") if bool(action_authority_contract.get("automatic_pending_recovery", false)) else PlayerTextScript.resolve("sealed_action.mismatch", {
				"provider_label": current_game.get_display_name(),
			})
			_show_message(mismatch_message)
			_refresh()
			return
		if authority_prepared.is_empty():
			var early_replay := _sealed_action_host_cached_replay(authority_delivery)
			if not early_replay.is_empty():
				if early_replay.has(resolved_action_authority_script.HOST_REPLAY_KEY) and _sealed_action_host_present_cached_replay(early_replay):
					return
				_sealed_action_host_rollback_pending_delivery()
				_show_message(str(early_replay.get("message", PlayerTextScript.resolve("sealed_action.failed_closed"))))
				_refresh()
				return
	var debug_coin_pusher_host := bool(resolved_surface_ui_state.get("coin_pusher_debug_profile_stages", false))
	var debug_host_started_usec := Time.get_ticks_usec() if debug_coin_pusher_host else 0
	var debug_host_stage_started_usec := debug_host_started_usec
	var debug_host_timing: Dictionary = {}
	var rendered_stake_view: Dictionary = {}
	var rendered_action_state: Dictionary = {}
	if game_surface_canvas != null:
		rendered_action_state = game_surface_canvas.realtime_surface_state()
		var rendered_stake_value: Variant = rendered_action_state.get("surface_action_stake_view", {})
		if str(rendered_action_state.get("game_id", "")) == current_game.get_id() \
				and typeof(rendered_stake_value) == TYPE_DICTIONARY:
			rendered_stake_view = rendered_stake_value
	var current_stake_range := _stake_range(rendered_stake_view)
	var has_sealed_delivery_stake := current_action_uses_authority \
			and not authority_delivery.is_empty() \
			and authority_delivery.has("stake")
	var stake := maxi(0, int(authority_delivery.get("stake", 0))) if has_sealed_delivery_stake else (stake_override if stake_override > 0 else (_selected_stake_for_range(current_stake_range) if bool(current_stake_range.get("has_valid", false)) else selected_stake))
	if stake <= 0 and not has_sealed_delivery_stake:
		stake = _default_stake()
	var stake_is_valid := bool(current_stake_range.get("has_valid", false)) \
			and stake >= int(current_stake_range.get("min", 1)) \
			and stake <= int(current_stake_range.get("max", 1))
	if not skip_stake_validation and not stake_is_valid:
		_show_message("Stake must be between %d and %d." % [int(current_stake_range.get("min", 1)), int(current_stake_range.get("max", 1))])
		return
	if bool(current_stake_range.get("has_valid", false)):
		selected_stake = stake
	var action_surface_ui_state := resolved_surface_ui_state if not resolved_surface_ui_state.is_empty() else _current_game_surface_ui_state()
	if not rendered_action_state.is_empty() and rendered_action_state.has("surface_action_bindings"):
		action_surface_ui_state = action_surface_ui_state.duplicate(false)
		action_surface_ui_state["surface_action_bindings"] = rendered_action_state.get("surface_action_bindings", {})
	var sealed_skip_preview := current_action_uses_authority and skip_stake_validation \
			and not authority_delivery.is_empty() and action_id != "deal_baccarat"
	var wager_cost := 0 if sealed_skip_preview else _wager_cost_for_action(action_id, stake, action_surface_ui_state)
	if not wager_confirmed and _wager_needs_final_bankroll_confirmation(current_game, action_id, stake, wager_cost, action_surface_ui_state):
		_pause_repeating_surface_action_for_wager_confirmation()
		_show_wager_confirmation_popup(action_id, stake, wager_cost, skip_stake_validation, preserve_surface_ui_state)
		return
	var debug_rollback_started_usec := Time.get_ticks_usec() if debug_coin_pusher_host else 0
	var compact_action_rollback := current_game.host_action_rollback_snapshot(action_id, run_state, run_state.current_environment)
	var uses_compact_action_rollback := bool(compact_action_rollback.get("supported", false))
	# Publish only validated action candidates.
	var authority_owns_action_rollback := current_action_uses_authority
	var boundary_rollback_run := {} if authority_owns_action_rollback else run_state.capture_runtime_rollback()
	if debug_coin_pusher_host:
		debug_host_timing["host_rollback_snapshot"] = Time.get_ticks_usec() - debug_rollback_started_usec
	var boundary_rollback_deferred_failure := run_state.defer_next_bankroll_zero_failure
	var confirmed_all_in_wager := wager_confirmed and _wager_needs_final_bankroll_confirmation(current_game, action_id, stake, wager_cost, action_surface_ui_state)
	if confirmed_all_in_wager:
		run_state.begin_deferred_bankroll_zero_resolution()
	var bankroll_before_result := run_state.bankroll
	var rng: RngStream
	var result: Dictionary
	if debug_coin_pusher_host:
		debug_host_timing["host_pre_module"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if current_action_uses_authority:
		result = _sealed_action_host_resolve_intent(action_id, stake, authority_delivery, authority_prepared)
	else:
		var wager_funding := run_state.fund_grand_casino_wager(current_game.get_id(), wager_cost, run_state.current_environment)
		if not bool(wager_funding.get("ok", false)):
			if confirmed_all_in_wager:
				run_state.clear_deferred_bankroll_zero_resolution()
			_show_message(str(wager_funding.get("message", "You do not have enough cash or chips for that wager.")))
			_refresh()
			return
		action_surface_ui_state = action_surface_ui_state.duplicate(false)
		action_surface_ui_state["_host_wager_funding"] = wager_funding.duplicate(false)
		bankroll_before_result = run_state.bankroll
		rng = run_state.create_rng()
		result = current_game.resolve_with_context(action_id, stake, run_state, run_state.current_environment, rng, action_surface_ui_state)
	if debug_coin_pusher_host:
		debug_host_timing["host_module_resolve"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if current_action_uses_authority and not bool(result.get("ok", false)):
		var automatic_recovery := _sealed_action_host_rollback_pending_delivery()
		if not bool(automatic_recovery.get("ok", false)):
			push_error("Blackjack could not restore its prior table state after a rejected action: %s" % str(automatic_recovery.get("diagnostic_detail", automatic_recovery.get("error_code", "unknown"))))
		elif bool(automatic_recovery.get("handled", false)):
			result["ui_state"] = automatic_recovery.get("ui_state", {})
			result["preserve_surface_ui_state"] = true
	if resolved_action_authority_script != null and result.has(resolved_action_authority_script.HOST_REPLAY_KEY):
		if not _sealed_action_host_present_cached_replay(result):
			result = _sealed_action_host_rejection("invalid_cache", "Sealed action replay did not match the canonical committed response.", str(result.get(resolved_action_authority_script.HOST_REQUEST_KEY, "")))
		else:
			return
	if bool(result.get("ok", false)):
		foreground_game_action_runtime_quiet_pending = true
		_note_web_blackjack_presentation_work()
	if bool(result.get("ok", false)):
		if result.get("game_id") == "scratch_tickets" and result.get("action_id") == "buy_scratch_ticket":
			var new_prints := _save_new_print_discoveries(result.get("scratch_purchased_tickets", []))
			if ticket_desk != null: ticket_desk.announce_discoveries(new_prints)
		var scratch_completion: Dictionary = _record_scratch_ticket_discovery(str(result.get("scratch_discovered_type_id", "")))
		if not scratch_completion.is_empty():
			var completion_message := str(scratch_completion.get("message", "")).strip_edges()
			if not completion_message.is_empty():
				var original_message := str(result.get("message", "")).strip_edges()
				result["message"] = completion_message if original_message.is_empty() else "%s %s" % [original_message, completion_message]
				var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
				deltas = deltas.duplicate(true)
				var messages := JsonCoerceScript._copy_array(deltas.get("messages", []))
				messages.append(completion_message)
				deltas["messages"] = messages
				result["deltas"] = deltas
	if confirmed_all_in_wager:
		result["defer_bankroll_zero_failure"] = true
	var result_updates_surface_ui := result.has("ui_state") and typeof(result.get("ui_state")) == TYPE_DICTIONARY
	if result_updates_surface_ui:
		_store_current_game_surface_ui_state(result.get("ui_state", {}) as Dictionary)
		preserve_surface_ui_state = bool(result.get("preserve_surface_ui_state", true))
	if debug_coin_pusher_host:
		debug_host_timing["host_result_preapply"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if bool(result.get("ok", false)) and (resolved_action_authority_script == null or not bool(result.get(resolved_action_authority_script.HOST_COMMITTED_KEY, false))):
		var debug_turn_started_usec := Time.get_ticks_usec() if debug_coin_pusher_host else 0
		if not result.get("continues_paid_attempt", false) and not _advance_environment_turns_checked(1, debug_host_timing if debug_coin_pusher_host else {}):
			if uses_compact_action_rollback:
				if not current_game.restore_host_action_rollback(compact_action_rollback, run_state, run_state.current_environment):
					run_state.restore_runtime_rollback(boundary_rollback_run)
					var rollback_failure: Dictionary = current_game.call("host_action_rollback_failure_payload") as Dictionary if current_game.has_method("host_action_rollback_failure_payload") else {}
					push_error("Game module failed to restore its declared compact host-action rollback token; full fallback applied: %s" % JSON.stringify(rollback_failure))
			elif not authority_owns_action_rollback:
				run_state.restore_runtime_rollback(boundary_rollback_run)
			run_state.defer_next_bankroll_zero_failure = boundary_rollback_deferred_failure
			_refresh_runtime_environment_views()
			return
		if debug_coin_pusher_host:
			debug_host_timing["host_advance_turn"] = Time.get_ticks_usec() - debug_turn_started_usec
		if bool(result.get("host_apply_result", false)):
			var debug_apply_started_usec := Time.get_ticks_usec() if debug_coin_pusher_host else 0
			GameModule.apply_result(run_state, result, rng)
			if debug_coin_pusher_host:
				debug_host_timing["host_apply_result"] = Time.get_ticks_usec() - debug_apply_started_usec
	elif confirmed_all_in_wager:
		run_state.clear_deferred_bankroll_zero_resolution()
	if debug_coin_pusher_host:
		debug_host_timing["host_turn_and_apply"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if confirmed_all_in_wager and run_state.defer_next_bankroll_zero_failure:
		run_state.clear_deferred_bankroll_zero_resolution()
	var tutorial_dialogue_request := JsonCoerceScript._copy_dict(result.get("tutorial_dialogue_request", {}))
	if not tutorial_dialogue_request.is_empty():
		var tutorial_dialogue_queue_key := str(tutorial_dialogue_request.get("queue_key", ""))
		if bool(tutorial_dialogue_request.get("clear_existing", false)):
			run_state.complete_talk_event_resolution(tutorial_dialogue_queue_key)
		else:
			_enqueue_tutorial_dialogue_without_refresh(
				str(tutorial_dialogue_request.get("dialogue_id", "")),
				str(tutorial_dialogue_request.get("node_id", "")),
				tutorial_dialogue_queue_key,
				str(tutorial_dialogue_request.get("source_kind", "tutorial_intervention")),
				str(tutorial_dialogue_request.get("speaker", "Dealer")),
				bool(tutorial_dialogue_request.get("advance_existing", false))
			)
	var poker_table_talk_request := JsonCoerceScript._copy_dict(result.get("crew_poker_table_talk_request", {}))
	if bool(result.get("ok", false)) and not poker_table_talk_request.is_empty():
		_enqueue_crew_poker_table_talk(poker_table_talk_request)
	var craps_table_talk_request := JsonCoerceScript._copy_dict(result.get("craps_table_talk_request", {}))
	if bool(result.get("ok", false)) and not craps_table_talk_request.is_empty():
		_enqueue_craps_table_talk(craps_table_talk_request)
	var embeds_result_feedback := _current_game_embeds_result_feedback()
	if bool(result.get("ok", false)) and embeds_result_feedback:
		status_hud.begin_presented_bankroll_hold(result, bankroll_before_result, wager_cost)
	last_game_result = FoundationActionViewModelScript.stored_game_result_snapshot(result)
	status_hud.queue_settled_push_feedback(result)
	if bool(result.get("ok", false)):
		var outcome_schedule := game_audio.schedule_game_result_music_outcome(result, action_id)
		if not outcome_schedule.is_empty():
			last_game_result["music_outcome_schedule"] = outcome_schedule
	game_audio.play_result_surface_audio_cue(result)
	game_audio.play_result_drink_audio_cue(result)
	if _current_game_has_table_result_presentation() and bool(result.get("ok", false)):
		pending_all_in_result_terminal_check = (confirmed_all_in_wager or pending_all_in_result_terminal_check) and run_state != null and not run_state.has_liquid_run_funds() and not bool(result.get("won", false))
	elif not _current_game_has_table_result_presentation():
		pending_all_in_result_terminal_check = confirmed_all_in_wager and bool(result.get("ok", false)) and run_state != null and not run_state.has_liquid_run_funds() and not bool(result.get("won", false))
	if not preserve_surface_ui_state:
		game_surface_ui_state = _preserved_game_surface_preference_state(game_surface_ui_state)
	_clear_selected_game_action()
	if embeds_result_feedback:
		_set_current_screen(SCREEN_GAME)
	else:
		_set_current_screen(SCREEN_RESULT)
	_show_message(str(result.get("message", "")))
	if debug_coin_pusher_host:
		debug_host_timing["host_result_routing"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if bool(result.get("ok", false)) and not result.get("continues_paid_attempt", false):
		_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	if debug_coin_pusher_host:
		debug_host_timing["host_autosave_prepare"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
		last_game_result["coin_pusher_debug_host_timing_usec"] = debug_host_timing
	if bool(result.get("ok", false)) \
			and (not result.get("continues_paid_attempt", false) or result.get("action_kind") == "cheat") \
			and _handle_game_action_interruption():
		return
	if debug_coin_pusher_host:
		debug_host_timing["host_post_action_checks"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_stage_started_usec = Time.get_ticks_usec()
	if action_id == "claw_forfeit" and result.get("ok", false) and not run_state.is_terminal():
		_complete_back_to_environment()
		return
	if embeds_result_feedback and current_screen == SCREEN_GAME and current_game != null:
		if game_surface_auto_resolving:
			call_deferred("_refresh_after_embedded_autoplay_action", true)
		elif current_game.defers_embedded_action_presentation_refresh(run_state, run_state.current_environment):
			var preflight_run_state := run_state
			var preflight_game := current_game
			var preflight_environment := run_state.current_environment
			var preflight_session_generation := game_surface_session_generation
			_evaluate_run_terminal_state()
			_clear_completed_tutorial_action_acknowledgements()
			if run_state != preflight_run_state or current_game != preflight_game \
					or current_screen != SCREEN_GAME \
					or not is_same(run_state.current_environment, preflight_environment) \
					or game_surface_session_generation != preflight_session_generation:
				_refresh()
			else:
				_schedule_deferred_embedded_action_refresh(true)
		else:
			_refresh_after_embedded_game_action(true)
	else:
		_refresh()
	if debug_coin_pusher_host:
		debug_host_timing["host_embedded_refresh"] = Time.get_ticks_usec() - debug_host_stage_started_usec
		debug_host_timing["host_total"] = Time.get_ticks_usec() - debug_host_started_usec


func _handle_game_action_interruption() -> bool:
	var interrupted_run := run_state
	var interrupted_room := run_state.current_environment
	var interrupted_session := game_surface_session_generation
	var room_manifest := str(interrupted_room.get("object_manifest_digest", ""))
	if not _apply_post_action_environment_interrupt("game_action"):
		return false
	if current_screen != SCREEN_GAME:
		status_hud.sync_presented_bankroll_to_actual()
	if run_state == interrupted_run \
			and is_same(run_state.current_environment, interrupted_room) \
			and str(interrupted_room.get("object_manifest_digest", "")) == room_manifest \
			and game_surface_session_generation == interrupted_session \
			and status_hud.can_reuse_blackjack_room_presentation():
		_refresh_foundation(0, true)
	else:
		_refresh()
	return true


func _refresh_after_embedded_autoplay_action(embeds_result_feedback: bool = false) -> void:
	if current_screen == SCREEN_GAME and current_game != null:
		_refresh_after_embedded_game_action(embeds_result_feedback)
	else:
		_refresh()


func _schedule_deferred_embedded_action_refresh(embeds_result_feedback: bool) -> void:
	deferred_embedded_refresh_generation += 1
	var generation := deferred_embedded_refresh_generation
	deferred_embedded_refresh_pending = true
	deferred_embedded_refresh_run_state = run_state
	deferred_embedded_refresh_game = current_game
	deferred_embedded_refresh_environment = run_state.current_environment
	deferred_embedded_refresh_result = last_game_result
	deferred_embedded_refresh_canvas = game_surface_canvas
	deferred_embedded_refresh_game_state_key = current_game_state_key
	deferred_embedded_refresh_surface_session_generation = game_surface_session_generation
	call_deferred("_refresh_after_deferred_embedded_action_frame", generation, embeds_result_feedback)


func _refresh_after_deferred_embedded_action_frame(generation: int, embeds_result_feedback: bool) -> void:
	var tree := get_tree()
	if tree == null:
		if generation == deferred_embedded_refresh_generation:
			_clear_deferred_embedded_action_refresh()
		return
	await _await_deferred_embedded_quiet_frame()
	if generation != deferred_embedded_refresh_generation or not deferred_embedded_refresh_pending:
		return
	if not _deferred_embedded_action_refresh_identity_is_current():
		_clear_deferred_embedded_action_refresh()
		return
	var deferred_refresh_started_usec := Time.get_ticks_usec()
	_clear_deferred_embedded_action_refresh()
	_refresh_after_embedded_game_action(embeds_result_feedback, true)
	var debug_timing_value: Variant = last_game_result.get("coin_pusher_debug_host_timing_usec", {})
	if typeof(debug_timing_value) == TYPE_DICTIONARY and not (debug_timing_value as Dictionary).is_empty():
		(debug_timing_value as Dictionary)["host_deferred_embedded_refresh"] = Time.get_ticks_usec() - deferred_refresh_started_usec


func _deferred_embedded_action_refresh_identity_is_current() -> bool:
	return run_state != null \
			and run_state == deferred_embedded_refresh_run_state \
			and current_game != null \
			and current_game == deferred_embedded_refresh_game \
			and current_screen == SCREEN_GAME \
			and is_same(run_state.current_environment, deferred_embedded_refresh_environment) \
			and is_same(last_game_result, deferred_embedded_refresh_result) \
			and game_surface_canvas == deferred_embedded_refresh_canvas \
			and current_game_state_key == deferred_embedded_refresh_game_state_key \
			and game_surface_session_generation == deferred_embedded_refresh_surface_session_generation


func _clear_deferred_embedded_action_refresh() -> void:
	deferred_embedded_refresh_pending = false
	deferred_embedded_refresh_run_state = null
	deferred_embedded_refresh_game = null
	deferred_embedded_refresh_environment = {}
	deferred_embedded_refresh_result = {}
	deferred_embedded_refresh_canvas = null
	deferred_embedded_refresh_game_state_key = ""
	deferred_embedded_refresh_surface_session_generation = 0


func _invalidate_deferred_embedded_action_refresh() -> void:
	deferred_embedded_refresh_generation += 1
	_clear_deferred_embedded_action_refresh()


func _result_presentation_message(result: Dictionary) -> String:
	var post_message := str(result.get("post_resolution_message", "")).strip_edges()
	if not post_message.is_empty():
		return post_message
	return str(result.get("message", ""))


func _result_consumed_alcohol(result: Dictionary) -> bool:
	if result.is_empty() or not bool(result.get("ok", false)):
		return false
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	return int(deltas.get("alcohol_intake", result.get("alcohol_intake", 0))) > 0


func confirm_pending_wager_action() -> void:
	if pending_wager_confirm_action_id.is_empty():
		popup_choices.hide_event_choice_popup()
		return
	var slot_auto_confirmation := not pending_slot_auto_wager_context.is_empty()
	if slot_auto_confirmation and not _pending_slot_auto_wager_is_current():
		popup_choices.hide_event_choice_popup()
		_show_message("The bet or bankroll changed. Choose your bet again.")
		_refresh()
		return
	var action_id := pending_wager_confirm_action_id
	var confirmed_stake := pending_wager_confirm_stake if slot_auto_confirmation else 0
	var skip_stake_validation := pending_wager_confirm_skip_stake_validation
	var preserve_surface_ui_state := pending_wager_confirm_preserve_surface_ui_state
	var source_game_id := pending_wager_confirm_source_game_id
	var source_game_state_key := pending_wager_confirm_source_game_state_key
	_clear_pending_wager_confirmation()
	popup_choices.hide_event_choice_popup()
	var source_is_foreground := false
	if not source_game_id.is_empty() and current_game != null and source_game_id == current_game.get_id():
		var foreground_state_key := current_game_state_key.strip_edges()
		if foreground_state_key.is_empty():
			foreground_state_key = _environment_active_game_state_key(run_state.current_environment, source_game_id)
		source_is_foreground = source_game_state_key.strip_edges().is_empty() or source_game_state_key == foreground_state_key
	if not source_game_id.is_empty() and not source_is_foreground:
		_resolve_environment_runtime_wager_action(source_game_id, action_id, true, source_game_state_key)
	else:
		_resolve_game_action(action_id, skip_stake_validation, preserve_surface_ui_state, true, {}, false, confirmed_stake)


func _pending_slot_auto_wager_is_current() -> bool:
	var context := pending_slot_auto_wager_context
	if run_state == null or current_game == null or context.get("run") != run_state or context.get("game") != current_game:
		return false
	return str(context.get("environment_id", "")) == str(run_state.current_environment.get("id", "")) \
		and str(context.get("state_key", "")) == current_game_state_key \
		and int(context.get("session", -1)) == game_surface_session_generation \
		and int(context.get("bankroll", -1)) == run_state.bankroll \
		and int(context.get("cost", -1)) == _wager_cost_for_action(pending_wager_confirm_action_id, pending_wager_confirm_stake)


func cancel_pending_wager_confirmation() -> void:
	var sealed_cancel_command := _pending_wager_sealed_cancel_command()
	if not sealed_cancel_command.is_empty() and not bool(sealed_cancel_command.get("handled", false)):
		_show_message(str(sealed_cancel_command.get("message", "The pending wager could not be canceled safely.")))
		return
	popup_choices.hide_event_choice_popup()
	if bool(sealed_cancel_command.get("handled", false)):
		_apply_game_surface_command(sealed_cancel_command, -1, false, false, true)
	else:
		_show_message("All-in wager canceled. Choose a smaller stake or another action.")
		_refresh()


func _pending_wager_sealed_cancel_command() -> Dictionary:
	if pending_wager_confirm_action_id.is_empty() or run_state == null or not pending_wager_confirm_source_game_id.is_empty() \
			or not _current_game_uses_action_authority():
		return {}
	var ledger := _sealed_action_host_ledger(run_state, false, false)
	var pending: Dictionary = ledger.get("pending_delivery", {}) if typeof(ledger.get("pending_delivery", {})) == TYPE_DICTIONARY else {}
	if pending.is_empty():
		return {}
	if bool(action_authority_contract.get("automatic_pending_recovery", false)):
		var automatic_recovery := _sealed_action_host_rollback_pending_delivery()
		if bool(automatic_recovery.get("handled", false)):
			automatic_recovery["message"] = "All-in wager canceled. Choose a smaller stake or another action."
		return automatic_recovery
	var cancel_actions: Array = action_authority_contract.get("cancel_surface_actions", []) if typeof(action_authority_contract.get("cancel_surface_actions", [])) == TYPE_ARRAY else []
	if cancel_actions.is_empty() or str(cancel_actions[0]).is_empty():
		return _sealed_action_host_rejection("invalid_intent", "The sealed provider has no cancellation action.", str(pending.get("request_key", "")))
	return _sealed_action_host_surface_intent(str(cancel_actions[0]), 0, false, _current_game_surface_input_time_msec())


func _wager_cost_for_action(action_id: String, stake: int, surface_ui_state: Dictionary = {}) -> int:
	if current_game == null or run_state == null:
		return 0
	if _current_game_uses_action_authority():
		return _sealed_action_host_preview_wager_cost(action_id, stake)
	var resolved_ui_state := surface_ui_state if not surface_ui_state.is_empty() else _current_game_surface_ui_state()
	return maxi(0, current_game.wager_cost_for_context(action_id, stake, run_state, run_state.current_environment, resolved_ui_state))


func _wager_needs_final_bankroll_confirmation(game: GameModule, action_id: String, stake: int, wager_cost: int, ui_state: Dictionary = {}, environment_data: Dictionary = {}) -> bool:
	if run_state == null or game == null or wager_cost <= 0:
		return false
	var wager_environment := environment_data if not environment_data.is_empty() else run_state.current_environment
	var guaranteed_return := maxi(0, game.minimum_wager_return_for_context(
		action_id,
		stake,
		wager_cost,
		run_state,
		wager_environment,
		ui_state
	))
	var wager_balance := run_state.wager_capacity_for_game(game.get_id(), wager_environment)
	return wager_balance > 0 and wager_cost <= wager_balance and wager_balance - wager_cost + guaranteed_return <= 0


func _pause_environment_runtime_for_wager_confirmation(game: GameModule, _game_id: String, environment_data: Dictionary = {}) -> void:
	if game == null or run_state == null:
		return
	var wager_environment := environment_data if not environment_data.is_empty() else run_state.current_environment
	var command := game.surface_pause_repeating_action_for_confirmation({}, run_state, wager_environment)
	if not command.is_empty() and bool(command.get("handled", false)):
		_show_message(str(command.get("message", "Autoplay paused for confirmation.")))


func _resolve_environment_runtime_wager_action(game_id: String, action_id: String, wager_confirmed: bool = false, state_key: String = "") -> void:
	if run_state == null or library == null or game_id.is_empty():
		return
	var game := _game_module_for_id(game_id)
	if game == null:
		_show_message("That background game is no longer available.")
		_refresh()
		return
	var boundary_rollback_run := run_state.capture_runtime_rollback()
	var boundary_rollback_deferred_failure := run_state.defer_next_bankroll_zero_failure
	var original_active_game_state_keys := JsonCoerceScript._copy_dict(run_state.current_environment.get("active_game_state_keys", {}))
	var previous_state_key_context := game.transient_state_key_context()
	if not state_key.strip_edges().is_empty():
		game.set_transient_state_key_context(state_key)
		_set_environment_active_game_state_key(run_state.current_environment, game_id, state_key)
	var wager_cost := maxi(0, game.wager_cost_for_context(action_id, 0, run_state, run_state.current_environment, {}))
	var confirmed_all_in_wager := wager_confirmed and _wager_needs_final_bankroll_confirmation(game, action_id, 0, wager_cost, {})
	if confirmed_all_in_wager:
		run_state.begin_deferred_bankroll_zero_resolution()
	var rng := run_state.create_rng()
	var result := game.resolve_with_context(action_id, 0, run_state, run_state.current_environment, rng, {})
	if confirmed_all_in_wager:
		result["defer_bankroll_zero_failure"] = true
	if bool(result.get("ok", false)):
		if not _advance_environment_turns_checked(1):
			run_state.restore_runtime_rollback(boundary_rollback_run)
			run_state.defer_next_bankroll_zero_failure = boundary_rollback_deferred_failure
			game.set_transient_state_key_context(previous_state_key_context)
			_refresh_runtime_environment_views()
			return
		if bool(result.get("host_apply_result", false)):
			GameModule.apply_result(run_state, result, rng)
	elif confirmed_all_in_wager:
		run_state.clear_deferred_bankroll_zero_resolution()
	if confirmed_all_in_wager and run_state.defer_next_bankroll_zero_failure:
		run_state.clear_deferred_bankroll_zero_resolution()
	last_environment_runtime_result = result.duplicate(true)
	if current_game == null:
		last_game_result = result.duplicate(true)
		status_hud.queue_settled_push_feedback(result)
	pending_all_in_result_terminal_check = confirmed_all_in_wager and bool(result.get("ok", false)) and run_state != null and not run_state.has_liquid_run_funds() and not bool(result.get("won", false))
	var runtime_state := game.environment_runtime_state(run_state, run_state.current_environment)
	if bool(runtime_state.get("slot_pending_feature", false)):
		game_audio.play_environment_cue(game_audio.slot_runtime_feature_audio_cue(runtime_state), float(runtime_state.get("slot_feature_audio_volume_db", -1.0)))
		_show_message("%s feature is ready. Open the machine to play it." % game.get_display_name())
	else:
		_show_message(str(result.get("message", "")))
	game.set_transient_state_key_context(previous_state_key_context)
	_restore_environment_active_game_state_keys(run_state.current_environment, original_active_game_state_keys)
	if bool(result.get("ok", false)):
		_advance_alcohol_absorption()
	_autosave_foundation_run("Autosaved.")
	if bool(result.get("ok", false)) and _apply_post_action_environment_interrupt("environment_game"):
		_refresh_runtime_environment_views()
		return
	_refresh_runtime_environment_views()


func set_application_pause_owner(owner: String, paused: bool) -> void:
	input_policy.set_application_pause_owner(owner, paused)


func application_lifecycle_snapshot() -> Dictionary:
	return input_policy.application_lifecycle_snapshot()


func _closing_time_blocks_environment_actions() -> bool:
	if run_state == null or not run_state.closing_time_forced_travel_required():
		return false
	return input_policy.closing_time_state_matches_current_environment() and not _current_wager_activity_incomplete()


func _closing_time_disabled_reason() -> String:
	return input_policy.closing_time_disabled_reason()


func current_overlay_state_snapshot(include_diagnostics: bool = true) -> Dictionary:
	return input_policy.current_overlay_state_snapshot(include_diagnostics)


func _pause_repeating_surface_action_for_wager_confirmation() -> void:
	if current_game == null or run_state == null:
		return
	var command := current_game.surface_pause_repeating_action_for_confirmation(_current_game_surface_ui_state(), run_state, run_state.current_environment)
	if not command.is_empty() and bool(command.get("handled", false)):
		_show_message(str(command.get("message", "Repeating play paused for confirmation.")))


func _wager_confirmation_action_label(action_id: String, source_game_id: String = "") -> String:
	if not source_game_id.is_empty():
		var source_game := _game_module_for_id(source_game_id)
		if source_game != null:
			return "%s autoplay spin" % source_game.get_display_name()
	var action := _available_game_action(action_id, selected_action_kind)
	if action.is_empty():
		action = _available_game_action(action_id, "legal")
	if action.is_empty():
		action = _available_game_action(action_id, "cheat")
	return _action_label(action) if not action.is_empty() else action_id


func _play_environment_audio_cue(cue_id: String, volume_db: float = -1.0, profile_id: String = "crew_world", authority: Dictionary = {}) -> void:
	game_audio.play_environment_cue(cue_id, volume_db, profile_id, authority)


func _on_game_surface_music_cue(cue_id: String, context: Dictionary) -> void:
	game_audio.on_game_surface_music_cue(cue_id, context)


func _ensure_wager_confirmation_controller() -> void:
	if wager_confirmation_controller == null:
		wager_confirmation_controller = WagerConfirmationControllerScript.new()


func _sync_wager_confirmation_controller_to_host() -> void:
	if wager_confirmation_controller == null:
		return
	var state: Dictionary = wager_confirmation_controller.pending_state()
	pending_wager_confirm_action_id = str(state.get("action_id", ""))
	pending_wager_confirm_skip_stake_validation = bool(state.get("skip_stake_validation", false))
	pending_wager_confirm_preserve_surface_ui_state = bool(state.get("preserve_surface_ui_state", false))
	pending_wager_confirm_stake = int(state.get("stake", 0))
	pending_wager_confirm_source_game_id = str(state.get("source_game_id", ""))
	pending_wager_confirm_source_game_state_key = str(state.get("source_game_state_key", ""))


func _show_wager_confirmation_popup(action_id: String, stake: int, wager_cost: int, skip_stake_validation: bool, preserve_surface_ui_state: bool, source_game_id: String = "", source_game_state_key: String = "") -> void:
	if event_choice_popup_overlay == null or event_choice_popup_choices_list == null:
		_show_message("This bet risks your last cash. Click again to confirm.")
		return
	_ensure_wager_confirmation_controller()
	var action_label := _wager_confirmation_action_label(action_id, source_game_id)
	var view: Dictionary = wager_confirmation_controller.configure_confirmation(action_id, stake, wager_cost, skip_stake_validation, preserve_surface_ui_state, source_game_id, action_label, source_game_state_key)
	_sync_wager_confirmation_controller_to_host()
	pending_event_choice_popup_event_id = ""
	pending_event_choice_popup_focus_choice_id = ""
	pending_event_choice_popup_snapshot = (view.get("snapshot", {}) as Dictionary).duplicate(true) if typeof(view.get("snapshot", {})) == TYPE_DICTIONARY else {}
	if event_choice_popup_title_label != null:
		event_choice_popup_title_label.text = str(view.get("title", "All-in wager"))
	if event_choice_popup_summary_label != null:
		event_choice_popup_summary_label.text = str(view.get("summary", ""))
	popup_choices.clear_event_choice_popup_choices()
	for card_value in JsonCoerceScript._copy_array(view.get("cards", [])):
		if typeof(card_value) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = card_value
		var callback := Callable(self, "confirm_pending_wager_action") if str(card.get("action", "")) == "confirm" else Callable(self, "cancel_pending_wager_confirmation")
		_add_wager_confirmation_card(str(card.get("label", "")), str(card.get("text", "")), str(card.get("impact", "")), callback, bool(card.get("primary", false)))
	popup_choices.present_event_choice_popup()


func _add_wager_confirmation_card(label: String, text: String, _impact: String, callback: Callable, primary: bool, badges_value: Variant = [], rendered_event_id: String = "", rendered_choice_id: String = "", full_text: bool = false) -> void:
	if event_choice_popup_choices_list == null:
		return
	var border := VisualStyle.YELLOW if primary else VisualStyle.CYAN_2
	var card := _panel_container(VisualStyle.DARK_2, border)
	if not rendered_event_id.is_empty() and not rendered_choice_id.is_empty():
		card.set_meta("event_id", rendered_event_id)
		card.set_meta("choice_id", rendered_choice_id)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_choice_popup_choices_list.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(stack)
	var heading := _label(label, 16)
	_set_control_font_color(heading, border)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.max_lines_visible = 1
	heading.clip_text = true
	stack.add_child(heading)
	var body := _label(text, 13)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.max_lines_visible = -1 if full_text else EVENT_CHOICE_TEXT_MAX_LINES
	body.clip_text = not (full_text and rendered_event_id in ["crew_planning_table", RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID])
	body.custom_minimum_size.y = EVENT_CHOICE_TEXT_MIN_HEIGHT
	stack.add_child(body)
	object_panel.add_attribute_badge_row(stack, badges_value, 16)
	var button := _button(label, Callable(self, "_activate_event_choice_popup_callback").bind(callback))
	if not rendered_event_id.is_empty() and not rendered_choice_id.is_empty():
		button.set_meta("event_id", rendered_event_id)
		button.set_meta("choice_id", rendered_choice_id)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.clip_text = true
	button.button_down.connect(Callable(self, "_capture_event_choice_popup_button_press").bind(button, callback))
	button.button_up.connect(Callable(self, "_defer_event_choice_popup_button_press_recovery"))
	if primary:
		_style_selected_button(button)
	stack.add_child(button)
	ui_style.apply_accessibility_to_node(card, ui_style.accessibility_font_scale(), ui_style.accessibility_control_scale())
	if _event_choice_popup_is_visible():
		call_deferred("_position_event_choice_popup")
		call_deferred("_focus_first_event_choice")


func _activate_event_choice_popup_callback(callback: Callable) -> void:
	event_choice_popup_activation_serial += 1
	popup_choices.clear_event_choice_popup_button_press()
	if callback.is_valid():
		callback.call()


func _capture_event_choice_popup_button_press(button: Button, callback: Callable) -> void:
	popup_choices.capture_event_choice_popup_button_press(button, callback)


func _defer_event_choice_popup_button_press_recovery() -> void:
	call_deferred("_finish_event_choice_popup_button_press")


func _event_choice_focus_controls() -> Array[Control]:
	return popup_choices.event_choice_focus_controls()


func _focus_first_event_choice() -> void:
	popup_choices.focus_first_event_choice()


func _route_topmost_modal_cancel() -> bool:
	return popup_choices.route_topmost_modal_cancel()


func _on_event_choice_popup_overlay_gui_input(event: InputEvent) -> void:
	popup_choices.on_event_choice_popup_overlay_gui_input(event)


func _finish_event_choice_popup_button_press() -> bool:
	return popup_choices.finish_event_choice_popup_button_press()


func _clear_pending_wager_confirmation() -> void:
	pending_slot_auto_wager_context = {}
	_ensure_wager_confirmation_controller()
	wager_confirmation_controller.clear()
	_sync_wager_confirmation_controller_to_host()


func debug_soak_snapshot() -> Dictionary:
	return view_snapshots.debug_soak_snapshot()


func current_environment_view_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	return _environment_view_snapshot()


func current_game_view_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	return _game_view_snapshot()


func current_consequence_view_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	return _consequence_view_snapshot()


func current_run_report_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	_render_run_report()
	return run_report_model


func current_screen_snapshot() -> Dictionary:
	return view_snapshots.current_screen_snapshot()


func current_coach_snapshot() -> Dictionary:
	return coach_overlay.current_snapshot() if coach_overlay != null else {"visible": false}


func current_start_menu_snapshot() -> Dictionary:
	return view_snapshots.current_start_menu_snapshot()


func current_accessibility_snapshot() -> Dictionary:
	return view_snapshots.current_accessibility_snapshot()


func current_event_choice_popup_snapshot() -> Dictionary:
	return view_snapshots.current_event_choice_popup_snapshot()


func current_talk_dock_snapshot() -> Dictionary:
	return view_snapshots.current_talk_dock_snapshot()


func current_item_found_popup_snapshot() -> Dictionary:
	return view_snapshots.current_item_found_popup_snapshot()


func current_conclusion_animation_snapshot() -> Dictionary:
	var snapshot := conclusion_animation_snapshot.duplicate(true)
	if not snapshot.has("active"):
		snapshot["active"] = false
	snapshot["reduce_motion"] = _reduce_motion_enabled()
	return snapshot


func current_environment_result_feedback_snapshot() -> Dictionary:
	return view_snapshots.current_environment_result_feedback_snapshot()


func current_run_inventory_snapshot() -> Dictionary:
	return view_snapshots.current_run_inventory_snapshot()


func current_run_status_hud_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	var snapshot := status_hud.run_status_hud_model()
	snapshot["presentation"] = structured_hud.current_snapshot() if structured_hud != null else {}
	return snapshot


func current_spatial_interaction_snapshot(include_objects: bool = true) -> Dictionary:
	return view_snapshots.current_spatial_interaction_snapshot(include_objects)


func current_solver_selection() -> Dictionary:
	return {
		"selected_object_id": selected_object_id,
		"loading": (EnvironmentInteractionViewModelScript == null or EnvironmentInteractionControllerScript == null) \
			and run_ui_build_failure_reason.is_empty(),
	}


func hover_interactable_object(object_id: String) -> bool:
	if object_id.is_empty():
		hover_target_id = ""
		return true
	if _interactable_object(object_id).is_empty():
		return false
	hover_target_id = object_id
	return true


func focus_interactable_object(object_id: String, refresh_stale_canvas: bool = true) -> bool:
	if object_id.is_empty():
		clear_interaction_focus(true)
		return true
	var object_data := _interactable_object(object_id)
	var focus_object_id := object_id
	if object_data.is_empty():
		object_data = EnvironmentInteractionControllerScript.interactable_object_hosting_action(self, object_id)
		focus_object_id = str(object_data.get("object_id", ""))
	if object_data.is_empty():
		return false
	return _focus_interactable_object_with_data(focus_object_id, object_data, refresh_stale_canvas)


func focus_interactable_object_from_view(object_data: Dictionary) -> bool:
	var object_id := str(object_data.get("object_id", ""))
	if object_id.is_empty():
		return false
	return _focus_interactable_object_with_data(object_id, object_data, false)


func _focus_interactable_object_with_data(object_id: String, object_data: Dictionary, refresh_stale_canvas: bool = true) -> bool:
	if object_data.is_empty() or str(object_data.get("object_id", "")) != object_id:
		return false
	if input_policy.rourke_call_captures_room_input():
		return false
	selected_object_id = object_id
	focus_target_id = object_id
	current_context_mode = str(object_data.get("object_type", CONTEXT_MODE_ROOM))
	camera_focus_rect = _rect_from_dict(object_data.get("focus_rect", {}))
	camera_focus_point = _vector2_from_dict(object_data.get("focus_point", {}), Vector2(0.5, 0.5))
	if environment_canvas != null:
		if refresh_stale_canvas and _environment_canvas_snapshot_is_stale():
			_render_environment_canvas_snapshot()
		environment_canvas.set_selected_object(object_id)
		if run_state != null:
			_refresh_world_header(object_data)
	if actions_list != null:
		_schedule_action_panel_refresh(object_data)
	_acknowledge_interactable_object_focus(object_id)
	return true


func _acknowledge_interactable_object_focus(object_id: String) -> void:
	var coach_action_id := "focus:%s" % object_id
	coach_guidance.record_tutorial_action_if_authored(coach_action_id)
	if coach_overlay != null and coach_overlay.notify_action(coach_action_id):
		coach_guidance.consume_recorded_tutorial_action(coach_action_id)
	if coach_overlay != null and run_state != null and not run_state.is_tutorial_run():
		coach_guidance.defer_boundary_refresh()
	coach_guidance.sync_talk_dock_coach_avoid_rect()


func activate_interactable_object(object_id: String, from_room_input: bool = false) -> bool:
	if not _room_action_authority_available():
		return false
	if object_id.begins_with("event_response:"):
		return _activate_event_response_action(object_id)
	var presentation_only := object_id.begins_with("event:") or (from_room_input and object_id.begins_with("game:"))
	var caller_rollback := ui_recovery.coach_boundary_snapshot() if presentation_only else ui_recovery.capture()
	ui_recovery.protect_coach_attention(caller_rollback)
	var action_ok := _activate_interactable_object_with_lifecycle_snapshot(object_id, caller_rollback, from_room_input)
	if not action_ok or (_player_map_travel_thread == null and not _player_map_travel_staged):
		ui_recovery.commit_coach_attention(caller_rollback)
	return action_ok


func _character_offer_home_matches(state: RunState, home_node_id: String) -> bool:
	if state == null or home_node_id.is_empty() or not state.home_is_active() or not state.has_world_map():
		return false
	if str(state.home_state.get("home_node_id", "")).strip_edges() != home_node_id:
		return false
	var home_node := WorldMapScript.node_metadata_by_id(state.world_map, home_node_id)
	return not home_node.is_empty() and not bool(home_node.get("home_lost", false))


func _character_offer_comped_route(route: Dictionary) -> Dictionary:
	var result := route.duplicate(true)
	result["cost"] = 0
	result["base_cost"] = 0
	return result


func _character_offer_is_ride(offer: Dictionary) -> bool:
	return bool(offer.get("free_home_ride", false)) or not str(offer.get("ride_target_node_id", "")).strip_edges().is_empty()


func _character_offer_destination_route_status(state: RunState, route: Dictionary, target_id: String, fare: int) -> Dictionary:
	if state == null or route.is_empty():
		return {"available": false}
	var status := state.travel_route_status(_character_offer_comped_route(route))
	status["cost"] = maxi(0, fare)
	if state.is_terminal() or not state.has_world_map() or target_id == state.current_world_node_id() \
			or not WorldMapScript.is_node_visible(state.world_map, target_id) \
			or str(route.get("target_node_id", route.get("destination_archetype", ""))) != target_id \
			or bool(status.get("hidden", false)) or bool(status.get("locked", false)) or state.bankroll < fare:
		status["available"] = false
	return status


func _character_offer_destination_preview(offer: Dictionary) -> Dictionary:
	if run_state == null or generator == null or library == null or run_state.is_terminal():
		return {}
	var target_id := str(offer.get("ride_target_node_id", "")).strip_edges()
	var fare := maxi(0, int(offer.get("cash_cost", 0)))
	var target_node := WorldMapScript.node_metadata_by_id(run_state.world_map, target_id)
	var target_archetype := _environment_archetype(str(target_node.get("archetype_id", target_id)))
	if target_id.is_empty() or target_node.is_empty() or target_archetype.is_empty():
		return {}
	var cache_key := "%s|offered_ride:%s|target:%s|node:%d|fare:%d|clock:%d|flags:%d|delivery:%d|rng:%d|cash:%d" % [
		_travel_base_cache_key(), str(offer.get("id", "")), target_id, hash(target_node), fare, run_state.game_clock_minutes,
		hash(run_state.narrative_flags), hash(run_state.active_delivery_run), run_state.rng_state, run_state.bankroll,
	]
	if character_offer_ride_preview_cache_key == cache_key:
		return character_offer_ride_preview_cache.duplicate(true)
	character_offer_ride_preview_cache_key = cache_key
	character_offer_ride_preview_cache = {}
	var route := _world_route_for_target(target_id)
	var departure_status := _character_offer_destination_route_status(run_state, route, target_id, fare)
	if not bool(departure_status.get("available", false)):
		return {}
	route["cost"] = fare
	route["base_cost"] = fare
	var travel_minutes := _travel_clock_minutes_for_route(route)
	var candidate := run_state.detached_world_travel_candidate()
	var clock_result := candidate.advance_game_clock_minutes(travel_minutes)
	var arrival_status := _character_offer_destination_route_status(candidate, route, target_id, fare)
	if not bool(clock_result.get("ok", false)) or not bool(arrival_status.get("available", false)) \
			or not TutorialFlowScript.environment_open_at(candidate, target_archetype, candidate.game_minute_of_day()):
		return {}
	var target_name := str(target_node.get("label", "")).strip_edges()
	if target_name.is_empty():
		target_name = _travel_label_from_archetype(target_archetype, target_id)
	var travel_details := departure_status.duplicate(true)
	travel_details["risk_event"] = run_state.travel_route_risk_preview(route)
	travel_details["risk_text"] = str(route.get("risk_text", ""))
	var route_consequences := _travel_risk_summary(travel_details)
	var summary := "Destination: %s. Total fare: $%d.\nDepart: %s. Travel: %d min.\nArrive: %s.\n%s" % [
		target_name, fare, PlayerTextScript.format_game_clock(run_state.game_clock_minutes, true), travel_minutes,
		PlayerTextScript.format_game_clock(candidate.game_clock_minutes, true),
		"Travel: %s." % route_consequences if not route_consequences.is_empty() else "Normal travel consequences apply.",
	]
	character_offer_ride_preview_cache = {
		"target_node_id": target_id, "target_name": target_name, "fare": fare, "route": route,
		"wait_minutes": 0, "departure_game_clock_minutes": run_state.game_clock_minutes,
		"travel_minutes": travel_minutes, "arrival_game_clock_minutes": candidate.game_clock_minutes,
		"summary": summary,
	}
	return character_offer_ride_preview_cache.duplicate(true)


func _character_offer_route_preview(offer: Dictionary) -> Dictionary:
	if not str(offer.get("ride_target_node_id", "")).strip_edges().is_empty():
		return _character_offer_destination_preview(offer)
	if run_state == null or generator == null or library == null or not bool(offer.get("free_home_ride", false)):
		return {}
	var home_node_id := str(run_state.home_state.get("home_node_id", "")).strip_edges()
	if not _character_offer_home_matches(run_state, home_node_id) or run_state.is_terminal():
		return {}
	var cache_key := "%s|offer:%s|shift:%d|home:%d|delivery:%d|flags:%d|rng:%d|clock:%d|cash:%d" % [
		_travel_base_cache_key(), str(offer.get("id", "")), int(offer.get("shift_end_minute", 300)), hash(run_state.home_state),
		hash(run_state.active_delivery_run), hash(run_state.narrative_flags), run_state.rng_state, run_state.game_clock_minutes, run_state.bankroll,
	]
	if character_offer_ride_preview_cache_key == cache_key:
		return character_offer_ride_preview_cache.duplicate(true)
	character_offer_ride_preview_cache_key = cache_key
	character_offer_ride_preview_cache = {}
	var shift_end := clampi(int(offer.get("shift_end_minute", 300)), 0, EnvironmentHours.MINUTES_PER_DAY - 1)
	var wait_minutes := posmod(shift_end - run_state.game_minute_of_day(), EnvironmentHours.MINUTES_PER_DAY)
	if wait_minutes <= 0:
		return {}
	var home_archetype_id := str(run_state.home_state.get("home_archetype_id", "")).strip_edges()
	var home_archetype := _environment_archetype(home_archetype_id)
	if home_archetype.is_empty() or str(home_archetype.get("kind", "")) != "home":
		return {}
	var route := _world_route_for_target(home_node_id)
	if route.is_empty():
		return {}
	route = _character_offer_comped_route(route)
	var route_status := run_state.travel_route_status(route)
	if not bool(route_status.get("available", false)) or bool(route_status.get("hidden", false)):
		return {}
	var candidate := run_state.detached_world_travel_candidate()
	var wait_result := candidate.advance_game_clock_minutes(wait_minutes)
	if not bool(wait_result.get("ok", false)) or candidate.is_terminal() or not _character_offer_home_matches(candidate, home_node_id):
		return {}
	var departure_route := generator.world_route_for_target(candidate, home_node_id)
	if departure_route.is_empty():
		return {}
	departure_route = _character_offer_comped_route(departure_route)
	var departure_status := candidate.travel_route_status(departure_route)
	if not bool(departure_status.get("available", false)) or bool(departure_status.get("hidden", false)):
		return {}
	var travel_minutes := _travel_clock_minutes_for_route(departure_route)
	var departure_minutes := candidate.game_clock_minutes
	var arrival_result := candidate.advance_game_clock_minutes(travel_minutes)
	if not bool(arrival_result.get("ok", false)) or candidate.is_terminal() or not _character_offer_home_matches(candidate, home_node_id):
		return {}
	if not TutorialFlowScript.environment_open_at(candidate, home_archetype, candidate.game_minute_of_day()):
		return {}
	var arrival_status := candidate.travel_route_status(departure_route)
	if not bool(arrival_status.get("available", false)) or bool(arrival_status.get("hidden", false)):
		return {}
	var home_name := str(run_state.home_state.get("display_name", "")).strip_edges()
	if home_name.is_empty():
		home_name = _travel_label_from_archetype(home_archetype, home_node_id)
	var risk_preview := candidate.travel_route_risk_preview(departure_route)
	var travel_details := departure_status.duplicate(true)
	travel_details["risk_event"] = risk_preview
	travel_details["risk_text"] = str(departure_route.get("risk_text", ""))
	var route_consequences := _travel_risk_summary(travel_details)
	var summary := "Home: %s. Fare: $0.\nWait: %d min. Depart: %s.\nTravel: %d min. Arrive: %s.\n%s" % [
		home_name, wait_minutes, PlayerTextScript.format_game_clock(departure_minutes, true),
		travel_minutes, PlayerTextScript.format_game_clock(candidate.game_clock_minutes, true),
		"Travel: %s." % route_consequences if not route_consequences.is_empty() else "Normal travel consequences apply.",
	]
	character_offer_ride_preview_cache = {
		"home_node_id": home_node_id, "home_name": home_name, "route": departure_route,
		"wait_minutes": wait_minutes, "departure_game_clock_minutes": departure_minutes,
		"travel_minutes": travel_minutes, "arrival_game_clock_minutes": candidate.game_clock_minutes,
		"summary": summary,
	}
	return character_offer_ride_preview_cache.duplicate(true)


func _review_character_offer(offer_id: String) -> bool:
	if run_state == null or input_policy.guard_player_input_route(false, "character_offer:%s" % offer_id):
		return false
	var offer := CharacterOfferModelScript.view(run_state, library, offer_id)
	if offer.is_empty():
		_show_message("That offer is no longer available.")
		_refresh()
		return false
	var route_preview := _character_offer_route_preview(offer) if _character_offer_is_ride(offer) else {}
	if _character_offer_is_ride(offer) and route_preview.is_empty():
		_show_message("There is no available route for this ride.")
		_refresh()
		return false
	var summary := str(route_preview.get("summary", offer.get("summary", "")))
	var dialogue := str(offer.get("dialogue", ""))
	if bool(offer.get("crystal_reading", false)):
		_request_crystal_ball_refresh()
		if crystal_ball_service != null:
			crystal_ball_service.refresh_now()
		var speaker := {"character_id": str(offer.get("character_id", ""))}
		var greeting := str(_resolve_character_speaker(speaker, offer_id + ":greeting", "greeting").get("voice_line", ""))
		dialogue = str(_resolve_character_speaker(speaker, offer_id, "offer").get("voice_line", dialogue))
		if not greeting.is_empty():
			dialogue = "%s %s" % [greeting, dialogue]
	var token := JsonCoerceScript._copy_dict(offer.get("token", {}))
	pending_event_choice_popup_snapshot = {
		"popup_type": "character_offer", "offer_id": offer_id, "token": token,
		"blocking": true, "dismissible": false, "dialogue": dialogue,
		"summary": summary, "route_preview": route_preview,
		"choices": [{"id": "accept", "label": str(offer.get("accept_label", "Accept"))}, {"id": "decline", "label": str(offer.get("decline_label", "No, thanks"))}],
	}
	pending_event_choice_popup_event_id = ""
	pending_event_choice_popup_focus_choice_id = ""
	if event_choice_popup_title_label != null:
		event_choice_popup_title_label.text = str(offer.get("label", "Offer"))
	if event_choice_popup_summary_label != null:
		event_choice_popup_summary_label.text = dialogue
	popup_choices.clear_event_choice_popup_choices()
	_add_wager_confirmation_card(str(offer.get("accept_label", "Accept")), summary, "", Callable(self, "_resolve_character_offer_response").bind(offer_id, token, true), true, [], "", "accept", true)
	_add_wager_confirmation_card(str(offer.get("decline_label", "No, thanks")), "No cost, time, or penalty.", "", Callable(self, "_resolve_character_offer_response").bind(offer_id, token, false), false)
	popup_choices.present_event_choice_popup()
	_autosave_foundation_run("Offer saved.")
	return true


func _character_offer_response_error(message: String) -> Dictionary:
	popup_choices.hide_event_choice_popup()
	_show_message(message)
	_refresh()
	return {"ok": false, "errors": [message], "messages": [message]}


func _resolve_character_offer_response(offer_id: String, token: Dictionary, accept: bool) -> Dictionary:
	if run_state == null:
		return _character_offer_response_error("There is no active run.")
	if str(pending_event_choice_popup_snapshot.get("popup_type", "")) != "character_offer" \
			or str(pending_event_choice_popup_snapshot.get("offer_id", "")) != offer_id \
			or JsonCoerceScript._copy_dict(pending_event_choice_popup_snapshot.get("token", {})) != token:
		return _character_offer_response_error("Review the current offer before choosing.")
	var offer := CharacterOfferModelScript.view(run_state, library, offer_id)
	if offer.is_empty() or JsonCoerceScript._copy_dict(offer.get("token", {})) != token:
		return _character_offer_response_error("That offer has changed. Review the current offer before choosing.")
	if accept and _character_offer_is_ride(offer):
		character_offer_ride_preview_cache_key = ""
		var preview := _character_offer_route_preview(offer)
		if preview.is_empty():
			return _character_offer_response_error("There is no available route for this ride.")
		if str(pending_event_choice_popup_snapshot.get("offer_id", "")) == offer_id:
			var displayed_preview := JsonCoerceScript._copy_dict(pending_event_choice_popup_snapshot.get("route_preview", {}))
			if displayed_preview != preview:
				return _character_offer_response_error("The ride details have changed. Review the current offer before choosing.")
		var rollback := ui_recovery.capture()
		var claimed := CharacterOfferModelScript.claim(run_state, library, offer_id, token)
		if not bool(claimed.get("ok", false)):
			return _character_offer_response_error("That offer is no longer available.")
		var waited := run_state.advance_game_clock_minutes(int(preview.get("wait_minutes", 0)))
		var home_ride := bool(offer.get("free_home_ride", false))
		var destination_id := str(preview.get("home_node_id", "")) if home_ride else str(preview.get("target_node_id", ""))
		var destination_name := str(preview.get("home_name", "Home")) if home_ride else str(preview.get("target_name", destination_id))
		var fare := 0 if home_ride else maxi(0, int(preview.get("fare", 0)))
		var route := generator.world_route_for_target(run_state, destination_id) if bool(waited.get("ok", false)) else {}
		if not route.is_empty():
			route = _character_offer_comped_route(route)
			route["cost"] = fare
			route["base_cost"] = fare
		var route_status := run_state.travel_route_status(route) if home_ride and not route.is_empty() else _character_offer_destination_route_status(run_state, route, destination_id, fare)
		if not bool(waited.get("ok", false)) or run_state.is_terminal() or route.is_empty() \
				or (home_ride and not _character_offer_home_matches(run_state, destination_id)) \
				or not bool(route_status.get("available", false)) or bool(route_status.get("hidden", false)) \
				or _travel_clock_minutes_for_route(route) != int(preview.get("travel_minutes", 0)):
			ui_recovery.restore(rollback)
			return _character_offer_response_error("The ride could not reach its destination safely. Nothing was spent.")
		var choice := {
			"id": destination_id, "label": destination_name, "route": route,
			"enabled": true, "travel_minutes": int(preview.get("travel_minutes", 0)), "_caller_presents_travel_failure": true,
		}
		if home_ride:
			choice["expected_active_home_node_id"] = destination_id
		else:
			choice["expected_offer_target_node_id"] = destination_id
			choice["offer_route_fare"] = fare
		var travel := _travel_to_with_lifecycle_snapshot(destination_id, destination_name, choice, true, rollback, true)
		if not bool(travel.get("ok", false)):
			return _character_offer_response_error("The ride could not reach its destination safely. Nothing was spent.")
		return travel
	if bool(offer.get("crystal_reading", false)) and accept:
		_request_crystal_ball_refresh()
		if crystal_ball_service != null:
			token = token.duplicate()
			token["crystal_reading_text"] = str(crystal_ball_service.refresh_now().get("teller", ""))
	var result := CharacterOfferModelScript.resolve(run_state, library, offer_id, token, accept)
	popup_choices.hide_event_choice_popup()
	var messages := JsonCoerceScript._copy_array(result.get("messages", []))
	var errors := JsonCoerceScript._copy_array(result.get("errors", []))
	var response := str(result.get("message", " ".join(messages if not messages.is_empty() else errors)))
	if bool(offer.get("crystal_reading", false)) and bool(result.get("ok", false)):
		if not accept:
			var speaker := {"character_id": str(offer.get("character_id", ""))}
			response = str(_resolve_character_speaker(speaker, offer_id + ":decline", "decline").get("voice_line", response))
		_par_reading = {
			"run": run_state, "room": run_state.current_world_node_id(), "text": response,
			"speaker": _resolve_character_speaker({
				"character_id": str(offer.get("character_id", "")),
				"name": "Par", "role": "Fortune Teller", "presentation": "animated_character_model",
			}, offer_id),
		}
		response = "Par: %s" % response
	_show_message(response)
	if bool(result.get("ok", false)):
		last_hook_result = result.duplicate(true)
		_apply_closing_time_clock_boundary()
		_autosave_foundation_run("Offer saved.")
	_refresh()
	return result


func _activate_attached_room_action(target_object_id: String, action_key: String) -> bool:
	if not _room_action_authority_available():
		return false
	var target := _interactable_object(target_object_id)
	if target.is_empty() or action_key.is_empty():
		return false
	var descriptor: Dictionary = {}
	for value in JsonCoerceScript._copy_array(target.get("attached_room_actions", [])):
		var candidate := JsonCoerceScript._copy_dict(value)
		if str(candidate.get("key", "")) == action_key:
			descriptor = candidate
			break
	if descriptor.is_empty() or not bool(descriptor.get("enabled", false)):
		return false
	var record := JsonCoerceScript._copy_dict(descriptor.get("record", {}))
	var action := JsonCoerceScript._copy_dict(descriptor.get("action", {}))
	var object_type := str(record.get("object_type", CONTEXT_MODE_ROOM)).strip_edges()
	var source_id := str(action.get("source_id", action.get("hook_id", record.get("source_id", "")))).strip_edges()
	var source := str(action.get("_attached_source", ""))
	if source == "scenario_sequence_actions" \
			or object_type in [CONTEXT_MODE_SCENARIO_SEQUENCE, "scenario_scene_object", "scenario_actor", "character"]:
		return _activate_scenario_sequence_action(record, action)
	var scenario_command_id := str(action.get("scenario_command_id", record.get("scenario_command_id", ""))).strip_edges()
	if object_type == CONTEXT_MODE_SCENARIO or not scenario_command_id.is_empty():
		if scenario_command_id.is_empty():
			scenario_command_id = str(action.get("id", ""))
		return _activate_scenario_action(
			str(action.get("scenario_owner_namespace", record.get("scenario_owner_namespace", record.get("owner_namespace", "scenario")))),
			str(action.get("scenario_stable_object_id", record.get("scenario_stable_object_id", record.get("stable_object_id", "")))),
			scenario_command_id,
			str(action.get("scenario_idempotency_key", "")),
			str(action.get("action_origin_owner_namespace", record.get("scenario_owner_namespace", ""))),
			str(action.get("action_origin_stable_object_id", record.get("scenario_stable_object_id", ""))),
			str(action.get("action_origin_receipt_key", "")),
			str(action.get("action_origin_boundary_id", "")),
			str(action.get("action_origin_fingerprint", ""))
		)
	match object_type:
		"character_offer":
			return _review_character_offer(source_id)
		CONTEXT_MODE_DIALOGUE:
			var dialogue_action_id := str(record.get("object_id", "dialogue:%s" % source_id)).strip_edges()
			if input_policy.guard_player_input_route(false, dialogue_action_id):
				return false
			return start_dialogue(source_id, record, true)
		CONTEXT_MODE_GAME:
			return enter_game(source_id, "", true)
		CONTEXT_MODE_GAME_HOOK:
			return use_game_environment_hook(str(action.get("parent_id", record.get("parent_id", ""))), source_id, str(action.get("id", record.get("confirm_action_id", ""))))
		CONTEXT_MODE_EVENT:
			return _activate_event_object(source_id)
		CONTEXT_MODE_ITEM:
			return _select_item_offer_after_input_guard(source_id) and _apply_item_offer_after_input_guard(source_id)
		CONTEXT_MODE_SHOPKEEPER:
			return open_shopkeeper_sale_page()
		CONTEXT_MODE_SERVICE:
			return select_service_hook(source_id) and confirm_selected_service_hook()
		CONTEXT_MODE_LENDER:
			if _lender_is_pawn_counter(source_id):
				return open_pawn_counter(source_id)
			if str(action.get("id", record.get("confirm_action_id", ""))) == "repay_lender_debt":
				return repay_lender_debt(source_id)
			return select_lender_hook(source_id) and confirm_selected_lender_hook()
		CONTEXT_MODE_TRAVEL:
			return select_travel_option(source_id) and confirm_selected_travel()
	var emit_object_id := str(action.get("emit_object_id", "")).strip_edges()
	return activate_interactable_object(emit_object_id) if not emit_object_id.is_empty() else false


func _attached_pawn_lender_id(object_data: Dictionary) -> String:
	if str(object_data.get("object_id", "")).strip_edges() != "staff:pawn_counter_sal":
		return ""
	for descriptor_value in JsonCoerceScript._copy_array(object_data.get("attached_room_actions", [])):
		var descriptor := JsonCoerceScript._copy_dict(descriptor_value)
		var record := JsonCoerceScript._copy_dict(descriptor.get("record", {}))
		if str(record.get("object_type", "")).strip_edges() != CONTEXT_MODE_LENDER:
			continue
		var action := JsonCoerceScript._copy_dict(descriptor.get("action", {}))
		var lender_id := str(action.get("source_id", action.get("hook_id", record.get("source_id", "")))).strip_edges()
		if not lender_id.is_empty() and _lender_is_pawn_counter(lender_id):
			return lender_id
	for action_id_value in JsonCoerceScript._copy_array(object_data.get("action_ids", object_data.get("manifest_action_ids", []))):
		var action_id := str(action_id_value).strip_edges()
		if not action_id.begins_with("lender:"):
			continue
		var lender_id := action_id.trim_prefix("lender:")
		if _lender_is_pawn_counter(lender_id):
			return lender_id
	return ""


func _activate_interactable_object_with_lifecycle_snapshot(object_id: String, caller_rollback: Dictionary, from_room_input: bool = false) -> bool:
	var visible_event_response := object_id.begins_with("event_response:") and _event_choice_popup_is_visible()
	if not visible_event_response and input_policy.guard_player_input_route(false, object_id):
		return false
	if object_id == "travel:leave" and _is_environment_test_session():
		focus_interactable_object(object_id)
		room_workshop.open_environment_test_menu()
		return true
	if _is_meta_session():
		var meta_action_ok := _activate_meta_interactable_object(object_id)
		if not meta_action_ok and object_id == "travel:leave":
			ui_recovery.restore(caller_rollback)
		return meta_action_ok
	if object_id.begins_with("scenario_action:"):
		return _activate_scenario_action_token(object_id)
	if object_id == "travel:leave":
		var direct_room_exit := _local_parent_home_door_travel_choice(_parent_home_parent_target_id())
		if not direct_room_exit.is_empty():
			if not bool(direct_room_exit.get("enabled", true)):
				_show_message(str(direct_room_exit.get("disabled_reason", "That door is not available right now.")))
				_refresh()
				ui_recovery.restore(caller_rollback)
				return false
			focus_interactable_object(object_id)
			var direct_exit_result := _travel_to_with_lifecycle_snapshot(str(direct_room_exit.get("id", "")), str(direct_room_exit.get("label", "Lobby")), direct_room_exit, true, caller_rollback)
			return bool(direct_exit_result.get("ok", false))
		var leave_object := _interactable_object(object_id)
		if leave_object.is_empty():
			if not _travel_choice_view_list().is_empty() and not _run_failed_without_recovery():
				selected_object_id = object_id
				focus_target_id = object_id
				current_context_mode = CONTEXT_MODE_TRAVEL
				var map_opened := open_world_map()
				if not map_opened:
					ui_recovery.restore(caller_rollback)
				return map_opened
			ui_recovery.restore(caller_rollback)
			return false
		if not bool(leave_object.get("enabled", true)):
			var leave_disabled_reason := str(leave_object.get("disabled_reason", "Not available right now."))
			_show_message(leave_disabled_reason)
			_refresh()
			ui_recovery.restore(caller_rollback)
			return false
		focus_interactable_object(object_id)
		var map_opened := open_world_map()
		if not map_opened:
			ui_recovery.restore(caller_rollback)
		return map_opened
	if object_id.begins_with("event_response:"):
		var event_action_ok := _activate_event_response_action(object_id, caller_rollback)
		if not event_action_ok:
			ui_recovery.restore(caller_rollback)
		return event_action_ok
	if object_id.begins_with("cage_atm_action:"):
		return _activate_cage_atm_action(object_id)
	if service_hook_resolution_locked and object_id.begins_with("service:"):
		return false
	if not focus_interactable_object(object_id):
		return false
	var object_data := _interactable_object(object_id)
	if object_data.is_empty():
		return false
	if not bool(object_data.get("interactive", bool(object_data.get("enabled", true)))):
		var fixture_reason := str(object_data.get("disabled_reason", "Nothing to do here right now."))
		if fixture_reason.strip_edges().is_empty():
			fixture_reason = "Nothing to do here right now."
		_show_message(fixture_reason)
		_refresh()
		return false
	if not bool(object_data.get("enabled", true)):
		var disabled_reason := str(object_data.get("disabled_reason", "Not available right now."))
		if disabled_reason.strip_edges().is_empty():
			disabled_reason = "Not available right now."
		_show_message(disabled_reason)
		_refresh()
		return false
	var attached_pawn_lender_id := _attached_pawn_lender_id(object_data)
	if not attached_pawn_lender_id.is_empty():
		return _open_pawn_counter_after_input_guard(attached_pawn_lender_id)
	if bool(object_data.get("delivery_handoff_direct", false)):
		var handoff_node_id := str(object_data.get("delivery_handoff_node_id", "")).strip_edges()
		if handoff_node_id.is_empty():
			return false
		return _complete_delivery_handoff(handoff_node_id)
	var object_type := str(object_data.get("object_type", CONTEXT_MODE_ROOM))
	var source_id := str(object_data.get("source_id", ""))
	match object_type:
		CONTEXT_MODE_GAME:
			var state_key := _game_state_key_from_object_id(object_id, source_id)
			return _enter_game_after_input_guard(source_id.strip_edges(), state_key, object_id, from_room_input)
		CONTEXT_MODE_EVENT:
			return _activate_event_object(source_id)
		CONTEXT_MODE_ITEM:
			if _select_item_offer_after_input_guard(source_id):
				return _apply_item_offer_after_input_guard(source_id)
			return false
		CONTEXT_MODE_SHOPKEEPER:
			return talk_to_shopkeeper()
		CONTEXT_MODE_GAME_HOOK:
			return use_game_environment_hook(str(object_data.get("parent_id", "")), source_id, str(object_data.get("confirm_action_id", "")))
		CONTEXT_MODE_DIALOGUE:
			return start_dialogue(source_id, object_data, true)
		CONTEXT_MODE_CASINO_FIXTURE:
			var fixture_ok := _inspect_casino_fixture(object_data)
			if not fixture_ok and str(object_data.get("source_id", "")).strip_edges() == "cage":
				ui_recovery.restore(caller_rollback)
			return fixture_ok
		CONTEXT_MODE_NUMBERS:
			return _open_numbers_surface(source_id)
		CONTEXT_MODE_DELIVERY:
			if str(object_data.get("confirm_action_id", "")) == "delivery_physical_action":
				return _activate_delivery_physical_action(source_id)
			return _complete_delivery_handoff(source_id)
		CONTEXT_MODE_HOME_TENURE:
			return confirm_home_tenure_action()
		CONTEXT_MODE_HOME_CONSOLE:
			return open_practice_console()
		CONTEXT_MODE_HOME_SLEEP:
			return confirm_home_sleep_action()
		CONTEXT_MODE_HOME_STORAGE:
			return _show_place_container_popup()
		CONTEXT_MODE_HOME_CONTAINER:
			return _show_home_container_popup(source_id)
		CONTEXT_MODE_ENVIRONMENT_LAYER:
			return _enter_environment_layer(source_id)
		CONTEXT_MODE_TRAVEL:
			if source_id == "leave":
				var direct_room_exit := _local_parent_home_door_travel_choice(_parent_home_parent_target_id())
				if not direct_room_exit.is_empty():
					if not bool(direct_room_exit.get("enabled", true)):
						_show_message(str(direct_room_exit.get("disabled_reason", "That door is not available right now.")))
						_refresh()
						ui_recovery.restore(caller_rollback)
						return false
					var direct_exit_result := _travel_to_with_lifecycle_snapshot(
						str(direct_room_exit.get("id", "")), str(direct_room_exit.get("label", "Lobby")),
						direct_room_exit, true, caller_rollback, from_room_input and is_inside_tree())
					return bool(direct_exit_result.get("ok", false))
				var map_opened := open_world_map()
				if not map_opened:
					ui_recovery.restore(caller_rollback)
				return map_opened
			if select_travel_option(source_id):
				return confirm_selected_travel(not from_room_input, caller_rollback)
			ui_recovery.restore(caller_rollback)
			return false
		CONTEXT_MODE_SERVICE:
			if select_service_hook(source_id):
				return confirm_selected_service_hook()
			return false
		CONTEXT_MODE_LENDER:
			if _lender_is_pawn_counter(source_id):
				return _open_pawn_counter_after_input_guard(source_id)
			if str(object_data.get("confirm_action_id", "")) == "repay_lender_debt":
				return repay_lender_debt(source_id)
			if select_lender_hook(source_id):
				return confirm_selected_lender_hook()
			return false
		CONTEXT_MODE_SCENARIO:
			return _activate_scenario_action(
				str(object_data.get("scenario_owner_namespace", "scenario")),
				str(object_data.get("scenario_stable_object_id", "")),
				str(object_data.get("scenario_command_id", object_data.get("confirm_action_id", ""))),
				str(object_data.get("scenario_idempotency_key", "")),
				str(object_data.get("action_origin_owner_namespace", "")),
				str(object_data.get("action_origin_stable_object_id", "")),
				str(object_data.get("action_origin_receipt_key", "")),
				str(object_data.get("action_origin_boundary_id", "")),
				str(object_data.get("action_origin_fingerprint", ""))
			)
		CONTEXT_MODE_SCENARIO_SEQUENCE:
			var actions := JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", []))
			if actions.is_empty() or typeof(actions[0]) != TYPE_DICTIONARY: return false
			return _activate_scenario_sequence_action(object_data, actions[0] as Dictionary)
		"scenario_scene_object", "scenario_actor", "character":
			var actions := JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", []))
			if not actions.is_empty() and typeof(actions[0]) == TYPE_DICTIONARY:
				return _activate_scenario_sequence_action(object_data, actions[0] as Dictionary)
			_show_message(str(object_data.get("short_description", "This room detail is here to be read.")))
			_refresh()
			return true
	_show_message("Inspect this first.")
	_refresh()
	return false


func _activate_scenario_action_token(token: String) -> bool:
	var descriptor := ScenarioSemanticViewModelScript.action_descriptor_for_token(_interactable_object_view_list(), token)
	if not descriptor.is_empty():
		if descriptor.has("sequence_action"):
			return _activate_scenario_sequence_action(descriptor.sequence_record, descriptor.sequence_action)
		return _activate_scenario_action(
			str(descriptor.get("owner_namespace", "scenario")),
			str(descriptor.get("stable_object_id", "")),
			str(descriptor.get("command_id", "")),
			str(descriptor.get("idempotency_key", "")),
			str(descriptor.get("action_origin_owner_namespace", "")),
			str(descriptor.get("action_origin_stable_object_id", "")),
			str(descriptor.get("action_origin_receipt_key", "")),
			str(descriptor.get("action_origin_boundary_id", "")),
			str(descriptor.get("action_origin_fingerprint", ""))
		)
	_show_message("That room action is no longer available.")
	_refresh()
	return false


func _activate_scenario_action(owner_namespace: String, stable_object_id: String, command_id: String, authored_idempotency_key: String = "", action_origin_owner_namespace: String = "", action_origin_stable_object_id: String = "", action_origin_receipt_key: String = "", action_origin_boundary_id: String = "", action_origin_fingerprint: String = "") -> bool:
	if run_state == null or stable_object_id.strip_edges().is_empty() or command_id.strip_edges().is_empty():
		return false
	var projection := run_state.scenario_sequence_projection()
	var idempotency_key := authored_idempotency_key.strip_edges()
	if idempotency_key.is_empty():
		idempotency_key = "ui:%d:%s:%s:%s" % [maxi(0, int(projection.get("boundary_serial", 0))), owner_namespace, stable_object_id, command_id]
	var result := run_state.scenario_sequence_command(command_id, idempotency_key, {}, owner_namespace, stable_object_id, _scenario_host_interaction_availability(), action_origin_owner_namespace, action_origin_stable_object_id, action_origin_receipt_key, action_origin_boundary_id, action_origin_fingerprint)
	if not bool(result.get("ok", false)):
		var errors := JsonCoerceScript._copy_array(result.get("errors", []))
		_show_message(str(errors[0]) if not errors.is_empty() else "That room action could not be completed.")
		_refresh()
		return false
	var cost := maxi(0, int(result.get("cost", 0)))
	if not bool(result.get("replayed", false)):
		run_state.advance_environment_turns(1)
	_consume_scenario_event_requests()
	var transition_message := _consume_scenario_transitions()
	projection = run_state.scenario_sequence_projection()
	var message := transition_message
	if message.is_empty():
		message = str(projection.get("last_feedback", "Room state updated."))
	if cost > 0:
		message = "%s Paid $%d." % [message, cost]
	clear_interaction_focus()
	_clear_recent_result_feedback()
	_show_environment_action_acknowledgement(message)
	_record_scenario_action_feedback(result, message)
	_autosave_foundation_run("Room sequence saved.")
	_refresh()
	return true


func _activate_scenario_sequence_action(object_data: Dictionary, action: Dictionary) -> bool:
	if run_state == null:
		return false
	if input_policy.guard_player_input_route():
		return false
	if scenario_sequence_action_pending:
		return false
	var action_id := str(action.get("id", ""))
	if action_id.is_empty():
		return false
	var world_owner_token := str(action.get("world_sequence_owner_token", object_data.get("world_sequence_owner_token", "")))
	if not world_owner_token.is_empty():
		return _activate_world_sequence_action(world_owner_token, object_data, action)
	scenario_sequence_action_pending = true
	call_deferred("_finish_deferred_scenario_sequence_action", object_data.duplicate(true), action.duplicate(true))
	return true


func _finish_deferred_scenario_sequence_action(object_data: Dictionary, action: Dictionary) -> void:
	_execute_scenario_sequence_action(object_data, action)
	scenario_sequence_action_pending = false


func _execute_scenario_sequence_action(object_data: Dictionary, action: Dictionary) -> bool:
	if run_state == null:
		return false
	var action_id := str(action.get("id", ""))
	if action_id.is_empty():
		return false
	var sequence_state := JsonCoerceScript._copy_dict(run_state.current_environment.get("scenario_sequence_state", {}))
	var receipt_ordinal := JsonCoerceScript._copy_array(sequence_state.get("command_receipts", [])).size()
	var visit_id := str(run_state.current_environment.get("environment_visit_id", "visit"))
	var receipt_id := "scenario:%s:%s:%s:%d" % [visit_id, str(object_data.get("object_id", "interaction")), action_id, receipt_ordinal]
	var host_availability := _scenario_host_interaction_availability()
	var result := run_state.scenario_sequence_command(
		action_id,
		receipt_id,
		{},
		str(action.get("attached_owner_namespace", object_data.get("owner_namespace", ""))),
		str(action.get("attached_stable_object_id", object_data.get("stable_object_id", ""))),
		host_availability,
		str(action.get("action_origin_owner_namespace", object_data.get("owner_namespace", ""))),
		str(action.get("action_origin_stable_object_id", object_data.get("stable_object_id", ""))),
		str(action.get("action_origin_receipt_key", "")),
		str(action.get("action_origin_boundary_id", "")),
		str(action.get("action_origin_fingerprint", ""))
	)
	if not bool(result.get("ok", false)):
		var errors := JsonCoerceScript._copy_array(result.get("errors", []))
		_show_message(str(errors[0]) if not errors.is_empty() else "That room action is no longer available.")
		_refresh()
		return false
	var next_sequence_state: Dictionary = run_state.current_environment.get("scenario_sequence_state", {})
	if str(next_sequence_state.get("phase_id", "")) != str(sequence_state.get("phase_id", "")) \
			or str(next_sequence_state.get("status", "")) != str(sequence_state.get("status", "")):
		clear_interaction_focus(false, false)
		if environment_canvas != null:
			environment_canvas.set_selected_object("")
	var accepted_acknowledgement: String = EnvironmentInteractionViewModelScript.accepted_scenario_action_acknowledgement(object_data, action)
	_clear_recent_result_feedback()
	_show_environment_action_acknowledgement(accepted_acknowledgement)
	_record_scenario_action_feedback(result, accepted_acknowledgement)
	call_deferred("_finish_scenario_sequence_action", accepted_acknowledgement)
	return true


func _record_scenario_action_feedback(command_result: Dictionary, message: String) -> bool:
	if run_state == null or message.strip_edges().is_empty():
		return false
	if typeof(command_result.get("ok")) != TYPE_BOOL or not bool(command_result.ok):
		return false
	if typeof(command_result.get("replayed", false)) != TYPE_BOOL or bool(command_result.get("replayed", false)):
		return false
	var receipt_value: Variant = command_result.get("result_receipt")
	if typeof(receipt_value) != TYPE_DICTIONARY:
		return false
	var receipt: Dictionary = receipt_value
	if typeof(receipt.get("replayed", false)) != TYPE_BOOL or bool(receipt.get("replayed", false)):
		return false
	for key in ["receipt_id", "command_id", "scenario_id", "node_id"]:
		if typeof(receipt.get(key)) != TYPE_STRING or str(receipt.get(key)).strip_edges().is_empty():
			return false
	var visit_value: Variant = run_state.current_environment.get("environment_visit_id")
	if typeof(visit_value) != TYPE_STRING or str(visit_value).strip_edges().is_empty():
		return false
	var visit_id := str(visit_value)
	var feedback_id := JSON.stringify([receipt.scenario_id, receipt.node_id, visit_id, receipt.command_id, receipt.receipt_id])
	for value in run_state.story_log:
		if typeof(value) == TYPE_DICTIONARY and str(value.get("type", "")) == "scenario_action_feedback" and str(value.get("feedback_id", "")) == feedback_id:
			return false
	run_state.log_story({
		"type": "scenario_action_feedback",
		"feedback_schema": "bth.scenario_action_feedback/v1",
		"feedback_id": feedback_id,
		"scenario_id": str(receipt.scenario_id),
		"node_id": str(receipt.node_id),
		"environment_visit_id": visit_id,
		"command_id": str(receipt.command_id),
		"command_receipt_id": str(receipt.receipt_id),
		"message": message,
		"bankroll_delta": 0,
		"chips_delta": 0,
		"suspicion_delta": 0,
	})
	return true


func _finish_scenario_sequence_action(fallback_feedback: String) -> void:
	var consequence_feedback := _consume_scenario_event_requests()
	var feedback := _consume_scenario_transitions()
	if feedback.is_empty():
		feedback = consequence_feedback if not consequence_feedback.is_empty() else fallback_feedback
	elif not consequence_feedback.is_empty():
		feedback = "%s %s" % [consequence_feedback, feedback]
	if not feedback.is_empty():
		_show_message(feedback)
	_autosave_foundation_run("Scenario progress saved.")
	_refresh()


func _activate_world_sequence_action(owner_token: String, object_data: Dictionary, action: Dictionary) -> bool:
	var action_id := str(action.get("id", "")).strip_edges()
	var projection := run_state.world_sequence_projection(owner_token)
	if action_id.is_empty() or projection.is_empty(): return false
	var command_stable_id := str(action.get("attached_stable_object_id", object_data.get("stable_object_id", "")))
	var idempotency_key := "ui:%d:%s:%s:%s" % [maxi(0, int(projection.get("boundary_serial", 0))), owner_token, command_stable_id, action_id]
	var result := run_state.world_sequence_command(FunctionOptions.world_sequence_command(owner_token, action_id, idempotency_key, {
		"payload": {},
		"owner_namespace": str(action.get("attached_owner_namespace", object_data.get("owner_namespace", ""))),
		"stable_object_id": command_stable_id,
		"host_interaction_availability": _scenario_host_interaction_availability(),
		"action_origin_owner_namespace": str(action.get("action_origin_owner_namespace", object_data.get("owner_namespace", ""))),
		"action_origin_stable_object_id": str(action.get("action_origin_stable_object_id", object_data.get("stable_object_id", ""))),
		"action_origin_receipt_key": str(action.get("action_origin_receipt_key", "")),
		"action_origin_boundary_id": str(action.get("action_origin_boundary_id", "")),
		"action_origin_fingerprint": str(action.get("action_origin_fingerprint", "")),
	}))
	if not bool(result.get("ok", false)):
		var errors := JsonCoerceScript._copy_array(result.get("errors", []))
		_show_message(str(errors[0]) if not errors.is_empty() else "That Crew action is no longer available.")
		_refresh()
		return false
	if JsonCoerceScript._copy_array(result.get("outcomes", [])).has("delivered"):
		var committed := run_state.world_sequence_commit_delivery_outcome(owner_token, run_state.current_world_node_id())
		if not bool(committed.get("ok", false)):
			var commit_errors := JsonCoerceScript._copy_array(committed.get("errors", []))
			_show_message(str(commit_errors[0]) if not commit_errors.is_empty() else "That delivery outcome could not be committed safely.")
			_refresh()
			return false
	var outcome_result := _consume_world_sequence_outcomes(owner_token)
	if not bool(outcome_result.get("ok", false)):
		var outcome_errors := JsonCoerceScript._copy_array(outcome_result.get("errors", []))
		_show_message(str(outcome_errors[0]) if not outcome_errors.is_empty() else "That outcome could not be applied safely.")
		_refresh()
		return false
	var message := str(outcome_result.get("message", JsonCoerceScript._copy_dict(result.get("state", {})).get("last_feedback", "Room state updated.")))
	clear_interaction_focus()
	_clear_recent_result_feedback()
	_show_environment_action_acknowledgement(message)
	_autosave_foundation_run("Crew sequence saved.")
	_refresh()
	return true


func _consume_world_sequence_outcomes(owner_token: String) -> Dictionary:
	for outcome_value in run_state.world_sequence_pending_outcomes(owner_token):
		var outcome := JsonCoerceScript._copy_dict(outcome_value)
		var channel_id := str(outcome.get("channel_id", ""))
		var receipt_id := str(outcome.get("receipt_id", ""))
		match channel_id:
			"delivery_handoff": pass
			_: return {"ok": false, "errors": ["World sequence outcome channel is not registered in the UI: %s" % channel_id]}
		var consumed := run_state.world_sequence_consume_delivery_outcome(owner_token, receipt_id, run_state.current_world_node_id())
		if not bool(consumed.get("ok", false)): return consumed
		var message := str(consumed.get("message", ""))
		_record_world_sequence_outcome_feedback(owner_token, receipt_id, message)
		return {"ok": true, "message": message, "errors": []}
	return {"ok": true, "inactive": true, "errors": []}


func _record_world_sequence_outcome_feedback(owner_token: String, receipt_id: String, message: String) -> bool:
	if run_state == null or owner_token.is_empty() or receipt_id.is_empty() or message.strip_edges().is_empty():
		return false
	var feedback_id := "%s|%s" % [owner_token, receipt_id]
	for value in run_state.story_log:
		if typeof(value) == TYPE_DICTIONARY and str(value.get("type", "")) == "world_sequence_feedback" and str(value.get("feedback_id", "")) == feedback_id:
			return false
	run_state.log_story({
		"type": "world_sequence_feedback",
		"feedback_schema": "bth.world_sequence_feedback/v1",
		"feedback_id": feedback_id,
		"channel_id": "delivery_handoff",
		"owner_token": owner_token,
		"outcome_receipt_id": receipt_id,
		"message": message,
		"bankroll_delta": 0,
		"suspicion_delta": 0,
	})
	return true


func _resume_pending_world_sequence_outcomes() -> Dictionary:
	var resumed := false
	var materialized := run_state.world_sequence_resume_delivery_checkpoint()
	if not bool(materialized.get("ok", false)): return materialized
	if not bool(materialized.get("inactive", false)): resumed = true
	for token_value in run_state.world_sequence_pending_owner_tokens():
		var result := _consume_world_sequence_outcomes(str(token_value))
		if not bool(result.get("ok", false)): return result
		if not bool(result.get("inactive", false)): resumed = true
	return {"ok": true, "inactive": not resumed, "errors": []}


func _scenario_host_interaction_availability() -> Dictionary:
	var availability: Dictionary = {}
	var records := interactable_object_view_cache if interactable_object_view_cache_valid else _interactable_object_view_list()
	for record_value in records:
		var record := JsonCoerceScript._copy_dict(record_value)
		var owner := str(record.get("owner_namespace", "")).strip_edges()
		var stable_id := str(record.get("stable_object_id", "")).strip_edges()
		if owner.is_empty() or stable_id.is_empty():
			continue
		availability["%s::%s" % [owner, stable_id]] = bool(record.get("enabled", true)) and bool(record.get("interactive", true))
		for action_value in JsonCoerceScript._copy_array(record.get("scenario_sequence_actions", [])):
			var action := JsonCoerceScript._copy_dict(action_value)
			var attached_owner := str(action.get("attached_owner_namespace", "")).strip_edges()
			var attached_stable_id := str(action.get("attached_stable_object_id", "")).strip_edges()
			if not attached_owner.is_empty() and not attached_stable_id.is_empty():
				availability["%s::%s" % [attached_owner, attached_stable_id]] = bool(action.get("enabled", true))
	return availability


func _consume_scenario_transitions() -> String:
	if run_state == null \
		or not bool(run_state.current_environment.get("scenario_semantic_ready", false)) \
		or bool(run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)) \
		or not run_state.scenario_sequence_present():
		return ""
	var drained := run_state.scenario_drain_transitions(_reduce_motion_enabled())
	if not bool(drained.get("ok", false)):
		return ""
	var messages: Array[String] = []
	for transition_value in JsonCoerceScript._copy_array(drained.get("transitions", [])):
		var transition := JsonCoerceScript._copy_dict(transition_value)
		var cue_id := str(transition.get("cue_id", "")).strip_edges()
		if not cue_id.is_empty():
			if str(transition.get("op", "")) == "music":
				game_audio.on_game_surface_music_cue(cue_id, {"source": "scenario", "transition": transition})
			else:
				game_audio.play_environment_cue(cue_id, -1.0, "scenario_transition", transition)
		var message := str(transition.get("message", "")).strip_edges()
		if not message.is_empty() and not messages.has(message):
			messages.append(message)
	return " ".join(messages)


func _consume_scenario_event_requests() -> String:
	if run_state == null \
		or not bool(run_state.current_environment.get("scenario_semantic_ready", false)) \
		or bool(run_state.current_environment.get("scenario_restore_pending_trusted_rebuild", false)) \
		or not run_state.scenario_sequence_present():
		return ""
	var drained := run_state.scenario_drain_event_requests()
	if not bool(drained.get("ok", false)):
		return ""
	var messages: Array[String] = []
	for request_value in JsonCoerceScript._copy_array(drained.get("requests", [])):
		var request := JsonCoerceScript._copy_dict(request_value)
		var kind := str(request.get("kind", "event"))
		var message := str(request.get("message", "")).strip_edges()
		if kind == "item":
			var item_id := str(request.get("item_id", "")).strip_edges()
			if library != null and not library.item(item_id).is_empty():
				var luck_delta := run_state.scene_item_acquisition_luck(item_id)
				run_state.add_item(item_id)
				run_state.change_baseline_luck(luck_delta)
				if not message.is_empty(): messages.append(message)
			continue
		if kind == "cash":
			var amount := clampi(int(request.get("amount", 0)), 0, 100)
			if amount > 0:
				run_state.change_bankroll(amount)
				if not message.is_empty(): messages.append(message)
			continue
		var event_id := str(request.get("event_id", "")).strip_edges()
		if not event_id.is_empty():
			_activate_event_object(event_id)
	return " ".join(messages)


func _complete_delivery_handoff(node_id: String) -> bool:
	if run_state == null:
		return false
	var owner_token := run_state.world_sequence_mounted_owner_for_channel("delivery_handoff", node_id)
	if not owner_token.is_empty():
		for object_value in _interactable_object_view_list():
			var object_data := JsonCoerceScript._copy_dict(object_value)
			if str(object_data.get("world_sequence_owner_token", "")) != owner_token: continue
			var actions := JsonCoerceScript._copy_array(object_data.get("scenario_sequence_actions", []))
			if actions.is_empty() or typeof(actions[0]) != TYPE_DICTIONARY: continue
			return _activate_world_sequence_action(owner_token, object_data, actions[0] as Dictionary)
	var result := run_state.delivery_complete_handoff(node_id, library)
	if not bool(result.get("ok", false)):
		_show_message(str(result.get("message", "This is not the marked handoff.")))
		_refresh()
		return false
	clear_interaction_focus()
	_show_message(str(result.get("message", "The package changes hands.")))
	_autosave_foundation_run("Delivery saved.")
	_refresh()
	return true


func _activate_delivery_physical_action(verb: String) -> bool:
	if not _room_action_authority_available():
		return false
	if run_state == null:
		return false
	var delivery := run_state.delivery_snapshot()
	var physical := JsonCoerceScript._copy_dict(delivery.get("physical", {}))
	var receipt_key := "ui:%s:%s:%d" % [str(delivery.get("run_id", "delivery")), verb, int(physical.get("command_sequence", 0)) + 1]
	var result := run_state.delivery_apply_physical_action(verb, receipt_key)
	if not bool(result.get("ok", false)):
		_show_message(str(result.get("message", "That street action is no longer available.")))
		_refresh()
		return false
	clear_interaction_focus()
	_show_message(str(result.get("message", "The route changes here.")))
	_autosave_foundation_run("Delivery saved.")
	_refresh()
	return true


func _enter_environment_layer(layer_id: String) -> bool:
	if run_state == null or generator == null:
		return false
	var result := generator.enter_environment_layer(run_state, layer_id, true)
	if not bool(result.get("ok", false)):
		_show_environment_action_acknowledgement(str(result.get("message", "The door stays shut.")))
		_refresh()
		return false
	clear_interaction_focus()
	_queue_room_publication_check()
	_set_current_screen(SCREEN_ENVIRONMENT)
	_show_environment_action_acknowledgement(str(result.get("message", "You pass through the interior door.")))
	_autosave_foundation_run("Autosaved.")
	_refresh()
	return true


func _inspect_casino_fixture(object_data: Dictionary) -> bool:
	var fixture_id := str(object_data.get("source_id", "")).strip_edges()
	if fixture_id == "cage":
		var caller_rollback := ui_recovery.capture()
		if run_state != null and str(run_state.current_environment.get("archetype_id", "")) == RunState.GRAND_CASINO_ARCHETYPE_ID:
			var cage_choice := _travel_choice(RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)
			if not cage_choice.is_empty() and select_travel_option(RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID):
				var cage_travel := _travel_to_with_lifecycle_snapshot(
					str(cage_choice.get("id", RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)),
					str(cage_choice.get("label", RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)),
					cage_choice,
					true,
					caller_rollback
				)
				var travel_ok := bool(cage_travel.get("ok", false))
				return travel_ok
			ui_recovery.restore(caller_rollback)
		return _start_linda_cage_services(object_data)
	if fixture_id == "cage_counter":
		return _start_linda_cage_services(object_data)
	if fixture_id == "cage_atm":
		var atm: Dictionary = CageAtmViewModelScript.build(run_state)
		_show_message(str(atm.get("summary", "The ATM shows the house marker account.")))
		_refresh()
		return true
	if fixture_id == "host_desk":
		_show_environment_action_acknowledgement("The host desk points you toward Linda's barred counter in the Cage.")
		_refresh()
		return true
	var message := str(object_data.get("interaction_message", object_data.get("short_description", "The casino staff acknowledge you."))).strip_edges()
	if message.is_empty():
		message = "The casino staff acknowledge you."
	_show_message(message)
	_refresh()
	return true


func _start_lender_conversation(lender_id: String, mode: String, manual_request: bool = false) -> bool:
	if not _room_action_authority_available():
		return false
	if run_state == null or library == null:
		return false
	var clean_id := lender_id.strip_edges()
	var clean_mode := mode.strip_edges().to_lower()
	if clean_id.is_empty() or not ["borrow", "repay", "pawn"].has(clean_mode):
		return false
	var definition := library.lender(clean_id)
	if definition.is_empty():
		_show_message("That lender is not available.")
		return false
	var event_id := "lender_conversation:%s:%s" % [clean_mode, clean_id]
	if not run_state.pending_talk_event(event_id).is_empty():
		_refresh_talk_dock()
		_show_message("Conversation is already open.")
		_refresh()
		return true
	var speaker: Dictionary = definition.get("speaker", {}) if typeof(definition.get("speaker", {})) == TYPE_DICTIONARY else {}
	if speaker.is_empty():
		speaker = {
			"role": "lender",
			"name": str(definition.get("display_name", "Unknown")),
			"presentation": "faceless_silhouette",
			"portrait_count": 1,
			"face_layers": [],
			"bind": "none",
		}
	var context := {
		"trigger": "lender_conversation",
		"type": "lender_conversation",
		"lender_id": clean_id,
		"lender_mode": clean_mode,
		"source_object_id": "lender:%s" % clean_id,
	}
	if manual_request:
		context["source"] = "event_object"
	var lender_line_key := "loan_offer" if clean_mode == "borrow" else "loan_repayment" if clean_mode == "repay" else "pawn_offer"
	speaker = _resolve_character_speaker(_normalized_talk_speaker(speaker), clean_id, lender_line_key)
	if not run_state.enqueue_triggered_event(event_id, "lender", context, {
		"presentation": "talk",
		"speaker": speaker,
	}):
		_show_message("Conversation is already queued.")
		_refresh()
		return false
	_refresh_talk_dock()
	_show_message("Talking to %s." % str(speaker.get("name", definition.get("display_name", "Unknown"))))
	_queue_pending_autosave("Autosaved.", 1)
	_refresh_after_environment_selection()
	return true


func _is_lender_conversation_entry(entry: Dictionary) -> bool:
	if entry.is_empty():
		return false
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	return str(context.get("type", "")) == "lender_conversation"


func _lender_conversation_option(entry: Dictionary) -> Dictionary:
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var lender_id := str(context.get("lender_id", "")).strip_edges()
	var mode := str(context.get("lender_mode", "borrow")).strip_edges().to_lower()
	if lender_id.is_empty() or library == null:
		return {}
	var definition := library.lender(lender_id)
	if definition.is_empty():
		return {}
	var display_name := str(definition.get("display_name", lender_id.replace("_", " ").capitalize()))
	var topic := "Loan Offer"
	var summary := str(definition.get("description", "They want to discuss a loan."))
	var accept_label := "Accept Offer"
	var consequence_summary := "Take the offered loan and its debt."
	var loan_terms := {}
	var enabled := true
	var disabled_reason := ""
	if mode == "repay":
		var repayment := run_state.lender_repayment_status(lender_id) if run_state != null else {}
		var payoff := maxi(0, int(repayment.get("payoff_amount", 0)))
		topic = "Loan Repayment"
		summary = "%s addresses the $%d payoff on your active loan." % [display_name, payoff]
		accept_label = "Pay $%d" % payoff
		consequence_summary = "Pay off this lender debt."
		enabled = bool(repayment.get("available", false)) and bool(repayment.get("enabled", false))
		disabled_reason = str(repayment.get("disabled_reason", "This loan cannot be repaid right now."))
	elif mode == "pawn":
		topic = "Pawn Services"
		summary = "%s addresses collateral, cash, and any open pawn tickets." % display_name
		accept_label = "Review Collateral"
		consequence_summary = "Open the pawn counter."
	else:
		var lender_option := _lender_hook(lender_id)
		if lender_option.is_empty():
			return {}
		var terms_summary := str(lender_option.get("terms_summary", "")).strip_edges()
		loan_terms = JsonCoerceScript._copy_dict(lender_option.get("loan_terms", {}))
		summary = str(lender_option.get("summary", definition.get("description", "They make a loan offer."))).strip_edges()
		consequence_summary = terms_summary if not terms_summary.is_empty() else "Accepting creates an active obligation."
		enabled = bool(lender_option.get("enabled", true))
		disabled_reason = str(lender_option.get("disabled_reason", "This offer is not available right now."))
	return {
		"id": str(entry.get("event_id", "lender_conversation:%s:%s" % [mode, lender_id])),
		"display_name": topic,
		"type": "lender_conversation",
		"interaction_mode": "triggered",
		"summary": summary.strip_edges(),
		"choices": [
			{
				"id": "accept",
				"label": accept_label,
				"text": summary.strip_edges(),
				"consequence_summary": consequence_summary,
				"loan_terms": loan_terms,
				"enabled": enabled,
				"disabled_reason": "" if enabled else disabled_reason,
				"requires_confirm": mode == "borrow",
			},
			{
				"id": "decline",
				"label": "Not Now",
				"text": "End the conversation without making a deal.",
				"consequence_summary": "Leave the conversation.",
				"enabled": true,
				"requires_confirm": false,
			},
		],
	}


func _resolve_lender_conversation_choice(entry: Dictionary, choice_id: String) -> void:
	if run_state == null:
		return
	var event_id := str(entry.get("event_id", ""))
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var lender_id := str(context.get("lender_id", "")).strip_edges()
	var mode := str(context.get("lender_mode", "borrow")).strip_edges().to_lower()
	if choice_id == "decline":
		run_state.complete_talk_event_resolution(event_id)
		_show_message("You leave the offer on the table.")
		_autosave_foundation_run("Autosaved.")
		_refresh_talk_dock()
		_refresh()
		return
	if choice_id != "accept" or lender_id.is_empty():
		_show_message("That conversation option is not available.")
		return
	var option := _lender_conversation_option(entry)
	var choice := _event_choice(option, choice_id)
	if choice.is_empty() or not bool(choice.get("enabled", true)):
		_show_message(str(choice.get("disabled_reason", "That option is no longer available.")))
		_refresh()
		return
	if mode == "repay":
		if _execute_lender_repayment(lender_id):
			run_state.complete_talk_event_resolution(event_id)
			_refresh_talk_dock()
	elif mode == "pawn":
		run_state.complete_talk_event_resolution(event_id)
		_refresh_talk_dock()
		open_pawn_counter(lender_id)
	else:
		_use_lender_hook_after_input_guard(lender_id, event_id)


func _cage_atm_inline_actions() -> Array:
	return CageAtmViewModelScript.inline_actions(run_state) if run_state != null else []


func _activate_cage_atm_action(object_id: String) -> bool:
	if not _room_action_authority_available():
		return false
	if run_state == null or str(run_state.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
		return false
	var parts := object_id.split(":")
	if parts.size() < 3:
		return false
	var rollback_run := run_state.capture_runtime_rollback()
	var result: Dictionary = {}
	if str(parts[1]) == "borrow":
		result = run_state.borrow_from_grand_casino_atm(int(parts[2]))
	elif str(parts[1]) == "repay":
		result = run_state.repay_grand_casino_atm_debt(-1 if str(parts[2]) == "full" else int(parts[2]))
	else:
		return false
	if bool(result.get("ok", false)):
		if not _advance_environment_turns_checked(1):
			run_state.restore_runtime_rollback(rollback_run)
			_refresh_runtime_environment_views()
			return false
		_autosave_foundation_run("Autosaved.")
	_show_message(str(result.get("message", "The ATM declines the transaction.")))
	_refresh_talk_dock()
	_refresh_runtime_environment_views()
	return bool(result.get("ok", false))


func _event_uses_canonical_popup_choice_surface(event_id: String) -> bool:
	return event_id in [RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID, "crew_planning_table"]


func _start_linda_cage_services(object_data: Dictionary) -> bool:
	if run_state == null or str(run_state.current_environment.get("archetype_id", "")) != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
		_show_message("Linda serves the account from the walkable Cage room.")
		_refresh()
		return false
	return start_dialogue("linda_cage_services", {
		"source": "casino_cage_counter",
		"source_object_id": str(object_data.get("object_id", "casino_fixture:cage_counter")),
	}, true)  # Inspection counts as deliberate room input.


func _buy_cage_chips(amount: int) -> bool:
	if run_state == null:
		return false
	var rollback_run := run_state.capture_runtime_rollback()
	var result := run_state.buy_grand_casino_chips(amount, run_state.grand_casino_chip_exchange_rate())
	if bool(result.get("ok", false)):
		if not _advance_environment_turns_checked(1):
			run_state.restore_runtime_rollback(rollback_run)
			_refresh_runtime_environment_views()
			return false
		if coach_overlay != null: coach_overlay.notify_action("cage:buy_chips")
		_autosave_foundation_run("Autosaved.")
	_show_message(str(result.get("message", "The Cage could not complete that buy-in.")))
	_refresh_talk_dock()
	_refresh_runtime_environment_views()
	return bool(result.get("ok", false))


func _cash_out_cage_chips() -> void:
	if run_state == null:
		return
	var rollback_run := run_state.capture_runtime_rollback()
	var result := run_state.cash_out_grand_casino_chips(-1, run_state.grand_casino_chip_exchange_rate())
	if bool(result.get("ok", false)):
		if not _advance_environment_turns_checked(1):
			run_state.restore_runtime_rollback(rollback_run)
			_refresh_runtime_environment_views()
			return
		if coach_overlay != null: coach_overlay.notify_action("cage:cash_out")
		_autosave_foundation_run("Autosaved.")
	_show_message(str(result.get("message", "The Cage could not complete that cash-out.")))
	_refresh_talk_dock()
	_refresh_runtime_environment_views()


func _complete_cage_players_card_review() -> void:
	if run_state == null or library == null:
		return
	var rollback_run := run_state.capture_runtime_rollback()
	var claim_result := run_state.claim_grand_casino_players_card_tier()
	if not bool(claim_result.get("ok", false)):
		_show_message(str(claim_result.get("message", "The Players Card tier is not ready.")))
		_refresh_talk_dock()
		return
	if not bool(claim_result.get("review_required", false)):
		if not _advance_environment_turns_checked(1):
			run_state.restore_runtime_rollback(rollback_run)
			_refresh_runtime_environment_views()
			return
		if coach_overlay != null: coach_overlay.notify_action("cage:review")
		_autosave_foundation_run("Autosaved.")
		_show_message(str(claim_result.get("message", "Linda issues the next Players Card tier.")))
		if run_state.is_tutorial_run() and str(claim_result.get("tier", "")) == RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE:
			start_dialogue("tutorial_linda_bronze_finish", {
				"event_id": "dialogue:tutorial_linda_bronze_finish",
				"source": "tutorial_bronze_review",
				"source_object_id": "casino_fixture:cage_counter",
			})
		_refresh_talk_dock()
		_refresh_runtime_environment_views()
		return
	if coach_overlay != null: coach_overlay.notify_action("cage:review")
	var dialogue_id := "tutorial_linda_gold_review" if run_state.is_tutorial_run() else "linda_gold_review"
	if not start_dialogue(dialogue_id, {"source": "cage_gold_review", "source_object_id": "casino_fixture:cage_counter"}, true):
		_show_message("Linda's Gold review is unavailable.")


func _use_cage_players_card_comp(comp_id: String) -> void:
	if run_state == null:
		return
	var rollback_run := run_state.capture_runtime_rollback()
	var result := run_state.grand_casino_players_card_comp_result(comp_id)
	if bool(result.get("ok", false)):
		GameModule.apply_result(run_state, result)
		game_audio.play_result_drink_audio_cue(result)
		var duration_minutes := maxi(0, int(result.get("duration_minutes", 0)))
		if duration_minutes > 0:
			var clock_result := run_state.advance_game_clock_minutes(duration_minutes)
			if not bool(clock_result.get("ok", false)):
				run_state.restore_runtime_rollback(rollback_run)
				_show_message(str(JsonCoerceScript._copy_array(clock_result.get("errors", []))[0]) if not JsonCoerceScript._copy_array(clock_result.get("errors", [])).is_empty() else "Time could not advance safely.")
				_refresh_runtime_environment_views()
				return
		else:
			if not _advance_environment_turns_checked(1):
				run_state.restore_runtime_rollback(rollback_run)
				_refresh_runtime_environment_views()
				return
		last_hook_result = result.duplicate(true)
		_advance_alcohol_absorption()
		_autosave_foundation_run("Autosaved.")
	_show_message(str(result.get("message", "Linda cannot use that comp right now.")))
	_refresh_talk_dock()
	_refresh_runtime_environment_views()


func _start_linda_ambient_dialogue(object_data: Dictionary) -> bool:
	if run_state == null:
		return false
	var status := run_state.demo_objective_status()
	var tier_id := str(status.get("players_card_tier", RunState.GRAND_CASINO_PLAYERS_CARD_TIER_NONE))
	if not bool(status.get("players_card_eligible", false)) or RunState.GRAND_CASINO_PLAYERS_CARD_TIERS.find(tier_id) < RunState.GRAND_CASINO_PLAYERS_CARD_TIERS.find(RunState.GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE):
		_show_message("Linda keeps the account formal until Bronze recognition.")
		_refresh()
		return true
	var ambient_ids := ["linda_main_floor_ambient_1", "linda_main_floor_ambient_2", "linda_main_floor_ambient_3"]
	var encounter_index := maxi(0, int(run_state.narrative_flags.get("grand_casino_linda_ambient_count", 0)))
	var dialogue_id := str(ambient_ids[encounter_index % ambient_ids.size()])
	run_state.narrative_flags["grand_casino_linda_ambient_count"] = encounter_index + 1
	return start_dialogue(dialogue_id, {
		"source": "casino_host_desk",
		"source_object_id": str(object_data.get("object_id", "casino_fixture:host_desk")),
	})


func _activate_event_response_action(action_object_id: String, lifecycle_rollback: Dictionary = {}) -> bool:
	if event_choice_resolution_pending:
		return false
	var payload := action_object_id.trim_prefix("event_response:")
	var separator := payload.find(":")
	if separator <= 0 or separator >= payload.length() - 1:
		_show_message("Event choice is not available.")
		_refresh()
		return false
	var event_id := payload.substr(0, separator)
	var choice_id := payload.substr(separator + 1)
	var event_option := _eligible_event_option(event_id)
	var live_choice := _event_choice(event_option, choice_id)
	if bool(live_choice.get("dismissal", false)):
		if _event_choice_popup_is_visible():
			if not input_policy.event_choice_popup_allows_event_resolution(event_id) \
					or str(pending_event_choice_popup_snapshot.get("popup_type", "")) != "interactable_event":
				return false
			_dismiss_interactable_event_popup()
			return true
		if selected_object_id != "event:%s" % event_id:
			return false
		_dismiss_interactable_event_selection()
		return true
	if _event_is_person_conversation(event_id, true):
		return _start_person_event_conversation(event_id)
	event_choice_resolution_pending = true
	if _can_stage_room_event_response(event_id):
		_event_response_generation += 1
		_event_response_transaction = {"step": 0, "generation": _event_response_generation, "event_id": event_id, "choice_id": choice_id, "caller_rollback": lifecycle_rollback}
		call_deferred("_advance_event_response_transaction", true, _event_response_generation)
	else:
		call_deferred("_finish_deferred_event_response_action", event_id, choice_id, lifecycle_rollback)
	return true


func _finish_deferred_event_response_action(event_id: String, choice_id: String, lifecycle_rollback: Dictionary = {}) -> void:
	if _can_stage_room_event_response(event_id):
		_event_response_generation += 1
		_event_response_transaction = {"step": 0, "generation": _event_response_generation, "event_id": event_id, "choice_id": choice_id, "caller_rollback": lifecycle_rollback}
		_advance_event_response_transaction()
		return
	activate_event_choice_action(event_id, choice_id)
	event_choice_resolution_pending = false


func _can_stage_room_event_response(event_id: String) -> bool:
	if run_state == null or run_state.is_tutorial_run() or current_game != null \
			or (talk_dock != null and talk_dock.conversation_active):
		return false
	if _event_choice_popup_is_visible():
		return current_screen in [SCREEN_ENVIRONMENT, SCREEN_EVENT, SCREEN_RESULT] \
			and input_policy.event_choice_popup_allows_event_resolution(event_id) \
			and str(pending_event_choice_popup_snapshot.get("popup_type", "")) == "interactable_event"
	return current_screen in [SCREEN_ENVIRONMENT, SCREEN_RESULT] \
		and current_context_mode == CONTEXT_MODE_EVENT \
		and selected_object_id == "event:%s" % event_id


func _advance_event_response_transaction(schedule_next: bool = true, expected_generation: int = -1) -> void:
	if _event_response_transaction.is_empty():
		return
	if expected_generation >= 0 and expected_generation != int(_event_response_transaction.get("generation", -1)):
		return
	var transaction := _event_response_transaction
	if schedule_next and int(transaction.get("last_step_frame", -1)) == Engine.get_process_frames():
		get_tree().process_frame.connect(Callable(self, "_advance_event_response_transaction").bind(true, int(transaction["generation"])), CONNECT_ONE_SHOT)
		return
	transaction["last_step_frame"] = Engine.get_process_frames()
	_event_response_dispatch_active = true
	match int(transaction["step"]):
		0:
			var rollback := _begin_event_choice_action(str(transaction["event_id"]), str(transaction["choice_id"]), transaction.get("caller_rollback", {}))
			if rollback.is_empty():
				_end_event_response_transaction()
				return
			transaction["rollback"] = rollback
			var prepared := _prepare_event_choice_resolution(str(transaction["event_id"]), str(transaction["choice_id"]), rollback)
			if prepared.has("terminal_result"):
				_finish_event_choice_action(rollback, prepared["terminal_result"])
				_end_event_response_transaction()
				return
			transaction["prepared"] = prepared
			transaction["step"] = 1
		1:
			var prepared: Dictionary = transaction["prepared"]
			var module: EventModule = prepared["module"]
			if module.can_resolve_ordinary_atomically(run_state, str(prepared["choice_id"])):
				transaction["result"] = module.resolve(run_state, prepared["environment"], str(prepared["choice_id"]), true)
				transaction["atomic_model"] = true
				transaction["step"] = 3
			else:
				var resolution: Dictionary = module.begin_owned_resolution(run_state, prepared["environment"], str(prepared["choice_id"]))
				if bool(resolution["complete"]):
					transaction["result"] = resolution["result"]
					transaction["step"] = 3
				else:
					transaction["step"] = 2
		2:
			transaction["result"] = transaction["prepared"]["module"].finish_owned_resolution()
			transaction["step"] = 3
		3:
			var result := _complete_event_choice_resolution(transaction["prepared"], transaction["result"])
			if not bool(result.get("ok", false)):
				_finish_event_choice_action(transaction["rollback"], result)
				_end_event_response_transaction()
				if bool(transaction.get("refresh_requested", false)): _finish_foundation_refresh()
				return
			transaction["completed_result"] = result
			if bool(transaction.get("refresh_requested", false)) and run_state != null and current_screen != SCREEN_START:
				_prepare_room_presentation_at_boundary()
				transaction["room_prepared"] = true
			transaction["step"] = 4
		4:
			if bool(transaction.get("refresh_requested", false)):
				_finish_foundation_refresh(bool(transaction.get("room_prepared", false)))
			_finish_event_choice_action(transaction["rollback"], transaction["completed_result"])
			transaction["step"] = 5
		5:
			_end_event_response_transaction()
			return
	_event_response_dispatch_active = false
	if schedule_next:
		get_tree().process_frame.connect(Callable(self, "_advance_event_response_transaction").bind(true, int(transaction.get("generation", -1))), CONNECT_ONE_SHOT)


func _end_event_response_transaction() -> void:
	_event_response_transaction = {}
	_event_response_dispatch_active = false
	event_choice_resolution_pending = false
	input_policy.sync_simulation_pause_owners()
	_request_crystal_ball_refresh()


func _drain_event_response_before_exit() -> void:
	for _step in range(6):
		if _event_response_transaction.is_empty():
			return
		_advance_event_response_transaction(false)


func _activate_meta_interactable_object(object_id: String) -> bool:
	if _sal_starter_offer_is_pending() and (run_state == null \
			or not run_state.neutral_talk_dismissed_at_current_boundary("dialogue:sal_starter_offer")):
		_resume_sal_starter_offer()
		return true
	var sell_requested := object_id == "meta_sal:sell"
	if sell_requested:
		object_id = "meta_sal:talk"
	if object_id == "travel:leave":
		focus_interactable_object(object_id)
		return open_world_map()
	if not focus_interactable_object(object_id):
		return false
	var object_data := _interactable_object(object_id)
	if object_data.is_empty():
		return false
	if not bool(object_data.get("interactive", bool(object_data.get("enabled", true)))):
		_show_message(str(object_data.get("disabled_reason", "Nothing to do here right now.")))
		_refresh()
		return false
	if not bool(object_data.get("enabled", true)):
		_show_message(str(object_data.get("disabled_reason", "Not available right now.")))
		_refresh()
		return false
	var object_type := str(object_data.get("object_type", ""))
	var source_id := str(object_data.get("source_id", ""))
	match object_type:
		CONTEXT_MODE_HOME_CONSOLE:
			return open_practice_console()
		CONTEXT_MODE_HOME_CONTAINER:
			open_meta_container(source_id)
			return true
		CONTEXT_MODE_META_BAG:
			open_meta_bag(int(source_id))
			return true
		CONTEXT_MODE_META_UPGRADE:
			buy_meta_home_upgrade()
			return true
		CONTEXT_MODE_META_TRADE_UP:
			open_meta_trade_up()
			return true
		CONTEXT_MODE_META_PAWN_COUNTER:
			open_meta_sell_counter()
			return true
		"sal_trade_table", "sal_ticket_machine":
			ticket_desk.open_sal_shop(source_id)
			return true
		CONTEXT_MODE_META_SAL_SHELF:
			open_meta_sal_shelf(int(source_id))
			return true
		CONTEXT_MODE_META_SAL_TALK:
			if sell_requested:
				open_meta_sell_counter()
				return true
			return _talk_to_sal()
		CONTEXT_MODE_TRAVEL:
			return open_world_map()
	_show_message("Inspect this first.")
	_refresh()
	return false


func _activate_event_object(event_id: String) -> bool:
	var event_option := _eligible_event_option(event_id)
	if event_option.is_empty():
		_show_message("Nothing is happening here right now.")
		_refresh()
		return false
	if _event_is_person_conversation(event_id, true):
		return _start_person_event_conversation(event_id)
	var choices: Array = event_option.get("choices", [])
	if choices.is_empty():
		_show_message("Choose a response.")
		_refresh()
		return false
	selected_event_id = event_id
	selected_event_choice_id = ""
	selected_event_label = str(event_option.get("display_name", event_id))
	selected_event_choice_label = ""
	selected_action_category = ACTION_CATEGORY_EVENTS
	_set_current_screen(SCREEN_EVENT)
	if not _show_interactable_event_popup(event_id):
		_show_message("Choose a response for %s in the event panel." % selected_event_label)
	_refresh()
	return true


func _show_interactable_event_popup(event_id: String, confirm_walk_choice: String = "") -> bool:
	var event_option := _eligible_event_option(event_id)
	if event_option.is_empty() or event_choice_popup_overlay == null or event_choice_popup_choices_list == null:
		return false
	pending_event_choice_popup_event_id = event_id
	pending_event_choice_popup_focus_choice_id = ""
	var rourke_event := event_id == RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID
	var summons := rourke_event and input_policy.rourke_call_pending()
	var phase := str(run_state.narrative_flags.get("grand_casino_showdown_step", "")) if rourke_event else ""
	var title := str(event_option.get("display_name", event_id))
	var phase_titles := {
		RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK: "The Walk",
		RunState.GRAND_CASINO_SHOWDOWN_STEP_PAT_DOWN: "The Search",
		RunState.GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION: "Rourke's Ledger",
	}
	if not summons:
		title = str(phase_titles.get(phase, title))
	var walk_choice := _event_choice(event_option, confirm_walk_choice) if phase == RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK else {}
	var confirming_walk := str(walk_choice.get("showdown_method", "")) in ["crew", "trash"]
	var choices: Array = [walk_choice] if confirming_walk else JsonCoerceScript._copy_array(event_option.get("choices", []))
	var summary := str(event_option.get("summary", "Something is available here."))
	if confirming_walk:
		title = "Confirm handoff" if str(walk_choice.get("showdown_method", "")) == "crew" else "Confirm discard"
		summary = "You can move one item. Rourke searches you after this choice."
		pending_event_choice_popup_focus_choice_id = confirm_walk_choice
	pending_event_choice_popup_snapshot = {
		"visible": true,
		"blocking": rourke_event,
		"popup_type": "interactable_event",
		"interaction_kind": "event",
		"dismissible": not rourke_event,
		"rourke_call": summons,
		"event_id": event_id,
		"trigger_context": {},
		"summary": summary,
		"choices": choices,
	}
	if event_choice_popup_title_label != null:
		event_choice_popup_title_label.text = title
	if event_choice_popup_summary_label != null:
		event_choice_popup_summary_label.text = summary
	popup_choices.clear_event_choice_popup_choices()
	var has_explicit_dismissal := false
	for choice_value in choices:
		if typeof(choice_value) != TYPE_DICTIONARY:
			continue
		var choice: Dictionary = choice_value
		has_explicit_dismissal = has_explicit_dismissal or bool(choice.get("dismissal", false))
		var choice_callback := Callable(self, "_dismiss_interactable_event_popup") if bool(choice.get("dismissal", false)) else Callable(self, "_activate_event_response_action").bind("event_response:%s:%s" % [event_id, str(choice.get("id", ""))])
		if phase == RunState.GRAND_CASINO_SHOWDOWN_STEP_WALK and not confirming_walk and str(choice.get("showdown_method", "")) in ["crew", "trash"]:
			choice_callback = Callable(self, "_show_interactable_event_popup").bind(event_id, str(choice.get("id", "")))
		if summons:
			var button := _button(str(choice.get("label", "")), Callable(self, "_activate_event_choice_popup_callback").bind(choice_callback))
			button.custom_minimum_size.y = maxf(56.0, button.custom_minimum_size.y)
			_set_control_font_size(button, 18)
			button.set_meta("event_id", event_id)
			button.set_meta("choice_id", str(choice.get("id", "")))
			button.button_down.connect(Callable(self, "_capture_event_choice_popup_button_press").bind(button, choice_callback))
			button.button_up.connect(Callable(self, "_defer_event_choice_popup_button_press_recovery"))
			event_choice_popup_choices_list.add_child(button)
			continue
		_add_wager_confirmation_card(
			str(choice.get("label", choice.get("id", ""))),
			object_panel.event_choice_action_detail(choice) if event_id == "crew_planning_table" else str(choice.get("text", "")),
			str(choice.get("consequence_summary", "")),
			choice_callback,
			confirming_walk or phase == RunState.GRAND_CASINO_SHOWDOWN_STEP_PAT_DOWN,
			[],
			event_id,
			str(choice.get("id", "")),
			event_id == "crew_planning_table" or rourke_event
		)
		if event_id == "crew_planning_table":
			var choice_card := event_choice_popup_choices_list.get_child(event_choice_popup_choices_list.get_child_count() - 1)
			for button in choice_card.find_children("*", "Button", true, false):
				if button is Button and button.has_meta("choice_id"):
					button.disabled = bool(choice.get("disabled", false)) or not bool(choice.get("enabled", true))
	if confirming_walk:
		_add_wager_confirmation_card("Choose another item", "Return to your inventory choices.", "",
			Callable(self, "_show_interactable_event_popup").bind(event_id), false, [], event_id, "change_walk_choice", true)
	if not has_explicit_dismissal and not rourke_event:
		_add_wager_confirmation_card(
			"Leave It",
			"Walk away without changing the run.",
			"No consequence.",
			Callable(self, "_dismiss_interactable_event_popup"),
			false,
			[],
			event_id,
			"dismiss"
		)
	popup_choices.present_event_choice_popup()
	return true


func _dismiss_interactable_event_popup() -> void:
	if input_policy.rourke_call_notice_visible():
		popup_choices.focus_first_event_choice()
		return
	if str(pending_event_choice_popup_snapshot.get("popup_type", "")) != "interactable_event":
		return
	popup_choices.hide_event_choice_popup()
	_dismiss_interactable_event_selection()


func _dismiss_interactable_event_selection() -> void:
	_clear_selected_event_choice()
	_set_current_screen(SCREEN_GAME if current_game != null else SCREEN_ENVIRONMENT)
	clear_interaction_focus(false, false)
	_show_message("You leave it alone.")
	_refresh()


func _start_conclusion_animation(result: Dictionary, popup_rect: Rect2) -> void:
	var animation_id := str(result.get("conclusion_animation", "")).strip_edges()
	if animation_id != "bankroll_transfer" or not bool(result.get("ok", false)):
		return
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	var bankroll_delta := int(result.get("bankroll_delta", deltas.get("bankroll_delta", 0)))
	if bankroll_delta <= 0:
		return
	_finish_conclusion_animation()
	var reduce_motion := _reduce_motion_enabled()
	var bill_count := clampi(5 + (bankroll_delta % 4), 5, 8)
	conclusion_animation_snapshot = {
		"kind": animation_id,
		"active": not reduce_motion,
		"reduce_motion": reduce_motion,
		"pulse": reduce_motion,
		"bill_count": 0 if reduce_motion else bill_count,
		"bankroll_delta": bankroll_delta,
		"duration_msec": 0 if reduce_motion else 900,
	}
	if reduce_motion or conclusion_animation_overlay == null:
		if conclusion_animation_overlay != null:
			conclusion_animation_overlay.visible = false
		return
	_clear(conclusion_animation_overlay)
	conclusion_animation_overlay.visible = true
	conclusion_animation_overlay.move_to_front()
	var overlay_rect := conclusion_animation_overlay.get_global_rect()
	var start := popup_rect.get_center()
	if popup_rect.size == Vector2.ZERO:
		start = overlay_rect.get_center()
	var end := Vector2(96, 24)
	if status_label != null:
		end = status_label.get_global_rect().get_center()
	start -= overlay_rect.position
	end -= overlay_rect.position
	for index in range(bill_count):
		var bill := TextureRect.new()
		bill.texture = UIArtScript.control_icon("cash_transfer")
		bill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bill.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bill.custom_minimum_size = Vector2(18, 18)
		bill.size = Vector2(18, 18)
		bill.position = start + Vector2(float(index % 3) * 5.0, float(index / 3) * 4.0)
		bill.modulate = Color("#69f0ae")
		conclusion_animation_overlay.add_child(bill)
		var tween := create_tween()
		conclusion_animation_tweens.append(tween)
		var delay := float(index) * 0.045
		var duration := 0.62 + float(index % 3) * 0.06
		tween.tween_property(bill, "position", end + Vector2(float(index % 2) * 3.0, 0.0), duration).set_delay(delay)
		tween.parallel().tween_property(bill, "modulate:a", 0.0, duration * 0.45).set_delay(delay + duration * 0.55)
	var cleanup := create_tween()
	conclusion_animation_tweens.append(cleanup)
	cleanup.tween_interval(0.94)
	cleanup.tween_callback(Callable(self, "_finish_conclusion_animation"))


func _conclusion_animation_source_rect(object_id: String = "") -> Rect2:
	if not object_id.strip_edges().is_empty():
		var normalized_object_rect := _generated_object_interaction_rect(object_id)
		if normalized_object_rect.size.x > 0.0 and normalized_object_rect.size.y > 0.0 and environment_canvas != null:
			var canvas_rect := environment_canvas.get_global_rect()
			return Rect2(
				canvas_rect.position + normalized_object_rect.position * canvas_rect.size,
				normalized_object_rect.size * canvas_rect.size
			)
	if environment_result_panel != null and environment_result_panel.visible:
		return environment_result_panel.get_global_rect()
	return Rect2()


func _finish_conclusion_animation() -> void:
	var active_tweens := conclusion_animation_tweens
	conclusion_animation_tweens = []
	for tween in active_tweens:
		if is_instance_valid(tween) and tween.is_valid():
			tween.kill()
	if conclusion_animation_overlay != null:
		_clear(conclusion_animation_overlay)
		conclusion_animation_overlay.visible = false
	conclusion_animation_snapshot["active"] = false


func clear_interaction_focus(animate_camera_return: bool = false, refresh_presentation: bool = true) -> void:
	hover_target_id = ""
	focus_target_id = ""
	selected_object_id = ""
	camera_focus_rect = Rect2()
	camera_focus_point = Vector2(0.5, 0.5)
	current_context_mode = CONTEXT_MODE_ROOM
	if refresh_presentation and environment_canvas != null:
		if _environment_canvas_snapshot_is_stale():
			_render_environment_canvas_snapshot()
		environment_canvas.set_selected_object("", not animate_camera_return)
		if run_state != null:
			_refresh_world_header()
	if refresh_presentation and actions_list != null:
		_schedule_action_panel_refresh()
	if refresh_presentation:
		coach_guidance.sync_talk_dock_coach_avoid_rect()


func _on_environment_object_hovered(object_id: String) -> void:
	hover_interactable_object(object_id)


func _on_environment_object_focused(object_id: String) -> void:
	if input_policy.rourke_call_captures_room_input():
		return
	if not pending_post_purchase_affinity_result.is_empty():
		pending_post_purchase_affinity_result = {}
		if current_screen == SCREEN_RESULT:
			_set_current_screen(SCREEN_ENVIRONMENT)
	var rendered_object := environment_canvas.interactable_object_view(object_id) if environment_canvas != null else {}
	var focused := focus_interactable_object_from_view(rendered_object) if not rendered_object.is_empty() else focus_interactable_object(object_id)
	if not focused:
		return
	coach_guidance.sync_coach_environment_anchor_geometry()
	if object_id == "travel:leave" and coach_overlay != null and coach_overlay.active_anchor_kind() == "interactable_object" and coach_overlay.active_anchor_id() == object_id:
		call_deferred("_activate_tutorial_map_object", object_id, coach_overlay.active_lesson_id())


func _activate_tutorial_map_object(object_id: String, lesson_id: String) -> void:
	if run_state == null or not run_state.is_tutorial_run() or input_policy.world_map_overlay_is_visible():
		return
	if coach_overlay == null or coach_overlay.active_lesson_id() != lesson_id or coach_overlay.active_anchor_id() != object_id:
		return
	activate_interactable_object(object_id)


func _on_environment_object_activated(object_id: String) -> void:
	if input_policy.rourke_call_captures_room_input():
		return
	if object_id.begins_with("room_action:"):
		var parts := object_id.split(":")
		if parts.size() == 3:
			_activate_attached_room_action(parts[1].uri_decode(), parts[2].uri_decode())
		return
	activate_interactable_object(object_id, true)


func _invite_to_pool_night(key: String) -> void:
	var state := BarPoolNight.view(run_state)
	if state.get("key") != key or state.invited or state.phase != "open" or current_screen != SCREEN_ENVIRONMENT:
		return
	var dialogue := library.dialogue("bar_pool_night_invite")
	var context := {"trigger": "pool_night", "type": "dialogue", "dialogue_id": "bar_pool_night_invite",
		"source": "pool_night", "environment_snapshot": RunState.environment_context_snapshot(run_state.current_environment)}
	if run_state.enqueue_dialogue("bar_pool_night_invite", BarPoolNight.invite_event_id(key),
			_normalized_talk_speaker(dialogue.speaker), dialogue.start, "pool_night", context):
		BarPoolNight.mark_invited(run_state, key)
		_refresh_talk_dock()
		if not dev_game_test_mode:
			_queue_environment_runtime_autosave()


func _on_bar_pool_round_requested(key: String, phase: String) -> void:
	var invite_id := BarPoolNight.invite_event_id(key) if phase == "open" else ""
	if current_screen != SCREEN_ENVIRONMENT or input_policy.modal_contract_blocks_player_input(invite_id):
		return
	if BarPoolNight.enter_round(run_state, key, phase):
		if not invite_id.is_empty() and run_state.dismiss_talk_event_without_effect(invite_id):
			_refresh_talk_dock()
		environment_canvas.set_pool_night(BarPoolNight.view(run_state))
		if not dev_game_test_mode:
			_queue_environment_runtime_autosave()


func _on_bar_pool_bid_requested(key: String, action: String, quote: int) -> void:
	if current_screen != SCREEN_ENVIRONMENT or input_policy.modal_contract_blocks_player_input():
		return
	if BarPoolNight.Wager.negotiate(run_state, key, action, quote):
		environment_canvas.set_pool_night(BarPoolNight.table_view(run_state))
		if action == "accept":
			call_deferred("_refresh")
		if not dev_game_test_mode:
			_queue_environment_runtime_autosave()


func _on_bar_pool_match_boundary(key: String, phase: String) -> void:
	var table = environment_canvas.bar_interior.pool
	var recorded := BarPoolNight.Wager.record_table(run_state, key, table) if phase == "cash_rack" else BarPoolNight.record_table(run_state, key, phase, table)
	if not recorded:
		return
	if table.match_state.winner >= 0:
		var state := BarPoolNight.table_view(run_state)
		environment_canvas.set_pool_night(state)
		if state.get("phase") == "champion":
			_show_message("Pool Night champion! The Champ Trophy is yours.")
		call_deferred("_refresh")
	if not dev_game_test_mode:
		_queue_environment_runtime_autosave()


func _on_bar_bottles_dropped(count: int) -> void:
	if run_state == null or _is_meta_session() or run_state.is_terminal():
		return
	if run_state.current_environment.get("archetype_id") != "bar" or input_policy.modal_contract_blocks_player_input():
		return
	if run_state.record_bar_bottle_drops(count) <= 0:
		return
	if not dev_game_test_mode:
		_queue_environment_runtime_autosave()
	call_deferred("_refresh")


func _on_environment_view_geometry_changed() -> void:
	coach_guidance.sync_coach_environment_anchor_geometry()


func _on_game_surface_view_geometry_changed() -> void:
	coach_guidance.sync_coach_game_surface_anchor_geometry()


func _render_foundation_snapshots(prepared_environment_snapshot: Dictionary = {}, prepared_game_snapshot: Variant = null) -> void:
	var terminal_report := _is_failure_screen() or _is_victory_screen()
	var game_visible := _is_game_focus_mode() and not terminal_report
	var environment_visible := not terminal_report and (not game_visible or current_game.uses_room_focus())
	var game_snapshot: Dictionary = {}
	if game_visible:
		game_snapshot = prepared_game_snapshot if prepared_game_snapshot is Dictionary else _game_view_snapshot(true)
	if environment_canvas != null:
		var observers: Array = run_state.current_environment.get("room_observers", {}).values() if run_state != null else []
		environment_canvas.room_observer = game_snapshot.get("room_observer", observers.front() if not observers.is_empty() and environment_visible else {})
		environment_canvas.focused_game_object = room_focus_stage.object_id if room_focus_stage != null and (game_visible or room_focus_stage.object_id == "sal_ticket_machine") else ""
	if environment_canvas != null and environment_visible:
		if prepared_environment_snapshot.is_empty():
			_render_environment_canvas_snapshot()
		else:
			_apply_environment_canvas_snapshot(prepared_environment_snapshot)
	if ticket_desk != null:
		ticket_desk.sync_entry()
	if game_surface_canvas != null:
		game_surface_canvas.set_game_module(current_game if game_visible else null)
		if game_visible:
			if next_game_surface_realtime_refresh_units <= 0 \
					and bool(game_snapshot.get("surface_realtime_state_refresh", false)):
				var entry_msec := int(game_snapshot.get("surface_time_msec", _environment_simulation_time_msec()))
				var entry_patch := _game_surface_realtime_entry_anchor_patch(entry_msec, game_snapshot)
				if not entry_patch.is_empty():
					for entry_key in entry_patch.keys():
						game_snapshot[entry_key] = entry_patch[entry_key]
					next_game_surface_realtime_refresh_units = entry_msec * GAME_SURFACE_REALTIME_REFRESH_HZ + 1000
			game_surface_canvas.render_game_snapshot(game_snapshot)


func _render_embedded_action_snapshot_patch() -> bool:
	if game_surface_canvas == null or current_game == null or run_state == null:
		return false
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	var debug_enabled := not debug_timing.is_empty()
	var debug_stage_started_usec := Time.get_ticks_usec() if debug_enabled else 0
	var current_state: Dictionary = game_surface_canvas.realtime_surface_state()
	var patch: Dictionary = _with_presentation_reads(FoundationActionViewModelScript.embedded_action_view_patch.bind(self, current_state))
	if patch.is_empty():
		return false
	if debug_enabled:
		debug_timing["refresh_snapshot_model"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	var prospective_state: Dictionary = current_state.duplicate(false)
	for patch_key in patch.keys():
		prospective_state[patch_key] = patch[patch_key]
	var now_msec := _environment_simulation_time_msec()
	var realtime_refresh_required := bool(patch.get("surface_action_realtime_refresh_required", true))
	var realtime_patch := _game_surface_realtime_state_patch(now_msec, prospective_state) if realtime_refresh_required else {}
	var combined_patch := patch.duplicate(false)
	combined_patch.erase("surface_action_realtime_refresh_required")
	for realtime_key in realtime_patch.keys():
		combined_patch[realtime_key] = realtime_patch[realtime_key]
	if debug_enabled:
		debug_timing["refresh_snapshot_realtime"] = Time.get_ticks_usec() - debug_stage_started_usec
		debug_stage_started_usec = Time.get_ticks_usec()
	game_surface_canvas.set_game_module(current_game)
	game_surface_canvas.apply_surface_state_patch(combined_patch)
	if environment_canvas != null and combined_patch.has("room_observer"):
		environment_canvas.room_observer = combined_patch.room_observer
	if debug_enabled:
		debug_timing["refresh_snapshot_canvas_apply"] = Time.get_ticks_usec() - debug_stage_started_usec
	if not realtime_patch.is_empty():
		next_game_surface_realtime_refresh_units = now_msec * GAME_SURFACE_REALTIME_REFRESH_HZ + 1000
	return true


func _render_environment_canvas_snapshot() -> void:
	if environment_canvas != null and _room_catalog_owner == _current_room_catalog_owner():
		_apply_environment_canvas_snapshot(_with_presentation_reads(_environment_view_snapshot))


func _apply_environment_canvas_snapshot(snapshot: Dictionary) -> void:
	if environment_canvas == null:
		return
	environment_canvas.set_reserved_overlay_rect(coach_guidance.current_talk_dock_environment_reserved_rect())
	environment_canvas.render_owned_environment_snapshot(snapshot)
	var bracket: Dictionary = snapshot.get("pool_night", {})
	if bracket.get("phase") == "open" and not bracket.get("invited", false):
		call_deferred("_invite_to_pool_night", bracket.key)
	if not environment_canvas.focused_game_object.is_empty() and environment_canvas.selected_object_id != environment_canvas.focused_game_object:
		environment_canvas.set_selected_object(environment_canvas.focused_game_object, false)
	if _travel_destination_preparation_matches_room():
		travel_destination_preparation["canvas_publications"] = int(travel_destination_preparation.get("canvas_publications", 0)) + 1
	if environment_canvas.environment_id == "punchline_back_room":
		environment_canvas.update_ticket_monitors(run_state)
	rendered_environment_snapshot_signature = _environment_snapshot_signature()
	rendered_character_offer_presence_stamp = _character_offer_visible_cache_stamp()


func _environment_canvas_snapshot_is_stale() -> bool:
	if environment_canvas == null or run_state == null:
		return false
	return rendered_environment_snapshot_signature != _environment_snapshot_signature()


func _environment_snapshot_signature() -> PackedByteArray:
	return EnvironmentInteractionViewModelScript.snapshot_signature(run_state)


func _environment_view_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	var recent_result := _recent_result_snapshot()
	var archetype := _current_environment_archetype()
	var world_map_visible := world_map_overlay != null and world_map_overlay.visible
	var snapshot: Dictionary = EnvironmentInteractionViewModelScript.environment_snapshot(run_state, {
		"recent_result": recent_result,
		"drunk_effect_mode": settings.drunk_effect_mode(),
		"reduce_motion": _reduce_motion_enabled(),
		"high_contrast": _high_contrast_enabled(),
		"accessibility": view_snapshots.current_accessibility_snapshot(),
		"travel_choices": _travel_choice_view_list(),
		"selected_travel_target_id": selected_travel_target_id,
		"selected_travel_label": selected_travel_label,
		"venue_open_status": _environment_open_status(archetype),
		"venue_open_status_text": TutorialFlowScript.environment_status_text(run_state, archetype, run_state.game_minute_of_day()),
		"world_map_overlay_visible": world_map_visible,
		"world_map": _world_map_snapshot() if world_map_visible else {},
		"event_options": _eligible_event_option_view_list(),
		"selected_event_id": selected_event_id,
		"selected_event_choice_id": selected_event_choice_id,
		"selected_event_label": selected_event_label,
		"selected_event_choice_label": selected_event_choice_label,
		"item_offers": _item_offer_view_list(),
		"inventory_items": _inventory_item_view_list(),
		"shopkeeper_available": _shopkeeper_available(),
		"selected_item_offer_id": selected_item_offer_id,
		"selected_item_offer_label": selected_item_offer_label,
		"selected_item_offer_price": selected_item_offer_price,
		"last_item_result": last_item_result,
		"service_options": _service_hook_view_list(),
		"lender_options": _lender_hook_view_list(),
		"selected_service_hook_id": selected_service_hook_id,
		"selected_service_hook_label": selected_service_hook_label,
		"selected_lender_hook_id": selected_lender_hook_id,
		"selected_lender_hook_label": selected_lender_hook_label,
		"last_hook_result": last_hook_result,
		"interactable_objects": _interactable_object_view_list(),
		"outcome_object_id": _outcome_object_id(recent_result),
		"outcome_message": _outcome_message(recent_result),
	})
	snapshot["scenario_presentation"] = ScenarioEngine.active_presentation(run_state.current_environment)
	snapshot["pool_night"] = BarPoolNight.table_view(run_state)
	snapshot["scenario_layout_audit"] = JsonCoerceScript._copy_dict(run_state.current_environment.get("scenario_layout_audit", {}))
	snapshot["scenario_layout_authority_digest"] = str(run_state.current_environment.get("scenario_layout_authority_digest", ""))
	if user_settings != null and bool(user_settings.developer_slot_placement_mode):
		snapshot["developer_placement_progress"] = _developer_placement_progress_snapshot(
			run_state.current_environment
		)
	return snapshot


func _developer_placement_progress_snapshot(environment: Dictionary) -> Dictionary:
	var coverage := DeveloperPlacementStoreScript.coverage_snapshot()
	var missing := JsonCoerceScript._copy_array(coverage.get("missing_layout_ids", []))
	return {
		"layout_id": DeveloperPlacementStoreScript.layout_id(environment),
		"saved": DeveloperPlacementStoreScript.layout_saved(environment),
		"saved_layout_count": int(coverage.get("saved_layout_count", 0)),
		"expected_layout_count": int(coverage.get("expected_layout_count", 0)),
		"missing_layout_count": missing.size(),
		"next_missing_layout_id": str(
			coverage.get("next_missing_layout_id", missing[0] if not missing.is_empty() else "")
		),
		"complete": bool(coverage.get("complete", false)),
		"practice_session": _is_environment_test_session(),
	}


func _interactable_object_view_list() -> Array:
	return _presentation_value("interactables", _build_interactable_object_view_list)


func _build_interactable_object_view_list() -> Array:
	var catalog_key := _interactable_object_cache_key()
	if not interactable_object_catalog_cache_valid or interactable_object_catalog_cache_key != catalog_key:
		interactable_object_catalog_cache = EnvironmentInteractionViewModelScript.deduplicated_scenario_instruction_records(
			EnvironmentInteractionControllerScript.interactable_object_view_list(self)
		)
		interactable_object_catalog_cache_valid = true
		interactable_object_catalog_cache_key = catalog_key
		interactable_object_view_cache_valid = false
	var view_key := "%s|%s|%s|%s|%d" % [catalog_key, hover_target_id, focus_target_id, selected_object_id, CharacterOfferModelScript.interaction_cache_stamp(run_state)]
	if interactable_object_view_cache_valid and interactable_object_view_cache_key == view_key:
		return interactable_object_view_cache.duplicate(true)
	interactable_object_view_cache = []
	var offer_records: Array = EnvironmentInteractionControllerScript._attach_character_offers(self, interactable_object_catalog_cache)
	for object_value in offer_records:
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object_data := (object_value as Dictionary).duplicate(false)
		var object_id := str(object_data.get("object_id", ""))
		object_data["hovered"] = object_id == hover_target_id
		object_data["focused"] = object_id == focus_target_id
		object_data["selected"] = object_id == selected_object_id
		interactable_object_view_cache.append(object_data)
	interactable_object_view_cache_valid = true
	interactable_object_view_cache_key = view_key
	return interactable_object_view_cache.duplicate(true)


func _interactable_object_cache_key() -> String:
	if run_state == null:
		return "no-run"
	return "%d|%s|%s|%s|%s|%s" % [
		run_state.get_instance_id(),
		str(run_state.room_presentation_revision()),
		JSON.stringify([run_state.delivery_physical_interactions(), run_state.delivery_arrival_interaction()]),
		selected_event_id,
		selected_event_choice_id,
		selected_item_offer_id,
	]


func _home_interactable_objects() -> Array:
	return EnvironmentInteractionControllerScript.home_interactable_objects(self)


func _hook_interactable_objects(object_type: String, options: Array) -> Array:
	return EnvironmentInteractionControllerScript.hook_interactable_objects(self, object_type, options)


func _interactable_object(object_id: String) -> Dictionary:
	return EnvironmentInteractionControllerScript.interactable_object(self, object_id)


func _parent_home_return_interactable_object() -> Dictionary:
	return EnvironmentInteractionControllerScript.parent_home_return_interactable_object(self)


func _travel_leave_interactable_object() -> Dictionary:
	return EnvironmentInteractionControllerScript.travel_leave_interactable_object(self)


func _travel_leave_preview_lines(travel_choices: Array, direct_room_exit: Dictionary) -> Array:
	return EnvironmentInteractionViewModelScript.travel_leave_preview_lines(travel_choices, direct_room_exit)


func _local_parent_home_door_travel_choice(target_id: String) -> Dictionary:
	return EnvironmentInteractionControllerScript.local_parent_home_door_travel_choice(self, target_id)


func _local_parent_home_door_kind(target_id: String) -> String:
	return EnvironmentInteractionControllerScript.local_parent_home_door_kind(self, target_id)


func _current_environment_archetype_id() -> String:
	return EnvironmentInteractionControllerScript.current_environment_archetype_id(self)


func _parent_home_node_id() -> String:
	return EnvironmentInteractionControllerScript.parent_home_node_id(self)


func _parent_home_parent_target_id() -> String:
	return EnvironmentInteractionControllerScript.parent_home_parent_target_id(self)


func _environment_game_runtime_state(game_id: String) -> Dictionary:
	var game := _room_game_source_for_id(game_id)
	if game == null or run_state == null:
		return {}
	var state := game.environment_runtime_state(run_state, run_state.current_environment)
	return state.duplicate(true) if typeof(state) == TYPE_DICTIONARY else {}


func _environment_game_object_state(game_id: String) -> Dictionary:
	var game := _room_game_source_for_id(game_id)
	if game == null or run_state == null:
		return {}
	var state := game.environment_object_state(run_state, run_state.current_environment)
	return state.duplicate(true) if typeof(state) == TYPE_DICTIONARY else {}


func _environment_game_fixture_object_states(game_id: String) -> Dictionary:
	var result: Dictionary = {}
	var game := _room_game_source_for_id(game_id)
	if game == null or run_state == null:
		return result
	if not game.has_method("environment_object_state_for_state_key"):
		return result
	var layout := _current_environment_layout()
	var fixture_counts := JsonCoerceScript._copy_dict(layout.get("game_fixture_counts", {}))
	var fixture_count := maxi(1, int(fixture_counts.get(game_id, 1)))
	for fixture_index in range(fixture_count):
		var state_key := game_id if fixture_index == 0 else "%s:%d" % [game_id, fixture_index + 1]
		var object_id := "game:%s" % state_key
		var state_value: Variant = game.call("environment_object_state_for_state_key", run_state, run_state.current_environment, state_key)
		if typeof(state_value) == TYPE_DICTIONARY:
			result[object_id] = (state_value as Dictionary).duplicate(true)
	return result


func _game_state_key_from_object_id(object_id: String, game_id: String) -> String:
	if object_id.begins_with("game:"):
		var key := object_id.substr("game:".length()).strip_edges()
		if not key.is_empty():
			return key
	return game_id


func _make_interactable_object(source: Dictionary) -> Dictionary:
	return EnvironmentInteractionViewModelScript.make_interactable_object(source, {
		"hover_target_id": hover_target_id,
		"focus_target_id": focus_target_id,
		"selected_object_id": selected_object_id,
	})


func _interaction_rect_for_object(object_id: String, object_type: String, index: int) -> Rect2:
	return EnvironmentInteractionViewModelScript.interaction_rect_for_object(object_id, object_type, index, _environment_layout_view())


func _generated_object_interaction_rect(object_id: String) -> Rect2:
	var layout := _environment_layout_view()
	var object_rects: Variant = layout.get("object_rects", {})
	return EnvironmentInteractionViewModelScript.rect_from_dict((object_rects as Dictionary).get(object_id, {})) if typeof(object_rects) == TYPE_DICTIONARY and (object_rects as Dictionary).has(object_id) else Rect2()


func _current_environment_layout() -> Dictionary:
	return _environment_layout_view().duplicate(true)


func _environment_layout_view() -> Dictionary:
	if run_state == null:
		return {}
	var room := run_state.current_environment
	var archetype_id := str(room.get("archetype_id", ""))
	var serialized: Variant = room.get("layout", {})
	if serialized is Dictionary and not serialized.is_empty():
		if archetype_id != RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID:
			return serialized
		var saved_item_spots: Variant = serialized.get("item_spots", [])
		if saved_item_spots is Array and not saved_item_spots.is_empty():
			return serialized

	var archetype_layout: Variant = _environment_archetype(archetype_id).get("layout", {})
	if serialized is Dictionary and not serialized.is_empty():
		if archetype_layout is Dictionary:
			var compatible: Dictionary = serialized.duplicate(false)
			compatible["item_spots"] = JsonCoerceScript._copy_array(archetype_layout.get("item_spots", []))
			return compatible
		return serialized
	return archetype_layout if archetype_layout is Dictionary else {}


func _rect_to_dict(rect: Rect2) -> Dictionary:
	if EnvironmentInteractionViewModelScript != null:
		return EnvironmentInteractionViewModelScript.rect_to_dict(rect)
	return _builtin_rect_to_dict(rect)


func _builtin_rect_to_dict(rect: Rect2) -> Dictionary:
	return {"x": rect.position.x, "y": rect.position.y, "w": rect.size.x, "h": rect.size.y}


func _rect_from_dict(value: Variant) -> Rect2:
	return EnvironmentInteractionViewModelScript.rect_from_dict(value)


func _active_play_surface_global_rect() -> Rect2:
	if game_surface_canvas != null and game_surface_canvas.visible:
		return game_surface_canvas.get_global_rect()
	if environment_canvas != null:
		return environment_canvas.get_global_rect()
	return Rect2()


func _vector2_to_dict(value: Vector2) -> Dictionary:
	if EnvironmentInteractionViewModelScript != null:
		return EnvironmentInteractionViewModelScript.vector2_to_dict(value)
	return {"x": value.x, "y": value.y}


func _vector2_from_dict(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	return EnvironmentInteractionViewModelScript.vector2_from_dict(value, fallback)


func _game_view_snapshot(read_only_render_result: bool = false) -> Dictionary:
	return _with_presentation_reads(FoundationActionViewModelScript.game_view_snapshot.bind(self, read_only_render_result))


func _with_presentation_reads(read: Callable) -> Variant:
	if _presentation_reading:
		return read.call()
	var game := current_game
	_presentation_reading = true
	if game != null and run_state != null:
		game.begin_presentation_reads(run_state, run_state.current_environment)
	var result: Variant = read.call()
	if game != null:
		game.end_presentation_reads()
	_presentation_reads.clear()
	_presentation_reading = false
	return result


func _presentation_value(key: String, read: Callable) -> Variant:
	if not _presentation_reading:
		return read.call()
	if not _presentation_reads.has(key):
		_presentation_reads[key] = read.call()
	return _presentation_reads[key]


func _current_game_surface_ui_state() -> Dictionary:
	if FoundationActionViewModelScript == null:
		FoundationActionViewModelScript = script_loader.consume_run_ui_script_prewarm_result(
			str(RUN_UI_SCRIPT_PATHS.get("FoundationActionViewModelScript", ""))
		) as Script
	if FoundationActionViewModelScript == null:
		return {}
	return _presentation_value("surface_ui", FoundationActionViewModelScript.current_game_surface_ui_state.bind(self))


func _focused_talk_speaker_snapshot() -> Dictionary:
	return FoundationActionViewModelScript.focused_talk_speaker_snapshot(self)


func _current_game_result_snapshot(read_only_render_result: bool = false) -> Dictionary:
	return FoundationActionViewModelScript.current_game_result_snapshot(self, read_only_render_result)


func _current_game_embeds_result_feedback() -> bool:
	return FoundationActionViewModelScript.current_game_embeds_result_feedback(self)


func _store_current_game_surface_ui_state(ui_state: Dictionary, deep_copy: bool = true) -> void:
	game_surface_ui_state = ui_state.duplicate(deep_copy)


func _preserved_game_surface_preference_state(ui_state: Dictionary) -> Dictionary:
	return FoundationActionViewModelScript.preserved_game_surface_preference_state(self, ui_state)


func _surface_renderer_for_game_definition(definition: Dictionary) -> String:
	return FoundationActionViewModelScript.surface_renderer_for_game_definition(self, definition)


func _surface_life_for_renderer(renderer: String) -> String:
	return FoundationActionViewModelScript.surface_life_for_renderer(self, renderer)


func _surface_cast_for_renderer(renderer: String) -> String:
	return FoundationActionViewModelScript.surface_cast_for_renderer(self, renderer)


func _refresh_consequence_labels() -> void:
	var has_recent_consequence := false
	if consequence_panel != null:
		consequence_panel.visible = has_recent_consequence
		consequence_panel.custom_minimum_size = Vector2(0, 0)
	if consequence_heading_label != null:
		consequence_heading_label.visible = has_recent_consequence
	if message_label != null:
		message_label.visible = false
	if consequence_state_label != null:
		consequence_state_label.visible = false
	if consequence_result_label != null:
		consequence_result_label.visible = false
	if consequence_story_label != null:
		consequence_story_label.visible = false
	if consequence_cards_scroll != null:
		consequence_cards_scroll.visible = has_recent_consequence
	if consequence_cards_list != null and consequence_cards_list.get_child_count() > 0:
		_clear(consequence_cards_list)


func _run_report_outcome_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	_render_run_report()
	return JsonCoerceScript._copy_dict(run_report_model.get("outcome", {}))


func _victory_container_item_choices() -> Array:
	if run_state == null or library == null:
		return []
	return RunReportViewModelScript.carried_keepsake_choices(run_state.inventory, RunReportViewModelScript.catalog_by_id(library.items),
		run_state.challenge_modifiers().get("meta_collection_loadout", []))


func _consequence_view_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	var recent_result := _recent_result_snapshot()
	var deltas: Dictionary = recent_result.get("deltas", {})
	var recent_message := _player_facing_text(str(recent_result.get("message", "")))
	if recent_message.is_empty() and message_label != null:
		recent_message = _player_facing_text(message_label.text)
	if presented_bankroll_hold_active:
		recent_message = "Result resolving."
	return TerminalConsequenceViewModelScript.consequence_snapshot(run_state, {
		"recent_result": recent_result,
		"recent_bankroll_delta": _visible_recent_bankroll_delta(int(recent_result.get("bankroll_delta", deltas.get("bankroll_delta", 0)))),
		"recent_message": recent_message,
		"suspicion_cues": _suspicion_cue_view_list(),
		"security_cues": _security_cue_view_list(),
		"story_messages": _story_message_view_list(),
		"inventory_items": _inventory_view_list(),
		"debt_items": _debt_view_list(),
		"flag_labels": _flag_view_list(),
		"travel_choices": _travel_choice_view_list(),
		"pressure": _run_pressure_view(),
		"presented_bankroll": _presented_bankroll(),
		"economy": status_hud.economy_cue_text(),
		"current_game_active": current_game != null,
		"item_labeler": Callable(self, "_item_id_list_label"),
		"travel_labeler": Callable(self, "_travel_id_list_label"),
	})


func _refresh_environment_result_feedback() -> void:
	if environment_result_panel == null:
		return
	if _is_failure_screen() or _is_victory_screen():
		environment_result_panel.visible = false
		return
	var view := _environment_result_feedback_view()
	var visible := bool(view.get("visible", false))
	environment_result_panel.visible = visible
	if not visible:
		return
	var bankroll_delta := int(view.get("bankroll_delta", 0))
	var suspicion_delta := int(view.get("suspicion_delta", 0))
	var result: Dictionary = view.get("result", {})
	var accent := _environment_result_feedback_accent(result, bankroll_delta, suspicion_delta)
	environment_result_panel.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color("#080817", 0.96), accent, 1))
	if environment_result_title_label != null:
		environment_result_title_label.text = str(view.get("title", "Result")).left(28)
		_set_control_font_color(environment_result_title_label, accent)
	if environment_result_body_label != null:
		environment_result_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		environment_result_body_label.text = str(view.get("text", ""))
		_set_control_font_color(environment_result_body_label, VisualStyle.SOFT)


func _environment_result_feedback_view() -> Dictionary:
	if run_state == null:
		return {"visible": false}
	if _current_game_embeds_result_feedback():
		return {"visible": false}
	var result := {} if not immediate_environment_acknowledgement.is_empty() else _recent_result_snapshot()
	var deltas: Dictionary = result.get("deltas", {})
	var bankroll_delta := int(result.get("bankroll_delta", deltas.get("bankroll_delta", 0)))
	var outcome_delta: Variant = result.get("outcome_bankroll_delta", bankroll_delta)
	if _feedback_is_integer(outcome_delta):
		bankroll_delta = int(outcome_delta)
	var suspicion_delta := int(result.get("suspicion_delta", deltas.get("suspicion_delta", 0)))
	var message := immediate_environment_acknowledgement if not immediate_environment_acknowledgement.is_empty() else _outcome_message(result)
	var currency_lead := _environment_result_currency_lead(result, suspicion_delta)
	var round_net_lead := _round_net_feedback_lead(result)
	if _recorded_result_game(result) != null and _recorded_result_game(result).uses_round_net_feedback() and round_net_lead.is_empty() and str(result.get("currency", "")) not in ["cash", "chips"]:
		bankroll_delta = int(result.get("bankroll_delta", deltas.get("bankroll_delta", 0)))
	if not currency_lead.is_empty():
		bankroll_delta = 0
		message = "%s\n%s" % [currency_lead, message]
	if not round_net_lead.is_empty():
		bankroll_delta = 0
		message = "%s\n%s" % [round_net_lead, message]
	if message.is_empty() and message_label != null:
		message = _player_facing_text(message_label.text)
	if message.strip_edges().is_empty() and bankroll_delta == 0 and suspicion_delta == 0:
		return {"visible": false}
	return {
		"visible": true,
		"anchor": "environment_panel_top_right",
		"interaction_kind": "informational_result",
		"dismissible": true,
		"title": "Result",
		"text": _environment_result_feedback_text(message, bankroll_delta, 0 if not currency_lead.is_empty() else suspicion_delta),
		"message": message,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"object_id": _outcome_object_id(result),
		"music_outcome_schedule": JsonCoerceScript._copy_dict(result.get("music_outcome_schedule", last_music_outcome_schedule)),
		"result": result.duplicate(true),
	}


func _environment_result_feedback_text(message: String, bankroll_delta: int, suspicion_delta: int) -> String:
	var base := _player_facing_text(message).strip_edges()
	if base.is_empty():
		base = "Outcome recorded."
	var delta_parts: Array[String] = []
	if bankroll_delta != 0:
		delta_parts.append("$%+d" % bankroll_delta)
	if suspicion_delta != 0:
		delta_parts.append("Heat %+d" % suspicion_delta)
	if delta_parts.is_empty():
		return base
	var suffix := "  %s" % " / ".join(delta_parts)
	return "%s%s" % [base, suffix]


func _environment_result_currency_lead(result: Dictionary, suspicion_delta: int) -> String:
	if bool(result.get("applied_currency_unknown", false)):
		var unknown_lead := "Chip loss unknown; penalty %d chips." % absi(int(result.get("nominal_bankroll_delta", 0)))
		return unknown_lead + (" Heat %+d" % suspicion_delta if suspicion_delta != 0 else "")
	var applied := GameModule.applied_currency_settlement(result)
	var settlement := JsonCoerceScript._copy_dict(result.get("settlement", {}))
	if applied.is_empty():
		if str(result.get("currency", settlement.get("currency", ""))) != "chips" or not result.has("currency_delta") and not settlement.has("delta"):
			return ""
	var raw_delta: Variant = applied.get("delta", result.get("currency_delta", settlement.get("delta", null)))
	if typeof(raw_delta) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(raw_delta)) or float(raw_delta) != float(int(raw_delta)):
		return ""
	var delta := int(raw_delta)
	var lead := "Chip change: %+d chips." % delta
	if suspicion_delta != 0:
		lead += " Heat %+d" % suspicion_delta
	return lead


func _feedback_is_integer(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and float(value) == float(int(value))


func _environment_result_feedback_accent(result: Dictionary, bankroll_delta: int, suspicion_delta: int) -> Color:
	var tone := _outcome_card_tone(result, bankroll_delta, suspicion_delta)
	match tone:
		"risk":
			return VisualStyle.PINK_2
		"cost":
			return VisualStyle.ORANGE
		"positive":
			return VisualStyle.TEAL
		_:
			return VisualStyle.CYAN_2


func _outcome_card_tone(_result: Dictionary, bankroll_delta: int, suspicion_delta: int) -> String:
	if suspicion_delta > 0:
		return "risk"
	if bankroll_delta < 0:
		return "cost"
	if bankroll_delta > 0:
		return "positive"
	return "neutral"


func _item_id_list_label(items: Array) -> String:
	var labels: Array = []
	for item in items:
		var item_id := str(item)
		var item_definition := library.item(item_id) if library != null else {}
		labels.append(str(item_definition.get("display_name", _label_from_id(item_id))) if not item_definition.is_empty() else _label_from_id(item_id))
	return ", ".join(labels)


func _travel_id_list_label(items: Array) -> String:
	var labels: Array = []
	for item in items:
		var target_id := str(item)
		if target_id.is_empty():
			continue
		var route := library.route(target_id) if library != null else {}
		var archetype := _environment_archetype(target_id)
		var label := str(route.get("label", archetype.get("display_name", "")))
		if label.is_empty():
			label = _travel_label_from_archetype(archetype, target_id)
		labels.append(label)
	return ", ".join(labels)


func _recent_result_snapshot() -> Dictionary:
	if not last_hook_result.is_empty():
		return last_hook_result.duplicate(true)
	if not last_item_result.is_empty():
		return last_item_result.duplicate(true)
	if not last_game_result.is_empty():
		return last_game_result.duplicate(true)
	if current_game == null and not last_environment_runtime_result.is_empty():
		return last_environment_runtime_result.duplicate(true)
	return _result_from_story_log(run_state.story_log)


func _recent_result_readonly() -> Dictionary:
	if not last_hook_result.is_empty():
		return last_hook_result
	if not last_item_result.is_empty():
		return last_item_result
	if not last_game_result.is_empty():
		return last_game_result
	if current_game == null and not last_environment_runtime_result.is_empty():
		return last_environment_runtime_result
	return _result_from_story_log(run_state.story_log)


func _result_from_story_log(entries: Array) -> Dictionary:
	for index in range(entries.size() - 1, -1, -1):
		var entry: Variant = entries[index]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var story_entry := entry as Dictionary
		if _story_is_unwagered_game_observation(story_entry):
			continue
		var message := str(story_entry.get("message", ""))
		if message.is_empty():
			message = _story_entry_label(story_entry)
		var restored := GameModule.build_action_result({
			"ok": true,
			"type": str(story_entry.get("type", "story_summary")),
			"source_id": str(story_entry.get("id", story_entry.get("game_id", story_entry.get("item_id", "")))),
			"game_id": str(story_entry.get("game_id", "")),
			"action_id": str(story_entry.get("action_id", "")),
			"won": bool(story_entry.get("won", false)),
			"bankroll_delta": int(story_entry.get("bankroll_delta", 0)),
			"suspicion_delta": int(story_entry.get("suspicion_delta", 0)),
			"deltas": {
				"bankroll_delta": int(story_entry.get("bankroll_delta", 0)),
				"suspicion_delta": int(story_entry.get("suspicion_delta", 0)),
				"messages": [message],
				"ended": bool(story_entry.get("ended", false)),
			},
			"message": message,
			"environment_id": str(story_entry.get("environment_id", "")),
		})
		var feedback_keys := ["currency", "currency_delta", "chips_delta", "settlement", "message_key", "message_params", "nominal_bankroll_delta"]
		var recorded_game := _recorded_result_game(story_entry)
		if recorded_game != null:
			feedback_keys.append_array(recorded_game.story_feedback_keys())
		for key in feedback_keys:
			if story_entry.has(key):
				var value: Variant = story_entry[key]
				restored[key] = value.duplicate(true) if typeof(value) in [TYPE_DICTIONARY, TYPE_ARRAY] else value
		if _recorded_game_uses_chips(story_entry):
			restored["currency"] = "chips"
			if not restored.has("currency_delta"):
				var recorded_settlement := JsonCoerceScript._copy_dict(restored.get("settlement", {}))
				restored["currency_delta"] = int(recorded_settlement.get("delta", story_entry.get("chips_delta", story_entry.get("bankroll_delta", 0))))
		var applied := GameModule.applied_currency_settlement(story_entry)
		if not applied.is_empty():
			restored["applied_currency_settlement"] = applied
			restored["currency"] = "chips"
			restored["currency_delta"] = int(applied.delta)
			restored["chips_delta"] = int(applied.chips_delta)
			restored["bankroll_delta"] = int(applied.cash_delta)
			restored["deltas"]["bankroll_delta"] = int(applied.cash_delta)
			restored["deltas"]["chips_delta"] = int(applied.chips_delta)
		elif _story_is_unmeasured_game_penalty(story_entry):
			restored["currency"] = "chips"
			restored["applied_currency_unknown"] = true
			restored["nominal_bankroll_delta"] = int(story_entry.get("nominal_bankroll_delta", story_entry.get("bankroll_delta", 0)))
			restored.erase("currency_delta")
			restored.erase("chips_delta")
			restored.erase("settlement")
			restored["bankroll_delta"] = 0
			restored["deltas"]["bankroll_delta"] = 0
			restored["message"] = recorded_game.unmeasured_penalty_message(story_entry, int(restored.nominal_bankroll_delta))
			restored["messages"] = [restored.message]
			restored["deltas"]["messages"] = [restored.message]
		elif str(restored.get("currency", "")) == "chips":
			var chip_delta := int(restored.get("currency_delta", story_entry.get("bankroll_delta", 0)))
			restored["chips_delta"] = chip_delta
			restored["bankroll_delta"] = 0
			restored["deltas"]["bankroll_delta"] = 0
			restored["deltas"]["chips_delta"] = chip_delta
		if not restored.has("currency") and _round_net_feedback_delta(restored) != null:
			var recorded_archetype := str(story_entry.get("environment_archetype_id", ""))
			if not recorded_archetype.is_empty() and not RunState.GRAND_CASINO_ARCHETYPE_IDS.has(recorded_archetype) and not _environment_archetype(recorded_archetype).is_empty():
				restored["currency"] = "cash"
		var round_net: Variant = _round_net_feedback_delta(restored)
		if round_net != null:
			restored["outcome_bankroll_delta"] = int(round_net)
			if str(story_entry.get("message", "")).is_empty():
				restored["message"] = recorded_game.settled_round_message()
				restored["messages"] = [restored.message]
				restored["deltas"]["messages"] = [restored.message]
		return restored
	return {}


func _recorded_game_uses_chips(entry: Dictionary) -> bool:
	var game_id := str(entry.get("game_id", ""))
	if run_state == null or str(entry.get("type", "")) != "game_action" or not RunState.GRAND_CASINO_CHIP_GAME_IDS.has(game_id):
		return false
	if entry.has("currency"):
		return str(entry.get("currency", "")) == "chips"
	var settlement := JsonCoerceScript._copy_dict(entry.get("settlement", {}))
	if settlement.has("currency"):
		return str(settlement.get("currency", "")) == "chips"
	var recorded_archetype := str(entry.get("environment_archetype_id", "")).strip_edges()
	var recorded_id := str(entry.get("environment_id", "")).strip_edges()
	var recorded_environment := {}
	if not recorded_archetype.is_empty():
		recorded_environment["archetype_id"] = recorded_archetype
	elif RunState.GRAND_CASINO_ARCHETYPE_IDS.has(recorded_id):
		recorded_environment["archetype_id"] = recorded_id
	elif not recorded_id.is_empty():
		recorded_environment["id"] = recorded_id
	else:
		return false
	return GameModule.presentation_currency_for_game(run_state, game_id, recorded_environment) == "chips"


func _suspicion_cue_view_list() -> Array:
	var cues: Array = run_state.suspicion.get("cues", [])
	var result: Array = []
	for index in range(cues.size() - 1, -1, -1):
		var cue: Variant = cues[index]
		if typeof(cue) != TYPE_DICTIONARY:
			continue
		var cue_data := cue as Dictionary
		var amount := int(cue_data.get("amount", 0))
		var label := _label_from_id(str(cue_data.get("id", "cue")).replace(":", " "))
		if amount > 0:
			result.append("%s notices you (%+d heat)" % [label.left(36), amount])
		elif amount < 0:
			result.append("%s eases pressure (%+d heat)" % [label.left(36), amount])
		else:
			result.append(label.left(44))
		if result.size() >= 2:
			break
	return result


func _security_cue_view_list() -> Array:
	var result: Array = []
	for cue in JsonCoerceScript._copy_array(run_state.current_environment.get("suspicion_cues", [])):
		var label := str(cue)
		if not label.is_empty():
			result.append(label)
	return result


func _inventory_view_list() -> Array:
	var result: Array = []
	if run_state == null:
		return result
	for item_value in run_state.inventory:
		var item_id := _inventory_value_id(item_value)
		if item_id.is_empty():
			continue
		if typeof(item_value) == TYPE_DICTIONARY:
			var runtime_label := str((item_value as Dictionary).get("display_name", "")).strip_edges()
			result.append(runtime_label if not runtime_label.is_empty() else _inventory_item_label(item_id))
			continue
		var item_definition := library.item(item_id) if library != null else {}
		if item_definition.is_empty():
			result.append(_inventory_item_label(item_id))
			continue
		var label := str(item_definition.get("display_name", _label_from_id(item_id)))
		result.append(label)
	return result


func _debt_view_list() -> Array:
	var result: Array = []
	for debt_entry in JsonCoerceScript._copy_array(run_state.debt):
		if typeof(debt_entry) != TYPE_DICTIONARY:
			continue
		var debt_data := debt_entry as Dictionary
		result.append(_debt_entry_view_line(debt_data))
	return result


func _debt_entry_view_line(debt_data: Dictionary) -> String:
	var label := _label_from_id(str(debt_data.get("lender_id", debt_data.get("id", "debt"))))
	var balance := int(debt_data.get("balance", 0))
	var status := _label_from_id(str(debt_data.get("status", "active")))
	var schedule := _debt_schedule_text(debt_data)
	var kind := str(debt_data.get("debt_kind", "cash"))
	if kind == "favor":
		return "%s wants %d favor%s, %s (%s)" % [label, balance, "" if balance == 1 else "s", schedule, status]
	if kind == "pawn":
		var item_name := str(debt_data.get("collateral_item_name", debt_data.get("collateral_item_id", "collateral")))
		var principal := maxi(0, int(debt_data.get("principal", balance)))
		return "%s holds %s; borrowed %d, buy-back %d, %s (%s)" % [label, item_name, principal, balance, schedule, status]
	return "%s balance %d, %s (%s)" % [label, balance, schedule, status]


func _debt_schedule_text(debt_data: Dictionary) -> String:
	var status := str(debt_data.get("status", "active"))
	if status == "favor_due":
		return "favor due now"
	if status == "overdue":
		var pressure := int(debt_data.get("next_pressure_turns", 0))
		return "next pressure in %d turn%s" % [pressure, "" if pressure == 1 else "s"] if pressure > 0 else "overdue now"
	var turns := int(debt_data.get("turns_remaining", debt_data.get("deadline_turns", 0)))
	if turns <= 0:
		return "due now"
	return "due in %d turn%s" % [turns, "" if turns == 1 else "s"]


func _flag_view_list() -> Array:
	var result: Array = []
	for key in run_state.narrative_flags.keys():
		if _flag_value_is_visible(run_state.narrative_flags[key]):
			result.append(_label_from_id(str(key)))
	result.sort()
	return result


func _flag_value_is_visible(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT:
			return int(value) != 0
		TYPE_FLOAT:
			return not is_zero_approx(float(value))
		TYPE_STRING:
			return not str(value).strip_edges().is_empty()
		TYPE_ARRAY:
			return not (value as Array).is_empty()
		TYPE_DICTIONARY:
			return not (value as Dictionary).is_empty()
		_:
			return value != null


func _story_message_view_list() -> Array:
	var result: Array = []
	for index in range(run_state.story_log.size() - 1, -1, -1):
		var entry: Variant = run_state.story_log[index]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		result.append(_story_entry_label(entry as Dictionary))
		if result.size() >= 3:
			break
	return result


func _story_entry_label(entry: Dictionary) -> String:
	var message := _player_facing_text(str(entry.get("message", "")))
	if not message.is_empty():
		return message
	var type := str(entry.get("type", "story"))
	match type:
		"game_action":
			return "%s %+d" % [_game_display_name(str(entry.get("game_id", ""))), int(entry.get("bankroll_delta", 0))]
		"item_purchase":
			return "Bought %s" % str(entry.get("item_name", entry.get("item_id", "item")))
		"item_sale":
			return "Sold %s" % str(entry.get("item_name", entry.get("item_id", "item")))
		"travel":
			return "Traveled to %s" % str(entry.get("to_environment_name", entry.get("to_archetype_id", "destination")))
		"event":
			var event_id := str(entry.get("event_id", entry.get("id", "event")))
			var definition := library.event(event_id) if library != null else {}
			var title := str(definition.get("display_name", "")).strip_edges()
			return "Event: %s" % _player_facing_text(title if not title.is_empty() else _label_from_id(event_id))
		_:
			return _label_from_id(type)


func _default_stake() -> int:
	var range := _stake_range()
	return int(range.get("default", 1))


func _show_message(text: String) -> void:
	var notice_lines: Array = []
	if run_state != null and run_state.has_method("grand_casino_atm_pending_interest_notifications"):
		var pending_notices: Array = run_state.grand_casino_atm_pending_interest_notifications()
		if not pending_notices.is_empty() and not _event_choice_popup_is_visible():
			for notice_value in run_state.consume_grand_casino_atm_interest_notifications():
				if typeof(notice_value) == TYPE_DICTIONARY:
					notice_lines.append(str((notice_value as Dictionary).get("message", "")))
	var combined_text := text
	if not notice_lines.is_empty():
		combined_text = "%s %s" % [" ".join(notice_lines), text]
	var display_text := _player_facing_text(combined_text.strip_edges())
	if message_label != null:
		message_label.text = display_text
	if start_status_label != null and run_state == null:
		start_status_label.text = display_text


func _on_surface_audio_status_changed(message: String) -> void:
	_show_message(message)


func _show_environment_action_acknowledgement(text: String) -> void:
	immediate_environment_acknowledgement = _player_facing_text(text.strip_edges())
	_show_message(text)


func _player_facing_text(text: String) -> String:
	var result := text
	result = result.replace("Suspicion", "Heat")
	result = result.replace("suspicion", "heat")
	return result


func _style_hud_for_recent_consequence() -> void:
	if status_label == null:
		return
	var result := _recent_result_readonly()
	var deltas: Dictionary = result.get("deltas", {})
	var bankroll_delta := int(result.get("outcome_bankroll_delta", result.get("bankroll_delta", deltas.get("bankroll_delta", 0))))
	var suspicion_delta := int(result.get("suspicion_delta", deltas.get("suspicion_delta", 0)))
	var color := VisualStyle.SOFT
	var pressure_state := str(_run_pressure_view().get("state", ""))
	if pressure_state == "victory":
		color = VisualStyle.TEAL
	elif pressure_state == "failed":
		color = VisualStyle.PINK_2
	elif pressure_state == "recovery":
		color = VisualStyle.ORANGE
	elif suspicion_delta > 0:
		color = VisualStyle.PINK_2
	elif bankroll_delta < 0:
		color = VisualStyle.ORANGE
	elif bankroll_delta > 0:
		color = VisualStyle.TEAL
	_set_control_font_color(status_label, color)


func _on_start_pressed(player_request: bool = false) -> bool:
	return main_menu.on_start_pressed(player_request)


func _open_first_lesson_choice() -> bool:
	return main_menu.open_first_lesson_choice()


func _on_first_lesson_choice_input(event: InputEvent) -> void:
	main_menu.on_first_lesson_choice_input(event)


func _cancel_first_lesson_choice() -> void:
	main_menu.close_first_lesson_choice()


func _confirm_first_lesson_start() -> void:
	if first_lesson_choice == null or not first_lesson_choice.visible:
		return
	main_menu.close_first_lesson_choice()
	main_menu.start_tutorial_run(true)


func _on_first_lesson_custom_action(action: StringName) -> void:
	if action == &"skip_tutorial":
		main_menu.confirm_first_lesson_skip()


func _on_new_run_confirmation_input(event: InputEvent) -> void:
	main_menu.on_new_run_confirmation_input(event)


func _cancel_new_run_start() -> void:
	main_menu.close_new_run_confirmation()


func _confirm_new_run_start() -> void:
	var action := _pending_new_run_start
	main_menu.close_new_run_confirmation()
	if action.is_valid():
		action.call()


func start_or_continue_primary(player_request: bool = false) -> bool:
	if player_request and current_screen == SCREEN_START and _should_stage_player_continue() and autosave_loadable_available:
		return _load_foundation_run_from_slot(true, true)
	if _has_foundation_save():
		return _load_foundation_run_from_slot(true, player_request)
	return main_menu.on_start_pressed(player_request)


func request_delete_saved_run() -> void:
	main_menu.request_delete_saved_run()


func confirm_delete_saved_run() -> void:
	main_menu.confirm_delete_saved_run()


func request_tutorial_replay(player_request: bool = false) -> bool:
	return main_menu.request_new_run_start(start_tutorial_run.bind(player_request))


func start_tutorial_run(player_request: bool = false) -> bool:
	return main_menu.start_tutorial_run(player_request)


func request_skip_tutorial() -> void:
	if _web_manual_save_pending:
		return
	if run_state == null or not run_state.is_tutorial_run() or tutorial_skip_dialog == null:
		return
	tutorial_skip_dialog.popup_centered(CONFIRMATION_DIALOG_SIZE)


func start_generated_foundation_run(player_request: bool = false) -> bool:
	return main_menu.request_new_run_start(main_menu.start_generated_foundation_run_confirmed.bind(player_request))


func start_meta_quick_run() -> bool:
	return main_menu.request_new_run_start(Callable(self, "_start_meta_quick_run_confirmed"))


func _start_meta_quick_run_confirmed() -> bool:
	return main_menu.start_meta_quick_run_confirmed()


func _apply_meta_collection_loadout_to_run(target: RunState) -> void:
	main_menu.apply_meta_collection_loadout_to_run(target)


func _save_foundation_run_before_leaving(status_text: String) -> bool:
	if _player_map_travel_staged:
		return false
	_finish_player_map_travel(true)
	_drain_rourke_resolution()
	if not _settle_terminal_meta_before_replacement():
		return false
	if run_state == null or _is_meta_session() or dev_game_test_mode:
		return true
	if _room_recovery_active_for_current_room():
		pending_autosave = false
		pending_autosave_after_frame = -1
		return true
	if run_state.is_tutorial_run() and run_state.is_terminal():
		return main_menu.complete_tutorial_profile() and main_menu.clear_tutorial_resume_slot()
	_invalidate_deferred_embedded_action_refresh()
	var settling_game := current_game
	var was_settling := game_exit_settle_active
	_set_game_exit_settle_active(false)
	_checkpoint_current_game_surface_ui_state()
	if current_game != null and not current_game.foundation_save_ready(run_state, run_state.current_environment):
		current_game.checkpoint_surface_ui_state({}, run_state, run_state.current_environment)
	if was_settling and settling_game != null:
		settling_game.cancel_chunked_exit_settle()
	if _autosave_foundation_run(status_text, true):
		return true
	_show_message("Could not save the run. Your run is still open; choose Save to retry.")
	_refresh()
	return false


func return_to_main_menu() -> bool:
	return main_menu.return_to_main_menu()


func exit_game() -> void:
	main_menu.exit_game()


func _on_leave_without_saving_input(event: InputEvent) -> void:
	main_menu.on_leave_without_saving_input(event)


func cancel_leave_without_saving() -> void:
	main_menu.close_leave_without_saving_confirmation()


func confirm_leave_without_saving() -> void:
	main_menu.confirm_leave_without_saving()


func support_diagnostics_text() -> String:
	var saved: Dictionary = save_service.last_save_outcome if save_service != null else {}
	var loaded: Dictionary = save_service.last_load_outcome if save_service != null else {}
	return JSON.stringify(SupportDiagnosticsScript.snapshot(saved, loaded, autosave_last_error_code), "  ")


func open_settings_menu() -> void:
	settings.open_settings_menu()


func close_settings_menu() -> void:
	settings.close_settings_menu()


func _on_developer_slot_placement_shortcut_toggled(enabled: bool) -> void:
	settings.on_developer_slot_placement_shortcut_toggled(enabled)


func _on_settings_booster_box_requested(series: String) -> void:
	settings.on_settings_booster_box_requested(series)


func _is_environment_test_session() -> bool:
	return dev_environment_test_mode and run_state != null


func _on_developer_placement_lock_requested(request: Dictionary) -> void:
	room_workshop.on_developer_placement_lock_requested(request)


func _on_developer_placement_reset_requested(request: Dictionary) -> void:
	room_workshop.on_developer_placement_reset_requested(request)


func _on_developer_slot_layer_requested(request: Dictionary) -> void:
	room_workshop.on_developer_slot_layer_requested(request)


func _on_developer_slot_scale_requested(request: Dictionary) -> void:
	room_workshop.on_developer_slot_scale_requested(request)


func _on_developer_placement_undo_requested(request: Dictionary) -> void:
	room_workshop.on_developer_placement_undo_requested(request)


func _on_developer_placement_promote_requested() -> void:
	room_workshop.on_developer_placement_promote_requested()


func _on_developer_placement_refresh_requested() -> void:
	var refresh_result := room_workshop.refresh_developer_authored_environment()
	if not bool(refresh_result.get("ok", false)):
		_show_message(str(refresh_result.get("error", "Saved placements could not refresh in this room yet.")))


func _on_developer_layout_save_requested(request: Dictionary) -> void:
	room_workshop.on_developer_layout_save_requested(request)


func _on_developer_placement_export_requested(pending_request: Dictionary) -> void:
	room_workshop.on_developer_placement_export_requested(pending_request)


func _on_coach_lesson_seen(lesson_id: String) -> void:
	coach_guidance.on_coach_lesson_seen(lesson_id)


func _on_coach_lesson_completed(lesson_id: String) -> void:
	coach_guidance.on_coach_lesson_completed(lesson_id)


func _resume_after_completed_tutorial_action(lesson_id: String, expected_generation: int) -> void:
	coach_guidance.resume_after_completed_tutorial_action(lesson_id, expected_generation)


func _on_coach_dialogue_requested(lesson_id: String, dialogue_id: String, dialogue_node: String) -> void:
	coach_guidance.on_coach_dialogue_requested(lesson_id, dialogue_id, dialogue_node)


func _drunk_effect_mode() -> String:
	return settings.drunk_effect_mode()


func _reduce_motion_enabled() -> bool:
	return user_settings != null and user_settings.reduce_motion


func _high_contrast_enabled() -> bool:
	return user_settings != null and user_settings.high_contrast


func open_inventory_page() -> void:
	if bool(_enter_meta_location(META_LOCATION_HOME).get("ok", false)):
		open_meta_container()


func open_meta_home() -> void:
	_enter_meta_location(META_LOCATION_HOME)


func _enter_meta_location(location_id: String, tutorial_handoff: bool = false) -> Dictionary:
	if not script_loader.ensure_run_ui_built():
		return {"ok": false, "errors": [RUN_UI_UNAVAILABLE_MESSAGE]}
	if not _settle_terminal_meta_before_replacement():
		return {"ok": false, "errors": [save_status_message]}
	var clean_location := location_id.strip_edges()
	if clean_location == META_LOCATION_START_RUN:
		if not start_meta_quick_run():
			return {"ok": false, "errors": [RUN_UI_UNAVAILABLE_MESSAGE]}
		return {"ok": true, "errors": []}
	var pawn_location := _meta_pawn_location_id()
	if clean_location != pawn_location:
		clean_location = META_LOCATION_HOME
	if library == null:
		_initialize_foundation()
	if clean_location == pawn_location:
		_ensure_full_content_library_loaded()
	if meta_collection_service == null:
		_initialize_meta_collection()
	var rollback := ui_recovery.capture()
	if run_state == null or not _is_meta_session():
		run_state = RunState.new()
		var meta_challenge := {
			"id": TUTORIAL_META_HOME_CHALLENGE_ID,
			"mode": "tutorial",
			"tutorial": true,
			"display_name": "First Night Home Handoff",
		} if tutorial_handoff else {}
		run_state.start_new("META-HOME", meta_challenge)
		run_state.begin_act(1)
		run_state.narrative_flags["_meta_home_session"] = true
		run_state.narrative_flags["tutorial_meta_home_handoff"] = true if tutorial_handoff else false
		if tutorial_handoff and library != null:
			var completed_home_handoff_lessons := {}
			for lesson_value in library.tutorial_lessons:
				if typeof(lesson_value) != TYPE_DICTIONARY:
					continue
				var lesson_id := str((lesson_value as Dictionary).get("id", "")).strip_edges()
				if str((lesson_value as Dictionary).get("scope", "")) == "tutorial_run" \
						and not lesson_id.is_empty() \
						and lesson_id != TUTORIAL_META_HOME_CARD_LESSON_ID:
					completed_home_handoff_lessons[lesson_id] = true
			run_state.narrative_flags["tutorial_lessons_completed"] = completed_home_handoff_lessons
	meta_session_active = true
	meta_session_location_id = clean_location
	run_state.narrative_flags["_meta_home_session"] = true
	run_state.run_status = RunState.RUN_STATUS_ACTIVE
	var applied := _apply_meta_environment(clean_location)
	if not bool(applied.get("ok", false)):
		ui_recovery.restore(rollback)
		return applied
	popup_choices.hide_event_choice_popup()
	_hide_run_inventory_popup()
	_hide_run_journal_popup()
	_hide_world_map_overlay()
	_hide_travel_transition()
	_cancel_travel_presentation()
	_reset_game_surface_runtime_state()
	_set_active_game_binding()
	current_game = null
	last_game_result = {}
	last_item_result = {}
	last_hook_result = {}
	game_surface_ui_state = {}
	selected_action_category = ACTION_CATEGORY_TRAVEL if clean_location == pawn_location else ACTION_CATEGORY_ITEMS
	_set_current_screen(SCREEN_ENVIRONMENT)
	close_content_group_config()
	close_challenge_selection()
	settings.close_settings_menu()
	if start_menu_controls != null:
		start_menu_controls.visible = false
	if start_menu_intro != null:
		start_menu_intro.visible = false
	if game_test_menu != null:
		game_test_menu.visible = false
	if coach_overlay != null:
		coach_overlay.suspend()
	coach_guidance.configure_coach_for_run()
	_clear_room_selections()
	clear_interaction_focus()
	_show_message("Home is ready." if clean_location == META_LOCATION_HOME else "Sal's Pawn Shop is open.")
	_refresh()
	if tutorial_handoff:
		coach_guidance.defer_boundary_refresh()
	if clean_location == pawn_location and _sal_starter_offer_is_pending():
		_resume_sal_starter_offer()
	return applied


func _exit_meta_session() -> void:
	status_hud.hide_run_menu()
	popup_choices.hide_event_choice_popup()
	run_configuration.close_run_configuration()
	close_meta_item_interaction()
	_hide_run_inventory_popup()
	_hide_run_journal_popup()
	_hide_world_map_overlay()
	_hide_travel_transition()
	_cancel_travel_presentation()
	_finish_conclusion_animation()
	_reset_game_surface_runtime_state()
	_set_active_game_binding()
	current_game = null
	run_state = null
	coach_guidance.clear_run_guidance_for_start_screen()
	meta_session_active = false
	meta_session_location_id = ""
	meta_last_panel_message = ""
	_set_current_screen(SCREEN_START)
	if run_screen != null:
		run_screen.visible = false
	if start_screen != null:
		start_screen.visible = true
	if start_menu_controls != null:
		start_menu_controls.visible = true
	if start_menu_intro != null:
		start_menu_intro.visible = true
	if game_test_menu != null:
		game_test_menu.visible = false
	main_menu.restore_main_menu_surface_visibility()
	game_audio.stop_procedural_music()
	main_menu.refresh_start_screen()


func _is_meta_session() -> bool:
	return meta_session_active and run_state != null and bool(run_state.narrative_flags.get("_meta_home_session", false))


func _meta_pawn_location_id() -> String:
	_ensure_meta_session_controller()
	return meta_session_controller.pawn_location_id()


func _apply_meta_environment(location_id: String) -> Dictionary:
	if run_state == null:
		return {"ok": false, "errors": ["That location requires an active session."]}
	var rollback := ui_recovery.capture()
	var built := _meta_environment_result(location_id)
	var environment: Dictionary = (built.get("environment", {}) as Dictionary).duplicate(true) if typeof(built.get("environment", {})) == TYPE_DICTIONARY else {}
	if environment.is_empty():
		ui_recovery.restore(rollback)
		var build_error := "That location could not be prepared safely."
		_show_message(build_error)
		return {"ok": false, "errors": [build_error]}
	var installed := ui_recovery.install_lifecycle_environment(environment)
	if not bool(installed.get("ok", false)):
		ui_recovery.restore(rollback)
		var install_errors := JsonCoerceScript._copy_array(installed.get("errors", []))
		var install_error := str(install_errors[0]) if not install_errors.is_empty() else "That location could not be entered safely."
		_show_message(install_error)
		return {"ok": false, "errors": [install_error]}
	if typeof(built.get("home_state", {})) == TYPE_DICTIONARY and not (built.get("home_state", {}) as Dictionary).is_empty():
		run_state.home_state = (built.get("home_state", {}) as Dictionary).duplicate(true)
	_invalidate_travel_view_cache()
	_refresh_run_action_service()
	return {"ok": true, "errors": [], "environment": run_state.current_environment.duplicate(true)}


func _ensure_meta_session_controller() -> void:
	if meta_session_controller == null:
		meta_session_controller = MetaSessionControllerScript.new()
	meta_session_controller.configure(library, meta_collection_service)


func _meta_environment_result(location_id: String) -> Dictionary:
	_ensure_meta_session_controller()
	return meta_session_controller.build_environment_result(location_id, run_state)


func _meta_interactable_object_view_list() -> Array:
	_ensure_meta_session_controller()
	return meta_session_controller.interactable_object_view_list(meta_session_location_id, run_state, hover_target_id, focus_target_id, selected_object_id)


func _meta_home_summary_view() -> Dictionary:
	_ensure_meta_session_controller()
	return meta_session_controller.home_summary_view()


func open_meta_container(container_id: String = "") -> void:
	coach_guidance.record_tutorial_action_if_authored("open_meta_container")
	if coach_overlay != null and coach_overlay.notify_action("open_meta_container"):
		coach_guidance.consume_recorded_tutorial_action("open_meta_container")
	_open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_CONTAINER, selected_meta_item_key, container_id)


func open_meta_bag(instance_id: int) -> void:
	var selected_key := "meta:bag:%d" % instance_id if instance_id > 0 else ""
	_open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_BAGS, selected_key)


func buy_meta_home_upgrade() -> void:
	var result: Dictionary = meta_collection_service.purchase_housing_upgrade()
	if bool(result.get("ok", false)):
		_persist_or_warn(meta_collection_service, "Home upgrade", true)
		if not bool(_apply_meta_environment(META_LOCATION_HOME).get("ok", false)):
			_refresh()
			return
		meta_last_panel_message = str(result.get("message", "Home upgraded."))
	var message := str(result.get("message", "Upgrade unavailable."))
	if _meta_store_save_pending():
		message += "\n" + STORE_SAVE_PENDING_MESSAGE
		meta_last_panel_message = message
	_show_meta_popup("Upgrade Home", message, "meta_upgrade")
	_add_meta_close_card()
	_refresh()


func open_meta_trade_up() -> void:
	meta_trade_selected_instance_ids.clear()
	_open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_TRADE)


func open_meta_sal_shelf(slot_index: int) -> void:
	if _sal_starter_offer_is_pending():
		_resume_sal_starter_offer()
		return
	_ensure_meta_session_controller()
	var rows := meta_session_controller.sal_shelf_rows()
	if slot_index < 0 or slot_index >= rows.size():
		_show_meta_popup("Sal's Shelf", "That shelf spot does not exist.", "meta_sal_shelf")
		_add_meta_close_card()
		return
	var row := JsonCoerceScript._copy_dict(rows[slot_index])
	if not bool(row.get("occupied", false)):
		_show_meta_popup("Empty Shelf", "This locked shelf spot is empty. A later victory may restock it.", "meta_sal_shelf")
		_add_meta_close_card()
		return
	var item := JsonCoerceScript._copy_dict(row.get("item", {}))
	var quote := JsonCoerceScript._copy_dict(row.get("quote_basis", {}))
	var floats := JsonCoerceScript._copy_dict(quote.get("clamped_floats", {}))
	var contributions := JsonCoerceScript._copy_dict(quote.get("rarity_contributions", {}))
	var mode := str(row.get("listing_mode", "normal"))
	var policy := "Normal shelf: ceil(max(quote + 1, quote × 1.5))."
	if mode == MetaCollectionServiceScript.LISTING_MODE_STARTER_DISCOUNT:
		policy = "Starter discount: max(1, round(quote × 0.75))."
	elif mode == MetaCollectionServiceScript.LISTING_MODE_MOCKING_RELIST:
		policy = "Sal's relist: ceil(quote × 10)."
	var summary := "%s · %s · %s\nPotency %.2f%% · Condition %.2f%% · Resonance %.2f%% · Usage %.2f%%\nRarity contributions P %.4f · C %.4f · R %.4f · U %.4f\nRarity multiplier %.6fx · Pawn quote %d gold\n%s\nAsking price %d gold · You have %d gold" % [
		str(row.get("display_name", "Collection Item")),
		str(row.get("collection_display_name", "Collection")),
		str(row.get("tier", "")).capitalize(),
		float(floats.get("potency", item.get("potency", 0.0))) * 100.0,
		float(floats.get("condition", item.get("condition", 0.0))) * 100.0,
		float(floats.get("resonance", item.get("resonance", 0.0))) * 100.0,
		float(floats.get("usage", item.get("usage", 0.0))) * 100.0,
		float(contributions.get("potency", 0.0)),
		float(contributions.get("condition", 0.0)),
		float(contributions.get("resonance", 0.0)),
		float(contributions.get("usage", 0.0)),
		float(quote.get("rarity_multiplier", 1.0)),
		int(quote.get("pawn_quote", 0)),
		policy,
		int(row.get("asking_price", 0)),
		int(row.get("gold_balance", 0)),
	]
	_show_meta_popup("Sal's Shelf · Slot %d" % (slot_index + 1), summary, "meta_sal_shelf")
	_add_meta_action_card(
		"Buy exact item",
		"Transfer instance %d with all four displayed values unchanged." % int(item.get("instance_id", 0)),
		"Costs %d gold." % int(row.get("asking_price", 0)),
		Callable(self, "_show_meta_sal_purchase_confirm").bind(slot_index),
		"Buy",
		true
	)
	_add_meta_close_card()


func _show_meta_sal_purchase_confirm(slot_index: int) -> void:
	var quote: Dictionary = meta_collection_service.arm_sal_shelf_purchase(slot_index)
	if not bool(quote.get("ok", false)):
		_show_meta_popup("Sal's Shelf", str(quote.get("message", "Purchase unavailable.")), "meta_sal_shelf")
		_add_meta_close_card()
		return
	_show_meta_popup(
		"Confirm Purchase",
		"Buy %s for %d gold? The exact saved instance moves to your collection." % [str(quote.get("display_name", "collection item")), int(quote.get("asking_price", 0))],
		"meta_sal_shelf"
	)
	_add_meta_action_card("Confirm Purchase", "The listing leaves Sal's shelf.", "Permanent", Callable(self, "_confirm_meta_sal_purchase").bind(str(quote.get("token", ""))), "Confirm", true)
	_add_meta_close_card()


func _confirm_meta_sal_purchase(token: String) -> void:
	var result: Dictionary = meta_collection_service.confirm_sal_shelf_purchase(token)
	if not bool(result.get("ok", false)):
		_show_meta_popup("Sal's Shelf", str(result.get("message", "Purchase unavailable.")), "meta_sal_shelf")
		_add_meta_close_card()
		_refresh()
		return
	var save_error := meta_collection_service.save()
	if save_error != OK:
		meta_collection_service.load()
		_show_meta_popup("Sal's Shelf", "The purchase could not be saved, so nothing changed.", "meta_sal_shelf")
		_add_meta_close_card()
		_refresh()
		return
	if not bool(_apply_meta_environment(meta_session_location_id).get("ok", false)):
		_refresh()
		return
	meta_last_panel_message = str(result.get("message", "Purchase complete."))
	popup_choices.hide_event_choice_popup()
	var purchased_item := JsonCoerceScript._copy_dict(result.get("item", {}))
	selected_meta_item_key = "meta:item:%d" % int(purchased_item.get("instance_id", 0))
	_open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_CONTAINER, selected_meta_item_key)
	if not JsonCoerceScript._copy_dict(result.get("starter_offer", {})).is_empty():
		_resume_sal_starter_offer()
	else:
		_start_sal_routine_dialogue("purchase")
	_refresh()


func open_meta_sell_counter() -> void:
	if _sal_starter_offer_is_pending():
		_resume_sal_starter_offer()
		return
	_open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_SALE)


func _toggle_meta_item_pack(instance_id: int, should_pack: bool) -> void:
	var result: Dictionary = meta_collection_service.pack_instance(instance_id) if should_pack else meta_collection_service.unpack_instance(instance_id)
	if bool(result.get("ok", false)):
		_persist_or_warn(meta_collection_service, "Packing", true)
		if not bool(_apply_meta_environment(meta_session_location_id).get("ok", false)):
			_refresh()
			return
	meta_last_panel_message = str(result.get("message", "Packing unchanged."))
	if _meta_store_save_pending():
		meta_last_panel_message += "\n" + STORE_SAVE_PENDING_MESSAGE
	selected_meta_item_key = "meta:item:%d" % instance_id
	_refresh_meta_item_interaction()
	_refresh()


func _open_meta_item_interaction(mode: String, focus_key: String = "", container_id: String = "") -> void:
	if meta_item_interaction_screen == null or meta_collection_service == null:
		return
	popup_choices.hide_event_choice_popup()
	close_meta_item_interaction()
	_hide_run_inventory_popup()
	_hide_run_journal_popup()
	_hide_world_map_overlay()
	meta_item_interaction_mode = mode
	if not focus_key.strip_edges().is_empty():
		selected_meta_item_key = focus_key.strip_edges()
	var model: Dictionary = MetaItemInteractionViewModelScript.build(meta_collection_service, mode, selected_meta_item_key, meta_trade_selected_instance_ids)
	model["focus_explicit"] = not focus_key.strip_edges().is_empty()
	if not container_id.strip_edges().is_empty():
		var container_focus := _first_meta_selection_in_container(model, container_id)
		if not container_focus.is_empty():
			selected_meta_item_key = container_focus
			model = MetaItemInteractionViewModelScript.build(meta_collection_service, mode, selected_meta_item_key, meta_trade_selected_instance_ids)
			model["focus_explicit"] = true
	if _meta_store_save_pending():
		model["summary"] = str(model.get("summary", "")) + "\n" + STORE_SAVE_PENDING_MESSAGE
	selected_meta_item_key = str(model.get("selected_key", ""))
	meta_trade_selected_instance_ids = JsonCoerceScript._copy_array(model.get("trade_selected_ids", []))
	meta_item_interaction_screen.open(model)


func _refresh_meta_item_interaction() -> void:
	if meta_item_interaction_screen == null or not meta_item_interaction_screen.is_open() or meta_item_interaction_mode.is_empty():
		return
	var model: Dictionary = MetaItemInteractionViewModelScript.build(meta_collection_service, meta_item_interaction_mode, selected_meta_item_key, meta_trade_selected_instance_ids)
	if _meta_store_save_pending():
		model["summary"] = str(model.get("summary", "")) + "\n" + STORE_SAVE_PENDING_MESSAGE
	selected_meta_item_key = str(model.get("selected_key", ""))
	meta_trade_selected_instance_ids = JsonCoerceScript._copy_array(model.get("trade_selected_ids", []))
	meta_item_interaction_screen.update_model(model)


func close_meta_item_interaction() -> void:
	_close_bag_open_reel()
	if meta_item_interaction_screen != null:
		meta_item_interaction_screen.close()
	meta_item_interaction_mode = ""
	selected_meta_item_key = ""
	meta_trade_selected_instance_ids.clear()


func _meta_item_interaction_is_visible() -> bool:
	return meta_item_interaction_screen != null and meta_item_interaction_screen.is_open()


func _on_meta_item_selection_changed(selection_key: String) -> void:
	selected_meta_item_key = selection_key.strip_edges()


func _on_meta_item_action_requested(action_id: String, payload: Dictionary) -> void:
	match action_id:
		"pack":
			_toggle_meta_item_pack(int(payload.get("instance_id", 0)), true)
		"unpack":
			_toggle_meta_item_pack(int(payload.get("instance_id", 0)), false)
		"open_bag":
			_open_selected_meta_bag(int(payload.get("instance_id", 0)))
		"arm_sale":
			_show_meta_sale_confirm(str(payload.get("kind", "")), int(payload.get("instance_id", 0)))
		"toggle_trade":
			_toggle_meta_trade_selection(int(payload.get("instance_id", 0)))
		"arm_trade":
			_arm_meta_trade_up(JsonCoerceScript._copy_array(payload.get("instance_ids", [])))


func _toggle_meta_trade_selection(instance_id: int) -> void:
	if instance_id <= 0:
		return
	var existing_index := meta_trade_selected_instance_ids.find(instance_id)
	if existing_index >= 0:
		meta_trade_selected_instance_ids.remove_at(existing_index)
	elif meta_trade_selected_instance_ids.size() < 5:
		meta_trade_selected_instance_ids.append(instance_id)
	selected_meta_item_key = "meta:item:%d" % instance_id
	_refresh_meta_item_interaction()


func _open_selected_meta_bag(instance_id: int) -> void:
	if instance_id <= 0:
		_show_message("Bag is not available.")
		return
	var bag := meta_collection_service.sealed_container(instance_id)
	if MetaCollectionService.TicketCollection.PRODUCTS.has(bag.get("product","")):
		if meta_session_active and not meta_collection_service.set_home_hand(str(instance_id),true,true):
			_show_message("That wrapper could not be moved to your hand.")
			return
		ticket_desk.open_inventory(false)
		if ticket_desk.mat != null and ticket_desk.mat.wrappers.has(str(instance_id)):
			ticket_desk.mat.prepare_wrapper(str(instance_id))
		else:
			_show_message("That wrapper is unavailable.")
		return
	var result: Dictionary = meta_collection_service.open_bag(instance_id)
	if not bool(result.get("ok", false)):
		meta_last_panel_message = str(result.get("message", "Bag could not be opened."))
		_show_message(meta_last_panel_message)
		_refresh_meta_item_interaction()
		return
	var save_error := meta_collection_service.save()
	if save_error != OK:
		meta_collection_service.load()
		meta_last_panel_message = "The bag could not be saved, so nothing changed."
		_show_message(meta_last_panel_message)
		_refresh_meta_item_interaction()
		return
	var revealed_item := JsonCoerceScript._copy_dict(result.get("item", {}))
	if not bool(_apply_meta_environment(meta_session_location_id).get("ok", false)):
		_refresh()
		return
	selected_meta_item_key = "meta:item:%d" % int(revealed_item.get("instance_id", 0))
	meta_trade_selected_instance_ids.clear()
	meta_last_panel_message = str(result.message) if result.get("bag", {}).has("product") else _collection_reveal_text(result)
	_open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_CONTAINER, selected_meta_item_key)
	_open_bag_reel(result)
	_show_message(meta_last_panel_message)
	_refresh()


func _open_bag_reel(open_result: Dictionary) -> void:
	if bag_open_reel == null:
		return
	var resolver: Variant = CollectionItemResolverScript.new()
	var bag := JsonCoerceScript._copy_dict(open_result.get(BagOpenReelViewModelScript.RESULT_BAG_KEY, {}))
	var possible_contents: Array = resolver.bag_item_options_for_bag(int(bag.get("bagdef_id", -1)))
	var model: Dictionary = BagOpenReelViewModelScript.build(open_result, possible_contents, _reduce_motion_enabled())
	bag_open_reel.open(model)


func _close_bag_open_reel() -> void:
	if bag_open_reel != null:
		bag_open_reel.close()


func _first_meta_selection_in_container(model: Dictionary, container_id: String) -> String:
	var clean_id := container_id.strip_edges()
	for container_value in JsonCoerceScript._copy_array(model.get("containers", [])):
		var container := JsonCoerceScript._copy_dict(container_value)
		if str(container.get("container_type", "")) != clean_id and str(container.get("key", "")) != clean_id:
			continue
		for slot_value in JsonCoerceScript._copy_array(container.get("slots", [])):
			var key := str(JsonCoerceScript._copy_dict(slot_value).get("selection_key", ""))
			if not key.is_empty():
				return key
	return ""


func _arm_meta_trade_up(instance_ids: Array) -> void:
	var result: Dictionary = meta_collection_service.arm_trade_up(instance_ids)
	if not bool(result.get("ok", false)):
		_show_meta_popup("Trade-Up Station", str(result.get("message", "Trade-up unavailable.")), "meta_trade_up")
		_add_meta_close_card()
		return
	_show_meta_popup("Confirm Trade-Up", str(result.get("message", "Confirm trade-up.")), "meta_trade_up")
	_add_meta_action_card("Confirm", "This consumes the five listed items.", "Permanent", Callable(self, "_confirm_meta_trade_up").bind(str(result.get("token", ""))), "Confirm", true)
	_add_meta_close_card()


func _confirm_meta_trade_up(token: String) -> void:
	var result: Dictionary = meta_collection_service.confirm_trade_up(token)
	if not bool(result.get("ok", false)):
		_show_meta_popup("Trade-Up Station", str(result.get("message", "Trade-up unavailable.")), "meta_trade_up")
		_add_meta_close_card()
		_refresh()
		return
	var save_error := meta_collection_service.save()
	if save_error != OK:
		meta_collection_service.load()
		_show_meta_popup("Trade-Up Station", "The trade-up could not be saved, so nothing changed.", "meta_trade_up")
		_add_meta_close_card()
		_refresh()
		return
	var granted := JsonCoerceScript._copy_dict(result.get("item", {}))
	if not bool(_apply_meta_environment(meta_session_location_id).get("ok", false)):
		_refresh()
		return
	selected_meta_item_key = "meta:item:%d" % int(granted.get("instance_id", 0))
	meta_trade_selected_instance_ids.clear()
	meta_last_panel_message = str(result.get("message", "Trade-up complete."))
	popup_choices.hide_event_choice_popup()
	_open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_TRADE, selected_meta_item_key)
	_show_message(meta_last_panel_message)
	_refresh()


func _show_meta_sale_confirm(kind: String, instance_id: int) -> void:
	var quote: Dictionary = meta_collection_service.arm_sale(kind, instance_id)
	if not bool(quote.get("ok", false)):
		_show_meta_popup("Sell Counter", str(quote.get("message", "Sale unavailable.")), "meta_pawn_counter")
		_add_meta_close_card()
		return
	var label := str(quote.get("display_name", "Item"))
	_show_meta_popup("Confirm Sale", "Sell %s for %d gold?" % [label, int(quote.get("price", 0))], "meta_pawn_counter")
	_add_meta_action_card("Confirm Sale", "The sold item leaves your collection.", "Permanent", Callable(self, "_confirm_meta_sale").bind(str(quote.get("token", ""))), "Confirm", true)
	_add_meta_close_card()


func _confirm_meta_sale(token: String) -> void:
	var result: Dictionary = meta_collection_service.confirm_sale(token)
	if not bool(result.get("ok", false)):
		_show_meta_popup("Sell Counter", str(result.get("message", "Sale unavailable.")), "meta_pawn_counter")
		_add_meta_close_card()
		_refresh()
		return
	var save_error := meta_collection_service.save()
	if save_error != OK:
		meta_collection_service.load()
		_show_meta_popup("Sell Counter", "The sale could not be saved, so nothing changed.", "meta_pawn_counter")
		_add_meta_close_card()
		_refresh()
		return
	if not bool(_apply_meta_environment(meta_session_location_id).get("ok", false)):
		_refresh()
		return
	meta_last_panel_message = str(result.get("message", "Sale complete."))
	_refresh()
	popup_choices.hide_event_choice_popup()
	_refresh_meta_item_interaction()
	_start_sal_routine_dialogue("sale")


func _show_meta_popup(title: String, summary: String, popup_type: String) -> void:
	if event_choice_popup_overlay == null or event_choice_popup_choices_list == null:
		return
	pending_event_choice_popup_event_id = ""
	pending_event_choice_popup_focus_choice_id = ""
	pending_event_choice_popup_snapshot = {
		"visible": true,
		"blocking": false,
		"popup_type": popup_type,
		"interaction_kind": popup_type,
		"dismissible": true,
		"summary": summary,
		"choices": [],
	}
	if event_choice_popup_title_label != null:
		event_choice_popup_title_label.text = title
	if event_choice_popup_summary_label != null:
		event_choice_popup_summary_label.text = summary
	popup_choices.clear_event_choice_popup_choices()
	popup_choices.present_event_choice_popup()


func _add_meta_action_card(title: String, text: String, impact: String, callback: Callable, button_text: String, primary: bool) -> void:
	_add_wager_confirmation_card(title, text, impact, callback, primary)
	if event_choice_popup_choices_list == null or event_choice_popup_choices_list.get_child_count() <= 0:
		return
	var card := event_choice_popup_choices_list.get_child(event_choice_popup_choices_list.get_child_count() - 1)
	var stack := card.get_child(0) as VBoxContainer if card.get_child_count() > 0 else null
	if stack == null or stack.get_child_count() <= 0:
		return
	var button := stack.get_child(stack.get_child_count() - 1) as Button
	if button != null:
		button.text = button_text


func _add_meta_close_card() -> void:
	_add_meta_action_card("Back", "Return to the room.", "No change.", Callable(self, "_hide_event_choice_popup"), "Back", false)


func open_career_stats_screen() -> void:
	_ensure_career_stats_screen_built()
	if career_stats_screen == null:
		return
	close_content_group_config()
	close_challenge_selection()
	if settings_menu != null:
		settings_menu.visible = false
	if career_stats_screen != null:
		career_stats_screen.visible = false
	if game_test_menu != null:
		game_test_menu.visible = false
	if start_menu_intro != null:
		start_menu_intro.visible = false
	if start_menu_controls != null:
		start_menu_controls.visible = false
	_refresh_career_stats_screen()
	career_stats_screen.visible = true


func close_career_stats_screen() -> void:
	if career_stats_screen != null:
		career_stats_screen.visible = false
	if start_menu_intro != null:
		start_menu_intro.visible = true
	if start_menu_controls != null:
		start_menu_controls.visible = true
	main_menu.refresh_start_screen()


func _refresh_career_stats_screen() -> void:
	if career_stats_screen == null:
		return
	if profile_inventory == null:
		_initialize_profile_inventory()
	career_stats_screen.set_small_screen_mode(ui_style.is_small_screen())
	career_stats_screen.set_reduce_motion(_reduce_motion_enabled())
	career_stats_screen.set_profile(profile_inventory)


func _crt_practice_active() -> bool:
	return not crt_practice_origin.is_empty()


func open_game_test_menu() -> void:
	if show_game_library_launcher:
		practice.open_crt_practice()


# Both the Home TV and the development launcher can enter or resume practice.


func close_game_test_menu() -> void:
	practice.close_game_test_menu()


func open_practice_console() -> bool:
	var object_data := _interactable_object("home_console:tv")
	if object_data.is_empty() or not bool(object_data.get("enabled", true)):
		return false
	practice.open_crt_practice()
	return _crt_practice_active() or _crt_entry_wait_run != null


func game_test_variants(game_id: String) -> Dictionary:
	_ensure_full_content_library_loaded()
	script_loader.settle_script_prewarm_before_runtime()
	var source := _room_game_source_for_id(game_id)
	return source.practice_variants() if source != null else {}


func await_crt_game_launch() -> bool:
	if not _crt_practice_active() or _crt_launch_waiting_for_prewarm:
		return false
	if script_prewarm_thread == null or not script_prewarm_thread.is_alive():
		return true
	var origin := crt_practice_origin
	_crt_launch_waiting_for_prewarm = true
	const LOADING := "Preparing the game…"
	if game_test_status_label != null:
		game_test_status_label.text = LOADING
	while script_prewarm_thread != null and script_prewarm_thread.is_alive() and is_same(crt_practice_origin, origin):
		await get_tree().process_frame
	_crt_launch_waiting_for_prewarm = false
	if game_test_status_label != null and game_test_status_label.text == LOADING:
		game_test_status_label.text = ""
	return is_same(crt_practice_origin, origin)


func start_game_test_session(game_id: String, variant_id: String = "") -> Dictionary:
	return practice.start_game_test_session(game_id, variant_id)


func _prepare_game_test_prerequisites(game_id: String, environment: Dictionary) -> void:
	if run_state == null:
		return
	if game_id == "craps" and CrapsGame.is_table_practice(environment):
		run_state.inventory.append_array(["dice_calipers", "false_bottom_cup", "mags_loaded_dice"])
		run_state.invalidate_inventory_effect_cache()
		return
	var states := JsonCoerceScript._copy_dict(environment.get("game_states", {}))
	var table := JsonCoerceScript._copy_dict(states.get(game_id, {}))
	if str(table.get("schema", "")) != "crew_draw_table":
		return
	var members := JsonCoerceScript._raw_string_array(table.get("members", []))
	if members.is_empty():
		return
	var member_id := str(members[0])
	run_state.crew_add_trust(member_id, 999, "practice_table_access")


func _collection_reveal_text(result: Dictionary) -> String:
	_ensure_meta_session_controller()
	return meta_session_controller.collection_reveal_text(result)


func _release_version_text() -> String:
	return "Version %s" % BuildIdentityScript.display_version()


func _generate_menu_seed_text() -> String:
	return main_menu.generate_menu_seed_text()


func _has_foundation_save() -> bool:
	return save_service != null and save_service.has_run(autosave_slot_id)


func _run_menu_is_visible() -> bool:
	return run_menu_overlay != null and run_menu_overlay.visible


func _refresh_run_menu() -> void:
	status_hud.refresh_run_menu()


func _configure_coach_for_run() -> void:
	coach_guidance.configure_coach_for_run()


func current_run_menu_snapshot() -> Dictionary:
	return status_hud.current_run_menu_snapshot()


func _run_status_hud_model() -> Dictionary:
	return status_hud.run_status_hud_model()


func _apply_hud_mode_visibility() -> void:
	status_hud.apply_hud_mode_visibility()


func _show_delivery_actions_popup() -> void:
	status_hud.show_delivery_actions_popup()


func _activate_delivery_popup_action(verb: String) -> void:
	if portrait_hud_pointer_cancelled and settings.portrait_hud_pointer_guard_active():
		return
	popup_choices.hide_event_choice_popup()
	_activate_delivery_physical_action(verb)


func _run_pressure_view() -> Dictionary:
	if run_state == null:
		return {}
	return run_state.recovery_pressure_status(false, _has_deferred_bankroll_zero_failure())


func _has_deferred_bankroll_zero_failure() -> bool:
	if _all_in_result_terminal_check_is_pending():
		return true
	if run_state != null and not run_state.has_liquid_run_funds() and run_state.has_pending_paid_game_resolution():
		return true
	if run_state == null or library == null or run_state.has_liquid_run_funds() or run_state.current_environment.is_empty():
		return false
	for game_id in JsonCoerceScript._raw_string_array(run_state.current_environment.get("game_ids", [])):
		var game := current_game if current_game != null and current_game.get_id() == game_id else _room_game_source_for_id(game_id)
		if game == null:
			continue
		var runtime_state := game.environment_runtime_state(run_state, run_state.current_environment)
		if bool(runtime_state.get("bankroll_zero_failure_deferred", false)):
			return true
	return false


func _evaluate_run_terminal_state(force: bool = false) -> Dictionary:
	if run_state == null:
		return {}
	_queue_pending_tutorial_heat_intervention()
	_queue_pending_tutorial_drunk_coffee_interventions()
	if _all_in_result_terminal_check_is_pending() and not force and (not _current_game_has_table_result_presentation() \
			or current_game.wager_activity_incomplete(run_state, run_state.current_environment, _current_game_surface_ui_state())):
		return {
			"failed": false,
			"terminal": false,
			"reason": RunState.FAILURE_NONE,
			"message": "Your all-in wager result is still on the table.",
			"recovery_available": true,
			"bankroll_zero_deferred": true,
		}
	if force:
		pending_all_in_result_terminal_check = false
	var result := _run_terminal_evaluator_evaluate_and_apply()
	if run_state.is_terminal() and _defer_terminal_game_result_presentation(result):
		return result
	_route_ended_run_if_needed(result)
	_route_failed_run_if_needed(result)
	return result


func _current_game_has_table_result_presentation() -> bool:
	return current_game != null and current_game.get_id() in ["blackjack", "baccarat", "roulette", "craps", "bar_dice", "crew_draw_poker", "video_poker"]


func _defer_terminal_game_result_presentation(result: Dictionary) -> bool:
	if current_screen != SCREEN_GAME or current_game == null or game_surface_canvas == null \
			or not _current_game_has_table_result_presentation() or not _current_game_embeds_result_feedback() \
			or not bool(last_game_result.get("ok", false)) or str(last_game_result.get("type", "")) != "game_action":
		return false
	if terminal_game_result_presentation.is_empty():
		terminal_game_result_presentation = {"result": result.duplicate(true)}
		terminal_game_result_ready_msec = -1
		if _rourke_resolution_dispatch_active and int(_rourke_resolution.get("step", -1)) == 5:
			_rourke_resolution["terminal_profile_result"] = result.duplicate(true)
		_render_foundation_snapshots()
	return true


func _advance_terminal_game_result_presentation() -> void:
	if terminal_game_result_presentation.is_empty():
		return
	if run_state == null or not run_state.is_terminal() or current_screen != SCREEN_GAME or current_game == null:
		terminal_game_result_presentation = {}
		terminal_game_result_ready_msec = -1
		return
	if game_surface_canvas != null and (game_surface_canvas.surface_finite_result_presentation_active() \
			or bool(game_surface_canvas.state.get("money_presentation_pending", false))):
		terminal_game_result_ready_msec = -1
		return
	var now_msec := _environment_simulation_time_msec()
	if terminal_game_result_ready_msec < 0:
		terminal_game_result_ready_msec = now_msec + TERMINAL_GAME_RESULT_READ_MSEC
		return
	if now_msec < terminal_game_result_ready_msec:
		return
	var result: Dictionary = terminal_game_result_presentation.get("result", {})
	terminal_game_result_presentation = {}
	terminal_game_result_ready_msec = -1
	_route_ended_run_if_needed(result)
	_route_failed_run_if_needed(result)
	_refresh()


func _queue_pending_tutorial_heat_intervention() -> void:
	if run_state == null or not run_state.is_tutorial_run():
		return
	var intervention := run_state.consume_tutorial_heat_intervention()
	if intervention.is_empty():
		return
	var serial := maxi(1, int(intervention.get("serial", 1)))
	_enqueue_tutorial_dialogue_without_refresh(
		TUTORIAL_PAL_DIALOGUE_ID,
		TUTORIAL_HEAT_DIALOGUE_NODE,
		"tutorial_intervention:heat_99:%d" % serial,
		"tutorial_intervention"
	)


func _queue_pending_tutorial_drunk_coffee_interventions() -> void:
	if run_state == null or not run_state.is_tutorial_run():
		return
	for _index in range(16):
		var intervention := run_state.consume_tutorial_drunk_coffee_intervention()
		if intervention.is_empty():
			return
		var serial := maxi(1, int(intervention.get("serial", 1)))
		var dialogue_node := TUTORIAL_DRUNK_COFFEE_DIALOGUE_NODE if serial == 1 else TUTORIAL_DRUNK_COFFEE_REPEAT_DIALOGUE_NODE
		_enqueue_tutorial_dialogue_without_refresh(
			TUTORIAL_PAL_DIALOGUE_ID,
			dialogue_node,
			"tutorial_intervention:drunk_coffee:%d" % serial,
			"tutorial_intervention"
		)


func _queue_tutorial_coffee_use_acknowledgement(item_id: String) -> void:
	if run_state == null \
			or not run_state.is_tutorial_run() \
			or not _tutorial_coffee_item_ids().has(item_id) \
			or int(run_state.narrative_flags.get("tutorial_drunk_coffee_intervention_serial", 0)) <= 0 \
			or bool(run_state.narrative_flags.get("tutorial_drunk_coffee_use_acknowledged", false)):
		return
	run_state.narrative_flags["tutorial_drunk_coffee_use_acknowledged"] = true
	_enqueue_tutorial_dialogue_without_refresh(
		TUTORIAL_PAL_DIALOGUE_ID,
		TUTORIAL_DRUNK_COFFEE_USED_DIALOGUE_NODE,
		"tutorial_intervention:drunk_coffee_used",
		"tutorial_intervention"
	)


func _tutorial_coffee_item_ids() -> Array:
	var result: Array = [RunState.TUTORIAL_DRUNK_COFFEE_ITEM_ID]
	if library == null:
		return result
	var primary := library.item(RunState.TUTORIAL_DRUNK_COFFEE_ITEM_ID)
	var effect: Dictionary = primary.get("effect", {}) if typeof(primary.get("effect", {})) == TYPE_DICTIONARY else {}
	for item_id_value in effect.get("inventory_add", []):
		var item_id := str(item_id_value).strip_edges()
		if not item_id.is_empty() and not result.has(item_id):
			result.append(item_id)
	return result


func _run_terminal_evaluator_evaluate_and_apply() -> Dictionary:
	return RunTerminalEvaluatorScript.evaluate_terminal_and_apply(run_state, library)


func _all_in_result_terminal_check_is_pending() -> bool:
	return pending_all_in_result_terminal_check \
		and run_state != null \
		and run_state.run_status != RunState.RUN_STATUS_FAILED \
		and run_state.run_status != RunState.RUN_STATUS_ENDED \
		and not run_state.has_liquid_run_funds()


func _resolve_pending_all_in_terminal_result() -> bool:
	if not pending_all_in_result_terminal_check:
		return false
	if not _all_in_result_terminal_check_is_pending():
		pending_all_in_result_terminal_check = false
		return false
	_evaluate_run_terminal_state(true)
	_refresh()
	return true


func _clear_terminal_interaction_state() -> void:
	pending_all_in_result_terminal_check = false
	if run_state != null:
		run_state.retire_pending_talk_events()
	if talk_dock != null:
		talk_dock.clear_entry()
	item_found_talk_dock_suspended = false
	var preserve_surface := not _rourke_resolution.is_empty() and int(_rourke_resolution.get("step", -1)) <= 6
	_reset_game_surface_runtime_state(true, preserve_surface)
	_set_active_game_binding()
	current_game = null
	game_surface_ui_state = {}
	input_policy.clear_input_guard_modal_state()
	_clear_room_selections()
	hover_target_id = ""
	focus_target_id = ""
	selected_object_id = ""
	camera_focus_rect = Rect2()
	camera_focus_point = Vector2(0.5, 0.5)
	current_context_mode = CONTEXT_MODE_ROOM
	selected_action_category = ACTION_CATEGORY_GAMES
	if environment_canvas != null:
		environment_canvas.set_selected_object("")


func _route_ended_run_if_needed(terminal_result: Dictionary = {}, restoring := false) -> bool:
	if run_state == null or run_state.run_status != RunState.RUN_STATUS_ENDED:
		return false
	var route := str(run_state.narrative_flags.get("demo_victory_route", ""))
	if not restoring and current_screen != SCREEN_VICTORY and not _crt_practice_active() and not dev_game_test_mode \
			and not run_state.meta_collection_enabled_for_run() \
			and route in [RunState.GRAND_CASINO_HIGH_ROLLER_EVENT_ID, RunState.GRAND_CASINO_SHOWDOWN_ROUTE]:
		victory_prize_intro_run_id = run_state.get_instance_id()
	var tutorial_exit := run_state.is_tutorial_run()
	var meta_outcome_saved := _process_terminal_meta_bag_drops()
	var tutorial_exit_saved := not tutorial_exit or (meta_outcome_saved and main_menu.complete_tutorial_profile())
	_record_profile_run_result_once(terminal_result)
	if tutorial_exit and tutorial_exit_saved:
		tutorial_exit_saved = main_menu.clear_tutorial_resume_slot()
	_clear_terminal_interaction_state()
	_set_current_screen(SCREEN_VICTORY)
	_record_challenge_completion_if_needed()
	var terminal_checkpoint_saved := _save_terminal_resume_checkpoint()
	_present_terminal_run_screen()
	var message := str(terminal_result.get("message", "")).strip_edges()
	if message.is_empty():
		message = str(_run_report_outcome_snapshot().get("how", "The run is complete."))
	if not tutorial_exit_saved:
		message = "The lesson ended, but its profile completion could not be saved."
	elif not terminal_checkpoint_saved:
		message = "%s The completed run could not be saved to the Resume Slot." % message
	_show_message(message)
	if _tutorial_bronze_home_handoff_ready() and not tutorial_meta_home_handoff_scheduled:
		tutorial_meta_home_handoff_scheduled = true
		call_deferred("_enter_tutorial_meta_home_handoff")
	return true


func _tutorial_bronze_home_handoff_ready() -> bool:
	return run_state != null \
		and collection_drop_service != null \
		and not collection_drop_service.terminal_special_outcome_pending(run_state) \
		and run_state.is_tutorial_run() \
		and run_state.run_status == RunState.RUN_STATUS_ENDED \
		and str(run_state.narrative_flags.get("demo_victory_route", "")) == "tutorial_bronze_card" \
		and profile_inventory != null \
		and profile_inventory.tutorial_completed \
		and coach_guidance.count_starter_cards() > 0


func _enter_tutorial_meta_home_handoff() -> void:
	if not tutorial_meta_home_handoff_scheduled:
		return
	tutorial_meta_home_handoff_scheduled = false
	if not _tutorial_bronze_home_handoff_ready():
		return
	if save_service != null:
		var clear_error := save_service.clear_run(autosave_slot_id)
		if clear_error == OK:
			autosave_loadable_available = false
			pending_autosave = false
		else:
			_show_message("The Players Card was saved, but the completed tutorial Resume Slot could not be cleared.")
	_enter_meta_location(META_LOCATION_HOME, true)


func _route_failed_run_if_needed(terminal_result: Dictionary = {}, restoring := false) -> bool:
	if run_state == null or run_state.run_status != RunState.RUN_STATUS_FAILED:
		return false
	if loss_closeout != null:
		if restoring:
			loss_closeout.reset()
		elif current_screen != SCREEN_FAILURE and not _reduce_motion_enabled() and RunReportViewModelScript.outcome_kind(
				run_state.run_status, run_state.run_failure_reason, false) == "loss":
			loss_closeout.arm(run_state.get_instance_id())
	var tutorial_exit := run_state.is_tutorial_run()
	var meta_outcome_saved := _process_terminal_meta_bag_drops()
	var tutorial_exit_saved := not tutorial_exit or (meta_outcome_saved and main_menu.complete_tutorial_profile())
	_record_profile_run_result_once(terminal_result)
	if tutorial_exit and tutorial_exit_saved:
		tutorial_exit_saved = main_menu.clear_tutorial_resume_slot()
	_clear_terminal_interaction_state()
	_set_current_screen(SCREEN_FAILURE)
	var terminal_checkpoint_saved := _save_terminal_resume_checkpoint()
	_present_terminal_run_screen()
	var message := run_state.run_failure_message
	if message.strip_edges().is_empty():
		message = str(terminal_result.get("message", "The run is over."))
	if not tutorial_exit_saved:
		message = "The lesson ended, but its profile completion could not be saved."
	elif not terminal_checkpoint_saved:
		message = "%s The completed run could not be saved to the Resume Slot." % message
	_show_message(message)
	return true


func _save_terminal_resume_checkpoint() -> bool:
	if run_state == null or not run_state.is_terminal():
		return false
	if collection_drop_service != null and collection_drop_service.terminal_special_outcome_pending(run_state):
		return false
	if run_state.is_tutorial_run() or dev_game_test_mode or _is_meta_session():
		return true
	if bool(run_state.narrative_flags.get(TERMINAL_RESUME_CHECKPOINT_FLAG, false)):
		return true
	run_state.narrative_flags[TERMINAL_RESUME_CHECKPOINT_FLAG] = true
	if _terminal_checkpoint_uses_web_phases():
		_queue_pending_autosave("Completed run saved.", 1, 0, 0)
		return true
	_mark_autosave_dirty()
	if _write_foundation_run_save("Completed run saved.", true):
		return true
	run_state.narrative_flags.erase(TERMINAL_RESUME_CHECKPOINT_FLAG)
	return false


func _terminal_checkpoint_uses_web_phases() -> bool:
	if run_state == null or not OS.has_feature("web") or not OS.has_feature("nothreads"):
		return false
	for game_id in run_state.current_environment.get("game_ids", []):
		var game := _game_module_for_id(str(game_id))
		if game != null and game.terminal_checkpoint_uses_web_phases(run_state.current_environment):
			return true
	return false


func _present_terminal_run_screen() -> void:
	if not _rourke_resolution.is_empty() and int(_rourke_resolution.get("step", -1)) <= 6 and run_state != null and run_state.is_terminal():
		_rourke_resolution["terminal_presentation_pending"] = true
		return
	if run_state == null or not run_state.is_terminal():
		return
	start_screen.visible = false
	run_screen.visible = true
	_invalidate_run_screen_layout()
	_apply_focus_layout()
	_clear_pending_rourke_terminal_surface()
	_refresh_environment_result_feedback()
	_render_run_report()


func _settle_terminal_meta_outcome(target: RunState) -> bool:
	if _crt_practice_active() or dev_game_test_mode:
		return true
	if target == null or not target.is_terminal():
		return true
	if meta_collection_service == null or collection_drop_service == null:
		_initialize_meta_collection()
	if target.meta_collection_enabled_for_run():
		var shelf: Dictionary = meta_collection_service.ticket_shelf()
		var changed := MetaCollectionService.ContainerCarry.settle(meta_collection_service, target)
		changed = MetaCollectionService.TicketCollection.merge_discoveries(shelf, target) or changed
		if MetaCollectionService.TicketCollection.settle(shelf, target) or changed:
			if meta_collection_service.save() != OK:
				meta_collection_service.load()
				save_status_message = "Could not save returning tickets. Reopen this run to retry."
				return false
			else:
				MetaCollectionService.TicketCollection.remove_returned_copies(meta_collection_service.ticket_shelf(), target)
	var sal_stock: Dictionary = collection_drop_service.stock_sal_after_success(target, meta_collection_service)
	if bool(sal_stock.get("stocked", false)) or bool(sal_stock.get("recovered", false)):
		run_report_model_key = ""
		save_status_message = "Sal's shelf updated."
		if save_service != null:
			var receipt_save_error := save_service.save_run(target, autosave_slot_id)
			if receipt_save_error != OK:
				save_status_message = "Sal stocked; terminal receipt save failed."
	if dev_game_test_mode or bool(target.narrative_flags.get("_meta_home_session", false)):
		return true
	if not collection_drop_service.terminal_special_outcome_pending(target):
		return true
	if save_service == null:
		save_status_message = "Run storage is unavailable. Collection changes remain pending."
		return false
	var prepared: Dictionary = collection_drop_service.prepare_terminal_special_outcome(target, meta_collection_service)
	if not bool(prepared.get("ok", false)):
		save_status_message = str(prepared.get("message", "Collection changes remain pending."))
		return false
	if not bool(target.narrative_flags.get(CollectionDropServiceScript.SPECIAL_OUTCOME_PROCESSED_FLAG, false)):
		var prepare_error := save_service.save_run(target, autosave_slot_id)
		if prepare_error != OK:
			save_status_message = "Could not save the pending collection outcome. Choose Save to retry."
			return false
	var result: Dictionary = collection_drop_service.commit_terminal_special_outcome(target, meta_collection_service)
	if not bool(result.get("ok", false)):
		save_status_message = str(result.get("message", "Collection changes could not be saved. Choose Save to retry."))
		return false
	target.narrative_flags[CollectionDropServiceScript.SPECIAL_OUTCOME_ACK_FLAG] = true
	target.narrative_flags[TERMINAL_RESUME_CHECKPOINT_FLAG] = true
	var ack_error := save_service.save_run(target, autosave_slot_id)
	if ack_error != OK:
		target.narrative_flags[CollectionDropServiceScript.SPECIAL_OUTCOME_ACK_FLAG] = false
		target.narrative_flags.erase(TERMINAL_RESUME_CHECKPOINT_FLAG)
		save_status_message = "Collection saved; run acknowledgement could not be saved. Choose Save to retry."
		return false
	save_status_message = "Meta collection updated."
	run_report_model_key = ""
	return true


func _settle_terminal_meta_before_replacement(replacing_run: bool = false) -> bool:
	if run_state != null and not _is_meta_session():
		if _settle_terminal_meta_outcome(run_state):
			if replacing_run and _terminal_reward_selection_pending():
				_route_ended_run_if_needed()
				return false
			return true
		_show_message(save_status_message)
		return false
	if save_service != null:
		var saved: Variant = save_service.load_run(autosave_slot_id)
		if replacing_run and saved is RunState and _victory_keepsake_unclaimed(saved):
			load_foundation_run()
			return false
		if saved is RunState and saved.is_terminal() and not _settle_terminal_meta_outcome(saved):
			_show_message(save_status_message)
			return false
	return true


func _process_terminal_meta_bag_drops() -> bool:
	if _crt_practice_active():
		return true
	if run_state == null or not run_state.is_terminal():
		return true
	if meta_collection_service == null or collection_drop_service == null:
		_initialize_meta_collection()
	if not _settle_terminal_meta_outcome(run_state):
		return false
	if not run_state.meta_collection_enabled_for_run():
		return true
	if run_state.run_status == RunState.RUN_STATUS_FAILED:
		return true
	if run_state.run_status == RunState.RUN_STATUS_ENDED:
		if _terminal_reward_selection_pending():
			var prize := collection_drop_service.settle_missing_victory_prize(run_state, meta_collection_service)
			if not prize.get("ok", false):
				save_status_message = str(prize.get("message", "Your prize could not be stored. Try again."))
				return false
		collection_drop_service.ensure_run_end_pending_bags(run_state, profile_inventory)

	return true


func claim_victory_collection_bag(marker_id: String) -> void:
	if run_state == null or run_state.run_status != RunState.RUN_STATUS_ENDED:
		return
	var result := _persist_victory_bag_claim(marker_id)
	_show_message(str(result.get("message", "Collection choice updated.")))
	run_report_model_key = ""
	_render_run_report()


func _persist_victory_bag_claim(marker_id: String, recover_only: bool = false) -> Dictionary:
	if _crt_practice_active():
		return {}
	if run_state == null or run_state.run_status != RunState.RUN_STATUS_ENDED:
		return {"ok": false, "message": "No completed reward is available."}
	if save_service == null:
		return {"ok": false, "message": "Run storage is unavailable. The reward remains pending."}
	if meta_collection_service == null or collection_drop_service == null:
		_initialize_meta_collection()
	if bool(run_state.narrative_flags.get(RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG, false)):
		return {"ok": true, "message": "Your carried item is already stored."}
	var legacy_receipt := str(run_state.narrative_flags.get(TERMINAL_PERSISTENCE_RECEIPT_FLAG, ""))
	var shared_receipt := str(run_state.narrative_flags.get(CollectionDropService.SAL_STOCK_RECEIPT_FLAG, ""))
	if not recover_only and (not meta_collection_service.terminal_container_claim(shared_receipt).is_empty()
			or not meta_collection_service.terminal_container_claim(legacy_receipt).is_empty()):
		return _persist_victory_container_claim("", true)
	var before_flags := run_state.narrative_flags.duplicate(true)
	var before_pending := run_state.pending_bag_markers()
	var result: Dictionary = collection_drop_service.reconcile_terminal_bag_claim(run_state, meta_collection_service) if recover_only \
		else collection_drop_service.flush_selected_pending_bag(run_state, meta_collection_service, marker_id)
	if not bool(result.get("ok", false)) or not bool(result.get("resolved", false)):
		return result
	# Persist the reward before unlocking the report.
	var save_error := save_service.save_run(run_state, autosave_slot_id)
	if save_error != OK:
		run_state.narrative_flags = before_flags
		run_state.pending_bags = before_pending
		save_status_message = "Bag stored; run receipt save failed. Please retry."
		return {"ok": false, "save_error": save_error, "message": save_status_message}
	save_status_message = "Collection bag stored."
	return result


func claim_victory_container_item(item_id: String) -> void:
	if _crt_practice_active() or run_state == null or run_state.run_status != RunState.RUN_STATUS_ENDED:
		return
	var result := _persist_victory_container_claim(item_id)
	_show_message(str(result.get("message", "Collection choice updated.")))
	run_report_model_key = ""
	_render_run_report()


func _persist_victory_container_claim(item_id: String, recover_only: bool = false) -> Dictionary:
	if _crt_practice_active() or run_state == null or run_state.run_status != RunState.RUN_STATUS_ENDED:
		return {"ok": false}
	if not run_state.meta_collection_enabled_for_run():
		return {"ok": false, "message": "Items cannot be brought home from this run type."}
	var flags := run_state.narrative_flags
	if bool(flags.get(RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG, false)):
		return {"ok": true, "message": "Your item was already brought home."}
	if RunReportViewModelScript.has_kept_sealed_reward(flags):
		return {"ok": true, "message": "Your sealed reward is already stored."}
	var receipt := str(flags.get(CollectionDropService.SAL_STOCK_RECEIPT_FLAG, ""))
	var legacy_receipt := str(flags.get(TERMINAL_PERSISTENCE_RECEIPT_FLAG, ""))
	if receipt.is_empty():
		receipt = legacy_receipt
	if recover_only and receipt.is_empty():
		return {"ok": true}
	if save_service == null:
		return {"ok": false, "message": "Run storage is unavailable. Your item remains pending."}
	if meta_collection_service == null:
		_initialize_meta_collection()
	if not recover_only and not meta_collection_service.terminal_bag_claim(receipt).is_empty():
		return _persist_victory_bag_claim("", true)
	var grant := meta_collection_service.terminal_container_claim(receipt)
	if grant.is_empty() and not legacy_receipt.is_empty():
		grant = meta_collection_service.terminal_container_claim(legacy_receipt)
	if recover_only and grant.is_empty():
		return {"ok": true}

	var selected_id := str(grant.get("item_id", item_id.strip_edges()))
	var selected := {}
	for choice: Dictionary in _victory_container_item_choices():
		if str(choice.get("id", "")) == selected_id:
			selected = choice
			break
	if selected.is_empty():
		return {"ok": false, "message": "That item is no longer available."}

	if grant.is_empty():
		if receipt.is_empty():
			receipt = _terminal_persistence_receipt()
		if receipt.is_empty() or save_service.save_run(run_state, autosave_slot_id) != OK:
			return {"ok": false, "message": "The reward could not be prepared. Choose the item to retry."}
		var committed := meta_collection_service.commit_terminal_container_claim(receipt, selected_id)
		if not bool(committed.get("ok", false)):
			return committed

	var display_name := str(selected.get("display_name", _label_from_id(selected_id)))
	var summary := "Brought home %s." % display_name
	flags[RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG] = true
	flags[RunReportViewModelScript.TAKE_HOME_ITEM_ID_FLAG] = selected_id
	flags[RunReportViewModelScript.TAKE_HOME_ITEM_LINE_FLAG] = summary
	if save_service.save_run(run_state, autosave_slot_id) != OK:
		flags.erase(RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG)
		flags.erase(RunReportViewModelScript.TAKE_HOME_ITEM_ID_FLAG)
		flags.erase(RunReportViewModelScript.TAKE_HOME_ITEM_LINE_FLAG)
		save_status_message = "Item stored. Please retry to save the run receipt."
		return {"ok": false, "message": save_status_message}
	save_status_message = "Item stored at home."
	return {"ok": true, "resolved": true, "message": summary}


func _terminal_persistence_receipt() -> String:
	var receipt := str(run_state.narrative_flags.get(TERMINAL_PERSISTENCE_RECEIPT_FLAG, ""))
	if receipt.is_empty():
		receipt = Crypto.new().generate_random_bytes(16).hex_encode()
		if not receipt.is_empty():
			run_state.narrative_flags[TERMINAL_PERSISTENCE_RECEIPT_FLAG] = receipt
	return receipt


func _terminal_reward_selection_pending() -> bool:
	if _crt_practice_active() or dev_game_test_mode:
		return false
	return _victory_keepsake_unclaimed(run_state)


func _victory_keepsake_unclaimed(target: RunState) -> bool:
	if target == null or target.run_status != RunState.RUN_STATUS_ENDED or not target.meta_collection_enabled_for_run() or not bool(target.narrative_flags.get("demo_victory", false)):
		return false
	return not bool(target.narrative_flags.get(RunReportViewModelScript.TAKE_HOME_ITEM_EXTRACTED_FLAG, false)) \
		and not RunReportViewModelScript.has_kept_sealed_reward(target.narrative_flags)


func _record_profile_run_result_once(terminal_result: Dictionary = {}) -> void:
	if _crt_practice_active():
		return
	if _rourke_resolution_dispatch_active and int(_rourke_resolution.get("step", -1)) == 5:
		_rourke_resolution["terminal_profile_result"] = terminal_result.duplicate(true)
		return
	if run_state == null or not run_state.is_terminal():
		return
	if run_state.excludes_profile_stats():
		return
	if bool(run_state.narrative_flags.get("profile_run_result_recorded", false)):
		return
	if profile_inventory == null:
		_initialize_profile_inventory()
	var receipt := _terminal_persistence_receipt()
	if receipt.is_empty():
		return
	if not profile_inventory.has_recorded_run_receipt(receipt):
		if save_service == null or save_service.save_run(run_state, autosave_slot_id) != OK:
			save_status_message = "Career result pending. The completed run could not be saved."
			return
		var seam := run_state.act_two_seam_payload() if run_state.run_status == RunState.RUN_STATUS_ENDED else {}
		if profile_inventory.commit_run_result(receipt, _profile_run_result_snapshot(terminal_result), seam) != OK:
			save_status_message = "Career result pending. The profile could not be saved."
			return
	run_state.narrative_flags["profile_run_result_recorded"] = true
	if save_status_message.strip_edges().is_empty() or save_status_message == "Run not saved yet.":
		save_status_message = "Profile updated."


func _profile_run_result_snapshot(terminal_result: Dictionary = {}) -> Dictionary:
	if run_state == null:
		return {}
	var outcome := "victory" if run_state.run_status == RunState.RUN_STATUS_ENDED else "failure"
	var failure_reason := run_state.run_failure_reason if outcome == "failure" else ""
	var route := _profile_victory_route() if outcome == "victory" else failure_reason
	if route.strip_edges().is_empty():
		route = outcome
	var challenge_config := run_state.challenge_config.duplicate(true)
	var completion_now := Time.get_datetime_dict_from_system()
	var completion_date := "%04d-%02d-%02d" % [int(completion_now.get("year", 1970)), int(completion_now.get("month", 1)), int(completion_now.get("day", 1))]
	return {
		"seed": run_state.player_facing_seed_text(),
		"route": route,
		"outcome": outcome,
		"failure_reason": failure_reason,
		"final_bankroll": run_state.bankroll,
		"day_count": run_state.game_day(),
		"duration_actions": maxi(0, int(JsonCoerceScript._copy_dict(run_state.event_cadence).get("action_index", 0))),
		"completed_date": completion_date,
		"completed_unix": int(Time.get_unix_time_from_system()),
		"challenge_mode": str(challenge_config.get("mode", "")),
		"challenge_id": str(challenge_config.get("id", "")),
		"daily_id": str(challenge_config.get("daily_id", "")),
		"score": run_state.terminal_score(),
		"bankroll_delta": run_state.bankroll - RunState.DEFAULT_BANKROLL,
		"bankroll_won": maxi(0, int(run_state.narrative_flags.get("profile_bankroll_won", maxi(0, run_state.bankroll - RunState.DEFAULT_BANKROLL)))),
		"bankroll_lost": maxi(0, int(run_state.narrative_flags.get("profile_bankroll_lost", maxi(0, RunState.DEFAULT_BANKROLL - run_state.bankroll)))),
		"biggest_single_win": maxi(0, int(run_state.narrative_flags.get("profile_biggest_single_win", 0))),
		"games_played": JsonCoerceScript._copy_dict(run_state.narrative_flags.get("profile_games_played", {})),
		"release_0_6": RunReportViewModelScript.release_profile_snapshot(RunReportViewModelScript.snapshot_run(run_state)),
		"terminal_message": str(terminal_result.get("message", "")),
	}


func _profile_victory_route() -> String:
	if run_state == null:
		return "victory"
	var route := str(run_state.narrative_flags.get("demo_victory_route", "")).strip_edges()
	var profile_route := RunState.profile_victory_route_for_runtime(route)
	if not profile_route.is_empty():
		return profile_route
	return route if not route.is_empty() else "victory"


func _record_challenge_completion_if_needed() -> void:
	if _crt_practice_active():
		return
	if run_state == null or run_state.run_status != RunState.RUN_STATUS_ENDED:
		return
	if run_state.excludes_profile_stats():
		return
	var completion_flag := run_state.challenge_completion_flag()
	if completion_flag.is_empty():
		return
	if profile_inventory == null:
		_initialize_profile_inventory()
	if profile_inventory.has_challenge_completion(completion_flag):
		return
	var challenge_id := str(run_state.challenge_config.get("id", "")).strip_edges()
	var challenge_title := str(run_state.challenge_config.get("title", challenge_id.capitalize())).strip_edges()
	profile_inventory.mark_challenge_completed(completion_flag, challenge_id, challenge_title)
	var error := profile_inventory.save()
	if error == OK:
		save_status_message = "Challenge complete."


func _pressure_status_text(pressure: Dictionary) -> String:
	return TerminalConsequenceViewModelScript.pressure_status_text(pressure)


func _run_failed_without_recovery() -> bool:
	if run_state == null:
		return false
	var pressure := _run_pressure_view()
	return bool(pressure.get("failed", false)) and not bool(pressure.get("recovery_available", false))


func _outcome_object_id(result: Dictionary) -> String:
	return TerminalConsequenceViewModelScript.outcome_object_id(result)


func _outcome_message(result: Dictionary) -> String:
	return TerminalConsequenceViewModelScript.outcome_message(result, Callable(self, "_player_facing_text"))


func _saved_scenario_action_feedback_from_story_log(entries: Array) -> Dictionary:
	if entries.is_empty() or typeof(entries.back()) != TYPE_DICTIONARY:
		return {}
	var entry: Dictionary = entries.back()
	for key in ["type", "feedback_schema", "feedback_id", "scenario_id", "node_id", "environment_visit_id", "command_id", "command_receipt_id", "message"]:
		if typeof(entry.get(key)) != TYPE_STRING or str(entry.get(key)).strip_edges().is_empty():
			return {}
	if str(entry.type) != "scenario_action_feedback" or str(entry.feedback_schema) != "bth.scenario_action_feedback/v1":
		return {}
	var feedback_id := JSON.stringify([entry.scenario_id, entry.node_id, entry.environment_visit_id, entry.command_id, entry.command_receipt_id])
	if str(entry.feedback_id) != feedback_id:
		return {}
	for key in ["bankroll_delta", "chips_delta", "suspicion_delta"]:
		var delta: Variant = entry.get(key, 0)
		if typeof(delta) not in [TYPE_INT, TYPE_FLOAT] or float(delta) != 0.0:
			return {}
	var result := _result_from_story_log([{
		"type": "scenario_action_feedback", "id": feedback_id,
		"message": str(entry.message), "bankroll_delta": 0, "chips_delta": 0, "suspicion_delta": 0,
	}])
	result["type"] = "environment_feedback"
	result["display_name"] = "Saved room action"
	result["summary_source"] = "saved_scenario_action_feedback"
	result["feedback_id"] = feedback_id
	return result


func _saved_world_sequence_feedback_from_story_log(entries: Array) -> Dictionary:
	if entries.is_empty() or typeof(entries.back()) != TYPE_DICTIONARY:
		return {}
	var entry: Dictionary = entries.back()
	if str(entry.get("type", "")) != "world_sequence_feedback" or str(entry.get("feedback_schema", "")) != "bth.world_sequence_feedback/v1":
		return {}
	if str(entry.get("channel_id", "")) != "delivery_handoff" or str(entry.get("feedback_id", "")).is_empty() or str(entry.get("owner_token", "")).is_empty() or str(entry.get("outcome_receipt_id", "")).is_empty() or str(entry.get("message", "")).strip_edges().is_empty():
		return {}
	if float(entry.get("bankroll_delta", 0)) != 0.0 or float(entry.get("suspicion_delta", 0)) != 0.0 or float(entry.get("chips_delta", 0)) != 0.0:
		return {}
	var result := _result_from_story_log([{
		"type": "world_sequence_feedback", "id": str(entry.feedback_id),
		"message": str(entry.message), "bankroll_delta": 0, "suspicion_delta": 0,
	}])
	result["type"] = "environment_feedback"
	result["display_name"] = "Saved delivery outcome"
	result["summary_source"] = "saved_world_sequence_feedback"
	result["feedback_id"] = str(entry.feedback_id)
	return result


func _saved_players_card_comp_feedback_from_story_log(entries: Array) -> Dictionary:
	if entries.is_empty() or typeof(entries.back()) != TYPE_DICTIONARY:
		return {}
	var entry: Dictionary = entries.back()
	for key in ["type", "id", "feedback_schema", "feedback_id", "environment_id", "environment_archetype_id", "message"]:
		if typeof(entry.get(key)) != TYPE_STRING or str(entry.get(key)).strip_edges().is_empty():
			return {}
	if str(entry.type) != "service_hook" or str(entry.feedback_schema) != RunState.GrandCasinoRunFacadeScript.PLAYERS_CARD_COMP_FEEDBACK_SCHEMA \
			or str(entry.id) not in ["players_card_drink_comp", "players_card_suite_rest_comp"] \
			or str(entry.environment_archetype_id) not in RunState.GRAND_CASINO_ARCHETYPE_IDS:
		return {}
	for key in ["comp_uses_before", "comp_uses_after"]:
		var count: Variant = entry.get(key)
		if typeof(count) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(count)) \
				or float(count) < 0 or float(count) > 9007199254740991.0 or floor(float(count)) != float(count):
			return {}
	if int(entry.comp_uses_before) <= 0 or int(entry.comp_uses_after) != int(entry.comp_uses_before) - 1 \
			or str(entry.feedback_id) != RunState.GrandCasinoRunFacadeScript.players_card_comp_feedback_identity(entry):
		return {}
	var counter_flag := "grand_casino_comp_drink_tokens" if str(entry.id) == "players_card_drink_comp" else "grand_casino_comp_suite_rests"
	var current_uses: Variant = run_state.narrative_flags.get(counter_flag) if run_state != null else null
	if typeof(current_uses) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(current_uses)) \
			or float(current_uses) != float(entry.comp_uses_after):
		return {}
	for key in ["bankroll_delta", "cash_delta", "chips_delta", "currency_delta"]:
		var delta: Variant = entry.get(key, 0)
		if typeof(delta) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(delta)) or float(delta) != 0.0:
			return {}
	var result := _result_from_story_log([{
		"type": "service_hook", "id": str(entry.id), "message": str(entry.message),
		"bankroll_delta": 0, "chips_delta": 0, "suspicion_delta": 0,
	}])
	result["type"] = "environment_feedback"
	result["display_name"] = "Saved Players Card service"
	result["summary_source"] = "saved_players_card_comp_feedback"
	result["feedback_id"] = str(entry.feedback_id)
	return result


func _game_result_from_story_log(entries: Array) -> Dictionary:
	for index in range(entries.size() - 1, -1, -1):
		if typeof(entries[index]) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entries[index]
		if str(entry.get("type", "")) != "game_action":
			continue
		if _story_is_unwagered_game_observation(entry):
			continue
		if entry.has("currency") or not GameModule.applied_currency_settlement(entry).is_empty() or _story_is_unmeasured_game_penalty(entry) or _recorded_game_uses_chips(entry) or _round_net_feedback_delta(entry) != null:
			var result := _result_from_story_log([entry])
			result["type"] = "game_action_summary"
			result["action_kind"] = "summary"
			result["display_name"] = "%s Saved Result" % _game_display_name(str(entry.get("game_id", "")))
			result["summary_source"] = "saved_story_log"
			return result
		return TerminalConsequenceViewModelScript.game_result_from_story_log([entry], Callable(self, "_game_display_name"), Callable(self, "_label_from_id"))
	return {}


func _game_display_name(game_id: String) -> String:
	if library == null or game_id.is_empty():
		return "Game"
	var definition := library.game(game_id)
	return str(definition.get("display_name", _label_from_id(game_id))) if not definition.is_empty() else _label_from_id(game_id)


func _create_game_module(definition: Dictionary) -> GameModule:
	var module_path := str(definition.get("module_path", ""))
	if module_path.is_empty() or module_path.ends_with("_ui.gd") or module_path.begins_with("res://data/runtime/"):
		return null
	var module_script := script_loader.load_and_publish_script_prewarm_path(module_path, false, true)
	if module_script == null:
		return null
	var module_instance: Variant = module_script.new()
	if not module_instance is GameModule:
		return null
	var game: GameModule = module_instance
	game.setup(definition, library)
	return game


func _room_game_source_for_id(game_id: String) -> GameModule:
	if library == null or game_id.is_empty():
		return null
	var loaded := game_module_cache.get(game_id) as GameModule
	if loaded != null:
		return loaded
	var prepared := room_game_source_cache.get(game_id) as GameModule
	if prepared != null:
		return prepared
	var definition := library.game(game_id)
	if GameModuleRegistryScript.room_source_path(definition).is_empty():
		return _game_module_for_id(game_id)
	prepared = GameModuleRegistryScript.create_room_source(definition, library)
	if prepared != null:
		room_game_source_cache[game_id] = prepared
	return prepared


func _game_module_for_id(game_id: String) -> GameModule:
	if library == null or game_id.is_empty():
		return null
	if game_module_cache.has(game_id) and game_module_cache[game_id] is GameModule:
		return game_module_cache[game_id]
	var definition := library.game(game_id)
	if definition.is_empty():
		return null
	var game := _create_game_module(definition)
	if game != null:
		game_module_cache[game_id] = game
	return game


func _game_test_seed(game_id: String) -> String:
	var seed_text := game_test_seed_input.text.strip_edges() if game_test_seed_input != null else ""
	if seed_text.is_empty():
		seed_text = "PRACTICE"
	return "%s-%s" % [seed_text, game_id.to_upper()]


func _game_test_bankroll() -> int:
	return maxi(1, int(game_test_bankroll_input.value) if game_test_bankroll_input != null else 100000)


func _game_test_stake_floor() -> int:
	return maxi(0, int(game_test_stake_floor_input.value) if game_test_stake_floor_input != null else 1)


func _game_test_stake_ceiling() -> int:
	return maxi(1, int(game_test_stake_ceiling_input.value) if game_test_stake_ceiling_input != null else 200)


func _game_test_security_strictness() -> String:
	return practice.game_test_security_strictness()


func _game_test_generation_overrides() -> Dictionary:
	return practice.game_test_generation_overrides()


func _deep_merge_dict(target: Dictionary, overrides: Dictionary) -> void:
	practice.deep_merge_dict(target, overrides)


func _implemented_game_ids() -> Array:
	return practice.implemented_game_ids()


func _game_test_environment(game_id: String, game: GameModule, variant_id: String = "") -> Dictionary:
	return FoundationActionViewModelScript.game_test_environment(self, game_id, game, variant_id)


func _game_test_archetype() -> Dictionary:
	var best: Dictionary = {}
	var best_score := -1
	if library == null:
		return best
	for archetype_value in library.environment_archetypes:
		if typeof(archetype_value) != TYPE_DICTIONARY:
			continue
		var archetype: Dictionary = archetype_value
		var pool_size := JsonCoerceScript._raw_string_array(archetype.get("game_pool", [])).size()
		var tier := int(archetype.get("tier", 0))
		var strictness_score := 1 if not JsonCoerceScript._copy_dict(archetype.get("security_profile", {})).is_empty() else 0
		var score := pool_size * 100 + tier * 10 + strictness_score
		if score > best_score:
			best_score = score
			best = archetype.duplicate(true)
	return best


func _game_environment_hook_action_id(game: GameModule, hook_id: String) -> String:
	if game == null:
		return ""
	for hook in game.environment_interactable_objects(run_state, run_state.current_environment):
		if typeof(hook) != TYPE_DICTIONARY:
			continue
		var hook_data: Dictionary = hook
		if str(hook_data.get("id", hook_data.get("source_id", ""))) != hook_id:
			continue
		var confirm_action_id := str(hook_data.get("confirm_action_id", ""))
		if not confirm_action_id.is_empty():
			return confirm_action_id
		var actions := JsonCoerceScript._copy_array(hook_data.get("available_actions", []))
		if not actions.is_empty() and typeof(actions[0]) == TYPE_DICTIONARY:
			return str((actions[0] as Dictionary).get("id", ""))
	return ""


func _game_entry_preview(game_id: String) -> Dictionary:
	return FoundationActionViewModelScript.game_entry_preview(self, game_id)


func _current_game_description() -> String:
	return FoundationActionViewModelScript.current_game_description(self)


func _cheat_action_risk_cue(actions: Variant) -> String:
	return FoundationActionViewModelScript.cheat_action_risk_cue(self, actions)


func _selected_action_summary() -> String:
	return FoundationActionViewModelScript.selected_action_summary(self)


func _reset_selected_stake() -> void:
	selected_stake = _default_stake()


func _current_selected_stake(action_view: Dictionary = {}) -> int:
	var range := _stake_range(action_view)
	return _selected_stake_for_range(range)


func _selected_stake_for_range(range: Dictionary) -> int:
	if not bool(range.get("has_valid", false)):
		return 0
	if selected_stake <= 0:
		return int(range.get("default", 1))
	return clampi(selected_stake, int(range.get("min", 1)), int(range.get("max", 1)))


func _stake_range(action_view: Dictionary = {}) -> Dictionary:
	if FoundationActionViewModelScript == null and not script_loader.ensure_run_ui_stage_scripts(0):
		return {"min": 0, "max": 0, "default": 0, "has_valid": false}
	if action_view.is_empty():
		return _presentation_value("stake_range", FoundationActionViewModelScript.stake_range.bind(self))
	return FoundationActionViewModelScript.stake_range(self, action_view)


func _stake_range_from_action_view(action_view: Dictionary = {}) -> Dictionary:
	if FoundationActionViewModelScript == null and not script_loader.ensure_run_ui_stage_scripts(0):
		return {"min": 0, "max": 0, "default": 0, "has_valid": false}
	return FoundationActionViewModelScript.stake_range_from_action_view(self, action_view)


func _game_action_view_list(action_kind: String) -> Array:
	return FoundationActionViewModelScript.game_action_view_list(self, action_kind)


func _available_game_action(action_id: String, action_kind: String) -> Dictionary:
	return FoundationActionViewModelScript.available_game_action(self, action_id, action_kind)


func _action_label(action: Dictionary) -> String:
	return FoundationActionViewModelScript.action_label(self, action)


func _action_kind_label(action_kind: String) -> String:
	return FoundationActionViewModelScript.action_kind_label(self, action_kind)


func _game_action_choice_summary(action: Dictionary, action_kind: String = "") -> String:
	return FoundationActionViewModelScript.game_action_choice_summary(self, action, action_kind)


func _clear_room_selections() -> void:
	_clear_selected_game_action()
	_clear_selected_stake()
	_clear_selected_travel()
	_clear_selected_event_choice()
	_clear_selected_item_offer()
	_clear_selected_service_hook()
	_clear_selected_lender_hook()


func _clear_selected_game_action() -> void:
	selected_action_id = ""
	selected_action_kind = ""
	selected_action_label = ""
	if game_surface_canvas != null:
		game_surface_canvas.set_selected_index(-1)


func _clear_selected_stake() -> void:
	selected_stake = 0


func _eligible_event_option_view_list() -> Array:
	return FoundationActionViewModelScript.eligible_event_option_view_list(self)


func _eligible_event_option(event_id: String) -> Dictionary:
	return FoundationActionViewModelScript.eligible_event_option(self, event_id)


func _eligible_event_option_with_context(event_id: String, context: Dictionary = {}, environment_override: Dictionary = {}) -> Dictionary:
	return FoundationActionViewModelScript.eligible_event_option_with_context(self, event_id, context, environment_override)


func _event_choice(event_option: Dictionary, choice_id: String) -> Dictionary:
	return FoundationActionViewModelScript.event_choice(self, event_option, choice_id)


func _tutorial_forced_event_choice(event_id: String) -> String:
	if run_state == null or not run_state.is_tutorial_run():
		return ""
	var choices: Dictionary = run_state.challenge_modifiers().get("tutorial_forced_event_choices", {}) if typeof(run_state.challenge_modifiers().get("tutorial_forced_event_choices", {})) == TYPE_DICTIONARY else {}
	return str(choices.get(event_id.strip_edges(), "")).strip_edges()


func _position_event_choice_popup() -> void:
	popup_choices.position_event_choice_popup()


func _open_numbers_surface(source_id: String) -> bool:
	if run_state == null or event_choice_popup_overlay == null or event_choice_popup_choices_list == null:
		return false
	numbers_surface_source_id = source_id
	numbers_desk.render_numbers_surface()
	return true


func _confirm_numbers_slip() -> void:
	numbers_desk.confirm_numbers_slip()


func _buy_numbers_silas_tip(today_number: bool) -> void:
	numbers_desk.buy_numbers_silas_tip(today_number)


func _start_numbers_collection() -> void:
	numbers_desk.start_numbers_collection()


func _start_numbers_fix() -> void:
	numbers_desk.start_numbers_fix()


func _submit_numbers_allocation() -> void:
	numbers_desk.submit_numbers_allocation()


func _hide_event_choice_popup(clear_snapshot: bool = true) -> void:
	popup_choices.hide_event_choice_popup(clear_snapshot)


func _restore_event_choice_popup_focus() -> void:
	if is_instance_valid(event_choice_popup_previous_focus_owner) and event_choice_popup_previous_focus_owner.is_visible_in_tree():
		event_choice_popup_previous_focus_owner.grab_focus()
	event_choice_popup_previous_focus_owner = null


func _event_choice_popup_is_visible() -> bool:
	return event_choice_popup_overlay != null and event_choice_popup_overlay.visible


func _event_choice_list_summary(choices: Array) -> String:
	return FoundationActionViewModelScript.event_choice_list_summary(self, choices)


func _event_choice_consequence_summary(choice_data: Dictionary) -> String:
	return FoundationActionViewModelScript.event_choice_consequence_summary(self, choice_data)


func _event_choice_requires_confirmation(choice_data: Dictionary) -> bool:
	return FoundationActionViewModelScript.event_choice_requires_confirmation(self, choice_data)


func _signed_int_text(value: int) -> String:
	return FoundationActionViewModelScript.signed_int_text(self, value)


func _open_run_inventory_popup(mode: String = "inspect", container_id: String = "") -> void:
	_inventory_inspection_room_stamp = PackedInt64Array()
	if run_inventory_screen == null:
		return
	if mode != run_inventory_popup_mode or container_id != run_inventory_context_container_id:
		selected_run_inventory_item_id = ""
		selected_run_inventory_item_source = ""
	run_inventory_popup_mode = mode
	run_inventory_context_container_id = container_id
	run_inventory_screen.open(_run_inventory_popup_model(mode, container_id))
	coach_guidance.sync_coach_focus_visibility()
	_sync_run_inventory_selection_from_screen()


func _render_run_inventory_popup_contents() -> void:
	if run_inventory_screen == null:
		return
	run_inventory_screen.update_model(_run_inventory_popup_model(run_inventory_popup_mode, run_inventory_context_container_id))
	_sync_run_inventory_selection_from_screen()


func _on_run_inventory_screen_item_selected(item_id: String, source: String) -> void:
	selected_run_inventory_item_id = item_id.strip_edges()
	selected_run_inventory_item_source = source.strip_edges()
	if selected_run_inventory_item_source.is_empty():
		selected_run_inventory_item_source = "carried"


func _sync_run_inventory_selection_from_screen() -> void:
	if run_inventory_screen == null:
		return
	var selected: Dictionary = run_inventory_screen.selected_item_key()
	selected_run_inventory_item_id = str(selected.get("id", "")).strip_edges()
	selected_run_inventory_item_source = str(selected.get("source", "carried")).strip_edges()
	if selected_run_inventory_item_source.is_empty():
		selected_run_inventory_item_source = "carried"


func _run_inventory_popup_model(mode: String, container_id: String) -> Dictionary:
	_refresh_run_action_service()
	return RunInventoryViewModelScript.build(run_state, run_action_service, mode, container_id, {
		"id": selected_run_inventory_item_id,
		"source": selected_run_inventory_item_source,
	})


func _selected_inventory_popup_item(items: Array) -> Dictionary:
	for item_value in items:
		if typeof(item_value) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_value
		if str(item.get("id", "")) == selected_run_inventory_item_id and str(item.get("storage_source", "carried")) == selected_run_inventory_item_source:
			return item.duplicate(true)
	return {}


func _position_run_inventory_popup() -> void:
	if run_inventory_screen != null:
		run_inventory_screen.refresh_layout()


func _hide_run_inventory_popup() -> void:
	_inventory_inspection_room_stamp = PackedInt64Array()
	if run_inventory_screen != null:
		run_inventory_screen.close()
	coach_guidance.sync_coach_focus_visibility()
	run_inventory_popup_mode = ""
	run_inventory_context_container_id = ""
	selected_run_inventory_item_id = ""
	selected_run_inventory_item_source = ""


func _run_inventory_popup_is_visible() -> bool:
	return run_inventory_screen != null and run_inventory_screen.is_open()


func _open_run_journal_popup() -> void:
	if run_journal_overlay == null or run_journal_list == null:
		return
	_render_run_journal_contents()
	if run_journal_scroll != null:
		run_journal_scroll.scroll_vertical = 0
	run_journal_overlay.visible = true
	run_journal_overlay.move_to_front()
	coach_guidance.sync_coach_focus_visibility()
	_position_run_journal_popup()
	if modal_focus_scope != null:
		modal_focus_scope.call("push_scope", run_journal_overlay, run_journal_close_button)
	call_deferred("_position_run_journal_popup")
	call_deferred("_reset_run_journal_scroll_position")


func _render_run_journal_contents() -> void:
	if run_journal_list == null:
		return
	_clear(run_journal_list)
	var entries := _run_journal_entry_view_list()
	if run_journal_summary_label != null:
		run_journal_summary_label.text = _run_journal_summary_text(entries)
	if entries.is_empty():
		run_journal_list.add_child(_muted_label("No journal entries yet.", 13))
		return
	for entry_value in entries:
		if typeof(entry_value) == TYPE_DICTIONARY:
			_add_run_journal_card(entry_value as Dictionary)


func _add_run_journal_card(entry: Dictionary) -> void:
	if run_journal_list == null:
		return
	var category := str(entry.get("category", "story"))
	var border := _run_journal_category_color(category)
	var entry_index := int(entry.get("index", 0))
	var entry_title := str(entry.get("title", "Story"))
	var entry_body := str(entry.get("body", ""))
	var detail_lines := JsonCoerceScript._copy_array(entry.get("detail_lines", []))
	var card := _panel_container(VisualStyle.DARK_2, border)
	card.name = "RunJournalEntry%d" % entry_index
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_ALL
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var accessible_parts := ["Journal entry %d: %s" % [entry_index, entry_title]]
	if not entry_body.strip_edges().is_empty():
		accessible_parts.append(entry_body.strip_edges())
	if not detail_lines.is_empty():
		accessible_parts.append("; ".join(detail_lines))
	card.accessibility_name = ". ".join(accessible_parts)
	card.tooltip_text = card.accessibility_name
	card.focus_entered.connect(Callable(self, "_on_run_journal_card_focus_changed").bind(card, border, true))
	card.focus_exited.connect(Callable(self, "_on_run_journal_card_focus_changed").bind(card, border, false))
	card.gui_input.connect(Callable(self, "_on_run_journal_card_gui_input").bind(card))
	run_journal_list.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(stack)

	var heading := _label("#%d %s" % [entry_index, entry_title], 14)
	_set_control_font_color(heading, border)
	heading.clip_text = true
	heading.max_lines_visible = 1
	stack.add_child(heading)

	var body := _label(entry_body, 12)
	_set_control_font_color(body, VisualStyle.SOFT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.max_lines_visible = 3
	stack.add_child(body)

	if detail_lines.is_empty():
		return
	var details := _label(" | ".join(detail_lines), 10)
	_set_control_font_color(details, VisualStyle.CYAN_2)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.max_lines_visible = 2
	stack.add_child(details)


func _on_run_journal_card_focus_changed(card: PanelContainer, border: Color, focused: bool) -> void:
	if not is_instance_valid(card):
		return
	card.add_theme_stylebox_override("panel", VisualStyle.pixel_box(
		VisualStyle.DARK_2,
		VisualStyle.YELLOW if focused else border,
		3 if focused else VisualStyle.UI_BORDER_WIDTH
	))
	if focused and run_journal_scroll != null:
		run_journal_scroll.ensure_control_visible(card)


func _on_run_journal_card_gui_input(event: InputEvent, card: PanelContainer) -> void:
	if not is_instance_valid(card):
		return
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
			or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		card.grab_focus()


func _reset_run_journal_scroll_position() -> void:
	if run_journal_scroll != null and run_journal_overlay != null and run_journal_overlay.visible:
		run_journal_scroll.scroll_vertical = 0


func _position_run_journal_popup() -> void:
	if run_journal_overlay == null or run_journal_panel == null:
		return
	scene_overlays.layout_run_journal_panel()


func _hide_run_journal_popup() -> void:
	if run_journal_overlay != null:
		if run_journal_overlay.visible and modal_focus_scope != null:
			modal_focus_scope.call("pop_scope", run_journal_overlay)
		run_journal_overlay.visible = false
	coach_guidance.sync_coach_focus_visibility()
	if run_journal_list != null:
		_clear(run_journal_list)
	if run_journal_scroll != null:
		run_journal_scroll.scroll_vertical = 0
	if run_journal_panel != null:
		scene_overlays.layout_run_journal_panel()


func _run_journal_popup_is_visible() -> bool:
	return run_journal_overlay != null and run_journal_overlay.visible


func _run_journal_entry_view_list() -> Array:
	return RunJournalViewModelScript.entry_view_list(run_state, _run_journal_callbacks())


func _run_journal_summary_text(entries: Array) -> String:
	return RunJournalViewModelScript.summary_text(entries)


func _run_journal_category_color(category: String) -> Color:
	return RunJournalViewModelScript.category_color(category)


func _run_journal_callbacks() -> Dictionary:
	return {
		"label_from_id": Callable(self, "_label_from_id"),
		"story_entry_label": Callable(self, "_story_entry_label"),
		"player_facing_text": Callable(self, "_player_facing_text"),
		"game_display_name": Callable(self, "_game_display_name"),
		"failure_summary_snapshot": Callable(self, "_run_report_outcome_snapshot"),
	}


func _show_item_found_popups(result: Dictionary, inventory_before: Dictionary) -> void:
	if item_found_popup == null or library == null or run_state == null or not bool(result.get("ok", false)):
		return
	var deltas: Dictionary = result.get("deltas", {}) if typeof(result.get("deltas", {})) == TYPE_DICTIONARY else {}
	var inventory_add: Array = deltas.get("inventory_add", []) if typeof(deltas.get("inventory_add", [])) == TYPE_ARRAY else []
	if inventory_add.is_empty():
		return
	var inventory_after := _run_inventory_id_set()
	var shown := {}
	for item_value in inventory_add:
		var item_id := _inventory_value_id(item_value)
		if item_id.is_empty() or shown.has(item_id) or inventory_before.has(item_id) or not inventory_after.has(item_id):
			continue
		shown[item_id] = true
		var definition := library.item(item_id)
		if definition.is_empty():
			definition = {
				"id": item_id,
				"display_name": item_id.replace("_", " ").capitalize(),
			}
		var asset_path := str(definition.get("asset_path", "")).strip_edges()
		item_found_popup.show_item(definition, _run_item_texture_for_asset_path(asset_path, item_id))


func _run_inventory_id_set() -> Dictionary:
	var result := {}
	if run_state == null:
		return result
	for item_value in run_state.inventory:
		var item_id := _inventory_value_id(item_value)
		if not item_id.is_empty():
			result[item_id] = true
	return result


func _inventory_value_id(value: Variant) -> String:
	if typeof(value) == TYPE_DICTIONARY:
		return str((value as Dictionary).get("id", "")).strip_edges()
	return str(value).strip_edges()


func _inventory_item_view_list() -> Array:
	_refresh_run_action_service()
	return run_action_service.inventory_item_view_list()


func _held_container_item_options() -> Array:
	var result: Array = []
	if run_state == null or library == null:
		return result
	for item_value in run_state.inventory:
		var item_id := _inventory_value_id(item_value)
		var option := RunActionServiceScript.container_item_option(library, item_id)
		if not option.is_empty():
			result.append(option)
	return result


func _home_container_contents_summary(container: Dictionary) -> String:
	var items := JsonCoerceScript._raw_string_array(container.get("items", []))
	if items.is_empty():
		return "Empty."
	var labels: Array = []
	for item_id in items.slice(0, 3):
		labels.append(_inventory_item_label(str(item_id)))
	if items.size() > labels.size():
		labels.append("+%d more" % (items.size() - labels.size()))
	return "Contains: %s" % ", ".join(labels)


func _inventory_item_label(item_id: String) -> String:
	if library == null:
		return item_id.replace("_", " ").capitalize()
	var definition := library.item(item_id)
	if definition.is_empty():
		_refresh_run_action_service()
		var runtime_detail := run_action_service.inventory_item_detail(item_id) if run_action_service != null else {}
		if not runtime_detail.is_empty():
			return str(runtime_detail.get("display_name", item_id.replace("_", " ").capitalize()))
	if definition.is_empty():
		return item_id.replace("_", " ").capitalize()
	return str(definition.get("display_name", item_id.replace("_", " ").capitalize()))


func _refresh_active_item_slot() -> void:
	if active_item_button == null:
		return
	if run_state == null:
		active_item_button.text = "Use Item: Empty"
		active_item_button.icon = null
		active_item_button.tooltip_text = "No active run."
		return
	_refresh_run_action_service()
	var item := run_action_service.active_item_detail()
	if item.is_empty():
		active_item_button.text = "Use Item: Empty"
		active_item_button.icon = null
		active_item_button.tooltip_text = "Click to choose an active item from inventory."
		return
	var display_name := str(item.get("display_name", item.get("id", "Item")))
	var compact_name := display_name if display_name.length() <= 12 else "%s..." % display_name.left(9)
	active_item_button.text = "Use: %s" % compact_name
	active_item_button.tooltip_text = "%s\n%s\nClick to use this active item." % [display_name, str(item.get("description", "Use active item."))]
	active_item_button.icon = _run_item_texture_for_asset_path(str(item.get("asset_path", "")), str(item.get("id", "")))


func _shopkeeper_available() -> bool:
	_refresh_run_action_service()
	return run_action_service.shopkeeper_available()


func _shopkeeper_should_draw() -> bool:
	if run_state == null:
		return false
	if _shopkeeper_available():
		return true
	if str(run_state.current_environment.get("kind", "")) == "shop":
		return true
	return _object_fixture_declared("shopkeeper:merchant")


func _object_fixture_declared(object_id: String) -> bool:
	if run_state == null or object_id.is_empty():
		return false
	for fixture_id in JsonCoerceScript._raw_string_array(run_state.current_environment.get("object_fixtures", [])):
		if fixture_id == object_id:
			return true
	return false


func _shopkeeper_label() -> String:
	_refresh_run_action_service()
	return run_action_service.shopkeeper_label()


func _shop_description() -> String:
	_refresh_run_action_service()
	return run_action_service.shop_description()


func _run_inventory_interaction_kind(mode: String) -> String:
	match mode:
		"merchant_sale":
			return "merchant_sale"
		"pawn_counter":
			return "pawn_counter"
		"place_container":
			return "home_storage"
		"home_container":
			return "home_container"
		_:
			return "inventory"


func _clear_selected_event_choice() -> void:
	selected_event_id = ""
	selected_event_choice_id = ""
	selected_event_label = ""
	selected_event_choice_label = ""


func _item_offer_view_list() -> Array:
	_refresh_run_action_service()
	return run_action_service.item_offer_view_list(selected_item_offer_id)


func _item_offer(item_id: String) -> Dictionary:
	_refresh_run_action_service()
	return run_action_service.item_offer(item_id, selected_item_offer_id)


func _label_from_id(id: String) -> String:
	_refresh_run_action_service()
	if run_action_service != null:
		return run_action_service.label_from_id(id)
	return id.replace("_", " ").capitalize()


func _clear_selected_item_offer() -> void:
	selected_item_offer_id = ""
	selected_item_offer_label = ""
	selected_item_offer_price = 0


func _service_hook_view_list() -> Array:
	_refresh_run_action_service()
	return run_action_service.service_hook_view_list(selected_service_hook_id)


func _lender_hook_view_list() -> Array:
	_refresh_run_action_service()
	return run_action_service.lender_hook_view_list(selected_lender_hook_id)


func _service_hook(service_id: String) -> Dictionary:
	_refresh_run_action_service()
	return run_action_service.service_hook(service_id, selected_service_hook_id)


func _lender_hook(lender_id: String) -> Dictionary:
	_refresh_run_action_service()
	return run_action_service.lender_hook(lender_id, selected_lender_hook_id)


func _lender_is_pawn_counter(lender_id: String) -> bool:
	_refresh_run_action_service()
	var definition := run_action_service.hook_definition("lender", lender_id)
	return not definition.is_empty() and str(definition.get("lender_type", "")) == "pawn"


func _first_current_pawn_lender_id() -> String:
	if not selected_lender_hook_id.is_empty() and _lender_is_pawn_counter(selected_lender_hook_id):
		return selected_lender_hook_id
	var lender_values: Array = []
	if run_state != null:
		lender_values = JsonCoerceScript._copy_array(run_state.current_environment.get("lender_hooks", []))
	for lender_value in lender_values:
		var lender_id := str(lender_value)
		if _lender_is_pawn_counter(lender_id):
			return lender_id
	return ""


func _clear_selected_service_hook() -> void:
	selected_service_hook_id = ""
	selected_service_hook_label = ""


func _clear_selected_lender_hook() -> void:
	selected_lender_hook_id = ""
	selected_lender_hook_label = ""


func _sync_city_destinations(snapshot: Dictionary) -> void:
	city_destinations_menu.visible = snapshot.has("city_seed")
	if not city_destinations_menu.visible:
		return
	var menu := city_destinations_menu.get_popup()
	var rows: Array[String] = []
	var destinations: Array[String] = []
	for node: Dictionary in snapshot.get("nodes", []):
		if node.get("id", "") == snapshot.get("current_node_id", "") or not node.get("travel_enabled", false):
			continue
		var label := str(node.get("label", node.get("display_name", node.id)))
		var method := str(node.get("travel_method", ""))
		destinations.append(node.id)
		rows.append(label if method.is_empty() else "%s   ·   %s" % [label, method])
	var rebuild := rows != _city_destination_rows or menu.item_count != destinations.size()
	if not rebuild:
		for index in destinations.size():
			if menu.get_item_metadata(index) != destinations[index]:
				rebuild = true
				break
	if rebuild:
		_city_destination_rows = rows
		menu.clear()
		for index in destinations.size():
			menu.add_radio_check_item(rows[index])
			menu.set_item_metadata(index, destinations[index])
	var selected: String = snapshot.get("selected_node_id", "")
	for index in destinations.size():
		var checked := destinations[index] == selected
		if menu.is_item_checked(index) != checked:
			menu.set_item_checked(index, checked)
	city_destinations_menu.text = "Destinations (%d)  ▾" % menu.item_count
	city_destinations_menu.disabled = menu.item_count == 0


func _present_web_city_selection(quoted_choice: Dictionary) -> void:
	_world_map_selection_revision += 1
	var revision := _world_map_selection_revision
	_world_map_detail_pending = true
	world_map_detail_popup.hide()
	# The browser draws labels, the city cutaway and the venue card on the
	# same thread. Publish them over consecutive draws during the focus tween.
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	if revision != _world_map_selection_revision or not input_policy.world_map_overlay_is_visible():
		return
	_refresh_world_map_detail(quoted_choice)
	var popup_size: Vector2 = world_map_detail_popup.fit_to_map(world_map_holder.size)
	world_map_nodes_layer.set_callout_height(popup_size.y, false)
	var snapshot := _world_map_snapshot()
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	if revision != _world_map_selection_revision or not input_policy.world_map_overlay_is_visible():
		return
	_refresh_world_map_overlay(quoted_choice, snapshot)
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	if revision != _world_map_selection_revision or not input_policy.world_map_overlay_is_visible():
		return
	_world_map_detail_pending = false
	_position_world_map_detail_popup(world_map_layout_snapshot)


func _refresh_world_map_overlay(quoted_choice: Dictionary = {}, prepared_snapshot: Dictionary = {}) -> void:
	var staged := not prepared_snapshot.is_empty()
	if not staged:
		_world_map_selection_revision += 1
		_world_map_detail_pending = false
	if world_map_overlay == null or not world_map_overlay.visible:
		return
	scene_overlays.ensure_world_map_overlay_controller()
	var snapshot := prepared_snapshot if staged else _world_map_snapshot()
	if run_state != null and run_state.has_world_map() and not selected_world_map_node_id.is_empty() and not _world_map_node_ids(snapshot).has(selected_world_map_node_id):
		selected_world_map_node_id = ""
		selected_travel_target_id = ""
		selected_travel_label = ""
		world_map_snapshot_cache_key = ""
		staged = false
		_world_map_detail_pending = false
		snapshot = _world_map_snapshot()
	world_map_layout_snapshot = snapshot
	_sync_city_destinations(snapshot)
	city_view_menu.visible = snapshot.has("city_seed") and world_map_nodes_layer.has_method("adjust_view")
	city_overview_button.visible = city_view_menu.visible
	world_map_overlay_controller.sync_canvas_snapshot(snapshot, world_map_snapshot_cache_key)
	scene_overlays.sync_world_map_overlay_controller_to_host()
	world_map_overlay_controller.sync_node_buttons(snapshot)
	var current_label := str(run_state.current_environment.get("display_name", "Current room")) if run_state != null else "Current room"
	world_map_overlay_controller.apply_title(_world_map_title_text(current_label))
	if not staged:
		_refresh_world_map_detail(quoted_choice)
		_position_world_map_detail_popup(snapshot)


func _on_world_map_canvas_layout_changed() -> void:
	if world_map_overlay == null or not world_map_overlay.visible:
		return
	_request_world_map_button_relayout()


func _request_world_map_button_relayout() -> void:
	scene_overlays.ensure_world_map_overlay_controller()
	if world_map_button_relayout_deferred:
		return
	world_map_button_relayout_deferred = true
	call_deferred("_refresh_world_map_overlay_after_layout")


func _refresh_world_map_overlay_after_layout() -> void:
	world_map_button_relayout_deferred = false
	if world_map_overlay == null or not world_map_overlay.visible:
		return
	scene_overlays.ensure_world_map_overlay_controller()
	# Camera motion changes positions, while the normal overlay refresh owns the
	# destination list, route quotes and room-dependent details.
	var focus_changed: bool = world_map_overlay_controller.sync_node_buttons(world_map_layout_snapshot, true)
	if not selected_world_map_node_id.is_empty():
		_position_world_map_detail_popup(world_map_layout_snapshot, focus_changed)
	elif focus_changed or modal_focus_scope == null or modal_focus_scope.call("active_root") != world_map_overlay:
		_refresh_world_map_focus_scope()
	coach_guidance.sync_coach_world_map_anchor_geometry()


func _world_map_node_ids(snapshot: Dictionary) -> Array:
	scene_overlays.ensure_world_map_overlay_controller()
	return world_map_overlay_controller.node_ids(snapshot)


func _world_map_title_text(current_label: String) -> String:
	if run_state == null:
		return ""
	var title := "Day %d   ·   %s   ·   %s" % [
		run_state.game_day(),
		run_state.clock_display_text(false),
		current_label,
	]
	if run_state.delivery_has_active_run():
		title += " | Courier: %s" % run_state.delivery_timing_text()
	return title


func _position_world_map_detail_popup(snapshot: Dictionary, refresh_focus := true) -> void:
	if _world_map_detail_pending:
		return
	scene_overlays.ensure_world_map_overlay_controller()
	var reserved_rect := Rect2()
	if talk_dock != null and talk_dock.visible:
		reserved_rect = talk_dock.environment_reserved_global_rect()
	world_map_overlay_controller.set_reserved_overlay_global_rect(reserved_rect)
	var was_visible := world_map_detail_popup.visible
	world_map_overlay_controller.position_detail_popup(snapshot)
	# Travel belongs to the focus ring only when the popup is visible.
	if refresh_focus or was_visible != world_map_detail_popup.visible:
		_refresh_world_map_focus_scope()


func _refresh_world_map_detail(quoted_choice: Dictionary = {}) -> void:
	if world_map_detail_label == null or run_state == null:
		return
	if _is_meta_session():
		_refresh_meta_world_map_detail()
		return
	if selected_world_map_node_id.is_empty():
		_set_world_map_confirm_enabled(false)
		_set_world_map_detail_badges([])
		world_map_detail_label.max_lines_visible = 8
		world_map_detail_label.text = "Select a revealed stop."
		return
	var current_id := run_state.current_world_node_id()
	var node: Dictionary = WorldMapScript.node_metadata_by_id(run_state.world_map, selected_world_map_node_id)
	if node.is_empty() or not WorldMapScript.is_node_visible(run_state.world_map, selected_world_map_node_id):
		_set_world_map_confirm_enabled(false)
		_set_world_map_detail_badges([])
		world_map_detail_label.max_lines_visible = 8
		world_map_detail_label.text = "That stop is not visible from here."
		return
	# Selecting an unvisited stop can unlock its exact scout. Rebuild that
	# quote after selection if the click only obtained a partial preview.
	var choice := quoted_choice
	if (choice.get("id", "") != selected_world_map_node_id
			or (choice.get("preview_level", "") != "full" and _travel_full_preview_enabled_for(selected_world_map_node_id))):
		choice = _travel_choice(selected_world_map_node_id)
	var node_archetype := _environment_archetype(str(node.get("archetype_id", selected_world_map_node_id)))
	var arrival_minute := run_state.game_minute_of_day()
	if not choice.is_empty():
		arrival_minute = int(choice.get("arrival_minute", arrival_minute))
	var open_status: Dictionary = choice.get("open_status", {}) if typeof(choice.get("open_status", {})) == TYPE_DICTIONARY else {}
	if open_status.is_empty():
		open_status = _environment_open_status_at(node_archetype, arrival_minute)
	var description := str(choice.get("description", "")).strip_edges()
	if description.is_empty():
		description = _world_map_node_flavor(node)
	if description.is_empty():
		description = "A stop on the city map."
	var risk_summary: String = FoundationTravelViewModelScript.travel_risk_event_summary(choice)
	if not risk_summary.is_empty():
		description = "%s. %s" % [risk_summary, description]
	var travel_line := "You are here"
	if not choice.is_empty():
		travel_line = _world_map_travel_summary_line(choice)
	elif selected_world_map_node_id != current_id:
		travel_line = "Not on the route list from here right now."
	var detail_lines: Array = [
		_world_map_hours_line(open_status),
		description,
	]
	if selected_world_map_node_id != current_id and choice.has("scratch_fare_hint"):
		detail_lines.insert(2, choice.scratch_fare_hint)
	var heard_rumor := _world_map_heard_rumor_line(node)
	if not heard_rumor.is_empty():
		detail_lines.append("Heard: %s" % heard_rumor)
	var preview: Dictionary = choice.get("preview", {})
	var has_full_preview := str(preview.get("level", "")) == "full"
	if has_full_preview:
		detail_lines.append_array(preview.get("lines", []))
	world_map_detail_label.max_lines_visible = -1
	var delivery_layer := run_state.delivery_map_layer()
	if not delivery_layer.is_empty():
		for target_value in JsonCoerceScript._copy_array(delivery_layer.get("targets", [])):
			if typeof(target_value) == TYPE_DICTIONARY and str((target_value as Dictionary).get("node_id", "")) == selected_world_map_node_id:
				detail_lines.append("Courier target · %s · %s" % [
					str((target_value as Dictionary).get("timing_text", delivery_layer.get("timing_text", ""))),
					str((target_value as Dictionary).get("status", "pending")),
				])
				break
	var can_travel := selected_world_map_node_id != current_id and not choice.is_empty() and bool(choice.get("enabled", true)) and not bool(choice.get("locked", false))
	if not can_travel and selected_world_map_node_id != current_id:
		var disabled_reason := str(choice.get("disabled_reason", "")).strip_edges()
		if not disabled_reason.is_empty():
			detail_lines.append(disabled_reason)
	var address: String = world_map_nodes_layer.address_for_node(selected_world_map_node_id) if world_map_nodes_layer.has_method("address_for_node") else ""
	world_map_detail_popup.set_venue(str(node.get("label", selected_world_map_node_id)), address,
		"Open" if open_status.get("open", true) else "Closed", travel_line)
	world_map_detail_label.text = "\n".join(detail_lines)
	_set_world_map_confirm_enabled(can_travel)
	_set_world_map_detail_badges([])


func _set_world_map_detail_badges(badges_value: Variant) -> void:
	scene_overlays.ensure_world_map_overlay_controller()
	world_map_overlay_controller.set_detail_badges(badges_value)


func _world_map_detail_badge_prewarm_sample() -> Array:
	scene_overlays.ensure_world_map_overlay_controller()
	return world_map_overlay_controller.detail_badge_prewarm_sample()


func _on_world_map_holder_gui_input(event: InputEvent) -> void:
	if world_map_nodes_layer.has_method("handle_orbit_input") and world_map_nodes_layer.handle_orbit_input(event):
		accept_event()
		return
	scene_overlays.ensure_world_map_overlay_controller()
	scene_overlays.sync_world_map_overlay_controller_from_host()
	var previous_selection := selected_world_map_node_id
	var activation: int = world_map_overlay_controller.node_activation_serial
	if world_map_overlay_controller.handle_holder_gui_input(event):
		scene_overlays.sync_world_map_overlay_controller_to_host()
		# A route click already followed the same selection flow as a venue pin.
		if activation == world_map_overlay_controller.node_activation_serial:
			if previous_selection != selected_world_map_node_id:
				_refresh_world_map_overlay()
			elif not world_map_nodes_layer.has_method("preserves_route_on_pan") \
					or not world_map_nodes_layer.preserves_route_on_pan():
				_request_world_map_button_relayout()
		accept_event()


func _world_map_heard_rumor_line(node: Dictionary) -> String:
	var heard_value: Variant = node.get("heard", {})
	if typeof(heard_value) != TYPE_DICTIONARY:
		return ""
	var line_value: Variant = (heard_value as Dictionary).get("line", "")
	return (line_value as String).strip_edges() if typeof(line_value) == TYPE_STRING else ""


func _world_map_node_flavor(node: Dictionary) -> String:
	var flavor := str(node.get("flavor", "")).strip_edges()
	if not flavor.is_empty():
		return flavor
	var archetype := _environment_archetype(str(node.get("archetype_id", node.get("id", ""))))
	var visual_context: Dictionary = archetype.get("visual_context", {}) if typeof(archetype.get("visual_context", {})) == TYPE_DICTIONARY else {}
	flavor = str(visual_context.get("description", "")).strip_edges()
	if not flavor.is_empty():
		return flavor
	var kind := str(node.get("kind", archetype.get("kind", ""))).strip_edges()
	return "A %s stop on the city map." % kind if not kind.is_empty() else ""


func _world_map_travel_method(choice: Dictionary) -> String:
	return WorldMapScript.travel_method_label(_world_map_travel_method_kind(choice))


func _world_map_travel_method_kind(choice: Dictionary) -> String:
	if bool(choice.get("force_walk_fallback", false)):
		return WorldMapScript.TRAVEL_METHOD_WALK
	var authored_kind: Variant = choice.get("travel_method_kind")
	if typeof(authored_kind) == TYPE_STRING and not (authored_kind as String).is_empty():
		return authored_kind as String
	var route_value: Variant = choice.get("route")
	var route: Dictionary = route_value if typeof(route_value) == TYPE_DICTIONARY else {}
	if not route.is_empty():
		return WorldMapScript.travel_method_kind(route, str(choice.get("distance", route.get("distance", "near"))))
	return WorldMapScript.travel_method_kind(choice, str(choice.get("distance", "near")))


func _world_map_travel_summary_line(choice: Dictionary) -> String:
	var method := _world_map_travel_method(choice)
	var cost := 0 if _world_map_travel_method_kind(choice) == WorldMapScript.TRAVEL_METHOD_WALK else maxi(0, int(choice.get("cost", 0)))
	return "%s  ·  %d min  ·  $%d" % [method, maxi(0, int(choice.get("travel_minutes", 0))), cost]


func _world_map_hours_line(open_status: Dictionary) -> String:
	if bool(open_status.get("tutorial_override", false)):
		return "Open for lessons"
	var opens_at := str(open_status.get("opens_at", "")).strip_edges()
	var closes_at := str(open_status.get("closes_at", "")).strip_edges()
	if open_status.get("always_open", false) or opens_at.is_empty() or closes_at.is_empty():
		return "Open 24 hours"
	return "%s – %s" % [opens_at, closes_at]


func _meta_map_node_ids() -> Array:
	_ensure_meta_session_controller()
	return meta_session_controller.map_node_ids()


func _meta_travel_target_ids() -> Array:
	_ensure_meta_session_controller()
	return meta_session_controller.travel_target_ids(meta_session_location_id)


func _meta_travel_choice(target_id: String) -> Dictionary:
	_ensure_meta_session_controller()
	return meta_session_controller.travel_choice(target_id, meta_session_location_id)


func _meta_world_map_snapshot() -> Dictionary:
	_ensure_meta_session_controller()
	return meta_session_controller.world_map_snapshot(meta_session_location_id, selected_world_map_node_id)


func _meta_archetype_id_for_location(node_id: String) -> String:
	_ensure_meta_session_controller()
	return meta_session_controller.archetype_id_for_location(node_id)


func _refresh_meta_world_map_detail() -> void:
	world_map_detail_popup.set_venue("", "", "", "")
	world_map_detail_label.max_lines_visible = 8
	_ensure_meta_session_controller()
	var detail := meta_session_controller.world_map_detail_view(meta_session_location_id, selected_world_map_node_id)
	_set_world_map_confirm_enabled(bool(detail.get("confirm_enabled", false)))
	_set_world_map_detail_badges(JsonCoerceScript._copy_array(detail.get("badges", [])))
	world_map_detail_label.text = str(detail.get("text", ""))


func _set_world_map_confirm_enabled(enabled: bool) -> void:
	if world_map_confirm_button == null:
		return
	world_map_confirm_button.disabled = not enabled
	_refresh_world_map_focus_scope()


func _world_map_snapshot() -> Dictionary:
	return FoundationTravelViewModelScript.world_map_snapshot(self)


func _enriched_world_map_snapshot(snapshot: Dictionary) -> Dictionary:
	return FoundationTravelViewModelScript.enriched_world_map_snapshot(self, snapshot)


func _world_map_node_should_render(node: Dictionary, is_current: bool, is_available_target: bool) -> bool:
	return FoundationTravelViewModelScript.world_map_node_should_render(self, node, is_current, is_available_target)


func _world_route_for_target(target_id: String) -> Dictionary:
	return FoundationTravelViewModelScript.world_route_for_target(self, target_id)


func _travel_choice_view_list() -> Array:
	return FoundationTravelViewModelScript.travel_choice_view_list(self)


func _travel_choice(target_id: String, known_target_ids: Array = []) -> Dictionary:
	var choice: Dictionary = FoundationTravelViewModelScript.travel_choice(self, target_id, known_target_ids)
	if choice.is_empty():
		return choice
	var method_kind := _world_map_travel_method_kind(choice)
	var route_value: Variant = choice.get("route")
	var route: Dictionary = route_value if typeof(route_value) == TYPE_DICTIONARY else {}
	var method_label := WorldMapScript.travel_method_label(method_kind)
	route["travel_method_kind"] = method_kind
	route["travel_method"] = method_label
	if str(route.get("method", "")).strip_edges().is_empty() or bool(choice.get("force_walk_fallback", false)):
		route["method"] = method_label
	choice["route"] = route
	choice["travel_method_kind"] = method_kind
	choice["travel_method"] = method_label
	return choice


func _travel_target_ids() -> Array:
	return FoundationTravelViewModelScript.travel_target_ids(self)


func _travel_base_cache_key() -> String:
	return FoundationTravelViewModelScript.travel_base_cache_key(self)


func _invalidate_travel_view_cache() -> void:
	FoundationTravelViewModelScript.invalidate_travel_view_cache(self)


func _current_environment_archetype() -> Dictionary:
	return FoundationTravelViewModelScript.current_environment_archetype(self)


func _environment_open_status(archetype: Dictionary) -> Dictionary:
	return FoundationTravelViewModelScript.environment_open_status(self, archetype)


func _environment_open_status_at(archetype: Dictionary, minute_of_day: int) -> Dictionary:
	return FoundationTravelViewModelScript.environment_open_status_at(self, archetype, minute_of_day)


func _travel_clock_minutes_for_route(route: Dictionary, force_walk: bool = false) -> int:
	return FoundationTravelViewModelScript.travel_clock_minutes_for_route(self, route, force_walk)


func _arrival_minute_for_route(route: Dictionary, force_walk: bool = false) -> int:
	return FoundationTravelViewModelScript.arrival_minute_for_route(self, route, force_walk)


func _environment_archetype(archetype_id: String) -> Dictionary:
	return FoundationTravelViewModelScript.environment_archetype(self, archetype_id)


func _travel_label_from_archetype(archetype: Dictionary, fallback_id: String) -> String:
	return FoundationTravelViewModelScript.travel_label_from_archetype(self, archetype, fallback_id)


func _travel_full_preview_enabled() -> bool:
	return FoundationTravelViewModelScript.travel_full_preview_enabled(self)


func _travel_full_preview_enabled_for(target_id: String) -> bool:
	return FoundationTravelViewModelScript.travel_full_preview_enabled_for(self, target_id)


func _travel_preview_summary(choice: Dictionary) -> String:
	return FoundationTravelViewModelScript.travel_preview_summary(self, choice)


func _travel_risk_summary(choice: Dictionary) -> String:
	return FoundationTravelViewModelScript.travel_risk_summary(self, choice)


func _closing_time_walk_fallback_target_id() -> String:
	return FoundationTravelViewModelScript.closing_time_walk_fallback_target_id(self)


func _clear_selected_travel() -> void:
	selected_travel_target_id = ""
	selected_travel_label = ""
	selected_world_map_node_id = ""


func _panel_container(fill: Color, border: Color) -> PanelContainer:
	return FoundationWidgetsScript.panel_container(fill, border)


func _panel(fill: Color, border: Color) -> Panel:
	return FoundationWidgetsScript.panel(fill, border)


func _surface_panel_style() -> StyleBoxFlat:
	var style := VisualStyle.pixel_box(VisualStyle.DARK_2, VisualStyle.CYAN_2, 1)
	style.content_margin_left = 0
	style.content_margin_right = 0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	return style


func _begin_action_card(title: String, border: Color = VisualStyle.CYAN_2) -> VBoxContainer:
	var panel := _panel_container(VisualStyle.DARK_2, border)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_list.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(stack)
	var title_label := _label(title, 14)
	_set_control_font_color(title_label, border)
	stack.add_child(title_label)
	return stack


func _add_detail_row(stack: VBoxContainer, label_text: String, value_text: String, muted: bool = false) -> void:
	FoundationWidgetsScript.add_detail_row(stack, label_text, value_text, muted)


func _add_card_button(stack: VBoxContainer, text: String, callback: Callable, disabled: bool = false, primary: bool = false) -> Button:
	var button := FoundationWidgetsScript.add_card_button(stack, text, callback, disabled, primary)
	ui_style.apply_accessibility_to_node(button, ui_style.accessibility_font_scale(), ui_style.accessibility_control_scale())
	return button


func _set_control_font_size(control: Control, base_size: int) -> void:
	FoundationWidgetsScript.set_control_font_size(control, ui_style.accessible_font_size(base_size))
	control.set_meta(ACCESSIBILITY_BASE_FONT_META, base_size)


func _set_control_font_color(control: Control, color: Color) -> void:
	FoundationWidgetsScript.set_control_font_color(control, color)


func _accessibility_control_scale() -> float:
	return ui_style.accessibility_control_scale()


func _refresh_coach_at_boundary_if_current(expected_generation: int) -> void:
	if expected_generation != deferred_coach_refresh_active_generation:
		return
	coach_guidance.refresh_at_boundary()


func _refresh_coach_at_boundary(surface_transition_wait_satisfied: bool = false) -> void:
	coach_guidance.refresh_at_boundary(surface_transition_wait_satisfied)


func _coach_context_snapshot(include_anchors := true) -> Dictionary:
	return coach_guidance.context_snapshot(include_anchors)


func _apply_accessibility_minimum_size(control: Control, control_scale: float) -> void:
	ui_style.apply_accessibility_minimum_size(control, control_scale)


func _label(text: String, size: int) -> Label:
	var label_node := FoundationWidgetsScript.label(text, size)
	_set_control_font_size(label_node, size)
	return label_node


func _muted_label(text: String, size: int) -> Label:
	var label_node := _label(text, size)
	_set_control_font_color(label_node, VisualStyle.CYAN_2)
	return label_node


func _section(text: String) -> Label:
	var label := _label(text, 13)
	_set_control_font_color(label, VisualStyle.CYAN)
	return label


func _button(text: String, callback: Callable) -> Button:
	var button_node := FoundationWidgetsScript.button(text, callback)
	button_node.custom_minimum_size.y = SmallScreenPolicyScript.control_height(button_node.custom_minimum_size.y, ui_style.is_small_screen())
	_set_control_font_size(button_node, DEFAULT_CONTROL_FONT_SIZE)
	return button_node


func _hud_nav_button(text: String, callback: Callable) -> Button:
	var button := _button(text, Callable(self, "_on_portrait_hud_button_pressed").bind(callback))
	button.custom_minimum_size = Vector2(92, MIN_NATIVE_TOUCH_TARGET_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_set_control_font_size(button, 12)
	button.tooltip_text = "Open the run menu." if text == "Menu" else "Open settings."
	FoundationScreenBuilderScript.configure_portrait_hud_button(button, settings.portrait_hud_pointer_guard_active())
	return button


func _style_confirmation_dialog(dialog: ConfirmationDialog, destructive: bool = false) -> void:
	ui_style.style_confirmation_dialog(dialog, destructive)


func _run_item_texture_for_asset_path(asset_path: String, item_id: String = "") -> Texture2D:
	return ui_style.texture_for_image_asset_path(ItemIconArt.path(asset_path, item_id))


func _texture_for_image_asset_path(asset_path: String) -> Texture2D:
	return ui_style.texture_for_image_asset_path(asset_path)


func _style_selected_button(button: Button) -> void:
	FoundationWidgetsScript.style_selected_button(button)


func _clear(container: Node) -> void:
	FoundationWidgetsScript.clear(container)


func _snapshot_copy_value(value: Variant) -> Variant:
	if typeof(value) == TYPE_DICTIONARY:
		return (value as Dictionary).duplicate(true)
	if typeof(value) == TYPE_ARRAY:
		return (value as Array).duplicate(true)
	return value


func _recorded_result_game(result: Dictionary) -> GameModule:
	var game_id := str(result.get("game_id", result.get("source_id", "")))
	if game_id == "slot" and not game_module_cache.has(game_id) and library != null \
			and str(library.game(game_id).get("module_path", "")) == "res://scripts/games/slot.gd":
		return null
	return _game_module_for_id(game_id)


func _round_net_feedback_delta(result: Dictionary) -> Variant:
	var game := _recorded_result_game(result)
	return game.round_net_feedback_delta(result) if game != null else null


func _round_net_feedback_lead(result: Dictionary) -> String:
	var game := _recorded_result_game(result)
	return game.round_net_feedback_lead(result) if game != null else ""


func _story_is_unwagered_game_observation(entry: Dictionary) -> bool:
	var game := _recorded_result_game(entry)
	return game != null and game.story_is_unwagered_observation(entry)


func _story_is_unmeasured_game_penalty(entry: Dictionary) -> bool:
	var game := _recorded_result_game(entry)
	return game != null and game.story_is_unmeasured_penalty(entry)
