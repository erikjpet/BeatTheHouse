extends Control

# The card lesson already points at the chosen bag. Once it is open the
# next step waits for the player to open their first sealed bag, then leave.
const Counter := preload("res://scripts/ui/home/counter.gd")
var app: FoundationMain
var stage := ""
var target := ""
var frame := Panel.new()
var strip := PanelContainer.new()
var words := Label.new()


func setup(host: FoundationMain) -> void:
	app = host
	mouse_filter = MOUSE_FILTER_IGNORE
	host.environment_canvas.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", Counter.plate(Color.TRANSPARENT, Counter.GOLD, 0))
	add_child(frame)
	strip.add_theme_stylebox_override("panel", Counter.plate(Counter.PAPER, Counter.EDGE, 8))
	add_child(strip)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	words.add_theme_color_override("font_color", Counter.INK)
	strip.add_child(line)
	words.add_theme_font_size_override("font_size", 14)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 286
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(words)
	var skip := Counter.tab("Skip", advance.bind("skip"), 1, 14)
	skip.custom_minimum_size = Vector2(72, 44)
	line.add_child(skip)
	hide()


func resume_visit() -> void:
	stage = str(app.meta_collection_service.presentation_snapshot().get("tour", ""))
	visible = stage in ["card", "bags", "pack", "door"]
	Counter.turn_page(strip, app._reduce_motion_enabled())
	match stage:
		"bags":
			target = "meta_bags:all"
			words.text = "Open your sealed reward bag. The item goes into storage at Home."
		"pack", "card":
			var bags := app.meta_collection_service.carried_container_rows()
			target = "home_storage:place" if bags.is_empty() else "home_container:" + str(bags[0].id)
			var name_on_card := "Storage" if bags.is_empty() else str(bags[0].item_id).capitalize()
			if stage == "card":
				words.text = "Your Bronze Players Card is packed. Select %s to inspect it, then choose Open." % name_on_card
			else:
				words.text = "Open %s and find your reward under At Home. Choose Take to pack it." % name_on_card
		"door":
			target = "travel:leave"
			words.text = "Select the front door and choose Leave. Check what you’ll carry before you start a night."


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
	# The First Night coach owns the card prompt until it closes. On
	# returning from the title screen the same step can still be finished.
	if stage == "card" and app.coach_overlay != null and app.coach_overlay.active_lesson_id() == FoundationMain.TUTORIAL_META_HOME_CARD_LESSON_ID:
		strip.visible = false
	frame.visible = strip.visible
	if not strip.visible: return
	var area := canvas.global_rect_for_object(target)
	frame.visible = area.has_area()
	frame.position = canvas.get_global_transform().affine_inverse() * area.position - Vector2(4, 4)
	frame.size = area.size / canvas.get_global_transform().get_scale() + Vector2(8, 8)
	strip.position = Vector2(10, size.y - strip.size.y - 10)
	if frame.get_rect().intersects(strip.get_rect()): strip.position.x = size.x - strip.size.x - 10
