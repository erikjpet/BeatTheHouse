class_name PixelSceneCanvas
extends Control

const VenueScenery := preload("res://scripts/ui/pixel_scene/venue_scenery.gd")
const RoomActors := preload("res://scripts/ui/pixel_scene/room_actors.gd")
const GameFixtures := preload("res://scripts/ui/pixel_scene/game_fixtures.gd")
const TravelAndEventProps := preload("res://scripts/ui/pixel_scene/travel_and_event_props.gd")

const ItemIconArt := preload("res://scripts/ui/item_icon_art.gd")

const ROOM_UNLOCK_SECONDS := 4.0
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

signal object_hovered(object_id: String)
signal bar_bottles_dropped(count: int)
signal bar_pool_round_requested(key: String, phase: String)
signal bar_pool_bid_requested(key: String, action: String, quote: int)
signal bar_pool_match_boundary(key: String, phase: String)
const TicketMarketMonitors := preload("res://scripts/ui/ticket_market_monitors.gd")
signal ticket_desk_requested(storage: bool, slot: int)
var ticket_desk_mode := ""
var ticket_table_focused := false:
	set(value):
		ticket_table_focused = value
		_sync_room_names_button()
const WallDisplay := preload("res://scripts/ui/scratch_wall_display.gd")
var ticket_frames: Array = []
const TicketStorageShelf := preload("res://scripts/ui/scratch_storage_shelf.gd")
var ticket_pile := TicketStorageShelf.Pile.new()
const HOME_TICKET_DISPLAYS := {
	"back_alley": Rect2(211, 39, 164, 112),
	"motel_room": Rect2(436, 5, 115, 78),
	"apartment": Rect2(606, 91, 98, 80),
	"house": Rect2(64, 17, 146, 98),
}
var ticket_monitors: TicketMarketMonitors
var _monitor_button: Button
signal object_focused(object_id: String)
signal object_activated(object_id: String)
signal view_geometry_changed
signal developer_placement_lock_requested(request: Dictionary)
signal developer_placement_reset_requested(request: Dictionary)
signal developer_placement_promote_requested
signal developer_placement_refresh_requested
signal developer_placement_export_requested(request: Dictionary)
signal developer_layout_save_requested(request: Dictionary)
signal developer_slot_layer_requested(request: Dictionary)
signal developer_slot_scale_requested(request: Dictionary)
signal developer_placement_undo_requested(request: Dictionary)
signal developer_slot_placement_shortcut_toggled(enabled: bool)

const RoomOpportunities := preload("res://scripts/ui/room_opportunities.gd")
const RoomObjectGuide := preload("res://scripts/ui/room_object_guide.gd")
const VisualStyleScript := preload("res://scripts/ui/visual_style.gd")
const UIArtScript := preload("res://scripts/ui/ui_art.gd")
const SmallScreenPolicyScript := preload("res://scripts/ui/small_screen_policy.gd")
const IconSpriteRendererScript := preload("res://scripts/ui/icon_sprite_renderer.gd")
const AttributeBadgeRowScript := preload("res://scripts/ui/attribute_badge_row.gd")
const DrunkDistortionOverlayScript := preload("res://scripts/ui/drunk_distortion_overlay.gd")
const HeatFeedbackVisualsScript := preload("res://scripts/ui/heat_feedback_visuals.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/environment_placement.gd")
const EnvironmentObjectManifestScript := preload("res://scripts/core/environment_object_manifest.gd")
const EnvironmentSlotBinderScript := preload("res://scripts/core/environment_slot_binder.gd")
const PersistencePathsScript := preload("res://scripts/core/persistence_paths.gd")
const ScratchTicketRoomPropScript := preload("res://scripts/ui/game_props/scratch_ticket_room_prop.gd")
const QueenPublicBarriers := preload("res://scripts/ui/scenario_renderers/queen_public_barriers.gd")
const SLOT_COLLECTION_FIELDS := ["fixed_slots", "event_slots", "scenario_slots", "exit_slots"]
const SLOT_FAMILIES := ["fixed", "event", "scenario", "exit"]
const SLOT_FILTER_OPTIONS := ["fixed", "event", "scenario", "exit", "all"]
const SLOT_DRAW_LAYERS := {"behind": -1, "standard": 0, "front": 1}
const SLOT_OBJECT_SCALE_MIN := 0.5
const SLOT_OBJECT_SCALE_MAX := 2.0
const SLOT_OBJECT_SCALE_STEP := 0.1
const GRAND_CASINO_FIXED_GAME_VISUAL_SIZES := {
	"fixed.game_machine_1": Vector2(110.0, 72.0),
	"fixed.game_machine_2": Vector2(110.0, 72.0),
	"fixed.game_machine_3": Vector2(110.0, 72.0),
	"fixed.game_machine_4": Vector2(110.0, 72.0),
	"fixed.game_machine_5": Vector2(110.0, 72.0),
	"fixed.game_table_left": Vector2(72.0, 48.0),
	"fixed.game_table_right": Vector2(72.0, 48.0),
}
const SLOT_MACHINE_REGULAR_MODEL_SIZE := Vector2(116.0, 88.0)
const DEVELOPER_PANEL_MARGIN := 8.0
const DEVELOPER_PANEL_MIN_WIDTH := 320.0
const DEVELOPER_PANEL_PREFERRED_WIDTH := 552.0
const DEVELOPER_PANEL_FIXED_HEIGHT := 404.0
const DEVELOPER_PANEL_RESTORE_MIN_WIDTH := 156.0
const DEVELOPER_PANEL_FONT_SIZE := 11
const DEVELOPER_PANEL_CONTROL_HEIGHT := 30.0
const DEVELOPER_PANEL_FILTER_MIN_WIDTH := 96.0
const DEVELOPER_PANEL_INFO_HEIGHT := 58.0
const DEVELOPER_ROUTE_COLLISION_EDGE_TOLERANCE := 1.01
const DEVELOPER_PLACEMENT_UNDO_LIMIT := 64

const C_DARK := VisualStyleScript.DARK
const C_DARK_2 := VisualStyleScript.DARK_2
const C_DARK_3 := VisualStyleScript.DARK_3
const C_PINK := VisualStyleScript.PINK
const C_PINK_2 := VisualStyleScript.PINK_2
const C_HOT := VisualStyleScript.HOT
const C_CYAN := VisualStyleScript.CYAN
const C_CYAN_2 := VisualStyleScript.CYAN_2
const C_TEAL := VisualStyleScript.TEAL
const C_YELLOW := VisualStyleScript.YELLOW
const C_AMBER := VisualStyleScript.AMBER
const C_PURPLE := VisualStyleScript.PURPLE
const C_PURPLE_2 := VisualStyleScript.PURPLE_2
const C_ORANGE := VisualStyleScript.ORANGE
const C_WHITE := VisualStyleScript.WHITE
const C_SOFT := VisualStyleScript.SOFT
const C_SHADOW := VisualStyleScript.SHADOW
const C_BLUE := VisualStyleScript.BLUE
const BOARD_SIZE := VisualStyleScript.ENVIRONMENT_BOARD_SIZE
const ApartmentInterior := preload("res://scripts/ui/apartment_interior.gd")
const BarInteriorArt := preload("res://scripts/ui/bar_interior_art.gd")
const BarPoolView := preload("res://scripts/ui/bar_pool_view.gd")
const BAR_MAX_VISIBLE_WIDTH_FRACTION := 0.84
const FOCUS_ZOOM := 1.38
const FOCUS_LERP_SPEED := 9.5
const ROOM_LERP_SPEED := 7.0
const CAMERA_MAX_SMOOTH_DELTA := 1.0 / 30.0
const CAMERA_ZOOM_SNAP_EPSILON := 0.001
const CAMERA_OFFSET_SNAP_EPSILON := 0.35
const OBJECT_LAYOUT_MARGIN := 16.0
const CONVERSATION_OVERLAY_CLEARANCE := 12.0
const CONVERSATION_RESERVED_FOCUS_PADDING := 4.0
const CONVERSATION_RESERVED_EDGE_THRESHOLD := 48.0
const OBJECT_LAYOUT_GAP := 8.0
const OBJECT_LAYOUT_MAX_OVERLAP_AREA := 0.01
const DEFAULT_OBJECT_VISUAL_MIN_SIZE := Vector2(72.0, 48.0)
const SAL_SHELF_VISUAL_MIN_SIZE := Vector2(44.0, 44.0)
const OBJECT_INFO_WIDTH := 326.0
const OBJECT_INFO_ITEM_WIDTH := 286.0
const OBJECT_INFO_MIN_WIDTH := 148.0
const OBJECT_INFO_MIN_HEIGHT := 58.0
const OBJECT_INFO_LINE_HEIGHT := 12.0
const OBJECT_INFO_MAX_LINES := 6
const INFO_TEXT_CACHE_LIMIT := 128
const INFO_PHRASE_REPLACEMENTS := {
	"clean-play odds": "clean odds",
	"better odds": "odds",
	"risky-play heat": "risky heat",
	"loss cushion": "loss cut",
	"win payout": "win pay",
	"story changes": "story",
}
const INFO_TEXT_REPLACEMENTS := {
	"Buy this item.": "Useful shop item.",
	"Double-click to sell gear.": "Double-click to sell.",
	"Double-click this machine to enter.": "Double-click to enter.",
	"Double-click to review this response.": "Double-click to review.",
	"Choose where to go next. Double-click to travel.": "Double-click to travel.",
	"Needs more bankroll before it can be used.": "Needs more bankroll.",
	"Merchant sales.": "Sell items.",
}
const OBJECT_INFO_MAX_CHARS := 52
const OBJECT_INFO_ITEM_MAX_CHARS := 44
const OBJECT_INFO_DESCRIPTION_MAX_CHARS := 52
const OBJECT_INFO_GAP := 8.0
const OBJECT_INFO_PADDING_X := RoomObjectGuide.INFO_PADDING
const OBJECT_INFO_BODY_Y := 31.0
const OBJECT_INFO_BADGE_RAISE := 5.0
const OBJECT_INFO_ACTION_HEIGHT := 16.0
const OBJECT_INFO_ACTION_GAP := 5.0
const OBJECT_INFO_INLINE_ACTION_HEIGHT := 19.0
const OBJECT_INFO_INLINE_ACTION_DETAIL_HEIGHT := 11.0
const OBJECT_INFO_INLINE_ACTION_DETAIL_LINE_HEIGHT := 10.0
const OBJECT_INFO_INLINE_ACTION_DETAIL_MAX_LINES := 4
const OBJECT_INFO_INLINE_ACTION_GAP := 5.0
const OBJECT_INFO_INLINE_ACTION_MAX := 8
const OBJECT_INFO_BOTTOM_PADDING := 8.0
const OBJECT_INFO_ANIMATION_SPEED := 14.0
const OBJECT_INFO_REVEAL_SECONDS := 0.18
const OBJECT_INFO_REVEAL_OFFSET := 4.0
const OBJECT_INFO_RECT_SNAP_EPSILON := 0.25
const OBJECT_LABEL_MAX_WIDTH := 126.0
const OBJECT_LABEL_HEIGHT := 15.0
const OBJECT_LABEL_TWO_LINE_HEIGHT := 26.0
const OBJECT_LABEL_GAP := 2.0
const OBJECT_LABEL_MAX_OFFSET_STEPS := 2
const OBJECT_LABEL_FONT_SIZE := 10
const OBJECT_LABEL_TEXT_PADDING_X := 3.0
const OBJECT_LABEL_BASELINE_Y := 11.0
const OBJECT_LABEL_LINE_HEIGHT := 11.0
const OBJECT_LABEL_MAX_TETHER_GAP := OBJECT_LABEL_GAP + float(OBJECT_LABEL_MAX_OFFSET_STEPS) * (OBJECT_LABEL_LINE_HEIGHT + 2.0)
const EMULATED_TOUCH_SUPPRESS_MS := 750
const EMULATED_TOUCH_SUPPRESS_DISTANCE := 18.0
const DRUNK_TIME_SCALE_MIN := 0.33
const SCENE_IDLE_ANIMATION_FPS := 60.0
const WEB_SCENE_IDLE_ANIMATION_FPS := 30.0
const WEB_GRAND_CASINO_IDLE_ANIMATION_FPS := 15.0
const DEVELOPER_DRAG_REDRAW_INTERVAL_MSEC := 33
const ITEM_ICON_TEXTURE_CACHE_LIMIT := 32
const MAX_CONCURRENT_PERSON_TRANSITS := 8
const PERSON_TRANSIT_SPEED_PIXELS_PER_SEC := 82.0
const PERSON_TRANSIT_MIN_DURATION_SEC := 0.75
const PERSON_TRANSIT_MAX_DURATION_SEC := 8.0
var environment_id: String = "corner_store"
var room_board_size := Vector2(BOARD_SIZE)
var board_base_axes := Vector2.ONE
var board_base_offset := Vector2.ZERO
var apartment: ApartmentInterior
var bar_interior: BarInteriorArt
var bar_pool_view: BarPoolView
var bar_pool_focused := false
var bar_pointer := BarInteriorArt.NO_POINTER
var bar_edge_mouse_active := false
var bar_pan_row: HBoxContainer
var bar_pan_control: HSlider
var bar_pan := 0.0
var environment_name: String = "Corner Store"
var suspicion_level: int = 0
var drunk_level: int = 0
var drunk_time_scale := 1.0
var scene_objects: Array = []
var hovered_object_id: String = ""
var selected_object_id: String = ""
var foundation_snapshot: Dictionary = {}
var foundation_scene_objects: Array = []
var uses_foundation_snapshot := false
var background_texture: Texture2D
var use_external_background := false
var flicker: float = 0.0
var observer_clock: Callable
var room_observer: Dictionary = {}
var focused_game_object := "":
	set(value):
		focused_game_object = value
		_sync_room_names_button()
var camera_zoom: float = 1.0
var camera_offset: Vector2 = Vector2.ZERO
var target_camera_zoom: float = 1.0
var target_camera_offset: Vector2 = Vector2.ZERO
var camera_focus_point: Vector2 = Vector2(0.5, 0.5)
var camera_focus_active := false
var camera_target_dirty := true
var camera_target_refresh_count := 0
var item_icon_texture_cache: Dictionary = {}
var item_icon_texture_cache_scope_key: String = ""
var icon_sprite_texture_cache: Dictionary = {}
var room_marker_rects: Dictionary = {}
var room_captions: Dictionary = {}
var room_landmark_id := ""
var room_alternative_id := ""
var room_inspect_id := ""
var room_guide_visit := ""
var room_caption_opacity: Dictionary = {}
var room_focus_strength: Dictionary = {}
var room_fixture_opacity := 0.0
var room_unlock_time: Dictionary = {}
var room_names_button: Button
var room_marker_bounds: Dictionary = {}
var room_static_interaction_bounds: Dictionary = {}
var scene_objects_by_id_cache: Dictionary = {}
var active_scene_objects_cache: Array = []
var behind_counter_scene_objects_cache: Array = []
var room_front_scene_objects_cache: Array = []
var room_top_scene_objects_cache: Array = []
var scene_object_cache_valid := false
var scene_has_live_actor_routes := false
var object_label_rect_cache: Dictionary = {}
var object_label_layout_stats: Dictionary = {}
var object_labels_and_borders_enabled := true
var draw_text_width_cache: Dictionary = {}
var fit_draw_text_cache: Dictionary = {}
var compact_info_text_cache: Dictionary = {}
var object_animation_phase_cache: Dictionary = {}
var actor_route_started_at_cache: Dictionary = {}
var actor_position_receipt_cache: Dictionary = {}
var actor_position_route_room_key := ""
var actor_route_time := 0.0
var person_transits: Dictionary = {}
var person_transit_ids: Array[String] = []
var settled_person_objects_cache: Dictionary = {}
var person_transit_members: Dictionary = {}
var person_transit_manifest_ready := false
var person_transit_room_key := ""
var drunk_distortion_overlay: DrunkDistortionOverlay
var drunk_effect_mode: String = "distortion"
var _wrapped_info_line_cache: Dictionary = {}
var last_mouse_press_msec: int = -100000
var last_mouse_press_position: Vector2 = Vector2(-100000.0, -100000.0)
var info_card_visual_rect: Rect2 = Rect2()
var last_drawn_card: Dictionary = {}
var closing_card: Dictionary = {}
var closing_card_started := 0.0
var info_card_visual_object_id: String = ""
var info_card_animating := false
var object_info_reveal_elapsed := OBJECT_INFO_REVEAL_SECONDS
var selected_info_badge_hit_entries: Array = []
var selected_info_badge_hover_text := ""
var selected_info_badge_hover_local_position := Vector2.ZERO
var reduce_motion := false
var small_screen_mode := false
var scene_idle_animation_redraw_accumulator := 0.0
var opaque_cover_active := false
var city_map_backing_only := false
var scene_idle_animation_redraw_count := 0
var last_touch_press_msec: int = -100000
var last_touch_press_position: Vector2 = Vector2(-100000.0, -100000.0)
var reserved_overlay_global_rect := Rect2()
var overlay_repositioned_object_ids: Array[String] = []
var environment_activity_paused := false
var scenario_presentation: Dictionary = {}
var scenario_palette_overlay := Color.TRANSPARENT
var scenario_crowd_count := 0
var scenario_signage := ""
var selected_info_action_index := 0
var developer_placement_mode := false
var developer_placement_dragging := false
var developer_drag_redraw_pending := false
var developer_drag_last_redraw_msec := -100000
var developer_placement_drag_offset := Vector2.ZERO
var developer_placement_original_rect := Rect2()
var developer_placement_pending_rect := Rect2()
var developer_placement_valid := false
var developer_placement_surface_id := ""
var developer_placement_overlap_ids: Array[String] = []
var developer_placement_surface_map_cache: Dictionary = {}
var developer_placement_surface_map_cache_valid := false
var room_surface_slots_by_id_cache: Dictionary = {}
var room_surface_counters_by_id_cache: Dictionary = {}
var room_foreground_counters_cache: Array = []
var room_surface_draw_cache_valid := false
var developer_placement_panel: PanelContainer
var developer_placement_panel_shell: VBoxContainer
var developer_placement_panel_header: HBoxContainer
var developer_placement_content: MarginContainer
var developer_placement_stack: VBoxContainer
var developer_placement_minimize_button: Button
var developer_placement_restore_button: Button
var developer_placement_panel_minimized := false
var developer_placement_label: Label
var developer_placement_lock_button: Button
var developer_placement_reset_button: Button
var developer_placement_export_button: Button
var developer_placement_promote_button: Button
var developer_layout_save_button: Button
var developer_layout_save_next_button: Button
var developer_slot_placement_mode := false
var developer_slot_placement_shortcut_enabled := false
var developer_slot_selected_id := ""
var developer_slot_dragging := false
var developer_slot_drag_offset := Vector2.ZERO
var developer_slot_original_rect := Rect2()
var developer_slot_pending_rect := Rect2()
var developer_slot_pending_position := Vector2.ZERO
var developer_slot_valid := false
var developer_slot_overlap_ids: Array[String] = []
var developer_slots_cache: Array = []
var developer_available_slots_cache: Array = []
var developer_visible_slots_cache: Array = []
var developer_slots_by_id_cache: Dictionary = {}
var developer_slot_rects_by_id_cache: Dictionary = {}
var developer_slot_positions_by_id_cache: Dictionary = {}
var developer_slots_cache_valid := false
var developer_available_slots_cache_valid := false
var developer_visible_slots_cache_valid := false
var developer_slot_occupants_by_id_cache: Dictionary = {}
var developer_required_slot_ids_cache: Dictionary = {}
var developer_slot_overlay_rows_cache: Array = []
var developer_slot_overlay_cache_valid := false
var developer_slot_overlap_summary_cache: Dictionary = {}
var developer_slot_overlap_summary_cache_valid := false
var developer_slot_scene_object_baseline: Array = []
var developer_slot_scene_object_baseline_valid := false
var developer_slot_filter_row: HBoxContainer
var developer_slot_filter_buttons: Dictionary = {}
var developer_slot_family_button_group: ButtonGroup
var developer_slot_visibility_row: HBoxContainer
var developer_slot_show_empty_button: CheckBox
var developer_slot_show_reserves_button: CheckBox
var developer_slot_edit_shared_button: CheckBox
var developer_slot_context_label: Label
var developer_slot_layer_row: HBoxContainer
var developer_slot_layer_buttons: Dictionary = {}
var developer_slot_layer_button_group: ButtonGroup
var developer_slot_scale_decrease_button: Button
var developer_slot_scale_reset_button: Button
var developer_slot_scale_increase_button: Button
var developer_slot_show_empty_capacity := true
var developer_slot_show_runtime_reserves := true
var developer_slot_edit_shared_in_scenario := false
var developer_slot_hovered_id := ""
var developer_slot_context_change_locking := false
var developer_placement_panel_layout_queued := false
var developer_slot_review_context_key := ""
var developer_slot_reviewed_families: Dictionary = {}
var developer_placement_undo_context_key := ""
var developer_placement_undo_stack: Array[Dictionary] = []
var scene_object_cache_rebuild_count := 0
var developer_slot_cache_rebuild_count := 0
var developer_placement_panel_update_count := 0
var developer_slot_overlay_cache_rebuild_count := 0
var developer_slot_overlap_audit_count := 0
var object_label_layout_rebuild_count := 0
var environment_snapshot_render_generation := 0
var developer_placement_authority_dirty := false
var developer_slot_family_filters := {
	"fixed": true,
	"event": false,
	"scenario": false,
	"exit": false,
	"all": false,
}

var _scenery: VenueScenery = VenueScenery.new(self)
var _actors: RoomActors = RoomActors.new(self)
var _games: GameFixtures = GameFixtures.new(self)
var _props: TravelAndEventProps = TravelAndEventProps.new(self)


func _ready() -> void:
	# Idle animation runs without pointer input.
	_arm_animation_heartbeat()
	resized.connect(_refresh_room_projection)
	_refresh_room_projection()
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	mouse_exited.connect(func(): bar_pointer = BarInteriorArt.NO_POINTER)
	_ensure_drunk_distortion_overlay()
	_ensure_developer_placement_panel()


func set_developer_placement_mode(enabled: bool) -> void:
	if developer_placement_mode == enabled or (enabled and PersistencePathsScript.distribution_build()):
		return
	if enabled and developer_slot_placement_mode:
		_finish_developer_slot_placement_edit()
		developer_slot_placement_mode = false
		developer_slot_selected_id = ""
		_restore_developer_slot_scene_objects()
	if not enabled:
		_finish_developer_placement_edit()
	developer_placement_mode = enabled
	_refresh_room_projection()
	_sync_room_names_button()
	_clear_developer_placement_undo_history(
		_developer_slot_snapshot_context_key(foundation_snapshot) if enabled else ""
	)
	_ensure_developer_placement_panel()
	_sync_developer_placement_panel_visibility()
	_update_developer_placement_panel()
	_invalidate_camera_target()
	_update_camera_target_if_needed()
	queue_redraw()
	if not enabled:
		_flush_deferred_developer_placement_authority()


func set_developer_slot_placement_mode(enabled: bool) -> void:
	if developer_slot_placement_mode == enabled or (enabled and PersistencePathsScript.distribution_build()):
		return
	if enabled and developer_placement_mode:
		clear_developer_placement_preview()
		developer_placement_mode = false
	if not enabled:
		_finish_developer_slot_placement_edit()
		developer_slot_selected_id = ""
	developer_slot_placement_mode = enabled
	_refresh_room_projection()
	_sync_room_names_button()
	_clear_developer_placement_undo_history(
		_developer_slot_snapshot_context_key(foundation_snapshot) if enabled else ""
	)
	_invalidate_developer_placement_geometry_caches()
	if developer_slot_filter_row != null:
		developer_slot_filter_row.visible = enabled
	if developer_slot_visibility_row != null:
		developer_slot_visibility_row.visible = enabled
	if developer_slot_context_label != null:
		developer_slot_context_label.visible = enabled
	if developer_slot_layer_row != null:
		developer_slot_layer_row.visible = enabled
	if enabled:
		developer_slot_show_empty_capacity = true
		developer_slot_show_runtime_reserves = true
		developer_slot_edit_shared_in_scenario = false
		_capture_developer_slot_scene_object_baseline()
	else:
		developer_slot_hovered_id = ""
		_restore_developer_slot_scene_objects()
	_ensure_developer_placement_panel()
	_configure_developer_slot_context(enabled)
	_sync_developer_placement_panel_visibility()
	_apply_authoring_slot_positions_to_scene_objects()
	_update_developer_placement_panel()
	_invalidate_camera_target()
	_update_camera_target_if_needed()
	queue_redraw()
	if not enabled:
		_flush_deferred_developer_placement_authority()


func set_developer_slot_placement_shortcut_enabled(enabled: bool) -> void:
	developer_slot_placement_shortcut_enabled = enabled and not PersistencePathsScript.distribution_build()


func developer_placement_snapshot() -> Dictionary:
	return {
		"enabled": developer_placement_mode,
		"panel_minimized": developer_placement_panel_minimized,
		"selected_object_id": selected_object_id,
		"dragging": developer_placement_dragging,
		"pending": developer_placement_pending_rect.has_area(),
		"valid": developer_placement_valid,
		"surface_id": developer_placement_surface_id,
		"overlap_ids": developer_placement_overlap_ids.duplicate(),
		"request": _developer_placement_request(),
		"undo_count": _developer_placement_undo_count(),
	}


func developer_slot_placement_snapshot() -> Dictionary:
	var review_status := _developer_slot_review_status()
	var selected_slot := _developer_slot(developer_slot_selected_id)
	return {
		"enabled": developer_slot_placement_mode,
		"panel_minimized": developer_placement_panel_minimized,
		"selected_slot_id": developer_slot_selected_id,
		"selected_object_scale": _developer_slot_object_scale(selected_slot) if not selected_slot.is_empty() else 1.0,
		"dragging": developer_slot_dragging,
		"pending": developer_slot_pending_rect.has_area(),
		"valid": developer_slot_valid,
		"overlap_ids": developer_slot_overlap_ids.duplicate(),
		"visible_slot_count": _developer_slots().size(),
		"total_slot_count": _developer_slots(true).size(),
		"family_filters": developer_slot_family_filters.duplicate(true),
		"active_family": _developer_slot_active_family(),
		"show_empty_capacity": developer_slot_show_empty_capacity,
		"show_runtime_reserves": developer_slot_show_runtime_reserves,
		"edit_shared_in_scenario": developer_slot_edit_shared_in_scenario,
		"hovered_slot_id": developer_slot_hovered_id,
		"preview_context": _developer_slot_preview_context(),
		"placement_progress": _copy_dictionary(foundation_snapshot.get("developer_placement_progress", {})),
		"required_review_families": review_status.get("required", []).duplicate(),
		"reviewed_families": review_status.get("reviewed", []).duplicate(),
		"missing_review_families": review_status.get("missing", []).duplicate(),
		"review_ready": bool(review_status.get("ready", false)),
		"marker_label_ids": _developer_slot_label_ids(),
		"overlap_summary": _developer_slot_overlap_summary(),
		"request": _developer_slot_placement_request(),
		"undo_count": _developer_placement_undo_count(),
	}


func set_developer_slot_family_visible(family: String, visible: bool) -> void:
	var normalized_family := family.strip_edges().to_lower()
	if normalized_family not in SLOT_FILTER_OPTIONS:
		return
	if visible and normalized_family != "all" and not _developer_slot_family_available(normalized_family):
		return
	if not visible and bool(developer_slot_family_filters.get(normalized_family, false)):
		return
	if visible:
		_ensure_developer_slot_review_context()
		if normalized_family == "all":
			for family_value in SLOT_FAMILIES:
				var reviewed_family := str(family_value)
				if _developer_slot_family_available(reviewed_family):
					developer_slot_reviewed_families[reviewed_family] = true
		else:
			developer_slot_reviewed_families[normalized_family] = true
		for family_value in SLOT_FAMILIES:
			var candidate_family := str(family_value)
			developer_slot_family_filters[candidate_family] = normalized_family == "all" \
				and _developer_slot_family_available(candidate_family) \
				or candidate_family == normalized_family
		developer_slot_family_filters["all"] = normalized_family == "all"
		if _developer_slot_has_active_scenario():
			set_developer_slot_edit_shared_in_scenario(normalized_family != "scenario")
	for family_value in SLOT_FILTER_OPTIONS:
		var candidate_family := str(family_value)
		var button_value: Variant = developer_slot_filter_buttons.get(candidate_family)
		if button_value is BaseButton:
			(button_value as BaseButton).set_pressed_no_signal(bool(developer_slot_family_filters.get(candidate_family, false)))
	_invalidate_developer_slot_derived_caches()
	var selected := _developer_slot(developer_slot_selected_id)
	if not selected.is_empty() and not _developer_slot_visible_in_preview(selected):
		_finish_developer_slot_placement_edit()
		developer_slot_selected_id = ""
	developer_slot_hovered_id = ""
	_update_developer_placement_panel()
	queue_redraw()


func set_developer_slot_show_empty_capacity(visible: bool) -> void:
	developer_slot_show_empty_capacity = visible
	_invalidate_developer_slot_derived_caches()
	if developer_slot_show_empty_button != null:
		developer_slot_show_empty_button.set_pressed_no_signal(visible)
	_prune_hidden_developer_slot_selection()
	_update_developer_placement_panel()
	queue_redraw()


func set_developer_slot_show_runtime_reserves(visible: bool) -> void:
	developer_slot_show_runtime_reserves = visible
	_invalidate_developer_slot_derived_caches()
	if developer_slot_show_reserves_button != null:
		developer_slot_show_reserves_button.set_pressed_no_signal(visible)
	_prune_hidden_developer_slot_selection()
	_update_developer_placement_panel()
	queue_redraw()


func set_developer_slot_edit_shared_in_scenario(enabled: bool) -> void:
	if not _developer_slot_has_active_scenario():
		enabled = false
	if developer_slot_edit_shared_in_scenario == enabled:
		return
	var selected := _developer_slot(developer_slot_selected_id)
	if not selected.is_empty() and _developer_slot_scope(selected) == "room_shared":
		_finish_developer_slot_placement_edit()
	developer_slot_edit_shared_in_scenario = enabled
	_invalidate_developer_slot_derived_caches()
	if developer_slot_edit_shared_button != null:
		developer_slot_edit_shared_button.set_pressed_no_signal(enabled)
	_update_developer_placement_panel()
	queue_redraw()


func _configure_developer_slot_context(reset_family: bool) -> void:
	var exact_scenario := _developer_slot_has_active_scenario()
	if not exact_scenario and bool(developer_slot_family_filters.get("scenario", false)):
		reset_family = true
	if reset_family:
		developer_slot_show_empty_capacity = true
		developer_slot_show_runtime_reserves = true
		developer_slot_edit_shared_in_scenario = false
	elif not exact_scenario:
		developer_slot_edit_shared_in_scenario = false
	if developer_slot_show_empty_button != null:
		developer_slot_show_empty_button.set_pressed_no_signal(developer_slot_show_empty_capacity)
	if developer_slot_show_reserves_button != null:
		developer_slot_show_reserves_button.set_pressed_no_signal(developer_slot_show_runtime_reserves)
	if developer_slot_edit_shared_button != null:
		developer_slot_edit_shared_button.visible = developer_slot_placement_mode and exact_scenario
		developer_slot_edit_shared_button.set_pressed_no_signal(developer_slot_edit_shared_in_scenario)
	for family_value in SLOT_FILTER_OPTIONS:
		var family := str(family_value)
		var button_value: Variant = developer_slot_filter_buttons.get(family)
		if button_value is BaseButton:
			var available := family == "all" or _developer_slot_family_available(family)
			(button_value as BaseButton).visible = available
			(button_value as BaseButton).disabled = not available
	if not reset_family:
		return
	var preferred_family := "scenario" if exact_scenario else "fixed"
	for family_value in SLOT_FAMILIES:
		var family := str(family_value)
		developer_slot_family_filters[family] = family == preferred_family
		var button_value: Variant = developer_slot_filter_buttons.get(family)
		if button_value is BaseButton:
			(button_value as BaseButton).set_pressed_no_signal(family == preferred_family)
	developer_slot_family_filters["all"] = false
	var all_button_value: Variant = developer_slot_filter_buttons.get("all")
	if all_button_value is BaseButton:
		(all_button_value as BaseButton).set_pressed_no_signal(false)
	developer_slot_selected_id = ""
	developer_slot_hovered_id = ""
	developer_slot_review_context_key = _developer_slot_snapshot_context_key(foundation_snapshot)
	developer_slot_reviewed_families.clear()
	developer_slot_reviewed_families[preferred_family] = true
	_invalidate_developer_slot_derived_caches()


func _ensure_developer_slot_review_context() -> void:
	var context_key := _developer_slot_snapshot_context_key(foundation_snapshot)
	if context_key == developer_slot_review_context_key:
		return
	developer_slot_review_context_key = context_key
	developer_slot_reviewed_families.clear()


func _developer_slot_required_review_families() -> Array[String]:
	var required: Array[String] = []
	if _developer_slot_has_active_scenario():
		required.append("scenario")
		return required
	for family_value in SLOT_FAMILIES:
		var family := str(family_value)
		if int(_developer_slot_family_counts(family).get("total", 0)) > 0:
			required.append(family)
	return required


func _developer_slot_review_status() -> Dictionary:
	_ensure_developer_slot_review_context()
	var required := _developer_slot_required_review_families()
	var reviewed: Array[String] = []
	var missing: Array[String] = []
	for family in required:
		if bool(developer_slot_reviewed_families.get(family, false)):
			reviewed.append(family)
		else:
			missing.append(family)
	return {
		"required": required,
		"reviewed": reviewed,
		"missing": missing,
		"ready": missing.is_empty(),
	}


func _developer_slot_has_active_scenario() -> bool:
	return not EnvironmentPlacementScript.active_scenario_id(foundation_snapshot).is_empty()


func _developer_slot_family_available(family: String) -> bool:
	var normalized_family := family.strip_edges().to_lower()
	return normalized_family in SLOT_FAMILIES \
		and (normalized_family != "scenario" or _developer_slot_has_active_scenario())


func _developer_slot_scope(slot: Dictionary) -> String:
	return "scenario_local" if bool(slot.get("scenario_instance", false)) else "room_shared"


func _developer_slot_is_editable(slot: Dictionary) -> bool:
	if slot.is_empty() or not _developer_slot_family_available(_developer_slot_family(slot)):
		return false
	if _developer_slot_scope(slot) == "scenario_local":
		return not slot.is_empty()
	return not _developer_slot_has_active_scenario() or developer_slot_edit_shared_in_scenario


func _developer_slot_hidden_detail_count() -> int:
	var result := 0
	for slot_value in _developer_slots(true):
		if not _developer_slot_visible_by_detail(slot_value as Dictionary):
			result += 1
	return result


func _prune_hidden_developer_slot_selection() -> void:
	var selected := _developer_slot(developer_slot_selected_id)
	if not selected.is_empty() and not _developer_slot_visible_in_preview(selected):
		_finish_developer_slot_placement_edit()
		developer_slot_selected_id = ""
	var hovered := _developer_slot(developer_slot_hovered_id)
	if not hovered.is_empty() and not _developer_slot_visible_in_preview(hovered):
		developer_slot_hovered_id = ""


func clear_developer_placement_preview(refresh_panel: bool = true, redraw: bool = true) -> void:
	developer_placement_dragging = false
	developer_drag_redraw_pending = false
	developer_placement_original_rect = Rect2()
	developer_placement_pending_rect = Rect2()
	developer_placement_valid = false
	developer_placement_surface_id = ""
	developer_placement_overlap_ids.clear()
	if refresh_panel:
		_update_developer_placement_panel()
	if redraw:
		queue_redraw()


func clear_developer_slot_placement_preview(refresh_panel: bool = true, redraw: bool = true) -> void:
	developer_slot_dragging = false
	developer_drag_redraw_pending = false
	developer_slot_drag_offset = Vector2.ZERO
	developer_slot_original_rect = Rect2()
	developer_slot_pending_rect = Rect2()
	developer_slot_pending_position = Vector2.ZERO
	developer_slot_valid = false
	developer_slot_overlap_ids.clear()
	if refresh_panel:
		_update_developer_placement_panel()
	if redraw:
		queue_redraw()


func _flush_deferred_developer_placement_authority() -> void:
	if not developer_placement_authority_dirty:
		return
	developer_placement_refresh_requested.emit()


func acknowledge_developer_placement_authority_refresh() -> void:
	developer_placement_authority_dirty = false


func _invalidate_developer_placement_geometry_caches() -> void:
	# Replace shared cached maps instead of mutating them.
	developer_placement_surface_map_cache = {}
	developer_placement_surface_map_cache_valid = false
	room_surface_slots_by_id_cache.clear()
	room_surface_counters_by_id_cache.clear()
	room_foreground_counters_cache = []
	room_surface_draw_cache_valid = false
	developer_slots_cache = []
	developer_slots_by_id_cache.clear()
	developer_slot_rects_by_id_cache.clear()
	developer_slot_positions_by_id_cache.clear()
	developer_slots_cache_valid = false
	_invalidate_developer_slot_derived_caches()


func _invalidate_developer_slot_derived_caches() -> void:
	developer_available_slots_cache = []
	developer_available_slots_cache_valid = false
	developer_visible_slots_cache = []
	developer_visible_slots_cache_valid = false
	developer_slot_overlay_rows_cache = []
	developer_slot_overlay_cache_valid = false
	developer_slot_overlap_summary_cache.clear()
	developer_slot_overlap_summary_cache_valid = false


func _ensure_developer_placement_panel() -> void:
	if developer_placement_panel != null or PersistencePathsScript.distribution_build():
		return
	developer_placement_panel = PanelContainer.new()
	developer_placement_panel.name = "DeveloperPlacementPanel"
	developer_placement_panel.position = Vector2.ONE * DEVELOPER_PANEL_MARGIN
	developer_placement_panel.custom_minimum_size = Vector2.ZERO
	developer_placement_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	developer_placement_panel.clip_contents = true
	developer_placement_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#090b18f2")
	panel_style.border_color = Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.82)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		panel_style.set_content_margin(side, 8.0)
	developer_placement_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(developer_placement_panel)

	developer_placement_restore_button = Button.new()
	developer_placement_restore_button.name = "RestoreDeveloperPlacementPanel"
	developer_placement_restore_button.text = "Placement Menu"
	developer_placement_restore_button.custom_minimum_size = Vector2(DEVELOPER_PANEL_RESTORE_MIN_WIDTH, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_placement_restore_button.tooltip_text = "Restore the placement menu. (F2)"
	developer_placement_restore_button.visible = false
	developer_placement_restore_button.pressed.connect(_restore_developer_placement_panel)
	add_child(developer_placement_restore_button)

	developer_placement_panel_shell = VBoxContainer.new()
	developer_placement_panel_shell.name = "DeveloperPlacementPanelShell"
	developer_placement_panel_shell.mouse_filter = Control.MOUSE_FILTER_PASS
	developer_placement_panel_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_placement_panel_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	developer_placement_panel_shell.add_theme_constant_override("separation", 4)
	developer_placement_panel.add_child(developer_placement_panel_shell)

	developer_placement_panel_header = HBoxContainer.new()
	developer_placement_panel_header.name = "DeveloperPlacementPanelHeader"
	developer_placement_panel_header.mouse_filter = Control.MOUSE_FILTER_PASS
	developer_placement_panel_header.custom_minimum_size.y = DEVELOPER_PANEL_CONTROL_HEIGHT
	developer_placement_panel_header.add_theme_constant_override("separation", 6)
	developer_placement_panel_shell.add_child(developer_placement_panel_header)
	var panel_title := Label.new()
	panel_title.name = "DeveloperPlacementPanelTitle"
	panel_title.text = "SLOT PLACEMENT (F1)"
	panel_title.tooltip_text = "Ctrl+Z undoes the latest placement change in this layout."
	panel_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_title.add_theme_color_override("font_color", C_CYAN)
	developer_placement_panel_header.add_child(panel_title)
	developer_placement_minimize_button = Button.new()
	developer_placement_minimize_button.name = "MinimizeDeveloperPlacementPanel"
	developer_placement_minimize_button.text = "Hide (F2)"
	developer_placement_minimize_button.custom_minimum_size = Vector2(112.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_placement_minimize_button.tooltip_text = "Hide this menu so objects underneath it can be selected. (F2 restores it.)"
	developer_placement_minimize_button.pressed.connect(_minimize_developer_placement_panel)
	developer_placement_panel_header.add_child(developer_placement_minimize_button)

	developer_placement_content = MarginContainer.new()
	developer_placement_content.name = "DeveloperPlacementContent"
	developer_placement_content.mouse_filter = Control.MOUSE_FILTER_PASS
	developer_placement_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_placement_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	developer_placement_panel_shell.add_child(developer_placement_content)

	developer_placement_stack = VBoxContainer.new()
	developer_placement_stack.name = "DeveloperPlacementStack"
	developer_placement_stack.mouse_filter = Control.MOUSE_FILTER_PASS
	developer_placement_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_placement_stack.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	developer_placement_stack.add_theme_constant_override("separation", 4)
	developer_placement_content.add_child(developer_placement_stack)
	var stack := developer_placement_stack

	developer_slot_filter_row = HBoxContainer.new()
	developer_slot_filter_row.name = "SlotFamilyFilters"
	developer_slot_filter_row.custom_minimum_size.y = DEVELOPER_PANEL_CONTROL_HEIGHT
	developer_slot_filter_row.add_theme_constant_override("separation", 4)
	developer_slot_filter_row.visible = developer_slot_placement_mode
	stack.add_child(developer_slot_filter_row)
	developer_slot_family_button_group = ButtonGroup.new()
	developer_slot_family_button_group.allow_unpress = false
	for family_value in SLOT_FILTER_OPTIONS:
		var family := str(family_value)
		var button := Button.new()
		button.name = "%sSlots" % family.capitalize()
		button.text = "All" if family == "all" else family.capitalize()
		button.toggle_mode = true
		button.button_group = developer_slot_family_button_group
		button.button_pressed = bool(developer_slot_family_filters.get(family, true))
		button.custom_minimum_size = Vector2(DEVELOPER_PANEL_FILTER_MIN_WIDTH, DEVELOPER_PANEL_CONTROL_HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_stretch_ratio = 1.0
		button.tooltip_text = "Show every available slot family together." if family == "all" else "Show only %s.* authoring slots." % family
		button.add_theme_color_override("font_color", _developer_slot_family_color(family))
		button.toggled.connect(_on_developer_slot_family_filter_toggled.bind(family))
		developer_slot_filter_buttons[family] = button
		developer_slot_filter_row.add_child(button)

	developer_slot_visibility_row = HBoxContainer.new()
	developer_slot_visibility_row.name = "SlotVisibilityFilters"
	developer_slot_visibility_row.custom_minimum_size.y = DEVELOPER_PANEL_CONTROL_HEIGHT
	developer_slot_visibility_row.add_theme_constant_override("separation", 4)
	developer_slot_visibility_row.visible = developer_slot_placement_mode
	stack.add_child(developer_slot_visibility_row)
	developer_slot_show_empty_button = CheckBox.new()
	developer_slot_show_empty_button.name = "ShowEmptyCapacity"
	developer_slot_show_empty_button.text = "Empty slots"
	developer_slot_show_empty_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_slot_show_empty_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_slot_show_empty_button.size_flags_stretch_ratio = 1.0
	developer_slot_show_empty_button.button_pressed = developer_slot_show_empty_capacity
	developer_slot_show_empty_button.tooltip_text = "Show unused capacity in the active family. Required missing positions stay visible."
	developer_slot_show_empty_button.toggled.connect(set_developer_slot_show_empty_capacity)
	developer_slot_visibility_row.add_child(developer_slot_show_empty_button)
	developer_slot_show_reserves_button = CheckBox.new()
	developer_slot_show_reserves_button.name = "ShowRuntimeReserves"
	developer_slot_show_reserves_button.text = "Reserves"
	developer_slot_show_reserves_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_slot_show_reserves_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_slot_show_reserves_button.size_flags_stretch_ratio = 1.0
	developer_slot_show_reserves_button.button_pressed = developer_slot_show_runtime_reserves
	developer_slot_show_reserves_button.tooltip_text = "Show positions reserved for delivery and other runtime-injected content."
	developer_slot_show_reserves_button.toggled.connect(set_developer_slot_show_runtime_reserves)
	developer_slot_visibility_row.add_child(developer_slot_show_reserves_button)
	developer_slot_edit_shared_button = CheckBox.new()
	developer_slot_edit_shared_button.name = "EditSharedRoomSlots"
	developer_slot_edit_shared_button.text = "Shared room"
	developer_slot_edit_shared_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_slot_edit_shared_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_slot_edit_shared_button.size_flags_stretch_ratio = 1.0
	developer_slot_edit_shared_button.button_pressed = developer_slot_edit_shared_in_scenario
	developer_slot_edit_shared_button.tooltip_text = "Exact scenarios normally lock room-shared fixed, event, reserve, and exit positions. Enable only to deliberately change the base room; doing so resets completion for that room and all of its scenarios."
	developer_slot_edit_shared_button.toggled.connect(set_developer_slot_edit_shared_in_scenario)
	developer_slot_edit_shared_button.visible = developer_slot_placement_mode and _developer_slot_has_active_scenario()
	developer_slot_visibility_row.add_child(developer_slot_edit_shared_button)

	developer_slot_context_label = Label.new()
	developer_slot_context_label.name = "SlotPreviewContext"
	developer_slot_context_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	developer_slot_context_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	developer_slot_context_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	developer_slot_context_label.custom_minimum_size.y = DEVELOPER_PANEL_INFO_HEIGHT
	developer_slot_context_label.max_lines_visible = 4
	developer_slot_context_label.visible = developer_slot_placement_mode
	stack.add_child(developer_slot_context_label)

	developer_placement_label = Label.new()
	developer_placement_label.name = "PlacementSelectionSummary"
	developer_placement_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	developer_placement_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	developer_placement_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	developer_placement_label.custom_minimum_size.y = DEVELOPER_PANEL_INFO_HEIGHT
	developer_placement_label.max_lines_visible = 4
	developer_placement_label.text = "PLACEMENT\nNo marker selected\nDrag a marker to reposition it.\nLock saves the pending position."
	stack.add_child(developer_placement_label)

	developer_slot_layer_row = HBoxContainer.new()
	developer_slot_layer_row.name = "SlotDrawLayers"
	developer_slot_layer_row.custom_minimum_size.y = DEVELOPER_PANEL_CONTROL_HEIGHT
	developer_slot_layer_row.add_theme_constant_override("separation", 4)
	developer_slot_layer_row.tooltip_text = "Choose whether occupants of this slot draw behind, within, or in front of normal room objects."
	developer_slot_layer_row.visible = developer_slot_placement_mode
	stack.add_child(developer_slot_layer_row)
	developer_slot_layer_button_group = ButtonGroup.new()
	developer_slot_layer_button_group.allow_unpress = false
	for layer_name_value in ["behind", "standard", "front"]:
		var layer_name := str(layer_name_value)
		var layer_button := Button.new()
		layer_button.name = "%sDrawLayer" % layer_name.capitalize()
		layer_button.text = layer_name.capitalize()
		layer_button.toggle_mode = true
		layer_button.button_group = developer_slot_layer_button_group
		layer_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
		layer_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		layer_button.size_flags_stretch_ratio = 1.0
		layer_button.disabled = true
		layer_button.tooltip_text = "%s draw layer (%d). Higher layers appear above lower layers." % [layer_name.capitalize(), int(SLOT_DRAW_LAYERS.get(layer_name, 0))]
		layer_button.toggled.connect(_on_developer_slot_layer_toggled.bind(layer_name))
		developer_slot_layer_buttons[layer_name] = layer_button
		developer_slot_layer_row.add_child(layer_button)
	var size_label := Label.new()
	size_label.name = "SlotObjectSizeLabel"
	size_label.text = "Size"
	size_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	size_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	size_label.custom_minimum_size = Vector2(34.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	size_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	developer_slot_layer_row.add_child(size_label)
	developer_slot_scale_decrease_button = Button.new()
	developer_slot_scale_decrease_button.name = "DecreaseSlotObjectSize"
	UIArtScript.apply_control_icon(developer_slot_scale_decrease_button, "decrease", "Decrease object size", 18, true)
	developer_slot_scale_decrease_button.custom_minimum_size = Vector2(38.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_slot_scale_decrease_button.tooltip_text = "Make the selected slot's object 10% smaller."
	developer_slot_scale_decrease_button.disabled = true
	developer_slot_scale_decrease_button.pressed.connect(_adjust_developer_slot_scale.bind(-SLOT_OBJECT_SCALE_STEP))
	developer_slot_layer_row.add_child(developer_slot_scale_decrease_button)
	developer_slot_scale_reset_button = Button.new()
	developer_slot_scale_reset_button.name = "ResetSlotObjectSize"
	developer_slot_scale_reset_button.text = "100%"
	developer_slot_scale_reset_button.custom_minimum_size = Vector2(58.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_slot_scale_reset_button.tooltip_text = "Current object size. Press to restore 100%."
	developer_slot_scale_reset_button.disabled = true
	developer_slot_scale_reset_button.pressed.connect(_set_developer_slot_scale.bind(1.0))
	developer_slot_layer_row.add_child(developer_slot_scale_reset_button)
	developer_slot_scale_increase_button = Button.new()
	developer_slot_scale_increase_button.name = "IncreaseSlotObjectSize"
	UIArtScript.apply_control_icon(developer_slot_scale_increase_button, "increase", "Increase object size", 18, true)
	developer_slot_scale_increase_button.custom_minimum_size = Vector2(38.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_slot_scale_increase_button.tooltip_text = "Make the selected slot's object 10% larger."
	developer_slot_scale_increase_button.disabled = true
	developer_slot_scale_increase_button.pressed.connect(_adjust_developer_slot_scale.bind(SLOT_OBJECT_SCALE_STEP))
	developer_slot_layer_row.add_child(developer_slot_scale_increase_button)

	var layout_actions := HBoxContainer.new()
	layout_actions.name = "LayoutActions"
	layout_actions.custom_minimum_size.y = DEVELOPER_PANEL_CONTROL_HEIGHT
	layout_actions.add_theme_constant_override("separation", 4)
	stack.add_child(layout_actions)
	developer_layout_save_next_button = Button.new()
	developer_layout_save_next_button.name = "SaveAndLoadNextLayout"
	developer_layout_save_next_button.text = "Save & Load Next Missing"
	developer_layout_save_next_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_layout_save_next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_layout_save_next_button.size_flags_stretch_ratio = 1.0
	developer_layout_save_next_button.tooltip_text = "Save this reviewed layout, then immediately generate the next missing environment/scenario layout."
	developer_layout_save_next_button.visible = developer_slot_placement_mode
	developer_layout_save_next_button.pressed.connect(_save_and_load_next_developer_slot_layout)
	layout_actions.add_child(developer_layout_save_next_button)
	developer_layout_save_button = Button.new()
	developer_layout_save_button.name = "SaveCurrentLayout"
	developer_layout_save_button.text = "Save Current Layout"
	developer_layout_save_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_layout_save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_layout_save_button.size_flags_stretch_ratio = 1.0
	developer_layout_save_button.tooltip_text = "Save every active slot position for this exact environment and scenario layout, then update completion coverage."
	developer_layout_save_button.visible = developer_slot_placement_mode
	developer_layout_save_button.pressed.connect(_save_current_developer_slot_layout)
	layout_actions.add_child(developer_layout_save_button)

	var actions := HBoxContainer.new()
	actions.name = "PlacementActions"
	actions.custom_minimum_size.y = DEVELOPER_PANEL_CONTROL_HEIGHT
	actions.add_theme_constant_override("separation", 4)
	stack.add_child(actions)
	developer_placement_lock_button = Button.new()
	developer_placement_lock_button.text = "Lock"
	developer_placement_lock_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_placement_lock_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_placement_lock_button.size_flags_stretch_ratio = 1.0
	developer_placement_lock_button.tooltip_text = "Save the current object or four-family slot position."
	developer_placement_lock_button.pressed.connect(_lock_active_developer_placement)
	actions.add_child(developer_placement_lock_button)
	var cancel_button := Button.new()
	cancel_button.name = "CancelPlacement"
	cancel_button.text = "Cancel"
	cancel_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_button.size_flags_stretch_ratio = 1.0
	cancel_button.pressed.connect(_cancel_active_developer_placement_preview)
	actions.add_child(cancel_button)
	developer_placement_reset_button = Button.new()
	developer_placement_reset_button.text = "Reset"
	developer_placement_reset_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_placement_reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_placement_reset_button.size_flags_stretch_ratio = 1.0
	developer_placement_reset_button.tooltip_text = "Remove the local override for this room/object pair."
	developer_placement_reset_button.pressed.connect(_reset_active_developer_placement)
	actions.add_child(developer_placement_reset_button)
	var project_actions := HBoxContainer.new()
	project_actions.name = "ProjectActions"
	project_actions.mouse_filter = Control.MOUSE_FILTER_PASS
	project_actions.custom_minimum_size.y = DEVELOPER_PANEL_CONTROL_HEIGHT
	project_actions.add_theme_constant_override("separation", 4)
	stack.add_child(project_actions)
	developer_placement_promote_button = Button.new()
	developer_placement_promote_button.name = "SavePlacementToProject"
	developer_placement_promote_button.text = "Save to Project"
	developer_placement_promote_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_placement_promote_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_placement_promote_button.size_flags_stretch_ratio = 1.0
	developer_placement_promote_button.tooltip_text = "Lock the pending position and promote all locked positions into a writable source checkout."
	developer_placement_promote_button.pressed.connect(_save_active_developer_placement_to_project)
	developer_placement_promote_button.visible = not PersistencePathsScript.distribution_build()
	project_actions.add_child(developer_placement_promote_button)
	developer_placement_export_button = Button.new()
	developer_placement_export_button.name = "ExportPlacementReport"
	developer_placement_export_button.text = "Export Report"
	developer_placement_export_button.custom_minimum_size = Vector2(0.0, DEVELOPER_PANEL_CONTROL_HEIGHT)
	developer_placement_export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	developer_placement_export_button.size_flags_stretch_ratio = 1.0
	developer_placement_export_button.tooltip_text = "Lock the pending position and export the complete effective placement authority to a shareable JSON report. Works from an EXE build."
	developer_placement_export_button.pressed.connect(_export_active_developer_placement_report)
	project_actions.add_child(developer_placement_export_button)
	_apply_developer_panel_fixed_metrics(developer_placement_panel)
	_apply_developer_panel_fixed_metrics(developer_placement_restore_button)
	_sync_developer_placement_panel_visibility()
	_update_developer_placement_panel()
	_queue_developer_placement_panel_layout()


func _apply_developer_panel_fixed_metrics(node: Node) -> void:
	var control := node as Control
	if control != null and (control is Label or control is BaseButton):
		control.add_theme_font_size_override("font_size", DEVELOPER_PANEL_FONT_SIZE)
	if control is BaseButton:
		control.custom_minimum_size.y = DEVELOPER_PANEL_CONTROL_HEIGHT
	for child in node.get_children():
		_apply_developer_panel_fixed_metrics(child)


func _developer_placement_mode_active() -> bool:
	return developer_placement_mode or developer_slot_placement_mode


func _sync_developer_placement_panel_visibility() -> void:
	var active := _developer_placement_mode_active()
	if not active:
		developer_placement_panel_minimized = false
	if developer_placement_panel != null:
		developer_placement_panel.visible = active and not developer_placement_panel_minimized
	if developer_placement_restore_button != null:
		developer_placement_restore_button.visible = active and developer_placement_panel_minimized
	_queue_developer_placement_panel_layout()


func _set_developer_placement_panel_minimized(minimized: bool) -> void:
	developer_placement_panel_minimized = minimized and _developer_placement_mode_active()
	_sync_developer_placement_panel_visibility()


func _minimize_developer_placement_panel() -> void:
	_set_developer_placement_panel_minimized(true)
	if developer_placement_restore_button != null:
		developer_placement_restore_button.grab_focus()


func _restore_developer_placement_panel() -> void:
	_set_developer_placement_panel_minimized(false)
	if developer_placement_minimize_button != null:
		developer_placement_minimize_button.grab_focus()


func _toggle_developer_placement_panel_minimized() -> void:
	if developer_placement_panel_minimized:
		_restore_developer_placement_panel()
	else:
		_minimize_developer_placement_panel()


func _queue_developer_placement_panel_layout() -> void:
	if developer_placement_panel_layout_queued or not is_inside_tree() or not _developer_placement_mode_active():
		return
	developer_placement_panel_layout_queued = true
	call_deferred("_layout_developer_placement_panel")


func _layout_developer_placement_panel() -> void:
	developer_placement_panel_layout_queued = false
	if not _developer_placement_mode_active() or developer_placement_panel == null \
			or developer_placement_content == null or developer_placement_stack == null:
		return
	_apply_developer_panel_fixed_metrics(developer_placement_panel)
	_apply_developer_panel_fixed_metrics(developer_placement_restore_button)
	var available_size := Vector2(
		maxf(0.0, size.x - DEVELOPER_PANEL_MARGIN * 2.0),
		maxf(0.0, size.y - DEVELOPER_PANEL_MARGIN * 2.0)
	)
	if available_size.x <= 0.0 or available_size.y <= 0.0:
		return
	if developer_placement_restore_button != null:
		var restore_size := Vector2(
			minf(DEVELOPER_PANEL_RESTORE_MIN_WIDTH, available_size.x),
			minf(DEVELOPER_PANEL_CONTROL_HEIGHT, available_size.y)
		)
		developer_placement_restore_button.size = restore_size
		developer_placement_restore_button.position = Vector2(
			maxf(DEVELOPER_PANEL_MARGIN, size.x - DEVELOPER_PANEL_MARGIN - restore_size.x),
			DEVELOPER_PANEL_MARGIN
		)
	var panel_width := minf(maxf(DEVELOPER_PANEL_MIN_WIDTH, DEVELOPER_PANEL_PREFERRED_WIDTH), available_size.x)
	var panel_height := minf(DEVELOPER_PANEL_FIXED_HEIGHT, available_size.y)
	developer_placement_panel.position = Vector2.ONE * DEVELOPER_PANEL_MARGIN
	developer_placement_panel.custom_minimum_size = Vector2.ZERO
	developer_placement_panel.size = Vector2(maxf(1.0, panel_width), maxf(1.0, panel_height))


func _on_developer_slot_family_filter_toggled(pressed: bool, family: String) -> void:
	if pressed:
		set_developer_slot_family_visible(family, true)


func _update_developer_placement_panel() -> void:
	if developer_placement_panel == null or developer_placement_label == null:
		return
	developer_placement_panel_update_count += 1
	_sync_developer_placement_panel_visibility()
	_queue_developer_placement_panel_layout()
	if developer_layout_save_button != null:
		developer_layout_save_button.visible = developer_slot_placement_mode
	if developer_layout_save_next_button != null:
		var progress := _copy_dictionary(foundation_snapshot.get("developer_placement_progress", {}))
		developer_layout_save_next_button.visible = developer_slot_placement_mode and bool(progress.get("practice_session", false))
	if developer_placement_promote_button != null:
		developer_placement_promote_button.visible = not PersistencePathsScript.distribution_build()
	if developer_slot_placement_mode:
		if developer_slot_filter_row != null:
			developer_slot_filter_row.visible = true
		if developer_slot_visibility_row != null:
			developer_slot_visibility_row.visible = true
		if developer_slot_context_label != null:
			developer_slot_context_label.visible = true
		if developer_slot_layer_row != null:
			developer_slot_layer_row.visible = true
		_update_developer_slot_placement_panel()
		return
	if developer_slot_filter_row != null:
		developer_slot_filter_row.visible = false
	if developer_slot_visibility_row != null:
		developer_slot_visibility_row.visible = false
	if developer_slot_context_label != null:
		developer_slot_context_label.visible = false
	if developer_slot_layer_row != null:
		developer_slot_layer_row.visible = false
	var object_data := _scene_object(selected_object_id)
	if object_data.is_empty():
		developer_placement_label.text = "Placement mode: drag an object; release to keep it. Right-click or Escape cancels. F2 hides this panel."
		developer_placement_lock_button.disabled = true
		developer_placement_reset_button.disabled = true
		return
	var identity := _developer_placement_identity(object_data)
	var status_text := "unchanged"
	if developer_placement_pending_rect.has_area():
		status_text = "on %s" % developer_placement_surface_id if not developer_placement_surface_id.is_empty() else "free placement"
		if not developer_placement_overlap_ids.is_empty():
			var shown_overlaps := developer_placement_overlap_ids.slice(0, mini(3, developer_placement_overlap_ids.size()))
			status_text += "; overlaps %s" % ", ".join(shown_overlaps)
			if developer_placement_overlap_ids.size() > shown_overlaps.size():
				status_text += " +%d" % (developer_placement_overlap_ids.size() - shown_overlaps.size())
	var target_label := str(identity.get("slot_id", selected_object_id))
	if not str(identity.get("category", "")).is_empty():
		target_label = "%s category slot %d" % [str(identity.get("category", "")).capitalize(), int(identity.get("category_index", 0)) + 1]
	developer_placement_label.text = "%s | %s\n%s | %s" % [
		str(foundation_snapshot.get("archetype_id", environment_id)),
		str(foundation_snapshot.get("current_layer_id", foundation_snapshot.get("layer_id", "main"))),
		target_label,
		status_text,
	]
	developer_placement_lock_button.disabled = not developer_placement_pending_rect.has_area() or not developer_placement_valid
	developer_placement_reset_button.disabled = false


func _update_developer_slot_placement_panel() -> void:
	var review_status := _developer_slot_review_status()
	var progress := _copy_dictionary(foundation_snapshot.get("developer_placement_progress", {}))
	_update_developer_slot_filter_labels()
	var review_ready := bool(review_status.get("ready", false))
	if developer_layout_save_button != null:
		developer_layout_save_button.disabled = not review_ready
	if developer_layout_save_next_button != null:
		developer_layout_save_next_button.disabled = not review_ready
	var preview_context := _developer_slot_preview_context()
	if developer_slot_context_label != null:
		var context_name := str(preview_context.get("label", "No active scenario")).trim_prefix("Active preview: ")
		var layout_id := str(progress.get("layout_id", "")).strip_edges()
		if not layout_id.is_empty():
			context_name = layout_id
		var context_lines: Array[String] = ["CONTEXT | %s" % context_name]
		if _developer_slot_has_active_scenario():
			if developer_slot_edit_shared_in_scenario:
				context_lines.append("SCOPE | Scenario + shared room (room progress resets)")
			else:
				context_lines.append("SCOPE | Scenario slots; shared room is locked")
		else:
			context_lines.append("SCOPE | Shared room; applies to every scenario")
		var reviewed_families: Array = review_status.get("reviewed", [])
		var missing_review_families: Array = review_status.get("missing", [])
		var review_line := "REVIEW | READY | %s" % ", ".join(reviewed_families)
		if not missing_review_families.is_empty():
			review_line = "REVIEW | TODO | %s" % ", ".join(missing_review_families)
		var overlap_summary := _developer_slot_overlap_summary()
		var issue_parts: Array[String] = []
		var active_overlap_count := int(overlap_summary.get("active_count", 0))
		if active_overlap_count > 0:
			issue_parts.append("%d active overlap(s)" % active_overlap_count)
		var alternative_overlap_count := int(overlap_summary.get("alternative_count", 0))
		if alternative_overlap_count > 0:
			issue_parts.append("%d allowed alternative(s)" % alternative_overlap_count)
		var hidden_detail_count := _developer_slot_hidden_detail_count()
		if hidden_detail_count > 0:
			issue_parts.append("%d hidden marker(s)" % hidden_detail_count)
		if not issue_parts.is_empty():
			review_line += " | %s" % ", ".join(issue_parts)
		context_lines.append(review_line)
		var progress_line := "PROGRESS | Local draft"
		if not progress.is_empty():
			var saved_label := "SAVED" if bool(progress.get("saved", false)) else "NOT SAVED"
			progress_line = "PROGRESS | %s | %d/%d saved | %d left" % [
				saved_label,
				int(progress.get("saved_layout_count", 0)),
				int(progress.get("expected_layout_count", 0)),
				int(progress.get("missing_layout_count", 0)),
			]
			var next_missing := str(progress.get("next_missing_layout_id", "")).strip_edges()
			if not next_missing.is_empty() and not bool(progress.get("complete", false)):
				progress_line += " | Next: %s" % next_missing
		context_lines.append(progress_line)
		developer_slot_context_label.text = "\n".join(context_lines)
		developer_slot_context_label.tooltip_text = "\n".join(context_lines)
	var family := _developer_slot_active_family()
	var family_counts := _developer_slot_family_counts(family)
	var count_summary := "%s %d/%d shown" % [
		family.capitalize(),
		int(family_counts.get("visible", 0)),
		int(family_counts.get("total", 0)),
	]
	var slot := _developer_slot(developer_slot_selected_id)
	var showing_hover := false
	if slot.is_empty():
		slot = _developer_slot(developer_slot_hovered_id)
		showing_hover = not slot.is_empty()
	if slot.is_empty():
		_sync_developer_slot_layer_buttons({}, false)
		_sync_developer_slot_scale_buttons({}, false)
		var visibility_summary := "Occupied slots"
		if developer_slot_show_empty_capacity:
			visibility_summary = "Empty slots shown"
		if developer_slot_show_runtime_reserves:
			visibility_summary += " | Reserves shown"
		developer_placement_label.text = "SELECTION | %s\nNo slot selected\n%s\nHover or drag a marker to inspect it." % [count_summary, visibility_summary]
		developer_placement_label.tooltip_text = "Select or drag a visible slot marker to inspect and reposition it."
		developer_placement_lock_button.disabled = true
		developer_placement_reset_button.disabled = true
		return
	var slot_id := str(slot.get("id", developer_slot_selected_id))
	family = _developer_slot_family(slot)
	var scope_label := "SCENARIO-LOCAL" if _developer_slot_scope(slot) == "scenario_local" else "ROOM-SHARED"
	var editable := _developer_slot_is_editable(slot)
	_sync_developer_slot_layer_buttons(slot, not showing_hover and editable)
	_sync_developer_slot_scale_buttons(slot, not showing_hover and editable)
	var kind := str(slot.get("kind", family))
	var placement_class := str(slot.get("footprint_class", "unknown"))
	var support := str(slot.get("support_id", "free"))
	var occupants := _developer_slot_occupants(slot_id)
	var primary_label := _developer_slot_primary_label(slot)
	var occupancy := "Empty capacity" if occupants.is_empty() else "Occupant: %s" % ", ".join(occupants)
	var known_claimants := _developer_slot_claimant_labels(slot)
	var slot_state := _developer_slot_state(slot)
	var requirement := "required" if bool(slot_state.get("required", false)) else "optional capacity"
	if _developer_slot_is_runtime_reserve(slot):
		var reserve_reason := _developer_slot_reserve_reason(slot)
		requirement = "runtime reserve" if reserve_reason.is_empty() else "runtime reserve: %s" % reserve_reason
	var warnings: Array = slot_state.get("warnings", [])
	var status_text := "hover preview" if showing_hover else "unchanged"
	var draw_layer_label := _developer_slot_draw_layer_label(_developer_slot_draw_layer(slot))
	var object_scale_percent := int(round(_developer_slot_object_scale(slot) * 100.0))
	if developer_slot_pending_rect.has_area():
		status_text = "position %.0f, %.0f" % [developer_slot_pending_position.x, developer_slot_pending_position.y]
		if not developer_slot_overlap_ids.is_empty():
			status_text += "; %s overlap: %s" % [
				"blocked route" if not developer_slot_valid else "advisory",
				", ".join(developer_slot_overlap_ids.slice(0, mini(3, developer_slot_overlap_ids.size()))),
			]
	if not warnings.is_empty():
		status_text += "; WARNING: %s" % "; ".join(warnings)
	if _developer_slot_contains_object(slot_id, "travel:leave"):
		status_text += "; drag to move / double-click or Enter to use"
	developer_placement_label.text = "%s | %s | %s\n%s\n%s | %s | %s\n%s | %s | Size: %d%% | %s | %s" % [
		str(foundation_snapshot.get("archetype_id", environment_id)),
		str(foundation_snapshot.get("current_layer_id", foundation_snapshot.get("layer_id", "main"))),
		count_summary,
		primary_label,
		slot_id,
		"%s%s" % [scope_label, " / LOCKED" if not editable else ""],
		"%s / %s" % [family if kind == family else "%s:%s" % [family, kind], placement_class],
		occupancy,
		"Layer: %s" % draw_layer_label,
		object_scale_percent,
		requirement,
		status_text,
	]
	var tooltip_lines: Array[String] = [
		primary_label,
		"Slot: %s" % slot_id,
		"Scope: %s" % scope_label,
		"Class: %s | Support: %s" % [placement_class, support],
		"Draw layer: %s" % draw_layer_label,
		"Object size: %d%%" % object_scale_percent,
		occupancy,
		"Status: %s" % status_text,
	]
	if not known_claimants.is_empty():
		tooltip_lines.append("Known roles: %s" % ", ".join(known_claimants))
	developer_placement_label.tooltip_text = "\n".join(tooltip_lines)
	developer_placement_lock_button.disabled = showing_hover or not editable or not developer_slot_pending_rect.has_area() or not developer_slot_valid
	developer_placement_reset_button.disabled = showing_hover or not editable


func _developer_slot_draw_layer(slot: Dictionary) -> int:
	if slot.has("draw_layer"):
		return clampi(int(slot.get("draw_layer", 0)), -1, 1)
	return -1 if str(slot.get("footprint_class", "")) == "behind_counter_person" else 0


func _developer_slot_draw_layer_label(layer: int) -> String:
	match clampi(layer, -1, 1):
		-1: return "Behind"
		1: return "Front"
		_: return "Standard"


func _sync_developer_slot_layer_buttons(slot: Dictionary, editable: bool) -> void:
	var active_layer := _developer_slot_draw_layer(slot) if not slot.is_empty() else 99
	for layer_name_value in SLOT_DRAW_LAYERS.keys():
		var layer_name := str(layer_name_value)
		var button_value: Variant = developer_slot_layer_buttons.get(layer_name)
		if not (button_value is BaseButton):
			continue
		var button := button_value as BaseButton
		button.disabled = slot.is_empty() or not editable
		button.set_pressed_no_signal(active_layer == int(SLOT_DRAW_LAYERS.get(layer_name, 0)))


func _developer_slot_object_scale(slot: Dictionary) -> float:
	return clampf(float(slot.get("object_scale", 1.0)), SLOT_OBJECT_SCALE_MIN, SLOT_OBJECT_SCALE_MAX)


func _sync_developer_slot_scale_buttons(slot: Dictionary, editable: bool) -> void:
	var has_slot := not slot.is_empty()
	var scale := _developer_slot_object_scale(slot) if has_slot else 1.0
	if developer_slot_scale_decrease_button != null:
		developer_slot_scale_decrease_button.disabled = not has_slot or not editable or scale <= SLOT_OBJECT_SCALE_MIN + 0.001
	if developer_slot_scale_increase_button != null:
		developer_slot_scale_increase_button.disabled = not has_slot or not editable or scale >= SLOT_OBJECT_SCALE_MAX - 0.001
	if developer_slot_scale_reset_button != null:
		developer_slot_scale_reset_button.text = "%d%%" % int(round(scale * 100.0))
		developer_slot_scale_reset_button.disabled = not has_slot or not editable or is_equal_approx(scale, 1.0)


func _adjust_developer_slot_scale(delta: float) -> void:
	var slot := _developer_slot(developer_slot_selected_id)
	if slot.is_empty():
		return
	_set_developer_slot_scale(_developer_slot_object_scale(slot) + delta)


func _set_developer_slot_scale(scale: float) -> void:
	var slot := _developer_slot(developer_slot_selected_id)
	if slot.is_empty() or not _developer_slot_is_editable(slot):
		_sync_developer_slot_scale_buttons(slot, false)
		return
	var normalized_scale := snappedf(clampf(scale, SLOT_OBJECT_SCALE_MIN, SLOT_OBJECT_SCALE_MAX), SLOT_OBJECT_SCALE_STEP)
	if is_equal_approx(normalized_scale, _developer_slot_object_scale(slot)):
		_sync_developer_slot_scale_buttons(slot, true)
		return
	var request := {
		"environment": _developer_slot_environment(),
		"slot_id": developer_slot_selected_id,
		"scale": normalized_scale,
		"_undo_context_key": _developer_slot_snapshot_context_key(foundation_snapshot),
		"_slot_scale_handled": false,
		"_slot_scale_persisted": false,
	}
	developer_slot_scale_requested.emit(request)
	if bool(request.get("_slot_scale_handled", false)) and not bool(request.get("_slot_scale_persisted", false)):
		_sync_developer_slot_scale_buttons(slot, true)
		return
	_record_developer_placement_undo(request)
	_invalidate_developer_placement_geometry_caches()
	_update_developer_placement_panel()
	queue_redraw()


func _on_developer_slot_layer_toggled(pressed: bool, layer_name: String) -> void:
	if not pressed or not SLOT_DRAW_LAYERS.has(layer_name):
		return
	var slot := _developer_slot(developer_slot_selected_id)
	if slot.is_empty() or not _developer_slot_is_editable(slot):
		_sync_developer_slot_layer_buttons(slot, false)
		return
	var request := {
		"environment": _developer_slot_environment(),
		"slot_id": developer_slot_selected_id,
		"layer": int(SLOT_DRAW_LAYERS.get(layer_name, 0)),
		"_undo_context_key": _developer_slot_snapshot_context_key(foundation_snapshot),
		"_slot_layer_handled": false,
		"_slot_layer_persisted": false,
	}
	developer_slot_layer_requested.emit(request)
	if bool(request.get("_slot_layer_handled", false)) and not bool(request.get("_slot_layer_persisted", false)):
		_sync_developer_slot_layer_buttons(slot, true)
		return
	_record_developer_placement_undo(request)
	_invalidate_developer_placement_geometry_caches()
	_update_developer_placement_panel()
	queue_redraw()


func _lock_active_developer_placement() -> void:
	if developer_slot_placement_mode:
		_lock_developer_slot_placement()
	else:
		_lock_developer_placement()


func _cancel_active_developer_placement_preview() -> void:
	if developer_slot_placement_mode:
		_cancel_developer_slot_placement_preview()
	else:
		_cancel_developer_placement_preview()


func _reset_active_developer_placement() -> void:
	if developer_slot_placement_mode:
		_reset_developer_slot_placement()
	else:
		_reset_developer_placement()


func _save_active_developer_placement_to_project() -> void:
	if developer_slot_placement_mode:
		_save_developer_slot_placement_to_project()
	else:
		_save_developer_placement_to_project()


func _export_active_developer_placement_report() -> void:
	var request: Dictionary = {}
	if developer_slot_placement_mode:
		if developer_slot_pending_rect.has_area():
			if not developer_slot_valid:
				return
			request = _developer_slot_placement_request()
			request["_undo_context_key"] = _developer_slot_snapshot_context_key(foundation_snapshot)
			clear_developer_slot_placement_preview()
	else:
		if developer_placement_pending_rect.has_area():
			if not developer_placement_valid:
				return
			request = _developer_placement_request()
			request["_undo_context_key"] = _developer_slot_snapshot_context_key(foundation_snapshot)
			clear_developer_placement_preview()
	developer_placement_export_requested.emit(request)
	if not request.is_empty():
		_record_developer_placement_undo(request)


func _save_and_load_next_developer_slot_layout() -> void:
	_save_current_developer_slot_layout(true)


func _save_current_developer_slot_layout(load_next_missing: bool = false) -> void:
	if not developer_slot_placement_mode:
		return
	var review_status := _developer_slot_review_status()
	if not bool(review_status.get("ready", false)):
		_update_developer_placement_panel()
		return
	var pending_request: Dictionary = {}
	if developer_slot_pending_rect.has_area():
		if not developer_slot_valid:
			return
		pending_request = _developer_slot_placement_request()
	var request := _developer_full_slot_layout_request()
	if not pending_request.is_empty():
		var full_positions: Dictionary = request.get("full_positions", {})
		full_positions[str(pending_request.get("slot_id", ""))] = pending_request.get("position", Vector2.ZERO)
		request["full_positions"] = full_positions
		request["slot_count"] = full_positions.size()
	request["load_next_missing"] = load_next_missing
	request["_undo_context_key"] = _developer_slot_snapshot_context_key(foundation_snapshot)
	request["reviewed_families"] = (review_status.get("reviewed", []) as Array).duplicate()
	var render_generation := environment_snapshot_render_generation
	developer_slot_dragging = false
	developer_layout_save_requested.emit(request)
	if _developer_layout_save_failed(request):
		_update_developer_placement_panel()
		queue_redraw()
		return
	if not load_next_missing:
		_record_developer_placement_undo(request)
	if environment_snapshot_render_generation == render_generation:
		clear_developer_slot_placement_preview(false, false)
		developer_placement_authority_dirty = true
		_invalidate_developer_placement_geometry_caches()
		if _apply_authoring_slot_positions_to_scene_objects():
			_capture_developer_slot_scene_object_baseline()
		_update_developer_placement_panel()
		queue_redraw()


func _developer_layout_save_failed(request: Dictionary) -> bool:
	return bool(request.get("_developer_layout_save_handled", false)) \
		and not bool(request.get("_developer_layout_save_persisted", false))


func _developer_full_slot_layout_request() -> Dictionary:
	var environment := _developer_slot_environment()
	var full_positions: Dictionary = {}
	for slot_value in _developer_authored_slots():
		var slot := slot_value as Dictionary
		var slot_id := str(slot.get("id", "")).strip_edges()
		if slot_id.is_empty():
			continue
		full_positions[slot_id] = _developer_slot_position(slot)
	return {
		"environment": environment,
		"field": "slot_positions",
		"full_positions": full_positions,
		"slot_count": full_positions.size(),
		"preview_context": _developer_slot_preview_context(),
	}


func _developer_placement_identity(object_data: Dictionary) -> Dictionary:
	var occupied_slot_id := str(object_data.get("slot_id", "")).strip_edges()
	var occupied_slot_family := str(object_data.get("slot_family", object_data.get("family", ""))).strip_edges()
	if occupied_slot_family.is_empty() and occupied_slot_id.contains("."):
		occupied_slot_family = occupied_slot_id.get_slice(".", 0)
	if occupied_slot_family in SLOT_FAMILIES and occupied_slot_id.begins_with("%s." % occupied_slot_family):
		return {
			"field": "slot_positions",
			"slot_id": occupied_slot_id,
			"owner_namespace": str(object_data.get("owner_namespace", "")).strip_edges(),
			"stable_object_id": str(object_data.get("stable_object_id", "")).strip_edges(),
		}
	return {}


func _developer_placement_request() -> Dictionary:
	var object_data := _scene_object(selected_object_id)
	if object_data.is_empty():
		return {}
	var identity := _developer_placement_identity(object_data)
	if identity.is_empty():
		return {}
	var placement_class := str(object_data.get("placement_class", "")).strip_edges()
	if placement_class.is_empty():
		placement_class = EnvironmentPlacementScript.classify(object_data, str(object_data.get("interaction_type", object_data.get("type", ""))), selected_object_id, str(object_data.get("prop", object_data.get("icon_key", ""))))
	var object_rect := developer_placement_pending_rect if developer_placement_pending_rect.has_area() else _developer_edit_rect_for_object(object_data)
	var slot_position := object_rect.position
	var slot := _developer_slot(str(identity.get("slot_id", "")))
	if not slot.is_empty():
		var source_rect := developer_placement_original_rect if developer_placement_original_rect.has_area() else _developer_slot_rect(slot)
		slot_position += _developer_slot_position(slot) - source_rect.position
	return {
		"environment": {
			"archetype_id": str(foundation_snapshot.get("archetype_id", foundation_snapshot.get("id", environment_id))),
			"current_layer_id": str(foundation_snapshot.get("current_layer_id", foundation_snapshot.get("layer_id", ""))),
			"scenario_id": str(foundation_snapshot.get("scenario_id", "")),
		},
		"object_id": selected_object_id,
		"owner_namespace": str(identity.get("owner_namespace", "")),
		"stable_object_id": str(identity.get("stable_object_id", "")),
		"field": str(identity.get("field", "slot_positions")),
		"slot_id": str(identity.get("slot_id", selected_object_id)),
		"position": slot_position,
		"preview_top_left": object_rect.position,
		"size": object_rect.size,
		"placement_class": placement_class,
		"surface_id": developer_placement_surface_id,
		"category": str(identity.get("category", "")),
		"category_index": int(identity.get("category_index", -1)),
	}


func set_environment_activity_paused(paused: bool) -> void:
	if environment_activity_paused == paused:
		return
	environment_activity_paused = paused
	scene_idle_animation_redraw_accumulator = 0.0
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_queue_developer_placement_panel_layout()
		_invalidate_camera_target()
		_update_camera_target_if_needed()
		queue_redraw()
		view_geometry_changed.emit()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready() and is_visible_in_tree():
		_arm_animation_heartbeat()


func render_environment_snapshot(snapshot: Dictionary) -> void:
	_render_owned_environment_snapshot(snapshot.duplicate(true))


# Transfer ownership of the new snapshot.


func render_owned_environment_snapshot(snapshot: Dictionary) -> void:
	_render_owned_environment_snapshot(snapshot)


func clear_world_map_snapshot() -> void:
	foundation_snapshot["world_map_overlay_visible"] = false
	foundation_snapshot["world_map"] = {}
	foundation_snapshot["selected_travel_target_id"] = ""
	foundation_snapshot["selected_travel_label"] = ""


func attach_room_header_buttons(header: HBoxContainer) -> void:
	room_names_button = Button.new()
	room_names_button.text = "Names"
	room_names_button.tooltip_text = "Show names and actions around the room"
	room_names_button.toggle_mode = true
	header.add_child(room_names_button)
	room_names_button.toggled.connect(func(_on: bool): queue_redraw())
	bar_pan_row = HBoxContainer.new()
	var pan_label := Label.new()
	pan_label.text = "Pan"
	bar_pan_row.add_child(pan_label)
	bar_pan_control = HSlider.new()
	bar_pan_control.min_value = 0.0
	bar_pan_control.max_value = 1.0
	bar_pan_control.step = 0.02
	bar_pan_control.value = bar_pan
	bar_pan_control.custom_minimum_size.x = 80.0
	bar_pan_control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_pan_control.scrollable = false
	bar_pan_control.tooltip_text = "Look across the room. Move the mouse near either screen edge or use this slider."
	bar_pan_control.accessibility_name = "Pan across the room"
	bar_pan_control.value_changed.connect(_set_bar_pan)
	bar_pan_row.add_child(bar_pan_control)
	bar_pan_row.hide()
	header.add_child(bar_pan_row)
	_monitor_button = Button.new()
	_monitor_button.text = "Ticket monitors"
	_monitor_button.tooltip_text = "See how tickets, packs, bundles and boosters moved the global index over the last six game hours"
	_monitor_button.hide()
	header.add_child(_monitor_button)
	_monitor_button.pressed.connect(_toggle_ticket_monitors)
	visibility_changed.connect(_sync_ticket_monitor_access)


func _sync_room_names_button() -> void:
	if room_names_button != null:
		room_names_button.visible = is_visible_in_tree() and room_guides_visible()
	if bar_pan_row != null:
		bar_pan_row.visible = is_visible_in_tree() and _panorama_active()


func _sync_ticket_monitor_access() -> void:
	_sync_room_names_button()
	var available := environment_id == "punchline_back_room" and is_visible_in_tree()
	if _monitor_button != null:
		_monitor_button.visible = available
	if not available and ticket_monitors != null:
		ticket_monitors.hide()
		if _monitor_button != null:
			_monitor_button.text = "Ticket monitors"


func update_ticket_monitors(run: RunState) -> void:
	if environment_id != "punchline_back_room" or run == null:
		return
	if ticket_monitors == null:
		ticket_monitors = TicketMarketMonitors.new()
		add_child(ticket_monitors)
		ticket_monitors.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ticket_monitors.hide()
	ticket_monitors.update_quotes(run)


func _toggle_ticket_monitors() -> void:
	if ticket_monitors == null or environment_id != "punchline_back_room":
		return
	ticket_monitors.visible = not ticket_monitors.visible
	if _monitor_button != null:
		_monitor_button.text = "Back to room" if ticket_monitors.visible else "Ticket monitors"


func _render_owned_environment_snapshot(snapshot: Dictionary) -> void:
	_arm_animation_heartbeat()
	environment_snapshot_render_generation += 1
	var previous_camera_focus_source := _camera_focus_source()
	var room_visit_changed := _person_transit_snapshot_key(foundation_snapshot) != _person_transit_snapshot_key(snapshot)
	var previous_slot_context := _developer_slot_snapshot_context_key(foundation_snapshot)
	var next_slot_context := _developer_slot_snapshot_context_key(snapshot)
	_preserve_developer_slot_edit_before_context_change(snapshot)
	uses_foundation_snapshot = true
	foundation_snapshot = snapshot
	if previous_slot_context != next_slot_context:
		developer_placement_authority_dirty = false
		_clear_developer_placement_undo_history(next_slot_context)
	_invalidate_developer_placement_geometry_caches()
	var archetype_id := str(foundation_snapshot.get("archetype_id", foundation_snapshot.get("id", environment_id)))
	var visual_context: Dictionary = foundation_snapshot.get("visual_context", {}) if typeof(foundation_snapshot.get("visual_context", {})) == TYPE_DICTIONARY else {}
	var art_key := str(visual_context.get("art_key", archetype_id)).strip_edges()
	environment_id = art_key if ["punchline_club", "punchline_back_room"].has(art_key) else archetype_id
	_sync_bar_interior(room_visit_changed)
	_sync_apartment(room_visit_changed)
	_sync_ticket_monitor_access()
	var texture_scope_key := str(foundation_snapshot.get("world_node_id", foundation_snapshot.get("id", environment_id))).strip_edges()
	if texture_scope_key.is_empty():
		texture_scope_key = environment_id
	if texture_scope_key != item_icon_texture_cache_scope_key:
		item_icon_texture_cache.clear()
		item_icon_texture_cache_scope_key = texture_scope_key
	environment_name = str(foundation_snapshot.get("display_name", foundation_snapshot.get("name", environment_name)))
	var presentation_value: Variant = foundation_snapshot.get("scenario_presentation", {})
	scenario_presentation = presentation_value as Dictionary if typeof(presentation_value) == TYPE_DICTIONARY else {}
	_cache_scenario_presentation()
	suspicion_level = int(foundation_snapshot.get("suspicion_level", suspicion_level))
	drunk_level = int(foundation_snapshot.get("drunk_level", drunk_level))
	drunk_time_scale = clampf(float(foundation_snapshot.get("drunk_time_scale", 1.0)), DRUNK_TIME_SCALE_MIN, 1.0)
	reduce_motion = bool(foundation_snapshot.get("reduce_motion", false))
	drunk_effect_mode = _normalized_drunk_effect_mode(str(foundation_snapshot.get("drunk_effect_mode", drunk_effect_mode)))
	_update_drunk_distortion_overlay()
	foundation_scene_objects = _objects_from_foundation_snapshot(foundation_snapshot)
	if developer_slot_placement_mode:
		_capture_developer_slot_scene_object_baseline()
		if previous_slot_context != next_slot_context:
			developer_slot_edit_shared_in_scenario = false
			_configure_developer_slot_context(true)
	clear_developer_placement_preview(false, false)
	clear_developer_slot_placement_preview(false, false)
	_apply_authoring_slot_positions_to_scene_objects(false)
	_sync_person_transits()
	_sync_actor_route_starts()
	overlay_repositioned_object_ids.clear()
	_rebuild_scene_object_cache()
	if apartment != null:
		apartment.art.show_envelope = not _scene_object("home_tenure:status").is_empty()
	_prune_object_animation_phase_cache()
	if not selected_object_id.is_empty() and _scene_object(selected_object_id).is_empty():
		selected_object_id = ""
	if not hovered_object_id.is_empty() and _scene_object(hovered_object_id).is_empty():
		hovered_object_id = ""
	if not developer_slot_selected_id.is_empty() and _developer_slot(developer_slot_selected_id).is_empty():
		developer_slot_selected_id = ""
	_update_developer_placement_panel()
	if camera_target_dirty or previous_camera_focus_source != _camera_focus_source():
		_invalidate_camera_target()
		_update_camera_target_if_needed()
	queue_redraw()
	view_geometry_changed.emit()


func _preserve_developer_slot_edit_before_context_change(next_snapshot: Dictionary) -> void:
	if not developer_slot_placement_mode or not developer_slot_pending_rect.has_area() \
			or developer_slot_context_change_locking:
		return
	var current_context := _developer_slot_snapshot_context_key(foundation_snapshot)
	var next_context := _developer_slot_snapshot_context_key(next_snapshot)
	if current_context.is_empty() or current_context == next_context:
		return
	developer_slot_context_change_locking = true
	_finish_developer_slot_placement_edit()
	developer_slot_context_change_locking = false


func _developer_slot_snapshot_context_key(snapshot: Dictionary) -> String:
	if snapshot.is_empty():
		return ""
	var archetype_id := str(snapshot.get("archetype_id", snapshot.get("id", ""))).strip_edges()
	var layer_id := str(snapshot.get("current_layer_id", snapshot.get("layer_id", ""))).strip_edges()
	var map_id := "%s:%s" % [archetype_id, layer_id] if not layer_id.is_empty() else archetype_id
	var scenario_id := EnvironmentPlacementScript.active_scenario_id(snapshot)
	return "%s::%s" % [map_id, scenario_id if not scenario_id.is_empty() else "base"]


func _clear_developer_placement_undo_history(context_key: String = "") -> void:
	developer_placement_undo_stack.clear()
	developer_placement_undo_context_key = context_key


func _developer_placement_undo_count() -> int:
	var context_key := _developer_slot_snapshot_context_key(foundation_snapshot)
	return developer_placement_undo_stack.size() \
		if context_key == developer_placement_undo_context_key else 0


func _record_developer_placement_undo(request: Dictionary) -> void:
	var record_value: Variant = request.get("_placement_undo_record", {})
	if typeof(record_value) != TYPE_DICTIONARY or (record_value as Dictionary).is_empty():
		return
	var context_key := str(request.get(
		"_undo_context_key",
		_developer_slot_snapshot_context_key(foundation_snapshot)
	)).strip_edges()
	if context_key.is_empty() \
			or context_key != _developer_slot_snapshot_context_key(foundation_snapshot):
		return
	if developer_placement_undo_context_key != context_key:
		_clear_developer_placement_undo_history(context_key)
	var record := (record_value as Dictionary).duplicate(true)
	record["context_key"] = context_key
	while developer_placement_undo_stack.size() >= DEVELOPER_PLACEMENT_UNDO_LIMIT:
		developer_placement_undo_stack.pop_front()
	developer_placement_undo_stack.append(record)


func _developer_placement_undo_shortcut_pressed(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var key_event := event as InputEventKey
	return key_event.pressed \
		and not key_event.echo \
		and key_event.ctrl_pressed \
		and (key_event.keycode == KEY_Z or key_event.physical_keycode == KEY_Z)


func _undo_developer_placement_change() -> void:
	if developer_slot_placement_mode and developer_slot_pending_rect.has_area():
		var slot_preview_changed := not developer_slot_original_rect.has_area() \
				or not developer_slot_pending_rect.position.is_equal_approx(developer_slot_original_rect.position)
		clear_developer_slot_placement_preview()
		if slot_preview_changed:
			return
	if developer_placement_mode and developer_placement_pending_rect.has_area():
		var object_preview_changed := not developer_placement_original_rect.has_area() \
				or not developer_placement_pending_rect.position.is_equal_approx(developer_placement_original_rect.position) \
				or not developer_placement_pending_rect.size.is_equal_approx(developer_placement_original_rect.size)
		clear_developer_placement_preview()
		if object_preview_changed:
			return
	var context_key := _developer_slot_snapshot_context_key(foundation_snapshot)
	if developer_placement_undo_context_key != context_key:
		_clear_developer_placement_undo_history(context_key)
	if developer_placement_undo_stack.is_empty():
		_update_developer_placement_panel()
		return
	var record: Dictionary = developer_placement_undo_stack.back().duplicate(true)
	var request := {
		"undo_record": record,
		"_placement_undo_handled": false,
		"_placement_undo_persisted": false,
	}
	var render_generation := environment_snapshot_render_generation
	developer_placement_undo_requested.emit(request)
	if not bool(request.get("_placement_undo_handled", false)) \
			or not bool(request.get("_placement_undo_persisted", false)):
		return
	developer_placement_undo_stack.pop_back()
	if environment_snapshot_render_generation == render_generation:
		developer_placement_authority_dirty = true
		_invalidate_developer_placement_geometry_caches()
		_apply_authoring_slot_positions_to_scene_objects()
		_update_developer_placement_panel()
		queue_redraw()


func settle_person_transits() -> void:
	for object_id in person_transit_ids:
		var transit_value: Variant = person_transits.get(object_id, {})
		if typeof(transit_value) != TYPE_DICTIONARY:
			continue
		var transit := transit_value as Dictionary
		if str(transit.get("kind", "")) == "arrival":
			_restore_arrived_person(object_id, _copy_dictionary(transit.get("settled_object", {})))
		else:
			_remove_scene_object(object_id)
	person_transits.clear()
	person_transit_ids.clear()
	actor_route_started_at_cache.clear()
	person_transit_room_key = "__settled_reload__"
	settled_person_objects_cache = _settled_person_objects(foundation_scene_objects)
	for value in foundation_scene_objects:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var object_data := value as Dictionary
		object_data.erase("person_transit_active")
		object_data.erase("person_transit_kind")
		object_data.erase("person_transit_settled_position")
	_rebuild_scene_object_cache()
	queue_redraw()


func set_small_screen_mode(enabled: bool) -> void:
	if small_screen_mode == enabled:
		return
	small_screen_mode = enabled
	info_card_visual_rect = Rect2()
	info_card_visual_object_id = ""
	_rebuild_scene_object_cache()
	_invalidate_camera_target()
	queue_redraw()
	view_geometry_changed.emit()


func set_object_labels_and_borders_enabled(enabled: bool) -> void:
	if object_labels_and_borders_enabled == enabled:
		return
	object_labels_and_borders_enabled = enabled
	_sync_ticket_monitor_access()
	_update_object_label_accessibility()
	_rebuild_room_marker_rects(_active_scene_objects())
	_rebuild_object_label_rect_cache(_active_scene_objects())
	queue_redraw()


func set_reserved_overlay_rect(global_rect: Rect2) -> bool:
	if global_rect.is_equal_approx(reserved_overlay_global_rect):
		return false
	reserved_overlay_global_rect = global_rect
	_invalidate_camera_target()
	_update_camera_target_if_needed()
	queue_redraw()
	view_geometry_changed.emit()
	return true


func scenario_layout_context() -> Dictionary:
	var local_rect := _reserved_overlay_local_rect()
	var board_rect := Rect2()
	if local_rect.has_area():
		var start := _local_to_placement_position(local_rect.position)
		var finish := _local_to_placement_position(local_rect.end)
		board_rect = Rect2(start, finish - start).intersection(Rect2(Vector2.ZERO, Vector2(BOARD_SIZE)))
	return {
		"reserved_overlay_board_rect": _rect_to_snapshot(board_rect),
		"small_screen_mode": small_screen_mode,
		"reduce_motion": reduce_motion,
		"production_canvas": true,
	}


func debug_soak_snapshot() -> Dictionary:
	return {
		"environment_id": environment_id,
		"item_icon_texture_cache_scope_key": item_icon_texture_cache_scope_key,
		"foundation_object_count": foundation_scene_objects.size(),
		"active_scene_object_cache_size": active_scene_objects_cache.size(),
		"scene_object_index_count": scene_objects_by_id_cache.size(),
		"object_label_rect_cache_size": object_label_rect_cache.size(),
		"object_label_layout": object_label_layout_stats.duplicate(true),
		"object_labels_and_borders_enabled": object_labels_and_borders_enabled,
		"item_icon_texture_cache_size": item_icon_texture_cache.size(),
		"icon_sprite_texture_cache_size": icon_sprite_texture_cache.size(),
		"draw_text_width_cache_size": draw_text_width_cache.size(),
		"fit_draw_text_cache_size": fit_draw_text_cache.size(),
		"object_animation_phase_cache_size": object_animation_phase_cache.size(),
		"character_idle_profile_cache_size": _actors.character_idle_profile_cache.size(),
		"slot_prop_static_layer_cache_size": _games.slot_prop_static_layer_cache.size(),
		"slot_prop_preview_layer_cache_size": _games.slot_prop_preview_layer_cache.size(),
		"slot_prop_preview_layer_rebuild_count": _games.slot_prop_preview_layer_rebuild_count,
		"actor_route_started_at_cache_size": actor_route_started_at_cache.size(),
		"actor_route_time": actor_route_time,
		"background_texture_loaded": background_texture != null,
		"scene_idle_animation_redraw_count": scene_idle_animation_redraw_count,
		"scene_object_cache_rebuild_count": scene_object_cache_rebuild_count,
		"developer_slot_cache_rebuild_count": developer_slot_cache_rebuild_count,
		"developer_placement_panel_update_count": developer_placement_panel_update_count,
		"developer_slot_overlay_cache_rebuild_count": developer_slot_overlay_cache_rebuild_count,
		"developer_slot_overlap_audit_count": developer_slot_overlap_audit_count,
		"object_label_layout_rebuild_count": object_label_layout_rebuild_count,
		"environment_snapshot_render_generation": environment_snapshot_render_generation,
		"developer_placement_authority_dirty": developer_placement_authority_dirty,
		"person_transit_count": person_transit_ids.size(),
		"person_transit_cap": MAX_CONCURRENT_PERSON_TRANSITS,
		"person_transit_ids": person_transit_ids.duplicate(),
		"reserved_overlay_global_rect": reserved_overlay_global_rect,
		"overlay_repositioned_object_ids": overlay_repositioned_object_ids.duplicate(),
	}


func reset_performance_counters() -> void:
	scene_idle_animation_redraw_count = 0
	scene_object_cache_rebuild_count = 0
	developer_slot_cache_rebuild_count = 0
	developer_placement_panel_update_count = 0
	developer_slot_overlay_cache_rebuild_count = 0
	developer_slot_overlap_audit_count = 0
	object_label_layout_rebuild_count = 0
	_games.slot_prop_preview_layer_rebuild_count = 0


func performance_live_status() -> Dictionary:
	return {
		"scene_idle_animation_redraw_count": scene_idle_animation_redraw_count,
		"scene_idle_animation_active": _scene_idle_animation_active(),
	}


func _ensure_drunk_distortion_overlay() -> void:
	if drunk_distortion_overlay != null:
		return
	drunk_distortion_overlay = DrunkDistortionOverlayScript.new()
	drunk_distortion_overlay.name = "DrunkDistortionOverlay"
	drunk_distortion_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drunk_distortion_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(drunk_distortion_overlay)
	_update_drunk_distortion_overlay()


func _update_drunk_distortion_overlay() -> void:
	if drunk_distortion_overlay != null:
		drunk_distortion_overlay.set_reduce_motion(reduce_motion)
		drunk_distortion_overlay.set_drunk_level(drunk_level if drunk_effect_mode == "distortion" else 0)


func _normalized_drunk_effect_mode(value: String) -> String:
	return "classic" if value == "classic" else "distortion"


func set_selected_object(object_id: String, snap_to_target: bool = true) -> void:
	if not object_id.is_empty():
		_clear_bar_pool_focus()
	if _apartment_bed_hidden(object_id):
		_enter_apartment_room("Bedroom")
	var previous_zoom := camera_zoom
	var previous_offset := camera_offset
	if object_id.is_empty() and not hovered_object_id.is_empty():
		_set_hovered_object("")
	if selected_object_id != object_id:
		selected_object_id = object_id
		selected_info_action_index = 0
		selected_info_badge_hit_entries.clear()
		selected_info_badge_hover_text = ""
		object_info_reveal_elapsed = 0.0 if not reduce_motion and not object_id.is_empty() else OBJECT_INFO_REVEAL_SECONDS
		info_card_animating = object_info_reveal_elapsed < OBJECT_INFO_REVEAL_SECONDS
		_invalidate_camera_target()
	_update_object_label_accessibility()
	_update_camera_target_if_needed()
	if reduce_motion or (selected_object_id.is_empty() and snap_to_target):
		camera_zoom = target_camera_zoom
		camera_offset = target_camera_offset
		_snap_info_card_to_target()
	queue_redraw()
	if absf(previous_zoom - camera_zoom) > CAMERA_ZOOM_SNAP_EPSILON or previous_offset.distance_squared_to(camera_offset) > CAMERA_OFFSET_SNAP_EPSILON * CAMERA_OFFSET_SNAP_EPSILON:
		view_geometry_changed.emit()


func object_id_at_local_position(local_position: Vector2) -> String:
	var object_ids := _object_ids_at_local_position(local_position, false)
	return object_ids[0] if not object_ids.is_empty() else ""


func interactable_object_view(object_id: String) -> Dictionary:
	for object_value in _array_view(foundation_snapshot.get("interactable_objects", [])):
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object_data := object_value as Dictionary
		if str(object_data.get("object_id", "")) == object_id:
			return object_data
	return {}


func apply_interactable_object_state_patch(object_id: String, object_state: Dictionary) -> bool:
	if not uses_foundation_snapshot or object_id.is_empty() or object_state.is_empty():
		return false
	var runtime_state := _copy_dictionary(object_state.get("runtime_state", {}))
	var visual_state := _copy_dictionary(object_state.get("visual_state", {}))
	var patched := false
	for object_value in foundation_scene_objects:
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object_data := object_value as Dictionary
		if str(object_data.get("id", "")) != object_id:
			continue
		object_data["status_summary"] = str(object_state.get("status_summary", ""))
		object_data["state_badge"] = str(object_state.get("state_badge", ""))
		object_data["runtime_state"] = runtime_state
		object_data["visual_state"] = visual_state
		patched = true
		break
	for object_value in _array_view(foundation_snapshot.get("interactable_objects", [])):
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var interaction_record := object_value as Dictionary
		if str(interaction_record.get("object_id", "")) != object_id:
			continue
		interaction_record["status_summary"] = str(object_state.get("status_summary", ""))
		interaction_record["state_badge"] = str(object_state.get("state_badge", ""))
		interaction_record["runtime_state"] = runtime_state
		interaction_record["visual_state"] = visual_state
		patched = true
		break
	if patched:
		queue_redraw()
	return patched


func _object_ids_at_local_position(local_position: Vector2, interactive_only: bool = true) -> Array[String]:
	var board_position := _local_to_board_position(local_position)
	var objects := _active_scene_objects()
	if room_guides_visible():
		var hit := _room_caption_at(board_position)
		if not hit.is_empty():
			if interactive_only and not _object_info_is_actionable(_scene_object(hit)):
				return []
			return [hit]
	var interactive_ids: Array[String] = []
	var passive_ids: Array[String] = []
	var readable_mark := ""
	var solid := BarInteriorArt.FurnitureDepth.BACK
	if bar_interior != null and bar_interior.visible:
		var art_point := board_position * (BarInteriorArt.ART_SIZE / room_board_size) - BarInteriorArt.ART_ORIGIN
		solid = BarInteriorArt.solid_plane(art_point)
	for index in range(objects.size() - 1, -1, -1):
		var object_data: Dictionary = objects[index]
		if not _interaction_rect_for_object(object_data).has_point(board_position):
			continue
		var id := str(object_data.get("id", ""))
		var kind := _room_marker_kind(object_data)
		if id.is_empty() or kind.is_empty():
			continue
		if room_guides_visible() and (room_marker_rects.get(id, Rect2()) as Rect2).has_point(board_position):
			if kind == "action":
				return [id]
			if readable_mark.is_empty():
				readable_mark = id
		if solid > BarInteriorArt.FurnitureDepth.BACK and _bar_object_plane(object_data, _scene_object_draw_layer(object_data)) < solid:
			continue
		if kind == "action":
			interactive_ids.append(id)
		elif not interactive_only:
			passive_ids.append(id)
	if not readable_mark.is_empty():
		if interactive_only:
			return []
		return [readable_mark]
	interactive_ids.append_array(passive_ids)
	return interactive_ids


func current_solver_snapshot() -> Dictionary:
	_update_camera_target_if_needed()
	return {
		"environment_id": environment_id,
		"environment_name": environment_name,
		"scenario_signage": scenario_signage,
		"suspicion_level": suspicion_level,
		"hovered_object_id": hovered_object_id,
		"selected_object_id": selected_object_id,
		"objects": _active_scene_objects(),
		"selected_info": _selected_object_info_snapshot(),
		"outcome_message": str(foundation_snapshot.get("outcome_message", "")) if uses_foundation_snapshot else "",
		"outcome_bankroll_delta": int(foundation_snapshot.get("outcome_bankroll_delta", 0)) if uses_foundation_snapshot else 0,
		"outcome_suspicion_delta": int(foundation_snapshot.get("outcome_suspicion_delta", 0)) if uses_foundation_snapshot else 0,
	}


func solver_geometry_key() -> Array:
	if not scene_object_cache_valid or scene_has_live_actor_routes or developer_placement_mode or developer_slot_placement_mode:
		return []
	return [
		get_instance_id(), scene_object_cache_rebuild_count, is_visible_in_tree(), get_global_transform(),
		get_viewport_rect(), size, board_base_axes, board_base_offset, camera_offset, camera_zoom, bar_pan,
		apartment.art.active_space if apartment != null else "", selected_object_id, hovered_object_id, showing_room_names(), object_labels_and_borders_enabled,
		room_unlock_time.keys(),
	]


func current_solver_objects() -> Array:
	var rows := []
	var bounds := get_global_rect()
	if not is_visible_in_tree() or not bounds.has_area() or not get_viewport_rect().grow(0.75).encloses(bounds):
		return rows
	var scale := board_base_axes * camera_zoom
	var board_to_global := get_global_transform() * Transform2D(Vector2(scale.x, 0), Vector2(0, scale.y), board_base_offset + camera_offset)
	var use_static_bounds := not developer_placement_mode and not developer_slot_placement_mode
	for row: Dictionary in _active_scene_objects():
		if not bool(row.get("visible", true)):
			continue
		var id := str(row.get("id", row.get("object_id", ""))).strip_edges()
		if id.is_empty() or _apartment_bed_hidden(id):
			continue
		var owner: Dictionary = scene_objects_by_id_cache.get(id, row)
		var hit: Rect2 = room_static_interaction_bounds[id] if use_static_bounds and room_static_interaction_bounds.has(id) else _interaction_rect_for_object(owner)
		var rect := board_to_global * hit
		var clipped := rect.intersection(bounds)
		if not (clipped.has_area() and clipped.grow(0.75).encloses(rect)) \
				and not (board_to_global * _room_caption_rect(id)).intersection(bounds).has_area():
			continue
		rows.append({"semantic_id": id, "label": str(row.get("label", "")),
			"object_type": str(row.get("object_type", row.get("type", ""))),
			"enabled": bool(row.get("enabled", true)) and not bool(row.get("disabled", false)) and bool(row.get("interactive", true)),
			"rendered": true})
	return rows


func current_view_snapshot() -> Dictionary:
	_update_camera_target_if_needed()
	var current_board_rect := _board_screen_rect(camera_offset, camera_zoom)
	var target_board_rect := _board_screen_rect(target_camera_offset, target_camera_zoom)
	var outcome_view := _scene_outcome_view_snapshot()
	return {
		"environment_id": environment_id,
		"environment_name": environment_name,
		"scenario_presentation": scenario_presentation.duplicate(true),
		"scenario_palette_active": scenario_palette_overlay.a > 0.0,
		"scenario_crowd_count": scenario_crowd_count,
		"scenario_signage": scenario_signage,
		"suspicion_level": suspicion_level,
		"drunk_level": drunk_level,
		"drunk_time_scale": drunk_time_scale,
		"drunk_time_scale_percent": int(round(drunk_time_scale * 100.0)),
		"hovered_object_id": hovered_object_id,
		"selected_object_id": selected_object_id,
		"object_labels_and_borders_enabled": object_labels_and_borders_enabled,
		"scene_animation_time": flicker,
		"scene_idle_animation_active": _scene_idle_animation_active(),
		"scene_idle_animation_fps": SCENE_IDLE_ANIMATION_FPS,
		"scene_idle_animation_redraw_count": scene_idle_animation_redraw_count,
		"camera_focus_active": camera_focus_active,
		"camera_focus_point": camera_focus_point,
		"camera_offset": camera_offset,
		"target_camera_offset": target_camera_offset,
		"camera_zoom": camera_zoom,
		"target_camera_zoom": target_camera_zoom,
		"camera_target_refresh_count": camera_target_refresh_count,
		"clip_contents": clip_contents,
		"canvas_size": size,
		"board_rect": _rect_to_snapshot(current_board_rect),
		"target_board_rect": _rect_to_snapshot(target_board_rect),
		"board_scale": board_base_axes.y * camera_zoom,
		"board_scale_axes": board_base_axes * camera_zoom,
		"target_board_scale": board_base_axes.y * target_camera_zoom,
		"board_aspect_ratio": room_board_size.aspect(),
		"preserves_aspect_ratio": is_equal_approx(board_base_axes.x, board_base_axes.y),
		"small_screen_mode": small_screen_mode,
		"minimum_environment_hit_size": SmallScreenPolicyScript.environment_hit_size(small_screen_mode),
		"reserved_overlay_global_rect": reserved_overlay_global_rect,
		"overlay_repositioned_object_ids": overlay_repositioned_object_ids.duplicate(),
		"objects": JsonCoerceScript._copy_array(_active_scene_objects()),
		"object_layout": _scene_object_layout_snapshot(_active_scene_objects()),
		"scenario_layout_audit": _copy_dictionary(foundation_snapshot.get("scenario_layout_audit", {})) if uses_foundation_snapshot else {},
		"scenario_layout_authority_digest": str(foundation_snapshot.get("scenario_layout_authority_digest", "")) if uses_foundation_snapshot else "",
		"scenario_layout_evidence": _scenario_layout_evidence(_active_scene_objects()),
		"selected_info": _selected_object_info_snapshot(),
		"drunk_effect_mode": drunk_effect_mode,
		"drunk_distortion_visible": drunk_distortion_overlay != null and drunk_distortion_overlay.visible,
		"drunk_distortion_debug": drunk_distortion_overlay.debug_snapshot() if drunk_distortion_overlay != null else {},
		"uses_foundation_snapshot": uses_foundation_snapshot,
		"outcome_object_id": str(foundation_snapshot.get("outcome_object_id", "")) if uses_foundation_snapshot else "",
		"outcome_message": str(foundation_snapshot.get("outcome_message", "")) if uses_foundation_snapshot else "",
		"outcome_bankroll_delta": int(foundation_snapshot.get("outcome_bankroll_delta", 0)) if uses_foundation_snapshot else 0,
		"outcome_suspicion_delta": int(foundation_snapshot.get("outcome_suspicion_delta", 0)) if uses_foundation_snapshot else 0,
		"outcome_anchor": str(outcome_view.get("anchor", "")),
		"outcome_popup_rect": outcome_view.get("popup_rect", {}),
		"outcome_interaction_kind": str(outcome_view.get("interaction_kind", "")),
		"pit_boss_watch": _pit_boss_watch_snapshot(),
		"grand_casino_living_floor": _grand_casino_living_floor_snapshot(),
		"grand_casino_staffing": _grand_casino_staffing_snapshot(),
		"grand_casino_entry_cue": foundation_snapshot.get("grand_casino_entry_cue", {}) if uses_foundation_snapshot else {},
		"reduce_motion": reduce_motion,
		"developer_placement": developer_placement_snapshot(),
		"developer_slot_placement": developer_slot_placement_snapshot(),
	}


func local_position_for_selected_info_action_button(action_index: int = 0) -> Vector2:
	var info := _selected_object_info()
	if info.is_empty():
		return Vector2(-1.0, -1.0)
	var entries := _selected_info_action_entries_for_rect(info, _animated_info_card_rect(info))
	if action_index < 0 or action_index >= entries.size() or typeof(entries[action_index]) != TYPE_DICTIONARY:
		return Vector2(-1.0, -1.0)
	var button_rect: Rect2 = (entries[action_index] as Dictionary).get("button_rect", Rect2())
	if button_rect.size.x <= 0.0 or button_rect.size.y <= 0.0:
		return Vector2(-1.0, -1.0)
	var card := _animated_info_card_rect(info)
	return _board_to_local_position(_object_info_reveal_transform(info, card) * button_rect.get_center())


func _gui_input(event: InputEvent) -> void:
	if apartment != null or (bar_interior != null and bar_interior.visible):
		if event is InputEventMouseMotion:
			var previous := bar_pointer
			bar_pointer = event.position
			bar_edge_mouse_active = event.device != InputEvent.DEVICE_ID_EMULATION
			if previous != BarInteriorArt.NO_POINTER and bar_edge_mouse_active and _bar_panorama_active() \
					and focused_game_object.is_empty() and not ticket_table_focused and selected_object_id.is_empty() \
					and (bar_pool_view == null or not bar_pool_view.visible):
				bar_interior.brush_pool(_bar_art_point(previous), _bar_art_point(bar_pointer))
		elif event is InputEventScreenTouch or event is InputEventScreenDrag:
			bar_edge_mouse_active = false
	# Keep the placement exit reachable.
	if _developer_placement_mode_active() and _handle_developer_placement_safe_exit_input(event):
		accept_event()
		return
	if developer_slot_placement_mode and _handle_developer_slot_placement_input(event):
		accept_event()
		return
	if developer_placement_mode and _handle_developer_placement_input(event):
		accept_event()
		return
	if _activate_selected_info_action_for_authored_input(event):
		accept_event()
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var direction := -1 if event.is_action_pressed("ui_left") else 1
		if _cycle_interactive_object(direction):
			accept_event()
			return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		var entries := _selected_info_action_entries_from_info(_selected_object_info())
		if not entries.is_empty():
			var direction := -1 if event.is_action_pressed("ui_up") else 1
			selected_info_action_index = posmod(selected_info_action_index + direction, entries.size())
			accept_event()
			queue_redraw()
			return
	if bar_pool_focused and event.is_action_pressed("ui_accept"):
		_open_bar_pool()
		accept_event()
		return
	if event.is_action_pressed("ui_accept") and _activate_selected_info_action_by_index():
		accept_event()
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var badge_tooltip := _selected_info_badge_tooltip_at_local_position(motion.position)
		if not badge_tooltip.is_empty():
			tooltip_text = ""
			selected_info_badge_hover_text = badge_tooltip
			selected_info_badge_hover_local_position = motion.position
			_set_hovered_object(selected_object_id)
			mouse_default_cursor_shape = Control.CURSOR_ARROW
			queue_redraw()
			return
		if not selected_info_badge_hover_text.is_empty():
			selected_info_badge_hover_text = ""
			queue_redraw()
		if _selected_info_action_button_at_local_position(motion.position):
			_set_hovered_object(selected_object_id)
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			return
		_set_hovered_object(object_id_at_local_position(motion.position))
		var point := _local_to_board_position(motion.position)
		var fixture := _room_fixture_at(point, hovered_object_id.is_empty())
		if _bar_pool_play_at(motion.position):
			fixture = bar_interior.pool_hint(_bar_art_point(motion.position), bar_pool_focused)
		if not fixture.is_empty():
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			tooltip_text = fixture if selected_object_id.is_empty() else ""
		elif hovered_object_id.is_empty():
			mouse_default_cursor_shape = Control.CURSOR_ARROW
			tooltip_text = ""
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if _mouse_duplicates_recent_touch_press(mouse_event.position):
				accept_event()
				return
			_remember_mouse_press(mouse_event.position)
			if _activate_selected_info_action_at_local_position(mouse_event.position) or _apartment_interaction(mouse_event.position, mouse_event.device == InputEvent.DEVICE_ID_EMULATION):
				accept_event()
				return
			if _bar_pool_play_at(mouse_event.position):
				_select_bar_pool()
			elif mouse_event.double_click:
				_activate_object_at_local_position(mouse_event.position)
			else:
				_focus_object_at_local_position(mouse_event.position)
			accept_event()
		return
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			if _touch_duplicates_recent_mouse_press(touch_event.position):
				accept_event()
				return
			_remember_touch_press(touch_event.position)
			if _activate_selected_info_action_at_local_position(touch_event.position) or _apartment_interaction(touch_event.position, true):
				accept_event()
				return
			if _bar_pool_play_at(touch_event.position):
				_select_bar_pool()
			elif touch_event.double_tap:
				_activate_object_at_local_position(touch_event.position)
			else:
				_focus_object_at_local_position(touch_event.position)
			accept_event()
		return
	if event is InputEventScreenDrag:
		_set_hovered_object(object_id_at_local_position((event as InputEventScreenDrag).position))


func _handle_developer_placement_safe_exit_input(event: InputEvent) -> bool:
	const SAFE_EXIT_OBJECT_ID := "travel:leave"
	var active_drag := developer_slot_dragging or developer_placement_dragging
	var pending_edit := developer_slot_pending_rect.has_area() or developer_placement_pending_rect.has_area()
	if event.is_action_pressed("ui_accept") \
			and _developer_safe_exit_is_selected() \
			and not active_drag \
			and not pending_edit:
		object_focused.emit(SAFE_EXIT_OBJECT_ID)
		object_activated.emit(SAFE_EXIT_OBJECT_ID)
		return true
	if active_drag:
		return false
	var local_position := Vector2.ZERO
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT or not mouse.pressed or not mouse.double_click:
			return false
		local_position = mouse.position
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed or not touch.double_tap:
			return false
		local_position = touch.position
	else:
		return false
	if not _developer_safe_exit_has_local_point(local_position):
		return false
	object_focused.emit(SAFE_EXIT_OBJECT_ID)
	object_activated.emit(SAFE_EXIT_OBJECT_ID)
	return true


func _developer_safe_exit_has_local_point(local_position: Vector2) -> bool:
	var safe_exit := _scene_object("travel:leave")
	return not safe_exit.is_empty() \
		and bool(safe_exit.get("interactive", true)) \
		and bool(safe_exit.get("visible", true)) \
		and _interaction_rect_for_object(safe_exit).has_point(_local_to_board_position(local_position))


func _developer_safe_exit_is_selected() -> bool:
	if developer_slot_placement_mode:
		return _developer_slot_contains_object(developer_slot_selected_id, "travel:leave")
	return developer_placement_mode and selected_object_id == "travel:leave"


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_F1 and developer_slot_placement_shortcut_enabled and is_visible_in_tree():
		var enabled := not developer_slot_placement_mode
		set_developer_slot_placement_mode(enabled)
		developer_slot_placement_shortcut_toggled.emit(enabled)
		get_viewport().set_input_as_handled()
		return
	if not _developer_placement_mode_active():
		return
	if _developer_placement_undo_shortcut_pressed(key_event):
		_undo_developer_placement_change()
		get_viewport().set_input_as_handled()
		return
	if key_event.keycode == KEY_F2:
		_toggle_developer_placement_panel_minimized()
		get_viewport().set_input_as_handled()


func _handle_developer_placement_input(event: InputEvent) -> bool:
	if _developer_placement_undo_shortcut_pressed(event):
		_undo_developer_placement_change()
		return true
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_F2:
		_toggle_developer_placement_panel_minimized()
		return true
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if developer_placement_dragging:
			_update_developer_placement_preview(_local_to_placement_position(motion.position) - developer_placement_drag_offset)
		else:
			_set_hovered_object(_developer_object_id_at_local_position(motion.position))
		return true
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_event.pressed:
				_begin_developer_placement_drag(mouse_event.position)
			else:
				_finish_developer_placement_edit()
			return true
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
			_cancel_developer_placement_preview()
			return true
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_developer_placement_drag(touch.position)
		else:
			_finish_developer_placement_edit()
		return true
	if event is InputEventScreenDrag:
		if developer_placement_dragging:
			var drag := event as InputEventScreenDrag
			_update_developer_placement_preview(_local_to_placement_position(drag.position) - developer_placement_drag_offset)
		return true
	if event.is_action_pressed("ui_cancel"):
		_cancel_developer_placement_preview()
		return true
	if event.is_action_pressed("ui_accept") and developer_placement_pending_rect.has_area():
		_lock_developer_placement()
		return true
	var nudge := Vector2.ZERO
	if event.is_action_pressed("ui_left"):
		nudge.x = -1.0
	elif event.is_action_pressed("ui_right"):
		nudge.x = 1.0
	elif event.is_action_pressed("ui_up"):
		nudge.y = -1.0
	elif event.is_action_pressed("ui_down"):
		nudge.y = 1.0
	if not nudge.is_zero_approx() and not selected_object_id.is_empty():
		if event is InputEventKey and (event as InputEventKey).shift_pressed:
			nudge *= 10.0
		var object_data := _scene_object(selected_object_id)
		if not object_data.is_empty():
			if not developer_placement_original_rect.has_area():
				developer_placement_original_rect = _developer_edit_rect_for_object(object_data)
			var current_rect := developer_placement_pending_rect if developer_placement_pending_rect.has_area() else _developer_edit_rect_for_object(object_data)
			_update_developer_placement_preview(current_rect.position + nudge)
		return true
	return false


func _developer_object_id_at_local_position(local_position: Vector2) -> String:
	var board_position := _local_to_board_position(local_position)
	var objects := _active_scene_objects()
	for index in range(objects.size() - 1, -1, -1):
		if typeof(objects[index]) != TYPE_DICTIONARY:
			continue
		var object_data := objects[index] as Dictionary
		if _room_model_rect(_developer_edit_rect_for_object(object_data)).has_point(board_position):
			return str(object_data.get("id", ""))
	return ""


func _begin_developer_placement_drag(local_position: Vector2) -> void:
	var object_id := _developer_object_id_at_local_position(local_position)
	if object_id.is_empty():
		_finish_developer_placement_edit()
		set_selected_object("")
		_update_developer_placement_panel()
		return
	if object_id != selected_object_id:
		_finish_developer_placement_edit()
		set_selected_object(object_id, false)
	var object_data := _scene_object(object_id)
	if object_data.is_empty():
		return
	var rect := developer_placement_pending_rect if developer_placement_pending_rect.has_area() else _developer_edit_rect_for_object(object_data)
	if not developer_placement_original_rect.has_area():
		developer_placement_original_rect = rect
	developer_placement_pending_rect = rect
	developer_placement_drag_offset = _local_to_placement_position(local_position) - rect.position
	developer_placement_dragging = true
	_validate_developer_placement_preview()


func _update_developer_placement_preview(top_left: Vector2) -> void:
	var object_data := _scene_object(selected_object_id)
	if object_data.is_empty():
		return
	var size_value := developer_placement_pending_rect.size if developer_placement_pending_rect.has_area() else _developer_edit_rect_for_object(object_data).size
	var bounded := Vector2(
		clampf(top_left.x, 0.0, maxf(0.0, BOARD_SIZE.x - size_value.x)),
		clampf(top_left.y, 0.0, maxf(0.0, BOARD_SIZE.y - size_value.y))
	)
	var next_rect := Rect2(bounded.round(), size_value)
	if developer_placement_pending_rect.has_area() and developer_placement_pending_rect.is_equal_approx(next_rect):
		return
	developer_placement_pending_rect = next_rect
	_validate_developer_placement_preview(not developer_placement_dragging)
	_queue_developer_drag_redraw()


func _set_developer_preview_object_rect(rect: Rect2) -> void:
	for index in range(foundation_scene_objects.size()):
		if typeof(foundation_scene_objects[index]) != TYPE_DICTIONARY:
			continue
		var current := foundation_scene_objects[index] as Dictionary
		if str(current.get("id", "")) != selected_object_id:
			continue
		var current_position_value: Variant = current.get("position", Vector2.ZERO)
		var current_position: Vector2 = current_position_value if typeof(current_position_value) == TYPE_VECTOR2 else Vector2.ZERO
		var current_size_value: Variant = current.get("size", Vector2.ZERO)
		var current_size: Vector2 = current_size_value if typeof(current_size_value) == TYPE_VECTOR2 else Vector2.ZERO
		var target_position := rect.get_center() / Vector2(BOARD_SIZE)
		if current_position.is_equal_approx(target_position) and current_size.is_equal_approx(rect.size):
			return
		var object_data := current.duplicate(false)
		object_data["position"] = target_position
		object_data["size"] = rect.size
		foundation_scene_objects[index] = object_data
		break
	_rebuild_scene_object_cache()
	_invalidate_camera_target()
	_update_camera_target_if_needed()


func _developer_placement_surface_map() -> Dictionary:
	if not developer_placement_surface_map_cache_valid:
		developer_placement_surface_map_cache = EnvironmentPlacementScript.surface_map(_developer_slot_environment())
		developer_placement_surface_map_cache_valid = true
	return developer_placement_surface_map_cache


func _ensure_room_surface_draw_cache() -> void:
	if room_surface_draw_cache_valid:
		return
	room_surface_slots_by_id_cache = {}
	room_surface_counters_by_id_cache = {}
	room_foreground_counters_cache = []
	var surface_map := _developer_placement_surface_map()
	for field in SLOT_COLLECTION_FIELDS:
		for slot_value in _array_view(surface_map.get(field, [])):
			if typeof(slot_value) != TYPE_DICTIONARY:
				continue
			var slot := slot_value as Dictionary
			room_surface_slots_by_id_cache[str(slot.get("id", ""))] = slot
	for counter_value in _array_view(surface_map.get("counters", [])):
		if typeof(counter_value) != TYPE_DICTIONARY:
			continue
		var counter := counter_value as Dictionary
		room_surface_counters_by_id_cache[str(counter.get("id", ""))] = counter
		if not str(counter.get("foreground_art_id", "")).is_empty():
			room_foreground_counters_cache.append(counter)
	room_foreground_counters_cache.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
		return str((left_value as Dictionary).get("id", "")) < str((right_value as Dictionary).get("id", ""))
	)
	room_surface_draw_cache_valid = true


func _validate_developer_placement_preview(refresh_panel: bool = true) -> void:
	developer_placement_valid = false
	developer_placement_surface_id = ""
	developer_placement_overlap_ids.clear()
	var object_data := _scene_object(selected_object_id)
	if object_data.is_empty() or not developer_placement_pending_rect.has_area():
		if refresh_panel:
			_update_developer_placement_panel()
		return
	var placement_class := str(object_data.get("placement_class", "")).strip_edges()
	if placement_class.is_empty():
		placement_class = EnvironmentPlacementScript.classify(object_data, str(object_data.get("interaction_type", object_data.get("type", ""))), selected_object_id, str(object_data.get("prop", object_data.get("icon_key", ""))))
	var support := EnvironmentPlacementScript.support_for_rect_on_surfaces(_developer_placement_surface_map(), placement_class, developer_placement_pending_rect)
	developer_placement_valid = Rect2(Vector2.ZERO, Vector2(BOARD_SIZE)).encloses(developer_placement_pending_rect)
	developer_placement_surface_id = str(support.get("surface_id", ""))
	for other_value in _active_scene_objects():
		if typeof(other_value) != TYPE_DICTIONARY:
			continue
		var other := other_value as Dictionary
		var other_id := str(other.get("id", ""))
		if other_id.is_empty() or other_id == selected_object_id:
			continue
		if developer_placement_pending_rect.intersects(_developer_edit_rect_for_object(other)):
			developer_placement_overlap_ids.append(other_id)
	if refresh_panel:
		_update_developer_placement_panel()


func _cancel_developer_placement_preview() -> void:
	clear_developer_placement_preview()


func _finish_developer_placement_edit() -> void:
	developer_placement_dragging = false
	if not developer_placement_pending_rect.has_area():
		_update_developer_placement_panel()
		return
	var changed := not developer_placement_original_rect.has_area() \
			or not developer_placement_pending_rect.position.is_equal_approx(developer_placement_original_rect.position) \
			or not developer_placement_pending_rect.size.is_equal_approx(developer_placement_original_rect.size)
	if changed and developer_placement_valid:
		_lock_developer_placement()
		return
	clear_developer_placement_preview()


func _developer_edit_rect_for_object(object_data: Dictionary) -> Rect2:
	if developer_placement_mode and developer_placement_pending_rect.has_area() \
			and str(object_data.get("id", "")) == selected_object_id:
		return developer_placement_pending_rect
	return _board_rect_for_object_at_position(object_data, object_data.get("position", Vector2(0.5, 0.5)))


func _lock_developer_placement() -> void:
	if not developer_placement_valid or not developer_placement_pending_rect.has_area():
		return
	var request := _developer_placement_request()
	request["defer_refresh"] = true
	request["_undo_context_key"] = _developer_slot_snapshot_context_key(foundation_snapshot)
	var render_generation := environment_snapshot_render_generation
	clear_developer_placement_preview(false, false)
	developer_placement_lock_requested.emit(request)
	if _developer_placement_lock_failed(request):
		return
	_record_developer_placement_undo(request)
	if environment_snapshot_render_generation == render_generation:
		developer_placement_authority_dirty = true
		_invalidate_developer_placement_geometry_caches()
		_update_developer_placement_panel()
	_apply_saved_developer_placement(request)


func _save_developer_placement_to_project() -> void:
	var saved_request: Dictionary = {}
	var render_generation := environment_snapshot_render_generation
	if developer_placement_pending_rect.has_area():
		if not developer_placement_valid:
			return
		saved_request = _developer_placement_request()
		saved_request["defer_refresh"] = true
		clear_developer_placement_preview(false, false)
		developer_placement_lock_requested.emit(saved_request)
		if _developer_placement_lock_failed(saved_request):
			return
	developer_placement_promote_requested.emit()
	if environment_snapshot_render_generation == render_generation:
		developer_placement_authority_dirty = true
		_invalidate_developer_placement_geometry_caches()
		_update_developer_placement_panel()
	if not saved_request.is_empty():
		_apply_saved_developer_placement(saved_request)


func _developer_placement_lock_failed(request: Dictionary) -> bool:
	return bool(request.get("_placement_lock_handled", false)) \
		and not bool(request.get("_placement_lock_persisted", false))


func _developer_placement_reset_failed(request: Dictionary) -> bool:
	return bool(request.get("_placement_reset_handled", false)) \
		and not bool(request.get("_placement_reset_persisted", false))


func _apply_saved_developer_placement(request: Dictionary) -> void:
	var object_id := str(request.get("object_id", "")).strip_edges()
	if object_id.is_empty() or object_id != selected_object_id:
		return
	var object_data := _scene_object(object_id)
	if object_data.is_empty():
		return
	var position_value: Variant = request.get("preview_top_left", request.get("position", Vector2.ZERO))
	if typeof(position_value) != TYPE_VECTOR2:
		return
	var size_value: Variant = request.get("size", Vector2.ZERO)
	var size: Vector2 = size_value if typeof(size_value) == TYPE_VECTOR2 else Vector2.ZERO
	if size.x <= 0.0 or size.y <= 0.0:
		size = _developer_edit_rect_for_object(object_data).size
	_set_developer_preview_object_rect(Rect2(position_value as Vector2, size))
	queue_redraw()


func _reset_developer_placement() -> void:
	var request := _developer_placement_request()
	if request.is_empty():
		return
	var render_generation := environment_snapshot_render_generation
	request["_undo_context_key"] = _developer_slot_snapshot_context_key(foundation_snapshot)
	clear_developer_placement_preview(false, false)
	developer_placement_reset_requested.emit(request)
	if _developer_placement_reset_failed(request):
		return
	_record_developer_placement_undo(request)
	if environment_snapshot_render_generation == render_generation:
		_invalidate_developer_placement_geometry_caches()
		_update_developer_placement_panel()
		queue_redraw()


func _developer_slot_environment() -> Dictionary:
	return {
		"archetype_id": str(foundation_snapshot.get("archetype_id", foundation_snapshot.get("id", environment_id))),
		"current_layer_id": str(foundation_snapshot.get("current_layer_id", foundation_snapshot.get("layer_id", ""))),
		"scenario_id": str(foundation_snapshot.get("scenario_id", "")),
		"scenario_state": _copy_dictionary(foundation_snapshot.get("scenario_state", {})),
		"scenario_sequence_state": _copy_dictionary(foundation_snapshot.get("scenario_sequence_state", {})),
	}


func _developer_slots(include_hidden: bool = false) -> Array:
	if foundation_snapshot.is_empty() and environment_id.is_empty():
		return []
	var available_slots := _developer_available_slots()
	if include_hidden:
		return available_slots
	if developer_visible_slots_cache_valid:
		return developer_visible_slots_cache
	var slots: Array = []
	for slot_value in available_slots:
		var slot := slot_value as Dictionary
		if _developer_slot_visible_in_preview(slot):
			slots.append(slot)
	developer_visible_slots_cache = slots
	developer_visible_slots_cache_valid = true
	return developer_visible_slots_cache


func _developer_available_slots() -> Array:
	_ensure_developer_slot_cache()
	if developer_available_slots_cache_valid:
		return developer_available_slots_cache
	var slots: Array = []
	for slot_value in developer_slots_cache:
		var slot := slot_value as Dictionary
		if _developer_slot_family_available(_developer_slot_family(slot)):
			slots.append(slot)
	developer_available_slots_cache = slots
	developer_available_slots_cache_valid = true
	return developer_available_slots_cache


func _developer_authored_slots() -> Array:
	_ensure_developer_slot_cache()
	return developer_slots_cache


func _ensure_developer_slot_cache() -> void:
	if developer_slots_cache_valid:
		return
	developer_slot_cache_rebuild_count += 1
	var surface_map := _developer_placement_surface_map()
	var slots: Array = []
	var slots_by_id: Dictionary = {}
	var slot_rects_by_id: Dictionary = {}
	var slot_positions_by_id: Dictionary = {}
	for field in SLOT_COLLECTION_FIELDS:
		for slot_value in _array_view(surface_map.get(field, [])):
			if typeof(slot_value) != TYPE_DICTIONARY:
				continue
			var slot := slot_value as Dictionary
			var slot_id := str(slot.get("id", "")).strip_edges()
			if slot_id.is_empty():
				continue
			slots.append(slot)
			slots_by_id[slot_id] = slot
			var position := _developer_slot_position(slot)
			var rect_values := _array_view(slot.get("hit_rect", []))
			var rect := Rect2(position - Vector2(22.0, 22.0), Vector2(44.0, 44.0))
			if rect_values.size() >= 4:
				rect = Rect2(float(rect_values[0]), float(rect_values[1]), float(rect_values[2]), float(rect_values[3]))
			slot_positions_by_id[slot_id] = position
			slot_rects_by_id[slot_id] = rect
	slots.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
		var left := left_value as Dictionary
		var right := right_value as Dictionary
		var left_kind := str(left.get("kind", ""))
		var right_kind := str(right.get("kind", ""))
		return str(left.get("id", "")) < str(right.get("id", "")) if left_kind == right_kind else left_kind < right_kind
	)
	developer_slots_cache = slots
	developer_slots_by_id_cache = slots_by_id
	developer_slot_rects_by_id_cache = slot_rects_by_id
	developer_slot_positions_by_id_cache = slot_positions_by_id
	developer_slots_cache_valid = true


func _developer_slot_active_family() -> String:
	if bool(developer_slot_family_filters.get("all", false)):
		return "all"
	for family_value in SLOT_FAMILIES:
		var family := str(family_value)
		if bool(developer_slot_family_filters.get(family, false)):
			return family
	return "fixed"


func _developer_slot_visible_in_preview(slot: Dictionary) -> bool:
	if not _developer_slot_family_visible(_developer_slot_family(slot)):
		return false
	return _developer_slot_visible_by_detail(slot)


func _developer_slot_visible_by_detail(slot: Dictionary) -> bool:
	if not _developer_slot_occupant_records(str(slot.get("id", ""))).is_empty():
		return true
	if _developer_slot_is_required(slot):
		return true
	if _developer_slot_is_runtime_reserve(slot):
		return developer_slot_show_runtime_reserves
	return developer_slot_show_empty_capacity


func _developer_slot_is_runtime_reserve(slot: Dictionary) -> bool:
	if bool(slot.get("runtime_reserve", false)):
		return true
	var capacity_role := str(slot.get("capacity_role", "")).strip_edges().to_lower()
	if capacity_role == "runtime_reserve":
		return true
	var metadata := _copy_dictionary(slot.get("metadata", {}))
	return bool(metadata.get("runtime_reserve", false)) \
			or str(metadata.get("capacity_role", "")).strip_edges().to_lower() == "runtime_reserve"


func _developer_slot_reserve_reason(slot: Dictionary) -> String:
	var reason := str(slot.get("reserve_reason", "")).strip_edges()
	if reason.is_empty():
		reason = str(_copy_dictionary(slot.get("metadata", {})).get("reserve_reason", "")).strip_edges()
	return reason.replace("_", " ").capitalize()


func _developer_slot_is_required(slot: Dictionary) -> bool:
	if bool(slot.get("occupancy_required", false)):
		return true
	var slot_id := str(slot.get("id", "")).strip_edges()
	if scene_object_cache_valid:
		return developer_required_slot_ids_cache.has(slot_id)
	for row_value in _developer_manifest_rows():
		if typeof(row_value) != TYPE_DICTIONARY:
			continue
		var row := row_value as Dictionary
		if bool(row.get("active", true)) and bool(row.get("physical", true)) \
				and bool(row.get("required", false)) \
				and str(row.get("exact_slot_id", "")).strip_edges() == slot_id:
			return true
	for occupant_value in _developer_slot_occupant_records(slot_id):
		if typeof(occupant_value) == TYPE_DICTIONARY \
				and bool((occupant_value as Dictionary).get("manifest_required", false)):
			return true
	return false


func _developer_slot_family_counts(family: String) -> Dictionary:
	var total := 0
	var visible := 0
	for slot_value in _developer_slots(true):
		var slot := slot_value as Dictionary
		if family != "all" and _developer_slot_family(slot) != family:
			continue
		total += 1
		if _developer_slot_visible_by_detail(slot):
			visible += 1
	return {"visible": visible, "total": total}


func _update_developer_slot_filter_labels() -> void:
	var required_review_families := _developer_slot_required_review_families()
	var family_labels := {
		"fixed": "Fixed",
		"event": "Events",
		"scenario": "Scenario",
		"exit": "Exits",
		"all": "All",
	}
	for family_value in SLOT_FILTER_OPTIONS:
		var family := str(family_value)
		var button_value: Variant = developer_slot_filter_buttons.get(family)
		if not (button_value is BaseButton):
			continue
		var available := family == "all" or _developer_slot_family_available(family)
		(button_value as BaseButton).visible = available
		(button_value as BaseButton).disabled = not available
		var counts := _developer_slot_family_counts(family)
		var review_status := "All available families" if family == "all" else "Optional"
		if family != "all" and required_review_families.has(family):
			review_status = "Reviewed" if bool(developer_slot_reviewed_families.get(family, false)) else "TODO"
		(button_value as BaseButton).text = str(family_labels.get(family, family.capitalize()))
		(button_value as BaseButton).tooltip_text = "%s slots: %d/%d shown. Review: %s." % [
			family.capitalize(),
			int(counts.get("visible", 0)),
			int(counts.get("total", 0)),
			review_status,
		]


func _developer_slot_preview_context() -> Dictionary:
	var sequence_state := _copy_dictionary(foundation_snapshot.get("scenario_sequence_state", {}))
	var scenario_state := _copy_dictionary(foundation_snapshot.get("scenario_state", {}))
	var projection := _copy_dictionary(foundation_snapshot.get("scenario_sequence_projection", {}))
	var scenario_id := EnvironmentPlacementScript.active_scenario_id(foundation_snapshot)
	var scenario_name := str(foundation_snapshot.get("scenario_display_name", scenario_state.get("display_name", ""))).strip_edges()
	if scenario_name.is_empty():
		scenario_name = _developer_friendly_identifier(scenario_id)
	var phase_id := str(projection.get("phase_id", sequence_state.get("phase_id", ""))).strip_edges()
	var status := str(projection.get("status", sequence_state.get("status", ""))).strip_edges()
	var resolved_outcomes := _array_view(projection.get("resolved_outcomes", sequence_state.get("resolved_outcomes", [])))
	var outcome_id := str(resolved_outcomes.back()).strip_edges() if not resolved_outcomes.is_empty() else ""
	var label := "Active preview: no scenario"
	if not scenario_id.is_empty():
		label = "Active preview: %s" % scenario_name
		if not phase_id.is_empty():
			label += " · %s" % _developer_friendly_identifier(phase_id)
		elif not outcome_id.is_empty():
			label += " · Aftermath: %s" % _developer_friendly_identifier(outcome_id)
		elif not status.is_empty() and status.to_lower() != "active":
			label += " · %s" % _developer_friendly_identifier(status)
	return {
		"scenario_id": scenario_id,
		"scenario_name": scenario_name,
		"phase_id": phase_id,
		"status": status,
		"outcome_id": outcome_id,
		"label": label,
	}


func _developer_friendly_identifier(value: String) -> String:
	var friendly := value.strip_edges().replace("_", " ").replace("-", " ")
	return friendly.capitalize() if not friendly.is_empty() else ""


func _developer_slot(slot_id: String) -> Dictionary:
	var clean_id := slot_id.strip_edges()
	if clean_id.is_empty() or (foundation_snapshot.is_empty() and environment_id.is_empty()):
		return {}
	_ensure_developer_slot_cache()
	var slot_value: Variant = developer_slots_by_id_cache.get(clean_id, {})
	return slot_value as Dictionary if typeof(slot_value) == TYPE_DICTIONARY else {}


func _developer_slot_rect(slot: Dictionary) -> Rect2:
	var slot_id := str(slot.get("id", "")).strip_edges()
	var cached_value: Variant = developer_slot_rects_by_id_cache.get(slot_id)
	if typeof(cached_value) == TYPE_RECT2:
		return cached_value
	var values := _array_view(slot.get("hit_rect", []))
	if values.size() >= 4:
		return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))
	var position := _developer_slot_position(slot)
	return Rect2(position - Vector2(22.0, 22.0), Vector2(44.0, 44.0))


func _developer_slot_visual_rect(slot: Dictionary, base_rect: Rect2 = Rect2()) -> Rect2:
	var authored_rect := _developer_slot_rect(slot)
	var rect := base_rect if base_rect.has_area() else authored_rect
	var scale := _developer_slot_object_scale(slot)
	for occupant in _developer_slot_occupant_records(str(slot.get("id", ""))):
		if typeof(occupant) != TYPE_DICTIONARY:
			continue
		var model := _slot_machine_world_visual_rect(occupant, rect, scale)
		if model.has_area():
			return _games.slot_frame_rect(model)
	if not rect.has_area() or is_equal_approx(scale, 1.0):
		return rect
	var anchor := _developer_slot_position(slot) + rect.position - authored_rect.position
	return Rect2(anchor + (rect.position - anchor) * scale, rect.size * scale)


func _developer_slot_position(slot: Dictionary) -> Vector2:
	var slot_id := str(slot.get("id", "")).strip_edges()
	var cached_value: Variant = developer_slot_positions_by_id_cache.get(slot_id)
	if typeof(cached_value) == TYPE_VECTOR2:
		return cached_value
	var values := _array_view(slot.get("pos", []))
	if values.size() < 2:
		return Vector2.ZERO
	return Vector2(float(values[0]), float(values[1]))


func _developer_slot_occupants(slot_id: String) -> Array[String]:
	var occupants: Array[String] = []
	for object_data in _developer_slot_occupant_records(slot_id):
		var label := str(object_data.get("label", "")).strip_edges()
		if label.is_empty():
			label = _developer_friendly_identifier(str(object_data.get("id", "object")).get_slice(":", 1))
		if label.is_empty():
			label = "Object"
		if not occupants.has(label):
			occupants.append(label)
	occupants.sort()
	return occupants


func _developer_slot_occupant_records(slot_id: String) -> Array:
	if scene_object_cache_valid:
		var cached_value: Variant = developer_slot_occupants_by_id_cache.get(slot_id, [])
		return cached_value as Array if typeof(cached_value) == TYPE_ARRAY else []
	var occupants: Array = []
	for object_value in foundation_scene_objects:
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object_data := object_value as Dictionary
		if str(object_data.get("slot_id", "")) == slot_id:
			occupants.append(object_data)
	return occupants


func _developer_slot_contains_object(slot_id: String, object_id: String) -> bool:
	if slot_id.is_empty() or object_id.is_empty():
		return false
	for object_value in _developer_slot_occupant_records(slot_id):
		if typeof(object_value) == TYPE_DICTIONARY \
				and str((object_value as Dictionary).get("id", "")) == object_id:
			return true
	return false


func _developer_slot_primary_label(slot: Dictionary) -> String:
	var label := _developer_slot_unqualified_label(slot)
	if not bool(slot.get("scenario_instance", false)) or not _developer_slot_label_repeats(label, slot):
		return label
	var qualifier := _developer_slot_zone_label(slot)
	if qualifier.is_empty():
		qualifier = "Position %d" % int(slot.get("scenario_ordinal", 0))
	elif _developer_slot_label_and_zone_repeat(label, qualifier, slot):
		qualifier += " %d" % int(slot.get("scenario_ordinal", 0))
	return "%s - %s" % [label, qualifier]


func _developer_slot_unqualified_label(slot: Dictionary) -> String:
	var occupants := _developer_slot_occupants(str(slot.get("id", "")))
	if occupants.size() == 1:
		return occupants[0]
	if occupants.size() > 1:
		return "%s +%d" % [occupants[0], occupants.size() - 1]
	if bool(slot.get("scenario_instance", false)):
		var claimant_labels := _developer_slot_claimant_labels(slot)
		if claimant_labels.size() == 1:
			return claimant_labels[0]
		if claimant_labels.size() > 1:
			var alternate_count := claimant_labels.size() - 1
			return "%s (+%d alternate%s)" % [
				claimant_labels[0],
				alternate_count,
				"" if alternate_count == 1 else "s",
			]
	return _developer_slot_capacity_label(slot)


func _developer_slot_label_repeats(label: String, slot: Dictionary) -> bool:
	var normalized := label.strip_edges().to_lower()
	if normalized.is_empty():
		return false
	for candidate_value in _developer_slots(true):
		var candidate := candidate_value as Dictionary
		if str(candidate.get("id", "")) == str(slot.get("id", "")) \
				or not bool(candidate.get("scenario_instance", false)):
			continue
		if _developer_slot_unqualified_label(candidate).strip_edges().to_lower() == normalized:
			return true
	return false


func _developer_slot_label_and_zone_repeat(label: String, qualifier: String, slot: Dictionary) -> bool:
	var normalized_label := label.strip_edges().to_lower()
	var normalized_zone := qualifier.strip_edges().to_lower()
	for candidate_value in _developer_slots(true):
		var candidate := candidate_value as Dictionary
		if str(candidate.get("id", "")) == str(slot.get("id", "")) \
				or not bool(candidate.get("scenario_instance", false)):
			continue
		if _developer_slot_unqualified_label(candidate).strip_edges().to_lower() == normalized_label \
				and _developer_slot_zone_label(candidate).strip_edges().to_lower() == normalized_zone:
			return true
	return false


func _developer_slot_zone_label(slot: Dictionary) -> String:
	var zone_ids := _array_view(slot.get("scenario_zone_ids", []))
	var zone_id := str(zone_ids[0]).strip_edges() if not zone_ids.is_empty() else ""
	if zone_id.is_empty():
		zone_id = str(slot.get("zone_id", "")).strip_edges()
	return _developer_friendly_identifier(zone_id)


func _developer_slot_capacity_label(slot: Dictionary) -> String:
	var physical_role := str(slot.get("physical_role", "")).strip_edges()
	var slot_id := str(slot.get("id", "")).strip_edges()
	var family := _developer_slot_family(slot)
	var identity := slot_id.get_slice(".", 1) if slot_id.contains(".") else slot_id
	var suffix := identity.get_slice("_", identity.get_slice_count("_") - 1)
	if not physical_role.is_empty():
		if suffix.is_valid_int() and not physical_role.ends_with(" %s" % suffix):
			return "%s %s" % [physical_role, suffix]
		return physical_role
	if family in ["fixed", "exit"]:
		return _developer_friendly_identifier(identity)
	var placement_class := str(slot.get("footprint_class", "capacity")).strip_edges()
	var label := _developer_friendly_identifier(placement_class)
	if suffix.is_valid_int():
		label += " %s" % suffix
	return label


func _developer_slot_known_claimants(slot: Dictionary) -> Array[String]:
	var claimants: Array[String] = []
	for claimant_value in _array_view(slot.get("occupant_ids", [])):
		var claimant := str(claimant_value).strip_edges()
		if not claimant.is_empty() and not claimants.has(claimant):
			claimants.append(claimant)
	claimants.sort()
	return claimants


func _developer_slot_claimant_labels(slot: Dictionary) -> Array[String]:
	if not bool(slot.get("scenario_instance", false)):
		return []
	var candidates: Array[Dictionary] = []
	var authored_labels := _array_view(slot.get("scenario_occupant_labels", []))
	for label_value in authored_labels:
		var authored_label := str(label_value).strip_edges()
		if authored_label.is_empty():
			continue
		candidates.append({
			"label": authored_label,
			"priority": 10 if authored_label.to_lower().begins_with("aftermath:") else 0,
		})
	var scenario_id := str(slot.get("scenario_id", "")).strip_edges()
	if candidates.is_empty():
		for claimant in _developer_slot_known_claimants(slot):
			var label := _developer_slot_claimant_label(claimant, scenario_id)
			if label.is_empty():
				continue
			candidates.append({
				"label": label,
				"priority": 10 if claimant.to_lower().contains("aftermath_") else 0,
			})
	candidates.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
		var left := left_value as Dictionary
		var right := right_value as Dictionary
		var left_priority := int(left.get("priority", 0))
		var right_priority := int(right.get("priority", 0))
		return str(left.get("label", "")) < str(right.get("label", "")) if left_priority == right_priority else left_priority < right_priority
	)
	var labels: Array[String] = []
	var normalized_labels: Dictionary = {}
	for candidate in candidates:
		var label := str(candidate.get("label", ""))
		var normalized := label.strip_edges().to_lower()
		if normalized.is_empty() or normalized_labels.has(normalized):
			continue
		normalized_labels[normalized] = true
		labels.append(label)
	return labels


func _developer_slot_claimant_label(claimant_id: String, scenario_id: String) -> String:
	var identity := claimant_id.strip_edges()
	if identity.begins_with("meta_sal_shelf:"):
		var shelf_index := identity.get_slice(":", 1)
		if shelf_index.is_valid_int():
			return "Sal's Shelf Slot %d" % (int(shelf_index) + 1)
	if _developer_slot_claimant_is_action_only(identity):
		return ""
	var double_separator := identity.find("::")
	if double_separator >= 0:
		identity = identity.substr(double_separator + 2)
	else:
		var separator := identity.find(":")
		if separator >= 0:
			identity = identity.substr(separator + 1)
	var scenario_prefix := "%s_" % scenario_id
	if not scenario_id.is_empty() and identity.begins_with(scenario_prefix):
		identity = identity.trim_prefix(scenario_prefix)
	if identity.begins_with("scenario_"):
		identity = identity.trim_prefix("scenario_")
	var aftermath := identity.begins_with("aftermath_")
	if aftermath:
		identity = identity.trim_prefix("aftermath_")
	for suffix in ["_actor", "_prop"]:
		if identity.ends_with(suffix):
			identity = identity.left(identity.length() - suffix.length())
	var label := _developer_friendly_identifier(identity)
	return "Aftermath: %s" % label if aftermath and not label.is_empty() else label


func _developer_slot_claimant_is_action_only(identity: String) -> bool:
	var tokens := identity.to_lower().split("_", false)
	var count := tokens.size()
	if count >= 2 and tokens[count - 2] == "task" and tokens[count - 1].is_valid_int():
		return true
	return count >= 4 \
		and tokens[count - 4] == "work" \
		and tokens[count - 3].is_valid_int() \
		and tokens[count - 2] == "choice" \
		and tokens[count - 1].is_valid_int()


func _developer_slot_family(slot: Dictionary) -> String:
	var family := str(slot.get("kind", "")).strip_edges().to_lower()
	if family in SLOT_FAMILIES:
		return family
	var slot_id := str(slot.get("id", "")).strip_edges().to_lower()
	var separator := slot_id.find(".")
	if separator > 0:
		family = slot_id.left(separator)
	return family if family in SLOT_FAMILIES else "unknown"


func _developer_slot_family_visible(family: String) -> bool:
	return bool(developer_slot_family_filters.get(family, false))


func _developer_slot_family_color(family: String) -> Color:
	match family:
		"fixed": return C_CYAN
		"event": return C_AMBER
		"scenario": return C_PURPLE_2
		"exit": return C_PINK
	return C_SOFT


func _developer_manifest_rows() -> Array:
	var manifest_value: Variant = foundation_snapshot.get("object_manifest", {})
	if typeof(manifest_value) != TYPE_DICTIONARY:
		return []
	return _array_view((manifest_value as Dictionary).get("rows", []))


func _developer_slot_state(slot: Dictionary, comparison_slots: Array = []) -> Dictionary:
	var slot_id := str(slot.get("id", "")).strip_edges()
	var family := _developer_slot_family(slot)
	var placement_class := str(slot.get("footprint_class", "")).strip_edges()
	var support_id := str(slot.get("support_id", "")).strip_edges()
	var required := _developer_slot_is_required(slot)
	var occupants := _developer_slot_occupant_records(slot_id)
	var warnings: Array[String] = []
	if str(slot.get("kind", family)).strip_edges().to_lower() != family:
		warnings.append("kind/prefix mismatch")
	if required and occupants.is_empty():
		warnings.append("required occupant missing")
	if occupants.size() > 1:
		warnings.append("multiple occupants")
	var slot_rect := _developer_slot_visual_rect(slot)
	var diagnose_overlap := slot_id == developer_slot_selected_id or _developer_slot_is_context_active(slot)
	if diagnose_overlap:
		var slots_to_compare := comparison_slots if not comparison_slots.is_empty() else _developer_slot_overlap_candidates(slot_id)
		for other_value in slots_to_compare:
			var other := other_value as Dictionary
			var other_id := str(other.get("id", ""))
			if other_id != slot_id \
					and _developer_slot_is_context_active(slot) \
					and _developer_slot_is_context_active(other) \
					and slot_rect.intersects(_developer_slot_visual_rect(other)):
				warnings.append("overlaps %s" % other_id)
				break
	for occupant_value in occupants:
		var occupant := occupant_value as Dictionary
		var occupant_family := str(occupant.get("manifest_family", occupant.get("slot_family", ""))).strip_edges().to_lower()
		if occupant_family.is_empty():
			var occupant_slot := str(occupant.get("slot_id", ""))
			var separator := occupant_slot.find(".")
			if separator > 0:
				occupant_family = occupant_slot.left(separator)
		if not occupant_family.is_empty() and occupant_family != family:
			warnings.append("family crossover: %s" % occupant_family)
		var occupant_class := str(occupant.get("placement_class", "")).strip_edges()
		if not placement_class.is_empty() and not occupant_class.is_empty() and occupant_class != placement_class:
			warnings.append("class mismatch: %s" % occupant_class)
		var metadata := _copy_dictionary(occupant.get("manifest_metadata", {}))
		var occupant_support := str(occupant.get("support_id", metadata.get("support_id", ""))).strip_edges()
		if not support_id.is_empty() and not occupant_support.is_empty() and occupant_support != support_id:
			warnings.append("support mismatch: %s" % occupant_support)
	return {
		"family": family,
		"required": required,
		"occupants": occupants,
		"warnings": warnings,
	}


func _developer_slot_is_context_active(slot: Dictionary) -> bool:
	var slot_id := str(slot.get("id", "")).strip_edges()
	return _developer_slot_is_required(slot) or not _developer_slot_occupant_records(slot_id).is_empty()


func _developer_slot_overlap_candidates(selected_slot_id: String = "") -> Array:
	var candidates: Array = []
	for slot_value in _developer_slots(true):
		var slot := slot_value as Dictionary
		var slot_id := str(slot.get("id", ""))
		if slot_id != selected_slot_id:
			candidates.append(slot)
	return candidates


func _developer_slot_overlap_summary() -> Dictionary:
	if developer_slot_overlap_summary_cache_valid:
		return developer_slot_overlap_summary_cache
	developer_slot_overlap_audit_count += 1
	var slots := _developer_slots(true)
	var active_pairs: Array[String] = []
	var alternative_pairs: Array[String] = []
	for left_index in range(slots.size()):
		var left := slots[left_index] as Dictionary
		var left_id := str(left.get("id", ""))
		var left_rect := _developer_slot_visual_rect(left)
		for right_index in range(left_index + 1, slots.size()):
			var right := slots[right_index] as Dictionary
			if not left_rect.intersects(_developer_slot_visual_rect(right)):
				continue
			var right_id := str(right.get("id", ""))
			var pair_label := "%s / %s" % [left_id, right_id]
			if _developer_slot_is_context_active(left) and _developer_slot_is_context_active(right):
				active_pairs.append(pair_label)
			else:
				alternative_pairs.append(pair_label)
	developer_slot_overlap_summary_cache = {
		"active_count": active_pairs.size(),
		"active_pairs": active_pairs,
		"alternative_count": alternative_pairs.size(),
		"alternative_pairs": alternative_pairs,
	}
	developer_slot_overlap_summary_cache_valid = true
	return developer_slot_overlap_summary_cache


func _developer_slot_label_ids() -> Array[String]:
	var result: Array[String] = []
	for slot_id in [developer_slot_selected_id, developer_slot_hovered_id]:
		var clean_id := str(slot_id).strip_edges()
		if clean_id.is_empty() or result.has(clean_id):
			continue
		var slot := _developer_slot(clean_id)
		if not slot.is_empty() and _developer_slot_visible_in_preview(slot):
			result.append(clean_id)
	return result


func _developer_slot_id_at_local_position(local_position: Vector2) -> String:
	var board_position := _local_to_board_position(local_position)
	var selected := _developer_slot(developer_slot_selected_id)
	if not selected.is_empty():
		var selected_base_rect := developer_slot_pending_rect if developer_slot_pending_rect.has_area() else _developer_slot_rect(selected)
		var selected_rect := _developer_slot_visual_rect(selected, selected_base_rect)
		if _room_model_rect(selected_rect).has_point(board_position):
			return developer_slot_selected_id
	var slots := _developer_slots()
	for index in range(slots.size() - 1, -1, -1):
		var slot := slots[index] as Dictionary
		if _room_model_rect(_developer_slot_visual_rect(slot)).has_point(board_position):
			return str(slot.get("id", ""))
	return ""


func _handle_developer_slot_placement_input(event: InputEvent) -> bool:
	if _developer_placement_undo_shortcut_pressed(event):
		_undo_developer_placement_change()
		return true
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_F2:
		_toggle_developer_placement_panel_minimized()
		return true
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if developer_slot_dragging:
			_update_developer_slot_placement_preview(_local_to_placement_position(motion.position) - developer_slot_drag_offset)
		else:
			var hovered_slot_id := _developer_slot_id_at_local_position(motion.position)
			if hovered_slot_id != developer_slot_hovered_id:
				developer_slot_hovered_id = hovered_slot_id
				var hovered_slot := _developer_slot(hovered_slot_id)
				if hovered_slot.is_empty():
					tooltip_text = ""
				else:
					var hover_scope := "SCENARIO-LOCAL" if _developer_slot_scope(hovered_slot) == "scenario_local" else "ROOM-SHARED"
					if not _developer_slot_is_editable(hovered_slot):
						hover_scope += " / LOCKED"
					tooltip_text = "%s\n%s\n%s" % [_developer_slot_primary_label(hovered_slot), hovered_slot_id, hover_scope]
					var known_claimants := _developer_slot_claimant_labels(hovered_slot)
					if not known_claimants.is_empty():
						var shown_claimants := known_claimants.slice(0, mini(5, known_claimants.size()))
						tooltip_text += "\nKnown roles: %s" % ", ".join(shown_claimants)
						if known_claimants.size() > shown_claimants.size():
							tooltip_text += " +%d" % (known_claimants.size() - shown_claimants.size())
				_update_developer_placement_panel()
				queue_redraw()
		return true
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_event.pressed:
				_begin_developer_slot_placement_drag(mouse_event.position)
			else:
				_finish_developer_slot_placement_edit()
			return true
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
			_cancel_developer_slot_placement_preview()
			return true
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_developer_slot_placement_drag(touch.position)
		else:
			_finish_developer_slot_placement_edit()
		return true
	if event is InputEventScreenDrag:
		if developer_slot_dragging:
			var drag := event as InputEventScreenDrag
			_update_developer_slot_placement_preview(_local_to_placement_position(drag.position) - developer_slot_drag_offset)
		return true
	if event.is_action_pressed("ui_cancel"):
		_cancel_developer_slot_placement_preview()
		return true
	if event.is_action_pressed("ui_accept") and developer_slot_pending_rect.has_area():
		_lock_developer_slot_placement()
		return true
	var nudge := Vector2.ZERO
	if event.is_action_pressed("ui_left"):
		nudge.x = -1.0
	elif event.is_action_pressed("ui_right"):
		nudge.x = 1.0
	elif event.is_action_pressed("ui_up"):
		nudge.y = -1.0
	elif event.is_action_pressed("ui_down"):
		nudge.y = 1.0
	if not nudge.is_zero_approx() and not developer_slot_selected_id.is_empty():
		if event is InputEventKey and (event as InputEventKey).shift_pressed:
			nudge *= 10.0
		var slot := _developer_slot(developer_slot_selected_id)
		if not slot.is_empty() and _developer_slot_is_editable(slot):
			if not developer_slot_original_rect.has_area():
				developer_slot_original_rect = _developer_slot_rect(slot)
			var current_rect := developer_slot_pending_rect if developer_slot_pending_rect.has_area() else developer_slot_original_rect
			_update_developer_slot_placement_preview(current_rect.position + nudge)
		return true
	return false


func _begin_developer_slot_placement_drag(local_position: Vector2) -> void:
	var slot_id := _developer_slot_id_at_local_position(local_position)
	if slot_id.is_empty():
		_finish_developer_slot_placement_edit()
		developer_slot_selected_id = ""
		developer_slot_hovered_id = ""
		_update_developer_placement_panel()
		queue_redraw()
		return
	if slot_id != developer_slot_selected_id:
		_finish_developer_slot_placement_edit()
		developer_slot_selected_id = slot_id
	developer_slot_hovered_id = slot_id
	var slot := _developer_slot(slot_id)
	if slot.is_empty():
		return
	if not _developer_slot_is_editable(slot):
		clear_developer_slot_placement_preview()
		developer_slot_selected_id = slot_id
		developer_slot_hovered_id = slot_id
		_update_developer_placement_panel()
		queue_redraw()
		return
	developer_slot_original_rect = _developer_slot_rect(slot)
	developer_slot_pending_rect = developer_slot_original_rect
	developer_slot_pending_position = _developer_slot_position(slot)
	developer_slot_drag_offset = _local_to_placement_position(local_position) - developer_slot_original_rect.position
	developer_slot_dragging = true
	_validate_developer_slot_placement_preview()
	queue_redraw()


func _update_developer_slot_placement_preview(top_left: Vector2) -> void:
	var slot := _developer_slot(developer_slot_selected_id)
	if slot.is_empty() or not _developer_slot_is_editable(slot):
		return
	if not developer_slot_original_rect.has_area():
		developer_slot_original_rect = _developer_slot_rect(slot)
	var size_value := developer_slot_original_rect.size
	var bounded := Vector2(
		clampf(top_left.x, 0.0, maxf(0.0, BOARD_SIZE.x - size_value.x)),
		clampf(top_left.y, 0.0, maxf(0.0, BOARD_SIZE.y - size_value.y))
	).round()
	var next_rect := Rect2(bounded, size_value)
	if developer_slot_pending_rect.has_area() and developer_slot_pending_rect.is_equal_approx(next_rect):
		return
	developer_slot_pending_rect = next_rect
	developer_slot_pending_position = _developer_slot_position(slot) + bounded - developer_slot_original_rect.position
	_validate_developer_slot_placement_preview(not developer_slot_dragging)
	_queue_developer_drag_redraw()


func _queue_developer_drag_redraw() -> void:
	developer_drag_redraw_pending = true
	_flush_developer_drag_redraw()


func _flush_developer_drag_redraw() -> void:
	if not developer_drag_redraw_pending:
		return
	var now_msec := Time.get_ticks_msec()
	if now_msec - developer_drag_last_redraw_msec < DEVELOPER_DRAG_REDRAW_INTERVAL_MSEC:
		return
	developer_drag_redraw_pending = false
	developer_drag_last_redraw_msec = now_msec
	queue_redraw()


func _validate_developer_slot_placement_preview(refresh_panel: bool = true) -> void:
	var selected_slot := _developer_slot(developer_slot_selected_id)
	var selected_visual_rect := _developer_slot_visual_rect(selected_slot, developer_slot_pending_rect) if not selected_slot.is_empty() else Rect2()
	developer_slot_valid = selected_visual_rect.has_area() and Rect2(Vector2.ZERO, Vector2(BOARD_SIZE)).encloses(selected_visual_rect)
	developer_slot_overlap_ids.clear()
	if not developer_slot_valid:
		if refresh_panel:
			_update_developer_placement_panel()
		return
	for slot_value in _developer_slots(true):
		var slot := slot_value as Dictionary
		var slot_id := str(slot.get("id", ""))
		if slot_id == developer_slot_selected_id:
			continue
		var other_rect := _developer_slot_visual_rect(slot)
		if selected_visual_rect.intersects(other_rect):
			developer_slot_overlap_ids.append(slot_id)
		var route_sensitive := _developer_slot_is_route_endpoint(developer_slot_selected_id) \
				or _developer_slot_is_route_endpoint(slot_id)
		if not _developer_slot_overlap_is_allowed(selected_slot, slot) \
				and route_sensitive \
				and (_developer_slot_is_context_active(slot) or _developer_slot_is_route_endpoint(slot_id)) \
				and _developer_slot_rects_meaningfully_intersect(
					_developer_slot_expanded_rect(selected_visual_rect),
					_developer_slot_expanded_rect(other_rect)
				):
			if not developer_slot_overlap_ids.has(slot_id):
				developer_slot_overlap_ids.append(slot_id)
			developer_slot_valid = false
	if refresh_panel:
		_update_developer_placement_panel()


func _developer_slot_overlap_is_allowed(selected_slot: Dictionary, other_slot: Dictionary) -> bool:
	return _developer_slot_scope(selected_slot) == "scenario_local" \
		or _developer_slot_scope(other_slot) == "scenario_local"


func _developer_slot_is_route_endpoint(slot_id: String) -> bool:
	if slot_id.is_empty():
		return false
	for route_value in _array_view(_developer_placement_surface_map().get("actor_routes", [])):
		if typeof(route_value) != TYPE_DICTIONARY:
			continue
		var route := route_value as Dictionary
		if slot_id in [
			str(route.get("start_slot_id", "")),
			str(route.get("end_slot_id", "")),
			str(route.get("reduced_motion_slot_id", "")),
		]:
			return true
	return false


func _developer_slot_expanded_rect(rect: Rect2) -> Rect2:
	if not rect.has_area():
		return Rect2()
	var minimum := Vector2(SmallScreenPolicyScript.ENVIRONMENT_OBJECT_HIT_SIZE)
	var expanded_size := Vector2(maxf(rect.size.x, minimum.x), maxf(rect.size.y, minimum.y))
	var expanded := Rect2(rect.get_center() - expanded_size * 0.5, expanded_size)
	expanded.position = Vector2(
		clampf(expanded.position.x, 0.0, float(BOARD_SIZE.x) - expanded.size.x),
		clampf(expanded.position.y, 0.0, float(BOARD_SIZE.y) - expanded.size.y)
	)
	return expanded


func _developer_slot_rects_meaningfully_intersect(left: Rect2, right: Rect2) -> bool:
	if not left.has_area() or not right.has_area() or not left.intersects(right):
		return false
	var overlap := left.intersection(right)
	return overlap.size.x > DEVELOPER_ROUTE_COLLISION_EDGE_TOLERANCE \
		and overlap.size.y > DEVELOPER_ROUTE_COLLISION_EDGE_TOLERANCE


func _developer_slot_placement_request() -> Dictionary:
	var slot := _developer_slot(developer_slot_selected_id)
	if slot.is_empty() or not _developer_slot_is_editable(slot):
		return {}
	return {
		"environment": _developer_slot_environment(),
		"field": "slot_positions",
		"slot_id": developer_slot_selected_id,
		"position": developer_slot_pending_position if developer_slot_pending_rect.has_area() else _developer_slot_position(slot),
		"size": _developer_slot_rect(slot).size,
		"slot_kind": str(slot.get("kind", "")),
		"placement_class": str(slot.get("footprint_class", "")),
		"support_id": str(slot.get("support_id", "")),
	}


func _cancel_developer_slot_placement_preview() -> void:
	clear_developer_slot_placement_preview()


func _finish_developer_slot_placement_edit() -> void:
	developer_slot_dragging = false
	if not developer_slot_pending_rect.has_area():
		_update_developer_placement_panel()
		return
	var changed := not developer_slot_pending_rect.position.is_equal_approx(developer_slot_original_rect.position)
	if changed and developer_slot_valid:
		_lock_developer_slot_placement()
		return
	clear_developer_slot_placement_preview()


func _lock_developer_slot_placement() -> void:
	if not developer_slot_valid or not developer_slot_pending_rect.has_area():
		return
	var request := _developer_slot_placement_request()
	request["defer_refresh"] = true
	request["_undo_context_key"] = _developer_slot_snapshot_context_key(foundation_snapshot)
	var render_generation := environment_snapshot_render_generation
	clear_developer_slot_placement_preview(false, false)
	developer_placement_lock_requested.emit(request)
	if _developer_placement_lock_failed(request):
		return
	_record_developer_placement_undo(request)
	if environment_snapshot_render_generation == render_generation:
		developer_placement_authority_dirty = true
		_invalidate_developer_placement_geometry_caches()
		if _apply_authoring_slot_positions_to_scene_objects():
			_capture_developer_slot_scene_object_baseline()
		_update_developer_placement_panel()
		queue_redraw()


func _save_developer_slot_placement_to_project() -> void:
	var render_generation := environment_snapshot_render_generation
	if developer_slot_pending_rect.has_area():
		if not developer_slot_valid:
			return
		var request := _developer_slot_placement_request()
		request["defer_refresh"] = true
		clear_developer_slot_placement_preview(false, false)
		developer_placement_lock_requested.emit(request)
		if _developer_placement_lock_failed(request):
			return
	developer_placement_promote_requested.emit()
	if environment_snapshot_render_generation == render_generation:
		developer_placement_authority_dirty = true
		_invalidate_developer_placement_geometry_caches()
		if _apply_authoring_slot_positions_to_scene_objects():
			_capture_developer_slot_scene_object_baseline()
		_update_developer_placement_panel()
		queue_redraw()


func _reset_developer_slot_placement() -> void:
	var request := _developer_slot_placement_request()
	if request.is_empty():
		return
	var render_generation := environment_snapshot_render_generation
	request["_undo_context_key"] = _developer_slot_snapshot_context_key(foundation_snapshot)
	clear_developer_slot_placement_preview(false, false)
	developer_placement_reset_requested.emit(request)
	if _developer_placement_reset_failed(request):
		return
	_record_developer_placement_undo(request)
	if environment_snapshot_render_generation == render_generation:
		developer_placement_authority_dirty = true
		_invalidate_developer_placement_geometry_caches()
		if _apply_authoring_slot_positions_to_scene_objects():
			_capture_developer_slot_scene_object_baseline()
		_update_developer_placement_panel()
		queue_redraw()


func _capture_developer_slot_scene_object_baseline() -> void:
	developer_slot_scene_object_baseline = []
	for object_value in foundation_scene_objects:
		developer_slot_scene_object_baseline.append(
			(object_value as Dictionary).duplicate(false) if typeof(object_value) == TYPE_DICTIONARY else object_value
		)
	developer_slot_scene_object_baseline_valid = true


func _restore_developer_slot_scene_objects() -> void:
	if not developer_slot_scene_object_baseline_valid:
		return
	foundation_scene_objects = []
	for object_value in developer_slot_scene_object_baseline:
		foundation_scene_objects.append(
			(object_value as Dictionary).duplicate(false) if typeof(object_value) == TYPE_DICTIONARY else object_value
		)
	developer_slot_scene_object_baseline.clear()
	developer_slot_scene_object_baseline_valid = false
	_rebuild_scene_object_cache()
	_invalidate_camera_target()
	_update_camera_target_if_needed()


func _apply_authoring_slot_positions_to_scene_objects(refresh_caches: bool = true) -> bool:
	if not developer_slot_placement_mode or foundation_scene_objects.is_empty():
		return false
	_ensure_developer_slot_cache()
	var changed := false
	for index in range(foundation_scene_objects.size()):
		if typeof(foundation_scene_objects[index]) != TYPE_DICTIONARY:
			continue
		var current := foundation_scene_objects[index] as Dictionary
		var slot_id := str(current.get("slot_id", ""))
		if not developer_slots_by_id_cache.has(slot_id):
			continue
		var rect := _developer_slot_rect(developer_slots_by_id_cache.get(slot_id, {}) as Dictionary)
		var target_position := rect.get_center() / Vector2(BOARD_SIZE)
		var current_position_value: Variant = current.get("position", Vector2.ZERO)
		var current_position: Vector2 = current_position_value if typeof(current_position_value) == TYPE_VECTOR2 else Vector2.ZERO
		var current_size_value: Variant = current.get("size", Vector2.ZERO)
		var current_size: Vector2 = current_size_value if typeof(current_size_value) == TYPE_VECTOR2 else Vector2.ZERO
		if current_position.is_equal_approx(target_position) and current_size.is_equal_approx(rect.size) \
				and not current.has("actor_route_stage"):
			continue
		var object_data := current.duplicate(false)
		object_data["position"] = target_position
		object_data["size"] = rect.size
		object_data.erase("actor_route_stage")
		foundation_scene_objects[index] = object_data
		changed = true
	if changed and refresh_caches:
		_rebuild_scene_object_cache()
		_invalidate_camera_target()
		_update_camera_target_if_needed()
	return changed


func _remember_mouse_press(position: Vector2) -> void:
	last_mouse_press_msec = Time.get_ticks_msec()
	last_mouse_press_position = position


func _remember_touch_press(position: Vector2) -> void:
	last_touch_press_msec = Time.get_ticks_msec()
	last_touch_press_position = position


func _touch_duplicates_recent_mouse_press(position: Vector2) -> bool:
	var elapsed := Time.get_ticks_msec() - last_mouse_press_msec
	if elapsed < 0 or elapsed > EMULATED_TOUCH_SUPPRESS_MS:
		return false
	return position.distance_to(last_mouse_press_position) <= EMULATED_TOUCH_SUPPRESS_DISTANCE


func _mouse_duplicates_recent_touch_press(position: Vector2) -> bool:
	var elapsed := Time.get_ticks_msec() - last_touch_press_msec
	if elapsed < 0 or elapsed > EMULATED_TOUCH_SUPPRESS_MS:
		return false
	return position.distance_to(last_touch_press_position) <= EMULATED_TOUCH_SUPPRESS_DISTANCE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_flush_developer_drag_redraw()
	if apartment != null:
		_update_apartment_view()
	var previous_zoom := camera_zoom
	var previous_offset := camera_offset
	var was_info_animating := info_card_animating
	_advance_room_guides(delta)
	var person_transit_changed := _advance_person_transits()
	var pool_changed := bar_interior != null and bar_interior.visible and bar_interior.advance_pool(delta)
	if pool_changed and bar_pool_view != null:
		bar_pool_view.refresh()
	if reduce_motion:
		flicker = 0.0
		_update_camera_target_if_needed()
		camera_zoom = target_camera_zoom
		camera_offset = target_camera_offset
		_snap_info_card_to_target()
		var snapped_camera_changed := absf(previous_zoom - camera_zoom) > CAMERA_ZOOM_SNAP_EPSILON or previous_offset.distance_squared_to(camera_offset) > CAMERA_OFFSET_SNAP_EPSILON * CAMERA_OFFSET_SNAP_EPSILON
		if snapped_camera_changed or was_info_animating or person_transit_changed or pool_changed:
			queue_redraw()
		if snapped_camera_changed or person_transit_changed:
			view_geometry_changed.emit()
		return
	_advance_bar_edge_pan(delta)
	var scaled_delta := maxf(0.0, delta) * drunk_time_scale
	flicker += scaled_delta
	actor_route_time += scaled_delta
	_update_camera_target_if_needed()
	var speed := FOCUS_LERP_SPEED if camera_focus_active else ROOM_LERP_SPEED
	var weight := _camera_lerp_weight(scaled_delta, speed)
	camera_zoom = lerpf(camera_zoom, target_camera_zoom, weight)
	camera_offset = camera_offset.lerp(target_camera_offset, weight)
	_update_info_card_animation(scaled_delta)
	if absf(camera_zoom - target_camera_zoom) <= CAMERA_ZOOM_SNAP_EPSILON:
		camera_zoom = target_camera_zoom
	if camera_offset.distance_squared_to(target_camera_offset) <= CAMERA_OFFSET_SNAP_EPSILON * CAMERA_OFFSET_SNAP_EPSILON:
		camera_offset = target_camera_offset
	var camera_changed := absf(previous_zoom - camera_zoom) > CAMERA_ZOOM_SNAP_EPSILON or previous_offset.distance_squared_to(camera_offset) > CAMERA_OFFSET_SNAP_EPSILON * CAMERA_OFFSET_SNAP_EPSILON
	if bar_interior != null and bar_interior.visible:
		bar_interior.advance(scaled_delta, bar_pointer, camera_changed)
	if camera_changed and not camera_focus_active and _panorama_active() and bar_pointer != BarInteriorArt.NO_POINTER:
		_set_hovered_object(object_id_at_local_position(bar_pointer))
	if camera_changed or info_card_animating or was_info_animating or person_transit_changed or _scene_idle_animation_redraw_due(scaled_delta):
		queue_redraw()
		if bar_interior != null and bar_interior.visible:
			bar_interior.moving_art.queue_redraw()
		if bar_pool_view != null and bar_pool_view.visible and not pool_changed:
			bar_pool_view.refresh()
	# Rebuild hit regions when actors settle.
	if camera_changed or person_transit_changed:
		view_geometry_changed.emit()


func _scene_idle_animation_active() -> bool:
	# Keep room animation live during placement.
	return not reduce_motion


func _arm_animation_heartbeat() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_process(true)


func _scene_idle_animation_redraw_due(delta: float) -> bool:
	if not _scene_idle_animation_active():
		scene_idle_animation_redraw_accumulator = 0.0
		return false
	scene_idle_animation_redraw_accumulator += maxf(0.0, delta)
	var redraw_interval := _scene_idle_animation_interval_sec()
	if scene_idle_animation_redraw_accumulator < redraw_interval:
		return false
	scene_idle_animation_redraw_accumulator = minf(
		scene_idle_animation_redraw_accumulator - redraw_interval,
		redraw_interval
	)
	scene_idle_animation_redraw_count += 1
	return true


func _scene_idle_animation_interval_sec() -> float:
	var target_fps := WEB_SCENE_IDLE_ANIMATION_FPS if OS.has_feature("web") else SCENE_IDLE_ANIMATION_FPS
	if _grand_casino_web_low_detail():
		target_fps = WEB_GRAND_CASINO_IDLE_ANIMATION_FPS
	return 1.0 / maxf(1.0, target_fps)


func _grand_casino_web_low_detail() -> bool:
	if not OS.has_feature("web"):
		return false
	match environment_id:
		"grand_casino", "grand_casino_high_limit", "grand_casino_back_room", "grand_casino_cage":
			return true
		_:
			return false


func set_room_paint_cover(opaque: bool, city_map_open: bool) -> void:
	if opaque == opaque_cover_active and city_map_open == city_map_backing_only:
		return
	opaque_cover_active = opaque
	city_map_backing_only = city_map_open
	_sync_bar_paint_cover()
	queue_redraw()


func _sync_bar_paint_cover() -> void:
	if bar_interior == null:
		return
	var map_cover := city_map_backing_only and not _developer_placement_mode_active()
	bar_interior.modulate.a = 0.0 if opaque_cover_active or map_cover else 1.0


func _sync_bar_interior(visit_changed: bool) -> void:
	var use_bar_art := environment_id == "bar" and not (use_external_background and background_texture != null)
	if bar_interior == null and use_bar_art:
		bar_interior = BarInteriorArt.new()
		bar_interior.pool.match_boundary.connect(_bar_pool_boundary)
		bar_interior.bottles_dropped.connect(func(count: int) -> void:
			if not _developer_placement_mode_active():
				bar_bottles_dropped.emit(count)
		)
		bar_interior.hide()
		add_child(bar_interior)
		_sync_bar_paint_cover()
	if bar_interior != null and (bar_interior.visible != use_bar_art or (use_bar_art and visit_changed)):
		_clear_bar_pool_focus()
		if bar_pool_view != null and bar_pool_view.visible:
			bar_pool_view.close()
		if use_bar_art:
			bar_interior.reset_visit()
		bar_interior.visible = use_bar_art
		_refresh_room_projection()
		bar_pointer = BarInteriorArt.NO_POINTER
		bar_pan = 0.0
		camera_zoom = 1.0
		camera_offset = Vector2(_bar_pan_offset() if _bar_panorama_active() else 0.0, 0.0)
		_invalidate_camera_target()
	if use_bar_art:
		bar_interior.room_has_dot = foundation_scene_objects.any(func(obj: Dictionary) -> bool:
			return obj.get("id") == "bar:dot" or obj.get("manifest_render_key") == "fixed_host_dot")
		set_pool_night(foundation_snapshot.get("pool_night", {}))
	if bar_pan_control != null:
		bar_pan_control.set_value_no_signal(bar_pan)


func set_pool_night(state: Dictionary) -> void:
	if bar_interior == null:
		return
	bar_interior.set_pool_night(state)
	if bar_pool_view != null:
		bar_pool_view.set_bracket(state)


func _bar_pool_boundary() -> void:
	var state := bar_interior.pool_night
	if bar_interior.PoolNight.playing(str(state.get("phase", ""))):
		bar_pool_match_boundary.emit(state.key, state.phase)


func _bar_art_point(local_position: Vector2) -> Vector2:
	return _local_to_board_position(local_position) * (BarInteriorArt.ART_SIZE / room_board_size) - BarInteriorArt.ART_ORIGIN


func _bar_pool_play_at(local_position: Vector2) -> bool:
	if not _bar_panorama_active() or not focused_game_object.is_empty() or ticket_table_focused:
		return false
	var point := _bar_art_point(local_position)
	var on_table := BarInteriorArt.solid_plane(point) == BarInteriorArt.FurnitureDepth.POOL
	return (on_table or bar_interior.opponent_at(point)) and object_id_at_local_position(local_position).is_empty()


func _select_bar_pool() -> void:
	if bar_pool_focused:
		_open_bar_pool()
		return
	set_selected_object("", false)
	object_focused.emit("")
	bar_pool_focused = true
	_invalidate_camera_target()
	_update_camera_target_if_needed()
	if reduce_motion:
		camera_zoom = target_camera_zoom
		camera_offset = target_camera_offset
	queue_redraw()


func _clear_bar_pool_focus() -> void:
	if bar_pool_focused:
		bar_pool_focused = false
		_invalidate_camera_target()


func _open_bar_pool() -> void:
	if bar_pool_view == null:
		bar_pool_view = BarPoolView.new()
		bar_pool_view.round_requested.connect(bar_pool_round_requested.emit)
		bar_pool_view.bid_requested.connect(bar_pool_bid_requested.emit)
		add_child(bar_pool_view)
		bar_pool_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bar_pool_view.closed.connect(func():
			if is_visible_in_tree():
				grab_focus()
			queue_redraw()
		)
	bar_pointer = BarInteriorArt.NO_POINTER
	bar_pool_view.set_bracket(bar_interior.pool_night)
	bar_pool_view.open(bar_interior.pool, bar_interior.ball_art, reduce_motion)


func close_bar_pool() -> bool:
	if bar_pool_view != null and bar_pool_view.is_visible_in_tree():
		bar_pool_view.back()
		return true
	if bar_pool_focused:
		_clear_bar_pool_focus()
		return true
	return false


func _sync_apartment(visit_changed: bool) -> void:
	var at_home := environment_id == "apartment" and not (use_external_background and background_texture != null)
	if apartment != null and (not at_home or visit_changed):
		apartment.queue_free()
		apartment = null
		_refresh_room_projection()
		_invalidate_camera_target()
		if not _bar_panorama_active():
			bar_pan = 0.0
			camera_zoom = 1.0
			camera_offset = Vector2.ZERO
	if not at_home:
		return
	if apartment == null:
		apartment = ApartmentInterior.new()
		add_child(apartment)
		apartment.room_requested.connect(_enter_apartment_room)
		bar_pointer = BarInteriorArt.NO_POINTER
		_refresh_room_projection()
		bar_pan = 1.0
		if bar_pan_control != null:
			bar_pan_control.set_value_no_signal(bar_pan)
		camera_zoom = 1.0
		camera_offset = Vector2(_bar_pan_offset(), 0.0)
		_invalidate_camera_target()
	update_apartment_clock(int(foundation_snapshot.get("game_clock_minutes", 720)))


func update_apartment_clock(minutes: int) -> void:
	if apartment != null:
		apartment.art.game_hour = posmod(minutes, 1440) / 60.0


func _enter_apartment_room(room: String) -> void:
	if apartment == null or _developer_placement_mode_active():
		return
	apartment.enter(room)
	apartment.room_zoom = 1.14 if room in ApartmentInterior.DOORS else 1.08
	var width := size.x / (board_base_axes.x * apartment.room_zoom) * ApartmentInterior.ART_SIZE.x / room_board_size.x
	bar_pan = apartment.room_pan(room, width)
	if bar_pan_control != null:
		bar_pan_control.set_value_no_signal(bar_pan)
	_set_hovered_object("")
	_invalidate_camera_target()
	if not selected_object_id.is_empty():
		set_selected_object("", false)
		object_focused.emit("")
	queue_redraw()


func _update_apartment_view() -> void:
	var art := apartment.art
	art.cutaway = _developer_placement_mode_active()
	art.reduced_motion = reduce_motion
	art.ticket_shelf = ticket_desk_mode == "Ticket Shelf"
	art.pan_x = _visible_board_rect().position.x * ApartmentInterior.ART_SIZE.x / room_board_size.x
	var pointer := ApartmentInterior.Art.HIDDEN
	var available := not art.cutaway and not opaque_cover_active and not city_map_backing_only \
		and focused_game_object.is_empty() and not ticket_table_focused and mouse_filter != Control.MOUSE_FILTER_IGNORE
	apartment.visible = available and selected_object_id.is_empty()
	if available and bar_edge_mouse_active and bar_pointer != BarInteriorArt.NO_POINTER:
		pointer = ApartmentInterior.art_point(_local_to_board_position(bar_pointer), room_board_size)
	apartment.update_pointer(pointer)
	art.tv_on = selected_object_id == "home_console:tv"
	art.storage_open = selected_object_id == "home_storage:place"
	art.exiting = selected_object_id == "travel:leave" or hovered_object_id == "travel:leave"


func _apartment_bed_hidden(id: String) -> bool:
	return id == ApartmentInterior.BED and apartment != null and not _developer_placement_mode_active() \
		and apartment.art.active_space != "Bedroom"


func _apartment_interaction(position_in_canvas: Vector2, touch: bool) -> bool:
	if apartment == null or _developer_placement_mode_active() or ticket_table_focused or not focused_game_object.is_empty() \
			or not object_id_at_local_position(position_in_canvas).is_empty():
		return false
	var point := _local_to_board_position(position_in_canvas)
	return apartment.interact(ApartmentInterior.art_point(point, room_board_size), touch)


func _draw_apartment_guides() -> void:
	for room: String in ApartmentInterior.DOORS:
		if apartment.art.active_space != room:
			_draw_apartment_sign(room, ApartmentInterior.DOORS[room])
	if apartment.art.active_space == "Bathroom":
		for fixture: String in ApartmentInterior.BATH:
			var area: Rect2 = ApartmentInterior.BATH[fixture]
			if showing_room_names() or area.has_point(apartment.art.cursor):
				_draw_apartment_sign(fixture, area)


func _draw_apartment_sign(label: String, area: Rect2) -> void:
	var owner := ApartmentInterior.board_rect(area, room_board_size)
	var hot := area.has_point(apartment.art.cursor)
	var width := _draw_text_width(label, get_theme_default_font(), 12) + 14
	var plaque := Rect2(owner.get_center().x - width * 0.5, owner.position.y + 6, width, 20)
	if not _visible_board_rect().encloses(plaque):
		return
	RoomObjectGuide.draw_plate(self, plaque, RoomObjectGuide.tint(true, true, VisualStyleScript.high_contrast_enabled), 1.0 if hot else 0.6, 1.0)
	draw_string(get_theme_default_font(), plaque.position + Vector2(0, 14), label, HORIZONTAL_ALIGNMENT_CENTER, width, 12, Color.WHITE)


func _panorama_active() -> bool:
	return _bar_panorama_active() or (apartment != null and not _developer_placement_mode_active())


func _bar_panorama_active() -> bool:
	return bar_interior != null and bar_interior.visible and not _developer_placement_mode_active()


func _bar_pan_span() -> float:
	var zoom := apartment.room_zoom if apartment != null else 1.0
	return maxf(0.0, room_board_size.x * board_base_axes.x * zoom - size.x)


func _bar_pan_offset() -> float:
	return (0.5 - bar_pan) * _bar_pan_span()


func _advance_bar_edge_pan(delta: float) -> void:
	if not _panorama_active() or bar_pointer == BarInteriorArt.NO_POINTER or not bar_edge_mouse_active:
		return
	if bar_pool_view != null and bar_pool_view.visible:
		return
	if bar_pool_focused or not selected_object_id.is_empty() or not focused_game_object.is_empty() or ticket_table_focused:
		return
	var screen_width := get_viewport_rect().size.x
	var span := _bar_pan_span()
	if span <= 0.0 or screen_width <= 0.0:
		return
	var screen_pointer := get_global_transform_with_canvas() * bar_pointer
	var speed := BarInteriorArt.edge_pan_speed(screen_pointer.x / screen_width)
	if is_zero_approx(speed) or get_viewport().gui_get_hovered_control() != self \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var next_pan := clampf(bar_pan + speed * BarInteriorArt.EDGE_PAN_MAX_SPEED * size.x / span * minf(delta, CAMERA_MAX_SMOOTH_DELTA), 0.0, 1.0)
	if next_pan == bar_pan:
		return
	_set_bar_pan(next_pan)
	if bar_pan_control != null:
		bar_pan_control.set_value_no_signal(bar_pan)


func _set_bar_pan(value: float) -> void:
	if bar_pan == value:
		return
	_clear_bar_pool_focus()
	bar_pan = value
	if not selected_object_id.is_empty():
		set_selected_object("", false)
		object_focused.emit("")
	_invalidate_camera_target()


func _draw_room_margins(room_rect: Rect2) -> void:
	var visible_room := room_rect.intersection(Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(0, 0, size.x, visible_room.position.y), C_DARK)
	draw_rect(Rect2(0, visible_room.end.y, size.x, size.y - visible_room.end.y), C_DARK)
	draw_rect(Rect2(0, visible_room.position.y, visible_room.position.x, visible_room.size.y), C_DARK)
	draw_rect(Rect2(visible_room.end.x, visible_room.position.y, size.x - visible_room.end.x, visible_room.size.y), C_DARK)


func _draw() -> void:
	selected_info_badge_hit_entries = []
	if opaque_cover_active or (city_map_backing_only and not _developer_placement_mode_active()):
		# Reuse static layers while the room clock runs.
		draw_rect(Rect2(Vector2.ZERO, size), C_DARK)
		if not opaque_cover_active and use_external_background and background_texture != null:
			_scale_canvas()
			draw_texture_rect(background_texture, Rect2(Vector2.ZERO, Vector2(BOARD_SIZE)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var artist_bar := bar_interior != null and bar_interior.visible
	if artist_bar:
		var room_rect := _board_screen_rect(camera_offset, camera_zoom)
		bar_interior.fit_room(room_rect)
		_draw_room_margins(room_rect)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), C_DARK)
	_scale_canvas()
	if not artist_bar and apartment == null:
		_scenery.draw_base()
	if artist_bar:
		pass
	elif apartment != null:
		draw_texture_rect(apartment.viewport_art.get_texture(), Rect2(Vector2.ZERO, room_board_size), false)
	elif use_external_background and background_texture != null:
		draw_texture_rect(background_texture, Rect2(Vector2.ZERO, Vector2(BOARD_SIZE)), false)
	else:
		_scenery.draw_venue()
	_draw_authored_counter_foregrounds()
	_draw_ticket_furniture()
	if environment_id == "punchline_back_room" and ticket_monitors != null:
		ticket_monitors.draw_wall(self)
	_draw_scenario_palette()
	if apartment == null:
		_scenery.draw_ambient_effects()
	elif room_guides_visible():
		_draw_apartment_guides()
	_draw_focus_dim_overlay()
	_draw_scene_objects()
	_draw_room_observer()
	_draw_scene_outcome_highlight()
	_draw_pressure_overlay()
	_draw_drunk_overlay()
	_draw_developer_slot_overlay()
	_draw_developer_placement_outline()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_update_drunk_distortion_protected_rects()


func _draw_developer_placement_outline() -> void:
	if not developer_placement_mode or selected_object_id.is_empty():
		return
	var object_data := _scene_object(selected_object_id)
	if object_data.is_empty():
		return
	var rect := developer_placement_pending_rect if developer_placement_pending_rect.has_area() else _developer_edit_rect_for_object(object_data)
	rect = _room_model_rect(rect)
	var color := C_CYAN
	if developer_placement_pending_rect.has_area():
		color = C_TEAL if developer_placement_valid else C_HOT
	draw_rect(rect.grow(3.0), color, false, 3.0)
	draw_circle(rect.position, 4.0, color)


func _draw_developer_slot_overlay() -> void:
	if not developer_slot_placement_mode:
		return
	var font := ThemeDB.fallback_font
	for row_value in _developer_slot_overlay_rows():
		var row := row_value as Dictionary
		var slot := row.get("slot", {}) as Dictionary
		var slot_id := str(slot.get("id", ""))
		var base_rect := _developer_slot_rect(slot)
		if slot_id == developer_slot_selected_id and developer_slot_pending_rect.has_area():
			base_rect = developer_slot_pending_rect
		var rect := _room_model_rect(_developer_slot_visual_rect(slot, base_rect))
		var family := _developer_slot_family(slot)
		var color := _developer_slot_family_color(family)
		var selected := slot_id == developer_slot_selected_id
		var hovered := slot_id == developer_slot_hovered_id
		var editable := bool(row.get("editable", false))
		if not editable:
			color = C_SOFT
		elif selected:
			color = C_TEAL if developer_slot_valid or not developer_slot_pending_rect.has_area() else C_HOT
		var occupied := bool(row.get("occupied", false))
		var has_warnings := bool(row.get("has_warnings", false))
		if has_warnings and not selected:
			color = C_HOT
		var fill_alpha := 0.08 if not editable else (0.19 if occupied else 0.10)
		if selected:
			fill_alpha = 0.30
		draw_rect(rect, Color(color.r, color.g, color.b, fill_alpha), true)
		draw_rect(rect, Color(color.r, color.g, color.b, 0.96), false, 3.0 if selected else 1.5)
		var center := rect.get_center()
		draw_line(center - Vector2(5.0, 0.0), center + Vector2(5.0, 0.0), color, 1.0)
		draw_line(center - Vector2(0.0, 5.0), center + Vector2(0.0, 5.0), color, 1.0)
		if occupied:
			draw_circle(center, 3.0, color)
		if not selected and not hovered:
			continue
		var label_width := maxf(112.0, minf(200.0, maxf(rect.size.x, 160.0)))
		var primary_lines := _wrap_developer_slot_label(str(row.get("primary_label", "")), font, 8, label_width - 6.0)
		var label_lines: Array[String] = []
		label_lines.append_array(primary_lines)
		label_lines.append_array(_wrap_developer_slot_label(slot_id, font, 7, label_width - 6.0))
		var label_line_height := 9.0
		var label_height := maxf(11.0, float(label_lines.size()) * label_line_height + 3.0)
		var label_y := rect.position.y - label_height
		if label_y < 1.0:
			label_y = minf(BOARD_SIZE.y - label_height - 1.0, rect.end.y + 1.0)
		var label_rect := Rect2(
			Vector2(clampf(rect.position.x, 0.0, room_board_size.x - label_width), label_y),
			Vector2(label_width, label_height)
		)
		draw_rect(label_rect, Color(C_DARK.r, C_DARK.g, C_DARK.b, 0.88), true)
		for line_index in range(label_lines.size()):
			var line_color := color if line_index < primary_lines.size() else C_SOFT
			var line_font_size := 8 if line_index < primary_lines.size() else 7
			draw_string(
				font,
				label_rect.position + Vector2(3.0, 9.0 + float(line_index) * label_line_height),
				label_lines[line_index],
				HORIZONTAL_ALIGNMENT_LEFT,
				label_rect.size.x - 6.0,
				line_font_size,
				line_color
			)


func _developer_slot_overlay_rows() -> Array:
	if developer_slot_overlay_cache_valid:
		return developer_slot_overlay_rows_cache
	developer_slot_overlay_cache_rebuild_count += 1
	var comparison_slots := _developer_slots(true)
	var rows: Array = []
	for slot_value in _developer_slots():
		var slot := slot_value as Dictionary
		var slot_id := str(slot.get("id", ""))
		var slot_state := _developer_slot_state(slot, comparison_slots)
		rows.append({
			"slot": slot,
			"editable": _developer_slot_is_editable(slot),
			"occupied": not _developer_slot_occupant_records(slot_id).is_empty(),
			"has_warnings": not (slot_state.get("warnings", []) as Array).is_empty(),
			"primary_label": _developer_slot_primary_label(slot),
		})
	developer_slot_overlay_rows_cache = rows
	developer_slot_overlay_cache_valid = true
	return developer_slot_overlay_rows_cache


func _wrap_developer_slot_label(text: String, font: Font, font_size: int, max_width: float) -> Array[String]:
	var lines: Array[String] = []
	var remaining := text
	var safe_width := maxf(8.0, max_width)
	while not remaining.is_empty():
		if font == null or _draw_text_width(remaining, font, font_size) <= safe_width:
			lines.append(remaining)
			break
		var fit_chars := 0
		for length in range(1, remaining.length() + 1):
			if _draw_text_width(remaining.left(length), font, font_size) > safe_width:
				break
			fit_chars = length
		fit_chars = maxi(1, fit_chars)
		var break_chars := fit_chars
		for index in range(fit_chars - 1, 0, -1):
			if "._:-/".contains(remaining.substr(index, 1)):
				break_chars = index + 1
				break
		lines.append(remaining.left(break_chars))
		remaining = remaining.substr(break_chars)
	return lines


func _draw_scenario_palette() -> void:
	if scenario_palette_overlay.a <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, room_board_size), scenario_palette_overlay)


func _cache_scenario_presentation() -> void:
	scenario_palette_overlay = Color.TRANSPARENT
	scenario_crowd_count = 0
	scenario_signage = str(scenario_presentation.get("signage_line", "")).strip_edges().left(64)
	var tint_text := str(scenario_presentation.get("palette_tint", "")).strip_edges()
	if not tint_text.is_empty() and Color.html_is_valid(tint_text):
		var tint := Color.from_string(tint_text, Color.TRANSPARENT)
		scenario_palette_overlay = Color(tint.r, tint.g, tint.b, 0.12)
	match str(scenario_presentation.get("crowd_density", "")).strip_edges().to_lower():
		"sparse":
			scenario_crowd_count = 2
		"medium":
			scenario_crowd_count = 4
		"dense":
			scenario_crowd_count = 7
		"packed":
			scenario_crowd_count = 10


func _scale_canvas() -> void:
	var scale := board_base_axes * camera_zoom
	draw_set_transform(board_base_offset + camera_offset, 0.0, scale)


func _refresh_room_projection() -> void:
	room_board_size = Vector2(BOARD_SIZE)
	if bar_interior != null and bar_interior.visible:
		room_board_size.x = BarInteriorArt.ART_SIZE.aspect() * BOARD_SIZE.y
	elif apartment != null:
		room_board_size.x = ApartmentInterior.ART_SIZE.aspect() * BOARD_SIZE.y
	var fit := 1.0
	if size.x > 0.0 and size.y > 0.0:
		if apartment != null and _panorama_active():
			fit = size.y / room_board_size.y
		elif _bar_panorama_active():
			fit = maxf(size.y / room_board_size.y, size.x / (room_board_size.x * BAR_MAX_VISIBLE_WIDTH_FRACTION))
		else:
			fit = minf(size.x / room_board_size.x, size.y / room_board_size.y)
	board_base_axes = Vector2.ONE * fit
	board_base_offset = (size - room_board_size * fit) * 0.5
	_invalidate_camera_target()


func _room_model_rect(authored: Rect2) -> Rect2:
	if room_board_size == Vector2(BOARD_SIZE):
		return authored
	var center := authored.get_center() * (room_board_size / Vector2(BOARD_SIZE))
	return Rect2(center - authored.size * 0.5, authored.size)


func _local_to_placement_position(local_position: Vector2) -> Vector2:
	return _local_to_board_position(local_position) * (Vector2(BOARD_SIZE) / room_board_size)


func _board_screen_rect(offset: Vector2, zoom: float) -> Rect2:
	var scale := board_base_axes * zoom
	return Rect2(board_base_offset + offset, room_board_size * scale)


func _ticket_furniture_rect() -> Rect2:
	if ticket_desk_mode == "Swap Table": return Rect2(42, 170.2, 160, 96)
	if ticket_desk_mode == "Sealed stock":
		var table := _scene_object("sal_trade_table")
		if not table.is_empty(): return _board_rect_for_object(table)
		return Rect2(180, 279, 145, 79)
	return HOME_TICKET_DISPLAYS.get(environment_id, Rect2())


func _ticket_stock_board(area: Rect2) -> Rect2:
	return Rect2(area.position+Vector2(0,area.size.y*0.68),area.size*Vector2(1,0.32))


func _draw_ticket_furniture() -> void:
	if ticket_desk_mode != "Ticket Shelf":
		return
	var area := _ticket_furniture_rect()
	if not area.has_area(): return
	WallDisplay.draw_furniture(self, Rect2(area.position,area.size*Vector2(1,0.66)), ticket_frames, reduce_motion)
	var board := _ticket_stock_board(area)
	TicketStorageShelf.draw_surface(self,board,ticket_pile,TicketStorageShelf.room_zoom(board,ticket_pile))


func _draw_room_observer() -> void:
	if room_observer.is_empty() or not observer_clock.is_valid(): return
	var observer_id := str(room_observer.get("id", ""))
	var observer_model := preload("res://scripts/core/room_observer.gd")
	var now := int(observer_clock.call())
	var gaze := observer_model.pose(room_observer, now)
	var anchor := _scene_object(str(room_observer.get("anchor_id", "")))
	if anchor.is_empty() and focused_game_object.is_empty(): return
	var offset := target_camera_offset
	var zoom := target_camera_zoom
	if focused_game_object.is_empty() and not anchor.is_empty():
		var prop_rect := _natural_model_rect_for_object(anchor)
		zoom = FOCUS_ZOOM
		offset = _camera_offset_for_focus(prop_rect.get_center() / room_board_size, zoom)
	var floor_view := _visible_board_rect_for_camera(offset, zoom)
	var closer := observer_model.approach(room_observer, now)
	if reduce_motion: closer = 1.0 if gaze == "watching" else 0.0
	var foot := floor_view.position + floor_view.size * Vector2(0.87 - 0.055 * closer, 0.77 + 0.04 * closer)
	var actor_scale := floor_view.size.y / 290.0
	_scale_canvas()
	_actors.draw_named_character(observer_id, foot, actor_scale, str(room_observer.get("role", "clerk")), "right", gaze)


func _draw_interactable_light(rect: Rect2, accent: Color, selected: bool) -> void:
	if not selected:
		return
	var alpha := 0.30 + absf(sin(flicker * 2.4 + rect.position.x * 0.02)) * 0.08
	var cone_top := rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.05)
	var left := rect.position + Vector2(rect.size.x * 0.04, rect.size.y * 0.82)
	var right := rect.position + Vector2(rect.size.x * 0.96, rect.size.y * 0.82)
	draw_polygon([cone_top, right, left], [Color(accent.r, accent.g, accent.b, alpha * 0.16)])
	draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.10, rect.size.y * 0.74), Vector2(rect.size.x * 0.80, 8)), Color(accent.r, accent.g, accent.b, alpha))


func _draw_scene_objects() -> void:
	var objects := _active_scene_objects()
	if scene_has_live_actor_routes:
		_rebuild_object_label_rect_cache(objects)
		_rebuild_room_marker_rects(objects, true)
	var behind_counter := behind_counter_scene_objects_cache
	var room_standard := room_front_scene_objects_cache
	var room_front := room_top_scene_objects_cache
	if not scene_object_cache_valid:
		behind_counter = []
		room_standard = []
		room_front = []
		for object_value in objects:
			var object_data := object_value as Dictionary
			match _scene_object_draw_layer(object_data):
				-1: behind_counter.append(object_data)
				1: room_front.append(object_data)
				_: room_standard.append(object_data)
	if bar_interior != null and bar_interior.visible:
		_draw_bar_objects(behind_counter, room_standard, room_front)
	else:
		for object_value in behind_counter:
			_draw_scene_object_body(object_value as Dictionary)
		_scale_canvas()
		_draw_room_foreground_occluders(behind_counter)
		for object_value in room_standard:
			_draw_scene_object_body(object_value as Dictionary)
		for object_value in room_front:
			_draw_scene_object_body(object_value as Dictionary)
	_scale_canvas()
	for object_value in objects:
		_draw_scene_object_adornments(object_value as Dictionary)
	_scale_canvas()
	if room_guides_visible():
		_draw_room_captions()
		if ticket_desk_mode == "Ticket Shelf":
			_draw_room_fixture_guide(_ticket_furniture_rect(), "Ticket Shelf", "Open")
		if environment_id == "punchline_back_room" and ticket_monitors != null:
			_draw_room_fixture_guide(TicketMarketMonitors.WALL, "Ticket monitors", "Check prices")
	if focused_game_object.is_empty() and not ticket_table_focused and not developer_placement_mode and not developer_slot_placement_mode:
		_draw_selected_object_info()


func _bar_object_plane(object_data: Dictionary, layer: int) -> BarInteriorArt.FurnitureDepth:
	var slot := _developer_slot(str(object_data.get("slot_id", "")))
	var tabletop := str(slot.get("support_id", "")) if slot.get("footprint_class") == "surface_item" else ""
	var foot := _natural_model_rect_for_object(object_data).end.y
	return BarInteriorArt.object_plane(foot * BarInteriorArt.ART_SIZE.y / BOARD_SIZE.y, layer, tabletop)


func _draw_bar_objects(behind: Array, standard: Array, front: Array) -> void:
	var planes := [behind.duplicate(), [], [], []]
	for object_data: Dictionary in standard:
		planes[_bar_object_plane(object_data, 0)].append(object_data)
	planes[BarInteriorArt.FurnitureDepth.CARDS].append_array(front)
	for plane in planes.size():
		if plane != BarInteriorArt.FurnitureDepth.BACK:
			bar_interior.draw_furniture(self, plane)
		for object_data: Dictionary in planes[plane]:
			_draw_scene_object_body(object_data)


func _draw_room_fixture_guide(rect: Rect2, title: String, verb: String) -> void:
	if room_fixture_opacity > 0.015:
		var caption := "%s · %s" % [title, verb]
		var font := get_theme_default_font()
		var width := _draw_text_width(caption, font, 11) + 10
		var plate := _clamp_board_rect(Rect2(Vector2(rect.get_center().x - width * 0.5, rect.position.y), Vector2(width, 17)))
		RoomObjectGuide.draw_plate(self, plate, RoomObjectGuide.tint(true, true, VisualStyleScript.high_contrast_enabled), 0.65, room_fixture_opacity)
		draw_string(font, plate.position + Vector2(5, 12), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(Color.WHITE, room_fixture_opacity))
	RoomObjectGuide.draw(self, _room_fixture_marker_rect(rect), true, false, VisualStyleScript.high_contrast_enabled)


func _room_fixture_marker_rect(rect: Rect2) -> Rect2:
	var extent := Vector2.ONE * (16.0 if small_screen_mode else 12.0)
	return Rect2(rect.end - extent - Vector2(3, 3), extent)


func _draw_scene_object_body(object_data: Dictionary) -> void:
	if not focused_game_object.is_empty() and object_data.get("id", "") == focused_game_object: return
	if _uses_illustrated_bar_exit(object_data) or _uses_apartment_art(object_data):
		return
	_scale_canvas()
	var rect := _natural_model_rect_for_object(object_data)
	var object_type := str(object_data.get("type", "item"))
	var active := _developer_placement_mode_active() and object_labels_and_borders_enabled and _scene_object_cues_visible(object_data)
	if apartment != null and not _developer_placement_mode_active() and (object_type == "home_container" or \
			(object_type == "item" and str(object_data.get("slot_id", "")).begins_with("fixed.home_item_"))):
		# Use the couch or floor as the support, without drawing a second stand.
		var extent := 52.0 if object_type == "home_container" else 37.0
		var icon := _centered_icon_rect(rect, extent)
		icon.position.y = rect.end.y - extent
		_draw_object_shadow(icon, false, "contact")
		_draw_game_object_icon(object_data, icon, C_TEAL, false, bool(object_data.get("disabled", false)))
		return
	_draw_object_shadow(rect, active, str(object_data.get("shadow_kind", "base")))
	if _draw_manifest_specific_object(rect, object_data, active):
		return
	match object_type:
		"game":
			_games.draw(rect, object_data, active)
		"travel":
			_props.draw_travel_prop(rect, object_data, active)
		"event":
			_props.draw_event_prop(rect, object_data, active)
		"character":
			if bool(object_data.get("delivery_contact", false)) and (object_data.get("character_actor", {}) as Dictionary).is_empty():
				_actors.draw_scenario_actor(rect, object_data, active)
			else:
				_actors.draw_actor(rect, object_data)
		"scenario_actor":
			_actors.draw_scenario_actor(rect, object_data, active)
		"scenario_object":
			_draw_scenario_prop(rect, object_data, active)
		"drink":
			_props.draw_drink_prop(rect, active)
		"sal_ticket_machine":
			ScratchTicketRoomPropScript.draw(self, rect, object_data, C_AMBER, active, false, flicker)
		"sal_trade_table":
			pass
		"home_console":
			_draw_home_practice_console(rect, active)
		_:
			_draw_item_prop(rect, object_data, active, str(object_data.get("surface", "counter")))


func _draw_home_practice_console(rect: Rect2, active: bool) -> void:
	var accent := C_YELLOW if active else C_CYAN
	var television := Rect2(rect.position, Vector2(rect.size.x * 0.66, rect.size.y * 0.83))
	var screen := Rect2(television.position + Vector2(5, 5), Vector2(television.size.x * 0.75, television.size.y - 11))
	draw_rect(television, Color("#302b38"))
	draw_rect(television.grow(-2), Color("#736474"), false, 2)
	draw_rect(screen.grow(2), Color("#100e1c"))
	draw_rect(screen, Color("#102737"))
	draw_rect(Rect2(screen.position + Vector2(3, 3), Vector2(screen.size.x - 6, 2)), Color(accent, 0.35))
	for index in range(1, 5):
		var band_y := screen.position.y + screen.size.y * float(index) / 5.0
		draw_line(Vector2(screen.position.x + 2, band_y), Vector2(screen.end.x - 2, band_y), Color(accent, 0.10), 1)
	_neon_text("BTH", screen.position + Vector2(7, screen.size.y * 0.65), 12, accent)
	var knob_x := television.end.x - television.size.x * 0.10
	draw_circle(Vector2(knob_x, television.position.y + television.size.y * 0.28), 3, Color("#b6a28e"))
	draw_circle(Vector2(knob_x, television.position.y + television.size.y * 0.52), 3, Color("#b6a28e"))
	for index in range(3):
		draw_rect(Rect2(knob_x - 4, television.end.y - 12 + index * 3, 8, 1), Color("#171321"))
	draw_rect(Rect2(television.position.x + 7, television.end.y, television.size.x - 14, 3), Color("#241c2b"))
	var console := Rect2(rect.position + Vector2(rect.size.x * 0.72, rect.size.y * 0.50), Vector2(rect.size.x * 0.28, rect.size.y * 0.27))
	draw_line(Vector2(television.end.x, television.end.y - 5), console.position + Vector2(4, 3), Color("#0d0b17"), 2)
	draw_rect(console, Color("#96858f"))
	draw_rect(Rect2(console.position + Vector2(3, 3), Vector2(console.size.x - 6, 3)), Color("#302b38"))
	draw_rect(Rect2(console.position + Vector2(3, console.size.y - 5), Vector2(4, 2)), C_PINK)
	draw_rect(Rect2(console.position + Vector2(console.size.x * 0.53, -4), Vector2(console.size.x * 0.30, 5)), Color("#494150"))
	var pad := Rect2(rect.position + Vector2(rect.size.x * 0.75, rect.size.y * 0.84), Vector2(rect.size.x * 0.23, rect.size.y * 0.14))
	draw_line(console.position + Vector2(console.size.x * 0.7, console.size.y), pad.position + Vector2(8, 1), Color("#0d0b17"), 2)
	draw_rect(pad, Color("#6b6072"))
	draw_rect(Rect2(pad.position + Vector2(4, 2), Vector2(6, 2)), Color("#181522"))
	draw_rect(Rect2(pad.position + Vector2(6, 0), Vector2(2, 6)), Color("#181522"))
	draw_circle(pad.position + Vector2(pad.size.x - 9, 3), 2, C_PINK)
	draw_circle(pad.position + Vector2(pad.size.x - 4, 3), 2, C_ORANGE)
	if active:
		draw_rect(television.grow(1), Color(accent, 0.60), false, 1)


func _draw_manifest_specific_object(rect: Rect2, object_data: Dictionary, active: bool) -> bool:
	if not bool(object_data.get("manifest_physical", false)):
		return false
	var render_key := str(object_data.get("manifest_render_key", object_data.get("visual_key", ""))).strip_edges().to_lower()
	var metadata := _dictionary_view(object_data.get("manifest_metadata"))
	var feet := Vector2(rect.get_center().x, rect.end.y - 2.0)
	if render_key == "fixed_host_linda":
		_actors.draw_linda_cage_silhouette(feet)
		if active:
			draw_rect(rect.grow(2.0), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.34), false, 2.0)
		return true
	if render_key == "grand_rourke":
		_actors.draw_named_character("rourke", feet, clampf(rect.size.y / 80.0, 0.58, 1.15), "pit_boss", str(metadata.get("facing", "right")))
		if active:
			draw_rect(rect.grow(2.0), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.34), false, 2.0)
		return true
	if render_key == "grand_rival":
		_actors.draw_rival_cheater(metadata, feet)
		if active:
			draw_rect(rect.grow(2.0), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.34), false, 2.0)
		return true

	var character_id := ""
	var character_role := "regular"
	match render_key:
		"fixed_host_mara":
			character_id = "mara"
			character_role = "clerk"
		"fixed_host_back_alley_merchant":
			character_id = "alley_merchant"
			character_role = "fixer"
		"fixed_host_motel_clerk":
			character_id = "motel_clerk"
			character_role = "clerk"
		"fixed_host_rafi", "jazz_bartender":
			character_id = "rafi"
			character_role = "bartender"
		"fixed_host_iris":
			character_id = "iris"
			character_role = "host"
		"fixed_host_sable":
			character_id = "sable"
			character_role = "dealer"
		"fixed_host_ox":
			character_id = "ox"
			character_role = "bouncer"
		"fixed_host_sal":
			character_id = "sal"
			character_role = "clerk"
		"fixed_host_june":
			character_id = "june"
			character_role = "dealer"
		"fixed_host_marco":
			character_id = "marco"
			character_role = "fixer"
		"fixed_host_vince":
			character_id = "vince"
			character_role = "watcher"
		"fixed_host_lena":
			character_id = "lena"
			character_role = "dealer"
		"fixed_host_dot":
			character_id = "dot"
			character_role = "regular"
		"fixed_host_nell":
			character_id = "nell"
			character_role = "attendant"
		"numbers_silas":
			character_id = "silas"
			character_role = "watcher"
	if not character_id.is_empty():
		_actors.draw_named_character(character_id, feet, clampf(rect.size.y / 80.0, 0.48, 1.15), character_role, str(metadata.get("facing", "right")))
		if active:
			draw_rect(rect.grow(2.0), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.34), false, 2.0)
		return true
	match render_key:
		"jazz_musician_sax", "jazz_musician_cello", "jazz_musician_drummer":
			var instrument := "sax" if render_key.ends_with("_sax") else "cello" if render_key.ends_with("_cello") else "drums"
			var scale_value := clampf(rect.size.y / 88.0, 0.48, 1.15)
			_actors.draw_jazz_player(Vector2(rect.get_center().x, rect.end.y - 2.0), scale_value, instrument)
			if active:
				draw_rect(rect.grow(2.0), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.34), false, 2.0)
			return true
		"jazz_tip_jar":
			var jar := Rect2(
				rect.position + Vector2(rect.size.x * 0.30, rect.size.y * 0.22),
				Vector2(rect.size.x * 0.40, rect.size.y * 0.58)
			)
			draw_rect(jar, Color("#21131a"))
			draw_rect(jar, C_AMBER if active else C_CYAN, false, 2.0)
			draw_rect(Rect2(jar.position + Vector2(jar.size.x * 0.12, -3.0), Vector2(jar.size.x * 0.76, 4.0)), C_SOFT)
			_neon_text("TIP", jar.position + Vector2(2.0, jar.size.y * 0.62), 8, C_YELLOW)
			return true
		"jazz_band_stage":
			var mark := Rect2(rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.58), Vector2(rect.size.x * 0.84, maxf(5.0, rect.size.y * 0.18)))
			draw_rect(mark, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.20 if not active else 0.38))
			draw_line(mark.position, Vector2(mark.end.x, mark.position.y), C_AMBER, 2.0)
			return true
	return false


func _scene_object_cues_visible(object_data: Dictionary) -> bool:
	var object_id := str(object_data.get("id", ""))
	return not object_id.is_empty() and object_id == selected_object_id


func _room_guide_bounds(object_data: Dictionary, rect: Rect2, interaction: Rect2) -> Rect2:
	var prop := str(object_data.get("prop", ""))
	if prop == "machine" and str(object_data.get("source_id", "")) != "pull_tabs":
		var body: Rect2 = _games.slot_static_layer(rect, object_data, C_CYAN).get("body", rect)
		return body.intersection(interaction)
	var type := str(object_data.get("type", ""))
	if type == "item" and prop not in ["bed", "sand_pile"]:
		return rect.intersection(_centered_icon_rect(rect, 52.0, Vector2(0, -5)))
	var inset := rect.size * Vector2(0.14, 0.10)
	if type in ["character", "scenario_actor", "shopkeeper", "staff"]:
		inset.x = rect.size.x * 0.25
	return Rect2(rect.position + inset, rect.size - inset * 2.0)


func _rebuild_room_marker_rects(objects: Array, only_if_moved: bool = false) -> void:
	if not object_labels_and_borders_enabled:
		room_marker_rects.clear()
		room_marker_bounds.clear()
		room_static_interaction_bounds.clear()
		room_captions.clear()
		room_caption_opacity.clear()
		room_focus_strength.clear()
		room_unlock_time.clear()
		return
	var bounds := {}
	if not only_if_moved:
		room_static_interaction_bounds.clear()
	var can_cache := not only_if_moved and not developer_placement_mode and not developer_slot_placement_mode
	for owner: Dictionary in objects:
		var id := str(owner.get("id", ""))
		if bool(owner.get("person_transit_active", false)):
			bounds[id] = Rect2()
			continue
		var model := _natural_model_rect_for_object(owner)
		var route_stage: Variant = owner.get("actor_route_stage")
		var static_geometry: bool = can_cache and (route_stage is not Dictionary or route_stage.is_empty())
		var interaction := _interaction_rect_for_model(owner, model) \
			if static_geometry or owner.get("prop") == "machine" else Rect2()
		if static_geometry:
			room_static_interaction_bounds[id] = interaction
		var rect := _room_guide_bounds(owner, model, interaction)
		bounds[id] = Rect2(rect.position.round(), rect.size.floor())
	if only_if_moved and room_marker_bounds == bounds:
		return
	room_marker_bounds = bounds
	room_marker_rects.clear()
	var action_ids: Array[String] = []
	var readable_ids: Array[String] = []
	var counter_faces: Array[Rect2] = []
	_ensure_room_surface_draw_cache()
	if bar_interior != null and bar_interior.visible:
		for face in [BarInteriorArt.COUNTER_FRONT, BarInteriorArt.POOL_FRONT, BarInteriorArt.CARD_FRONT]:
			var origin := BarInteriorArt.ART_ORIGIN
			if face == BarInteriorArt.CARD_FRONT:
				origin += BarInteriorArt.CARD_OFFSET
			var bounds_in_art := Rect2(face[0], Vector2.ZERO)
			for point: Vector2 in face:
				bounds_in_art = bounds_in_art.expand(point)
			var unit := float(BOARD_SIZE.y) / BarInteriorArt.ART_SIZE.y
			counter_faces.append(Rect2((bounds_in_art.position + origin) * unit, bounds_in_art.size * unit))
	else:
		for counter: Dictionary in room_foreground_counters_cache:
			counter_faces.append(Rect2(float(counter.x0), float(counter.top_y),
				float(counter.x1) - float(counter.x0), float(counter.front_y) - float(counter.top_y)))
	var behind_counter := {}
	for object_data: Dictionary in objects:
		var id := str(object_data.get("id", ""))
		var kind := _room_marker_kind(object_data)
		var layer := _scene_object_draw_layer(object_data)
		if layer < 0 or (bar_interior != null and bar_interior.visible and _bar_object_plane(object_data, layer) < BarInteriorArt.FurnitureDepth.CARDS):
			behind_counter[id] = true
		if kind == "action":
			action_ids.append(id)
		elif kind == "readable":
			readable_ids.append(id)
	var occupied: Array[Rect2] = []
	for id: String in action_ids + readable_ids:
		var obstacles: Array[Rect2] = []
		if behind_counter.has(id):
			obstacles.append_array(counter_faces)
		for neighbor: String in bounds:
			if neighbor != id and (bounds[id] as Rect2).intersects(bounds[neighbor]):
				obstacles.append(bounds[neighbor])
		var mark := RoomObjectGuide.place(bounds[id], obstacles, occupied, 16.0 if small_screen_mode else 12.0)
		if mark.has_area():
			room_marker_rects[id] = mark
			occupied.append(mark)
	_rebuild_room_captions(action_ids + readable_ids, occupied)


func _rebuild_room_captions(ids: Array, markers: Array[Rect2]) -> void:
	var previous := room_captions
	room_captions = {}
	var visit := _person_transit_snapshot_key(foundation_snapshot)
	var same_visit := visit == room_guide_visit
	room_guide_visit = visit
	if not same_visit:
		last_drawn_card = {}
		closing_card = {}
		room_caption_opacity.clear()
		room_focus_strength.clear()
		room_unlock_time.clear()
	var previous_landmark := room_landmark_id if same_visit else ""
	var previous_alternative := room_alternative_id if same_visit else ""
	room_landmark_id = ""
	room_alternative_id = ""
	var candidates := {}
	var best_rank := 0
	var best_inspect_rank := 0
	var previous_example := room_inspect_id if same_visit else ""
	room_inspect_id = ""
	var routes: Array = []
	var others: Array = []
	for id: String in ids:
		var data := _scene_object(id)
		var type := str(data.get("interaction_type", data.get("type", "")))
		if type == "travel":
			routes.append(id)
		else:
			others.append(id)
		if not _object_info_is_actionable(data):
			if type == "travel":
				continue
			var rank := 3 if type == "home_storage" else (2 if not str(data.get("disabled_reason", "")).is_empty() else 1)
			if rank > best_inspect_rank:
				room_inspect_id = id
				best_inspect_rank = rank
			continue
		var rank := 0
		match type:
			"home_storage": rank = 5
			"shopkeeper": rank = 3
			"item": rank = 4 if str(data.get("guide_action", "")).to_lower() == "pick up" else 1
			"game", "home_console", "service": rank = 2
			"character", "home_sleep": rank = 1
		var advantage := int(data.get("opportunity_priority", 0))
		if advantage < 0:
			continue
		if advantage >= RoomOpportunities.MIN_SUGGESTION:
			candidates[id] = advantage
			rank = maxi(rank, advantage)
		if rank > best_rank or (advantage >= RoomOpportunities.MIN_SUGGESTION and rank == best_rank and id == previous_landmark):
			room_landmark_id = id
			best_rank = rank
	var runner_up := maxi(RoomOpportunities.MIN_SUGGESTION, ceili(best_rank * 0.72))
	var primary_key := str(_scene_object(room_landmark_id).get("opportunity_key", ""))
	for id: String in candidates:
		var rank := int(candidates[id])
		if id == room_landmark_id or str(_scene_object(id).get("opportunity_key", "")) == primary_key:
			continue
		if rank > runner_up or (rank == runner_up and (room_alternative_id.is_empty() or id == previous_alternative)):
			runner_up = rank
			room_alternative_id = id
	if others.has(previous_example) and _object_info_is_actionable(_scene_object(previous_example)):
		room_inspect_id = previous_example
	if not room_inspect_id.is_empty():
		others.erase(room_inspect_id)
		others.push_front(room_inspect_id)
	if others.has(room_alternative_id):
		others.erase(room_alternative_id)
		others.push_front(room_alternative_id)
	if others.has(room_landmark_id):
		others.erase(room_landmark_id)
		others.push_front(room_landmark_id)
	var occupied := markers.duplicate()
	var font := get_theme_default_font()
	for id: String in routes + others:
		var data := _scene_object(id)
		var title := str(data.get("label", "")).strip_edges()
		if title.is_empty():
			continue
		var route := routes.has(id)
		var actionable := _object_info_is_actionable(data)
		if same_visit and previous.has(id) and not previous[id].actionable and actionable:
			room_unlock_time[id] = ROOM_UNLOCK_SECONDS
		if not actionable:
			room_unlock_time.erase(id)
		if id == "travel:leave":
			match str(data.get("confirm_action_id", "")):
				"open_map": title = "Exit · City map"
				"enter_lobby": title = "Exit · %s" % title
				"open_environment_library": title = "Exit · Night Bus Terminal"
		var hint := str(data.get("guide_action", ""))
		if (id == room_landmark_id or id == room_alternative_id) and not str(data.get("opportunity_hint", "")).is_empty():
			hint = str(data.opportunity_hint)
		if apartment != null and id == "home_storage:place" and not actionable and hint.is_empty():
			hint = "Bring a container"
		if hint.is_empty():
			if data.get("interaction_type") == "home_storage" and _scene_object("item:bag").get("guide_action", "") == "Pick up":
				hint = "Look only · bring the bag"
			else:
				var reason := str(data.get("disabled_reason", "")).strip_edges()
				hint = "Look only" if reason.is_empty() else "Look only · %s" % reason
		var font_size := 12 if small_screen_mode else 11
		var limit := 174.0
		var full_title := title
		var full_hint := hint
		title = _fit_draw_text(title, font, font_size, limit)
		hint = _fit_draw_text(hint, font, font_size, limit)
		var title_width := ceilf(_draw_text_width(title, font, font_size)) + 14.0
		var extent := Vector2(maxf(title_width, ceilf(_draw_text_width(hint, font, font_size)) + 14.0), font_size * 2 + 9)
		if data.get("interaction_type") == "home_storage":
			extent.x = maxf(extent.x, _draw_text_width("Look only · bring the bag", font, font_size) + 14.0)
		var owner: Rect2 = room_marker_bounds[id]
		var initial := Rect2(Vector2(owner.get_center().x - extent.x * 0.5, owner.position.y - extent.y - 2), extent)
		if initial.position.y < OBJECT_LAYOUT_MARGIN:
			initial.position.y = owner.end.y + 2
		var obstacles := occupied.duplicate()
		for neighbor: String in room_marker_bounds:
			if neighbor != id:
				obstacles.append(room_marker_bounds[neighbor])
		var position := _resolve_object_label_overlap(_clamp_board_rect(initial), owner, obstacles)
		occupied.append(position)
		var compact := Rect2(Vector2(position.get_center().x - title_width * 0.5, position.position.y), Vector2(title_width, font_size + 6))
		if position.get_center().y < owner.get_center().y:
			compact.position.y = position.end.y - compact.size.y
		var old_hint := ""
		if room_unlock_time.has(id) and previous.has(id):
			old_hint = str(previous[id].get("old_hint", "")) if previous[id].actionable else str(previous[id].hint)
		room_captions[id] = {"name": title, "hint": hint, "full_title": full_title, "full_hint": full_hint,
			"route": route, "actionable": actionable, "old_hint": old_hint, "rect": position, "compact": compact}

		if not room_caption_opacity.has(id):
			room_caption_opacity[id] = 1.0 if _room_caption_rect(id).has_area() else 0.0
	for id: String in previous:
		if not room_captions.has(id):
			room_unlock_time.erase(id)
			room_caption_opacity.erase(id)
			room_focus_strength.erase(id)


func _advance_room_guides(delta: float) -> void:
	var weight := 1.0 if reduce_motion else _camera_lerp_weight(delta, OBJECT_INFO_ANIMATION_SPEED)
	var all_names := showing_room_names()
	var fixture := Rect2()
	if ticket_desk_mode == "Ticket Shelf":
		fixture = _ticket_furniture_rect()
	elif environment_id == "punchline_back_room" and ticket_monitors != null:
		fixture = TicketMarketMonitors.WALL
	var fixture_visible := fixture.has_area() and (all_names or fixture.has_point(_local_to_board_position(get_local_mouse_position())))
	room_fixture_opacity = lerpf(room_fixture_opacity, float(fixture_visible), weight)
	for id: String in room_captions:
		var visible_label := _room_caption_visible(id, room_captions[id], all_names)
		room_caption_opacity[id] = lerpf(room_caption_opacity[id], float(visible_label), weight)
		var focused := id == hovered_object_id or id == selected_object_id
		room_focus_strength[id] = lerpf(float(room_focus_strength.get(id, 0.0)), float(focused), weight)
		if room_unlock_time.has(id):
			room_unlock_time[id] -= delta
			if room_unlock_time[id] <= 0.0:
				room_unlock_time.erase(id)
				if reduce_motion:
					queue_redraw()


func showing_room_names() -> bool:
	return room_names_button != null and room_names_button.button_pressed


func _is_panorama_exit_caption(id: String) -> bool:
	return id == "travel:leave" and _panorama_active()


func _room_caption_visible(id: String, caption: Dictionary, all_names: bool) -> bool:
	if _apartment_bed_hidden(id):
		return false
	if _is_panorama_exit_caption(id):
		return true
	if id == selected_object_id:
		return false
	if all_names or caption.route or id == hovered_object_id or room_unlock_time.has(id):
		return true
	if apartment != null:
		# Keep the local action legible without carrying the sofa's pickup hints into other rooms.
		match apartment.art.active_space:
			"Bedroom": return selected_object_id.is_empty() and id == ApartmentInterior.BED
			"Kitchen": return selected_object_id.is_empty() and id == "home_tenure:status"
			"Bathroom": return false
		if not caption.actionable:
			return false
	return selected_object_id.is_empty() and (id == room_landmark_id or id == room_alternative_id or id == room_inspect_id)


func _room_caption_rect(id: String) -> Rect2:
	var caption: Dictionary = room_captions.get(id, {})
	if caption.is_empty() or not _room_caption_visible(id, caption, showing_room_names()):
		return Rect2()
	if _is_panorama_exit_caption(id):
		var exit_rect: Rect2 = caption.compact
		var door: Rect2 = room_marker_bounds[id]
		var visible := _visible_board_rect().grow(-4.0)
		var anchor := Vector2(door.end.x + OBJECT_LABEL_GAP, door.position.y)
		if apartment != null:
			anchor = Vector2(door.get_center().x - exit_rect.size.x * 0.5, door.position.y - exit_rect.size.y - 18)
		exit_rect.position = anchor.clamp(visible.position, (visible.end - exit_rect.size).max(visible.position))
		return exit_rect
	if caption.route and caption.actionable:
		var sign_rect: Rect2 = caption.rect if (id == room_landmark_id or id == room_alternative_id) and selected_object_id.is_empty() else caption.compact
		if id == "travel:leave" and camera_zoom > 1.0:
			var near_edge := _local_to_board_position(Vector2.ZERO) + Vector2(4, 4)
			var far_edge := _local_to_board_position(size) - Vector2(4, 4)
			sign_rect.position = sign_rect.position.clamp(near_edge, (far_edge - sign_rect.size).max(near_edge))
		return sign_rect
	if caption.route and id != hovered_object_id and not showing_room_names():
		return caption.compact
	return caption.compact if str(caption.name).nocasecmp_to(caption.hint) == 0 else caption.rect


func _room_caption_at(point: Vector2) -> String:
	if _is_panorama_exit_caption("travel:leave") and _room_caption_rect("travel:leave").has_point(point):
		return "travel:leave"
	if not hovered_object_id.is_empty() and _room_caption_rect(hovered_object_id).has_point(point):
		return hovered_object_id
	var hit := ""
	for id: String in room_captions:
		if _room_caption_rect(id).has_point(point):
			hit = id
	return hit


func _draw_room_captions() -> void:
	var top_caption := hovered_object_id
	if _is_panorama_exit_caption("travel:leave") and room_captions.has("travel:leave"):
		top_caption = "travel:leave"
	for id: String in room_captions:
		if id != top_caption:
			_draw_room_caption(id)
	if room_captions.has(top_caption):
		_draw_room_caption(top_caption)


func _room_readiness(id: String, actionable: bool) -> float:
	if not actionable or reduce_motion or not room_unlock_time.has(id):
		return float(actionable)
	return smoothstep(0.0, 0.4, ROOM_UNLOCK_SECONDS - float(room_unlock_time[id]))


func _draw_room_caption(id: String) -> void:
	if _apartment_bed_hidden(id):
		return
	var caption: Dictionary = room_captions[id]
	var opacity := float(_room_caption_rect(id).has_area()) if reduce_motion else float(room_caption_opacity[id])
	if opacity <= 0.015:
		return
	var rect := _room_caption_rect(id)
	if not rect.has_area():
		rect = caption.compact if caption.route or str(caption.name).nocasecmp_to(caption.hint) == 0 else caption.rect
	var readiness := _room_readiness(id, caption.actionable)
	var color := RoomObjectGuide.tint(false, true, VisualStyleScript.high_contrast_enabled).lerp(
		RoomObjectGuide.tint(true, true, VisualStyleScript.high_contrast_enabled), readiness)
	var font_size := 12 if small_screen_mode else 11
	var baseline := rect.position + Vector2(7, font_size + 1)
	var emphasis := float(room_focus_strength.get(id, 0.0))
	if room_unlock_time.has(id) and not reduce_motion:
		var elapsed := ROOM_UNLOCK_SECONDS - float(room_unlock_time[id])
		emphasis = maxf(emphasis, 0.5 - 0.5 * cos(minf(elapsed, 1.0) * TAU))
	RoomObjectGuide.draw_plate(self, rect, color, emphasis, opacity)
	var font := get_theme_default_font()
	draw_string(font, baseline, caption.name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(Color.WHITE, opacity))
	if rect == caption.rect:
		var hint_at := baseline + Vector2(0, font_size + 2)
		var mix := readiness if not str(caption.old_hint).is_empty() else 1.0
		if mix < 1.0:
			draw_string(font, hint_at, caption.old_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, opacity * (1.0 - mix)))
		draw_string(font, hint_at, caption.hint, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, opacity * mix))


func room_guides_visible() -> bool:
	return object_labels_and_borders_enabled and not _developer_placement_mode_active() \
		and focused_game_object.is_empty() and not ticket_table_focused and mouse_filter != Control.MOUSE_FILTER_IGNORE


func _draw_scene_object_adornments(object_data: Dictionary) -> void:
	var object_id := str(object_data.get("id", ""))
	if not object_labels_and_borders_enabled or _apartment_bed_hidden(object_id):
		return
	if _developer_placement_mode_active():
		if _scene_object_cues_visible(object_data):
			_scale_canvas()
			var rect := _natural_model_rect_for_object(object_data)
			_draw_selected_object_frame(rect, object_data)
			_draw_object_label(rect, str(object_data.get("label", "")), str(object_data.get("type", "")), bool(object_data.get("disabled", false)), true, object_data)
		return
	if not room_guides_visible():
		return
	var mark: Rect2 = room_marker_rects.get(object_id, Rect2())
	if not mark.has_area():
		return
	_scale_canvas()
	var actionable := _object_info_is_actionable(object_data)
	var strength := float(room_focus_strength.get(object_id, 0.0))
	mark = mark.grow(0.35 * sin(flicker * 1.8) + 0.8 * strength)
	if strength > 0.015:
		var frame: Rect2 = room_marker_bounds[object_id]
		var color := RoomObjectGuide.tint(actionable, true, VisualStyleScript.high_contrast_enabled)
		color.a *= strength
		for corner: Vector2 in [frame.position, frame.end]:
			var inward := 1.0 if corner == frame.position else -1.0
			draw_line(corner, corner + Vector2(6 * inward, 0), color, 1.0)
			draw_line(corner, corner + Vector2(0, 6 * inward), color, 1.0)
	RoomObjectGuide.draw(self, mark, actionable, false, VisualStyleScript.high_contrast_enabled, 1.0, _room_readiness(object_id, actionable))


func _draw_scenario_prop(rect: Rect2, object_data: Dictionary, active: bool) -> void:
	if QueenPublicBarriers.draw(self, rect, object_data, VisualStyleScript.high_contrast_enabled):
		return
	var role := str(object_data.get("role", "prop"))
	var accent := C_ORANGE if role == "obstacle" else C_PURPLE_2 if role == "exit" else C_CYAN_2
	_props.draw_event_prop(rect, object_data, active)
	if role in ["obstacle", "exit"]:
		var mark := "!" if role == "obstacle" else ">"
		_neon_text(mark, rect.position + Vector2(5.0, 14.0), 12, C_WHITE)
	if not str(object_data.get("state", "")).is_empty():
		draw_line(rect.position + Vector2(8.0, rect.size.y - 9.0), rect.end - Vector2(8.0, 9.0), accent, 3.0)
		_props.draw_public_prop_state_marker(rect, object_data)


func _draw_selected_object_info() -> void:
	var info := _selected_object_info()
	if not last_drawn_card.is_empty() and last_drawn_card.info.object_id != info.get("object_id", ""):
		closing_card = last_drawn_card
		closing_card_started = flicker
		last_drawn_card = {}
	if not closing_card.is_empty():
		var remaining := 1.0 - smoothstep(0.0, OBJECT_INFO_REVEAL_SECONDS, flicker - closing_card_started)
		if reduce_motion or remaining <= 0.0:
			closing_card = {}
		else:
			_draw_room_info_card(closing_card.info, closing_card.rect, closing_card.opacity * remaining, closing_card.transform, false)
	if not info.is_empty():
		var rect := _animated_info_card_rect(info)
		var opacity := _object_info_reveal_opacity()
		var reveal := _object_info_reveal_transform(info, rect)
		last_drawn_card = {"info": info, "rect": rect, "opacity": opacity, "transform": reveal}
		_draw_room_info_card(info, rect, opacity, reveal, true)


func _draw_room_info_card(info: Dictionary, card: Rect2, opacity: float, reveal: Transform2D, current: bool) -> void:
	var object_data: Dictionary = info.get("object", {})
	var expanded := bool(info.get("expanded", false))
	var object_type := str(object_data.get("type", "item"))
	var interaction_type := str(object_data.get("interaction_type", object_type))
	if reveal != Transform2D.IDENTITY:
		var base_scale := board_base_axes
		var scale := base_scale * camera_zoom
		var board_transform := Transform2D(0.0, scale, 0.0, board_base_offset + camera_offset)
		draw_set_transform_matrix(board_transform * reveal)
	var title := str(info.get("title", "")).strip_edges()
	var lines: Array = info.get("lines", [])
	var font := get_theme_default_font()
	var type_text := _player_facing_object_type(interaction_type)
	var accent := RoomObjectGuide.draw_info_header(self, card, title, type_text,
		_object_info_type_width(type_text, font), _object_info_is_actionable(object_data), opacity, _fit_draw_text)
	var y := card.position.y + OBJECT_INFO_BODY_Y
	if lines.is_empty():
		lines = [_fallback_object_description(object_data)]
	var badges := _array_view(object_data.get("attribute_badges", []))
	if expanded and not badges.is_empty():
		var badge_entries := _selected_info_badge_entries_for_rect(object_data, card, y)
		var row_rect := AttributeBadgeRowScript.draw_canvas(self, badges, Vector2(card.position.x + OBJECT_INFO_PADDING_X, y - OBJECT_INFO_BADGE_RAISE), card.size.x - OBJECT_INFO_PADDING_X * 2.0, 16, opacity)
		for badge: Dictionary in badge_entries:
			var badge_rect: Rect2 = badge.get("rect", Rect2())
			badge["rect"] = reveal * badge_rect
		if current:
			selected_info_badge_hit_entries = badge_entries
		y += row_rect.size.y + 4.0
	var action_area_height := _selected_info_action_area_height(object_data, card.size.x - OBJECT_INFO_PADDING_X * 2.0) if expanded else 0.0
	var body_bottom := card.end.y - OBJECT_INFO_BOTTOM_PADDING
	if action_area_height > 0.0:
		body_bottom -= OBJECT_INFO_ACTION_GAP + action_area_height
	for line in lines:
		if y > body_bottom:
			break
		draw_string(font, Vector2(card.position.x + OBJECT_INFO_PADDING_X, y), _fit_draw_text(str(line), font, 9, card.size.x - OBJECT_INFO_PADDING_X * 2.0), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - OBJECT_INFO_PADDING_X * 2.0, 9, Color(C_SOFT, C_SOFT.a * opacity))
		y += OBJECT_INFO_LINE_HEIGHT
	if _selected_info_has_action_button(object_data):
		var mouse_board_position := reveal.affine_inverse() * _local_to_board_position(get_local_mouse_position())
		for entry in _selected_info_action_entries_for_rect(info, card):
			var button_rect: Rect2 = entry.get("button_rect", Rect2())
			if button_rect.size.x <= 0.0 or button_rect.size.y <= 0.0:
				continue
			var detail_rect: Rect2 = entry.get("detail_rect", Rect2())
			var hovered := current and button_rect.has_point(mouse_board_position)
			var selected := bool(entry.get("selected", false))
			var is_inline := bool(entry.get("inline", false))
			var label := _fit_draw_text(str(entry.get("label", "")), font, 11 if is_inline else 9, button_rect.size.x - 8.0)
			RoomObjectGuide.draw_info_action(self, button_rect, label, accent, hovered, selected, is_inline, opacity)
			var detail := str(entry.get("detail", "")).strip_edges()
			if not detail.is_empty() and detail_rect.size.x > 0.0 and detail_rect.size.y > 0.0:
				draw_multiline_string(font, detail_rect.position + Vector2(0.0, 9.0), detail, HORIZONTAL_ALIGNMENT_CENTER, detail_rect.size.x, 8, OBJECT_INFO_INLINE_ACTION_DETAIL_MAX_LINES, Color(C_SOFT.r, C_SOFT.g, C_SOFT.b, 0.86 * opacity), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	if reveal != Transform2D.IDENTITY:
		_scale_canvas()
	if current:
		_draw_selected_info_badge_hover_text(font, opacity)


func _draw_selected_info_badge_hover_text(font: Font, opacity: float) -> void:
	var text := selected_info_badge_hover_text.strip_edges()
	if text.is_empty():
		return
	var mouse_board_position := _local_to_board_position(selected_info_badge_hover_local_position)
	var text_width := minf(176.0, maxf(58.0, _draw_text_width(text, font, 9) + 10.0))
	var rect := Rect2(mouse_board_position + Vector2(10.0, 10.0), Vector2(text_width, 18.0))
	if rect.end.x > room_board_size.x - 4.0:
		rect.position.x = maxf(4.0, room_board_size.x - 4.0 - rect.size.x)
	if rect.end.y > BOARD_SIZE.y - 4.0:
		rect.position.y = maxf(4.0, mouse_board_position.y - rect.size.y - 10.0)
	draw_rect(rect, Color(0.0, 0.0, 0.0, 0.90 * opacity))
	draw_rect(rect, Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.86 * opacity), false, 1.0)
	draw_string(font, rect.position + Vector2(5.0, 12.5), _fit_draw_text(text, font, 9, rect.size.x - 10.0), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 10.0, 9, Color(C_WHITE, C_WHITE.a * opacity))


func _update_info_card_animation(delta: float) -> void:
	var info := _selected_object_info()
	if info.is_empty():
		object_info_reveal_elapsed = OBJECT_INFO_REVEAL_SECONDS
		info_card_visual_rect = Rect2()
		info_card_visual_object_id = ""
		info_card_animating = false
		return
	var object_id := str(info.get("object_id", ""))
	var target_rect: Rect2 = info.get("rect", Rect2())
	if target_rect.size.x <= 0.0 or target_rect.size.y <= 0.0:
		return
	object_info_reveal_elapsed = minf(OBJECT_INFO_REVEAL_SECONDS, object_info_reveal_elapsed + delta)
	var revealing := object_info_reveal_elapsed < OBJECT_INFO_REVEAL_SECONDS
	if info_card_visual_object_id != object_id or info_card_visual_rect.size.x <= 0.0 or info_card_visual_rect.size.y <= 0.0:
		info_card_visual_object_id = object_id
		info_card_visual_rect = target_rect
		info_card_animating = revealing
		return
	var weight := _camera_lerp_weight(delta, OBJECT_INFO_ANIMATION_SPEED)
	info_card_visual_rect = _lerp_rect(info_card_visual_rect, target_rect, weight)
	if _rect_nearly_equal(info_card_visual_rect, target_rect, OBJECT_INFO_RECT_SNAP_EPSILON):
		info_card_visual_rect = target_rect
		info_card_animating = revealing
	else:
		info_card_animating = true


func _snap_info_card_to_target() -> void:
	object_info_reveal_elapsed = OBJECT_INFO_REVEAL_SECONDS
	var info := _selected_object_info()
	if info.is_empty():
		info_card_visual_rect = Rect2()
		info_card_visual_object_id = ""
		info_card_animating = false
		return
	info_card_visual_object_id = str(info.get("object_id", ""))
	var rect_value: Variant = info.get("rect", Rect2())
	info_card_visual_rect = rect_value if typeof(rect_value) == TYPE_RECT2 else Rect2()
	info_card_animating = false


func _animated_info_card_rect(info: Dictionary) -> Rect2:
	var target_rect: Rect2 = info.get("rect", Rect2())
	var object_id := str(info.get("object_id", ""))
	if object_id.is_empty() or object_id != info_card_visual_object_id:
		return target_rect
	if info_card_visual_rect.size.x <= 0.0 or info_card_visual_rect.size.y <= 0.0:
		return target_rect
	return info_card_visual_rect


func _object_info_reveal_opacity() -> float:
	if reduce_motion:
		return 1.0
	return smoothstep(0.0, 1.0, object_info_reveal_elapsed / OBJECT_INFO_REVEAL_SECONDS)


func _object_info_reveal_transform(info: Dictionary, card: Rect2) -> Transform2D:
	var opacity := _object_info_reveal_opacity()
	if opacity >= 1.0:
		return Transform2D.IDENTITY
	var object_rect: Rect2 = info.get("object_rect", Rect2())
	var toward_object := (object_rect.get_center() - card.get_center()).limit_length(OBJECT_INFO_REVEAL_OFFSET)
	return Transform2D(0.0, toward_object * (1.0 - opacity))


func _lerp_rect(from_rect: Rect2, to_rect: Rect2, weight: float) -> Rect2:
	return Rect2(
		from_rect.position.lerp(to_rect.position, weight),
		from_rect.size.lerp(to_rect.size, weight)
	)


func _rect_nearly_equal(a: Rect2, b: Rect2, epsilon: float) -> bool:
	if a.position.distance_squared_to(b.position) > epsilon * epsilon:
		return false
	return a.size.distance_squared_to(b.size) <= epsilon * epsilon


func _draw_focus_dim_overlay() -> void:
	if not camera_focus_active:
		return
	draw_rect(Rect2(Vector2.ZERO, room_board_size), Color(0.0, 0.0, 0.0, 0.24))
	var selected_object := _scene_object(selected_object_id)
	if selected_object.is_empty():
		return
	var rect := _natural_model_rect_for_object(selected_object)
	var glow_alpha := float(room_focus_strength.get(selected_object_id, 0.0)) * (0.14 + 0.025 * sin(flicker * 2.0))
	var glow_color := RoomObjectGuide.tint(_object_info_is_actionable(selected_object), true, VisualStyleScript.high_contrast_enabled)
	_draw_prop_underlight(rect, glow_color, glow_alpha * 1.6)
	_draw_prop_glints(rect, glow_color, glow_alpha)


func _draw_scene_outcome_highlight() -> void:
	var outcome_view := _scene_outcome_view_snapshot()
	if not bool(outcome_view.get("visible", false)):
		return
	var outcome_object_id := str(outcome_view.get("object_id", ""))
	var object_data := _scene_object(outcome_object_id)
	if object_data.is_empty():
		return
	var object_rect := _natural_model_rect_for_object(object_data)
	var accent := _color_for_object_type(str(object_data.get("type", "item")))
	var pulse := 0.34 + absf(sin(flicker * 5.6)) * 0.22
	_draw_prop_underlight(object_rect, accent, pulse)
	_draw_prop_glints(object_rect, accent, pulse * 0.65)


func _scene_outcome_view_snapshot() -> Dictionary:
	var message := str(foundation_snapshot.get("outcome_message", ""))
	var bankroll_delta := int(foundation_snapshot.get("outcome_bankroll_delta", 0))
	var suspicion_delta := int(foundation_snapshot.get("outcome_suspicion_delta", 0))
	if not _has_scene_outcome_feedback():
		return {"visible": false}
	return {
		"visible": true,
		"anchor": "environment_panel_top_right",
		"interaction_kind": "informational_result",
		"dismissible": true,
		"object_id": str(foundation_snapshot.get("outcome_object_id", "")),
		"message": message,
		"bankroll_delta": bankroll_delta,
		"suspicion_delta": suspicion_delta,
		"popup_rect": {},
	}


func _has_scene_outcome_feedback() -> bool:
	if not uses_foundation_snapshot:
		return false
	var message := str(foundation_snapshot.get("outcome_message", ""))
	var bankroll_delta := int(foundation_snapshot.get("outcome_bankroll_delta", 0))
	var suspicion_delta := int(foundation_snapshot.get("outcome_suspicion_delta", 0))
	return not message.is_empty() or bankroll_delta != 0 or suspicion_delta != 0


func _active_scene_objects() -> Array:
	if scene_object_cache_valid:
		return active_scene_objects_cache
	return _ordered_scene_objects()


func _ordered_scene_objects() -> Array:
	var active := foundation_scene_objects if uses_foundation_snapshot else scene_objects
	var has_layout_authority := false
	for value in active:
		if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("scenario_layout_resolved", false)):
			has_layout_authority = true
			break
	if not has_layout_authority:
		return active
	var ordered := active.duplicate()
	ordered.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
		var left: Dictionary = left_value if typeof(left_value) == TYPE_DICTIONARY else {}
		var right: Dictionary = right_value if typeof(right_value) == TYPE_DICTIONARY else {}
		var left_key := _scene_object_z_key(left)
		var right_key := _scene_object_z_key(right)
		return left_key < right_key if left_key != right_key else str(left.get("id", "")) < str(right.get("id", ""))
	)
	return ordered


func _rebuild_scene_object_cache() -> void:
	scene_object_cache_rebuild_count += 1
	active_scene_objects_cache = _ordered_scene_objects()
	behind_counter_scene_objects_cache = []
	room_front_scene_objects_cache = []
	room_top_scene_objects_cache = []
	scene_object_cache_valid = true
	_rebuild_object_label_rect_cache(active_scene_objects_cache)
	scene_objects_by_id_cache = {}
	scene_has_live_actor_routes = false
	developer_slot_occupants_by_id_cache = {}
	developer_required_slot_ids_cache = {}
	for row_value in _developer_manifest_rows():
		if typeof(row_value) != TYPE_DICTIONARY:
			continue
		var row := row_value as Dictionary
		var required_slot_id := str(row.get("exact_slot_id", "")).strip_edges()
		if not required_slot_id.is_empty() and bool(row.get("active", true)) \
				and bool(row.get("physical", true)) and bool(row.get("required", false)):
			developer_required_slot_ids_cache[required_slot_id] = true
	for object_value in active_scene_objects_cache:
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object_data: Dictionary = object_value
		match _scene_object_draw_layer(object_data):
			-1: behind_counter_scene_objects_cache.append(object_data)
			1: room_top_scene_objects_cache.append(object_data)
			_: room_front_scene_objects_cache.append(object_data)
		var object_id := str(object_data.get("id", ""))
		if not object_id.is_empty():
			var guide := _room_guide(object_data)
			object_data["guide_action"] = guide.hint
			object_data["opportunity_priority"] = guide.priority
			object_data["opportunity_key"] = guide.key
			object_data["opportunity_hint"] = guide.opportunity_hint
			scene_objects_by_id_cache[object_id] = object_data
		var slot_id := str(object_data.get("slot_id", "")).strip_edges()
		if not slot_id.is_empty():
			var occupants_value: Variant = developer_slot_occupants_by_id_cache.get(slot_id, [])
			var occupants: Array = occupants_value as Array if typeof(occupants_value) == TYPE_ARRAY else []
			occupants.append(object_data)
			developer_slot_occupants_by_id_cache[slot_id] = occupants
			if bool(object_data.get("manifest_required", false)):
				developer_required_slot_ids_cache[slot_id] = true
		var route_stage_value: Variant = object_data.get("actor_route_stage", {})
		var route_points_value: Variant = object_data.get("actor_route_points", [])
		if typeof(route_stage_value) == TYPE_DICTIONARY and not (route_stage_value as Dictionary).is_empty() \
				and typeof(route_points_value) == TYPE_ARRAY and (route_points_value as Array).size() >= 2:
			scene_has_live_actor_routes = true
		AttributeBadgeRowScript.warm_cache(_array_view(object_data.get("attribute_badges", [])), 14)
		_warm_object_info_layout_cache(object_data)
	_rebuild_room_marker_rects(active_scene_objects_cache)
	_update_room_pointer_status()
	_invalidate_developer_slot_derived_caches()


func _objects_from_foundation_snapshot(snapshot: Dictionary) -> Array:
	var interactable_objects: Array = snapshot.get("interactable_objects", [])
	var objects: Array = []
	if snapshot.has("interactable_objects"):
		objects = _objects_from_interactable_records(interactable_objects)
		objects.sort_custom(Callable(PixelSceneCanvas, "_sort_composed_scene_objects"))
		return objects
	else:
		var games := JsonCoerceScript._raw_string_array(snapshot.get("game_ids", []))
		for index in range(games.size()):
			objects.append({
			"id": "game:%s" % games[index],
			"type": "game",
			"position": Vector2(0.28 + float(index % 3) * 0.18, 0.56 + float(index / 3) * 0.13),
			"size": Vector2(118, 72),
			})
		var events := JsonCoerceScript._raw_string_array(snapshot.get("event_ids", []))
		for index in range(events.size()):
			objects.append({
			"id": "event:%s" % events[index],
			"type": "event",
			"position": Vector2(0.68 + float(index % 2) * 0.12, 0.42 + float(index / 2) * 0.14),
			"size": Vector2(100, 64),
			})
		var offers: Array = snapshot.get("item_offers", [])
		for index in range(offers.size()):
			if typeof(offers[index]) != TYPE_DICTIONARY:
				continue
			var offer: Dictionary = offers[index]
			var item_id := str(offer.get("id", "item_%d" % index))
			objects.append({
			"id": "item:%s" % item_id,
			"type": "item",
			"label": str(offer.get("display_name", item_id)),
			"surface": "counter",
			"asset_path": str(offer.get("asset_path", "")),
			"icon_key": str(offer.get("icon_key", item_id)),
			"position": Vector2(0.30 + float(index % 4) * 0.12, 0.76),
			"size": Vector2(90, 54),
			})
		var travel_targets := JsonCoerceScript._raw_string_array(snapshot.get("next_archetypes", []))
		if travel_targets.is_empty():
			travel_targets = JsonCoerceScript._raw_string_array(snapshot.get("travel_hooks", []))
		if not travel_targets.is_empty():
			objects.append({
			"id": "travel:leave",
			"type": "travel",
			"label": "Leave",
			"prop": "door",
			"position": Vector2(0.78, 0.64),
			"size": Vector2(118, 64),
			})
	var ids: Dictionary = {}
	for object_value in objects:
		if typeof(object_value) == TYPE_DICTIONARY:
			ids[str((object_value as Dictionary).get("id", ""))] = true
	var render_snapshot_value: Variant = snapshot.get("scenario_render_snapshot", {})
	var render_snapshot: Dictionary = render_snapshot_value as Dictionary if typeof(render_snapshot_value) == TYPE_DICTIONARY else {}
	if not EnvironmentObjectManifestScript.has_causal_scenario_renderer_snapshot(snapshot):
		objects.sort_custom(Callable(PixelSceneCanvas, "_sort_composed_scene_objects"))
		return objects
	for visual_value in _array_view(render_snapshot.get("visual_objects", [])):
		if typeof(visual_value) != TYPE_DICTIONARY:
			continue
		var visual := visual_value as Dictionary
		var object_id := str(visual.get("object_id", ""))
		if object_id.is_empty() or ids.has(object_id) or not bool(visual.get("visible", true)):
			continue
		objects.append_array(_objects_from_interactable_records([visual]))
		ids[object_id] = true
	objects.sort_custom(Callable(PixelSceneCanvas, "_sort_composed_scene_objects"))
	return objects


func _objects_from_interactable_records(records: Array) -> Array:
	var objects: Array = []
	var rendered_slot_holders: Dictionary = {}
	var rendered_object_ids: Dictionary = {}
	for index in range(records.size()):
		if typeof(records[index]) != TYPE_DICTIONARY:
			continue
		var record: Dictionary = records[index]
		if not bool(record.get("visible", true)) or str(record.get("presentation_mode", "room")) == "overflow":
			continue
		var object_id := str(record.get("object_id", ""))
		if object_id.is_empty():
			continue
		if rendered_object_ids.has(object_id):
			continue
		var slot_id := str(record.get("slot_id", "")).strip_edges()
		var slot_holder := str(rendered_slot_holders.get(slot_id, "")) if not slot_id.is_empty() else ""
		if not slot_holder.is_empty():
			continue
		rendered_object_ids[object_id] = true
		if not slot_id.is_empty():
			rendered_slot_holders[slot_id] = object_id
		var interaction_type := str(record.get("object_type", "info"))
		var object_type := str(record.get("visual_type", interaction_type))
		var normalized_rect := _normalized_rect_from_record(record)
		var focus_point := normalized_rect.position + normalized_rect.size * 0.5
		var layout_resolved := bool(record.get("scenario_layout_resolved", false)) or bool(record.get("fixed_slot_geometry", false))
		var minimum_visual_size := Vector2.ZERO if layout_resolved else _minimum_object_visual_size(object_type)
		var scene_object := {
			"id": object_id,
			"type": object_type,
			"interaction_type": interaction_type,
			"source_id": str(record.get("source_id", "")),
			"label": str(record.get("label", "")),
			"description": str(record.get("short_description", "")),
			"identity_summary": str(record.get("identity_summary", "")),
			"presence": str(record.get("presence", "dynamic")),
			"interactive": bool(record.get("interactive", true)),
			"decorative": bool(record.get("decorative", not bool(record.get("interactive", true)))),
			"position": focus_point,
			"size": Vector2(
				maxf(normalized_rect.size.x * float(BOARD_SIZE.x), minimum_visual_size.x),
				maxf(normalized_rect.size.y * float(BOARD_SIZE.y), minimum_visual_size.y)
			),
			"disabled": not bool(record.get("enabled", true)),
			"disabled_reason": str(record.get("disabled_reason", "")),
			"action_summary": str(record.get("action_summary", "")),
			"status_summary": str(record.get("status_summary", "")),
			"effect_summary": str(record.get("effect_summary", "")),
			"impact_summary": str(record.get("impact_summary", "")),
			"choice_summary": str(record.get("choice_summary", "")),
			"risk_summary": str(record.get("risk_summary", "")),
			"classification_summary": str(record.get("classification_summary", "")),
			"addition_count": maxi(0, int(record.get("addition_count", 0))),
			"cost_summary": str(record.get("cost_summary", "")),
			"attribute_badges": _array_view(record.get("attribute_badges", [])),
			"runtime_state": record.get("runtime_state", {}) as Dictionary if typeof(record.get("runtime_state", {})) == TYPE_DICTIONARY else {},
			"visual_state": record.get("visual_state", {}) as Dictionary if typeof(record.get("visual_state", {})) == TYPE_DICTIONARY else {},
			"character_actor": record.get("character_actor", {}) as Dictionary if typeof(record.get("character_actor", {})) == TYPE_DICTIONARY else {},
			"owner_namespace": str(record.get("owner_namespace", "")),
			"stable_object_id": str(record.get("stable_object_id", "")),
			"semantic_role": str(record.get("semantic_role", "")),
			"semantic_state": str(record.get("semantic_state", "")),
			"semantic_appearance": str(record.get("semantic_appearance", "")),
			"anchor_id": str(record.get("anchor_id", "")),
			"zone_id": str(record.get("zone_id", "")),
			"actor_id": str(record.get("actor_id", "")),
			"actor_pose": str(record.get("actor_pose", "")),
			"actor_behavior": str(record.get("actor_behavior", "")),
			"actor_route_id": str(record.get("actor_route_id", "")),
			"actor_route_points": _array_view(record.get("actor_route_points", [])),
			"actor_route_stage": record.get("actor_route_stage", {}) as Dictionary if typeof(record.get("actor_route_stage", {})) == TYPE_DICTIONARY else {},
			"small_screen_rect": record.get("small_screen_rect", {}) as Dictionary if typeof(record.get("small_screen_rect", {})) == TYPE_DICTIONARY else {},
			"label_rect": record.get("label_rect", {}) as Dictionary if typeof(record.get("label_rect", {})) == TYPE_DICTIONARY else {},
			"small_screen_label_rect": record.get("small_screen_label_rect", {}) as Dictionary if typeof(record.get("small_screen_label_rect", {})) == TYPE_DICTIONARY else {},
			"fixed_slot_geometry": bool(record.get("fixed_slot_geometry", false)),
			"scenario_z_order": int(record.get("scenario_z_order", index)),
			"scenario_layout_resolved": bool(record.get("scenario_layout_resolved", false)),
			"scenario_layout_authority_identity": str(record.get("scenario_layout_authority_identity", "")),
			"scenario_layout_authority_digest": str(record.get("scenario_layout_authority_digest", "")),
			"source_order": index,
			"state_badge": str(record.get("state_badge", "")),
			"visual_key": str(record.get("visual_key", record.get("manifest_render_key", ""))),
			"prop": str(record.get("prop", "")),
			"surface": str(record.get("surface", "")),
			"icon_key": str(record.get("icon_key", "")),
			"asset_path": str(record.get("asset_path", "")),
			"available_actions": _array_view(record.get("available_actions", [])),
			"inline_actions": _array_view(record.get("inline_actions", [])),
			"attached_room_actions": _array_view(record.get("attached_room_actions", [])),
			"confirm_action_id": str(record.get("confirm_action_id", "")),
			"delivery_contact": bool(record.get("delivery_contact", false)),
			"scenario_owner_namespace": str(record.get("scenario_owner_namespace", "")),
			"scenario_stable_object_id": str(record.get("scenario_stable_object_id", "")),
			"scenario_command_id": str(record.get("scenario_command_id", "")),
			"role": str(record.get("role", "")),
			"state": str(record.get("state", "")),
			"appearance": str(record.get("appearance", "")),
			"pose": str(record.get("pose", "")),
			"behavior": str(record.get("behavior", "")),
			"route_id": str(record.get("route_id", "")),
			"authored_position_route_id": str(record.get("authored_position_route_id", "")),
			"route_points": _array_view(record.get("route_points", [])),
			"non_color_state": str(record.get("non_color_state", "")),
			"z_order": int(record.get("z_order", 0)),
			"z_order_explicit": bool(record.get("z_order_explicit", record.has("z_order"))),
			"focus_order": maxi(0, int(record.get("focus_order", 0))),
			"layout_index": maxi(0, int(record.get("layout_index", 0))),
			"layout_spot_field": str(record.get("layout_spot_field", "")),
			"placement_class": str(record.get("placement_class", "")),
			"slot_id": slot_id,
			"slot_family": str(record.get("slot_family", record.get("manifest_family", ""))),
			"manifest_object_id": str(record.get("manifest_object_id", "")),
			"manifest_presentation_id": str(record.get("manifest_presentation_id", "")),
			"manifest_family": str(record.get("manifest_family", record.get("slot_family", ""))),
			"manifest_source_kind": str(record.get("manifest_source_kind", "")),
			"manifest_source_id": str(record.get("manifest_source_id", "")),
			"manifest_exact_slot_id": str(record.get("manifest_exact_slot_id", "")),
			"manifest_required": bool(record.get("manifest_required", false)),
			"manifest_physical": bool(record.get("manifest_physical", false)),
			"manifest_render_key": str(record.get("manifest_render_key", "")),
			"manifest_action_ids": _array_view(record.get("manifest_action_ids", [])),
			"manifest_metadata": record.get("manifest_metadata", {}) as Dictionary if typeof(record.get("manifest_metadata", {})) == TYPE_DICTIONARY else {},
			"presentation_mode": str(record.get("presentation_mode", "room")),
			"contact": str(record.get("contact", "")),
		}
		objects.append(_apply_draw_hints(scene_object, object_type, index))
	return objects


func _sync_person_transits() -> void:
	var room_key := _person_transit_snapshot_key(foundation_snapshot)
	var current_settled := _settled_person_objects(foundation_scene_objects)
	var previous_members := person_transit_members
	var had_manifest := person_transit_manifest_ready
	var manifest: Variant = foundation_snapshot.get("object_manifest")
	person_transit_manifest_ready = manifest is Dictionary and manifest.get("rows") is Array
	person_transit_members = {}
	for row in manifest.rows if person_transit_manifest_ready else []:
		if row is Dictionary and row.get("active", false) and row.get("physical", false):
			person_transit_members[str(row.get("instance_object_id", row.get("object_id", "")))] = true
	if room_key != person_transit_room_key or reduce_motion or not had_manifest or not person_transit_manifest_ready:
		person_transit_room_key = room_key
		person_transits.clear()
		person_transit_ids.clear()
		settled_person_objects_cache = current_settled
		return
	for object_id in person_transit_ids.duplicate():
		var transit: Dictionary = person_transits[object_id]
		var member_id := _person_manifest_id(transit.settled_object)
		if (transit.kind == "arrival" and (not current_settled.has(object_id) or not person_transit_members.has(member_id))) \
				or (transit.kind == "departure" and (current_settled.has(object_id) or person_transit_members.has(member_id))):
			person_transits.erase(object_id)
			person_transit_ids.erase(object_id)
	var arrivals: Array[String] = []
	var departures: Array[String] = []
	for id_value in current_settled.keys():
		var object_id := str(id_value)
		if bool((current_settled[object_id] as Dictionary).get("delivery_contact", false)):
			person_transits.erase(object_id)
			person_transit_ids.erase(object_id)
			continue
		var member_id := _person_manifest_id(current_settled[object_id])
		if person_transit_members.has(member_id) and not previous_members.has(member_id) and not person_transits.has(object_id):
			arrivals.append(object_id)
	for id_value in settled_person_objects_cache.keys():
		var object_id := str(id_value)
		var member_id := _person_manifest_id(settled_person_objects_cache[object_id])
		if previous_members.has(member_id) and not person_transit_members.has(member_id) and not current_settled.has(object_id) and not person_transits.has(object_id):
			departures.append(object_id)
	arrivals.sort()
	departures.sort()
	for object_id in arrivals:
		if person_transit_ids.size() >= MAX_CONCURRENT_PERSON_TRANSITS:
			break
		_start_person_transit(object_id, current_settled.get(object_id, {}), "arrival")
	for object_id in departures:
		if person_transit_ids.size() >= MAX_CONCURRENT_PERSON_TRANSITS:
			break
		_start_person_transit(object_id, settled_person_objects_cache.get(object_id, {}), "departure")
	settled_person_objects_cache = current_settled
	for object_id in person_transit_ids:
		var transit_value: Variant = person_transits.get(object_id, {})
		if typeof(transit_value) != TYPE_DICTIONARY:
			continue
		var transit := transit_value as Dictionary
		if str(transit.get("kind", "")) == "arrival" and current_settled.has(object_id):
			transit["settled_object"] = (current_settled.get(object_id, {}) as Dictionary).duplicate(true)
			_apply_person_transit_to_scene_object(object_id, transit)
		elif str(transit.get("kind", "")) == "departure":
			var departing := _copy_dictionary(transit.get("settled_object", {}))
			_apply_person_transit_fields(departing, transit)
			foundation_scene_objects.append(departing)


func _person_manifest_id(object_data: Dictionary) -> String:
	var member_id := str(object_data.get("manifest_object_id", ""))
	return str(object_data.get("id", "")) if member_id.is_empty() else member_id


func _person_transit_snapshot_key(snapshot: Dictionary) -> String:
	return "%s|%s|%s|%s" % [
		str(snapshot.get("id", "")),
		str(snapshot.get("world_node_id", "")),
		str(snapshot.get("environment_visit_id", snapshot.get("entered_game_clock_minutes", ""))),
		str(snapshot.get("current_layer_id", "")),
	]


func _settled_person_objects(objects: Array) -> Dictionary:
	var result: Dictionary = {}
	for value in objects:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var object_data := value as Dictionary
		var object_id := str(object_data.get("id", "")).strip_edges()
		if object_id.is_empty() or not _scene_object_represents_person(object_data):
			continue
		var settled := object_data.duplicate(true)
		settled.erase("person_transit_active")
		settled.erase("person_transit_kind")
		settled.erase("person_transit_settled_position")
		result[object_id] = settled
	return result


static func _scene_object_represents_person(object_data: Dictionary) -> bool:
	if not EnvironmentPlacementScript.is_person_class(str(object_data.get("placement_class", ""))):
		return false
	var visual_type := str(object_data.get("type", "")).strip_edges().to_lower()
	if visual_type in ["actor", "character", "npc", "scenario_actor"]:
		return true
	if not str(object_data.get("actor_id", "")).strip_edges().is_empty():
		return true
	var actor_value: Variant = object_data.get("character_actor", {})
	return typeof(actor_value) == TYPE_DICTIONARY and not (actor_value as Dictionary).is_empty()


func _start_person_transit(object_id: String, settled_value: Variant, kind: String) -> void:
	if typeof(settled_value) != TYPE_DICTIONARY or kind not in ["arrival", "departure"]:
		return
	var settled := (settled_value as Dictionary).duplicate(true)
	var route := _person_transit_route(settled, kind)
	if route.is_empty():
		return
	var stage: Dictionary = route.get("stage", {})
	var transit := {
		"kind": kind,
		"settled_object": settled,
		"route_points": route.get("points", []),
		"route_stage": stage,
		"ends_at": actor_route_time + float(stage.get("duration_sec", PERSON_TRANSIT_MIN_DURATION_SEC)),
	}
	person_transits[object_id] = transit
	person_transit_ids.append(object_id)
	if kind == "arrival":
		_apply_person_transit_to_scene_object(object_id, transit)


func _person_transit_route(settled: Dictionary, kind: String) -> Dictionary:
	var surfaces := _developer_placement_surface_map()
	var settled_slot_id := str(settled.get("slot_id", "")).strip_edges()
	if settled_slot_id.is_empty():
		return {}
	var exit_slots := JsonCoerceScript._copy_array(surfaces.get("exit_slots", []))
	exit_slots.sort_custom(func(left_value: Variant, right_value: Variant) -> bool:
		var left := _copy_dictionary(left_value)
		var right := _copy_dictionary(right_value)
		var left_priority := int(left.get("priority", 0))
		var right_priority := int(right.get("priority", 0))
		return str(left.get("id", "")) < str(right.get("id", "")) if left_priority == right_priority else left_priority < right_priority
	)
	if exit_slots.is_empty():
		return {}
	var exit_slot := _copy_dictionary(exit_slots[0])
	var exit_rect := _pixel_bounds_rect(exit_slot.get("hit_rect", []))
	if not exit_rect.has_area():
		return {}
	var settled_slot := _surface_slot_by_id(surfaces, settled_slot_id)
	if settled_slot.is_empty():
		return {}
	var settled_lane_ids := JsonCoerceScript._copy_array(settled_slot.get("walk_lane_ids", []))
	var lane_ids: Array = []
	for lane_id_value in JsonCoerceScript._copy_array(exit_slot.get("walk_lane_ids", [])):
		if settled_lane_ids.has(lane_id_value):
			lane_ids.append(lane_id_value)
	var pixel_points := EnvironmentSlotBinderScript.authored_route_points(surfaces, exit_slot, settled_slot, lane_ids)
	if pixel_points.size() < 2:
		return {}
	if kind == "departure":
		pixel_points.reverse()
	var points: Array = []
	var distance := 0.0
	for index in range(pixel_points.size()):
		points.append(_person_transit_normalized_point(pixel_points[index]))
		if index > 0:
			distance += (pixel_points[index - 1] as Vector2).distance_to(pixel_points[index] as Vector2)
	var endpoint: Vector2 = pixel_points.back()
	var small_rect := _rect_from_dict(settled.get("small_screen_rect", {}))
	var small_endpoint := small_rect.get_center() if small_rect.has_area() else endpoint / Vector2(BOARD_SIZE)
	if kind == "departure":
		small_endpoint = exit_rect.get_center() / Vector2(BOARD_SIZE)
	var stage := {
		"mode": "to_endpoint",
		"duration_sec": clampf(distance / PERSON_TRANSIT_SPEED_PIXELS_PER_SEC, PERSON_TRANSIT_MIN_DURATION_SEC, PERSON_TRANSIT_MAX_DURATION_SEC),
		"reduced_motion_endpoint": _person_transit_normalized_point(endpoint),
		"start": points[0],
		"endpoint": points.back(),
		"small_screen_start": points[0],
		"small_screen_endpoint": {"x": small_endpoint.x, "y": small_endpoint.y},
	}
	return {"points": points, "stage": stage}


func _surface_slot_by_id(surfaces: Dictionary, slot_id: String) -> Dictionary:
	for field in SLOT_COLLECTION_FIELDS:
		for slot_value in JsonCoerceScript._copy_array(surfaces.get(field, [])):
			var slot := _copy_dictionary(slot_value)
			if str(slot.get("id", "")) == slot_id:
				return slot
	return {}


func _apply_person_transit_to_scene_object(object_id: String, transit: Dictionary) -> void:
	for value in foundation_scene_objects:
		if typeof(value) == TYPE_DICTIONARY and str((value as Dictionary).get("id", "")) == object_id:
			_apply_person_transit_fields(value as Dictionary, transit)
			return


func _apply_person_transit_fields(object_data: Dictionary, transit: Dictionary) -> void:
	object_data["person_transit_active"] = true
	object_data["person_transit_kind"] = str(transit.get("kind", ""))
	object_data["person_transit_settled_position"] = object_data.get("position", Vector2(0.5, 0.5))
	object_data["interactive"] = false
	object_data["disabled"] = false
	object_data["actor_route_points"] = JsonCoerceScript._copy_array(transit.get("route_points", []))
	object_data["actor_route_stage"] = _copy_dictionary(transit.get("route_stage", {}))


func _advance_person_transits() -> bool:
	var changed := false
	for index in range(person_transit_ids.size() - 1, -1, -1):
		var object_id := person_transit_ids[index]
		var transit_value: Variant = person_transits.get(object_id, {})
		if typeof(transit_value) != TYPE_DICTIONARY or actor_route_time < float((transit_value as Dictionary).get("ends_at", INF)):
			continue
		var transit := transit_value as Dictionary
		if str(transit.get("kind", "")) == "arrival":
			_restore_arrived_person(object_id, _copy_dictionary(transit.get("settled_object", {})))
		else:
			_remove_scene_object(object_id)
		person_transits.erase(object_id)
		person_transit_ids.remove_at(index)
		changed = true
	if changed:
		_sync_actor_route_starts()
		_rebuild_scene_object_cache()
	return changed


func _restore_arrived_person(object_id: String, settled: Dictionary) -> void:
	for index in range(foundation_scene_objects.size()):
		var value: Variant = foundation_scene_objects[index]
		if typeof(value) == TYPE_DICTIONARY and str((value as Dictionary).get("id", "")) == object_id:
			foundation_scene_objects[index] = settled
			return


func _remove_scene_object(object_id: String) -> void:
	for index in range(foundation_scene_objects.size() - 1, -1, -1):
		var value: Variant = foundation_scene_objects[index]
		if typeof(value) == TYPE_DICTIONARY and str((value as Dictionary).get("id", "")) == object_id:
			foundation_scene_objects.remove_at(index)
			return


static func _person_transit_normalized_point(point: Vector2) -> Dictionary:
	return {"x": point.x / BOARD_SIZE.x, "y": point.y / BOARD_SIZE.y}


static func _pixel_bounds_rect(value: Variant) -> Rect2:
	if typeof(value) != TYPE_ARRAY or (value as Array).size() < 4:
		return Rect2()
	var bounds := value as Array
	return Rect2(float(bounds[0]), float(bounds[1]), float(bounds[2]), float(bounds[3]))


static func _sort_composed_scene_objects(a: Dictionary, b: Dictionary) -> bool:
	var az := _composed_z_order(a)
	var bz := _composed_z_order(b)
	return str(a.get("id", "")) < str(b.get("id", "")) if az == bz else az < bz


static func _composed_z_order(value: Dictionary) -> int:
	if bool(value.get("z_order_explicit", false)):
		return int(value.get("z_order", 0))
	var position_value: Variant = value.get("position", Vector2.ZERO)
	if typeof(position_value) != TYPE_VECTOR2:
		return 0
	return int(round(float((position_value as Vector2).y) * BOARD_SIZE.y))


func _reserved_overlay_local_rect() -> Rect2:
	if reserved_overlay_global_rect.size.x <= 0.0 or reserved_overlay_global_rect.size.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		return Rect2()
	var canvas_global_rect := get_global_rect()
	if not canvas_global_rect.intersects(reserved_overlay_global_rect):
		return Rect2()
	var intersection := canvas_global_rect.intersection(reserved_overlay_global_rect)
	var inverse_transform := get_global_transform().affine_inverse()
	var global_corners := [
		intersection.position,
		Vector2(intersection.end.x, intersection.position.y),
		Vector2(intersection.position.x, intersection.end.y),
		intersection.end,
	]
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for corner in global_corners:
		var local_corner: Vector2 = inverse_transform * (corner as Vector2)
		minimum.x = minf(minimum.x, local_corner.x)
		minimum.y = minf(minimum.y, local_corner.y)
		maximum.x = maxf(maximum.x, local_corner.x)
		maximum.y = maxf(maximum.y, local_corner.y)
	return Rect2(minimum, maximum - minimum).grow(CONVERSATION_RESERVED_FOCUS_PADDING).intersection(Rect2(Vector2.ZERO, size))


func _object_layout_footprint(object_data: Dictionary, position: Vector2) -> Rect2:
	var object_rect := _board_rect_for_object_at_position(object_data, position)
	var footprint := object_rect.grow(OBJECT_LAYOUT_GAP)
	return _clamp_board_rect(footprint, Vector2(BOARD_SIZE))


func _scene_object_is_scenario_owned(object_data: Dictionary) -> bool:
	var object_id := str(object_data.get("id", ""))
	var object_type := str(object_data.get("type", "")).to_lower()
	return str(object_data.get("owner_namespace", "")).to_lower() == "scenario" \
		or object_id.begins_with("scenario::") \
		or str(object_data.get("slot_family", "")).to_lower() == "scenario" \
		or object_type == "scenario" \
		or object_type.begins_with("scenario_")


func _scene_object_layout_snapshot(objects: Array) -> Dictionary:
	var entries: Array = []
	var overlaps: Array = []
	var allowed_overlaps: Array = []
	for index in range(objects.size()):
		if typeof(objects[index]) != TYPE_DICTIONARY:
			continue
		var object_data: Dictionary = objects[index]
		var object_rect := _natural_model_rect_for_object(object_data)
		var footprint := _object_layout_footprint(object_data, object_data.get("position", Vector2(0.5, 0.5)))
		var entry := {
			"id": str(object_data.get("id", "")),
			"type": str(object_data.get("type", "")),
			"rect": _rect_to_snapshot(object_rect),
			"footprint": _rect_to_snapshot(footprint),
			"interaction_rect": _rect_to_snapshot(_interaction_rect_for_object(object_data)),
			"label_rect": _rect_to_snapshot(_resolved_label_rect_for_object(object_data, object_rect)),
			"z_order": int(object_data.get("scenario_z_order", object_data.get("source_order", index))),
			"layout_authority_identity": str(object_data.get("scenario_layout_authority_identity", "")),
			"scenario_owned": _scene_object_is_scenario_owned(object_data),
			"actor_route_stage": _copy_dictionary(object_data.get("actor_route_stage", {})),
			"actor_route_position": _actor_route_position(object_data),
		}
		entries.append(entry)
	for a in range(entries.size()):
		var a_rect := _rect_from_dict((entries[a] as Dictionary).get("footprint", {}))
		for b in range(a + 1, entries.size()):
			var b_rect := _rect_from_dict((entries[b] as Dictionary).get("footprint", {}))
			if a_rect.intersects(b_rect):
				var intersection := a_rect.intersection(b_rect)
				var area := maxf(0.0, intersection.size.x) * maxf(0.0, intersection.size.y)
				if area > OBJECT_LAYOUT_MAX_OVERLAP_AREA:
					var overlap := {
						"a": str((entries[a] as Dictionary).get("id", "")),
						"b": str((entries[b] as Dictionary).get("id", "")),
						"area": area,
					}
					if bool((entries[a] as Dictionary).get("scenario_owned", false)) \
							or bool((entries[b] as Dictionary).get("scenario_owned", false)):
						allowed_overlaps.append(overlap)
					else:
						overlaps.append(overlap)
	return {
		"objects": entries,
		"overlap_count": overlaps.size(),
		"overlaps": overlaps,
		"allowed_overlap_count": allowed_overlaps.size(),
		"allowed_overlaps": allowed_overlaps,
		"gap": OBJECT_LAYOUT_GAP,
		"margin": OBJECT_LAYOUT_MARGIN,
		"small_screen_mode": small_screen_mode,
		"deterministic_z_order": true,
		"label_layout": object_label_layout_stats.duplicate(true),
	}


func _apply_draw_hints(object_data: Dictionary, object_type: String, index: int) -> Dictionary:
	match object_type:
		"game":
			object_data["prop"] = _production_game_prop(object_data)
		"travel":
			object_data["prop"] = "door" if index == 0 else "arrow"
		"event":
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = _props.fallback_event_prop(str(object_data.get("visual_key", "")), str(object_data.get("icon_key", "")), str(object_data.get("state", "")))
		"scenario_object":
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				var scenario_prop := _props.fallback_event_prop(str(object_data.get("visual_key", "")), str(object_data.get("icon_key", "")), str(object_data.get("state", "")))
				var icon_hint := str(object_data.get("icon_key", "")).strip_edges().to_lower()
				var authored_patron := icon_hint == "patron_talk" or icon_hint.begins_with("scenario_scene ")
				object_data["prop"] = "room_fixture" if scenario_prop == "patron_talk" and not authored_patron else scenario_prop
			var public_state := str(object_data.get("state", ""))
			var state_variant := _props.public_prop_state_variant(public_state)
			object_data["prop_state_variant"] = state_variant
			object_data["prop_state_pattern"] = state_variant.trim_prefix("public_")
			object_data["prop_state_label"] = _props.public_prop_state_label(public_state)
			var first_code := str(object_data["prop_state_pattern"]).unicode_at(0) if not str(object_data["prop_state_pattern"]).is_empty() else 48
			var first_nibble := first_code - 48 if first_code <= 57 else first_code - 87
			object_data["prop_state_color_index"] = first_nibble % 4
		"service":
			if str(object_data.get("surface", "")).strip_edges().is_empty():
				object_data["surface"] = "counter_case"
		"shopkeeper":
			object_data["surface"] = "counter_case"
		"lender":
			object_data["surface"] = "wire_cage"
		"home_tenure":
			object_data["surface"] = "counter"
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = "paper_note"
		"home_sleep":
			object_data["surface"] = "floor"
			object_data["prop"] = "bed"
		"home_console":
			object_data["surface"] = "floor"
			object_data["prop"] = "crt_console"
		"home_storage":
			object_data["surface"] = "floor"
		"home_container":
			object_data["surface"] = "floor"
			if apartment != null:
				var container := str(object_data.get("icon_key", ""))
				if container in ["bag", "backpack", "suitcase", "trunk"]:
					object_data["asset_path"] = ItemIconArt.ITEM_DIR + container + ".png"
		"meta_bag":
			object_data["surface"] = "floor"
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = "paper_bag"
		"meta_upgrade":
			object_data["surface"] = "wall"
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = "sign"
		"meta_trade_up":
			object_data["surface"] = "counter"
			if str(object_data.get("prop", "")).strip_edges().is_empty():
				object_data["prop"] = "workbench"
		"meta_pawn_counter":
			object_data["surface"] = "counter_case"
		"save", "load":
			object_data["surface"] = "counter"
		_:
			if not object_data.has("surface"):
				object_data["surface"] = "counter"
	var placement_class := str(object_data.get("placement_class", ""))
	if placement_class.is_empty():
		placement_class = EnvironmentPlacementScript.classify(object_data, object_type, str(object_data.get("id", "")), str(object_data.get("prop", object_data.get("icon_key", ""))))
	object_data["placement_class"] = placement_class
	object_data["shadow_kind"] = EnvironmentPlacementScript.shadow_kind(placement_class)
	return object_data


func _production_game_prop(object_data: Dictionary) -> String:
	var source_id := str(object_data.get("source_id", object_data.get("icon_key", ""))).strip_edges().to_lower()
	var family := str(object_data.get("visual_key", "")).strip_edges().to_lower()
	var authored := str(object_data.get("prop", "")).strip_edges().to_lower()
	if authored == "claw_machine" or family == "claw_machine" or source_id == "claw_machine":
		return "claw_machine"
	if source_id == "coin_pusher" or family == "coin_pusher":
		return "coin_pusher_room"
	if source_id == "scratch_tickets":
		return "scratch_ticket_room"
	if source_id == "craps":
		var visual: Dictionary = object_data.get("visual_state", {}) if typeof(object_data.get("visual_state", {})) == TYPE_DICTIONARY else {}
		if authored == "street_craps_circle" or str(visual.get("variant", "")) == "street_craps":
			return "street_craps_circle"
		return "craps_room"
	if source_id == "bar_dice":
		return "bar_dice_room"
	if source_id == "video_poker" or authored == "video_poker_machine":
		return "video_poker_machine"
	if source_id == "roulette" or family == "wheel" or authored == "roulette_table":
		return "roulette_table"
	if source_id in ["slot", "pull_tabs"] or family in ["slots", "novelty"]:
		return "machine"
	if not authored.is_empty():
		return authored
	if family == "dice":
		return "dice_table"
	return "card_table"


func _normalized_rect_from_record(record: Dictionary) -> Rect2:
	var layout_resolved := bool(record.get("scenario_layout_resolved", false)) or bool(record.get("fixed_slot_geometry", false))
	var rect := _rect_from_dict(record.get("normalized_rect", record.get("focus_rect", {})))
	if layout_resolved:
		# Use the sealed board coordinates.
		return rect
	var object_type := str(record.get("visual_type", record.get("object_type", "info")))
	var minimum_visual_size := _minimum_object_visual_size(object_type)
	var minimum_normalized_size := Vector2(
		minimum_visual_size.x / float(BOARD_SIZE.x),
		minimum_visual_size.y / float(BOARD_SIZE.y)
	)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		var focus_point := _vector2_from_dict(record.get("focus_point", {}), Vector2(0.5, 0.5))
		rect = Rect2(focus_point - Vector2(0.08, 0.14) * 0.5, Vector2(0.08, 0.14))
	return Rect2(
		Vector2(clampf(rect.position.x, 0.02, 0.96), clampf(rect.position.y, 0.04, 0.92)),
		Vector2(
			clampf(rect.size.x, minimum_normalized_size.x, 0.22),
			clampf(rect.size.y, minimum_normalized_size.y, 0.28)
		)
	)


func _minimum_object_visual_size(object_type: String) -> Vector2:
	if object_type == "meta_sal_shelf":
		return SAL_SHELF_VISUAL_MIN_SIZE
	return DEFAULT_OBJECT_VISUAL_MIN_SIZE


func _array_view(value: Variant) -> Array:
	if typeof(value) != TYPE_ARRAY:
		return []
	return value as Array


func _dictionary_view(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _copy_dictionary(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return (value as Dictionary).duplicate(true)


func _scene_object(object_id: String) -> Dictionary:
	if scene_objects_by_id_cache.has(object_id):
		var cached_value: Variant = scene_objects_by_id_cache.get(object_id, {})
		if typeof(cached_value) == TYPE_DICTIONARY:
			return cached_value as Dictionary
	for object_data in _active_scene_objects():
		if typeof(object_data) == TYPE_DICTIONARY and str((object_data as Dictionary).get("id", "")) == object_id:
			return object_data as Dictionary
	return {}


func _warm_object_info_layout_cache(object_data: Dictionary) -> void:
	var title := str(object_data.get("label", "")).strip_edges()
	var lines := _object_info_lines(object_data)
	if title.is_empty() and lines.is_empty():
		return
	var object_rect := _natural_model_rect_for_object(object_data)
	if object_rect.size.x <= 0.0 or object_rect.size.y <= 0.0:
		return
	_object_info_rect(object_rect, title, lines, str(object_data.get("type", "item")), object_data)


func _pit_boss_watch_snapshot() -> Dictionary:
	if not uses_foundation_snapshot:
		return {}
	var value: Variant = foundation_snapshot.get("pit_boss_watch", {})
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return value as Dictionary


func _grand_casino_living_floor_snapshot() -> Dictionary:
	if not uses_foundation_snapshot:
		return {}
	var value: Variant = foundation_snapshot.get("grand_casino_living_floor", {})
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


func _grand_casino_staffing_snapshot() -> Dictionary:
	if not uses_foundation_snapshot:
		return {}
	var value: Variant = foundation_snapshot.get("grand_casino_staffing", {})
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


func _selected_object_info_snapshot() -> Dictionary:
	var info := _selected_object_info()
	if info.is_empty():
		return {"visible": false}
	var object_data: Dictionary = info.get("object", {})
	var expanded := bool(info.get("expanded", false))
	var action_entries := _selected_info_action_entries_from_info(info)
	var action_button_rect := _selected_info_action_button_rect_from_entries(action_entries)
	var visual_rect := _animated_info_card_rect(info)
	return {
		"visible": true,
		"object_id": str(info.get("object_id", "")),
		"title": str(info.get("title", "")),
		"lines": JsonCoerceScript._copy_array(info.get("lines", [])),
		"expanded": expanded,
		"interaction_available": _object_info_is_actionable(object_data),
		"interaction_status": _object_info_interaction_status(object_data),
		"interaction_icon": "action" if _object_info_is_actionable(object_data) else "view_only",
		"rect": _rect_to_snapshot(info.get("rect", Rect2())),
		"visual_rect": _rect_to_snapshot(_object_info_reveal_transform(info, visual_rect) * visual_rect),
		"animating": info_card_animating,
		"object_rect": _rect_to_snapshot(info.get("object_rect", Rect2())),
		"visible_board_rect": _rect_to_snapshot(_visible_board_rect()),
		"max_line_chars": maxi(OBJECT_INFO_MAX_CHARS, OBJECT_INFO_DESCRIPTION_MAX_CHARS),
		"action_available": _selected_info_has_action_button(object_data),
		"action_label": _selected_info_action_label(object_data),
		"action_button_rect": _rect_to_snapshot(action_button_rect),
		"actions": _selected_info_action_snapshot_list(action_entries),
		"attribute_badges": JsonCoerceScript._copy_array(object_data.get("attribute_badges", [])) if expanded else [],
		"badge_hit_entries": _selected_info_badge_snapshot_list(_selected_info_badge_entries_for_rect(object_data, visual_rect, visual_rect.position.y + OBJECT_INFO_BODY_Y)) if expanded else [],
		"body_text_start_y": _selected_info_body_text_start_y(object_data, visual_rect, expanded),
	}


func _selected_object_info() -> Dictionary:
	var object_id := selected_object_id
	if object_id.is_empty():
		return {}
	var object_data := _scene_object(object_id)
	if object_data.is_empty() or not _scene_object_cues_visible(object_data):
		return {}
	var title := str(object_data.get("label", "")).strip_edges()
	var expanded := true
	var lines := _object_info_lines(object_data)
	if title.is_empty() and lines.is_empty():
		return {}
	var object_rect := _natural_model_rect_for_object(object_data)
	return {
		"object": object_data,
		"object_id": object_id,
		"title": title,
		"lines": lines,
		"expanded": expanded,
		"rect": _object_info_rect(object_rect, title, lines, str(object_data.get("type", "item")), object_data, expanded),
		"object_rect": object_rect,
	}


func _room_marker_kind(object_data: Dictionary) -> String:
	if object_data.is_empty() or not bool(object_data.get("visible", true)) or bool(object_data.get("person_transit_active", false)):
		return ""
	if _object_info_is_actionable(object_data):
		return "action"
	for field in ["description", "short_description", "identity_summary", "status_summary", "disabled_reason", "action_summary"]:
		if not str(object_data.get(field, "")).strip_edges().is_empty():
			return "readable"
	return ""


func _object_info_is_actionable(object_data: Dictionary) -> bool:
	if object_data.has("guide_action"):
		return not str(object_data.guide_action).is_empty()
	return not str(_room_guide(object_data).hint).is_empty()


func _room_guide(object_data: Dictionary) -> Dictionary:
	var guide := {"hint": "", "priority": 0, "opportunity_hint": "", "key": ""}
	var priorities: Dictionary = foundation_snapshot.get("room_opportunities", {})
	if object_data.is_empty() or not bool(object_data.get("interactive", true)):
		return guide
	var host_enabled := bool(object_data.get("enabled", true)) and not bool(object_data.get("disabled", false))
	var verbs: Dictionary = {}
	for field in ["available_actions", "inline_actions", "scenario_sequence_actions"]:
		for value in _array_view(object_data.get(field, [])):
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var action := value as Dictionary
			if not host_enabled or not _selected_info_action_is_visible(action) or not bool(action.get("enabled", true)) or bool(action.get("disabled", false)):
				continue
			var id := str(action.get("emit_object_id", action.get("id", "")))
			if not id.is_empty():
				verbs[id] = str(action.get("label", "")).strip_edges()
				_consider_room_opportunity(guide, object_data, action, priorities, verbs[id])
	for value in _array_view(object_data.get("attached_room_actions", [])):
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var descriptor := value as Dictionary
		var key := str(descriptor.get("key", ""))
		var action: Dictionary = descriptor.get("action", {})
		if key.is_empty():
			continue
		var id := "room_action:%s:%s" % [str(object_data.get("id", "")).uri_encode(), key.uri_encode()]
		if bool(descriptor.get("enabled", false)) and _selected_info_action_is_visible(action):
			verbs[id] = str(descriptor.get("label", "")).strip_edges()
			_consider_room_opportunity(guide, descriptor.get("record", {}), action, priorities, verbs[id])
		else:
			verbs.erase(id)
	if not verbs.is_empty():
		var labels: PackedStringArray = []
		for value in verbs.values():
			var label := str(value).strip_edges().trim_prefix("Double-click to ")
			if label.is_empty():
				continue
			label = "Pick up" if label.nocasecmp_to("Pickup") == 0 else label.left(1).to_upper() + label.substr(1)
			if not labels.has(label):
				labels.append(label)
		if labels.is_empty():
			guide.hint = _selected_info_action_label(object_data)
		elif labels.size() == 1:
			guide.hint = labels[0]
		else:
			guide.hint = "%s / %s" % [labels[0], labels[1]] if labels.size() == 2 else "%s + more" % labels[0]
		return guide
	if host_enabled and _array_view(object_data.get("available_actions", [])).is_empty() and _array_view(object_data.get("inline_actions", [])).is_empty() and _array_view(object_data.get("scenario_sequence_actions", [])).is_empty():
		if not str(object_data.get("confirm_action_id", "")).is_empty() or not object_data.has("available_actions"):
			guide.hint = _selected_info_action_label(object_data)
			_consider_room_opportunity(guide, object_data, {"id": object_data.get("confirm_action_id", "")}, priorities, guide.hint)
	return guide


func _consider_room_opportunity(guide: Dictionary, record: Dictionary, action: Dictionary, priorities: Dictionary, label: String) -> void:
	var rank := RoomOpportunities.action_priority(record, action, priorities)
	if rank < 0 and int(guide.priority) == 0:
		guide.priority = rank
	if rank > 0 and rank > int(guide.priority):
		guide.priority = rank
		var id := str(record.get("object_id", record.get("id", "")))
		guide.key = "game:" + str(record.get("source_id", "")) if str(action.get("id", "")) == "enter_game" else id
		var verb := label.trim_prefix("Double-click to ").strip_edges()
		guide.opportunity_hint = verb.left(1).to_upper() + verb.substr(1)
		if id == "travel:leave" and action.get("id") == "open_map" and priorities.has("map_destination"):
			guide.opportunity_hint = str(priorities.map_destination)


func _object_info_interaction_status(object_data: Dictionary) -> String:
	return "Interactive" if _object_info_is_actionable(object_data) else "View only"


func _object_info_lines(object_data: Dictionary) -> Array:
	var lines: Array = []
	var object_type := str(object_data.get("type", "info"))
	var max_chars := _object_info_line_chars(object_type)
	var reason := str(object_data.get("disabled_reason", "")).strip_edges()
	if not reason.is_empty() and not _object_info_is_actionable(object_data):
		_append_wrapped_info_lines(lines, reason, max_chars, 2)
	var identity := str(object_data.get("identity_summary", "")).strip_edges()
	if not identity.is_empty():
		_append_wrapped_info_lines(lines, identity, max_chars, 1)
	var description := str(object_data.get("description", "")).strip_edges()
	if description.is_empty():
		description = _fallback_object_description(object_data)
	if not description.is_empty():
		_append_wrapped_info_lines(lines, description, max_chars, 2)
	var status := str(object_data.get("status_summary", "")).strip_edges()
	if not status.is_empty():
		_append_wrapped_info_lines(lines, status, max_chars, 1)
	var cost := str(object_data.get("cost_summary", "")).strip_edges()
	if not cost.is_empty():
		_append_wrapped_info_lines(lines, cost, max_chars, 1)
	var addition_count := maxi(0, int(object_data.get("addition_count", 0)))
	if addition_count > 0:
		_append_wrapped_info_lines(lines, "+%d addition%s" % [addition_count, "" if addition_count == 1 else "s"], max_chars, 1)
	var classification := str(object_data.get("classification_summary", "")).strip_edges()
	if not classification.is_empty():
		_append_wrapped_info_lines(lines, "Discovery: %s" % classification.capitalize(), max_chars, 1)
	var risk := str(object_data.get("risk_summary", "")).strip_edges()
	if not risk.is_empty():
		_append_wrapped_info_lines(lines, "Risk: %s" % risk if not risk.begins_with("Risk:") else risk, max_chars, 3 if object_type == "game" else 1)
	var action := str(object_data.get("action_summary", "")).strip_edges()
	if str(object_data.get("interaction_type", object_type)) == "event" and action == description:
		action = ""
	if _object_info_is_actionable(object_data) and not action.is_empty():
		_append_wrapped_info_lines(lines, action, max_chars, 1)
	var capped: Array = []
	for index in range(mini(lines.size(), OBJECT_INFO_MAX_LINES)):
		capped.append(lines[index])
	return capped


func _fallback_object_description(object_data: Dictionary) -> String:
	match str(object_data.get("type", "info")):
		"game":
			return "A playable table or machine."
		"event":
			return "Something is happening here."
		"item":
			return "Useful gear or a quick edge."
		"drink":
			return "A drink service."
		"travel":
			return "A route to another place."
		"service":
			return "A service counter."
		"shopkeeper":
			return "A merchant watching the counter."
		"lender":
			return "Fast cash with strings attached."
		"character":
			return "Someone waiting to talk."
		_:
			return str(object_data.get("action_summary", "")).strip_edges()


func _player_facing_object_type(object_type: String) -> String:
	match object_type:
		"game":
			return "Game"
		"event":
			return "Event"
		"item":
			return "Item"
		"drink":
			return "Drink"
		"travel":
			return "Travel"
		"service":
			return "Service"
		"shopkeeper":
			return "Shopkeeper"
		"lender":
			return "Lender"
		"character":
			return "Character"
		"home_tenure":
			return "Home"
		"home_sleep":
			return "Rest"
		"home_console":
			return "Practice"
		"home_storage":
			return "Storage"
		"home_container":
			return "Container"
		"meta_bag":
			return "Bag"
		"meta_upgrade":
			return "Upgrade"
		"meta_trade_up":
			return "Trade-Up"
		"meta_pawn_counter":
			return "Pawn"
		_:
			return "Info"


func _fit_info_line(text: String, max_chars: int = OBJECT_INFO_MAX_CHARS) -> String:
	var one_line := _compact_info_text(text)
	while one_line.find("  ") != -1:
		one_line = one_line.replace("  ", " ")
	if one_line.length() <= max_chars:
		return one_line
	return one_line.left(max_chars).strip_edges()


func _append_wrapped_info_lines(lines: Array, text: String, max_chars: int, max_lines: int) -> void:
	var limit := mini(max_lines, OBJECT_INFO_MAX_LINES - lines.size())
	if limit <= 0:
		return
	var key := "%d:%d:%s" % [max_chars, limit, text]
	if not _wrapped_info_line_cache.has(key):
		if _wrapped_info_line_cache.size() >= 256:
			_wrapped_info_line_cache.clear()
		_wrapped_info_line_cache[key] = _wrap_info_lines(text, max_chars, limit)
	lines.append_array(_wrapped_info_line_cache[key])


func _wrap_info_lines(text: String, max_chars: int, max_lines: int) -> Array[String]:
	var lines: Array[String] = []
	var compact := _compact_info_text(text)
	while compact.find("  ") != -1:
		compact = compact.replace("  ", " ")
	var current := ""
	for word in compact.split(" ", false):
		var candidate := word if current.is_empty() else "%s %s" % [current, word]
		if candidate.length() <= max_chars or current.is_empty():
			current = _fit_info_line(candidate, max_chars)
			continue
		lines.append(current)
		if lines.size() == max_lines:
			return lines
		current = _fit_info_line(word, max_chars)
	if not current.is_empty():
		lines.append(current)
	return lines


func _object_info_line_chars(object_type: String) -> int:
	match object_type:
		"item", "drink":
			return OBJECT_INFO_ITEM_MAX_CHARS
	return OBJECT_INFO_MAX_CHARS


func _fit_draw_text(text: String, font: Font, font_size: int, max_width: float) -> String:
	var compact := text.replace("\n", " ").replace("\t", " ").strip_edges()
	while compact.find("  ") != -1:
		compact = compact.replace("  ", " ")
	var cache_key := _fit_draw_text_cache_key(compact, font, font_size, max_width)
	if fit_draw_text_cache.has(cache_key):
		return str(fit_draw_text_cache.get(cache_key, compact))
	var fitted := compact
	if font != null and not compact.is_empty() and _draw_text_width(compact, font, font_size) > max_width:
		fitted = ""
		var ellipsis := "…"
		var ellipsis_width := _draw_text_width(ellipsis, font, font_size)
		var available := compact.length()
		while available > 0:
			var candidate := compact.left(available).strip_edges().trim_suffix(".")
			if _draw_text_width(candidate, font, font_size) + ellipsis_width <= max_width:
				fitted = candidate + ellipsis
				break
			available -= 1
		if fitted.is_empty() and ellipsis_width <= max_width:
			fitted = ellipsis
	_store_fit_draw_text(cache_key, fitted)
	return fitted


func _fit_draw_text_cache_key(text: String, font: Font, font_size: int, max_width: float) -> String:
	var font_id := 0
	if font != null:
		font_id = int(font.get_instance_id())
	return "%d|%d|%.1f|%s" % [font_id, font_size, max_width, text]


func _store_fit_draw_text(cache_key: String, value: String) -> void:
	if fit_draw_text_cache.size() > 1024:
		fit_draw_text_cache.clear()
	fit_draw_text_cache[cache_key] = value


func _selected_info_has_action_button(object_data: Dictionary) -> bool:
	if not _selected_info_inline_actions(object_data).is_empty():
		return true
	return _selected_info_has_single_action_button(object_data)


func _selected_info_has_single_action_button(object_data: Dictionary) -> bool:
	if selected_object_id.is_empty() or object_data.is_empty():
		return false
	if str(object_data.get("id", "")) != selected_object_id:
		return false
	var authored_actions := _array_view(object_data.get("available_actions", []))
	var visible_actions := _selected_info_available_actions(object_data)
	if not authored_actions.is_empty() and visible_actions.is_empty():
		return false
	if not str(object_data.get("confirm_action_id", "")).strip_edges().is_empty():
		return true
	return not visible_actions.is_empty()


func _selected_info_action_is_visible(action_data: Dictionary) -> bool:
	return bool(action_data.get("visible", true)) \
		and bool(action_data.get("presentation_visible", true)) \
		and not bool(action_data.get("hidden", false)) \
		and not bool(action_data.get("hidden_only", false))


func _selected_info_available_actions(object_data: Dictionary) -> Array:
	var result: Array = []
	for action_value in _array_view(object_data.get("available_actions", [])):
		if typeof(action_value) != TYPE_DICTIONARY:
			continue
		var action_data: Dictionary = action_value
		if _selected_info_action_is_visible(action_data):
			result.append(action_data)
	return result


func _selected_info_inline_actions(object_data: Dictionary) -> Array:
	if selected_object_id.is_empty() or object_data.is_empty():
		return []
	if str(object_data.get("id", "")) != selected_object_id:
		return []
	var actions := _array_view(object_data.get("inline_actions", [])).duplicate()
	var has_attached_service := false
	for descriptor_value in _array_view(object_data.get("attached_room_actions", [])):
		var descriptor := descriptor_value as Dictionary
		var record: Dictionary = descriptor.get("record", {})
		var action: Dictionary = descriptor.get("action", {})
		var is_service := str(record.get("object_type", "")) == "service" and str(action.get("id", "")) == "use_service_hook"
		var is_redemption := str(action.get("id", "")) in ["redeem_pull_tab_winners", "redeem_scratch_winners"]
		if not (is_service or is_redemption) or not _selected_info_action_is_visible(action):
			continue
		var key := str(descriptor.get("key", ""))
		if key.is_empty():
			continue
		has_attached_service = true
		var detail := str(record.get("action_summary", ""))
		if is_service:
			var service_details: Array[String] = []
			for field in ["cost_summary", "effect_summary", "status_summary"]:
				var value := str(record.get(field, "")).strip_edges()
				if not value.is_empty():
					service_details.append(value)
			if not bool(descriptor.get("enabled", false)):
				var reason := str(descriptor.get("disabled_reason", "")).strip_edges()
				if not reason.is_empty():
					service_details.append(reason)
			detail = "\n".join(service_details)
		actions.append({
			"label": str(record.get("label", descriptor.get("label", "Use"))) if is_service else str(descriptor.get("label", "Cash In Tickets")),
			"enabled": bool(descriptor.get("enabled", false)),
			"disabled": not bool(descriptor.get("enabled", false)),
			"host_independent_service": true,
			"text": detail,
			"emit_object_id": "room_action:%s:%s" % [str(object_data.get("id", "")).uri_encode(), key.uri_encode()],
		})
	if has_attached_service:
		var own_actions := _selected_info_available_actions(object_data)
		if not own_actions.is_empty():
			actions.append({"label": str((own_actions[0] as Dictionary).get("label", "Talk")), "emit_object_id": str(object_data.get("id", "")), "enabled": bool(object_data.get("enabled", true))})
	var result: Array = []
	for action in actions:
		if typeof(action) != TYPE_DICTIONARY:
			continue
		var action_data: Dictionary = action
		if not _selected_info_action_is_visible(action_data):
			continue
		var label := str(action_data.get("label", "")).strip_edges()
		var emit_object_id := str(action_data.get("emit_object_id", action_data.get("id", ""))).strip_edges()
		if label.is_empty() or emit_object_id.is_empty():
			continue
		result.append(action_data)
		if result.size() >= OBJECT_INFO_INLINE_ACTION_MAX:
			break
	return result


func _selected_info_action_area_height(object_data: Dictionary, content_width: float = OBJECT_INFO_WIDTH - OBJECT_INFO_PADDING_X * 2.0) -> float:
	var inline_actions := _selected_info_inline_actions(object_data)
	if not inline_actions.is_empty():
		var height := 0.0
		for action_value in inline_actions:
			if typeof(action_value) != TYPE_DICTIONARY:
				continue
			if height > 0.0:
				height += OBJECT_INFO_INLINE_ACTION_GAP
			height += _selected_info_inline_action_height()
			height += _selected_info_inline_action_detail_height(action_value as Dictionary, content_width)
		return height
	if _selected_info_has_single_action_button(object_data):
		return _selected_info_action_height()
	return 0.0


func _selected_info_inline_action_detail_height(action_data: Dictionary, content_width: float) -> float:
	var detail := _selected_info_inline_action_detail(action_data)
	if detail.is_empty() or content_width <= 0.0:
		return 0.0
	var font := get_theme_default_font()
	if font == null:
		var approximate_chars_per_line := maxi(1, int(floor(content_width / 4.7)))
		return float(clampi(int(ceil(float(detail.length()) / float(approximate_chars_per_line))), 1, OBJECT_INFO_INLINE_ACTION_DETAIL_MAX_LINES)) * OBJECT_INFO_INLINE_ACTION_DETAIL_LINE_HEIGHT
	var measured := font.get_multiline_string_size(detail, HORIZONTAL_ALIGNMENT_CENTER, content_width, 8, OBJECT_INFO_INLINE_ACTION_DETAIL_MAX_LINES, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	return maxf(OBJECT_INFO_INLINE_ACTION_DETAIL_HEIGHT, ceilf(measured.y))


func _selected_info_action_height() -> float:
	return SmallScreenPolicyScript.ENVIRONMENT_ACTION_HEIGHT if small_screen_mode else OBJECT_INFO_ACTION_HEIGHT


func _selected_info_inline_action_height() -> float:
	return SmallScreenPolicyScript.ENVIRONMENT_INLINE_ACTION_HEIGHT if small_screen_mode else OBJECT_INFO_INLINE_ACTION_HEIGHT


func _selected_info_action_label(object_data: Dictionary) -> String:
	if object_data.is_empty():
		return ""
	var inline_actions := _selected_info_inline_actions(object_data)
	if not inline_actions.is_empty() and typeof(inline_actions[0]) == TYPE_DICTIONARY:
		return str((inline_actions[0] as Dictionary).get("label", "")).strip_edges().capitalize()
	var action_id := str(object_data.get("confirm_action_id", "")).strip_edges()
	var actions := _selected_info_available_actions(object_data)
	var label := ""
	if not actions.is_empty() and typeof(actions[0]) == TYPE_DICTIONARY:
		label = str((actions[0] as Dictionary).get("label", "")).strip_edges()
		if action_id.is_empty():
			action_id = str((actions[0] as Dictionary).get("id", "")).strip_edges()
	if label.begins_with("Double-click to "):
		label = label.replace("Double-click to ", "")
	if label == "Double-click this machine to enter":
		label = "Enter"
	match action_id:
		"enter_game":
			label = "Enter"
		"buy_item":
			var action_summary := str(object_data.get("action_summary", "")).strip_edges().to_lower()
			label = "Pick up" if label.to_lower().contains("pickup") or action_summary.contains("pickup") else "Buy"
		"talk_shopkeeper":
			label = "Talk"
		"confirm_travel", "select_travel":
			label = "Travel"
	if label.is_empty():
		match str(object_data.get("type", "info")):
			"game":
				label = "Enter"
			"event":
				label = "Respond"
			"item":
				label = "Buy"
			"travel":
				label = "Travel"
			"shopkeeper":
				label = "Talk"
			"service", "lender", "drink":
				label = "Use"
			_:
				label = "Select"
	return label.capitalize()


func _selected_info_single_action_enabled(object_data: Dictionary) -> bool:
	if object_data.is_empty() or bool(object_data.get("disabled", false)) or not bool(object_data.get("enabled", true)):
		return false
	var actions := _array_view(object_data.get("available_actions", []))
	if not actions.is_empty() and typeof(actions[0]) == TYPE_DICTIONARY:
		var action := actions[0] as Dictionary
		return bool(action.get("enabled", true)) and not bool(action.get("disabled", false))
	return not str(object_data.get("confirm_action_id", "")).strip_edges().is_empty()


func _selected_info_action_button_rect() -> Rect2:
	var info := _selected_object_info()
	if info.is_empty():
		return Rect2()
	return _selected_info_action_button_rect_from_entries(_selected_info_action_entries_for_rect(info, _animated_info_card_rect(info)))


func _selected_info_action_button_rect_from_entries(entries: Array) -> Rect2:
	if entries.is_empty() or typeof(entries[0]) != TYPE_DICTIONARY:
		return Rect2()
	var entry: Dictionary = entries[0]
	return entry.get("button_rect", Rect2())


func _selected_info_action_entries_from_info(info: Dictionary) -> Array:
	if info.is_empty():
		return []
	var rect_value: Variant = info.get("rect", Rect2())
	var card: Rect2 = rect_value if typeof(rect_value) == TYPE_RECT2 else Rect2()
	return _selected_info_action_entries_for_rect(info, card)


func _selected_info_action_entries_for_rect(info: Dictionary, card: Rect2) -> Array:
	if info.is_empty():
		return []
	var object_data: Dictionary = info.get("object", {})
	if not _selected_info_has_action_button(object_data):
		return []
	if card.size.x <= 0.0 or card.size.y <= 0.0:
		return []
	var width := card.size.x - OBJECT_INFO_PADDING_X * 2.0
	if width <= 0.0:
		return []
	var left := card.position.x + OBJECT_INFO_PADDING_X
	var entries: Array = []
	var inline_actions := _selected_info_inline_actions(object_data)
	if not inline_actions.is_empty():
		var area_height := _selected_info_action_area_height(object_data, width)
		var y := card.end.y - OBJECT_INFO_BOTTOM_PADDING - area_height
		for action in inline_actions:
			if typeof(action) != TYPE_DICTIONARY:
				continue
			var action_data: Dictionary = action
			var button_height := _selected_info_inline_action_height()
			var button_rect := Rect2(Vector2(left, y), Vector2(width, button_height))
			var detail := _selected_info_inline_action_detail(action_data)
			var detail_height := _selected_info_inline_action_detail_height(action_data, width)
			var detail_rect := Rect2(Vector2(left, button_rect.end.y), Vector2(width, detail_height))
			entries.append({
				"inline": true,
				"label": str(action_data.get("label", "")),
				"detail": detail,
				"emit_object_id": str(action_data.get("emit_object_id", action_data.get("id", ""))),
				"button_rect": button_rect,
				"detail_rect": detail_rect,
				"selected": entries.size() == selected_info_action_index,
				"input_action": str(action_data.get("input_action", "")),
				"enabled": (bool(action_data.get("host_independent_service", false))
					or not bool(object_data.get("disabled", false)) and bool(object_data.get("enabled", true)))
					and not bool(action_data.get("disabled", false))
					and bool(action_data.get("enabled", true)),
			})
			y += button_height + detail_height + OBJECT_INFO_INLINE_ACTION_GAP
		return entries
	if _selected_info_has_single_action_button(object_data):
		var action_height := _selected_info_action_height()
		var available_actions := _selected_info_available_actions(object_data)
		var first_action: Dictionary = {}
		if not available_actions.is_empty() and typeof(available_actions[0]) == TYPE_DICTIONARY:
			first_action = available_actions[0]
		var single_enabled := _selected_info_single_action_enabled(object_data) \
			and not bool(object_data.get("disabled", false)) \
			and bool(object_data.get("enabled", true)) \
			and not bool(first_action.get("disabled", false)) \
			and bool(first_action.get("enabled", true)) \
			and not str(object_data.get("confirm_action_id", "")).strip_edges().is_empty()
		entries.append({
			"inline": false,
			"label": _selected_info_action_label(object_data),
			"detail": "",
			"emit_object_id": "",
			"button_rect": Rect2(
				card.position + Vector2(OBJECT_INFO_PADDING_X, card.size.y - OBJECT_INFO_BOTTOM_PADDING - action_height),
				Vector2(width, action_height)
			),
			"detail_rect": Rect2(),
			"selected": false,
			"enabled": single_enabled,
		})
	return entries


func _selected_info_inline_action_detail(action_data: Dictionary) -> String:
	return str(action_data.get("text", "")).strip_edges()


func _selected_info_action_snapshot_list(entries: Array) -> Array:
	var snapshots: Array = []
	for entry in entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var action_entry: Dictionary = entry
		snapshots.append({
			"label": str(action_entry.get("label", "")),
			"detail": str(action_entry.get("detail", "")),
			"emit_object_id": str(action_entry.get("emit_object_id", "")),
			"button_rect": _rect_to_snapshot(action_entry.get("button_rect", Rect2())),
			"detail_rect": _rect_to_snapshot(action_entry.get("detail_rect", Rect2())),
			"inline": bool(action_entry.get("inline", false)),
			"selected": bool(action_entry.get("selected", false)),
			"enabled": bool(action_entry.get("enabled", false)),
		})
	return snapshots


func _selected_info_badge_entries_for_rect(object_data: Dictionary, card: Rect2, y: float) -> Array:
	var badges := _array_view(object_data.get("attribute_badges", []))
	if badges.is_empty() or card.size.x <= 0.0:
		return []
	return AttributeBadgeRowScript.canvas_hit_entries(
		badges,
		Vector2(card.position.x + OBJECT_INFO_PADDING_X, y - OBJECT_INFO_BADGE_RAISE),
		card.size.x - OBJECT_INFO_PADDING_X * 2.0,
		16
	)


func _selected_info_badge_snapshot_list(entries: Array) -> Array:
	var snapshots: Array = []
	for entry_value in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		snapshots.append({
			"rect": _rect_to_snapshot(entry.get("rect", Rect2())),
			"tooltip": str(entry.get("tooltip", "")),
		})
	return snapshots


func _selected_info_body_text_start_y(object_data: Dictionary, card: Rect2, include_badges: bool = true) -> float:
	var y := card.position.y + OBJECT_INFO_BODY_Y
	if include_badges and not _array_view(object_data.get("attribute_badges", [])).is_empty():
		var entries := _selected_info_badge_entries_for_rect(object_data, card, y)
		if not entries.is_empty() and typeof(entries[0]) == TYPE_DICTIONARY:
			var first_entry: Dictionary = entries[0]
			var rect: Rect2 = first_entry.get("rect", Rect2())
			y += rect.size.y + 4.0
	return y


func _selected_info_action_entry_at_local_position(local_position: Vector2) -> Dictionary:
	var info := _selected_object_info()
	if info.is_empty():
		return {}
	var visual_info := info.duplicate(false)
	visual_info["rect"] = _animated_info_card_rect(info)
	var card: Rect2 = visual_info["rect"]
	var board_position := _object_info_reveal_transform(info, card).affine_inverse() * _local_to_board_position(local_position)
	for entry in _selected_info_action_entries_from_info(visual_info):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var action_entry: Dictionary = entry
		var button_rect: Rect2 = action_entry.get("button_rect", Rect2())
		if button_rect.has_point(board_position):
			return action_entry
	return {}


func _selected_info_action_button_at_local_position(local_position: Vector2) -> bool:
	return not _selected_info_action_entry_at_local_position(local_position).is_empty()


func _selected_info_badge_tooltip_at_local_position(local_position: Vector2) -> String:
	if selected_info_badge_hit_entries.is_empty():
		return ""
	var board_position := _local_to_board_position(local_position)
	for entry_value in selected_info_badge_hit_entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var rect: Rect2 = entry.get("rect", Rect2())
		if rect.has_point(board_position):
			return str(entry.get("tooltip", "")).strip_edges()
	return ""


func _activate_selected_info_action_at_local_position(local_position: Vector2) -> bool:
	var action_entry := _selected_info_action_entry_at_local_position(local_position)
	if action_entry.is_empty() or not bool(action_entry.get("enabled", false)):
		return false
	var info := _selected_object_info()
	var object_id := str(info.get("object_id", selected_object_id))
	if object_id.is_empty():
		return false
	set_selected_object(object_id)
	object_focused.emit(object_id)
	var emit_object_id := str(action_entry.get("emit_object_id", "")).strip_edges()
	object_activated.emit(emit_object_id if not emit_object_id.is_empty() else object_id)
	return true


func _activate_selected_info_action_by_index() -> bool:
	var entries := _selected_info_action_entries_from_info(_selected_object_info())
	if entries.is_empty():
		return false
	selected_info_action_index = clampi(selected_info_action_index, 0, entries.size() - 1)
	return _activate_selected_info_action_entry(entries[selected_info_action_index])


func _activate_selected_info_action_for_authored_input(event: InputEvent) -> bool:
	var entries := _selected_info_action_entries_from_info(_selected_object_info())
	for index in range(entries.size()):
		var entry := _copy_dictionary(entries[index])
		var input_action := str(entry.get("input_action", "")).strip_edges()
		if input_action.is_empty() or not InputMap.has_action(input_action):
			continue
		if event.is_action_pressed(input_action):
			selected_info_action_index = index
			return _activate_selected_info_action_entry(entry)
	return false


func _activate_selected_info_action_entry(action_entry: Dictionary) -> bool:
	if action_entry.is_empty() or not bool(action_entry.get("enabled", false)):
		return false
	var info := _selected_object_info()
	var object_id := str(info.get("object_id", selected_object_id))
	if object_id.is_empty():
		return false
	set_selected_object(object_id)
	object_focused.emit(object_id)
	var emit_object_id := str(action_entry.get("emit_object_id", "")).strip_edges()
	object_activated.emit(emit_object_id if not emit_object_id.is_empty() else object_id)
	return true


func keyboard_reachable_object_ids() -> Array:
	var ids: Array = []
	var candidates: Array = []
	for object_value in _active_scene_objects():
		var object_data := _copy_dictionary(object_value)
		if not _room_marker_kind(object_data).is_empty():
			candidates.append(object_data)
	candidates.sort_custom(Callable(PixelSceneCanvas, "_sort_keyboard_objects"))
	for candidate_value in candidates:
		ids.append(str((candidate_value as Dictionary).get("id", "")))
	return ids


static func _sort_keyboard_objects(a: Dictionary, b: Dictionary) -> bool:
	var af := maxi(0, int(a.get("focus_order", 0)))
	var bf := maxi(0, int(b.get("focus_order", 0)))
	return str(a.get("id", "")) < str(b.get("id", "")) if af == bf else af < bf


func _cycle_interactive_object(direction: int) -> bool:
	var ids := keyboard_reachable_object_ids()
	if ids.is_empty():
		return false
	var current_index := ids.find(selected_object_id)
	if current_index < 0:
		current_index = 0 if direction >= 0 else ids.size() - 1
	else:
		current_index = posmod(current_index + (-1 if direction < 0 else 1), ids.size())
	var object_id := str(ids[current_index])
	set_selected_object(object_id)
	object_focused.emit(object_id)
	return true


func _compact_info_text(text: String) -> String:
	if compact_info_text_cache.has(text):
		return compact_info_text_cache[text]
	var compact := text.replace("\n", " ").replace("\t", " ").strip_edges()
	for phrase: String in INFO_PHRASE_REPLACEMENTS:
		compact = compact.replace(phrase, INFO_PHRASE_REPLACEMENTS[phrase])
	compact = INFO_TEXT_REPLACEMENTS.get(compact, compact)
	if compact_info_text_cache.size() >= INFO_TEXT_CACHE_LIMIT:
		compact_info_text_cache.erase(compact_info_text_cache.keys()[0])
	compact_info_text_cache[text] = compact
	return compact


func _object_info_rect(object_rect: Rect2, title: String, lines: Array, object_type: String, object_data: Dictionary = {}, include_details: bool = true) -> Rect2:
	var visible_rect := _visible_board_rect().grow(-OBJECT_LAYOUT_MARGIN)
	if visible_rect.size.x <= 0.0 or visible_rect.size.y <= 0.0:
		visible_rect = Rect2(Vector2(OBJECT_LAYOUT_MARGIN, OBJECT_LAYOUT_MARGIN), room_board_size - Vector2(OBJECT_LAYOUT_MARGIN * 2.0, OBJECT_LAYOUT_MARGIN * 2.0))
	var card_size := _object_info_size(title, lines, object_type, visible_rect, object_data, include_details)
	return _object_info_rect_for_visible(object_rect, card_size, visible_rect)


func _object_info_rect_for_visible(object_rect: Rect2, card_size: Vector2, visible_rect: Rect2) -> Rect2:
	var candidates := _object_info_candidate_rects(object_rect, card_size, visible_rect)
	var exclusion_rect := object_rect.grow(OBJECT_INFO_GAP)
	var best_rect := Rect2(visible_rect.position, card_size)
	var best_score := INF
	for index in range(candidates.size()):
		var candidate: Rect2 = candidates[index]
		var overlap_area := _rect_overlap_area(candidate, exclusion_rect)
		var center_delta := candidate.get_center().distance_squared_to(object_rect.get_center()) * 0.001
		var score := overlap_area * 1000000.0 + center_delta + float(index) * 0.01
		if score < best_score:
			best_score = score
			best_rect = candidate
		if overlap_area <= 0.01:
			return candidate
	return best_rect


func _object_info_candidate_rects(object_rect: Rect2, card_size: Vector2, visible_rect: Rect2) -> Array:
	var center_y := object_rect.position.y + object_rect.size.y * 0.5 - card_size.y * 0.5
	var center_x := object_rect.position.x + object_rect.size.x * 0.5 - card_size.x * 0.5
	var right_x := object_rect.end.x + OBJECT_INFO_GAP
	var left_x := object_rect.position.x - OBJECT_INFO_GAP - card_size.x
	var above_y := object_rect.position.y - OBJECT_INFO_GAP - card_size.y
	var below_y := object_rect.end.y + OBJECT_INFO_GAP
	var raw_positions := [
		Vector2(right_x, center_y),
		Vector2(left_x, center_y),
		Vector2(center_x, above_y),
		Vector2(center_x, below_y),
		Vector2(right_x, visible_rect.position.y),
		Vector2(right_x, visible_rect.end.y - card_size.y),
		Vector2(left_x, visible_rect.position.y),
		Vector2(left_x, visible_rect.end.y - card_size.y),
		Vector2(visible_rect.position.x, above_y),
		Vector2(visible_rect.end.x - card_size.x, above_y),
		Vector2(visible_rect.position.x, below_y),
		Vector2(visible_rect.end.x - card_size.x, below_y),
	]
	var candidates: Array = []
	for position in raw_positions:
		_append_unique_info_rect(candidates, _clamp_rect_to_visible(Rect2(position, card_size), visible_rect))
	if candidates.is_empty():
		candidates.append(Rect2(visible_rect.position, card_size))
	return candidates


func _append_unique_info_rect(candidates: Array, rect: Rect2) -> void:
	for existing in candidates:
		if typeof(existing) == TYPE_RECT2 and (existing as Rect2).position.distance_squared_to(rect.position) < 0.01:
			return
	candidates.append(rect)


func _object_info_size(title: String, lines: Array, object_type: String, visible_rect: Rect2, object_data: Dictionary = {}, include_details: bool = true) -> Vector2:
	var max_width := minf(_object_info_width(object_type), visible_rect.size.x)
	var min_width := minf(OBJECT_INFO_MIN_WIDTH, max_width)
	var font := get_theme_default_font()
	var type_text := _player_facing_object_type(object_type)
	var title_text := title.strip_edges()
	if title_text.is_empty():
		title_text = type_text
	var content_width := _object_info_header_width(title_text, type_text, font)
	for line in lines:
		content_width = maxf(content_width, _draw_text_width(str(line), font, 9) + OBJECT_INFO_PADDING_X * 2.0)
	if include_details:
		content_width = maxf(content_width, _object_info_action_content_width(object_data, font))
	if lines.is_empty():
		content_width = maxf(content_width, min_width)
	var badge_height := _object_info_badge_height(object_data) if include_details else 0.0
	if badge_height > 0.0:
		content_width = maxf(content_width, _object_info_badge_width(object_data))
	var width := clampf(ceilf(content_width), min_width, max_width)
	var line_count := maxi(1, lines.size())
	var height := maxf(OBJECT_INFO_MIN_HEIGHT, OBJECT_INFO_BODY_Y + badge_height + float(line_count) * OBJECT_INFO_LINE_HEIGHT + OBJECT_INFO_BOTTOM_PADDING)
	var action_area_height := _selected_info_action_area_height(object_data, width - OBJECT_INFO_PADDING_X * 2.0) if include_details else 0.0
	if action_area_height > 0.0:
		height += OBJECT_INFO_ACTION_GAP + action_area_height
	height = minf(ceilf(height), visible_rect.size.y)
	return Vector2(width, height)


func _object_info_badge_height(object_data: Dictionary) -> float:
	return 28.0 if not _array_view(object_data.get("attribute_badges", [])).is_empty() else 0.0


func _object_info_badge_width(object_data: Dictionary) -> float:
	var badge_count := _array_view(object_data.get("attribute_badges", [])).size()
	if badge_count <= 0:
		return 0.0
	return float(badge_count) * 30.0 + OBJECT_INFO_PADDING_X * 2.0


func _object_info_action_content_width(object_data: Dictionary, font: Font) -> float:
	var content_width := 0.0
	var inline_actions := _selected_info_inline_actions(object_data)
	if not inline_actions.is_empty():
		for action_value in inline_actions:
			if typeof(action_value) != TYPE_DICTIONARY:
				continue
			var action_data: Dictionary = action_value
			content_width = maxf(content_width, _draw_text_width(str(action_data.get("label", "")), font, 11) + 20.0)
			var detail := _selected_info_inline_action_detail(action_data)
			if not detail.is_empty():
				content_width = maxf(content_width, _draw_text_width(detail, font, 8) + OBJECT_INFO_PADDING_X * 2.0)
	elif _selected_info_has_single_action_button(object_data):
		content_width = _draw_text_width(_selected_info_action_label(object_data), font, 9) + 20.0
	return content_width


func _object_info_header_width(title: String, type_text: String, font: Font) -> float:
	return _draw_text_width(title, font, 11) \
		+ _object_info_type_width(type_text, font) \
		+ OBJECT_INFO_PADDING_X * 2.0 \
		+ RoomObjectGuide.INFO_TYPE_GAP \
		+ RoomObjectGuide.INFO_STATUS_SIZE \
		+ RoomObjectGuide.INFO_STATUS_GAP


func _object_info_type_width(type_text: String, font: Font) -> float:
	return maxf(42.0, _draw_text_width(type_text, font, 8) + 4.0)


func _draw_text_width(text: String, font: Font, font_size: int) -> float:
	if font == null or text.is_empty():
		return float(text.length()) * float(font_size) * 0.58
	var cache_key := "%d|%d|%s" % [int(font.get_instance_id()), font_size, text]
	if draw_text_width_cache.has(cache_key):
		return float(draw_text_width_cache.get(cache_key, 0.0))
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	if draw_text_width_cache.size() > 1024:
		draw_text_width_cache.clear()
	draw_text_width_cache[cache_key] = width
	return width


func _clamp_rect_to_visible(rect: Rect2, visible_rect: Rect2) -> Rect2:
	var x := clampf(rect.position.x, visible_rect.position.x, visible_rect.end.x - rect.size.x)
	var y := clampf(rect.position.y, visible_rect.position.y, visible_rect.end.y - rect.size.y)
	return Rect2(Vector2(x, y), rect.size)


func _rect_overlap_area(a: Rect2, b: Rect2) -> float:
	if not a.intersects(b):
		return 0.0
	var intersection := a.intersection(b)
	return maxf(0.0, intersection.size.x) * maxf(0.0, intersection.size.y)


func _object_info_width(object_type: String) -> float:
	match object_type:
		"item", "drink":
			return OBJECT_INFO_ITEM_WIDTH
	return OBJECT_INFO_WIDTH


func _visible_board_rect() -> Rect2:
	var scale := board_base_axes * camera_zoom
	if scale.x <= 0.0 or scale.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		return Rect2(Vector2.ZERO, room_board_size)
	var offset := board_base_offset + camera_offset
	var visible := Rect2(-offset / scale, size / scale)
	return visible.intersection(Rect2(Vector2.ZERO, room_board_size))


func _invalidate_camera_target() -> void:
	camera_target_dirty = true


func _camera_focus_source() -> Dictionary:
	if selected_object_id.is_empty():
		return {"selected_object_id": ""}
	var object_data := _scene_object(selected_object_id)
	var slot_data := {}
	if not object_data.is_empty():
		var slot_id := str(object_data.get("slot_id", "")).strip_edges()
		if not slot_id.is_empty():
			slot_data = _developer_slot(slot_id)
	return {
		"selected_object_id": selected_object_id,
		"environment_id": environment_id,
		"object": object_data,
		"slot": slot_data,
	}


func _update_camera_target_if_needed() -> void:
	if not camera_target_dirty:
		return
	_update_camera_target()


func _camera_lerp_weight(delta: float, speed: float) -> float:
	var step_delta := clampf(delta, 0.0, CAMERA_MAX_SMOOTH_DELTA)
	return clampf(1.0 - exp(-speed * step_delta), 0.0, 1.0)


func _update_camera_target() -> void:
	camera_target_dirty = false
	camera_target_refresh_count += 1
	if developer_placement_mode or developer_slot_placement_mode:
		camera_focus_active = false
		camera_focus_point = Vector2(0.5, 0.5)
		target_camera_zoom = 1.0
		target_camera_offset = Vector2.ZERO
		return
	if ticket_table_focused:
		camera_focus_active = true
		var stand := _ticket_furniture_rect()
		var frame := Rect2(stand.position + stand.size * Vector2(0.0, 0.01), stand.size * Vector2(1.0, 0.83))
		camera_focus_point = frame.get_center() / room_board_size
		target_camera_zoom = maxf(1.0, minf(size.x * 0.98 / frame.size.x, size.y / frame.size.y) / board_base_axes.y)
		target_camera_offset = _camera_offset_for_focus(camera_focus_point, target_camera_zoom)
		return
	if bar_pool_focused and _bar_panorama_active():
		camera_focus_active = true
		camera_focus_point = (BarInteriorArt.ART_ORIGIN + Vector2(1115, 405)) / BarInteriorArt.ART_SIZE
		target_camera_zoom = 1.28
		target_camera_offset = _camera_offset_for_focus(camera_focus_point, target_camera_zoom)
		return
	var object_data := _scene_object(selected_object_id) if not selected_object_id.is_empty() else {}
	if object_data.is_empty():
		camera_focus_active = false
		camera_focus_point = Vector2(0.5, 0.5)
		target_camera_zoom = 1.0
		target_camera_offset = Vector2.ZERO
		if _panorama_active():
			if apartment != null:
				target_camera_zoom = apartment.room_zoom
				target_camera_offset = _camera_offset_for_focus(Vector2(0.5, 0.53), target_camera_zoom)
			target_camera_offset.x += _bar_pan_offset()
		return
	var object_rect := _natural_model_rect_for_object(object_data)
	var board_size := room_board_size
	camera_focus_point = Vector2(
		clampf((object_rect.position.x + object_rect.size.x * 0.5) / board_size.x, 0.0, 1.0),
		clampf((object_rect.position.y + object_rect.size.y * 0.5) / board_size.y, 0.0, 1.0)
	)
	camera_focus_active = true
	target_camera_zoom = FOCUS_ZOOM
	target_camera_offset = _camera_offset_for_focus(camera_focus_point, target_camera_zoom)
	target_camera_offset = _camera_offset_with_info_clearance(object_data, object_rect, target_camera_zoom, target_camera_offset)
	target_camera_offset = _camera_offset_with_reserved_overlay_clearance(object_data, object_rect, target_camera_zoom, target_camera_offset)


func _camera_offset_for_focus(focus_point: Vector2, zoom: float) -> Vector2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ZERO
	var board_size := room_board_size
	var base_scale := board_base_axes
	var base_offset := board_base_offset
	var scale := base_scale * zoom
	var scaled_board_size := board_size * scale
	var focus_board := Vector2(focus_point.x * board_size.x, focus_point.y * board_size.y)
	var desired := size * 0.5 - base_offset - focus_board * scale
	return Vector2(
		_camera_axis_offset(size.x, scaled_board_size.x, base_offset.x, desired.x),
		_camera_axis_offset(size.y, scaled_board_size.y, base_offset.y, desired.y)
	)


func _camera_axis_offset(canvas_length: float, scaled_length: float, base_offset_axis: float, desired_axis: float) -> float:
	if scaled_length <= canvas_length:
		return (canvas_length - scaled_length) * 0.5 - base_offset_axis
	var min_offset := canvas_length - scaled_length - base_offset_axis
	var max_offset := -base_offset_axis
	return clampf(desired_axis, minf(min_offset, max_offset), maxf(min_offset, max_offset))


func _camera_offset_with_reserved_overlay_clearance(object_data: Dictionary, object_rect: Rect2, zoom: float, fallback_offset: Vector2) -> Vector2:
	var reserved_local_rect := _reserved_overlay_local_rect()
	if reserved_local_rect.size.x <= 0.0 or reserved_local_rect.size.y <= 0.0:
		return fallback_offset
	var scale := board_base_axes * zoom
	var base_offset := board_base_offset
	var fallback_composition := _focus_composition_local_rect_for_camera(object_data, object_rect, zoom, fallback_offset).grow(CONVERSATION_OVERLAY_CLEARANCE)
	if not fallback_composition.intersects(reserved_local_rect):
		return fallback_offset
	var translations: Array[Vector2] = [
		Vector2(0.0, reserved_local_rect.position.y - fallback_composition.end.y),
		Vector2(reserved_local_rect.end.x - fallback_composition.position.x, 0.0),
		Vector2(reserved_local_rect.position.x - fallback_composition.end.x, 0.0),
	]
	var scaled_board_size := room_board_size * scale
	var best_offset := fallback_offset
	var screen_rect := Rect2(Vector2.ZERO, size)
	var fallback_overflow := fallback_composition.size.x * fallback_composition.size.y - _rect_overlap_area(fallback_composition, screen_rect)
	var best_score := fallback_overflow * 1000000000.0 + _rect_overlap_area(fallback_composition, reserved_local_rect) * 1000000.0
	for translation in translations:
		var candidate_offset := Vector2(
			_camera_axis_offset_with_reserved_space(size.x, scaled_board_size.x, base_offset.x, fallback_offset.x + translation.x, reserved_local_rect.position.x, size.x - reserved_local_rect.end.x),
			_camera_axis_offset_with_reserved_space(size.y, scaled_board_size.y, base_offset.y, fallback_offset.y + translation.y, reserved_local_rect.position.y, size.y - reserved_local_rect.end.y)
		)
		for _refinement in range(4):
			var refinement_composition := _focus_composition_local_rect_for_camera(object_data, object_rect, zoom, candidate_offset).grow(CONVERSATION_OVERLAY_CLEARANCE)
			if not refinement_composition.intersects(reserved_local_rect):
				break
			var correction_x := 0.0
			if size.x - reserved_local_rect.end.x <= CONVERSATION_RESERVED_EDGE_THRESHOLD:
				correction_x = reserved_local_rect.position.x - refinement_composition.end.x
			elif reserved_local_rect.position.x <= CONVERSATION_RESERVED_EDGE_THRESHOLD:
				correction_x = reserved_local_rect.end.x - refinement_composition.position.x
			if is_zero_approx(correction_x):
				break
			var refined_x := _camera_axis_offset_with_reserved_space(size.x, scaled_board_size.x, base_offset.x, candidate_offset.x + correction_x, reserved_local_rect.position.x, size.x - reserved_local_rect.end.x)
			if is_equal_approx(refined_x, candidate_offset.x):
				break
			candidate_offset.x = refined_x
		var candidate_composition := _focus_composition_local_rect_for_camera(object_data, object_rect, zoom, candidate_offset).grow(CONVERSATION_OVERLAY_CLEARANCE)
		var overflow_area := candidate_composition.size.x * candidate_composition.size.y - _rect_overlap_area(candidate_composition, screen_rect)
		var overlap_area := _rect_overlap_area(candidate_composition, reserved_local_rect)
		var movement_cost := candidate_offset.distance_squared_to(fallback_offset) * 0.01
		var score := overflow_area * 1000000000.0 + overlap_area * 1000000.0 + movement_cost
		if score < best_score:
			best_score = score
			best_offset = candidate_offset
	return best_offset


func _camera_axis_offset_with_reserved_space(canvas_length: float, scaled_length: float, base_offset_axis: float, desired_axis: float, reserved_start_gap: float, reserved_end_gap: float) -> float:
	var regular_min := canvas_length - scaled_length - base_offset_axis
	var regular_max := -base_offset_axis
	var minimum := minf(regular_min, regular_max)
	var maximum := maxf(regular_min, regular_max)
	if size.x > 720.0:
		return clampf(desired_axis, minimum, maximum)
	if reserved_start_gap <= CONVERSATION_RESERVED_EDGE_THRESHOLD:
		maximum += maxf(0.0, canvas_length - reserved_end_gap)
	if reserved_end_gap <= CONVERSATION_RESERVED_EDGE_THRESHOLD:
		minimum -= maxf(0.0, canvas_length - reserved_start_gap)
	return clampf(desired_axis, minimum, maximum)


func _focus_composition_local_rect_for_camera(object_data: Dictionary, object_rect: Rect2, zoom: float, camera_offset_value: Vector2) -> Rect2:
	var scale := board_base_axes * zoom
	var base_offset := board_base_offset
	var object_local_rect := Rect2(base_offset + camera_offset_value + object_rect.position * scale, object_rect.size * scale)
	var visible_rect := _visible_board_rect_for_camera(camera_offset_value, zoom)
	var usable_rect := _usable_info_visible_rect(visible_rect)
	var object_type := str(object_data.get("type", "item"))
	var title := str(object_data.get("label", "")).strip_edges()
	var lines := _object_info_lines(object_data)
	var card_size := _object_info_size(title, lines, object_type, usable_rect, object_data)
	var card_rect := _object_info_rect_for_visible(object_rect, card_size, usable_rect)
	var card_local_rect := Rect2(base_offset + camera_offset_value + card_rect.position * scale, card_rect.size * scale)
	return object_local_rect.merge(card_local_rect)


func _camera_offset_with_info_clearance(object_data: Dictionary, object_rect: Rect2, zoom: float, fallback_offset: Vector2) -> Vector2:
	var fallback_visible := _visible_board_rect_for_camera(fallback_offset, zoom)
	var fallback_usable := _usable_info_visible_rect(fallback_visible)
	var object_type := str(object_data.get("type", "item"))
	var title := str(object_data.get("label", "")).strip_edges()
	var lines := _object_info_lines(object_data)
	var card_size := _object_info_size(title, lines, object_type, fallback_usable, object_data)
	var fallback_card := _object_info_rect_for_visible(object_rect, card_size, fallback_usable)
	if _rect_overlap_area(fallback_card, object_rect.grow(OBJECT_INFO_GAP)) <= 0.01:
		return fallback_offset
	var visible_size := _raw_visible_board_size_for_zoom(zoom)
	if visible_size.x <= 0.0 or visible_size.y <= 0.0:
		return fallback_offset
	var board_size := room_board_size
	var max_visible_x := maxf(0.0, board_size.x - visible_size.x)
	var max_visible_y := maxf(0.0, board_size.y - visible_size.y)
	var fallback_position := fallback_visible.position
	var right_fit_x := object_rect.end.x + OBJECT_INFO_GAP + card_size.x - visible_size.x + OBJECT_LAYOUT_MARGIN
	var left_fit_x := object_rect.position.x - OBJECT_INFO_GAP - card_size.x - OBJECT_LAYOUT_MARGIN
	var above_fit_y := object_rect.position.y - OBJECT_INFO_GAP - card_size.y - OBJECT_LAYOUT_MARGIN
	var below_fit_y := object_rect.end.y + OBJECT_INFO_GAP + card_size.y - visible_size.y + OBJECT_LAYOUT_MARGIN
	var candidate_positions := [
		Vector2(right_fit_x, fallback_position.y),
		Vector2(left_fit_x, fallback_position.y),
		Vector2(fallback_position.x, below_fit_y),
		Vector2(fallback_position.x, above_fit_y),
		Vector2(right_fit_x, below_fit_y),
		Vector2(left_fit_x, below_fit_y),
		Vector2(right_fit_x, above_fit_y),
		Vector2(left_fit_x, above_fit_y),
		fallback_position,
	]
	var best_offset := fallback_offset
	var best_score := INF
	for position in candidate_positions:
		var visible_position := Vector2(
			clampf((position as Vector2).x, 0.0, max_visible_x),
			clampf((position as Vector2).y, 0.0, max_visible_y)
		)
		var visible_rect := Rect2(visible_position, visible_size).intersection(Rect2(Vector2.ZERO, board_size))
		var usable_rect := _usable_info_visible_rect(visible_rect)
		var candidate_card := _object_info_rect_for_visible(object_rect, card_size, usable_rect)
		var overlap_area := _rect_overlap_area(candidate_card, object_rect.grow(OBJECT_INFO_GAP))
		var movement_cost := visible_position.distance_squared_to(fallback_position) * 0.01
		var score := overlap_area * 1000000.0 + movement_cost
		if score < best_score:
			best_score = score
			best_offset = _camera_offset_for_visible_board_position(visible_position, zoom)
		if overlap_area <= 0.01:
			return best_offset
	return best_offset


func _visible_board_rect_for_camera(offset: Vector2, zoom: float) -> Rect2:
	var scale := board_base_axes * zoom
	if scale.x <= 0.0 or scale.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		return Rect2(Vector2.ZERO, room_board_size)
	var visible := Rect2(-(board_base_offset + offset) / scale, size / scale)
	return visible.intersection(Rect2(Vector2.ZERO, room_board_size))


func _raw_visible_board_size_for_zoom(zoom: float) -> Vector2:
	var scale := board_base_axes * zoom
	if scale.x <= 0.0 or scale.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		return room_board_size
	return size / scale


func _camera_offset_for_visible_board_position(visible_position: Vector2, zoom: float) -> Vector2:
	var scale := board_base_axes * zoom
	if scale.x <= 0.0 or scale.y <= 0.0:
		return Vector2.ZERO
	var board_size := room_board_size
	var base_offset := board_base_offset
	var scaled_board_size := board_size * scale
	var desired := -visible_position * scale - base_offset
	return Vector2(
		_camera_axis_offset(size.x, scaled_board_size.x, base_offset.x, desired.x),
		_camera_axis_offset(size.y, scaled_board_size.y, base_offset.y, desired.y)
	)


func _usable_info_visible_rect(visible_rect: Rect2) -> Rect2:
	var usable := visible_rect.grow(-OBJECT_LAYOUT_MARGIN)
	if usable.size.x <= 0.0 or usable.size.y <= 0.0:
		return Rect2(Vector2(OBJECT_LAYOUT_MARGIN, OBJECT_LAYOUT_MARGIN), room_board_size - Vector2(OBJECT_LAYOUT_MARGIN * 2.0, OBJECT_LAYOUT_MARGIN * 2.0))
	return usable


func _set_hovered_object(object_id: String) -> void:
	if hovered_object_id == object_id:
		return
	hovered_object_id = object_id
	_update_room_pointer_status()
	object_hovered.emit(object_id)
	queue_redraw()


func _update_room_pointer_status() -> void:
	var hovered_object := _scene_object(hovered_object_id)
	var enabled_hover := _object_info_is_actionable(hovered_object)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled_hover else Control.CURSOR_ARROW
	_update_object_label_accessibility()


func _room_fixture_at(point: Vector2, no_object_hit: bool) -> String:
	if apartment != null and no_object_hit:
		var fixture := apartment.fixture_at(ApartmentInterior.art_point(point, room_board_size))
		if not fixture.is_empty():
			return fixture
	var rect := Rect2()
	var label := ""
	if ticket_desk_mode == "Ticket Shelf":
		rect = _ticket_furniture_rect()
		label = "Ticket Shelf"
	elif environment_id == "punchline_back_room" and ticket_monitors != null:
		rect = TicketMarketMonitors.WALL
		label = "Ticket monitors"
	if rect.has_point(point) and (no_object_hit or (room_guides_visible() and _room_fixture_marker_rect(rect).has_point(point))):
		return label
	return ""


func _focus_object_at_local_position(local_position: Vector2) -> void:
	_clear_bar_pool_focus()
	var object_ids := _object_ids_at_local_position(local_position, false)
	var point := _local_to_board_position(local_position)
	match _room_fixture_at(point, object_ids.is_empty()):
		"Ticket Shelf":
			var area := _ticket_furniture_rect()
			var uv := (point-area.position)/area.size
			var board := _ticket_stock_board(area)
			var storage := point.y >= board.position.y
			var slot := clampi(floori(uv.x*3),0,2) + (3 if uv.y > 0.33 else 0)
			if storage:
				slot = ticket_pile.slot_at(point,TicketStorageShelf.stock_area(board),TicketStorageShelf.room_zoom(board,ticket_pile))
			ticket_desk_requested.emit(storage,slot)
			return
		"Ticket monitors":
			_toggle_ticket_monitors()
			return
	var object_id := ""
	if not object_ids.is_empty():
		object_id = object_ids[0]
		var selected_hit_index := object_ids.find(selected_object_id)
		if selected_hit_index >= 0 and object_ids.size() > 1:
			object_id = object_ids[(selected_hit_index + 1) % object_ids.size()]
	if object_id.is_empty():
		_set_hovered_object("")
		set_selected_object("", false)
		object_focused.emit("")
		return
	set_selected_object(object_id)
	object_focused.emit(object_id)


func _activate_object_at_local_position(local_position: Vector2) -> void:
	_clear_bar_pool_focus()
	var object_ids := _object_ids_at_local_position(local_position)
	var object_id := selected_object_id if object_ids.has(selected_object_id) else ""
	if object_id.is_empty() and not object_ids.is_empty():
		object_id = object_ids[0]
	if object_id.is_empty():
		_set_hovered_object("")
		set_selected_object("", false)
		object_focused.emit("")
		return
	set_selected_object(object_id)
	object_focused.emit(object_id)
	object_activated.emit(object_id)


func _local_to_board_position(local_position: Vector2) -> Vector2:
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ZERO
	var scale := board_base_axes * camera_zoom
	if scale.x <= 0.0 or scale.y <= 0.0:
		return Vector2.ZERO
	var offset := board_base_offset + camera_offset
	return (local_position - offset) / scale


func _board_to_local_position(board_position: Vector2) -> Vector2:
	var scale := board_base_axes * camera_zoom
	return board_base_offset + camera_offset + board_position * scale


func _board_rect_to_local_rect(board_rect: Rect2) -> Rect2:
	var scale := board_base_axes * camera_zoom
	return Rect2(board_base_offset + camera_offset + board_rect.position * scale, board_rect.size * scale)


func global_rect_for_object(object_id: String) -> Rect2:
	var object_data := _scene_object(object_id)
	if object_data.is_empty():
		return Rect2()
	return _local_rect_to_global_rect(_board_rect_to_local_rect(_interaction_rect_for_object(object_data)))


func append_scenario_talk_protected_rects(protected: Array) -> void:
	_update_camera_target_if_needed()
	for object_value in _active_scene_objects():
		if object_value is not Dictionary:
			continue
		var object_data := object_value as Dictionary
		var object_id := str(object_data.get("object_id", object_data.get("id", ""))).strip_edges()
		var scenario_owned := object_id.begins_with("scenario::") or str(object_data.get("scenario_owner_namespace", "")) == "scenario"
		var requires_clearance := bool(object_data.get("interactive", false)) \
			or not str(object_data.get("actor_id", "")).strip_edges().is_empty() \
			or str(object_data.get("interaction_type", "")) == "actor"
		if not scenario_owned or not requires_clearance or not bool(object_data.get("visible", true)):
			continue
		var rect := global_rect_for_object(object_id)
		if rect.has_area() and not protected.has(rect):
			protected.append(rect)


func global_rect_for_object_caption(object_id: String) -> Rect2:
	return _local_rect_to_global_rect(_board_rect_to_local_rect(_room_caption_rect(object_id)))


# Use sealed geometry before room revalidation.


func global_rect_for_normalized_board_rect(value: Variant) -> Rect2:
	var normalized := _rect_from_dict(value)
	if not normalized.has_area():
		return Rect2()
	var board_rect := Rect2(normalized.position * Vector2(BOARD_SIZE), normalized.size * Vector2(BOARD_SIZE))
	return _local_rect_to_global_rect(_board_rect_to_local_rect(_room_model_rect(board_rect)))


func global_rect_for_selected_object_action(object_id: String) -> Rect2:
	if selected_object_id != object_id:
		return Rect2()
	var action_rect := _selected_info_action_button_rect()
	if not action_rect.has_area():
		return Rect2()
	return _local_rect_to_global_rect(_board_rect_to_local_rect(action_rect))


func global_rect_for_selected_composition() -> Rect2:
	if selected_object_id.is_empty():
		return Rect2()
	var object_data := _scene_object(selected_object_id)
	if object_data.is_empty():
		return Rect2()
	var composition := _board_rect_to_local_rect(_natural_model_rect_for_object(object_data))
	var info := _selected_object_info()
	if not info.is_empty():
		var info_rect: Variant = info.get("rect", Rect2())
		if typeof(info_rect) == TYPE_RECT2 and (info_rect as Rect2).has_area():
			composition = composition.merge(_board_rect_to_local_rect(info_rect as Rect2))
	return _local_rect_to_global_rect(composition)


func _local_rect_to_global_rect(local_rect: Rect2) -> Rect2:
	return get_global_transform() * local_rect


func _update_drunk_distortion_protected_rects() -> void:
	if drunk_distortion_overlay == null or not drunk_distortion_overlay.should_collect_protected_rects():
		return
	var protected_rects: Array = []
	var selected_info := _selected_object_info()
	if not selected_info.is_empty():
		var card_rect := _animated_info_card_rect(selected_info)
		if card_rect.size.x > 0.0 and card_rect.size.y > 0.0:
			var visible_card := _object_info_reveal_transform(selected_info, card_rect) * card_rect
			protected_rects.append(_board_rect_to_local_rect(visible_card.grow(4.0)))
	for object_data in _active_scene_objects():
		if typeof(object_data) != TYPE_DICTIONARY:
			continue
		var object_rect := _natural_model_rect_for_object(object_data)
		var label_rect: Rect2 = _resolved_label_rect_for_object(object_data, object_rect) if _developer_placement_mode_active() else room_marker_rects.get(str(object_data.get("id", "")), Rect2())
		if label_rect.size.x > 0.0 and label_rect.size.y > 0.0:
			protected_rects.append(_board_rect_to_local_rect(label_rect.grow(3.0)))
	drunk_distortion_overlay.set_ui_protected_rects(protected_rects)


func _uses_illustrated_bar_exit(object_data: Dictionary) -> bool:
	return bar_interior != null and bar_interior.visible and object_data.get("id") == "travel:leave" \
		and not _developer_placement_mode_active()


func _uses_apartment_art(object_data: Dictionary) -> bool:
	return apartment != null and not _developer_placement_mode_active() and ApartmentInterior.FIXTURES.has(object_data.get("id", ""))


func _natural_model_rect_for_object(object_data: Dictionary) -> Rect2:
	if _uses_apartment_art(object_data):
		return ApartmentInterior.board_rect(ApartmentInterior.FIXTURES[object_data.id], room_board_size)
	if _uses_illustrated_bar_exit(object_data):
		var door := BarInteriorArt.exit_door_bounds()
		var units := room_board_size / BarInteriorArt.ART_SIZE
		return Rect2((door.position + BarInteriorArt.ART_ORIGIN) * units, door.size * units)
	var rect := _room_model_rect(_unbounded_natural_model_rect_for_object(object_data))
	if not bool(object_data.get("person_transit_active", false)):
		return rect
	var inset := Vector2(OBJECT_LAYOUT_MARGIN, OBJECT_LAYOUT_MARGIN)
	var last_position := (room_board_size - inset - rect.size).max(inset)
	return Rect2(Vector2(
		clampf(rect.position.x, inset.x, last_position.x),
		clampf(rect.position.y, inset.y, last_position.y)
	), rect.size)


func _unbounded_natural_model_rect_for_object(object_data: Dictionary) -> Rect2:
	var slot_rect := _board_rect_for_object(object_data)
	var object_scale := _scene_object_slot_scale(object_data)
	var slot_machine_visual_rect := _slot_machine_world_visual_rect(object_data, slot_rect, object_scale)
	if slot_machine_visual_rect.has_area():
		return slot_machine_visual_rect
	if bool(object_data.get("fixed_slot_geometry", false)):
		var fixed_visual_rect := _grand_casino_fixed_game_visual_rect(object_data, slot_rect)
		if fixed_visual_rect.has_area():
			return _scaled_slotted_object_rect(fixed_visual_rect, object_data, object_scale)
		return _scaled_slotted_object_rect(slot_rect, object_data, object_scale)
	if bool(object_data.get("scenario_layout_resolved", false)):
		return _scaled_slotted_object_rect(slot_rect, object_data, object_scale)
	var model_size := _natural_model_size_for_object(object_data) * object_scale
	if small_screen_mode and bool(object_data.get("interactive", true)):
		model_size.x = maxf(model_size.x, SmallScreenPolicyScript.ENVIRONMENT_OBJECT_HIT_SIZE.x)
		model_size.y = maxf(model_size.y, SmallScreenPolicyScript.ENVIRONMENT_OBJECT_HIT_SIZE.y)
	var placement_class := str(object_data.get("placement_class", "")).strip_edges()
	if placement_class.is_empty():
		placement_class = EnvironmentPlacementScript.classify(
			object_data,
			str(object_data.get("interaction_type", object_data.get("type", ""))),
			str(object_data.get("id", "")),
			str(object_data.get("prop", object_data.get("icon_key", "")))
		)
	var center := slot_rect.get_center()
	if placement_class not in ["wall_mounted", "hanging", "doorway"]:
		center.y = slot_rect.end.y - model_size.y * 0.5
	return Rect2(center - model_size * 0.5, model_size)


func _is_slot_cabinet(object_data: Dictionary) -> bool:
	var object_id := str(object_data.get("id", ""))
	return str(object_data.get("source_id", "")) == "slot" \
		or object_id == "game:slot" or object_id.begins_with("game:slot:") \
		or not str(_games.slot_visual_state(object_data).get("machine_format", "")).strip_edges().is_empty()


func _slot_machine_world_visual_rect(object_data: Dictionary, slot_rect: Rect2, object_scale: float) -> Rect2:
	if not _is_slot_cabinet(object_data):
		return Rect2()
	var visual_size := SLOT_MACHINE_REGULAR_MODEL_SIZE * object_scale
	var placement_class := str(object_data.get("placement_class", "")).strip_edges()
	if placement_class.is_empty():
		placement_class = EnvironmentPlacementScript.classify(
			object_data,
			str(object_data.get("interaction_type", object_data.get("type", ""))),
			str(object_data.get("id", "")),
			str(object_data.get("prop", object_data.get("icon_key", "")))
		)
	var center := slot_rect.get_center()
	if placement_class not in ["wall_mounted", "hanging", "doorway"]:
		center.y = slot_rect.end.y - visual_size.y * 0.5
	return Rect2(center - visual_size * 0.5, visual_size)


func _scene_object_slot_scale(object_data: Dictionary) -> float:
	var slot_id := str(object_data.get("slot_id", "")).strip_edges()
	if slot_id.is_empty():
		return 1.0
	var slot := _developer_slot(slot_id)
	return _developer_slot_object_scale(slot) if not slot.is_empty() else 1.0


func _scaled_slotted_object_rect(rect: Rect2, object_data: Dictionary, scale: float) -> Rect2:
	if not rect.has_area() or is_equal_approx(scale, 1.0):
		return rect
	var slot_id := str(object_data.get("slot_id", "")).strip_edges()
	var slot := _developer_slot(slot_id)
	var anchor := rect.get_center()
	if not slot.is_empty():
		anchor = _developer_slot_position(slot)
		if developer_slot_placement_mode and slot_id == developer_slot_selected_id and developer_slot_pending_rect.has_area():
			anchor = developer_slot_pending_position
	return Rect2(anchor + (rect.position - anchor) * scale, rect.size * scale)


func _grand_casino_fixed_game_visual_rect(object_data: Dictionary, slot_rect: Rect2) -> Rect2:
	if environment_id != "grand_casino" or str(object_data.get("type", "")) != "game":
		return Rect2()
	var slot_id := str(object_data.get("slot_id", ""))
	var visual_size_value: Variant = GRAND_CASINO_FIXED_GAME_VISUAL_SIZES.get(slot_id, Vector2.ZERO)
	if typeof(visual_size_value) != TYPE_VECTOR2:
		return Rect2()
	var visual_size := visual_size_value as Vector2
	if visual_size.x <= 0.0 or visual_size.y <= 0.0:
		return Rect2()
	return Rect2(slot_rect.get_center() - visual_size * 0.5, visual_size)


func _natural_model_size_for_object(object_data: Dictionary) -> Vector2:
	var interaction_type := str(object_data.get("interaction_type", "")).strip_edges().to_lower()
	var size := _natural_model_size_for_type(interaction_type)
	if size.x > 0.0 and size.y > 0.0:
		return size
	var visual_type := str(object_data.get("type", "")).strip_edges().to_lower()
	size = _natural_model_size_for_type(visual_type)
	if size.x > 0.0 and size.y > 0.0:
		return size
	var prop := str(object_data.get("prop", object_data.get("icon_key", ""))).strip_edges().to_lower()
	match prop:
		"bed":
			return Vector2(150.0, 74.0)
		"door", "motel_door", "side_door":
			return Vector2(104.0, 64.0)
		"machine", "slot_machine", "video_poker_machine", "coin_pusher_room":
			return Vector2(110.0, 72.0)
	var placement_class := str(object_data.get("placement_class", "")).strip_edges()
	if placement_class.is_empty():
		placement_class = EnvironmentPlacementScript.classify(
			object_data,
			visual_type,
			str(object_data.get("id", "")),
			prop
		)
	match placement_class:
		"standing_person":
			return Vector2(102.0, 64.0)
		"behind_counter_person":
			return Vector2(108.0, 70.0)
		"seated_person":
			return Vector2(100.0, 64.0)
		"group":
			return Vector2(118.0, 72.0)
		"floor_fixture":
			return Vector2(110.0, 72.0)
		"ground_marker":
			return Vector2(104.0, 58.0)
		"surface_item", "shop_item":
			return Vector2(90.0, 54.0)
		"wall_mounted":
			return Vector2(96.0, 54.0)
		"hanging":
			return Vector2(104.0, 58.0)
		"doorway":
			return Vector2(104.0, 64.0)
	return DEFAULT_OBJECT_VISUAL_MIN_SIZE


func _natural_model_size_for_type(object_type: String) -> Vector2:
	match object_type:
		"game":
			return Vector2(110.0, 72.0)
		"event":
			return Vector2(100.0, 64.0)
		"item":
			return Vector2(90.0, 54.0)
		"shopkeeper":
			return Vector2(108.0, 70.0)
		"game_hook":
			return Vector2(104.0, 58.0)
		"travel":
			return Vector2(104.0, 64.0)
		"service":
			return Vector2(96.0, 54.0)
		"lender":
			return Vector2(102.0, 58.0)
		"numbers", "numbers_silas":
			return Vector2(106.0, 62.0)
		"environment_layer":
			return Vector2(118.0, 72.0)
		"home_tenure":
			return Vector2(116.0, 58.0)
		"home_sleep":
			return Vector2(150.0, 74.0)
		"home_console":
			return Vector2(148.0, 80.0)
		"home_storage":
			return Vector2(108.0, 58.0)
		"home_container":
			return Vector2(104.0, 58.0)
		"drink":
			return Vector2(90.0, 54.0)
		"meta_sal_shelf":
			return SAL_SHELF_VISUAL_MIN_SIZE
	return Vector2.ZERO


func _board_rect_for_object(object_data: Dictionary) -> Rect2:
	# Commit only locked placements.
	if developer_placement_mode and developer_placement_pending_rect.has_area() \
			and str(object_data.get("id", "")) == selected_object_id:
		return developer_placement_pending_rect
	if developer_slot_placement_mode and developer_slot_pending_rect.has_area() \
			and str(object_data.get("slot_id", "")) == developer_slot_selected_id:
		return developer_slot_pending_rect
	var route_position := _actor_route_position(object_data)
	if route_position.x >= 0.0 and route_position.y >= 0.0:
		var route_rect := _board_rect_for_object_at_position(object_data, route_position)
		if small_screen_mode:
			if bool(object_data.get("scenario_layout_resolved", false)) or bool(object_data.get("fixed_slot_geometry", false)):
				var sealed_small := _rect_from_dict(object_data.get("small_screen_rect", {}))
				var sealed_size := sealed_small.size * Vector2(BOARD_SIZE)
				return Rect2(route_rect.get_center() - sealed_size * 0.5, sealed_size)
			var route_size := Vector2(maxf(route_rect.size.x, SmallScreenPolicyScript.ENVIRONMENT_OBJECT_HIT_SIZE.x), maxf(route_rect.size.y, SmallScreenPolicyScript.ENVIRONMENT_OBJECT_HIT_SIZE.y))
			return _clamp_board_rect(Rect2(route_rect.get_center() - route_size * 0.5, route_size), Vector2(BOARD_SIZE))
		return route_rect
	if small_screen_mode:
		var small_rect := _rect_from_dict(object_data.get("small_screen_rect", {}))
		if small_rect.has_area():
			var board_size := Vector2(BOARD_SIZE)
			return Rect2(small_rect.position * board_size, small_rect.size * board_size)
	return _board_rect_for_object_at_position(object_data, object_data.get("position", Vector2(0.5, 0.5)))


func _interaction_rect_for_object(object_data: Dictionary) -> Rect2:
	if bool(object_data.get("person_transit_active", false)) or _apartment_bed_hidden(str(object_data.get("id", ""))):
		return Rect2()
	return _interaction_rect_for_model(object_data, _natural_model_rect_for_object(object_data))


func _interaction_rect_for_model(object_data: Dictionary, rect: Rect2) -> Rect2:
	if _uses_apartment_art(object_data):
		return rect
	if _is_slot_cabinet(object_data):
		rect = _games.slot_frame_rect(rect)
	elif object_data.get("type") == "travel" and str(object_data.get("prop", "arrow")) not in ["door", "bus_stop", "payphone", "ride"]:
		var face := Rect2(_props.travel_arrow_center(rect) - Vector2(40, 14), Vector2(80, 28))
		rect = rect.merge(face.grow(4.0))
	if not bool(object_data.get("interactive", true)) or not rect.has_area() \
			or is_equal_approx(_scene_object_slot_scale(object_data), 1.0):
		return rect
	var minimum := EnvironmentSlotBinderScript.MIN_INTERACTIVE_TARGET
	var hit_size := Vector2(maxf(rect.size.x, minimum.x), maxf(rect.size.y, minimum.y))
	return Rect2(rect.get_center() - hit_size * 0.5, hit_size)


func _actor_route_position(object_data: Dictionary) -> Vector2:
	var stage_value: Variant = object_data.get("actor_route_stage", {})
	var points_value: Variant = object_data.get("actor_route_points", [])
	if typeof(stage_value) != TYPE_DICTIONARY or typeof(points_value) != TYPE_ARRAY:
		return Vector2(-1.0, -1.0)
	var stage := stage_value as Dictionary
	var points := points_value as Array
	if stage.is_empty() or points.size() < 2:
		return Vector2(-1.0, -1.0)
	var start := _actor_route_point(points, 0, stage, object_data)
	var endpoint := _actor_route_point(points, points.size() - 1, stage, object_data)
	if start.x < 0.0 or endpoint.x < 0.0:
		return Vector2(-1.0, -1.0)
	if reduce_motion:
		if small_screen_mode:
			return endpoint
		return _vector2_from_dict(stage.get("reduced_motion_endpoint", points.back()), endpoint)
	var route_key := _actor_route_cache_key(object_data)
	var started_at := float(actor_route_started_at_cache.get(route_key, actor_route_time))
	var duration := maxf(0.001, float(stage.get("duration_sec", 1.0)))
	var progress := clampf((actor_route_time - started_at) / duration, 0.0, 1.0)
	if str(stage.get("mode", "to_endpoint")) == "ping_pong":
		progress = 1.0 - absf(fposmod((actor_route_time - started_at) / duration, 2.0) - 1.0)
	if points.size() == 2:
		return start.lerp(endpoint, progress)
	var board_size := Vector2(BOARD_SIZE)
	var total_distance := 0.0
	for index in range(1, points.size()):
		total_distance += (_actor_route_point(points, index - 1, stage, object_data) * board_size).distance_to(_actor_route_point(points, index, stage, object_data) * board_size)
	if total_distance <= 0.001:
		return endpoint
	var target_distance := total_distance * progress
	var traversed := 0.0
	for index in range(1, points.size()):
		var segment_start := _actor_route_point(points, index - 1, stage, object_data)
		var segment_end := _actor_route_point(points, index, stage, object_data)
		var segment_distance := (segment_start * board_size).distance_to(segment_end * board_size)
		if target_distance <= traversed + segment_distance or index == points.size() - 1:
			return segment_start.lerp(segment_end, clampf((target_distance - traversed) / maxf(0.001, segment_distance), 0.0, 1.0))
		traversed += segment_distance
	return endpoint


func _actor_route_point(points: Array, index: int, stage: Dictionary, object_data: Dictionary) -> Vector2:
	var point := _vector2_from_dict(points[index], Vector2(-1.0, -1.0))
	if not small_screen_mode:
		return point
	if index == 0:
		return _vector2_from_dict(stage.get("small_screen_start", points[index]), point)
	if index == points.size() - 1:
		return _vector2_from_dict(stage.get("small_screen_endpoint", points[index]), point)
	return point


func _actor_route_cache_key(object_data: Dictionary) -> String:
	if bool(object_data.get("person_transit_active", false)):
		return "person-transit:%s:%s" % [str(object_data.get("id", "")), str(object_data.get("person_transit_kind", ""))]
	var route_identity := str(object_data.get("id", ""))
	if bool(object_data.get("scenario_layout_resolved", false)):
		route_identity = str(object_data.get("scenario_layout_authority_identity", ""))
	return "%s:%s" % [route_identity, JSON.stringify(object_data.get("actor_route_stage", {})).sha256_text()]


func _sync_actor_route_starts() -> void:
	var room_key := _person_transit_snapshot_key(foundation_snapshot)
	var fresh_room_snapshot := room_key != actor_position_route_room_key
	if fresh_room_snapshot:
		actor_position_route_room_key = room_key
		actor_position_receipt_cache.clear()
		actor_route_started_at_cache.clear()
	var active: Dictionary = {}
	var active_receipts: Dictionary = {}
	for value in foundation_scene_objects:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var object_data := value as Dictionary
		var object_id := str(object_data.get("id", "")).strip_edges()
		var receipt_id := str(object_data.get("authored_position_route_id", "")).strip_edges()
		if not object_id.is_empty():
			active_receipts[object_id] = true
		if _copy_dictionary(object_data.get("actor_route_stage", {})).is_empty():
			if not object_id.is_empty():
				actor_position_receipt_cache[object_id] = receipt_id
			continue
		var key := _actor_route_cache_key(object_data)
		active[key] = true
		if receipt_id.is_empty():
			if not actor_route_started_at_cache.has(key):
				actor_route_started_at_cache[key] = actor_route_time
		else:
			var had_actor := actor_position_receipt_cache.has(object_id)
			var previous_receipt := str(actor_position_receipt_cache.get(object_id, ""))
			var duration := maxf(0.001, float(_copy_dictionary(object_data.get("actor_route_stage", {})).get("duration_sec", 1.0)))
			if not fresh_room_snapshot and had_actor and previous_receipt != receipt_id:
				actor_route_started_at_cache[key] = actor_route_time
			elif not actor_route_started_at_cache.has(key):
				actor_route_started_at_cache[key] = actor_route_time - duration
			actor_position_receipt_cache[object_id] = receipt_id
	for key_value in actor_route_started_at_cache.keys():
		if not active.has(str(key_value)):
			actor_route_started_at_cache.erase(key_value)
	for object_id_value in actor_position_receipt_cache.keys():
		if not active_receipts.has(str(object_id_value)):
			actor_position_receipt_cache.erase(object_id_value)


func _scene_object_z_key(object_data: Dictionary) -> int:
	if bool(object_data.get("scenario_layout_resolved", false)):
		return 10000 + int(object_data.get("scenario_z_order", 0))
	return int(object_data.get("source_order", 0))


func _scene_object_draw_layer(object_data: Dictionary) -> int:
	var slot_id := str(object_data.get("slot_id", "")).strip_edges()
	if not slot_id.is_empty():
		var slot := _developer_slot(slot_id)
		if not slot.is_empty():
			return _developer_slot_draw_layer(slot)
	return -1 if str(object_data.get("placement_class", "")) == "behind_counter_person" else 0


func _scenario_layout_evidence(objects: Array) -> Dictionary:
	var entries: Array = []
	var digests: Dictionary = {}
	for value in objects:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var object_data := value as Dictionary
		var identity := str(object_data.get("scenario_layout_authority_identity", ""))
		if identity.is_empty():
			continue
		var digest := str(object_data.get("scenario_layout_authority_digest", ""))
		if not digest.is_empty():
			digests[digest] = true
		entries.append({
			"identity": identity,
			"draw_rect": _rect_to_snapshot(_natural_model_rect_for_object(object_data)),
			"hit_rect": _rect_to_snapshot(_interaction_rect_for_object(object_data)),
			"z_order": int(object_data.get("scenario_z_order", 0)),
			"route_stage": _copy_dictionary(object_data.get("actor_route_stage", {})),
			"route_position": _actor_route_position(object_data),
		})
	return {
		"authority_count": entries.size(),
		"authority_digest_count": digests.size(),
		"objects": entries,
		"small_screen_mode": small_screen_mode,
		"reduce_motion": reduce_motion,
		"reserved_overlay_board_rect": scenario_layout_context().get("reserved_overlay_board_rect", {}),
	}


func _board_rect_for_object_at_position(object_data: Dictionary, pos_norm: Vector2) -> Rect2:
	var board_size := Vector2(BOARD_SIZE)
	var object_size: Vector2 = object_data.get("size", Vector2(128, 68))
	var center := Vector2(pos_norm.x * board_size.x, pos_norm.y * board_size.y)
	return Rect2(center - object_size * 0.5, object_size)


func _label_rect_for_object(rect: Rect2, label: String) -> Rect2:
	var text := label.strip_edges()
	if text.is_empty():
		return Rect2()
	var width := minf(maxf(48.0, float(text.length()) * 5.8 + 12.0), OBJECT_LABEL_MAX_WIDTH)
	var height := OBJECT_LABEL_TWO_LINE_HEIGHT if float(text.length()) * 5.8 + 12.0 > OBJECT_LABEL_MAX_WIDTH else OBJECT_LABEL_HEIGHT
	var x := rect.position.x + rect.size.x * 0.5 - width * 0.5
	var y := rect.position.y - height - OBJECT_LABEL_GAP
	if y < OBJECT_LAYOUT_MARGIN:
		y = rect.end.y + OBJECT_LABEL_GAP
	return _clamp_board_rect(Rect2(Vector2(x, y), Vector2(width, height)))


func _object_label_lines(text: String, font: Font, font_size: int, max_width: float) -> Array[String]:
	var compact := text.replace("\n", " ").replace("\t", " ").strip_edges()
	while compact.find("  ") != -1:
		compact = compact.replace("  ", " ")
	if compact.is_empty():
		return []
	if font == null or _draw_text_width(compact, font, font_size) <= max_width:
		return [compact]
	var words := compact.split(" ", false)
	var first := ""
	var split_index := 0
	for index in range(words.size()):
		var candidate := str(words[index]) if first.is_empty() else "%s %s" % [first, str(words[index])]
		if not first.is_empty() and _draw_text_width(candidate, font, font_size) > max_width:
			split_index = index
			break
		first = candidate
		split_index = index + 1
	if first.is_empty():
		return [_fit_draw_text(compact, font, font_size, max_width)]
	var remainder := " ".join(words.slice(split_index))
	if remainder.is_empty():
		return [_fit_draw_text(first, font, font_size, max_width)]
	return [_fit_draw_text(first, font, font_size, max_width), _fit_draw_text(remainder, font, font_size, max_width)]


func _update_object_label_accessibility() -> void:
	var focus_id := hovered_object_id if not hovered_object_id.is_empty() else selected_object_id
	var object_data := _scene_object(focus_id)
	var caption: Dictionary = room_captions.get(focus_id, {})
	var full_label := str(caption.get("full_title", object_data.get("label", ""))).strip_edges()
	var hint := str(caption.get("full_hint", object_data.get("guide_action", "")))
	if hint.is_empty():
		hint = str(object_data.get("disabled_reason", "")).strip_edges()
	if hint.is_empty() and _room_marker_kind(object_data) == "readable":
		hint = "View only"
	accessibility_description = hint
	tooltip_text = ""
	accessibility_name = full_label if not full_label.is_empty() else "Environment scene"


func _resolved_label_rect_for_object(object_data: Dictionary, object_rect: Rect2) -> Rect2:
	if not object_labels_and_borders_enabled:
		return Rect2()
	if _object_has_live_placement_preview(object_data):
		return _label_rect_for_object(object_rect, str(object_data.get("label", "")))
	var object_id := str(object_data.get("id", ""))
	if object_label_rect_cache.has(object_id):
		return object_label_rect_cache[object_id] as Rect2
	return _label_rect_for_object(object_rect, str(object_data.get("label", "")))


func _object_has_live_placement_preview(object_data: Dictionary) -> bool:
	if developer_placement_mode and developer_placement_pending_rect.has_area() \
			and str(object_data.get("id", "")) == selected_object_id:
		return true
	return developer_slot_placement_mode and developer_slot_pending_rect.has_area() \
			and str(object_data.get("slot_id", "")) == developer_slot_selected_id


func _rebuild_object_label_rect_cache(objects: Array) -> void:
	object_label_layout_rebuild_count += 1
	object_label_rect_cache = {}
	if not object_labels_and_borders_enabled:
		object_label_layout_stats = {
			"enabled": false,
			"label_count": 0,
			"moved_count": 0,
			"default_label_overlap_count": 0,
			"resolved_label_overlap_count": 0,
			"default_object_overlap_count": 0,
			"resolved_object_overlap_count": 0,
			"detached_label_count": 0,
			"max_owner_gap": 0.0,
			"owner_tether_limit": OBJECT_LABEL_MAX_TETHER_GAP,
			"overlap_policy": "bounded_tether",
		}
		return
	var live_objects: Array[Dictionary] = []
	var object_rects: Array[Rect2] = []
	var default_label_rects: Array[Rect2] = []
	var resolved_label_rects: Array[Rect2] = []
	var moved_count := 0
	var detached_label_count := 0
	var max_owner_gap := 0.0
	for value in objects:
		var object_data: Dictionary = value if typeof(value) == TYPE_DICTIONARY else {}
		live_objects.append(object_data)
		object_rects.append(_natural_model_rect_for_object(object_data))
	for index in range(live_objects.size()):
		var object_data := live_objects[index]
		var object_rect := object_rects[index]
		var default_rect := _label_rect_for_object(object_rect, str(object_data.get("label", "")))
		default_label_rects.append(default_rect)
		var occupied := resolved_label_rects.duplicate()
		for other_index in range(object_rects.size()):
			if other_index != index:
				occupied.append(object_rects[other_index])
		var resolved := _resolve_object_label_overlap(default_rect, object_rect, occupied)
		var object_id := str(object_data.get("id", ""))
		if not object_id.is_empty() and resolved.has_area():
			object_label_rect_cache[object_id] = resolved
		if resolved.position != default_rect.position:
			moved_count += 1
		var owner_gap := _rect_edge_gap(object_rect, resolved)
		max_owner_gap = maxf(max_owner_gap, owner_gap)
		if owner_gap > OBJECT_LABEL_MAX_TETHER_GAP + 0.01:
			detached_label_count += 1
		resolved_label_rects.append(resolved)
	object_label_layout_stats = {
		"enabled": true,
		"label_count": object_label_rect_cache.size(),
		"moved_count": moved_count,
		"default_label_overlap_count": _rect_pair_overlap_count(default_label_rects),
		"resolved_label_overlap_count": _rect_pair_overlap_count(resolved_label_rects),
		"default_object_overlap_count": _label_object_overlap_count(default_label_rects, object_rects),
		"resolved_object_overlap_count": _label_object_overlap_count(resolved_label_rects, object_rects),
		"detached_label_count": detached_label_count,
		"max_owner_gap": max_owner_gap,
		"owner_tether_limit": OBJECT_LABEL_MAX_TETHER_GAP,
		"overlap_policy": "bounded_tether",
	}


func _resolve_object_label_overlap(label_rect: Rect2, object_rect: Rect2, occupied: Array[Rect2]) -> Rect2:
	if not label_rect.has_area() or not _rect_overlaps_any(label_rect, occupied):
		return label_rect
	var board_height := float(BOARD_SIZE.y)
	var step := OBJECT_LABEL_LINE_HEIGHT + 2.0
	var above := label_rect.get_center().y < object_rect.get_center().y
	var directions := [-1.0, 1.0] if above else [1.0, -1.0]
	var best := label_rect
	var best_overlap := _label_overlap_area(label_rect, occupied)
	for offset_index in range(OBJECT_LABEL_MAX_OFFSET_STEPS + 1):
		for direction_value in directions:
			var direction := float(direction_value)
			var side_start_y := object_rect.position.y - label_rect.size.y - OBJECT_LABEL_GAP if direction < 0.0 else object_rect.end.y + OBJECT_LABEL_GAP
			var y := side_start_y + direction * step * float(offset_index)
			if y < OBJECT_LAYOUT_MARGIN or y + label_rect.size.y > board_height - OBJECT_LAYOUT_MARGIN:
				continue
			var candidate := Rect2(Vector2(label_rect.position.x, y), label_rect.size)
			var overlap := _label_overlap_area(candidate, occupied)
			if overlap <= 0.01:
				return candidate
			if overlap + 0.01 < best_overlap:
				best = candidate
				best_overlap = overlap
	return best


func _rect_overlaps_any(rect: Rect2, others: Array[Rect2]) -> bool:
	return _label_overlap_area(rect, others) > 0.01


func _rect_edge_gap(a: Rect2, b: Rect2) -> float:
	if not a.has_area() or not b.has_area():
		return 0.0
	var horizontal_gap := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var vertical_gap := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(horizontal_gap, vertical_gap).length()


func _label_overlap_area(rect: Rect2, others: Array[Rect2]) -> float:
	var total := 0.0
	for other in others:
		total += _rect_overlap_area(rect, other)
	return total


func _rect_pair_overlap_count(rects: Array[Rect2]) -> int:
	var count := 0
	for first_index in range(rects.size()):
		if not rects[first_index].has_area():
			continue
		for second_index in range(first_index + 1, rects.size()):
			if _rect_overlap_area(rects[first_index], rects[second_index]) > 0.01:
				count += 1
	return count


func _label_object_overlap_count(labels: Array[Rect2], object_rects: Array[Rect2]) -> int:
	var count := 0
	for label_index in range(labels.size()):
		if not labels[label_index].has_area():
			continue
		for object_index in range(object_rects.size()):
			if label_index != object_index and _rect_overlap_area(labels[label_index], object_rects[object_index]) > 0.01:
				count += 1
	return count


func _clamp_board_rect(rect: Rect2, board_size: Vector2 = Vector2.ZERO) -> Rect2:
	if board_size == Vector2.ZERO:
		board_size = room_board_size
	var position := Vector2(
		clampf(rect.position.x, OBJECT_LAYOUT_MARGIN, board_size.x - OBJECT_LAYOUT_MARGIN),
		clampf(rect.position.y, OBJECT_LAYOUT_MARGIN, board_size.y - OBJECT_LAYOUT_MARGIN)
	)
	var end := Vector2(
		clampf(rect.end.x, OBJECT_LAYOUT_MARGIN, board_size.x - OBJECT_LAYOUT_MARGIN),
		clampf(rect.end.y, OBJECT_LAYOUT_MARGIN, board_size.y - OBJECT_LAYOUT_MARGIN)
	)
	return Rect2(position, Vector2(maxf(0.0, end.x - position.x), maxf(0.0, end.y - position.y)))


func _rect_from_dict(value: Variant) -> Rect2:
	if typeof(value) == TYPE_RECT2:
		return value as Rect2
	if typeof(value) != TYPE_DICTIONARY:
		return Rect2()
	var data: Dictionary = value
	return Rect2(
		Vector2(float(data.get("x", 0.0)), float(data.get("y", 0.0))),
		Vector2(float(data.get("w", 0.0)), float(data.get("h", 0.0)))
	)


func _rect_to_snapshot(rect: Rect2) -> Dictionary:
	return {
		"x": rect.position.x,
		"y": rect.position.y,
		"w": rect.size.x,
		"h": rect.size.y,
		"aspect_ratio": rect.size.x / rect.size.y if rect.size.y > 0.0 else 0.0,
	}


func _vector2_from_dict(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if typeof(value) == TYPE_VECTOR2:
		return value as Vector2
	if typeof(value) != TYPE_DICTIONARY:
		return fallback
	var data: Dictionary = value
	return Vector2(float(data.get("x", fallback.x)), float(data.get("y", fallback.y)))


func _draw_object_shadow(rect: Rect2, selected: bool, shadow_kind: String) -> void:
	if shadow_kind == "none":
		return
	var glow := C_YELLOW if selected else C_CYAN
	var shadow_y := rect.end.y - (3.0 if shadow_kind in ["feet", "contact"] else 7.0)
	var shadow_height := 3.0 if shadow_kind == "contact" else 6.0
	draw_rect(Rect2(Vector2(rect.position.x + rect.size.x * 0.15, shadow_y), Vector2(rect.size.x * 0.7, shadow_height)), Color(0.0, 0.0, 0.0, 0.42))
	draw_rect(Rect2(Vector2(rect.position.x + rect.size.x * 0.22, shadow_y + shadow_height), Vector2(rect.size.x * 0.56, 2)), Color(glow.r, glow.g, glow.b, 0.18))
	if selected:
		draw_rect(Rect2(Vector2(rect.position.x + rect.size.x * 0.08, shadow_y - 4.0), Vector2(rect.size.x * 0.84, 4)), Color(glow.r, glow.g, glow.b, 0.32))


func _draw_room_foreground_occluders(behind_counter_objects: Array) -> void:
	if behind_counter_objects.is_empty():
		return
	_ensure_room_surface_draw_cache()
	if room_surface_slots_by_id_cache.is_empty() and room_surface_counters_by_id_cache.is_empty():
		return
	var support_ids: Dictionary = {}
	for object_value in behind_counter_objects:
		var object_data := object_value as Dictionary
		var slot := room_surface_slots_by_id_cache.get(str(object_data.get("slot_id", "")), {}) as Dictionary
		var support_id := str(slot.get("support_id", ""))
		if room_surface_counters_by_id_cache.has(support_id):
			support_ids[support_id] = true
	var ordered_supports := support_ids.keys()
	ordered_supports.sort()
	for support_id_value in ordered_supports:
		var support_id := str(support_id_value)
		var counter := room_surface_counters_by_id_cache.get(support_id, {}) as Dictionary
		_draw_counter_foreground_art(counter)


func _draw_authored_counter_foregrounds() -> void:
	_ensure_room_surface_draw_cache()
	for counter_value in room_foreground_counters_cache:
		var counter := counter_value as Dictionary
		if counter.get("foreground_art_id") == "bar_main_counter" and bar_interior != null and bar_interior.visible:
			continue
		_draw_counter_foreground_art(counter)


func _draw_counter_foreground_art(counter: Dictionary) -> bool:
	var art_id := str(counter.get("foreground_art_id", ""))
	var x0 := float(counter.get("x0", 0.0))
	var x1 := float(counter.get("x1", 0.0))
	var top_y := float(counter.get("top_y", 0.0))
	var front_y := float(counter.get("front_y", top_y))
	var front := Rect2(Vector2(x0, top_y), Vector2(x1 - x0, front_y - top_y))
	if not front.has_area():
		return false
	match art_id:
		"corner_store_register":
			draw_rect(front, Color("#20203c"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_CYAN, 3.0)
			for x in range(int(front.position.x) + 20, int(front.end.x) - 12, 38):
				draw_rect(Rect2(x, front.position.y + 10, 28, maxf(4.0, front.size.y - 20.0)), C_AMBER.darkened(0.18))
		"back_alley_crate_display":
			draw_rect(front, Color("#4a2d1f"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_AMBER.darkened(0.18), 3.0)
			for x in range(int(front.position.x) + 8, int(front.end.x), 42):
				draw_line(Vector2(x, front.position.y + 5), Vector2(x + 24, front.end.y - 5), Color("#2a1812"), 3.0)
		"motel_merchandise_counter", "motel_lobby_table":
			draw_rect(front, Color("#18161f"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_PINK.darkened(0.30), 3.0)
			draw_line(front.position + Vector2(8, front.size.y - 7), front.end - Vector2(8, 7), Color("#0e0c14"), 3.0)
		"bar_main_counter":
			draw_rect(front, Color("#3a1c16"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_AMBER.darkened(0.12), 4.0)
			for x in range(int(front.position.x) + 24, int(front.end.x), 80):
				draw_line(Vector2(x, front.position.y + 8), Vector2(x + 18, front.end.y - 8), Color("#24100d"), 3.0)
		"gas_station_staff_window":
			draw_rect(front, Color("#493116"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_AMBER.darkened(0.22), 2.0)
		"punchline_right_table":
			draw_rect(front, Color("#123c30"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), Color("#187452"), 4.0)
			draw_line(front.position + Vector2(12, front.size.y - 8), front.end - Vector2(12, 8), Color("#0b2b22"), 3.0)
		"jazz_bar":
			draw_rect(front, Color("#3b1f15"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_AMBER, 3.0)
			for x in range(int(front.position.x) + 16, int(front.end.x), 44):
				draw_rect(Rect2(x, front.position.y + 10, 26, maxf(3.0, front.size.y - 18.0)), Color("#21100d"))
		"kitty_champagne_bar":
			draw_rect(front, Color("#3a1932"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_PINK, 3.0)
			for x in range(int(front.position.x) + 18, int(front.end.x), 48):
				draw_circle(Vector2(x, front.position.y + front.size.y * 0.56), 4.0, C_YELLOW.darkened(0.10))
		"delta_right_table":
			draw_rect(front, Color("#362319"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_AMBER, 4.0)
			draw_line(front.position + Vector2(10, front.size.y - 9), front.end - Vector2(10, 9), Color("#21150f"), 3.0)
		"beach_towel_stall":
			draw_rect(front, Color("#6b4327"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_YELLOW.darkened(0.16), 3.0)
			for x in range(int(front.position.x) + 12, int(front.end.x), 34):
				draw_rect(Rect2(x, front.position.y + 8, 20, maxf(4.0, front.size.y - 16.0)), _cycle_color(x).darkened(0.25))
		"pawn_counter", "pawn_estate_shelf":
			draw_rect(front, Color("#4a2d1f"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_AMBER.darkened(0.20), 3.0)
			draw_line(front.position + Vector2(8, front.size.y - 6), front.end - Vector2(8, 6), Color("#241717"), 2.0)
		"grand_host_station":
			draw_rect(front, Color("#171225"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_AMBER.darkened(0.18), 3.0)
			draw_line(front.position + Vector2(8, front.size.y - 5), front.end - Vector2(8, 5), Color("#090914"), 2.0)
		"grand_table_left", "grand_table_right":
			draw_rect(front, Color("#123f30"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_AMBER.darkened(0.10), 4.0)
			draw_line(front.position + Vector2(20, front.size.y - 8), front.end - Vector2(20, 8), Color("#08231c"), 3.0)
		"grand_cage_teller_counter":
			draw_rect(front, Color("#2b1a25"))
			draw_line(front.position, Vector2(front.end.x, front.position.y), C_CYAN.darkened(0.24), 4.0)
			for tray_x in range(int(front.position.x) + 44, int(front.end.x) - 72, 112):
				draw_rect(Rect2(tray_x, front.position.y + 20, 72, 15), Color("#11131d"))
				draw_rect(Rect2(tray_x + 8, front.position.y + 23, 56, 5), C_AMBER.darkened(0.30))
		_:
			return false
	return true


func _color_for_object_type(object_type: String) -> Color:
	match object_type:
		"event":
			return C_PINK
		"travel":
			return C_ORANGE
		"item", "drink", "service", "shopkeeper", "lender", "character":
			return C_YELLOW
		"home_tenure":
			return C_AMBER
		"home_sleep":
			return C_CYAN
		"home_console":
			return C_CYAN
		"home_storage", "home_container":
			return C_TEAL
		"meta_bag", "meta_upgrade", "meta_trade_up", "meta_pawn_counter":
			return C_YELLOW
		"save", "load":
			return C_PURPLE_2
		_:
			return C_CYAN


func _draw_selected_object_frame(rect: Rect2, object_data: Dictionary) -> void:
	var frame := _clamp_board_rect(rect.grow(5.0))
	var phase := _object_animation_phase(object_data)
	var pulse := 0.30 + absf(sin(flicker * 4.8 + phase)) * 0.36
	VisualStyleScript.draw_object_focus(self,frame,pulse)


func _draw_object_label(rect: Rect2, label: String, object_type: String, disabled: bool, active: bool, object_data: Dictionary = {}) -> void:
	var text := label.strip_edges()
	if text.is_empty():
		return
	var label_rect := _resolved_label_rect_for_object(object_data, rect)
	if label_rect.size.x <= 0.0 or label_rect.size.y <= 0.0:
		return
	var color := _color_for_object_type(object_type)
	var alpha := 0.94 if active else 0.72
	if disabled:
		color = C_SOFT
		alpha = 0.56
	var font := get_theme_default_font()
	var text_width := label_rect.size.x - OBJECT_LABEL_TEXT_PADDING_X * 2.0
	var lines := _object_label_lines(text, font, OBJECT_LABEL_FONT_SIZE, text_width)
	for index in range(mini(2, lines.size())):
		var text_pos := label_rect.position + Vector2(OBJECT_LABEL_TEXT_PADDING_X, OBJECT_LABEL_BASELINE_Y + float(index) * OBJECT_LABEL_LINE_HEIGHT)
		draw_string(font, text_pos + Vector2(1.0, 1.0), lines[index], HORIZONTAL_ALIGNMENT_CENTER, text_width, OBJECT_LABEL_FONT_SIZE, Color(0.0, 0.0, 0.0, 0.80 if active else 0.58))
		draw_string(font, text_pos, lines[index], HORIZONTAL_ALIGNMENT_CENTER, text_width, OBJECT_LABEL_FONT_SIZE, Color(color.r, color.g, color.b, alpha))
	var rule_y := label_rect.end.y - 1.0 if label_rect.get_center().y < rect.get_center().y else label_rect.position.y + 1.0
	draw_line(
		Vector2(label_rect.position.x + 8.0, rule_y),
		Vector2(label_rect.end.x - 8.0, rule_y),
		Color(color.r, color.g, color.b, alpha * (0.28 if active else 0.10)),
		1
	)


func _centered_icon_rect(rect: Rect2, size: float, offset: Vector2 = Vector2.ZERO) -> Rect2:
	var icon_size := Vector2(size, size)
	return Rect2(rect.position + rect.size * 0.5 - icon_size * 0.5 + offset, icon_size)


func _draw_prop_underlight(rect: Rect2, color: Color, alpha: float) -> void:
	var base := rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.86)
	draw_circle(base, rect.size.x * 0.34, Color(color.r, color.g, color.b, alpha * 0.12))
	draw_rect(Rect2(base + Vector2(-rect.size.x * 0.28, -2), Vector2(rect.size.x * 0.56, 4)), Color(color.r, color.g, color.b, alpha * 0.34))


func _draw_prop_glints(rect: Rect2, color: Color, alpha: float) -> void:
	var points := [
		rect.position + Vector2(rect.size.x * 0.28, rect.size.y * 0.20),
		rect.position + Vector2(rect.size.x * 0.74, rect.size.y * 0.34),
		rect.position + Vector2(rect.size.x * 0.50, rect.size.y * 0.70),
	]
	for point in points:
		draw_circle(point, 2.0, Color(color.r, color.g, color.b, alpha * 0.78))
		draw_circle(point, 5.0, Color(color.r, color.g, color.b, alpha * 0.12))


func _draw_live_texture_icon(texture: Texture2D, icon_rect: Rect2, object_data: Dictionary, accent: Color, selected: bool, disabled: bool = false) -> void:
	var phase := _object_animation_phase(object_data)
	var bob := sin(flicker * (2.0 + fposmod(phase, 0.7)) + phase) * (1.35 if selected else 0.75)
	var live_rect := Rect2(icon_rect.position + Vector2(0.0, bob), icon_rect.size)
	var opacity := 0.46 if disabled else 1.0
	_draw_live_icon_backdrop(live_rect, accent, phase, selected, disabled)
	if _icon_glitch_active(phase) and not disabled:
		var glitch_rect := Rect2(live_rect.position + Vector2(2.0, 0.0), live_rect.size)
		draw_texture_rect(texture, glitch_rect, false, Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.28))
		glitch_rect.position += Vector2(-4.0, 1.0)
		draw_texture_rect(texture, glitch_rect, false, Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.22))
	draw_texture_rect(texture, live_rect, false, Color(1.0, 1.0, 1.0, opacity))
	_draw_live_icon_overlay(live_rect, accent, phase, selected, disabled)


func _draw_live_sprite_icon(icon_sprite: Dictionary, icon_rect: Rect2, object_data: Dictionary, accent: Color, selected: bool, disabled: bool = false) -> void:
	var phase := _object_animation_phase(object_data)
	var bob := sin(flicker * (2.0 + fposmod(phase, 0.7)) + phase) * (1.1 if selected else 0.55)
	var live_rect := Rect2(icon_rect.position + Vector2(0.0, bob), icon_rect.size)
	_draw_live_icon_backdrop(live_rect, accent, phase, selected, disabled)
	var sprite_texture := _texture_for_icon_sprite(icon_sprite, object_data, accent, maxi(1, roundi(maxf(live_rect.size.x, live_rect.size.y))))
	if _icon_glitch_active(phase) and not disabled:
		var pink_texture := _texture_for_icon_sprite(icon_sprite, object_data, C_PINK, maxi(1, roundi(maxf(live_rect.size.x, live_rect.size.y))))
		var cyan_texture := _texture_for_icon_sprite(icon_sprite, object_data, C_CYAN, maxi(1, roundi(maxf(live_rect.size.x, live_rect.size.y))))
		if pink_texture != null:
			draw_texture_rect(pink_texture, Rect2(live_rect.position + Vector2(2.0, 0.0), live_rect.size), false, Color(1.0, 1.0, 1.0, 0.72))
		if cyan_texture != null:
			draw_texture_rect(cyan_texture, Rect2(live_rect.position + Vector2(-2.0, 1.0), live_rect.size), false, Color(1.0, 1.0, 1.0, 0.66))
	if sprite_texture != null:
		draw_texture_rect(sprite_texture, live_rect, false, Color(1.0, 1.0, 1.0, 0.42 if disabled else 1.0))
	else:
		IconSpriteRendererScript.draw_canvas(self, icon_sprite, live_rect, accent)
	_draw_live_icon_overlay(live_rect, accent, phase, selected, disabled)


func _texture_for_icon_sprite(icon_sprite: Dictionary, object_data: Dictionary, accent: Color, texture_size: int) -> Texture2D:
	if icon_sprite.is_empty():
		return null
	var object_id := str(object_data.get("id", object_data.get("source_id", object_data.get("icon_key", "")))).strip_edges()
	if object_id.is_empty():
		object_id = "sprite"
	var cache_key := "%s|%d|%s|%d|%s" % [
		object_id,
		hash(icon_sprite),
		accent.to_html(true),
		texture_size,
		"high_contrast" if VisualStyleScript.high_contrast_enabled else "standard",
	]
	if icon_sprite_texture_cache.has(cache_key):
		return icon_sprite_texture_cache[cache_key] as Texture2D
	var texture := IconSpriteRendererScript.texture(icon_sprite, texture_size, accent, false)
	if icon_sprite_texture_cache.size() > 256:
		icon_sprite_texture_cache.clear()
	icon_sprite_texture_cache[cache_key] = texture
	return texture


func _draw_live_icon_backdrop(icon_rect: Rect2, accent: Color, phase: float, selected: bool, disabled: bool) -> void:
	var pulse := 0.08 + absf(sin(flicker * 3.6 + phase)) * (0.14 if selected else 0.08)
	if disabled:
		pulse *= 0.32
	draw_rect(icon_rect.grow(4.0), Color(accent.r, accent.g, accent.b, pulse * 0.24))
	draw_rect(Rect2(icon_rect.position + Vector2(3.0, icon_rect.size.y - 5.0), Vector2(icon_rect.size.x - 6.0, 2.0)), Color(accent.r, accent.g, accent.b, pulse * 1.55))
	if selected:
		draw_rect(icon_rect.grow(2.0), Color(C_YELLOW.r, C_YELLOW.g, C_YELLOW.b, 0.18 + pulse * 0.32), false, 1)


func _draw_live_icon_overlay(icon_rect: Rect2, accent: Color, phase: float, selected: bool, disabled: bool) -> void:
	var alpha_scale := 0.36 if disabled else 1.0
	var scan_y := icon_rect.position.y + fposmod(flicker * (18.0 + fposmod(phase * 7.0, 10.0)) + phase * 19.0, maxf(1.0, icon_rect.size.y))
	draw_rect(Rect2(icon_rect.position.x + 5.0, scan_y, icon_rect.size.x - 10.0, 2.0), Color(accent.r, accent.g, accent.b, 0.16 * alpha_scale))
	for i in range(3):
		var line_y := icon_rect.position.y + 7.0 + float(i) * icon_rect.size.y * 0.24
		draw_rect(Rect2(icon_rect.position.x + 5.0, line_y, icon_rect.size.x - 10.0, 1.0), Color(0.0, 0.0, 0.0, 0.18 * alpha_scale))
	var glitch_phase := fposmod(flicker * 6.5 + phase, 5.0)
	if glitch_phase < 0.18 and not disabled:
		var band_y := icon_rect.position.y + 6.0 + fposmod(phase * 31.0 + flicker * 42.0, maxf(1.0, icon_rect.size.y - 12.0))
		draw_rect(Rect2(icon_rect.position.x + 4.0, band_y, icon_rect.size.x - 8.0, 2.0), Color(C_PINK.r, C_PINK.g, C_PINK.b, 0.34))
		draw_rect(Rect2(icon_rect.position.x + 6.0, band_y + 2.0, icon_rect.size.x - 14.0, 1.0), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.30))
	var corner_alpha := (0.30 + absf(sin(flicker * 4.8 + phase)) * 0.36) * alpha_scale
	_draw_legacy_icon_corners(icon_rect, accent, corner_alpha, selected)


func _draw_legacy_icon_corners(icon_rect: Rect2, accent: Color, corner_alpha: float, selected: bool) -> void:
	VisualStyleScript.draw_focus_corners(self,icon_rect,accent,corner_alpha,selected)


func _icon_glitch_active(phase: float) -> bool:
	return fposmod(flicker * 3.8 + phase, 6.0) < 0.16


func _object_animation_phase(object_data: Dictionary) -> float:
	var key := str(object_data.get("id", object_data.get("source_id", object_data.get("icon_key", ""))))
	if key.is_empty():
		key = str(object_data)
	if object_animation_phase_cache.has(key):
		return float(object_animation_phase_cache.get(key, 0.0))
	var hash_value := 17
	for i in range(key.length()):
		hash_value = int(fposmod(float(hash_value * 31 + key.unicode_at(i)), 9973.0))
	var phase := float(hash_value) * 0.013
	if object_animation_phase_cache.size() > 512:
		object_animation_phase_cache.clear()
	object_animation_phase_cache[key] = phase
	return phase


func _prune_object_animation_phase_cache() -> void:
	var active_keys := {}
	for object_value in _active_scene_objects():
		if typeof(object_value) != TYPE_DICTIONARY:
			continue
		var object_data: Dictionary = object_value
		for key_field in ["id", "source_id", "icon_key"]:
			var key := str(object_data.get(key_field, "")).strip_edges()
			if not key.is_empty():
				active_keys[key] = true
	for key_value in object_animation_phase_cache.keys():
		var key := str(key_value)
		if not bool(active_keys.get(key, false)):
			object_animation_phase_cache.erase(key)
	_actors.prune_idle_profiles(active_keys)


func _draw_character_actor_member(object_data: Dictionary, actor: Dictionary, member: Dictionary, member_index: int, faceless: bool, foot: Vector2, scale_value: float, target: CanvasItem = null) -> void:
	_actors.draw_member(object_data, actor, member, member_index, faceless, foot, scale_value, target)


func _character_actor_style(member: Dictionary, actor: Dictionary, faceless: bool, idle_state: Dictionary) -> Dictionary:
	return _actors.member_style(member, actor, faceless, idle_state)


func _draw_item_prop(rect: Rect2, object_data: Dictionary, selected: bool, surface: String) -> void:
	var prop := str(object_data.get("prop", "")).strip_edges()
	if prop == "sand_pile":
		_draw_sand_pile_prop(rect, selected)
		return
	if prop == "bed":
		_draw_bed_prop(rect, selected)
		return
	var accent := C_YELLOW if selected else C_TEAL
	_draw_interactable_light(rect, accent, selected)
	var icon_rect := _centered_icon_rect(rect, 52.0, Vector2(0, -5))
	if not selected and not _generic_prop_has_art(object_data):
		_draw_item_surface(rect, surface, accent)
		_draw_legacy_icon_corners(icon_rect, accent, 0.56, false)
		draw_rect(Rect2(icon_rect.position + Vector2(3.0, icon_rect.size.y - 5.0), Vector2(icon_rect.size.x - 6.0, 2.0)), Color(accent, 0.24))
		return
	_draw_item_surface(rect, surface, accent if selected else C_SOFT)
	if not selected:
		icon_rect.position.y = rect.position.y + rect.size.y * 0.72 - icon_rect.size.y
	_draw_game_object_icon(object_data, icon_rect, accent, selected, bool(object_data.get("disabled", false)))


func _generic_prop_has_art(object_data: Dictionary) -> bool:
	if _object_icon_texture(object_data) != null:
		return true
	var sprite: Dictionary = object_data.get("icon_sprite", {})
	return not (sprite.get("shapes", []) as Array).is_empty()


func _draw_bed_prop(rect: Rect2, selected: bool) -> void:
	var accent := C_YELLOW if selected else C_CYAN
	_draw_interactable_light(rect, accent, selected)
	var frame := Rect2(rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.34), Vector2(rect.size.x * 0.84, rect.size.y * 0.44))
	draw_rect(frame, C_SHADOW)
	draw_rect(Rect2(frame.position + Vector2(5, 5), frame.size - Vector2(10, 10)), Color("#50315c"))
	draw_rect(Rect2(frame.position + Vector2(10, 9), Vector2(frame.size.x * 0.25, frame.size.y - 18)), Color("#d8c9b5"))
	draw_rect(Rect2(frame.position + Vector2(frame.size.x * 0.34, 9), Vector2(frame.size.x * 0.56, frame.size.y - 18)), Color("#6b3b73"))
	for stripe in range(3):
		var stripe_x := frame.position.x + frame.size.x * (0.48 + float(stripe) * 0.15)
		draw_rect(Rect2(stripe_x, frame.position.y + 11, 7, frame.size.y - 22), C_PINK_2.darkened(0.22))
	draw_line(frame.position + Vector2(0, frame.size.y), frame.position + Vector2(0, frame.size.y + 9), C_SHADOW, 4)
	draw_line(frame.position + Vector2(frame.size.x, frame.size.y), frame.position + Vector2(frame.size.x, frame.size.y + 9), C_SHADOW, 4)
	if selected:
		draw_rect(frame.grow(4), Color(accent.r, accent.g, accent.b, 0.82), false, 2)


func _draw_sand_pile_prop(rect: Rect2, selected: bool) -> void:
	var accent := C_YELLOW if selected else C_TEAL
	_draw_interactable_light(rect, accent, selected)
	var base := rect.position + Vector2(rect.size.x * 0.50, rect.size.y * 0.68)
	draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.76), Vector2(rect.size.x * 0.64, 6)), Color(0.0, 0.0, 0.0, 0.34))
	for i in range(5):
		var width := rect.size.x * (0.62 - float(i) * 0.08)
		var height := rect.size.y * (0.14 - float(i) * 0.012)
		var y := base.y - float(i) * rect.size.y * 0.07
		var color := Color("#c7833c") if i % 2 == 0 else Color("#d89b52")
		draw_rect(Rect2(Vector2(base.x - width * 0.5, y), Vector2(width, height)), color)
	draw_circle(base + Vector2(-rect.size.x * 0.12, -rect.size.y * 0.16), rect.size.x * 0.06, Color("#e2ac61"))
	draw_circle(base + Vector2(rect.size.x * 0.10, -rect.size.y * 0.11), rect.size.x * 0.045, Color("#f0bf70"))
	draw_rect(Rect2(base + Vector2(rect.size.x * 0.10, -rect.size.y * 0.30), Vector2(rect.size.x * 0.18, rect.size.y * 0.05)), Color(C_ORANGE.r, C_ORANGE.g, C_ORANGE.b, 0.78))
	draw_rect(Rect2(base + Vector2(rect.size.x * 0.15, -rect.size.y * 0.27), Vector2(rect.size.x * 0.05, rect.size.y * 0.09)), Color(C_WHITE.r, C_WHITE.g, C_WHITE.b, 0.80))
	if selected:
		draw_line(base + Vector2(-rect.size.x * 0.34, -rect.size.y * 0.02), base + Vector2(rect.size.x * 0.34, -rect.size.y * 0.09), accent, 2)


func _object_icon_texture(object_data: Dictionary) -> Texture2D:
	var path := str(object_data.get("asset_path", ""))
	if ItemIconArt.enabled:
		var item_id := str(object_data.get("source_id", ""))
		if item_id.is_empty():
			item_id = str(object_data.get("id", "")).trim_prefix("item:")
		path = ItemIconArt.path(path, item_id)
	return _texture_for_asset_path(path)


func _texture_for_asset_path(asset_path: String) -> Texture2D:
	var path := asset_path.strip_edges()
	if path.is_empty():
		return null
	if item_icon_texture_cache.has(path):
		return item_icon_texture_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		return _load_uncached_image_texture(path)
	var resource := ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_REUSE)
	var texture := resource as Texture2D
	_remember_item_icon_texture(path, texture)
	return texture


func _load_uncached_image_texture(path: String) -> Texture2D:
	var image := Image.new()
	if image.load(path) != OK:
		_remember_item_icon_texture(path, null)
		return null
	var image_texture := ImageTexture.create_from_image(image)
	_remember_item_icon_texture(path, image_texture)
	return image_texture


func _remember_item_icon_texture(path: String, texture: Texture2D) -> void:
	if item_icon_texture_cache.size() >= ITEM_ICON_TEXTURE_CACHE_LIMIT and not item_icon_texture_cache.has(path):
		item_icon_texture_cache.clear()
	item_icon_texture_cache[path] = texture


func _draw_game_object_icon(object_data: Dictionary, icon_rect: Rect2, accent: Color, selected: bool, disabled: bool = false) -> void:
	var icon_texture := _object_icon_texture(object_data)
	var icon_sprite: Dictionary = object_data.get("icon_sprite", {})
	if selected:
		if icon_texture != null:
			_draw_live_texture_icon(icon_texture, icon_rect, object_data, accent, true, disabled)
		else:
			_draw_live_sprite_icon(icon_sprite, icon_rect, object_data, accent, true, disabled)
		return
	if icon_texture == null:
		icon_texture = _texture_for_icon_sprite(icon_sprite, object_data, accent, maxi(1, roundi(maxf(icon_rect.size.x, icon_rect.size.y))))
	if icon_texture != null:
		draw_texture_rect(icon_texture, icon_rect, false, Color(1.0, 1.0, 1.0, 0.46 if disabled else 1.0))
	else:
		IconSpriteRendererScript.draw_canvas(self, icon_sprite, icon_rect, accent)


func _draw_item_surface(rect: Rect2, surface: String, accent: Color) -> void:
	var base_y := rect.position.y + rect.size.y * 0.72
	match surface:
		"fridge_shelf", "vending_slot":
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.10), Vector2(rect.size.x * 0.64, rect.size.y * 0.76)), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.10))
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.66), Vector2(rect.size.x * 0.60, 5)), C_SOFT.darkened(0.15))
			draw_line(rect.position + Vector2(rect.size.x * 0.24, rect.size.y * 0.16), rect.position + Vector2(rect.size.x * 0.24, rect.size.y * 0.80), Color(C_WHITE.r, C_WHITE.g, C_WHITE.b, 0.18), 1)
		"counter_case", "wire_cage", "door_case":
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.10, rect.size.y * 0.42), Vector2(rect.size.x * 0.80, rect.size.y * 0.34)), Color(C_CYAN.r, C_CYAN.g, C_CYAN.b, 0.13))
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.72), Vector2(rect.size.x * 0.76, 7)), C_SHADOW)
			draw_line(rect.position + Vector2(rect.size.x * 0.14, rect.size.y * 0.48), rect.position + Vector2(rect.size.x * 0.84, rect.size.y * 0.48), Color(C_WHITE.r, C_WHITE.g, C_WHITE.b, 0.30), 1)
		"folding_table", "card_table", "felt_table", "boss_table", "pool_table":
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.56), Vector2(rect.size.x * 0.84, rect.size.y * 0.18)), Color("#14533f"))
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.16, rect.size.y * 0.62), Vector2(rect.size.x * 0.68, 4)), Color("#1b8b63"))
			draw_line(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.76), rect.position + Vector2(rect.size.x * 0.10, rect.size.y * 0.94), C_SHADOW, 3)
			draw_line(rect.position + Vector2(rect.size.x * 0.82, rect.size.y * 0.76), rect.position + Vector2(rect.size.x * 0.90, rect.size.y * 0.94), C_SHADOW, 3)
		"bar_top", "lotto_counter":
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.04, rect.size.y * 0.60), Vector2(rect.size.x * 0.92, rect.size.y * 0.18)), Color("#422018"))
			draw_line(Vector2(rect.position.x + rect.size.x * 0.08, base_y), Vector2(rect.position.x + rect.size.x * 0.92, base_y), accent.darkened(0.18), 3)
		"bottle_shelf", "store_shelf":
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.10, rect.size.y * 0.72), Vector2(rect.size.x * 0.80, 5)), C_SHADOW)
			draw_line(Vector2(rect.position.x + rect.size.x * 0.12, base_y), Vector2(rect.position.x + rect.size.x * 0.88, base_y), accent.darkened(0.10), 3)
			for i in range(3):
				var x := rect.position.x + rect.size.x * (0.26 + float(i) * 0.20)
				draw_rect(Rect2(x, rect.position.y + rect.size.y * 0.30, 8, rect.size.y * 0.30), _cycle_color(int(x)).darkened(0.12))
				draw_rect(Rect2(x + 2, rect.position.y + rect.size.y * 0.22, 4, 6), C_AMBER)
		"box_stack", "trash_crate", "floor_stub":
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y * 0.56), Vector2(rect.size.x * 0.64, rect.size.y * 0.26)), Color("#57351a"))
			draw_line(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.62), rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.62), C_AMBER.darkened(0.18), 2)
		"bar_cart":
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.12, rect.size.y * 0.58), Vector2(rect.size.x * 0.76, 8)), C_AMBER.darkened(0.15))
			draw_line(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.68), rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.92), C_SHADOW, 3)
			draw_line(rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.68), rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.92), C_SHADOW, 3)
			draw_circle(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.94), 4, C_CYAN_2)
			draw_circle(rect.position + Vector2(rect.size.x * 0.78, rect.size.y * 0.94), 4, C_CYAN_2)
		_:
			draw_line(Vector2(rect.position.x + rect.size.x * 0.18, base_y), Vector2(rect.position.x + rect.size.x * 0.82, base_y), accent.darkened(0.28), 3)
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.22, rect.size.y * 0.68), Vector2(rect.size.x * 0.56, 6)), Color(0.0, 0.0, 0.0, 0.32))


func _draw_pressure_overlay() -> void:
	var level := clampi(suspicion_level, 0, 100)
	HeatFeedbackVisualsScript.draw_police_pressure(self, room_board_size, level, 0.0 if reduce_motion else flicker)
	if level >= 70:
		_silhouette(Vector2(846, 220), 1.4, Color("#05050b"))


func _draw_drunk_overlay() -> void:
	if drunk_effect_mode != "classic":
		return
	var level := clampi(drunk_level, 0, 100)
	if level < 12:
		return
	var normalized := clampf(float(level - 12) / 88.0, 0.0, 1.0)
	var alpha := 0.018 + pow(normalized, 1.25) * 0.070
	draw_rect(Rect2(Vector2.ZERO, room_board_size), Color(0.08, 0.04, 0.13, alpha))
	var spacing := 18
	var phase := int(fmod(flicker * 10.0, float(spacing)))
	for y in range(-spacing + phase, BOARD_SIZE.y + spacing, spacing):
		var color := C_PINK_2 if int(y / spacing) % 2 == 0 else C_CYAN
		draw_rect(Rect2(0, y, room_board_size.x, 2), Color(color.r, color.g, color.b, alpha * 1.55))
		if level >= 45:
			draw_rect(Rect2(0, y + 6, room_board_size.x, 1), Color(color.r, color.g, color.b, alpha * 0.85))


func _silhouette(pos: Vector2, scale_value: float, color: Color) -> void:
	draw_circle(pos + Vector2(0, -42) * scale_value, 15 * scale_value, color)
	draw_rect(Rect2(pos.x - 18 * scale_value, pos.y - 30 * scale_value, 36 * scale_value, 58 * scale_value), color)
	draw_rect(Rect2(pos.x - 30 * scale_value, pos.y - 14 * scale_value, 12 * scale_value, 48 * scale_value), color)
	draw_rect(Rect2(pos.x + 18 * scale_value, pos.y - 14 * scale_value, 12 * scale_value, 48 * scale_value), color)


func _card_back(rect: Rect2) -> void:
	draw_rect(rect, C_SOFT)
	draw_rect(Rect2(rect.position + Vector2(3, 3), rect.size - Vector2(6, 6)), C_PINK)
	draw_rect(Rect2(rect.position + Vector2(8, 8), rect.size - Vector2(16, 16)), C_PURPLE)


func _neon_text(text: String, pos: Vector2, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	draw_string(font, pos + Vector2(2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color.r, color.g, color.b, 0.3))
	draw_string(font, pos + Vector2(-2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color.r, color.g, color.b, 0.3))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _cycle_color(seed: int) -> Color:
	var colors := [C_PINK, C_CYAN, C_TEAL, C_YELLOW, C_PURPLE_2, C_ORANGE]
	return colors[abs(seed) % colors.size()]
