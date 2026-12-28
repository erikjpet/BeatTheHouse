extends "res://scripts/ui/home/home_interior.gd"

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

const IDS := {
	"FrontDoor": "travel:leave", "Storage": "home_storage:place", "Letter": "home_tenure:status",
	"TV": "home_console:tv", "Bed": "home_sleep:bed", "Table": "meta_bags:all",
	"Bench": "meta_trade_up:station", "Coffee": "home_coffee:pot", "Trophies": "home_trophies:wall",
}
var scene: Node2D
var reactions := {}
var fronts: Array[Rect2] = []
var states := {}
var hour := 12.0


func _init(packed: PackedScene) -> void:
	scene = packed.instantiate()
	canvas_size.x = scene.get_meta("canvas_width", 1280)
	viewport_art.size = Vector2i(canvas_size)
	viewport_art.disable_3d = true
	viewport_art.gui_disable_input = true
	viewport_art.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport_art)
	viewport_art.add_child(scene)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for marker in scene.find_children("*", "Marker2D", true, false):
		var key := str(marker.name)
		var extent: Vector2 = marker.get_meta("area", Vector2(64, 64))
		var area := Rect2(marker.position - extent * 0.5, extent)
		if key.ends_with("Center"):
			var room := key.trim_suffix("Center").capitalize()
			var tab := Button.new()
			Marquee.tab(tab)
			tab.text = room
			tab.accessibility_name = room
			tab.custom_minimum_size = Vector2(118, 44)
			tab.pressed.connect(room_requested.emit.bind(room))
			tab.toggle_mode = true
			tabs[room] = tab
			add_child(tab)
			rooms[room] = {"center": marker.position.x, "icon": tab.icon}
		elif key.ends_with("Front"):
			fronts.append(area)
		elif key == "Tickets":
			ticket_area = board_rect(area, Vector2(canvas_size.aspect() * VisualStyle.ENVIRONMENT_BOARD_SIZE.y, VisualStyle.ENVIRONMENT_BOARD_SIZE.y))
		elif key.begins_with("Display"):
			places["home_display:%d" % (int(key.trim_prefix("Display")) - 1)] = area
		elif key == "Container" or key.begins_with("Spare") or key.begins_with("Waiting") or key.begins_with("Sealed"):
			var group := "item" if key.begins_with("Waiting") else ("meta_bag" if key.begins_with("Sealed") else "home_container")
			var index := 0 if key == "Container" else int(key.right(1)) - (0 if group == "home_container" else 1)
			if not spots.has(group): spots[group] = []
			while spots[group].size() <= index: spots[group].append(Rect2())
			spots[group][index] = area
		elif IDS.has(key):
			places[IDS[key]] = area
		else:
			reactions[key] = area
	if not rooms.is_empty():
		enter(rooms.keys()[0])
		arrival_pan = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_top = 6


func enter(room: String) -> void:
	for name in tabs:
		tabs[name].button_pressed = name == room
	super.enter(room)


func set_clock(minutes: int) -> void:
	hour = posmod(minutes, 1440) / 60.0
	scene.modulate = Color("9287aa").lerp(Color.WHITE, clampf(1.4 - absf(13.0 - hour) / 6.0, 0.0, 1.0))


func fixture_at(point: Vector2) -> String:
	for key in reactions:
		if reactions[key].has_point(point): return key
	return ""


func update_view(host, pointer: Vector2) -> void:
	hovered_fixture = fixture_at(pointer)
	for key in IDS:
		var node := scene.get_node_or_null("Block" + str(key)) as CanvasItem
		if node == null: continue
		var selected: bool = IDS[key] == host.selected_object_id
		node.modulate = Color("f0cc90") if selected else Color.WHITE
		states[key] = "open" if selected else "closed"


func interact(point: Vector2, _touch: bool) -> bool:
	var key := fixture_at(point)
	if key.is_empty(): return false
	if key.ends_with("Door"):
		room_requested.emit(key.trim_suffix("Door").capitalize())
	else:
		var node := scene.get_node_or_null("Block" + key) as CanvasItem
		if node != null:
			node.modulate = Color(1.6, 1.6, 1.6) if node.modulate == Color.WHITE else Color.WHITE
	return true


func furniture_cover(model: Rect2, board: Vector2, behind: bool) -> PackedVector2Array:
	for area in fronts:
		if behind and board_rect(area, board).intersects(model):
			return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	return PackedVector2Array()
