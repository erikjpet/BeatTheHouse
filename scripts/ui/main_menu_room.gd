extends Control

signal pool_practice_visibility_changed

const BarArt := preload("res://scripts/ui/bar_interior_art.gd")
const PoolView := preload("res://scripts/ui/dive_bar/bar_pool_view.gd")
const RoomGuide := preload("res://scripts/ui/rooms/room_object_guide.gd")
const BottleRewards := preload("res://scripts/ui/dive_bar/dive_bar_rewards.gd")
const Logo := preload("res://assets/art/ui/beat_the_house_logo.png")

const ENVIRONMENT_ID := "bar"
const FRAME_SIZE := Vector2(1935, 915)
const LOGO_SIZE := Vector2(454, 138)
const ROOM_OFFSET := Vector2(0, 112)
const REDRAW_INTERVAL := 1.0 / 60.0
const BOTTLE_SWIPE_SLOP := 6.0
const BOTTLE_SAVE_QUIET_MS := 115
const BOTTLE_SAVE_LIMIT_MS := 1200
const PORTRAIT_SHELF_BOUNDS := Rect2(ROOM_OFFSET + BarArt.ART_ORIGIN + Vector2(65, 96), Vector2(765, 322))

# Match hit targets to fixture silhouettes.
const DOOR_DRAWING := Rect2(103, 101, 275, 329)
const START_DOOR := Rect2(82, 52, 301, 378)
const LEDGER := [Vector2(480, 319), Vector2(646, 319), Vector2(661, 358), Vector2(462, 358)]
const FIXTURES := {
	"play": START_DOOR,
	"daily": Rect2(960, 263, 112, 66),
	"setup": Rect2(462, 319, 199, 39),
	"lessons": Rect2(1350, 508, 290, 76),
	"pool": Rect2(1265, 368, 350, 107),
	"home": Rect2(1192, 246, 80, 126),
	"inventory": Rect2(1090, 505, 127, 86),
	"career": Rect2(1373, 102, 181, 96),
	"settings": Rect2(1704, 145, 74, 80),
	"games": Rect2(1672, 237, 107, 183),
	"environments": Rect2(418, 75, 212, 24),
	"shelf": Rect2(697, 58, 154, 31),
}
const LABEL_ANCHORS := {
	"exit": Vector2(47, 589),
	"setup": Vector2(546, 509),
	"daily": Vector2(1040, 462),
	"home": Vector2(1240, 337),
	"inventory": Vector2(1157, 729),
	"career": Vector2(1464, 194),
	"settings": Vector2(1753, 226),
	"games": Vector2(1790, 558),
	"pool": Vector2(1475, 469),
	"lessons": Vector2(1510, 732),
	"environments": Vector2(522, 179),
	"shelf": Vector2(774, 185),
}

var stage := Control.new()
var navigation := Control.new()
var logo_mount := VBoxContainer.new()
var logo := TextureRect.new()
var room := BarArt.new()
var _furniture := PaintNode.new()
var _menu_fixtures := PaintNode.new()
var _focus_shade := Node2D.new()
var _fixture_labels := PaintNode.new()
var _bottle_rewards := BottleRewards.new()
var _object_card := RoomInfoCard.new()
var _actions: Dictionary = {}
var _pool_view: PoolView
var _focused_fixture := ""
var _mouse_position := BarArt.NO_POINTER
var _pool_pointer := BarArt.NO_POINTER
var _layout_changed := false
var _last_focus: Button
var _start_inscription := "START RUN"
var _start_hint := "Begin a new run"
var _font_scale := 1.0
var _portrait := false
var _portrait_shelf: Control
var _reduce_motion := false
var _redraw_elapsed := 0.0
var _camera_tween: Tween
var _camera_fixture := ""
var _camera_blend := 0.0
var _camera_subject := FRAME_SIZE * 0.5
var _label_rects: Dictionary = {}
var _collection: MetaCollectionService
var _falling_rewards: Dictionary = {}
var _pending_bottle_drops: Array[int] = []
var _pending_bottle_landings: Dictionary[int, Vector2] = {}
var _bottle_batch_started_ms := 0
var _last_bottle_drop_ms := 0
var _bottle_touch := -1
var _bottle_touch_start := Vector2.ZERO
var _bottle_touch_previous := Vector2.ZERO
var _bottle_touch_swiping := false
var _bottles_swiped := 0


func configure_bottle_game(collection: MetaCollectionService) -> void:
	_save_bottle_batch()
	_collection = collection
	room.bottle_label_count = collection.dive_bar_bottles_dropped() if collection != null else 0
	room.register_change_cents = collection.dive_bar_change_cents() if collection != null else 0
	room.refresh_shelf_labels()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_PASS
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	stage.size = FRAME_SIZE
	add_child(stage)
	stage.add_child(room)
	room.fit_room(Rect2(ROOM_OFFSET, BarArt.ART_SIZE))
	room.layer_numbered_bottles_behind_counter()
	room.numbered_bottles_dropped.connect(_on_bottles_dropped)
	room.numbered_bottle_landed.connect(_on_bottle_landed)
	_furniture.art = _draw_furniture
	stage.add_child(_furniture)
	_menu_fixtures.position = ROOM_OFFSET
	_menu_fixtures.art = _draw_menu_fixtures
	_menu_fixtures.ink.merge_at_once = true
	stage.add_child(_menu_fixtures)
	stage.add_child(_focus_shade)
	_focus_shade.hide()
	_focus_shade.modulate.a = 0.0
	_focus_shade.draw.connect(func() -> void:
		_focus_shade.draw_rect(Rect2(Vector2.ZERO, FRAME_SIZE), Color(0.0, 0.0, 0.0, 0.24))
	)
	stage.add_child(logo_mount)
	logo_mount.position = Vector2(36, 5)
	logo_mount.mouse_filter = MOUSE_FILTER_IGNORE
	logo.texture = Logo
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = LOGO_SIZE
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	logo_mount.add_child(logo)
	navigation.mouse_filter = MOUSE_FILTER_IGNORE
	navigation.size = FRAME_SIZE
	stage.add_child(navigation)
	_fixture_labels.art = _draw_fixture_labels
	_fixture_labels.ink.merge_at_once = true
	add_child(_fixture_labels)
	_bottle_rewards.stage = stage
	_bottle_rewards.room = room
	_bottle_rewards.home_position = _home_reward_position
	add_child(_bottle_rewards)
	_object_card.hide()
	add_child(_object_card)
	_object_card.action_button.pressed.connect(_activate_focused_fixture)
	navigation.visibility_changed.connect(_refresh_object_card)
	get_window().focus_exited.connect(_finish_bottle_batch)
	visibility_changed.connect(_on_menu_visibility_changed)
	add_action("shelf", "Bottle Shelf", "Swipe or tap bottles for change and prizes. 100¢ earns 1 Gold.", "Back to Shelf", Callable())
	resized.connect(_fit_stage)
	_fit_stage()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_finish_bottle_batch()


func _exit_tree() -> void:
	_save_bottle_batch(false)


func _on_menu_visibility_changed() -> void:
	if not is_visible_in_tree():
		_finish_bottle_batch()


func _fit_stage() -> void:
	if _portrait:
		var unit := maxf(0.01, _portrait_shelf.size.x / PORTRAIT_SHELF_BOUNDS.size.x)
		var height := ceilf(PORTRAIT_SHELF_BOUNDS.size.y * unit)
		_portrait_shelf.custom_minimum_size.y = height
		stage.scale = Vector2.ONE * unit
		stage.position = -PORTRAIT_SHELF_BOUNDS.position * unit
		_layout_changed = true
		queue_redraw()
		return
	var fit := minf(size.x / FRAME_SIZE.x, size.y / FRAME_SIZE.y)
	var base_scale := maxf(0.01, fit)
	stage.scale = Vector2.ONE * base_scale * (1.0 + 0.038 * _camera_blend)
	var drift := (FRAME_SIZE * 0.5 - _camera_subject) * base_scale * 0.054 * _camera_blend
	drift = drift.clamp(Vector2(-19.0, -14.0), Vector2(19.0, 14.0))
	stage.position = (size - FRAME_SIZE * stage.scale) * 0.5 + drift
	_layout_changed = true
	_pool_pointer = BarArt.NO_POINTER
	if logo_mount.get_parent() == stage:
		logo_mount.position = (Vector2(28, 12) - stage.position) / stage.scale
		logo_mount.scale = Vector2.ONE * 0.79 / stage.scale.x
	_update_label_positions()
	_position_object_card()
	queue_redraw()


func _refresh_object_card() -> void:
	var fixture: FixtureButton = _actions.get(_focused_fixture)
	var show_card := fixture != null and navigation.is_visible_in_tree()
	var camera_fixture := _focused_fixture if show_card else ""
	if camera_fixture != _camera_fixture:
		_camera_fixture = camera_fixture
		_move_camera(fixture if show_card else null)
	_object_card.visible = show_card
	if show_card:
		_object_card.show_fixture(fixture, "Game" if _focused_fixture == "pool" else "Menu")
		_position_object_card()
	_fixture_labels.visible = navigation.is_visible_in_tree() and not _portrait
	_bottle_rewards.visible = _bottle_shelf_interactive()
	_update_label_positions()


func _move_camera(fixture: FixtureButton) -> void:
	if _camera_tween != null:
		_camera_tween.kill()
	var subject := fixture.get_rect().get_center() if fixture != null else _camera_subject
	var strength := 1.0 if fixture != null else 0.0
	if _reduce_motion:
		_camera_blend = 0.0
		_object_card.modulate.a = 1.0
		_focus_shade.visible = fixture != null
		_focus_shade.modulate.a = strength
		_fit_stage()
		return
	_focus_shade.show()
	_camera_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_camera_tween.tween_property(self, "_camera_subject", subject, 0.36)
	_camera_tween.tween_property(self, "_camera_blend", strength, 0.36)
	_camera_tween.tween_property(_focus_shade, "modulate:a", strength, 0.26)
	_camera_tween.tween_method(func(_weight: float) -> void: _fit_stage(), 0.0, 1.0, 0.36)
	if fixture != null:
		_object_card.modulate.a = 0.0
		_camera_tween.tween_property(_object_card, "modulate:a", 1.0, 0.22)
	else:
		_camera_tween.chain().tween_callback(_focus_shade.hide)
		_object_card.modulate.a = 1.0


func _update_label_positions() -> void:
	_label_rects.clear()
	if not _fixture_labels.visible or _portrait:
		return
	var font := get_theme_default_font()
	var point_size := _fixture_label_font_size()
	for id: String in LABEL_ANCHORS:
		var fixture: FixtureButton = _actions.get(id)
		if fixture == null or not fixture.visible:
			continue
		var width := minf(maxf(1.0, size.x - 16.0), ceilf(font.get_string_size(fixture.title, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x) + 16.0)
		var extent := Vector2(width, point_size + 8.0)
		var anchor: Vector2 = stage.position + LABEL_ANCHORS[id] * stage.scale
		var top_left := (anchor - extent * 0.5).clamp(Vector2(8, 8), (size - extent - Vector2(8, 8)).max(Vector2(8, 8)))
		_label_rects[id] = Rect2(top_left.round(), extent)
	_fixture_labels.queue_redraw()


func _fixture_label_font_size() -> int:
	return roundi(clampf(stage.scale.x * 21.0, 11.0, 16.0) * minf(_font_scale, 1.2))


func _draw_fixture_labels(ink: PaintLayers) -> void:
	ink.invalidate()
	ink.still("labels", null, _paint_fixture_labels.bind(ink))


func _paint_fixture_labels(ink: PaintLayers) -> void:
	var font := get_theme_default_font()
	var point_size := _fixture_label_font_size()
	for id: String in _label_rects:
		var fixture: FixtureButton = _actions[id]
		var rect: Rect2 = _label_rects[id]
		var active := fixture.emphasized or rect.has_point(_mouse_position)
		var accent := RoomGuide.tint(not fixture.disabled, active, fixture.high_contrast)
		if not active and not fixture.high_contrast:
			accent = Color("#dabc9d") if not fixture.disabled else Color("#9e9290")
		var fill := Color("#29202a") if not active else Color("#25353a")
		var bounds := Rect2(stage.position + fixture.position * stage.scale, fixture.size * stage.scale)
		var anchor := rect.get_center()
		var target := anchor.clamp(bounds.position, bounds.end)
		var offset := (target - anchor).limit_length(25.0)
		if not rect.has_point(anchor + offset):
			ink.draw_line(anchor, anchor + offset, Color(accent, 0.65), 1.0, true)
			ink.draw_circle(anchor + offset, 1.4, accent, true, -1.0, true)
		ink.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color("#171219", 0.75))
		ink.draw_rect(rect, fill)
		ink.draw_line(rect.position, Vector2(rect.end.x, rect.position.y), Color(accent, 0.83 if active else 0.61), 1.0)
		ink.draw_circle(rect.position + Vector2(4, 4), 0.8, accent, true, -1.0, true)
		ink.draw_circle(Vector2(rect.end.x - 4, rect.position.y + 4), 0.8, accent, true, -1.0, true)
		var baseline := rect.get_center().y + (font.get_ascent(point_size) - font.get_descent(point_size)) * 0.5
		ink.draw_string(font, Vector2(rect.position.x + 3.0, baseline), fixture.title,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 6.0, point_size, Color("#fff0d7") if not active else Color.WHITE)


func _position_object_card() -> void:
	var fixture: FixtureButton = _actions.get(_focused_fixture)
	if fixture == null or not _object_card.visible:
		return
	const MARGIN := Vector2(8.0, 8.0)
	var available := (size - MARGIN * 2.0).max(Vector2.ONE)
	var fit := minf(1.25 * _font_scale, minf(available.x / _object_card.size.x, available.y / _object_card.size.y))
	_object_card.scale = Vector2.ONE * fit
	var extent := _object_card.size * fit
	var bounds := Rect2(stage.position + fixture.position * stage.scale, fixture.size * stage.scale)
	var at := Vector2(bounds.get_center().x - extent.x * 0.5, bounds.position.y - extent.y - MARGIN.y)
	if fixture.primary:
		at = Vector2(bounds.end.x + MARGIN.x, bounds.get_center().y - extent.y * 0.5)
	elif at.y < MARGIN.y or Rect2(get_global_position() + at, extent).intersects(logo_mount.get_global_rect()):
		at.y = bounds.end.y + MARGIN.y
	var limit := (size - extent - MARGIN).max(MARGIN)
	var best := at.clamp(MARGIN, limit)
	var mask_area := INF
	for point: Vector2 in [at, Vector2(bounds.position.x - extent.x - 8.0, at.y),
			Vector2(bounds.end.x + 8.0, bounds.get_center().y - extent.y * 0.5),
			Vector2(at.x, bounds.end.y + 24.0)]:
		var candidate := Rect2(point.clamp(MARGIN, limit), extent)
		var overlap := 0.0
		for label: Rect2 in _label_rects.values():
			overlap += candidate.intersection(label.grow(3.0)).get_area()
		overlap += candidate.intersection(logo_mount.get_global_rect()).get_area()
		if overlap < mask_area:
			best = candidate.position
			mask_area = overlap
	_object_card.position = best.round()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#171a25"))
	if _portrait:
		return
	var floor_y := stage.position.y + (ROOM_OFFSET.y + BarArt.ART_SIZE.y) * stage.scale.y
	if floor_y < size.y:
		draw_rect(Rect2(0, maxf(0.0, floor_y), size.x, size.y - maxf(0.0, floor_y)), Color("#30252b"))


func _draw_furniture(ink: PaintLayers) -> void:
	for plane in [BarArt.FurnitureDepth.COUNTER, BarArt.FurnitureDepth.POOL, BarArt.FurnitureDepth.CARDS]:
		room.draw_furniture(ink, plane)


func _input(event: InputEvent) -> void:
	if not _bottle_shelf_interactive():
		_mouse_position = BarArt.NO_POINTER
		_bottle_touch = -1
		return
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		_set_menu_pointer(get_global_transform_with_canvas().affine_inverse() * event.position)
	elif event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT and (_bottle_touch >= 0 or (event.pressed and _can_start_bottle_touch(event.position))):
			get_viewport().set_input_as_handled()
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventScreenTouch:
			_set_menu_pointer(BarArt.NO_POINTER)
			_bottle_touch_button(event)
		elif event is InputEventScreenDrag and event.index == _bottle_touch:
			_drag_bottles(event.position)
			get_viewport().set_input_as_handled()


func _bottle_shelf_interactive() -> bool:
	if pool_practice_open():
		return false
	return _portrait_shelf != null and _portrait_shelf.is_visible_in_tree() if _portrait else navigation.is_visible_in_tree()


func _set_menu_pointer(point: Vector2) -> void:
	var previous := _mouse_position
	_mouse_position = point
	for label: Rect2 in _label_rects.values():
		if label.has_point(previous) != label.has_point(point):
			_fixture_labels.queue_redraw()
			break


func _bottle_touch_button(event: InputEventScreenTouch) -> void:
	if event.pressed and not event.canceled:
		if _bottle_touch >= 0 or not _can_start_bottle_touch(event.position):
			return
		_bottle_touch = event.index
		_bottle_touch_start = event.position
		_bottle_touch_previous = event.position
		_bottle_touch_swiping = false
		_bottles_swiped = 0
	elif _bottle_touch == event.index:
		if not event.canceled:
			_drag_bottles(event.position)
			if not _bottle_touch_swiping:
				room.tap_numbered_bottle(_bottle_point(_bottle_touch_start), 5.0)
		_bottle_touch = -1
	else:
		return
	get_viewport().set_input_as_handled()


func _drag_bottles(point: Vector2) -> void:
	if not _bottle_touch_swiping and point.distance_squared_to(_bottle_touch_start) < BOTTLE_SWIPE_SLOP * BOTTLE_SWIPE_SLOP:
		return
	_bottle_touch_swiping = true
	_bottles_swiped = room.brush_numbered_bottles(_bottle_point(_bottle_touch_previous), _bottle_point(point), _bottles_swiped)
	_bottle_touch_previous = point


func _bottle_point(viewport_point: Vector2) -> Vector2:
	return room.get_global_transform_with_canvas().affine_inverse() * viewport_point - BarArt.ART_ORIGIN


func _can_start_bottle_touch(viewport_point: Vector2) -> bool:
	if not room.bottle_shelf_contains(_bottle_point(viewport_point)):
		return false
	if _portrait:
		var at_shelf := _portrait_shelf.get_global_transform_with_canvas().affine_inverse() * viewport_point
		return Rect2(Vector2.ZERO, _portrait_shelf.size).has_point(at_shelf)
	var at := get_global_transform_with_canvas().affine_inverse() * viewport_point
	var card_point := _object_card.get_global_transform_with_canvas().affine_inverse() * viewport_point
	if not Rect2(Vector2.ZERO, size).has_point(at) or (_object_card.visible and Rect2(Vector2.ZERO, _object_card.size).has_point(card_point)):
		return false
	for label: Rect2 in _label_rects.values():
		if label.has_point(at):
			return false
	for fixture: FixtureButton in _actions.values():
		if fixture.is_visible_in_tree() and fixture._has_point(fixture.get_global_transform_with_canvas().affine_inverse() * viewport_point):
			return false
	return true


func _gui_input(event: InputEvent) -> void:
	_brush_pool_on_mouse_motion(event)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and navigation.is_visible_in_tree():
		for id: String in _label_rects:
			if _label_rects[id].has_point(event.position):
				_inspect_action(id)
				accept_event()
				return
		var art_pointer: Vector2 = (event.position - stage.position) / stage.scale - ROOM_OFFSET - BarArt.ART_ORIGIN
		if room.tap_numbered_bottle(art_pointer) or close_room_focus():
			accept_event()


func _room_mouse_position() -> Vector2:
	if _bottle_touch >= 0 or not navigation.is_visible_in_tree() or pool_practice_open() or not Rect2(Vector2.ZERO, size).has_point(_mouse_position):
		return BarArt.NO_POINTER
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered == self or (hovered != null and navigation.is_ancestor_of(hovered)):
		return _mouse_position
	return BarArt.NO_POINTER


func _brush_pool_on_mouse_motion(event: InputEvent) -> void:
	if not event is InputEventMouseMotion or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var pointer := _room_mouse_position()
	if pointer != BarArt.NO_POINTER and _pool_pointer != BarArt.NO_POINTER and _focused_fixture.is_empty():
		var origin := ROOM_OFFSET + BarArt.ART_ORIGIN
		room.brush_pool(((_pool_pointer - stage.position) / stage.scale) - origin,
			((pointer - stage.position) / stage.scale) - origin)
	_pool_pointer = pointer


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if room.advance_pool(delta):
		_furniture.queue_redraw()
		if _pool_view != null:
			_pool_view.refresh()
	var pointer := _room_mouse_position()
	if pointer != BarArt.NO_POINTER:
		pointer = (pointer - stage.position) / stage.scale
		if _focused_fixture == "pool":
			var pool_button: FixtureButton = _actions["pool"]
			pool_button.tooltip_text = room.pool_hint(pointer - ROOM_OFFSET - BarArt.ART_ORIGIN, true, "") if pool_button.is_hovered() else ""
	else:
		_pool_pointer = BarArt.NO_POINTER
	room.advance(delta, pointer, _layout_changed)
	_layout_changed = false
	_redraw_elapsed += delta
	if _redraw_elapsed >= REDRAW_INTERVAL:
		_redraw_elapsed = fmod(_redraw_elapsed, REDRAW_INTERVAL)
		room.redraw_menu_art()
		_furniture.queue_redraw()
	_save_bottle_batch_when_due()


func _on_bottles_dropped(indices: Array[int]) -> void:
	if _collection == null:
		room.bottle_label_count += indices.size()
		return
	_last_bottle_drop_ms = Time.get_ticks_msec()
	if _pending_bottle_drops.is_empty():
		_bottle_batch_started_ms = _last_bottle_drop_ms
	_pending_bottle_drops.append_array(indices)


func _save_bottle_batch_when_due() -> void:
	if _pending_bottle_drops.is_empty():
		return
	var now := Time.get_ticks_msec()
	var quiet := _bottle_touch < 0 and now - _last_bottle_drop_ms >= BOTTLE_SAVE_QUIET_MS
	if quiet or now - _bottle_batch_started_ms >= BOTTLE_SAVE_LIMIT_MS:
		_save_bottle_batch()


func _finish_bottle_batch() -> void:
	_bottle_touch = -1
	_save_bottle_batch()


func _save_bottle_batch(present_rewards := true) -> void:
	if _pending_bottle_drops.is_empty():
		return
	var indices := _pending_bottle_drops
	var landings := _pending_bottle_landings
	_pending_bottle_drops = []
	_pending_bottle_landings = {}
	var result := _collection.record_dive_bar_bottles(indices.size())
	if not result.ok:
		if present_rewards:
			_bottle_rewards.notify_save_failure()
		return
	if not present_rewards:
		return
	room.bottle_label_count = result.count
	for reward: Dictionary in result.rewards:
		var index := indices[int(reward.drop_offset)]
		if landings.has(index):
			reward["point"] = landings[index]
		else:
			_falling_rewards[index] = reward
		_bottle_rewards.queue_reward(reward)


func _on_bottle_landed(index: int, point: Vector2, fall_energy: float) -> void:
	var landing := ROOM_OFFSET + point
	var reward: Dictionary = _falling_rewards.get(index, {})
	_falling_rewards.erase(index)
	if index in _pending_bottle_drops:
		_pending_bottle_landings[index] = landing
	_bottle_rewards.shatter(landing, index, fall_energy, reward)


func _home_reward_position() -> Vector2:
	if _portrait:
		return _portrait_shelf.size * Vector2(0.91, 0.35)
	var fixture: FixtureButton = _actions.get("home")
	var point := fixture.get_rect().get_center() if fixture != null else FRAME_SIZE * 0.68
	return stage.position + point * stage.scale


func _draw_menu_fixtures(ink: PaintLayers) -> void:
	ink.invalidate()
	ink.still("fixtures", null, func() -> void:
		_draw_start_door(ink)
		_draw_ledger(ink)
		_draw_phone(ink)
		_draw_travel_bag(ink)
		_draw_records_board(ink))


func _draw_start_door(art: PaintLayers) -> void:
	var axes := START_DOOR.size / DOOR_DRAWING.size
	var scale_door := Transform2D(0.0, axes, 0.0, START_DOOR.position - DOOR_DRAWING.position * axes)
	art.draw_set_transform_matrix(scale_door)
	var frame := DOOR_DRAWING
	var x := frame.position.x
	var y := frame.position.y
	var w := frame.size.x
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 5, 428), Vector2(x + w - 3, 428), Vector2(x + w + 2, 470), Vector2(x - 20, 470),
	]), Color("#9a6243", 0.29))
	art.draw_rect(frame, Color("#1b1b29"))
	art.draw_rect(frame.grow(-5), Color("#503639"))
	art.draw_rect(Rect2(x + 10, y + 7, w - 20, 5), Color("#a47663"))
	art.draw_rect(Rect2(x + 16, y + 91, w - 32, 228), Color("#886056"))
	art.draw_rect(Rect2(x + 25, y + 94, w - 50, 221), Color("#241b25"))
	art.draw_rect(Rect2(x + 172, y + 111, 66, 190), Color("#a06549"))
	art.draw_rect(Rect2(x + 178, y + 122, 42, 162), Color("#472f36"))
	art.draw_rect(Rect2(x + 186, y + 137, 21, 39), Color("#d49958"))
	art.draw_rect(Rect2(x + 190, y + 142, 13, 26), Color("#ffcd83"))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 87, y + 314), Vector2(x + w - 27, y + 314),
		Vector2(x + 215, y + 265), Vector2(x + 181, y + 265),
	]), Color("#93624d"))
	for step in range(4):
		var step_y := y + 275.0 + step * 11.0
		art.draw_line(Vector2(x + 126 - step * 12, step_y), Vector2(x + 224 + step * 5, step_y), Color("#c28a64"), 2.0)
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 26, y + 100), Vector2(x + 111, y + 117),
		Vector2(x + 111, y + 295), Vector2(x + 26, y + 315),
	]), Color("#74464a"))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 37, y + 117), Vector2(x + 98, y + 129),
		Vector2(x + 98, y + 234), Vector2(x + 37, y + 242),
	]), Color("#422c3a"))
	art.draw_rect(Rect2(x + 91, y + 247, 10, 5), Color("#e9ac68"))
	art.draw_rect(Rect2(x + 15, y + 318, w - 30, 8), Color("#b48268"))
	var marquee := Rect2(x + 13, y + 20, w - 26.0, 65)
	art.draw_rect(marquee, Color("#a16d54"))
	art.draw_rect(marquee.grow(-3), Color("#3b272c"))
	_draw_centered_art_text(art, _start_inscription, Rect2(marquee.position, Vector2(marquee.size.x, 46)), 48, Color("#ffdfa6"))
	_draw_centered_art_text(art, _start_hint, Rect2(marquee.position + Vector2(0, 43), Vector2(marquee.size.x, 20)), 20, Color("#f1d6b8"))
	art.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_ledger(art: PaintLayers) -> void:
	art.draw_colored_polygon(PackedVector2Array(LEDGER), Color("#704d58"))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(487, 321), Vector2(550, 323), Vector2(548, 351), Vector2(472, 352),
	]), Color("#e6d1a7"))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(555, 323), Vector2(640, 321), Vector2(651, 352), Vector2(552, 351),
	]), Color("#eddbb9"))
	_draw_centered_art_text(art, "RUN SETUP", Rect2(551, 324, 93, 27), 13, Color("#5a3c36"))
	for row in range(3):
		var at := Vector2(486 - row * 3, 331 + row * 7)
		art.draw_line(at, at + Vector2(46 + row * 3, 0), Color("#967364"), 1.0)


func _draw_phone(art: PaintLayers) -> void:
	var bounds: Rect2 = FIXTURES["home"]
	art.draw_rect(bounds.grow(3), Color("#1c1c29"))
	art.draw_rect(bounds, Color("#68505a"))
	art.draw_rect(bounds.grow(-5), Color("#363542"))
	art.draw_rect(Rect2(1208, 255, 47, 22), Color("#b8946e"))
	_draw_centered_art_text(art, "CAB", Rect2(1208, 255, 47, 22), 15, Color("#2b2831"))
	art.draw_rect(Rect2(1205, 286, 14, 56), Color("#191b25"))
	for y: int in [284, 327]:
		art.draw_rect(Rect2(1202, y, 20, 16), Color("#4d4854"))
	art.draw_circle(Vector2(1243, 310), 14, Color("#b18d69"))
	art.draw_circle(Vector2(1243, 310), 8, Color("#2f2a37"))
	art.draw_polyline(PackedVector2Array([
		Vector2(1209, 338), Vector2(1212, 355), Vector2(1226, 359), Vector2(1239, 343),
	]), Color("#9f8080"), 2.0)


func _draw_travel_bag(art: PaintLayers) -> void:
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(1090, 578), Vector2(1192, 577), Vector2(1223, 596), Vector2(1110, 601),
	]), Color("#181824", 0.68))
	art.draw_colored_polygon(PackedVector2Array([
		Vector2(1102, 532), Vector2(1131, 515), Vector2(1196, 519), Vector2(1214, 547),
		Vector2(1214, 585), Vector2(1095, 585), Vector2(1095, 547),
	]), Color("#563745"))
	art.draw_rect(Rect2(1096, 547, 117, 31), Color("#87545b"))
	art.draw_rect(Rect2(1133, 507, 39, 11), Color("#96706a"))
	for x: float in [1118, 1181]:
		art.draw_rect(Rect2(x, 528, 8, 54), Color("#63414a"))
		art.draw_rect(Rect2(x - 2, 554, 12, 9), Color("#ca9a68"))


func _draw_records_board(art: PaintLayers) -> void:
	var bounds: Rect2 = FIXTURES["career"]
	art.draw_rect(bounds.grow(3), Color("#1a1b29"))
	art.draw_rect(bounds, Color("#845e58"))
	art.draw_rect(bounds.grow(-5), Color("#263a3b"))
	_draw_centered_art_text(art, "HOUSE RECORDS", Rect2(1380, 109, 166, 32), 18, Color("#ddc9a4"))
	for line in range(3):
		var y := 151.0 + line * 13.0
		art.draw_line(Vector2(1394, y), Vector2(1470 - line * 8, y), Color("#8b9b8d"), 2.0)
		art.draw_line(Vector2(1498, y), Vector2(1535, y), Color("#bd9f7a"), 2.0)


func _draw_centered_art_text(art: PaintLayers, value: String, bounds: Rect2, point_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var font_size := roundi(point_size * minf(_font_scale, 1.18))
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if width > bounds.size.x - 8.0:
		font_size = maxi(10, floori(font_size * (bounds.size.x - 8.0) / width))
	var baseline := bounds.get_center().y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	art.draw_string(font, Vector2(bounds.position.x, baseline), value,
		HORIZONTAL_ALIGNMENT_CENTER, bounds.size.x, font_size, color)


func pool_practice_open() -> bool:
	return _pool_view != null and _pool_view.visible


func open_pool_practice() -> void:
	if _pool_view == null:
		_pool_view = PoolView.new()
		_pool_view.hide()
		add_child(_pool_view)
		_pool_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_pool_view.closed.connect(_on_pool_closed)
	_pool_view.open(room.pool, room.ball_art, _reduce_motion)
	pool_practice_visibility_changed.emit()


func close_pool_practice() -> bool:
	if not pool_practice_open():
		return false
	_pool_view.back()
	return true


func _on_pool_closed() -> void:
	pool_practice_visibility_changed.emit()
	var button: FixtureButton = _actions["pool"]
	if _object_card.is_visible_in_tree():
		_object_card.action_button.grab_focus()
	elif button.is_visible_in_tree():
		button.grab_focus()


func close_room_focus() -> bool:
	if _focused_fixture.is_empty() or not navigation.is_visible_in_tree():
		return false
	var fixture: FixtureButton = _actions[_focused_fixture]
	reset_room_focus()
	if not fixture.disabled:
		fixture.grab_focus()
	return true


func reset_room_focus() -> void:
	_focused_fixture = ""
	_refresh_fixture_guides()


func _inspect_action(id: String) -> void:
	var fixture: FixtureButton = _actions[id]
	if not fixture.is_visible_in_tree() or fixture.disabled:
		return
	if _portrait:
		if fixture.activate.is_valid():
			fixture.activate.call()
		return
	_focused_fixture = id
	_refresh_fixture_guides()
	_object_card.action_button.grab_focus()


func _activate_focused_fixture() -> void:
	var fixture: FixtureButton = _actions.get(_focused_fixture)
	if fixture == null or fixture.disabled or not _object_card.is_visible_in_tree():
		return
	if _focused_fixture != "pool":
		reset_room_focus()
	if fixture.activate.is_valid():
		fixture.activate.call()


func add_action(id: String, title: String, description: String, action_label: String, callback: Callable) -> Button:
	var button := FixtureButton.new()
	button.name = id.to_pascal_case()
	if FirstNightDemo.enabled() and id not in ["play", "setup", "settings", "exit"]:
		button.disabled = true
		button.hide()
		add_child(button)
		return button
	if FirstNightDemo.enabled() and id == "setup":
		title = "New Seed"
		description = "Replay the first night with a different seed."
	button.primary = id == "play"
	button.action_label = action_label
	button.activate = callback
	button.set_destination(title, description)
	button.pressed.connect(_inspect_action.bind(id))
	button.gui_input.connect(_brush_pool_on_mouse_motion)
	button.focus_entered.connect(func() -> void:
		_last_focus = button
		_schedule_fixture_guides()
	)
	button.focus_exited.connect(_schedule_fixture_guides)
	button.mouse_entered.connect(_schedule_fixture_guides)
	button.mouse_exited.connect(_schedule_fixture_guides)
	navigation.add_child(button)
	_actions[id] = button
	_place_action(id, button)
	return button


func _place_action(id: String, button: FixtureButton) -> void:
	var bounds: Rect2 = FIXTURES.get(id, Rect2())
	var outline := PackedVector2Array()
	match id:
		"exit":
			bounds = BarArt.exit_door_bounds()
			bounds.position += BarArt.ART_ORIGIN
			bounds = bounds.intersection(Rect2(Vector2.ZERO, BarArt.ART_SIZE))
		"pool":
			for point: Vector2 in BarArt.POOL_FRONT:
				outline.append(point + BarArt.ART_ORIGIN)
		"lessons":
			for point: Vector2 in BarArt.CARD_FRONT:
				outline.append(point + BarArt.ART_ORIGIN + BarArt.CARD_OFFSET)
		"setup":
			outline = PackedVector2Array(LEDGER)
	bounds.position += ROOM_OFFSET
	button.place(bounds, outline)


func _schedule_fixture_guides() -> void:
	_refresh_fixture_guides.call_deferred()


func _refresh_fixture_guides() -> void:
	var inspected: FixtureButton = _actions.get(_focused_fixture)
	var active := inspected
	if active == null:
		active = get_viewport().gui_get_focus_owner() as FixtureButton
		for button: FixtureButton in _actions.values():
			if button.is_hovered():
				active = button
				break
	for button: FixtureButton in _actions.values():
		button.inspected = button == inspected
		button.emphasized = button == active
		if not button.inspected:
			button.tooltip_text = ""
		button.queue_redraw()
	_refresh_object_card()


func set_primary_destination(title: String, description: String) -> void:
	var button: FixtureButton = _actions.get("play")
	if button != null:
		_start_inscription = "CONTINUE RUN" if title == "Continue" else "START RUN"
		_start_hint = description
		var display_name := "Continue Run" if title == "Continue" else "Start Run"
		button.action_label = display_name
		button.set_destination(title, description, display_name)
		_menu_fixtures.queue_redraw()
		if _focused_fixture == "play":
			_refresh_object_card()


func set_portrait(enabled: bool, portrait_actions: VBoxContainer) -> void:
	if _portrait == enabled:
		return
	_focused_fixture = ""
	_portrait = enabled
	if enabled:
		logo_mount.scale = Vector2.ONE
	for id: String in _actions:
		var button: FixtureButton = _actions[id]
		if id == "shelf":
			button.visible = not enabled
			continue
		button.portrait = enabled
		button.show()
		button.reparent(portrait_actions if enabled else navigation, false)
		button.custom_minimum_size.y = 62.0 if enabled else 0.0
		button.queue_redraw()
		if not enabled:
			_place_action(id, button)
	if enabled:
		if _portrait_shelf == null:
			_portrait_shelf = Control.new()
			_portrait_shelf.clip_contents = true
			_portrait_shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait_actions.add_child(_portrait_shelf)
		portrait_actions.move_child(_portrait_shelf, mini(1, portrait_actions.get_child_count() - 1))
		_portrait_shelf.resized.connect(_fit_stage)
		stage.reparent(_portrait_shelf, false)
		_bottle_rewards.reparent(_portrait_shelf, false)
		_portrait_shelf.show()
	else:
		_portrait_shelf.resized.disconnect(_fit_stage)
		stage.reparent(self, false)
		move_child(stage, 0)
		_bottle_rewards.reparent(self, false)
		move_child(_bottle_rewards, _fixture_labels.get_index() + 1)
		_portrait_shelf.hide()
	_bottle_touch = -1
	_fit_stage()
	_refresh_fixture_guides()


func restore_focus() -> void:
	if not is_visible_in_tree() or get_viewport().gui_get_focus_owner() != null:
		return
	var button: Button = _last_focus
	if button == null or not button.is_visible_in_tree() or button.disabled:
		button = _actions.get("play")
	if button != null and button.is_visible_in_tree() and not button.disabled:
		button.grab_focus()


func set_accessibility(reduce_motion: bool, high_contrast: bool, font_scale: float) -> void:
	var motion_changed := reduce_motion != _reduce_motion
	_reduce_motion = reduce_motion
	_bottle_rewards.reduce_motion = reduce_motion
	room.motion_strength = 0.2 if reduce_motion else 1.0
	_font_scale = font_scale
	_menu_fixtures.queue_redraw()
	for button: FixtureButton in _actions.values():
		button.high_contrast = high_contrast
		button.text_scale = font_scale
		button.queue_redraw()
	_refresh_object_card()
	if motion_changed:
		_move_camera(_actions.get(_camera_fixture))


class FixtureButton extends Button:
	var primary := false
	var emphasized := false
	var inspected := false
	var portrait := false
	var high_contrast := false
	var text_scale := 1.0
	var title := ""
	var description := ""
	var action_label := ""
	var activate: Callable
	var _outline := PackedVector2Array()

	func _ready() -> void:
		clip_text = true
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		use_drawn_style(self)

	static func use_drawn_style(button: Button) -> void:
		button.begin_bulk_theme_override()
		for style in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		for color in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
			button.add_theme_color_override(color, Color.TRANSPARENT)
		button.end_bulk_theme_override()

	func set_destination(label: String, hint: String, inscription := "") -> void:
		title = label if inscription.is_empty() else inscription
		description = hint
		text = label.to_upper()
		accessibility_name = title
		accessibility_description = hint
		queue_redraw()

	func place(bounds: Rect2, outline: PackedVector2Array) -> void:
		position = bounds.position
		size = bounds.size
		_outline = PackedVector2Array()
		for point: Vector2 in outline:
			_outline.append(point + ROOM_OFFSET - position)
		queue_redraw()

	func _has_point(point: Vector2) -> bool:
		if portrait or _outline.is_empty():
			return Rect2(Vector2.ZERO, size).has_point(point)
		return Geometry2D.is_point_in_polygon(point, _outline)

	func _draw() -> void:
		if size.x <= 0.0 or size.y <= 0.0:
			return
		var accent := RoomGuide.tint(not disabled, emphasized, high_contrast)
		if portrait:
			var panel := Rect2(Vector2.ZERO, size)
			RoomGuide.draw_plate(self, panel, accent, 1.0 if emphasized else 0.18)
			_draw_caption(panel.grow(-10), 25 if primary else 21, 15, accent)
			return
		if primary:
			if emphasized:
				draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color("#e9ad71", 0.86), false, 2.0)
			return
		if inspected:
			if _outline.is_empty():
				draw_rect(Rect2(Vector2.ZERO, size), accent, false, 2.0)
			else:
				var border := _outline.duplicate()
				border.append(border[0])
				draw_polyline(border, accent, 2.0, true)
		var marker := RoomGuide.place(Rect2(Vector2.ZERO, size), [], [], 28.0)
		if not _outline.is_empty():
			marker = Rect2(size * 0.5 - Vector2(14, 14), Vector2(28, 28))
		RoomGuide.draw(self, marker, not disabled, emphasized, high_contrast)

	func _draw_caption(rect: Rect2, title_size: int, detail_size: int, accent: Color) -> void:
		_draw_line(title, rect, rect.get_center().y - 9.0, title_size, Color.WHITE)
		_draw_line(description, rect, rect.get_center().y + 12.0, detail_size, accent)

	func _draw_line(value: String, rect: Rect2, middle: float, base_size: int, color: Color) -> void:
		var font := get_theme_font("font")
		var font_size := roundi(float(base_size) * minf(text_scale, 1.22))
		var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if width > rect.size.x:
			font_size = maxi(10, floori(float(font_size) * rect.size.x / width))
		var baseline := middle + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		draw_string(font, Vector2(rect.position.x, roundf(baseline)), value,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, color)


class RoomInfoCard extends Control:
	var action_button := Button.new()
	var _title := ""
	var _description := ""
	var _type_name := ""

	func _ready() -> void:
		name = "FixtureInfo"
		mouse_filter = MOUSE_FILTER_STOP
		size = Vector2(218.0, 74.0)
		FixtureButton.use_drawn_style(action_button)
		action_button.name = "Activate"
		action_button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		add_child(action_button)
		action_button.position = Vector2(RoomGuide.INFO_PADDING, 47.0)
		action_button.size = Vector2(size.x - RoomGuide.INFO_PADDING * 2.0, 19.0)
		action_button.draw.connect(_draw_action)

	func show_fixture(fixture: FixtureButton, type_name: String) -> void:
		_title = fixture.title
		_description = fixture.description
		_type_name = type_name
		accessibility_name = _title
		accessibility_description = _description
		action_button.text = fixture.action_label
		action_button.disabled = fixture.disabled
		queue_redraw()
		action_button.queue_redraw()

	func _draw() -> void:
		RoomGuide.draw_info_header(self, Rect2(Vector2.ZERO, size), _title, _type_name, 42.0, not action_button.disabled)
		draw_multiline_string(get_theme_default_font(), Vector2(RoomGuide.INFO_PADDING, 31.0), _description,
			HORIZONTAL_ALIGNMENT_LEFT, size.x - RoomGuide.INFO_PADDING * 2.0, 9, 2, VisualStyle.SOFT,
			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)

	func _draw_action() -> void:
		var accent := RoomGuide.tint(not action_button.disabled, true, VisualStyle.high_contrast_enabled)
		RoomGuide.draw_info_action(action_button, Rect2(Vector2.ZERO, action_button.size), action_button.text,
			accent, action_button.is_hovered(), action_button.has_focus(), true)
