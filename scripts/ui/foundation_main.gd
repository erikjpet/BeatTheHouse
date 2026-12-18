class_name FoundationMain
extends Control

const Autosaves := preload("res://scripts/ui/foundation/autosaves.gd")
const CityTravel := preload("res://scripts/ui/foundation/city_travel.gd")
const CoachGuidance := preload("res://scripts/ui/foundation/coach_guidance.gd")
const GameAudio := preload("res://scripts/ui/foundation/game_audio.gd")
const InputPolicy := preload("res://scripts/ui/foundation/input_policy.gd")
const InventoryUi := preload("res://scripts/ui/foundation/inventory_ui.gd")
const LoadSession := preload("res://scripts/ui/foundation/load_session.gd")
const MainMenu := preload("res://scripts/ui/foundation/main_menu.gd")
const MetaItems := preload("res://scripts/ui/foundation/meta_items.gd")
const NumbersDesk := preload("res://scripts/ui/foundation/numbers_desk.gd")
const ObjectPanel := preload("res://scripts/ui/foundation/object_panel.gd")
const PopupChoices := preload("res://scripts/ui/foundation/popup_choices.gd")
const Practice := preload("res://scripts/ui/foundation/practice.gd")
const ReportView := preload("res://scripts/ui/foundation/report_view.gd")
const RoomWorkshop := preload("res://scripts/ui/foundation/room_workshop.gd")
const RunConfiguration := preload("res://scripts/ui/foundation/run_configuration.gd")
const RunEnding := preload("res://scripts/ui/foundation/run_ending.gd")
const RunStart := preload("res://scripts/ui/foundation/run_start.gd")
const SceneOverlays := preload("res://scripts/ui/foundation/scene_overlays.gd")
const ScriptLoader := preload("res://scripts/ui/foundation/script_loader.gd")
const Settings := preload("res://scripts/ui/foundation/settings.gd")
const StatusHud := preload("res://scripts/ui/foundation/status_hud.gd")
const TravelArrival := preload("res://scripts/ui/foundation/travel_arrival.gd")
const TravelTransition := preload("res://scripts/ui/foundation/travel_transition.gd")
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
const CharacterAppearanceSnapshotScript := preload("res://scripts/ui/character_appearance_snapshot.gd")

const ScenarioSemanticViewModelScript := preload("res://scripts/ui/scenario_semantic_view_model.gd")
const PlayerTextScript := preload("res://scripts/ui/player_text.gd")
const SupportDiagnosticsScript := preload("res://scripts/ui/support_diagnostics.gd")
const BuildIdentityScript := preload("res://scripts/core/build_identity.gd")
const CharacterOfferModelScript := preload("res://scripts/core/character_offer_model.gd")

const DEFAULT_SEED := "FOUNDATION-UI-SEED"
const AUTOSAVE_SLOT := "foundation_ui_autosave"
const TERMINAL_RESUME_CHECKPOINT_FLAG := "terminal_resume_checkpoint_saved"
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
const GAME_CLOCK_REAL_SECONDS_PER_GAME_HOUR := RunState.REAL_SECONDS_PER_GAME_HOUR
const GAME_CLOCK_MINUTES_PER_REAL_SECOND := 60.0 / GAME_CLOCK_REAL_SECONDS_PER_GAME_HOUR
const WEB_STORED_GRAND_CASINO_RUNTIME_INTERVAL_MSEC := 1500
const TRAVEL_CLOCK_MINUTES_PER_BLOCK := 6
const WALK_CLOCK_MINUTES_PER_BLOCK := 10
const TALK_IGNORE_HEAT_DELTA := 5
const CLOSING_TIME_DIALOGUE_ID := "venue_closing_notice"
const CLOSING_TIME_TALK_EVENT_ID := "dialogue:venue_closing_notice"
const CLOSING_TIME_TALK_CHOICE_ID := "head_out"
const TUTORIAL_HOST_DIALOGUE_ID := "tutorial_host_guidance"
const NORMAL_GRAND_HOST_DIALOGUE_ID := "normal_grand_host_greeting"
const NORMAL_GRAND_HOST_TALK_EVENT_ID := "dialogue:normal_grand_host_greeting"
const NORMAL_GRAND_HOST_SOURCE := "grand_casino_entry"
const NORMAL_GRAND_HOST_SOURCE_OBJECT_ID := "casino_fixture:host_desk"
const TUTORIAL_LINDA_BUY_CHIPS_REMINDER_NODE := "buy_chips_reminder"
const TUTORIAL_LINDA_CLAIM_CARD_REMINDER_NODE := "claim_card_reminder"
const TUTORIAL_LINDA_COLLECT_CARD_REMINDER_NODE := "collect_card_reminder"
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
const TutorialFlowScript := preload("res://scripts/core/tutorial_flow.gd")
const MetaCollectionServiceScript := preload("res://scripts/core/meta_collection_service.gd")
const CollectionDropServiceScript := preload("res://scripts/core/collection_drop_service.gd")
const ModalFocusScopeScript := preload("res://scripts/ui/modal_focus_scope.gd")
const FoundationWidgetsScript := preload("res://scripts/ui/foundation_widgets.gd")
const UIArtScript := preload("res://scripts/ui/ui_art.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")
const MobileViewportPolicyScript := preload("res://scripts/ui/mobile_viewport_policy.gd")
const AttributeBadgeRowScript := preload("res://scripts/ui/attribute_badge_row.gd")
const MainMenuRoomScript := preload("res://scripts/ui/main_menu_room.gd")
const FoundationScreenBuilderScript := preload("res://scripts/ui/foundation_screen_builder.gd")
const PERF_TELEMETRY_OVERLAY_PATH := "res://scripts/ui/perf_telemetry_overlay.gd"
const NullPerfSinkScript := preload("res://scripts/ui/null_perf_sink.gd")
const SealedActionHostScript := preload("res://scripts/ui/sealed_action_host.gd")
const RunActionServiceScript := preload("res://scripts/core/run_action_service.gd")
const AttributeBadgesScript := preload("res://scripts/core/attribute_badges.gd")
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
var run_inventory_context_container_id: String = ""
var selected_run_inventory_item_id: String = ""
var selected_run_inventory_item_source: String = ""
var travel_presentation_active := false
var travel_presentation_journey_id := ""
var travel_cinematic_overlay: Control
var _pending_player_map_travel: Dictionary = {}
var _player_map_travel_thread: Thread
var _player_map_travel_staged := false
var _exit_after_staged_map_travel := false
var _player_map_travel_completion: Callable
var travel_destination_preparation: Dictionary = {}
var travel_destination_reuse_on_refresh := false
var travel_transition_active := false
var travel_transition_target_id: String = ""
var travel_transition_target_label: String = ""
var travel_transition_force_web_runtime_for_test := false
var game_surface_auto_resolving := false
var foreground_game_action_runtime_quiet_pending := false
var _web_blackjack_presentation_work_frame := -1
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
var room_publication_generation := 0
var room_publication_checked_generation := 0
var room_recovery_generation := 0
var room_recovery_identity := ""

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
var _player_start_finished := Callable()
var _player_start_presentation_stage := -1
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
var selected_meta_item_key := ""
var meta_trade_selected_instance_ids: Array = []
var run_journal_overlay: Control
var run_journal_panel: PanelContainer
var run_journal_scroll: ScrollContainer
var run_journal_list: VBoxContainer
var travel_transition_overlay: Control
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
var modal_focus_scope: RefCounted = ModalFocusScopeScript.new()
var wager_confirmation_controller
var selected_world_map_node_id: String = ""
var crew_room_recovery_button: Button
var room_recovery_map_button: Button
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

var autosaves: Autosaves = Autosaves.new(self)
var city_travel: CityTravel = CityTravel.new(self)
var coach_guidance: CoachGuidance = CoachGuidance.new(self)
var game_audio: GameAudio = GameAudio.new(self)
var input_policy: InputPolicy = InputPolicy.new(self)
var inventory_ui: InventoryUi = InventoryUi.new(self)
var load_session: LoadSession = LoadSession.new(self)
var main_menu: MainMenu = MainMenu.new(self)
var meta_items: MetaItems = MetaItems.new(self)
var numbers_desk: NumbersDesk = NumbersDesk.new(self)
var object_panel: ObjectPanel = ObjectPanel.new(self)
var popup_choices: PopupChoices = PopupChoices.new(self)
var practice: Practice = Practice.new(self)
var report_view: ReportView = ReportView.new(self)
var room_workshop: RoomWorkshop = RoomWorkshop.new(self)
var run_configuration: RunConfiguration = RunConfiguration.new(self)
var run_ending: RunEnding = RunEnding.new(self)
var run_start: RunStart = RunStart.new(self)
var scene_overlays: SceneOverlays = SceneOverlays.new(self)
var script_loader: ScriptLoader = ScriptLoader.new(self)
var settings: Settings = Settings.new(self)
var status_hud: StatusHud = StatusHud.new(self)
var travel_arrival: TravelArrival = TravelArrival.new(self)
var travel_transition: TravelTransition = TravelTransition.new(self)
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
	meta_items.initialize_profile_inventory()
	_mark_boot_event("profile_inventory_ready")
	collection_drop_service = CollectionDropServiceScript.new()
	_mark_boot_event("meta_collection_deferred")
	run_start.initialize_foundation()
	_mark_boot_event("foundation_ready")
	if run_start.uses_web_startup_bundle():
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
		run_start.advance_player_start_room()
		return
	if _player_start_presentation_stage >= 0:
		run_start.advance_player_start_presentation()
		return
	if _player_map_travel_thread != null:
		travel_arrival.finish_player_map_travel()
		return
	if _player_map_travel_staged:
		return
	_poll_abandoned_cabinet_art()
	if not _pending_cabinet_open.is_empty():
		_advance_cabinet_open()
		return
	script_loader.poll_script_prewarm_worker()
	if _pending_player_start.is_valid():
		run_start.advance_player_start()
		return
	if not _pending_player_map_travel.is_empty():
		city_travel.advance_player_map_travel()
		return
	_advance_game_coach_refresh_after_draw()
	input_policy.sync_simulation_pause_owners()
	if _crt_entry_wait_run != null:
		practice.advance_crt_entry_save()
		return
	# Canvases schedule their own idle redraws.
	if not _event_response_transaction.is_empty() or not _rourke_resolution.is_empty():
		return
	travel_transition.advance_travel_destination_preparation()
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
	run_ending.advance_terminal_game_result_presentation()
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
				autosaves.save_run("Ticket machine saved.")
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
		inventory_ui.request_crystal_ball_refresh()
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
		autosaves.save_run("Venue situation changed.")
		_refresh_run_boundary()
		room_refresh_needed = true
	if _crew_hourly_room_boundary_ready() and run_state.crew_package_solicitation_available():
		var before_attempt := int(run_state.narrative_flags.get("crew_package_last_attempt_hour", -1))
		var queued := run_state.enqueue_triggered_event("crew_favor_delivery", "crew_hourly", {}, _triggered_entry_overrides(library.event("crew_favor_delivery")))
		if before_attempt != int(run_state.narrative_flags.get("crew_package_last_attempt_hour", -1)):
			autosaves.save_run("Crew request timing saved.")
		if queued:
			_refresh_run_boundary()
			room_refresh_needed = true
	if bool(clock_result.get("delivery_resolved", false)):
		_show_message(str(run_state.active_delivery_run.get("receipt", {}).get("failure_message", "The delivery window closed before the handoff.")))
		autosaves.save_run("Delivery deadline saved.")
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
			autosaves.cancel_web_manual_save_wait()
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
	var saved := autosaves.write_foundation_run_save("Saving to Resume Slot...", true) if _web_manual_save_writing \
		else autosaves.save_run("Autosaved before backgrounding.", true)
	if saved and OS.has_feature("web"):
		if _web_save_durability_bridge == null:
			_web_save_durability_bridge = WebSaveDurabilityBridgeScript.new()
		if not _web_save_durability_bridge.request_lifecycle_sync():
			autosaves.record_autosave_failure(ERR_UNAVAILABLE, "browser_sync_request_failed", autosave_dirty_generation)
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
	travel_transition.cancel_travel_presentation()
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
	return run_start.begin_foundation_run(seed_text, challenge_config, include_meta_home_modifiers, false)


func start_daily_challenge_run(player_request: bool = false) -> bool:
	return main_menu.request_new_run_start(run_start.start_daily_challenge_run_confirmed.bind(player_request))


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
		autosaves.save_run("Autosaved recovered wager.")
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
	autosaves.save_run("Duel autosaved.")
	if game_surface_canvas != null:
		game_surface_canvas.call_deferred("grab_focus")
	_refresh()


func back_to_environment() -> void:
	if not terminal_game_result_presentation.is_empty():
		return
	_drain_rourke_resolution()
	if not pending_slot_auto_wager_context.is_empty():
		cancel_pending_wager_confirmation()
	if run_ending.resolve_pending_all_in_terminal_result():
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
		inventory_ui.focus_post_purchase_affinity(pending_post_purchase_affinity_result)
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
	if travel_transition.travel_destination_preparation_is_current() and not bool(travel_destination_preparation.get("ready", false)):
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
	if _room_recovery_map_has_route() and city_travel.open_world_map(true, true):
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
			autosaves.save_run("Autosaved.")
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
		autosaves.save_run("Autosaved.")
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
				run_ending.record_profile_run_result_once(transaction["terminal_profile_result"])
			transaction["step"] = 7
		7:
			if bool(transaction.get("terminal_presentation_pending", false)):
				if terminal_game_result_presentation.is_empty():
					run_ending.present_terminal_run_screen()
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
	inventory_ui.request_crystal_ball_refresh()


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
			run_ending.evaluate_run_terminal_state()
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
				autosaves.save_run("Autosaved.")
			else:
				autosaves.prepare_foundation_run_save()
				autosaves.queue_environment_runtime_autosave()
		else:
			autosaves.queue_environment_runtime_autosave()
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
		run_ending.evaluate_run_terminal_state()
	if bool(command.get("attention", false)) or bool(result.get("slot_pending_feature", false)):
		last_environment_runtime_result = _environment_runtime_result_receipt(result)
	autosaves.queue_environment_runtime_autosave()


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
	inventory_ui.request_crystal_ball_refresh()
	run_ending.evaluate_run_terminal_state()
	_prepare_room_presentation_at_boundary()
	_refresh_world_header()
	if status_label != null:
		status_label.text = status_hud.hud_status_text()
	if objective_label != null:
		objective_label.text = status_hud.objective_hud_text()
	if save_status_label != null:
		save_status_label.text = status_hud.save_status_text()
	_style_hud_for_recent_consequence()
	report_view.refresh_environment_result_feedback()
	run_ending.render_run_report()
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
	return city_travel.select_travel_option(target_id)


func confirm_selected_travel(require_immediate_result: bool = false, prepared_lifecycle_rollback: Dictionary = {}) -> bool:
	return city_travel.confirm_selected_travel(require_immediate_result, prepared_lifecycle_rollback)


func wait_out_police_sweep() -> bool:
	return city_travel.wait_out_police_sweep()


func open_world_map(force_closing_allowed: bool = false, emergency_room_recovery: bool = false) -> bool:
	return city_travel.open_world_map(force_closing_allowed, emergency_room_recovery)


func close_world_map() -> void:
	city_travel.close_world_map()


func _focus_world_map_entry() -> void:
	if not input_policy.world_map_overlay_is_visible():
		return
	scene_overlays.ensure_world_map_overlay_controller()
	world_map_overlay_controller.focus_first_available(world_map_close_button)
	city_travel.refresh_world_map_focus_scope()


func _restore_world_map_focus() -> void:
	if is_instance_valid(world_map_previous_focus_owner) and world_map_previous_focus_owner.is_visible_in_tree():
		world_map_previous_focus_owner.grab_focus()
	world_map_previous_focus_owner = null


func _hide_world_map_overlay() -> void:
	city_travel.hide_world_map_overlay()


func _clear_world_map_selection(refresh_overlay: bool = true) -> void:
	scene_overlays.ensure_world_map_overlay_controller()
	world_map_overlay_controller.clear_selection()
	scene_overlays.sync_world_map_overlay_controller_to_host()
	if refresh_overlay:
		city_travel.refresh_world_map_overlay()


func select_world_map_node(node_id: String) -> bool:
	return city_travel.select_world_map_node(node_id)


func _queue_player_map_travel() -> void:
	city_travel.queue_player_map_travel()


func confirm_world_map_travel() -> Dictionary:
	return city_travel.confirm_world_map_travel(false)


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
	var inventory_before := inventory_ui.run_inventory_id_set()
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
	inventory_ui.show_item_found_popups(result, inventory_before)
	report_view.start_conclusion_animation(result, popup_rect)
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
	autosaves.save_run("Autosaved.")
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
		inventory_ui.hide_run_inventory_popup()
		inventory_ui.hide_run_journal_popup()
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
	inventory_ui.hide_run_inventory_popup()
	inventory_ui.hide_run_journal_popup()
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
	autosaves.queue_save("Conversation closed.", 1)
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
		autosaves.save_run("Autosaved.")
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
	var current_archetype := city_travel.current_environment_archetype()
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
		city_travel.invalidate_travel_view_cache()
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
		city_travel.invalidate_travel_view_cache()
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
	city_travel.invalidate_travel_view_cache()
	return false


func _apply_closing_time_clock_boundary() -> bool:
	if run_state == null or library == null or run_state.current_environment.is_empty():
		return false
	if dev_game_test_mode and CrapsGame.is_table_practice(run_state.current_environment):
		return false
	var open_status := _environment_open_status(city_travel.current_environment_archetype())
	var closing_matches_current := input_policy.closing_time_state_matches_current_environment()
	if bool(open_status.get("open", true)):
		if closing_matches_current:
			run_state.clear_closing_time_state()
			city_travel.invalidate_travel_view_cache()
			autosaves.save_run("Reopening time autosaved.")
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
	city_travel.invalidate_travel_view_cache()
	autosaves.save_run("Closing time autosaved.")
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
	autosaves.save_run("Autosaved.")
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
	autosaves.save_run("Autosaved.")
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
			var travel_result := travel_arrival.travel_to_with_lifecycle_snapshot(str(choice.get("id", "")), str(choice.get("label", choice.get("id", ""))), choice, true, rollback)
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
		autosaves.save_run("Autosaved.")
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
	var result := report_view.recent_result_readonly()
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
	autosaves.save_run("Autosaved.")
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
	autosaves.save_run("Autosaved.")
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
	var inventory_before := inventory_ui.run_inventory_id_set()
	var result := event_module.resolve(run_state, event_environment, choice_id)
	inventory_ui.show_item_found_popups(result, inventory_before)
	report_view.start_conclusion_animation(result, _talk_dock_panel_rect())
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
	autosaves.save_run("Autosaved.")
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
		autosaves.save_run("Silas exchange saved.")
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
	var inventory_before := inventory_ui.run_inventory_id_set()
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
	inventory_ui.show_item_found_popups(result, inventory_before)
	report_view.start_conclusion_animation(result, _talk_dock_panel_rect())
	var context: Dictionary = entry.get("context", {}) if typeof(entry.get("context", {})) == TYPE_DICTIONARY else {}
	var source_event_id := str(context.get("source_event_id", "")).strip_edges()
	if not source_event_id.is_empty():
		run_state.resolve_event(source_event_id)
	run_state.complete_talk_event_resolution(str(entry.get("event_id", "")))
	_show_message(str(result.get("message", "")))
	_advance_alcohol_absorption()
	autosaves.save_run("Autosaved.")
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
	var environment_applied := meta_items.apply_meta_environment(meta_session_location_id)
	if not bool(environment_applied.get("ok", false)):
		_refresh_talk_dock()
		_refresh()
		return
	run_state.complete_talk_event_resolution(str(entry.get("event_id", "dialogue:sal_starter_offer")))
	meta_items.refresh_meta_item_interaction()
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
	autosaves.save_run("Autosaved.")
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
		var result := report_view.recent_result_readonly()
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
	return inventory_ui.select_item_offer_after_input_guard(item_id)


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
	return inventory_ui.apply_item_offer_after_input_guard(item_id)


func confirm_home_tenure_action() -> bool:
	return inventory_ui.confirm_home_tenure_action()


func confirm_home_sleep_action() -> bool:
	return inventory_ui.confirm_home_sleep_action()


func _show_place_container_popup() -> bool:
	return inventory_ui.show_place_container_popup()


func _place_home_container_from_popup(item_id: String) -> void:
	inventory_ui.place_home_container_from_popup(item_id)


func _store_home_container_item_from_popup(container_id: String, item_id: String) -> void:
	inventory_ui.store_home_container_item_from_popup(container_id, item_id)


func _take_home_container_item_from_popup(container_id: String, item_id: String) -> void:
	inventory_ui.take_home_container_item_from_popup(container_id, item_id)


func _transfer_home_container_item_from_popup(from_container_id: String, to_container_id: String, item_id: String) -> void:
	inventory_ui.transfer_home_container_item_from_popup(from_container_id, to_container_id, item_id)


func open_run_inventory() -> void:
	inventory_ui.open_run_inventory()


func close_run_inventory() -> void:
	inventory_ui.close_run_inventory()


func open_run_journal() -> void:
	inventory_ui.open_run_journal()


func close_run_journal() -> void:
	inventory_ui.hide_run_journal_popup()
	coach_guidance.sync_coach_focus_visibility()


func use_active_item_slot() -> bool:
	return inventory_ui.use_active_item_slot()


func select_active_inventory_item(item_id: String) -> bool:
	return inventory_ui.select_active_inventory_item(item_id)


func confirm_pending_active_item_use() -> void:
	inventory_ui.confirm_pending_active_item_use()


func cancel_pending_active_item_use() -> void:
	pending_active_item_id = ""
	popup_choices.hide_event_choice_popup()
	_show_message("Active item canceled.")
	_refresh()


func _use_global_active_item(item_id: String, detail: Dictionary) -> bool:
	return inventory_ui.use_global_active_item(item_id, detail)


func talk_to_shopkeeper() -> bool:
	if not _shopkeeper_available():
		_show_message("No merchant is working here.")
		_refresh()
		return false
	return inventory_ui.open_shopkeeper_sale_page()


func open_shopkeeper_sale_page() -> bool:
	return inventory_ui.open_shopkeeper_sale_page()


func sell_inventory_item(item_id: String) -> bool:
	return inventory_ui.sell_inventory_item(item_id)


func repair_inventory_item(item_id: String) -> bool:
	return inventory_ui.repair_inventory_item(item_id)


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
	var inventory_before := inventory_ui.run_inventory_id_set()
	var resolved := run_action_service.use_hook("service", service_id)
	if not bool(resolved.get("ok", false)):
		_show_message(str(resolved.get("message", "This service is only informational right now.")))
		_refresh()
		return false
	var result: Dictionary = resolved.get("result", {})
	inventory_ui.show_item_found_popups(result, inventory_before)
	game_audio.play_result_environment_audio_cue(result)
	game_audio.play_result_drink_audio_cue(result)
	last_hook_result = result.duplicate(true)
	_clear_selected_service_hook()
	_set_current_screen(SCREEN_RESULT)
	_show_message(str(result.get("message", "")))
	_advance_alcohol_absorption()
	autosaves.save_run("Autosaved.")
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
	report_view.start_conclusion_animation(result, report_view.conclusion_animation_source_rect("lender:%s" % lender_id))
	_clear_selected_lender_hook()
	_set_current_screen(SCREEN_RESULT)
	_show_message(str(result.get("message", "")))
	_advance_alcohol_absorption()
	autosaves.save_run("Autosaved.")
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
	autosaves.save_run("Autosaved.")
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
	inventory_ui.open_run_inventory_popup("pawn_counter", lender_id)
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
	report_view.start_conclusion_animation(result, report_view.conclusion_animation_source_rect("lender:%s" % lender_id))
	_show_message(str(result.get("message", "Pawn ticket opened.")))
	_advance_alcohol_absorption()
	autosaves.save_run("Autosaved.")
	if _apply_post_action_environment_interrupt("lender"):
		if _run_inventory_popup_is_visible():
			inventory_ui.render_run_inventory_popup_contents()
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
	autosaves.save_run("Autosaved.")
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
	autosaves.save_run("Autosaved.")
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
	return autosaves.save_run(status_text, force)


func _prepare_foundation_run_save() -> void:
	autosaves.prepare_foundation_run_save()


func _flush_pending_autosave_if_ready() -> void:
	autosaves.flush_if_ready()


func _defer_web_blackjack_autosave_for_presentation(frame: int) -> bool:
	return autosaves.defer_web_blackjack_autosave_for_presentation(frame)


func _queue_pending_autosave(status_text: String, defer_frames: int, debounce_override_msec: int = -1, max_defer_override_msec: int = -1) -> void:
	autosaves.queue_save(status_text, defer_frames, debounce_override_msec, max_defer_override_msec)


func load_foundation_run() -> bool:
	return load_session.load_foundation_run_from_slot(true)


func _load_foundation_run_from_slot(return_to_start_on_missing: bool, player_request: bool = false) -> bool:
	return load_session.load_foundation_run_from_slot(return_to_start_on_missing, player_request)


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
	if not load_session.finish_staged_continue():
		return
	if service == save_service and slot_id == autosave_slot_id and current_screen == SCREEN_START:
		load_session.apply_loaded_foundation_run(loaded, return_to_start_on_missing, true)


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
	if load_session.finish_staged_continue():
		run_state = restoring_run


func open_run_menu() -> void:
	if run_menu_overlay == null or current_screen == SCREEN_START:
		return
	if game_exit_settle_active:
		_show_message("Leaving...")
		return
	if input_policy.guard_blocking_decision_or_transition():
		return
	if input_policy.world_map_overlay_is_visible() or _run_inventory_popup_is_visible() or inventory_ui.run_journal_popup_is_visible():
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
		autosaves.cancel_web_manual_save_wait()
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
		if autosaves.prepare_run_save_request("Saving to Resume Slot...", true) != OK:
			autosaves.show_manual_save_failure()
			return
		autosaves.mark_autosave_dirty()
		if not web_save:
			_desktop_manual_save_generation = autosave_dirty_generation
			_desktop_manual_save_after_frame = Engine.get_process_frames() + 1
			status_hud.refresh_run_menu()
			return
	elif not autosaves.save_run("Saved to Resume Slot.", true):
		autosaves.show_manual_save_failure()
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
				autosaves.show_manual_save_failure()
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


func _await_web_manual_save_write(saved_run: RunState, saved_slot: String, generation: int) -> Error:
	var tree := get_tree()
	while is_inside_tree():
		await tree.process_frame
		if not is_inside_tree() or run_state != saved_run or autosave_slot_id != saved_slot or autosave_dirty_generation != generation:
			return ERR_SKIP
		var error := autosaves.advance_explicit_save_write(generation)
		if error != ERR_BUSY:
			return error
	return ERR_SKIP


func load_run_from_menu() -> void:
	load_session.load_foundation_run_from_slot(false)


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
	run_ending.route_failed_run_if_needed({"message": RunState.ABANDONED_FAILURE_MESSAGE})
	_refresh()


func _travel_to(target_id: String, target_label: String, choice_data: Dictionary = {}, require_immediate_result: bool = false, prepare_for_player: bool = false) -> Dictionary:
	return travel_arrival.travel_to(target_id, target_label, choice_data, require_immediate_result, prepare_for_player)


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
	travel_arrival.complete_player_map_travel(result, source_run, candidate, finish, lifecycle_rollback, offered_ride)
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
		autosaves.save_run("Room presentation saved.")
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


func _hide_travel_transition() -> void:
	travel_transition_active = false
	travel_transition_target_id = ""
	travel_transition_target_label = ""
	if travel_transition_overlay != null:
		travel_transition_overlay.visible = false


func _refresh_after_atomic_travel(expected_run: RunState, journey_id: String, presentation_was_active: bool, expected_environment: Dictionary) -> void:
	await get_tree().process_frame
	if run_state != expected_run or not is_same(run_state.current_environment, expected_environment) \
			or str(run_state.travel_journey_receipt.get("journey_id", "")) != journey_id:
		return
	if presentation_was_active and not travel_presentation_active:
		return
	if not presentation_was_active and travel_transition_active:
		if current_screen in [SCREEN_ENVIRONMENT, SCREEN_RESULT] and current_game == null:
			travel_transition.queue_arrival_preparation(journey_id, true)
		else:
			_hide_travel_transition()
	_refresh()


func _travel_destination_preparation_ready_for_acknowledgement() -> bool:
	return not travel_transition.travel_destination_preparation_is_current() \
		or not bool(travel_destination_preparation.get("requested", false)) \
		or bool(travel_destination_preparation.get("ready", false))


func current_travel_presentation_snapshot() -> Dictionary:
	return travel_cinematic_overlay.snapshot() if is_instance_valid(travel_cinematic_overlay) else {"active": false, "phase": "idle"}


func _ensure_full_content_library_loaded() -> void:
	run_start.ensure_full_content_library_loaded()


func _queue_player_start(action: Callable) -> void:
	run_start.queue_player_start(action)


func _load_player_start_content() -> ContentLibrary:
	var prepared := ContentLibrary.new()
	prepared.load(false)
	return prepared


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


func _save_new_print_discoveries(acquired: Array) -> Array:
	return meta_items.save_new_print_discoveries(acquired)


func _record_scratch_ticket_discovery(type_id: String) -> Dictionary:
	return meta_items.record_scratch_ticket_discovery(type_id)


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
		meta_items.initialize_meta_collection()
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
	inventory_ui.request_crystal_ball_refresh()


func _crystal_ball_surface_stamp() -> Array:
	return inventory_ui.crystal_ball_surface_stamp()


func _render_crystal_ball_chip() -> void:
	inventory_ui.render_crystal_ball_chip()


func _open_crystal_ball() -> void:
	inventory_ui.open_crystal_ball()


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
		autosaves.save_run("Venue situation changed.")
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
	city_travel.invalidate_travel_view_cache()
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
	inventory_ui.request_crystal_ball_refresh()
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
		autosaves.save_run("Crew outcome resumed.")
	run_ending.evaluate_run_terminal_state()
	var scenario_transition_message := _consume_scenario_transitions()
	if not scenario_transition_message.is_empty():
		_show_message(scenario_transition_message)
		autosaves.save_run("Room presentation saved.")
	return bool(resumed_world_outcomes.get("inactive", false)) and scenario_transition_message.is_empty()


func _finish_foundation_refresh(room_prepared: bool = false) -> void:
	if travel_transition.travel_destination_preparation_is_current():
		var prepared_signature: PackedByteArray = travel_destination_preparation.get("signature", PackedByteArray())
		if not prepared_signature.is_empty() and prepared_signature != _environment_snapshot_signature():
			travel_destination_preparation["stage"] = 0
			travel_destination_preparation["ready"] = false
			travel_destination_preparation["snapshot"] = {}
			travel_destination_preparation["signature"] = PackedByteArray()
		travel_destination_preparation["requested"] = true
		return
	if travel_destination_reuse_on_refresh and travel_transition.travel_destination_preparation_matches_room() \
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
		autosaves.save_run("Returned to casino; progress kept.")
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
	inventory_ui.request_crystal_ball_refresh()
	if run_state == null or current_screen != SCREEN_GAME or current_game == null:
		_refresh()
		return
	autosaves.note_web_blackjack_presentation_work()
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	var debug_enabled := not debug_timing.is_empty()
	var debug_stage_started_usec := Time.get_ticks_usec() if debug_enabled else 0
	_invalidate_run_screen_layout()
	var world_header_context_key := _embedded_world_header_context_key()
	if not action_boundary_preflight_complete:
		run_ending.evaluate_run_terminal_state()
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
		report_view.refresh_environment_result_feedback()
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
	inventory_ui.refresh_active_item_slot()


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
	inventory_ui.refresh_active_item_slot()
	_apply_focus_layout()


func _render_prepared_environment_details() -> void:
	report_view.refresh_environment_result_feedback()
	run_ending.render_run_report()
	_render_result_panel()


func _render_prepared_environment_overlays() -> void:
	_refresh_talk_dock()
	_schedule_action_panel_refresh()
	city_travel.refresh_world_map_overlay()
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
	report_view.refresh_consequence_labels()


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
		inventory_ui.request_crystal_ball_refresh()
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
		run_report_screen.visible = terminal_report and not run_ending.victory_checkout_active() and not run_ending.loss_closeout_pending()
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
		autosaves.note_web_blackjack_presentation_work()
	if bool(result.get("ok", false)):
		if result.get("game_id") == "scratch_tickets" and result.get("action_id") == "buy_scratch_ticket":
			var new_prints := meta_items.save_new_print_discoveries(result.get("scratch_purchased_tickets", []))
			if ticket_desk != null: ticket_desk.announce_discoveries(new_prints)
		var scratch_completion: Dictionary = meta_items.record_scratch_ticket_discovery(str(result.get("scratch_discovered_type_id", "")))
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
	if run_ending.current_game_has_table_result_presentation() and bool(result.get("ok", false)):
		pending_all_in_result_terminal_check = (confirmed_all_in_wager or pending_all_in_result_terminal_check) and run_state != null and not run_state.has_liquid_run_funds() and not bool(result.get("won", false))
	elif not run_ending.current_game_has_table_result_presentation():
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
	autosaves.save_run("Autosaved.")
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
			run_ending.evaluate_run_terminal_state()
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
	autosaves.save_run("Autosaved.")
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
	return report_view.consequence_view_snapshot()


func current_run_report_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	run_ending.render_run_report()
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
		inventory_ui.request_crystal_ball_refresh()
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
	autosaves.save_run("Offer saved.")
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
		var travel := travel_arrival.travel_to_with_lifecycle_snapshot(destination_id, destination_name, choice, true, rollback, true)
		if not bool(travel.get("ok", false)):
			return _character_offer_response_error("The ride could not reach its destination safely. Nothing was spent.")
		return travel
	if bool(offer.get("crystal_reading", false)) and accept:
		inventory_ui.request_crystal_ball_refresh()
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
		autosaves.save_run("Offer saved.")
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
			return inventory_ui.select_item_offer_after_input_guard(source_id) and inventory_ui.apply_item_offer_after_input_guard(source_id)
		CONTEXT_MODE_SHOPKEEPER:
			return inventory_ui.open_shopkeeper_sale_page()
		CONTEXT_MODE_SERVICE:
			return select_service_hook(source_id) and confirm_selected_service_hook()
		CONTEXT_MODE_LENDER:
			if _lender_is_pawn_counter(source_id):
				return open_pawn_counter(source_id)
			if str(action.get("id", record.get("confirm_action_id", ""))) == "repay_lender_debt":
				return repay_lender_debt(source_id)
			return select_lender_hook(source_id) and confirm_selected_lender_hook()
		CONTEXT_MODE_TRAVEL:
			return city_travel.select_travel_option(source_id) and city_travel.confirm_selected_travel()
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
			var direct_exit_result := travel_arrival.travel_to_with_lifecycle_snapshot(str(direct_room_exit.get("id", "")), str(direct_room_exit.get("label", "Lobby")), direct_room_exit, true, caller_rollback)
			return bool(direct_exit_result.get("ok", false))
		var leave_object := _interactable_object(object_id)
		if leave_object.is_empty():
			if not _travel_choice_view_list().is_empty() and not _run_failed_without_recovery():
				selected_object_id = object_id
				focus_target_id = object_id
				current_context_mode = CONTEXT_MODE_TRAVEL
				var map_opened := city_travel.open_world_map()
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
		var map_opened := city_travel.open_world_map()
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
			if inventory_ui.select_item_offer_after_input_guard(source_id):
				return inventory_ui.apply_item_offer_after_input_guard(source_id)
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
			return inventory_ui.confirm_home_tenure_action()
		CONTEXT_MODE_HOME_CONSOLE:
			return open_practice_console()
		CONTEXT_MODE_HOME_SLEEP:
			return inventory_ui.confirm_home_sleep_action()
		CONTEXT_MODE_HOME_STORAGE:
			return inventory_ui.show_place_container_popup()
		CONTEXT_MODE_HOME_CONTAINER:
			return inventory_ui.show_home_container_popup(source_id)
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
					var direct_exit_result := travel_arrival.travel_to_with_lifecycle_snapshot(
						str(direct_room_exit.get("id", "")), str(direct_room_exit.get("label", "Lobby")),
						direct_room_exit, true, caller_rollback, from_room_input and is_inside_tree())
					return bool(direct_exit_result.get("ok", false))
				var map_opened := city_travel.open_world_map()
				if not map_opened:
					ui_recovery.restore(caller_rollback)
				return map_opened
			if city_travel.select_travel_option(source_id):
				return city_travel.confirm_selected_travel(not from_room_input, caller_rollback)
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
	autosaves.save_run("Room sequence saved.")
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
	autosaves.save_run("Scenario progress saved.")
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
	autosaves.save_run("Crew sequence saved.")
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
	autosaves.save_run("Delivery saved.")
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
	autosaves.save_run("Delivery saved.")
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
	autosaves.save_run("Autosaved.")
	_refresh()
	return true


func _inspect_casino_fixture(object_data: Dictionary) -> bool:
	var fixture_id := str(object_data.get("source_id", "")).strip_edges()
	if fixture_id == "cage":
		var caller_rollback := ui_recovery.capture()
		if run_state != null and str(run_state.current_environment.get("archetype_id", "")) == RunState.GRAND_CASINO_ARCHETYPE_ID:
			var cage_choice := city_travel.route_choice(RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID)
			if not cage_choice.is_empty() and city_travel.select_travel_option(RunState.GRAND_CASINO_CAGE_ARCHETYPE_ID):
				var cage_travel := travel_arrival.travel_to_with_lifecycle_snapshot(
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
	autosaves.queue_save("Autosaved.", 1)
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
		autosaves.save_run("Autosaved.")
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
		autosaves.save_run("Autosaved.")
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
		autosaves.save_run("Autosaved.")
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
		autosaves.save_run("Autosaved.")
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
		autosaves.save_run("Autosaved.")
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
		autosaves.save_run("Autosaved.")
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
	inventory_ui.request_crystal_ball_refresh()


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
		return city_travel.open_world_map()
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
			meta_items.buy_meta_home_upgrade()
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
			meta_items.open_meta_sal_shelf(int(source_id))
			return true
		CONTEXT_MODE_META_SAL_TALK:
			if sell_requested:
				open_meta_sell_counter()
				return true
			return _talk_to_sal()
		CONTEXT_MODE_TRAVEL:
			return city_travel.open_world_map()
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


func _finish_conclusion_animation() -> void:
	report_view.finish_conclusion_animation()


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
			autosaves.queue_environment_runtime_autosave()


func _on_bar_pool_round_requested(key: String, phase: String) -> void:
	var invite_id := BarPoolNight.invite_event_id(key) if phase == "open" else ""
	if current_screen != SCREEN_ENVIRONMENT or input_policy.modal_contract_blocks_player_input(invite_id):
		return
	if BarPoolNight.enter_round(run_state, key, phase):
		if not invite_id.is_empty() and run_state.dismiss_talk_event_without_effect(invite_id):
			_refresh_talk_dock()
		environment_canvas.set_pool_night(BarPoolNight.view(run_state))
		if not dev_game_test_mode:
			autosaves.queue_environment_runtime_autosave()


func _on_bar_pool_bid_requested(key: String, action: String, quote: int) -> void:
	if current_screen != SCREEN_ENVIRONMENT or input_policy.modal_contract_blocks_player_input():
		return
	if BarPoolNight.Wager.negotiate(run_state, key, action, quote):
		environment_canvas.set_pool_night(BarPoolNight.table_view(run_state))
		if action == "accept":
			call_deferred("_refresh")
		if not dev_game_test_mode:
			autosaves.queue_environment_runtime_autosave()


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
		autosaves.queue_environment_runtime_autosave()


func _on_bar_bottles_dropped(count: int) -> void:
	if run_state == null or _is_meta_session() or run_state.is_terminal():
		return
	if run_state.current_environment.get("archetype_id") != "bar" or input_policy.modal_contract_blocks_player_input():
		return
	if run_state.record_bar_bottle_drops(count) <= 0:
		return
	if not dev_game_test_mode:
		autosaves.queue_environment_runtime_autosave()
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
	if travel_transition.travel_destination_preparation_matches_room():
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
	var recent_result := report_view.recent_result_snapshot()
	var archetype := city_travel.current_environment_archetype()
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
		"world_map": city_travel.world_map_snapshot() if world_map_visible else {},
		"event_options": _eligible_event_option_view_list(),
		"selected_event_id": selected_event_id,
		"selected_event_choice_id": selected_event_choice_id,
		"selected_event_label": selected_event_label,
		"selected_event_choice_label": selected_event_choice_label,
		"item_offers": _item_offer_view_list(),
		"inventory_items": inventory_ui.inventory_item_view_list(),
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
		"outcome_object_id": report_view.outcome_object_id(recent_result),
		"outcome_message": report_view.outcome_message(recent_result),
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


func _run_report_outcome_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	run_ending.render_run_report()
	return JsonCoerceScript._copy_dict(run_report_model.get("outcome", {}))


func _refresh_environment_result_feedback() -> void:
	report_view.refresh_environment_result_feedback()


func _item_id_list_label(items: Array) -> String:
	return report_view.item_id_list_label(items)


func _travel_id_list_label(items: Array) -> String:
	return report_view.travel_id_list_label(items)


func _story_entry_label(entry: Dictionary) -> String:
	return report_view.story_entry_label(entry)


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
	var result := report_view.recent_result_readonly()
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
		return load_session.load_foundation_run_from_slot(true, true)
	if _has_foundation_save():
		return load_session.load_foundation_run_from_slot(true, player_request)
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
	if bool(meta_items.enter_meta_location(META_LOCATION_HOME).get("ok", false)):
		open_meta_container()


func open_meta_home() -> void:
	meta_items.enter_meta_location(META_LOCATION_HOME)


func _enter_meta_location(location_id: String, tutorial_handoff: bool = false) -> Dictionary:
	return meta_items.enter_meta_location(location_id, tutorial_handoff)


func _is_meta_session() -> bool:
	return meta_session_active and run_state != null and bool(run_state.narrative_flags.get("_meta_home_session", false))


func _meta_pawn_location_id() -> String:
	meta_items.ensure_meta_session_controller()
	return meta_session_controller.pawn_location_id()


func _apply_meta_environment(location_id: String) -> Dictionary:
	return meta_items.apply_meta_environment(location_id)


func _meta_interactable_object_view_list() -> Array:
	meta_items.ensure_meta_session_controller()
	return meta_session_controller.interactable_object_view_list(meta_session_location_id, run_state, hover_target_id, focus_target_id, selected_object_id)


func open_meta_container(container_id: String = "") -> void:
	coach_guidance.record_tutorial_action_if_authored("open_meta_container")
	if coach_overlay != null and coach_overlay.notify_action("open_meta_container"):
		coach_guidance.consume_recorded_tutorial_action("open_meta_container")
	meta_items.open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_CONTAINER, selected_meta_item_key, container_id)


func open_meta_bag(instance_id: int) -> void:
	var selected_key := "meta:bag:%d" % instance_id if instance_id > 0 else ""
	meta_items.open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_BAGS, selected_key)


func buy_meta_home_upgrade() -> void:
	meta_items.buy_meta_home_upgrade()


func open_meta_trade_up() -> void:
	meta_trade_selected_instance_ids.clear()
	meta_items.open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_TRADE)


func open_meta_sal_shelf(slot_index: int) -> void:
	meta_items.open_meta_sal_shelf(slot_index)


func _show_meta_sal_purchase_confirm(slot_index: int) -> void:
	meta_items.show_meta_sal_purchase_confirm(slot_index)


func _confirm_meta_sal_purchase(token: String) -> void:
	meta_items.confirm_meta_sal_purchase(token)


func open_meta_sell_counter() -> void:
	if _sal_starter_offer_is_pending():
		_resume_sal_starter_offer()
		return
	meta_items.open_meta_item_interaction(MetaItemInteractionViewModelScript.MODE_SALE)


func _refresh_meta_item_interaction() -> void:
	meta_items.refresh_meta_item_interaction()


func close_meta_item_interaction() -> void:
	meta_items.close_meta_item_interaction()


func _on_meta_item_selection_changed(selection_key: String) -> void:
	selected_meta_item_key = selection_key.strip_edges()


func _on_meta_item_action_requested(action_id: String, payload: Dictionary) -> void:
	meta_items.on_meta_item_action_requested(action_id, payload)


func _open_selected_meta_bag(instance_id: int) -> void:
	meta_items.open_selected_meta_bag(instance_id)


func _close_bag_open_reel() -> void:
	if bag_open_reel != null:
		bag_open_reel.close()


func _confirm_meta_trade_up(token: String) -> void:
	meta_items.confirm_meta_trade_up(token)


func _confirm_meta_sale(token: String) -> void:
	meta_items.confirm_meta_sale(token)


func open_career_stats_screen() -> void:
	meta_items.open_career_stats_screen()


func close_career_stats_screen() -> void:
	meta_items.close_career_stats_screen()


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
	run_start.ensure_full_content_library_loaded()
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
	meta_items.ensure_meta_session_controller()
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
	return run_state.recovery_pressure_status(false, run_ending.has_deferred_bankroll_zero_failure())


func _evaluate_run_terminal_state(force: bool = false) -> Dictionary:
	return run_ending.evaluate_run_terminal_state(force)


func _enter_tutorial_meta_home_handoff() -> void:
	run_ending.enter_tutorial_meta_home_handoff()


func claim_victory_collection_bag(marker_id: String) -> void:
	run_ending.claim_victory_collection_bag(marker_id)


func _persist_victory_bag_claim(marker_id: String, recover_only: bool = false) -> Dictionary:
	return run_ending.persist_victory_bag_claim(marker_id, recover_only)


func claim_victory_container_item(item_id: String) -> void:
	run_ending.claim_victory_container_item(item_id)


func _persist_victory_container_claim(item_id: String, recover_only: bool = false) -> Dictionary:
	return run_ending.persist_victory_container_claim(item_id, recover_only)


func _terminal_persistence_receipt() -> String:
	return run_ending.terminal_persistence_receipt()


func _terminal_reward_selection_pending() -> bool:
	if _crt_practice_active() or dev_game_test_mode:
		return false
	return run_ending.victory_keepsake_unclaimed(run_state)


func _record_profile_run_result_once(terminal_result: Dictionary = {}) -> void:
	run_ending.record_profile_run_result_once(terminal_result)


func _pressure_status_text(pressure: Dictionary) -> String:
	return TerminalConsequenceViewModelScript.pressure_status_text(pressure)


func _run_failed_without_recovery() -> bool:
	if run_state == null:
		return false
	var pressure := _run_pressure_view()
	return bool(pressure.get("failed", false)) and not bool(pressure.get("recovery_available", false))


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


func _on_run_inventory_screen_item_selected(item_id: String, source: String) -> void:
	selected_run_inventory_item_id = item_id.strip_edges()
	selected_run_inventory_item_source = source.strip_edges()
	if selected_run_inventory_item_source.is_empty():
		selected_run_inventory_item_source = "carried"


func _hide_run_inventory_popup() -> void:
	inventory_ui.hide_run_inventory_popup()


func _run_inventory_popup_is_visible() -> bool:
	return run_inventory_screen != null and run_inventory_screen.is_open()


func _on_run_journal_card_focus_changed(card: PanelContainer, border: Color, focused: bool) -> void:
	inventory_ui.on_run_journal_card_focus_changed(card, border, focused)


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
	inventory_ui.hide_run_journal_popup()


func _held_container_item_options() -> Array:
	return inventory_ui.held_container_item_options()


func _home_container_contents_summary(container: Dictionary) -> String:
	return inventory_ui.home_container_contents_summary(container)


func _refresh_active_item_slot() -> void:
	inventory_ui.refresh_active_item_slot()


func _shopkeeper_available() -> bool:
	_refresh_run_action_service()
	return run_action_service.shopkeeper_available()


func _shopkeeper_should_draw() -> bool:
	return inventory_ui.shopkeeper_should_draw()


func _object_fixture_declared(object_id: String) -> bool:
	return inventory_ui.object_fixture_declared(object_id)


func _shopkeeper_label() -> String:
	_refresh_run_action_service()
	return run_action_service.shopkeeper_label()


func _shop_description() -> String:
	_refresh_run_action_service()
	return run_action_service.shop_description()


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
	city_travel.refresh_world_map_detail(quoted_choice)
	var popup_size: Vector2 = world_map_detail_popup.fit_to_map(world_map_holder.size)
	world_map_nodes_layer.set_callout_height(popup_size.y, false)
	var snapshot := city_travel.world_map_snapshot()
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	if revision != _world_map_selection_revision or not input_policy.world_map_overlay_is_visible():
		return
	city_travel.refresh_world_map_overlay(quoted_choice, snapshot)
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	if revision != _world_map_selection_revision or not input_policy.world_map_overlay_is_visible():
		return
	_world_map_detail_pending = false
	city_travel.position_world_map_detail_popup(world_map_layout_snapshot)


func _refresh_world_map_overlay(quoted_choice: Dictionary = {}, prepared_snapshot: Dictionary = {}) -> void:
	city_travel.refresh_world_map_overlay(quoted_choice, prepared_snapshot)


func _on_world_map_canvas_layout_changed() -> void:
	if world_map_overlay == null or not world_map_overlay.visible:
		return
	city_travel.request_world_map_button_relayout()


func _refresh_world_map_overlay_after_layout() -> void:
	city_travel.refresh_world_map_overlay_after_layout()


func _on_world_map_holder_gui_input(event: InputEvent) -> void:
	city_travel.on_world_map_holder_gui_input(event)


func _world_map_travel_method_kind(choice: Dictionary) -> String:
	return city_travel.world_map_travel_method_kind(choice)


func _meta_travel_target_ids() -> Array:
	meta_items.ensure_meta_session_controller()
	return meta_session_controller.travel_target_ids(meta_session_location_id)


func _meta_travel_choice(target_id: String) -> Dictionary:
	meta_items.ensure_meta_session_controller()
	return meta_session_controller.travel_choice(target_id, meta_session_location_id)


func _meta_world_map_snapshot() -> Dictionary:
	meta_items.ensure_meta_session_controller()
	return meta_session_controller.world_map_snapshot(meta_session_location_id, selected_world_map_node_id)


func _meta_archetype_id_for_location(node_id: String) -> String:
	meta_items.ensure_meta_session_controller()
	return meta_session_controller.archetype_id_for_location(node_id)


func _enriched_world_map_snapshot(snapshot: Dictionary) -> Dictionary:
	return FoundationTravelViewModelScript.enriched_world_map_snapshot(self, snapshot)


func _world_map_node_should_render(node: Dictionary, is_current: bool, is_available_target: bool) -> bool:
	return FoundationTravelViewModelScript.world_map_node_should_render(self, node, is_current, is_available_target)


func _world_route_for_target(target_id: String) -> Dictionary:
	return FoundationTravelViewModelScript.world_route_for_target(self, target_id)


func _travel_choice_view_list() -> Array:
	return FoundationTravelViewModelScript.travel_choice_view_list(self)


func _travel_choice(target_id: String, known_target_ids: Array = []) -> Dictionary:
	return city_travel.route_choice(target_id, known_target_ids)


func _travel_target_ids() -> Array:
	return FoundationTravelViewModelScript.travel_target_ids(self)


func _travel_base_cache_key() -> String:
	return FoundationTravelViewModelScript.travel_base_cache_key(self)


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
