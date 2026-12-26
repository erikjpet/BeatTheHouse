extends Control

# The card lesson already points at the chosen bag. Once it is open the
# next step waits for the player to open their first sealed bag, then leave.
var app: FoundationMain
var stage := ""
var frame := Panel.new()
var strip := PanelContainer.new()
var words := Label.new()


func setup(host: FoundationMain) -> void:
	app = host
	mouse_filter = MOUSE_FILTER_IGNORE
	host.environment_canvas.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color.TRANSPARENT, VisualStyle.YELLOW, 3))
	add_child(frame)
	strip.add_theme_stylebox_override("panel", VisualStyle.pixel_box(Color("151827"), VisualStyle.AMBER, 2))
	add_child(strip)
	var line := HBoxContainer.new()
	strip.add_child(line)
	words.add_theme_font_size_override("font_size", 14)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 286
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(words)
	var skip := FoundationWidgets.button("Skip", advance.bind("skip"))
	skip.custom_minimum_size = Vector2(72, 44)
	line.add_child(skip)
	hide()


func resume_visit() -> void:
	stage = str(app.meta_collection_service.presentation_snapshot().get("tour", ""))
	visible = stage in ["bags", "pack", "door"]


func advance(action: String) -> void:
	if not app._is_meta_session() or stage.is_empty() or stage == "done": return
	if action == "skip": stage = "done"
	elif stage == "card" and action == "container": stage = "bags"
	elif stage == "bags" and action == "opened": stage = "pack"
	elif stage == "pack" and action == "packed": stage = "door"
	elif stage == "door" and action == "leave": stage = "done"
	else: return
	app.meta_collection_service.set_tour(stage)
	app.store_saves.save(app.meta_collection_service, "Home guide", true)
	resume_visit()


func _process(_dt: float) -> void:
	if not visible: return
	var canvas := app.environment_canvas
	strip.visible = app._is_meta_session() and app.meta_session_location_id == app.META_LOCATION_HOME and canvas.selected_object_id.is_empty() and not app.meta_item_interaction_screen.visible and not app.event_choice_popup_overlay.visible
	frame.visible = strip.visible
	if not strip.visible: return
	var target := "meta_bags:all"
	match stage:
		"bags": words.text = "Your first sealed bag is here. Open it to see what you earned."
		"pack":
			var bag: Dictionary = app.meta_collection_service.carried_container_rows()[0]
			target = "home_container:" + str(bag.id)
			words.text = "Open your %s and take the item you found." % bag.item_id
		"door":
			target = "travel:leave"
			words.text = "Use the front door to visit Sal or start a night."
	var area := canvas.global_rect_for_object(target)
	frame.position = canvas.get_global_transform().affine_inverse() * area.position - Vector2(4, 4)
	frame.size = area.size / canvas.get_global_transform().get_scale() + Vector2(8, 8)
	strip.position = Vector2(10, size.y - strip.size.y - 10)
	if frame.get_rect().intersects(strip.get_rect()): strip.position.x = size.x - strip.size.x - 10
