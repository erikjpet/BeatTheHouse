extends PanelContainer

const Marquee := preload("res://scripts/ui/hud/marquee.gd")

# A felt counter like the end-of-run report. The whole ticket and its tabs
# scroll together only when the player's text settings outgrow the window.
# The ticket desk warms this texture when the run UI is prepared.
static var MAT: Texture2D:
	get:
		if MAT == null:
			MAT = load("res://assets/art/scratch_tickets/lottery_mat.webp")
		return MAT
const Ticket := preload("res://scripts/ui/event_decision_ticket.gd")
const Tab := preload("res://scripts/ui/event_decision_tab.gd")
const EDGE := 20
const GAP := 10
var event_id := ""
var scroll := ScrollContainer.new()
var stack := VBoxContainer.new()
var ticket := Ticket.new()
var actions := HFlowContainer.new()
var columns := 1
var motion: Tween
var resting_position := Vector2.ZERO
var leaving := false
var selected := ""
var progress := 1.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_LINEAR
	var inset := StyleBoxEmpty.new()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		inset.set_content_margin(side, EDGE)
	add_theme_stylebox_override("panel", inset)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	stack.size_flags_horizontal = SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 14)
	scroll.add_child(stack)
	stack.add_child(ticket)
	actions.add_theme_constant_override("h_separation", GAP)
	actions.add_theme_constant_override("v_separation", GAP)
	stack.add_child(actions)


func present(id: String, heading: String, prompt: String) -> void:
	_reset_motion()
	event_id = id
	ticket.set_event(id, heading, prompt)
	scroll.scroll_vertical = 0


func add_tab(caption: String) -> Button:
	var tab := Tab.new(caption, actions.get_child_count())
	actions.add_child(tab)
	return tab


func place(at: Vector2) -> void:
	resting_position = at
	_pose(progress)


func _reset_motion() -> void:
	if motion != null:
		motion.kill()
	motion = null
	leaving = false
	selected = ""
	progress = 1.0
	position = resting_position
	scale = Vector2.ONE
	rotation = 0
	modulate = Color.WHITE


func play_in(reduce_motion: bool) -> void:
	if motion == null:
		resting_position = position
	_reset_motion()
	if reduce_motion:
		_pose(1)
		return
	_pose(0)
	motion = create_tween()
	motion.tween_method(_pose, 0.0, 1.0, 0.52)


func play_out(choice_id: String, reduce_motion: bool) -> void:
	_reset_motion()
	if reduce_motion:
		queue_free()
		return
	# The action has already committed. This card can no longer accept
	# presses, catch navigation or make the next decision wait for a tween.
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	leaving = true
	selected = choice_id
	_pose(0)
	motion = create_tween()
	motion.tween_method(_pose, 0.0, 1.0, 0.40)
	motion.tween_callback(queue_free)


func _pose(t: float) -> void:
	progress = t
	var travel := smoothstep(0.34, 1.0, t) if leaving else pow(1.0 - smoothstep(0.0, 0.74, t), 1.6)
	var accent := sin(PI * t) * (1.0 - t)
	var side := 1.0 if leaving else -1.0
	var drift := Vector2(0, 42 * side)
	var angle := -0.032
	var zoom := -0.055
	match event_id:
		"home_door":
			drift = Vector2(72 * side, 6)
			angle = 0.04
		"meta_upgrade", "last_night", "gold_history":
			drift = Vector2(16, -64 * side)
			angle = 0.065
		"meta_trade_up", "home_trophies":
			drift = Vector2(0, 28)
			zoom = -0.13
			angle = 0
		"containers", "meta_pawn_counter", "meta_sal_shelf":
			drift = Vector2(-72 * side, -8)
			angle = -0.048
		"eye_in_the_sky":
			drift = Vector2(-48 if selected == "change_table" else 0, -36)
			zoom = 0.105 if not leaving or selected == "press_anyway" else -0.08
			angle = 0
		"eye_in_the_sky_destination":
			drift = Vector2(-96 if selected == "back" else 96, 0)
			angle = 0.04
		"pit_boss_sweep":
			drift = Vector2(78 * side, -12)
			angle = 0.045
		"health_inspector":
			drift = Vector2(12, -68)
			angle = -0.06
		"inspector_return":
			drift = Vector2(-76 * side, 16)
			angle = 0.072
		"lights_out":
			drift = Vector2.ZERO
			angle = 0
			zoom = -0.15
		"lights_out_move":
			drift = Vector2(-64 * side, 30)
			angle = -0.055
		"lights_out_return":
			drift = Vector2(0, -28 * side)
			angle = 0
			zoom = 0.08
		"machine_jam":
			drift = Vector2(0, -50)
			angle = 0
		"heat_at_exit":
			drift = Vector2(95 * side, 0)
			angle = 0
		"lay_low_booth":
			drift = Vector2(0, 64)
			zoom = -0.10
			angle = 0
		"door_bribe":
			drift = Vector2(58, -66 * side)
			angle = -0.075
		"lucky_streak_temptation":
			drift = Vector2(-22 * side, -62 * side)
			angle = 0.085
		"the_house_calls":
			drift = Vector2(0, -64)
			angle = -0.025
	pivot_offset = size * 0.5
	position = resting_position + drift * travel
	rotation = angle * travel
	scale = Vector2.ONE * (1.0 + zoom * travel + 0.016 * accent)
	modulate.a = 1.0 - smoothstep(0.40, 0.98, t) if leaving else smoothstep(0.0, 0.26, t)
	ticket.animate(t, selected)
	for i in actions.get_child_count():
		var tab := actions.get_child(i) as Tab
		var picked := leaving and str(tab.get_meta("choice_id", "")) == selected
		var delay := minf(0.33, i * 0.065)
		tab.modulate.a = (1.0 if picked else 1.0 - 0.55 * smoothstep(0, 0.28, t)) if leaving else smoothstep(0.10 + delay, 0.48 + delay, t)
		tab.confirm = sin(PI * smoothstep(0, 0.72, t)) if picked else 0.0
		tab.queue_redraw()


func fit(available: Vector2, font_scale: float, control_scale: float) -> void:
	var preferred := 720 if event_id in ["containers", "home_door", "gold_history", "meta_sal_shelf"] else 610
	var width := floorf(minf(available.x, preferred * maxf(1, font_scale)))
	var inner := width - EDGE * 2
	var compact := available.y < 400
	var gap := 10 if compact else 14
	stack.add_theme_constant_override("separation", gap)
	custom_minimum_size = Vector2.ZERO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var height := _measure(inner, compact, control_scale) + gap + EDGE * 2
	if height > available.y:
		_measure(inner - scroll.get_v_scroll_bar().get_combined_minimum_size().x, compact, control_scale)
	else:
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	custom_minimum_size = Vector2(width, minf(available.y, height))
	size = custom_minimum_size


func _measure(width: float, compact: bool, control_scale: float) -> float:
	var count := actions.get_child_count()
	# Let the longer caption borrow space from its neighbour before stacking.
	# At large text sizes "Ask for one last move" needs more than half the row.
	var required := float(GAP * (count - 1))
	for tab: Tab in actions.get_children():
		required += tab.unwrapped_width()
	columns = count if count <= 3 and required <= width else 1
	# Destination lists get two columns and a full-width Back tab. Keep
	# these as direct children for keyboard focus, replay and accessibility.
	var grid := event_id in ["eye_in_the_sky_destination", "home_door", "containers"] and count > 3 and width >= 440
	if grid:
		columns = 2
	var row_height := 0.0
	var total := 0.0
	var touch := maxf(48.0, (48.0 if compact else 54.0) * control_scale)
	for i in count:
		var tab := actions.get_child(i) as Tab
		var tab_width := width if columns <= 1 else tab.unwrapped_width()
		if grid:
			tab_width = width if i == count - 1 and count % 2 else floorf((width - GAP) / 2)
		tab.custom_minimum_size.x = tab_width
		tab.fit_height(tab_width, touch)
		var h := tab.custom_minimum_size.y
		row_height = maxf(row_height, h)
		if (i + 1) % columns == 0 or i == count - 1:
			if grid and i % 2 == 1:
				actions.get_child(i - 1).custom_minimum_size.y = row_height
				tab.custom_minimum_size.y = row_height
			total += row_height + (GAP if total > 0 else 0)
			row_height = 0
	return ticket.measure(width, compact) + total


func _draw() -> void:
	draw_mat(self, Rect2(Vector2.ZERO, size))


static func draw_mat(canvas: CanvasItem, face: Rect2) -> void:
	var extent := face.size
	if extent.x < EDGE * 2 or extent.y < EDGE * 2:
		return
	for i in range(6, 0, -1):
		canvas.draw_rect(Rect2(face.position + Vector2(0, 4), extent).grow(i), Color(0.04, 0.03, 0.045, 0.11))
	canvas.draw_rect(face, Marquee.NIGHT)
	canvas.draw_texture_rect(MAT, face.grow(-3), false, Color(0.44, 0.56, 0.68, 0.45))
	canvas.draw_rect(face.grow(-6), Color(Marquee.BRASS, 0.9), false, 1)
	canvas.draw_rect(face.grow(-10), Color(Marquee.BRASS, 0.32), false, 1)
	for x in [1, -1]:
		for y in [1, -1]:
			var inward := Vector2(x, y)
			var corner := face.get_center() - (extent * 0.5 - Vector2(6, 6)) * inward
			var points := PackedVector2Array()
			for p in [Vector2(34, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10), Vector2(0, 34)]:
				points.append(corner + inward * p)
			canvas.draw_polyline(points, Marquee.GOLD, 1)
			Marquee.lozenge(canvas, corner + inward * 4, 3, Marquee.GOLD)
		var center := face.get_center() + Vector2(0, (extent.y * 0.5 - 6) * x)
		canvas.draw_rect(Rect2(center - Vector2(46, 5), Vector2(92, 10)), Marquee.NIGHT)
		Marquee.rule(canvas, center.y, center.x - 46, center.x + 46, Marquee.MINT)
