class_name FoundationMain
extends Control

const Autosaves := preload("res://scripts/ui/foundation/autosaves.gd")
const CabinetEntry := preload("res://scripts/ui/foundation/cabinet_entry.gd")
const CityTravel := preload("res://scripts/ui/foundation/city_travel.gd")
const CoachGuidance := preload("res://scripts/ui/foundation/coach_guidance.gd")
const Conversations := preload("res://scripts/ui/foundation/conversations.gd")
const Events := preload("res://scripts/ui/foundation/events.gd")
const GameAudio := preload("res://scripts/ui/foundation/game_audio.gd")
const InputPolicy := preload("res://scripts/ui/foundation/input_policy.gd")
const InventoryUi := preload("res://scripts/ui/foundation/inventory_ui.gd")
const LoadSession := preload("res://scripts/ui/foundation/load_session.gd")
const MainMenu := preload("res://scripts/ui/foundation/main_menu.gd")
const MetaItems := preload("res://scripts/ui/foundation/meta_items.gd")
const NumbersDesk := preload("res://scripts/ui/foundation/numbers_desk.gd")
const ObjectPanel := preload("res://scripts/ui/foundation/object_panel.gd")
const Offers := preload("res://scripts/ui/foundation/offers.gd")
const PopupChoices := preload("res://scripts/ui/foundation/popup_choices.gd")
const Practice := preload("res://scripts/ui/foundation/practice.gd")
const ReportView := preload("res://scripts/ui/foundation/report_view.gd")
const RoomCatalog := preload("res://scripts/ui/foundation/room_catalog.gd")
const RoomInteraction := preload("res://scripts/ui/foundation/room_interaction.gd")
const RoomRuntime := preload("res://scripts/ui/foundation/room_runtime.gd")
const RoomWorkshop := preload("res://scripts/ui/foundation/room_workshop.gd")
const RunConfiguration := preload("res://scripts/ui/foundation/run_configuration.gd")
const RunEnding := preload("res://scripts/ui/foundation/run_ending.gd")
const RunStart := preload("res://scripts/ui/foundation/run_start.gd")
const ScenarioActions := preload("res://scripts/ui/foundation/scenario_actions.gd")
const SceneOverlays := preload("res://scripts/ui/foundation/scene_overlays.gd")
const ScriptLoader := preload("res://scripts/ui/foundation/script_loader.gd")
const Settings := preload("res://scripts/ui/foundation/settings.gd")
const StatusHud := preload("res://scripts/ui/foundation/status_hud.gd")
const SurfaceClock := preload("res://scripts/ui/foundation/surface_clock.gd")
const SurfaceRefresh := preload("res://scripts/ui/foundation/surface_refresh.gd")
const TableCommands := preload("res://scripts/ui/foundation/table_commands.gd")
const TalkQueue := preload("res://scripts/ui/foundation/talk_queue.gd")
const Transactions := preload("res://scripts/ui/foundation/transactions.gd")
const TravelArrival := preload("res://scripts/ui/foundation/travel_arrival.gd")
const TravelTransition := preload("res://scripts/ui/foundation/travel_transition.gd")
const UiRecovery := preload("res://scripts/ui/foundation/ui_recovery.gd")
const UiStyle := preload("res://scripts/ui/foundation/ui_style.gd")
const ViewSnapshots := preload("res://scripts/ui/foundation/view_snapshots.gd")
const WagerGate := preload("res://scripts/ui/foundation/wager_gate.gd")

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

const PlayerTextScript := preload("res://scripts/ui/player_text.gd")
const SupportDiagnosticsScript := preload("res://scripts/ui/support_diagnostics.gd")
const BuildIdentityScript := preload("res://scripts/core/build_identity.gd")
const CharacterOfferModelScript := preload("res://scripts/core/character_offer_model.gd")

const DEFAULT_SEED := "FOUNDATION-UI-SEED"
const AUTOSAVE_SLOT := "foundation_ui_autosave"
const TERMINAL_RESUME_CHECKPOINT_FLAG := "terminal_resume_checkpoint_saved"
const ACTION_CATEGORY_GAMES := "games"
const ACTION_CATEGORY_ITEMS := "items"
const ACTION_CATEGORY_TRAVEL := "travel"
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
const TRAVEL_CLOCK_MINUTES_PER_BLOCK := 6
const WALK_CLOCK_MINUTES_PER_BLOCK := 10
const CLOSING_TIME_TALK_EVENT_ID := "dialogue:venue_closing_notice"
const TUTORIAL_META_HOME_CARD_LESSON_ID := "tutorial_meta_home_card"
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
var _rourke_resolution: Dictionary = {}
var _rourke_resolution_dispatch_active := false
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
var _scratch_cabinet_entry_art: Array = []
var _presentation_reading := false
var _presentation_reads := {}
var _game_prewarm_context_ids: Array = []
var current_game_state_key: String = ""
var pending_event_choice_popup_event_id: String = ""
var pending_event_choice_popup_focus_choice_id: String = ""
var pending_event_choice_popup_snapshot: Dictionary = {}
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
var environment_runtime_state_key_cache: Dictionary = {}
var environment_runtime_active_keys_scratch: Dictionary = {}
var environment_runtime_scheduler = EnvironmentRuntimeSchedulerScript.new()
var next_game_surface_realtime_refresh_units := 0
var last_game_surface_realtime_work_frame := -1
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
var room_recovery_generation := 0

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
var selected_world_map_node_id: String = ""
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
var rendered_character_offer_presence_stamp: int = 0
var action_panel_refresh_scheduled := false
var action_panel_refresh_generation_counter := 0
var action_panel_refresh_active_generation := 0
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
var cabinet_entry: CabinetEntry = CabinetEntry.new(self)
var city_travel: CityTravel = CityTravel.new(self)
var coach_guidance: CoachGuidance = CoachGuidance.new(self)
var conversations: Conversations = Conversations.new(self)
var events: Events = Events.new(self)
var game_audio: GameAudio = GameAudio.new(self)
var input_policy: InputPolicy = InputPolicy.new(self)
var inventory_ui: InventoryUi = InventoryUi.new(self)
var load_session: LoadSession = LoadSession.new(self)
var main_menu: MainMenu = MainMenu.new(self)
var meta_items: MetaItems = MetaItems.new(self)
var numbers_desk: NumbersDesk = NumbersDesk.new(self)
var object_panel: ObjectPanel = ObjectPanel.new(self)
var offers: Offers = Offers.new(self)
var popup_choices: PopupChoices = PopupChoices.new(self)
var practice: Practice = Practice.new(self)
var report_view: ReportView = ReportView.new(self)
var room_catalog: RoomCatalog = RoomCatalog.new(self)
var room_interaction: RoomInteraction = RoomInteraction.new(self)
var room_runtime: RoomRuntime = RoomRuntime.new(self)
var room_workshop: RoomWorkshop = RoomWorkshop.new(self)
var run_configuration: RunConfiguration = RunConfiguration.new(self)
var run_ending: RunEnding = RunEnding.new(self)
var run_start: RunStart = RunStart.new(self)
var scenario_actions: ScenarioActions = ScenarioActions.new(self)
var scene_overlays: SceneOverlays = SceneOverlays.new(self)
var script_loader: ScriptLoader = ScriptLoader.new(self)
var settings: Settings = Settings.new(self)
var status_hud: StatusHud = StatusHud.new(self)
var surface_clock: SurfaceClock = SurfaceClock.new(self)
var surface_refresh: SurfaceRefresh = SurfaceRefresh.new(self)
var table_commands: TableCommands = TableCommands.new(self)
var talk_queue: TalkQueue = TalkQueue.new(self)
var transactions: Transactions = Transactions.new(self)
var travel_arrival: TravelArrival = TravelArrival.new(self)
var travel_transition: TravelTransition = TravelTransition.new(self)
var ui_recovery: UiRecovery = UiRecovery.new(self)
var ui_style: UiStyle = UiStyle.new(self)
var view_snapshots: ViewSnapshots = ViewSnapshots.new(self)
var wager_gate: WagerGate = WagerGate.new(self)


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
	cabinet_entry.poll_abandoned_cabinet_art()
	if not _pending_cabinet_open.is_empty():
		cabinet_entry.advance_cabinet_open()
		return
	script_loader.poll_script_prewarm_worker()
	if _pending_player_start.is_valid():
		run_start.advance_player_start()
		return
	if not _pending_player_map_travel.is_empty():
		city_travel.advance_player_map_travel()
		return
	surface_refresh.advance_game_coach_refresh_after_draw()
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
		talk_queue.refresh_talk_dock()
	if environment_canvas != null and environment_canvas.environment_id == "punchline_back_room":
		environment_canvas.update_ticket_monitors(run_state)
	elif environment_canvas != null and environment_canvas.environment_id == "apartment":
		environment_canvas.update_apartment_clock(run_state.game_clock_minutes)
	var scenario_cycle_changed := room_catalog.refresh_venue_scenario_cycle_at_boundary()
	if scenario_cycle_changed:
		autosaves.save_run("Venue situation changed.")
		_refresh_run_boundary()
		room_refresh_needed = true
	if _crew_hourly_room_boundary_ready() and run_state.crew_package_solicitation_available():
		var before_attempt := int(run_state.narrative_flags.get("crew_package_last_attempt_hour", -1))
		var queued := run_state.enqueue_triggered_event("crew_favor_delivery", "crew_hourly", {}, talk_queue.triggered_entry_overrides(library.event("crew_favor_delivery")))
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
	var boundary_changed := events.apply_closing_time_clock_boundary()
	if structured_hud != null:
		structured_hud.render_clock(FoundationHudViewModelScript.clock_model(run_state))
	if boundary_changed or (previous_room_revision != run_state.room_presentation_revision() \
			and _room_catalog_owner != room_catalog.current_room_catalog_owner()):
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
				talk_queue.refresh_talk_dock()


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
		room_catalog.render_environment_canvas_snapshot()


func _character_offer_visible_cache_stamp() -> int:
	var eligibility := func(offer: Dictionary) -> bool:
		return str(offer.get("ride_target_node_id", "")).is_empty() or not offers.character_offer_route_preview(offer).is_empty()
	return CharacterOfferModelScript.visible_cache_stamp(run_state, library, eligibility)


func _advance_environment_turns_checked(amount: int = 1, debug_timing: Dictionary = {}) -> bool:
	var result := run_state.advance_environment_turns(amount, not debug_timing.is_empty())
	if not debug_timing.is_empty() and typeof(result.get("debug_turn_transaction_usec", {})) == TYPE_DICTIONARY:
		debug_timing["host_turn_transaction_usec"] = (result.get("debug_turn_transaction_usec", {}) as Dictionary).duplicate(true)
	if bool(result.get("ok", false)):
		return true
	_show_message(str(JsonCoerceScript._copy_array(result.get("errors", []))[0]) if not JsonCoerceScript._copy_array(result.get("errors", [])).is_empty() else "The world boundary could not advance safely.")
	room_runtime.refresh_runtime_environment_views()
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
			cabinet_entry.clear_cabinet_open()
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
			if key_action[0] != "focus": table_commands.on_game_surface_action(key_action[0], key_action[1])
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
	table_commands.cancel_rourke_resolution(false)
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
	cabinet_entry.enter_first_available_game()


func enter_game(game_id: String, state_key: String = "", from_room_input: bool = false) -> bool:
	return cabinet_entry.enter_game(game_id, state_key, from_room_input)


func _should_stage_cabinet_open() -> bool:
	return OS.has_feature("web") and OS.has_feature("nothreads")


func _advance_cabinet_open() -> void:
	cabinet_entry.advance_cabinet_open()


func _set_active_game_binding(game_id: String = "") -> void:
	cabinet_entry.set_active_game_binding(game_id)


func back_to_environment() -> void:
	cabinet_entry.back_to_environment()


func _finish_chunked_game_exit() -> void:
	var settling_game := current_game
	var settling_run_state := run_state
	if settling_game == null or settling_run_state == null:
		cabinet_entry.set_game_exit_settle_active(false)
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
		cabinet_entry.set_game_exit_settle_active(false)
		return
	settling_game.finalize_chunked_exit_settle(settling_run_state, settling_run_state.current_environment)
	cabinet_entry.set_game_exit_settle_active(false)
	cabinet_entry.complete_back_to_environment()


func _present_room_recovery(expected_generation: int) -> void:
	room_catalog.present_room_recovery(expected_generation)


func _open_room_recovery_map() -> bool:
	if not room_catalog.room_recovery_active_for_current_room():
		return false
	room_catalog.present_room_recovery(room_recovery_generation)
	return input_policy.world_map_overlay_is_visible()


func _clear_recent_result_feedback() -> void:
	last_game_result = {}
	last_environment_runtime_result = {}
	last_item_result = {}
	last_hook_result = {}
	immediate_environment_acknowledgement = ""


func select_game_action(action_id: String, action_kind: String, input_route_guarded: bool = false, refresh_presentation: bool = true) -> void:
	table_commands.select_game_action(action_id, action_kind, input_route_guarded, refresh_presentation)


func _on_game_surface_action(action: String, index: int, confirm_requested: bool = false) -> void:
	table_commands.on_game_surface_action(action, index, confirm_requested)


func _on_game_surface_action_blocked(_action: String, reason: String) -> void:
	var message := reason.strip_edges()
	if message.is_empty():
		message = "That move is closed from here. Try a lit control."
	_show_message(message)
	_refresh()


func _on_game_surface_pointer_action(action: String, index: int, phase: String, board_position: Vector2) -> void:
	table_commands.on_game_surface_pointer_action(action, index, phase, board_position)


func _handle_module_surface_action(action: String, index: int, confirm_requested: bool, input_route_guarded: bool = false) -> bool:
	return table_commands.handle_module_surface_action(action, index, confirm_requested, input_route_guarded)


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


func _advance_rourke_resolution(schedule_next: bool = true, generation: int = -1) -> void:
	table_commands.advance_rourke_resolution(schedule_next, generation)


func _deferred_embedded_refresh_blocks_current_surface_input() -> bool:
	return deferred_embedded_refresh_pending \
			and current_game != null \
			and current_game == deferred_embedded_refresh_game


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
		var authority_ui_state := surface_clock.current_game_surface_auto_tick_state()
		var authority_command := _sealed_action_host_auto_intent(surface_time_msec)
		_apply_game_surface_automation_command(authority_command, authority_ui_state)
		return
	if not current_game.surface_uses_auto_tick():
		return
	if not current_game.surface_auto_tick_may_be_active(game_surface_ui_state):
		return
	var tick_state := surface_clock.current_game_surface_auto_tick_state()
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
	table_commands.apply_surface_command(command, -1, false)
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
	var patch := surface_clock.game_surface_realtime_state_patch(now_msec)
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
	room_runtime.advance()


func _refresh_runtime_environment_views() -> void:
	room_runtime.refresh_runtime_environment_views()


func _current_game_surface_status() -> Dictionary:
	if game_surface_canvas == null:
		return {}
	return game_surface_canvas.surface_runtime_status()


func _reset_game_surface_runtime_state(checkpoint_source: bool = true, preserve_terminal_surface: bool = false) -> void:
	surface_clock.reset_game_surface_runtime_state(checkpoint_source, preserve_terminal_surface)


func _current_drunk_time_scale() -> float:
	if run_state == null:
		return 1.0
	return clampf(run_state.drunk_time_scale(), RunState.DRUNK_TIME_SCALE_MIN, 1.0)


func _apply_game_surface_time_fields(ui_state: Dictionary, real_time_msec: int = -1) -> Dictionary:
	return surface_clock.apply_game_surface_time_fields(ui_state, real_time_msec)


func _drunk_scaled_surface_time_msec(real_time_msec: int = -1, scale_value: float = -1.0) -> int:
	return surface_clock.drunk_scaled_surface_time_msec(real_time_msec, scale_value)


func resolve_selected_game_action() -> void:
	table_commands.resolve_selected_game_action()


func set_selected_stake(stake: int, input_route_guarded: bool = false) -> bool:
	return table_commands.set_selected_stake(stake, input_route_guarded)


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
	return events.select_event_choice(event_id, choice_id, refresh_presentation)


func confirm_selected_event_choice(lifecycle_rollback: Dictionary = {}) -> Dictionary:
	if selected_event_id.is_empty() or selected_event_choice_id.is_empty():
		_show_message("Select an event choice first.")
		return {"ok": false, "errors": ["Select an event choice first."]}
	return events.resolve_event_choice(selected_event_id, selected_event_choice_id, lifecycle_rollback)


func activate_event_choice_action(event_id: String, choice_id: String) -> bool:
	return events.activate_event_choice_action(event_id, choice_id)


func resolve_event_choice(event_id: String, choice_id: String, lifecycle_rollback: Dictionary = {}) -> Dictionary:
	return events.resolve_event_choice(event_id, choice_id, lifecycle_rollback)


func _crew_delivery_event_module(event_definition: Dictionary) -> EventModule:
	return events.crew_delivery_event_module(event_definition)


func _on_talk_dock_choice_requested(event_id: String, choice_id: String) -> void:
	events.on_talk_dock_choice_requested(event_id, choice_id)


func _close_talk_without_effect(event_id: String) -> bool:
	return events.close_talk_without_effect(event_id)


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
	var talk_advanced := events.advance_talk_event_action_boundary(source)
	if debug_enabled:
		debug_timing["interrupt_advance_talk"] = Time.get_ticks_usec() - debug_stage_started_usec
	if talk_advanced:
		return true
	debug_stage_started_usec = Time.get_ticks_usec() if debug_enabled else 0
	var closing_applied := events.apply_closing_time_action_boundary(source)
	if debug_enabled:
		debug_timing["interrupt_closing_time"] = Time.get_ticks_usec() - debug_stage_started_usec
	if closing_applied:
		return true
	debug_stage_started_usec = Time.get_ticks_usec() if debug_enabled else 0
	var forced_travel := {"ok": true, "applied": false}
	if not forced_travel_just_armed:
		forced_travel = events.apply_forced_environment_travel(source)
	var travel_applied := bool(forced_travel.get("ok", false)) and bool(forced_travel.get("applied", false))
	if debug_enabled:
		debug_timing["interrupt_forced_travel"] = Time.get_ticks_usec() - debug_stage_started_usec
	if not bool(forced_travel.get("ok", false)) or travel_applied:
		return true
	debug_stage_started_usec = Time.get_ticks_usec() if debug_enabled else 0
	var talk_enqueued := events.enqueue_talk_events_for_action_boundary(source)
	if debug_enabled:
		debug_timing["interrupt_enqueue_talk"] = Time.get_ticks_usec() - debug_stage_started_usec
	if talk_enqueued:
		autosaves.save_run("Autosaved.")
		talk_queue.refresh_talk_dock()
		return true
	debug_stage_started_usec = Time.get_ticks_usec() if debug_enabled else 0
	var unavoidable_triggered := talk_queue.maybe_trigger_unavoidable_event(source)
	if debug_enabled:
		debug_timing["interrupt_unavoidable_event"] = Time.get_ticks_usec() - debug_stage_started_usec
	return unavoidable_triggered


func _triggered_entry_overrides(event_definition: Dictionary, speaker_override: Dictionary = {}) -> Dictionary:
	return talk_queue.triggered_entry_overrides(event_definition, speaker_override)


func _normalized_talk_speaker(speaker: Dictionary) -> Dictionary:
	return talk_queue.normalized_talk_speaker(speaker)


func _resolve_character_speaker(speaker: Dictionary, encounter_id: String, fallback_line_key: String = "") -> Dictionary:
	return CharacterRosterScript.resolve_speaker(speaker, library, run_state, encounter_id, fallback_line_key)


func _show_next_pending_triggered_event() -> bool:
	return talk_queue.show_next_pending_triggered_event()


func _refresh_talk_dock() -> void:
	talk_queue.refresh_talk_dock()


func start_dialogue(dialogue_id: String, source_data: Dictionary = {}, manual_room_request: bool = false) -> bool:
	return conversations.start_dialogue(dialogue_id, source_data, manual_room_request)


func _start_event_dialogue(event_id: String) -> bool:
	return conversations.start_event_dialogue(event_id)


func _start_person_event_conversation(event_id: String) -> bool:
	return conversations.start_person_event_conversation(event_id)


func _resolve_dialogue_choice(entry: Dictionary, choice_id: String) -> void:
	conversations.resolve_dialogue_choice(entry, choice_id)


func _talk_to_sal() -> bool:
	return conversations.talk_to_sal()


func _ignore_talk_event(event_id: String, reason: String) -> bool:
	return talk_queue.ignore_talk_event(event_id, reason)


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
	if not room_catalog.room_action_authority_available():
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
	return transactions.select_service_hook(service_id)


func confirm_selected_service_hook() -> bool:
	if selected_service_hook_id.is_empty():
		_show_message("Select a service first.")
		return false
	return transactions.use_service_hook(selected_service_hook_id)


func use_service_hook(service_id: String) -> bool:
	return transactions.use_service_hook(service_id)


func _clear_service_hook_resolution_lock() -> void:
	service_hook_resolution_locked = false


func select_lender_hook(lender_id: String) -> bool:
	return transactions.select_lender_hook(lender_id)


func confirm_selected_lender_hook() -> bool:
	return transactions.confirm_selected_lender_hook()


func use_lender_hook(lender_id: String) -> bool:
	if input_policy.guard_player_input_route():
		return false
	return transactions.use_lender_hook_after_input_guard(lender_id)


func repay_lender_debt(lender_id: String) -> bool:
	return transactions.repay_lender_debt(lender_id)


func open_pawn_counter(lender_id: String = "") -> bool:
	if run_state == null:
		return false
	if input_policy.guard_player_input_route(false, "lender:%s" % lender_id):
		return false
	return transactions.open_pawn_counter_after_input_guard(lender_id)


func _pawn_counter_pawn_item(lender_id: String, item_id: String) -> void:
	transactions.pawn_counter_pawn_item(lender_id, item_id)


func _pawn_counter_redeem_ticket(lender_id: String, debt_id: String) -> void:
	transactions.pawn_counter_redeem_ticket(lender_id, debt_id)


func use_game_environment_hook(game_id: String, hook_id: String, action_id: String = "", keep_game_open: bool = false) -> bool:
	return transactions.use_game_environment_hook(game_id, hook_id, action_id, keep_game_open)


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
		sources_ready = room_catalog.prepare_room_presentation_sources(finalized) and room_catalog.prepare_room_presentation_game_sources()
		run_state = null
	if sources_ready:
		await frame_boundary
		if _player_continue_staged and not _exit_after_staged_continue:
			run_state = restoring_run
			room_catalog.publish_room_presentation_catalog()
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
	talk_queue.refresh_talk_dock()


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
	transactions.repay_lender_debt("brother_in_law")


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
	talk_queue.refresh_talk_dock()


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


func room_catalog_snapshot() -> Array:
	return _room_catalog_publication.duplicate(true) if _room_catalog_owner == room_catalog.current_room_catalog_owner() else []


func _prepare_room_presentation_at_boundary(restored_scenario: Dictionary = {}) -> void:
	if run_state != null and library != null and _is_meta_session():
		room_catalog.install_room_catalog(_meta_interactable_object_view_list())
		return
	if room_catalog.prepare_room_presentation_sources(restored_scenario) and room_catalog.prepare_room_presentation_game_sources():
		room_catalog.publish_room_presentation_catalog()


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
			surface_refresh.schedule_deferred_embedded_action_refresh(true)
		else:
			surface_refresh.refresh_after_embedded_game_action(true)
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
	var resumed_world_outcomes := scenario_actions.resume_pending_world_sequence_outcomes()
	if not bool(resumed_world_outcomes.get("ok", false)):
		var resume_errors := JsonCoerceScript._copy_array(resumed_world_outcomes.get("errors", []))
		_show_message(str(resume_errors[0]) if not resume_errors.is_empty() else "A pending Crew outcome is waiting to retry.")
	elif not bool(resumed_world_outcomes.get("inactive", false)):
		autosaves.save_run("Crew outcome resumed.")
	run_ending.evaluate_run_terminal_state()
	var scenario_transition_message := scenario_actions.consume_scenario_transitions()
	if not scenario_transition_message.is_empty():
		_show_message(scenario_transition_message)
		autosaves.save_run("Room presentation saved.")
	return bool(resumed_world_outcomes.get("inactive", false)) and scenario_transition_message.is_empty()


func _finish_foundation_refresh(room_prepared: bool = false) -> void:
	if travel_transition.travel_destination_preparation_is_current():
		var prepared_signature: PackedByteArray = travel_destination_preparation.get("signature", PackedByteArray())
		if not prepared_signature.is_empty() and prepared_signature != room_catalog.environment_snapshot_signature():
			travel_destination_preparation["stage"] = 0
			travel_destination_preparation["ready"] = false
			travel_destination_preparation["snapshot"] = {}
			travel_destination_preparation["signature"] = PackedByteArray()
		travel_destination_preparation["requested"] = true
		return
	if travel_destination_reuse_on_refresh and travel_transition.travel_destination_preparation_matches_room() \
			and bool(travel_destination_preparation.get("ready", false)) \
			and travel_destination_preparation.get("signature", PackedByteArray()) == room_catalog.environment_snapshot_signature():
		status_hud.refresh_financial_hud_if_dirty()
		talk_queue.refresh_talk_dock()
		room_catalog.refresh_room_recovery_map_control()
		room_catalog.refresh_crew_room_recovery_control()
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
	room_catalog.check_published_room_once()
	room_catalog.refresh_room_recovery_map_control()
	room_catalog.refresh_crew_room_recovery_control()
	if _run_menu_is_visible():
		status_hud.refresh_run_menu()
	coach_guidance.refresh_at_boundary()
	if current_screen == SCREEN_GAME and current_game != null:
		surface_refresh.schedule_game_coach_refresh_after_draw()


func _recover_crew_room_exit() -> bool:
	return room_catalog.recover_crew_room_exit()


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
	room_catalog.render_foundation_snapshots()
	_schedule_action_panel_refresh()
	talk_queue.refresh_talk_dock()
	surface_refresh.schedule_game_coach_refresh_after_draw()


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
	if not surface_refresh.deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
		return
	var started_usec := Time.get_ticks_usec()
	var hud_model := status_hud.run_status_hud_model()
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	if not debug_timing.is_empty():
		debug_timing["refresh_deferred_hud_model"] = Time.get_ticks_usec() - started_usec
	call_deferred("_apply_deferred_embedded_hud_after_frame", generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation, hud_model)


func _apply_deferred_embedded_hud_after_frame(generation: int, expected_run: RunState, expected_game: GameModule, expected_environment: Dictionary, expected_result: Dictionary, expected_canvas: Control, expected_session_generation: int, hud_model: Dictionary) -> void:
	await _await_deferred_embedded_quiet_frame()
	if not surface_refresh.deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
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
	if not surface_refresh.deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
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
	if not surface_refresh.deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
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
	if not surface_refresh.deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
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
	if not surface_refresh.deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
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
	if not surface_refresh.deferred_embedded_secondary_identity_is_current(generation, expected_run, expected_game, expected_environment, expected_result, expected_canvas, expected_session_generation):
		return
	var started_usec := Time.get_ticks_usec()
	surface_refresh.refresh_embedded_action_talk_music_coach(true)
	var debug_timing: Dictionary = last_game_result.get("coin_pusher_debug_host_timing_usec", {}) if typeof(last_game_result.get("coin_pusher_debug_host_timing_usec", {})) == TYPE_DICTIONARY else {}
	if not debug_timing.is_empty():
		debug_timing["refresh_deferred_talk_music_coach"] = Time.get_ticks_usec() - started_usec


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
	room_catalog.render_foundation_snapshots()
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
	talk_queue.refresh_talk_dock()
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
	table_commands.resolve_game_action(action_id, skip_stake_validation, preserve_surface_ui_state, wager_confirmed, resolved_surface_ui_state, input_route_guarded, stake_override, authority_delivery, authority_prepared)


func _refresh_after_embedded_autoplay_action(embeds_result_feedback: bool = false) -> void:
	if current_screen == SCREEN_GAME and current_game != null:
		surface_refresh.refresh_after_embedded_game_action(embeds_result_feedback)
	else:
		_refresh()


func _refresh_after_deferred_embedded_action_frame(generation: int, embeds_result_feedback: bool) -> void:
	var tree := get_tree()
	if tree == null:
		if generation == deferred_embedded_refresh_generation:
			surface_refresh.clear_deferred_embedded_action_refresh()
		return
	await _await_deferred_embedded_quiet_frame()
	if generation != deferred_embedded_refresh_generation or not deferred_embedded_refresh_pending:
		return
	if not surface_refresh.deferred_embedded_action_refresh_identity_is_current():
		surface_refresh.clear_deferred_embedded_action_refresh()
		return
	var deferred_refresh_started_usec := Time.get_ticks_usec()
	surface_refresh.clear_deferred_embedded_action_refresh()
	surface_refresh.refresh_after_embedded_game_action(embeds_result_feedback, true)
	var debug_timing_value: Variant = last_game_result.get("coin_pusher_debug_host_timing_usec", {})
	if typeof(debug_timing_value) == TYPE_DICTIONARY and not (debug_timing_value as Dictionary).is_empty():
		(debug_timing_value as Dictionary)["host_deferred_embedded_refresh"] = Time.get_ticks_usec() - deferred_refresh_started_usec


func confirm_pending_wager_action() -> void:
	wager_gate.confirm_pending_wager_action()


func cancel_pending_wager_confirmation() -> void:
	wager_gate.cancel_pending_wager_confirmation()


func set_application_pause_owner(owner: String, paused: bool) -> void:
	input_policy.set_application_pause_owner(owner, paused)


func application_lifecycle_snapshot() -> Dictionary:
	return input_policy.application_lifecycle_snapshot()


func _closing_time_blocks_environment_actions() -> bool:
	if run_state == null or not run_state.closing_time_forced_travel_required():
		return false
	return input_policy.closing_time_state_matches_current_environment() and not events.current_wager_activity_incomplete()


func _closing_time_disabled_reason() -> String:
	return input_policy.closing_time_disabled_reason()


func current_overlay_state_snapshot(include_diagnostics: bool = true) -> Dictionary:
	return input_policy.current_overlay_state_snapshot(include_diagnostics)


func _play_environment_audio_cue(cue_id: String, volume_db: float = -1.0, profile_id: String = "crew_world", authority: Dictionary = {}) -> void:
	game_audio.play_environment_cue(cue_id, volume_db, profile_id, authority)


func _on_game_surface_music_cue(cue_id: String, context: Dictionary) -> void:
	game_audio.on_game_surface_music_cue(cue_id, context)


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


func debug_soak_snapshot() -> Dictionary:
	return view_snapshots.debug_soak_snapshot()


func current_environment_view_snapshot() -> Dictionary:
	if run_state == null:
		return {}
	return room_catalog.environment_view_snapshot()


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
	return room_interaction.hover_interactable_object(object_id)


func focus_interactable_object(object_id: String, refresh_stale_canvas: bool = true) -> bool:
	return room_interaction.focus_interactable_object(object_id, refresh_stale_canvas)


func focus_interactable_object_from_view(object_data: Dictionary) -> bool:
	var object_id := str(object_data.get("object_id", ""))
	if object_id.is_empty():
		return false
	return room_interaction.focus_interactable_object_with_data(object_id, object_data, false)


func activate_interactable_object(object_id: String, from_room_input: bool = false) -> bool:
	return room_interaction.activate_interactable_object(object_id, from_room_input)


func _character_offer_route_preview(offer: Dictionary) -> Dictionary:
	return offers.character_offer_route_preview(offer)


func _review_character_offer(offer_id: String) -> bool:
	return offers.review_character_offer(offer_id)


func _resolve_character_offer_response(offer_id: String, token: Dictionary, accept: bool) -> Dictionary:
	return offers.resolve_character_offer_response(offer_id, token, accept)


func _activate_attached_room_action(target_object_id: String, action_key: String) -> bool:
	return offers.activate_attached_room_action(target_object_id, action_key)


func _activate_scenario_action(owner_namespace: String, stable_object_id: String, command_id: String, authored_idempotency_key: String = "", action_origin_owner_namespace: String = "", action_origin_stable_object_id: String = "", action_origin_receipt_key: String = "", action_origin_boundary_id: String = "", action_origin_fingerprint: String = "") -> bool:
	return scenario_actions.activate_scenario_action(owner_namespace, stable_object_id, command_id, authored_idempotency_key, action_origin_owner_namespace, action_origin_stable_object_id, action_origin_receipt_key, action_origin_boundary_id, action_origin_fingerprint)


func _activate_scenario_sequence_action(object_data: Dictionary, action: Dictionary) -> bool:
	return scenario_actions.activate_scenario_sequence_action(object_data, action)


func _finish_deferred_scenario_sequence_action(object_data: Dictionary, action: Dictionary) -> void:
	scenario_actions.execute_scenario_sequence_action(object_data, action)
	scenario_sequence_action_pending = false


func _execute_scenario_sequence_action(object_data: Dictionary, action: Dictionary) -> bool:
	return scenario_actions.execute_scenario_sequence_action(object_data, action)


func _finish_scenario_sequence_action(fallback_feedback: String) -> void:
	scenario_actions.finish_scenario_sequence_action(fallback_feedback)


func _complete_delivery_handoff(node_id: String) -> bool:
	return room_interaction.complete_delivery_handoff(node_id)


func _activate_delivery_physical_action(verb: String) -> bool:
	return room_interaction.activate_delivery_physical_action(verb)


func _enter_environment_layer(layer_id: String) -> bool:
	return room_interaction.enter_environment_layer(layer_id)


func _inspect_casino_fixture(object_data: Dictionary) -> bool:
	return room_interaction.inspect_casino_fixture(object_data)


func _start_lender_conversation(lender_id: String, mode: String, manual_request: bool = false) -> bool:
	return conversations.start_lender_conversation(lender_id, mode, manual_request)


func _cage_atm_inline_actions() -> Array:
	return CageAtmViewModelScript.inline_actions(run_state) if run_state != null else []


func _event_uses_canonical_popup_choice_surface(event_id: String) -> bool:
	return event_id in [RunState.GRAND_CASINO_SHOWDOWN_EVENT_ID, "crew_planning_table"]


func _start_linda_cage_services(object_data: Dictionary) -> bool:
	return conversations.start_linda_cage_services(object_data)


func _buy_cage_chips(amount: int) -> bool:
	return conversations.buy_cage_chips(amount)


func _complete_cage_players_card_review() -> void:
	conversations.complete_cage_players_card_review()


func _activate_event_response_action(action_object_id: String, lifecycle_rollback: Dictionary = {}) -> bool:
	return events.activate_event_response_action(action_object_id, lifecycle_rollback)


func _finish_deferred_event_response_action(event_id: String, choice_id: String, lifecycle_rollback: Dictionary = {}) -> void:
	events.finish_deferred_event_response_action(event_id, choice_id, lifecycle_rollback)


func _advance_event_response_transaction(schedule_next: bool = true, expected_generation: int = -1) -> void:
	events.advance_event_response_transaction(schedule_next, expected_generation)


func _activate_meta_interactable_object(object_id: String) -> bool:
	return room_interaction.activate_meta_interactable_object(object_id)


func _activate_event_object(event_id: String) -> bool:
	return events.activate_event_object(event_id)


func _show_interactable_event_popup(event_id: String, confirm_walk_choice: String = "") -> bool:
	return events.show_interactable_event_popup(event_id, confirm_walk_choice)


func _dismiss_interactable_event_popup() -> void:
	events.dismiss_interactable_event_popup()


func _finish_conclusion_animation() -> void:
	report_view.finish_conclusion_animation()


func clear_interaction_focus(animate_camera_return: bool = false, refresh_presentation: bool = true) -> void:
	room_interaction.clear_interaction_focus(animate_camera_return, refresh_presentation)


func _on_environment_object_hovered(object_id: String) -> void:
	room_interaction.hover_interactable_object(object_id)


func _on_environment_object_focused(object_id: String) -> void:
	room_interaction.on_environment_object_focused(object_id)


func _activate_tutorial_map_object(object_id: String, lesson_id: String) -> void:
	if run_state == null or not run_state.is_tutorial_run() or input_policy.world_map_overlay_is_visible():
		return
	if coach_overlay == null or coach_overlay.active_lesson_id() != lesson_id or coach_overlay.active_anchor_id() != object_id:
		return
	room_interaction.activate_interactable_object(object_id)


func _on_environment_object_activated(object_id: String) -> void:
	room_interaction.on_environment_object_activated(object_id)


func _invite_to_pool_night(key: String) -> void:
	room_interaction.invite_to_pool_night(key)


func _on_bar_pool_round_requested(key: String, phase: String) -> void:
	room_interaction.on_bar_pool_round_requested(key, phase)


func _on_bar_pool_bid_requested(key: String, action: String, quote: int) -> void:
	room_interaction.on_bar_pool_bid_requested(key, action, quote)


func _on_bar_pool_match_boundary(key: String, phase: String) -> void:
	room_interaction.on_bar_pool_match_boundary(key, phase)


func _on_bar_bottles_dropped(count: int) -> void:
	room_interaction.on_bar_bottles_dropped(count)


func _on_environment_view_geometry_changed() -> void:
	coach_guidance.sync_coach_environment_anchor_geometry()


func _on_game_surface_view_geometry_changed() -> void:
	coach_guidance.sync_coach_game_surface_anchor_geometry()


func _render_foundation_snapshots(prepared_environment_snapshot: Dictionary = {}, prepared_game_snapshot: Variant = null) -> void:
	room_catalog.render_foundation_snapshots(prepared_environment_snapshot, prepared_game_snapshot)


func _environment_view_snapshot() -> Dictionary:
	return room_catalog.environment_view_snapshot()


func _interactable_object_view_list() -> Array:
	return _presentation_value("interactables", room_catalog.build_interactable_object_view_list)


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
	return room_catalog.environment_game_fixture_object_states(game_id)


func _make_interactable_object(source: Dictionary) -> Dictionary:
	return EnvironmentInteractionViewModelScript.make_interactable_object(source, {
		"hover_target_id": hover_target_id,
		"focus_target_id": focus_target_id,
		"selected_object_id": selected_object_id,
	})


func _interaction_rect_for_object(object_id: String, object_type: String, index: int) -> Rect2:
	return EnvironmentInteractionViewModelScript.interaction_rect_for_object(object_id, object_type, index, room_catalog.environment_layout_view())


func _current_environment_layout() -> Dictionary:
	return room_catalog.environment_layout_view().duplicate(true)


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
	if conversations.sal_starter_offer_is_pending():
		conversations.resume_sal_starter_offer()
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
	room_interaction.activate_delivery_physical_action(verb)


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


func _game_action_choice_summary(action: Dictionary, action_kind: String = "") -> String:
	return FoundationActionViewModelScript.game_action_choice_summary(self, action, action_kind)


func _clear_room_selections() -> void:
	_clear_selected_game_action()
	_clear_selected_stake()
	_clear_selected_travel()
	_clear_selected_event_choice()
	transactions.clear_selected_item_offer()
	transactions.clear_selected_service_hook()
	transactions.clear_selected_lender_hook()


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


func _service_hook_view_list() -> Array:
	_refresh_run_action_service()
	return run_action_service.service_hook_view_list(selected_service_hook_id)


func _lender_hook_view_list() -> Array:
	_refresh_run_action_service()
	return run_action_service.lender_hook_view_list(selected_lender_hook_id)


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
