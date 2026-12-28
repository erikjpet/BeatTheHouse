extends HBoxContainer

signal room_requested(room: String)

const HIDDEN := Vector2(-1000, -1000)
var viewport_art := SubViewport.new()
const Counter := preload("res://scripts/ui/home/counter.gd")
var tabs := {}
var room_zoom := 1.0
var hovered_fixture := ""
var canvas_size := Vector2(1280, 720)
var origin := Vector2.ZERO
var places := {}
var spots := {}
var rooms := {}
var active_room := ""
var arrival_pan := 0.5
var ticket_area := Rect2()


func board_rect(area: Rect2, board: Vector2) -> Rect2:
	var units := board / canvas_size
	return Rect2((area.position + origin) * units, area.size * units)


func art_point(position_on_board: Vector2, board: Vector2) -> Vector2:
	return position_on_board * (canvas_size / board) - origin


func room_pan(room: String, visible_width: float) -> float:
	var span := canvas_size.x - visible_width
	if span <= 0.0:
		return 0.5
	return clampf((float(rooms[room].center) - visible_width * 0.5) / span, 0.0, 1.0)


func enter(room: String) -> void:
	active_room = room
	room_zoom = float(rooms[room].get("zoom", 1.0))
	if tabs.has(room): tabs[room].button_pressed = true


func closed_room(_id: String) -> String:
	return ""


func caption(id: String, actionable: bool, idle: bool, landmark: bool) -> bool:
	return idle and actionable and landmark


func set_clock(_minutes: int) -> void:
	pass


func update_view(_host, _pointer: Vector2) -> void:
	pass


func set_objects(_objects: Array) -> void:
	pass


func update_pointer(_point: Vector2) -> void:
	pass


func fixture_at(_point: Vector2) -> String:
	return ""


func interact(_point: Vector2, _touch: bool) -> bool:
	return false


func react(_id: String) -> void:
	pass


func guides(_draw: Callable, _show_names: bool) -> void:
	pass


func furniture_cover(_model: Rect2, _board: Vector2, _behind: bool) -> PackedVector2Array:
	return PackedVector2Array()


func draw_cover(ink, face: PackedVector2Array, board: Vector2) -> void:
	var uvs := PackedVector2Array()
	var points := PackedVector2Array()
	for vertex in face:
		var uv := (vertex + origin) / canvas_size
		uvs.append(uv)
		points.append(uv * board)
	ink.draw_colored_polygon(points, Color.WHITE, uvs, viewport_art.get_texture())


func item_rect(data: Dictionary) -> Rect2:
	var kind := str(data.get("type", ""))
	var index := int(data.get("visual_state", {}).get("index", 0))
	if kind == "item":
		var slot := str(data.get("slot_id", ""))
		if not slot.begins_with("fixed.home_item_"): return Rect2()
		index = maxi(0, int(slot.get_slice("_", 2)) - 1)
	var areas: Array = spots.get(kind, [])
	return areas[index] if index < areas.size() else Rect2()
