extends RefCounted
## Room characters and their per-visit idle profiles.

const BarInteriorArt := preload("res://scripts/ui/bar_interior_art.gd")
const TableGameVisualsScript := preload("res://scripts/games/table_game_visuals.gd")
const Wardrobe := preload("res://scripts/ui/character_wardrobe.gd")
const CHARACTER_IDLE_PROFILE_CACHE_LIMIT := 768
const CHARACTER_IDLE_GESTURE_SEGMENT_COUNT := 12
const CHARACTER_IDLE_BLINK_SEGMENT_COUNT := 10

var canvas: PixelSceneCanvas
var ink: PaintLayers
var _character_idle_profile_cache: Dictionary = {}


func _init(target: PixelSceneCanvas) -> void:
	canvas = target
	ink = target.ink


func profile_count() -> int:
	return _character_idle_profile_cache.size()


func prune_idle_profiles(active_keys: Dictionary) -> void:
	for profile_key_value in _character_idle_profile_cache.keys():
		var profile_key := str(profile_key_value)
		if not profile_key.begins_with("object:"):
			continue
		var object_key := profile_key.trim_prefix("object:").get_slice("/", 0)
		if not bool(active_keys.get(object_key, false)):
			_character_idle_profile_cache.erase(profile_key_value)


func draw_jazz_player(foot: Vector2, scale_value: float, instrument: String) -> void:
	canvas._silhouette(foot, scale_value, Color("#05050a"))
	var accent := VisualStyle.YELLOW if instrument == "sax" else VisualStyle.CYAN if instrument == "cello" else VisualStyle.AMBER
	var cut := Wardrobe.Cut.SHAWL if instrument == "sax" else Wardrobe.Cut.VEST if instrument == "cello" else Wardrobe.Cut.DEALER
	Wardrobe.draw(ink, {"identity": instrument}, foot + Vector2(0, 15) * scale_value, 0.81 * scale_value, VisualStyle.BLUE, accent, cut)
	match instrument:
		"sax":
			var horn := foot + Vector2(16, -38) * scale_value
			ink.draw_line(foot + Vector2(2, -34) * scale_value, horn, accent, maxf(2.0, 4.0 * scale_value))
			ink.draw_circle(horn + Vector2(10, 10) * scale_value, 11.0 * scale_value, Color(accent.r, accent.g, accent.b, 0.70))
			ink.draw_circle(horn + Vector2(10, 10) * scale_value, 5.0 * scale_value, Color("#120d17"))
		"cello":
			var body := Rect2(foot + Vector2(-9, -38) * scale_value, Vector2(32, 54) * scale_value)
			ink.draw_rect(body, Color("#5a2a17"))
			ink.draw_rect(body, Color(accent.r, accent.g, accent.b, 0.18), false, 2)
			ink.draw_line(body.position + Vector2(body.size.x * 0.5, -18 * scale_value), body.position + Vector2(body.size.x * 0.5, body.size.y + 18 * scale_value), VisualStyle.AMBER, maxf(1.0, 2.0 * scale_value))
			ink.draw_line(foot + Vector2(-24, -34) * scale_value, foot + Vector2(24, -22) * scale_value, VisualStyle.SOFT, maxf(1.0, 2.0 * scale_value))
		"drums":
			ink.draw_circle(foot + Vector2(-24, -16) * scale_value, 20.0 * scale_value, Color("#362120"))
			ink.draw_circle(foot + Vector2(-24, -16) * scale_value, 14.0 * scale_value, Color(VisualStyle.SOFT.r, VisualStyle.SOFT.g, VisualStyle.SOFT.b, 0.42))
			ink.draw_circle(foot + Vector2(24, -16) * scale_value, 20.0 * scale_value, Color("#362120"))
			ink.draw_circle(foot + Vector2(24, -16) * scale_value, 14.0 * scale_value, Color(VisualStyle.SOFT.r, VisualStyle.SOFT.g, VisualStyle.SOFT.b, 0.42))
			ink.draw_circle(foot + Vector2(0, -48) * scale_value, 18.0 * scale_value, Color(accent.r, accent.g, accent.b, 0.64))
			ink.draw_line(foot + Vector2(-28, -50) * scale_value, foot + Vector2(-44, -66) * scale_value, VisualStyle.SOFT, maxf(1.0, 2.0 * scale_value))
			ink.draw_line(foot + Vector2(28, -50) * scale_value, foot + Vector2(44, -66) * scale_value, VisualStyle.SOFT, maxf(1.0, 2.0 * scale_value))


func draw_linda_cage_silhouette(authored_feet: Vector2) -> void:
	var cage_state: Dictionary = canvas.foundation_snapshot.get("linda_cage", {}) if typeof(canvas.foundation_snapshot.get("linda_cage", {})) == TYPE_DICTIONARY else {}
	var pose_index := clampi(int(cage_state.get("pose_index", 1)), 0, 3)
	var facing := str(cage_state.get("facing", "left"))
	var feet := authored_feet
	var idle_y: float = 0.0 if canvas.reduce_motion else sin(canvas.flicker * 1.7 + float(pose_index)) * 1.5
	var pos: Vector2 = feet + Vector2(0, idle_y)
	ink.draw_rect(Rect2(pos.x - 16, pos.y - 74, 32, 30), Color("#03040a"))
	ink.draw_rect(Rect2(pos.x - 25, pos.y - 46, 50, 48), Color("#04050b"))
	ink.draw_rect(Rect2(pos.x - 31 if facing == "left" else pos.x + 21, pos.y - 39, 10, 38), Color("#03040a"))
	ink.draw_rect(Rect2(pos.x - 19, pos.y - 43, 38, 5), Color(VisualStyle.PURPLE.r, VisualStyle.PURPLE.g, VisualStyle.PURPLE.b, 0.35))
	for bar_x in range(294, 620, 15):
		ink.draw_rect(Rect2(bar_x, 124, 4, 112), Color("#6b7080"))


func draw_named_character(id: String, foot: Vector2, scale_value: float, role: String, facing: String = "right", gaze: String = "") -> void:
	var style := _character_style(id)
	var skin: Color = style["skin"]
	var hair: Color = style["hair"]
	var jacket: Color = style["jacket"]
	var accent: Color = style["accent"]
	var idle_profile := _character_idle_profile("named:%s" % id, role, style)
	var idle_state := _character_idle_state(idle_profile, canvas.flicker)
	var pose := str(idle_state.get("pose", "idle"))
	if not gaze.is_empty():
		var busy := gaze in ["working", "turning_away"]
		pose = "card_check" if busy else ("chin_touch" if gaze == "looking_up" else "arms_folded")
		idle_state.gesture_amount = (0.67 + 0.24 * sin(canvas.flicker * 3.2)) if busy and not canvas.reduce_motion else 0.85
		idle_state.gesture_side = 1
		idle_state.head_x = 5.0 if busy else -4.0
		idle_state.head_y = 3.0 if gaze == "working" else -1.0
		idle_state.eye_offset = 1.5 if busy else -1.5
		facing = "right" if busy else "left"
	var pos := foot + Vector2(float(idle_state.get("sway", 0.0)), float(idle_state.get("bob", 0.0)))
	var head_shift := Vector2(float(idle_state.get("head_x", 0.0)), float(idle_state.get("head_y", 0.0))) * scale_value
	var head := Rect2(pos + Vector2(-10, -66) * scale_value, Vector2(20, 20) * scale_value)
	head.position += head_shift
	style.identity = id
	style.role = role
	var cut := Wardrobe.resolve(style)
	if id == "cabinet_clerk":
		ink.draw_set_transform(canvas._board_rect_to_local_rect(Rect2(foot, Vector2.ONE)).position, 0.0, canvas.board_base_axes * canvas.camera_zoom * scale_value)
		ink.draw_rect(Rect2(-20,-3,41,4), Color("#171320"))
		for x in [-13, 3]:
			ink.draw_rect(Rect2(x,-22,10,21), Color("#383445"))
			ink.draw_rect(Rect2(x-2,-5,14,5), Color("#181925"))
			ink.draw_rect(Rect2(x+1,-4,9,2), Color("#817478"))
		canvas._scale_canvas()
		pos.y -= 18 * scale_value
		head.position.y -= 18 * scale_value
		jacket = Color("#294a4e")
	var sleeve := Wardrobe.sleeve_color(cut, jacket)
	var cuff := Wardrobe.cuff_color(cut, jacket, "")
	ink.draw_rect(Rect2(pos.x - 18 * scale_value, pos.y - 6 * scale_value, 36 * scale_value, 4 * scale_value), Color(0.0, 0.0, 0.0, 0.36))
	Wardrobe.draw(ink, style, pos, 0.85 * scale_value, jacket, accent, cut)
	var gesture_amount := float(idle_state.get("gesture_amount", 0.0))
	var gesture_side := int(idle_state.get("gesture_side", 1))
	_draw_named_character_arm(pos, scale_value, sleeve, cuff, skin, pose, true, gesture_amount, gesture_side)
	_draw_named_character_arm(pos, scale_value, sleeve, cuff, skin, pose, false, gesture_amount, gesture_side)
	ink.draw_rect(head, skin)
	ink.draw_rect(Rect2(head.position + Vector2(0, 0), Vector2(head.size.x, 7 * scale_value)), hair)
	if id == "cabinet_clerk":
		ink.draw_rect(Rect2(pos + Vector2(2, -36) * scale_value, Vector2(7, 4) * scale_value), VisualStyle.SOFT)
		var brim_x := -4 if facing == "left" else 6
		ink.draw_rect(Rect2(head.position + Vector2(0,-2)*scale_value, Vector2(20,6)*scale_value), Color("#c08155"))
		ink.draw_rect(Rect2(head.position + Vector2(brim_x,3)*scale_value, Vector2(18,3)*scale_value), Color("#e6ac72"))
	var eye_offset := float(idle_state.get("eye_offset", 0.0)) * scale_value
	var left_eye := head.position + Vector2(4, 9) * scale_value + Vector2(eye_offset, 0.0)
	var right_eye := head.position + Vector2(13, 9) * scale_value + Vector2(eye_offset, 0.0)
	var eye_height := 1.0 if bool(idle_state.get("blink", false)) else 3.0
	var writing := id == "cabinet_clerk" and gaze in ["working", "turning_away"]
	if writing:
		ink.draw_rect(Rect2(head.position + Vector2(0,5)*scale_value, Vector2(10,11)*scale_value), hair)
		ink.draw_rect(Rect2(head.position + Vector2(9,12)*scale_value, Vector2(3,4)*scale_value), skin.darkened(0.15))
	else:
		ink.draw_rect(Rect2(left_eye, Vector2(4, eye_height) * scale_value), Color("#05060a"))
	ink.draw_rect(Rect2(right_eye, Vector2(4, eye_height) * scale_value), Color("#05060a"))
	var effective_facing := facing
	if pose == "lookaround":
		effective_facing = "left" if float(idle_state.get("eye_offset", 0.0)) < 0.0 else "right"
	var nose_x := head.position.x - 2.0 * scale_value if effective_facing == "left" else head.end.x
	ink.draw_rect(Rect2(nose_x, head.position.y + 12.0 * scale_value, 3.0 * scale_value, 3.0 * scale_value), skin)
	if id == "cabinet_clerk":
		if writing:
			var pad := pos + Vector2(19,-23) * scale_value
			var stroke := 0.0 if canvas.reduce_motion else sin(canvas.flicker*5.8)*2.4
			ink.draw_rect(Rect2(pad,Vector2(12,17)*scale_value),Color("#d4c9a9"))
			for y in [4,7,10]: ink.draw_rect(Rect2(pad+Vector2(2,y)*scale_value,Vector2(6,1)*scale_value),Color("#62575a"))
			ink.draw_line(pad+Vector2(2+stroke,9)*scale_value,pad+Vector2(9+stroke,3)*scale_value,VisualStyle.AMBER,2*scale_value)
		return
	var prop_lift := -2.0 * float(idle_state.get("gesture_amount", 0.0)) * scale_value
	match role:
		"watcher", "bouncer", "pit_boss":
			ink.draw_rect(Rect2(pos + Vector2(14, -55) * scale_value + Vector2(0.0, prop_lift), Vector2(10, 4) * scale_value), VisualStyle.PINK)
		"dealer":
			canvas._card_back(Rect2(pos + Vector2(-25, -26) * scale_value + Vector2(0.0, prop_lift), Vector2(16, 22) * scale_value))
		"bartender", "attendant", "clerk":
			ink.draw_rect(Rect2(pos + Vector2(16, -24) * scale_value + Vector2(0.0, prop_lift), Vector2(7, 16) * scale_value), VisualStyle.AMBER)
		"regular", "fixer":
			ink.draw_rect(Rect2(pos + Vector2(-25, -20) * scale_value + Vector2(0.0, prop_lift), Vector2(16, 5) * scale_value), VisualStyle.CYAN)


func _draw_named_character_arm(pos: Vector2, scale_value: float, sleeve: Color, cuff: Color, skin: Color,
		pose: String, left: bool, gesture_amount: float, gesture_side: int) -> void:
	var side := -1.0 if left else 1.0
	var active_side := (left and gesture_side < 0) or (not left and gesture_side >= 0)
	var shoulder := pos + Vector2(side * 18.0, -37.0) * scale_value
	var resting_hand := pos + Vector2(side * 22.0, -8.0) * scale_value
	var hand := resting_hand
	match pose:
		"arms_folded":
			hand = pos + Vector2(-side * 9.0, -27.0) * scale_value
		"chin_touch":
			if active_side:
				hand = pos + Vector2(side * 8.0, -52.0) * scale_value
		"pocket_check":
			if active_side:
				hand = pos + Vector2(side * 9.0, -16.0) * scale_value
		"adjust_cuff":
			hand = pos + Vector2(-side * 5.0, -21.0 if left else -25.0) * scale_value
		"counter_tap", "card_check":
			hand = pos + Vector2(side * 14.0, -19.0 if left else -16.0) * scale_value
		"shoulder_roll":
			hand = pos + Vector2(side * (28.0 if left else 18.0), -19.0 if left else -11.0) * scale_value
		"lookaround":
			hand = pos + Vector2(side * 24.0, -13.0) * scale_value
		"head_scratch":
			if active_side:
				hand = pos + Vector2(side * 9.0, -58.0) * scale_value
		"stretch":
			hand = pos + Vector2(side * 31.0, -49.0) * scale_value
		"hand_on_hip":
			if active_side:
				hand = pos + Vector2(side * 13.0, -20.0) * scale_value
		"wrist_check":
			hand = pos + Vector2(-side * (2.0 if active_side else 8.0), -27.0 if active_side else -24.0) * scale_value
		"rub_hands":
			hand = pos + Vector2(side * 4.0, -23.0) * scale_value
	hand = resting_hand.lerp(hand, clampf(gesture_amount, 0.0, 1.0))
	Wardrobe.draw_sleeve(ink, shoulder, hand, side, scale_value * 0.8, sleeve, cuff)
	ink.draw_rect(Rect2(hand - Vector2(2.5, 2.0) * scale_value, Vector2(5.0, 5.0) * scale_value), skin)


func draw_rival_cheater(rival: Dictionary, foot: Vector2) -> void:
	var tell := str(rival.get("tell", "chip_riffle"))
	_draw_rival_cheater_tell(tell, int(rival.get("idle_phase", 0)), foot)


func _draw_rival_cheater_tell(tell: String, idle_phase: int, foot: Vector2) -> void:
	var style_id := "dot"
	match tell:
		"sleeve_check":
			style_id = "marco"
		"heel_tap":
			style_id = "vince"
		"glance_loop":
			style_id = "lena"
		"ring_turn":
			style_id = "june"
		"counting_lips":
			style_id = "sable"
	var phase := float(idle_phase % 628) / 100.0
	var tell_motion := sin(canvas.flicker * (2.2 if tell == "heel_tap" else 1.4) + phase)
	var animated_foot := foot + Vector2(0.0, tell_motion * (3.0 if tell == "heel_tap" else 1.2))
	draw_named_character(style_id, animated_foot, 0.74, "regular", "left" if tell == "glance_loop" and tell_motion < 0.0 else "right")
	match tell:
		"chip_riffle":
			ink.draw_circle(animated_foot + Vector2(-18, -18 + tell_motion * 3.0), 4, VisualStyle.YELLOW)
			ink.draw_circle(animated_foot + Vector2(-10, -16 - tell_motion * 3.0), 4, VisualStyle.PINK)
		"sleeve_check":
			ink.draw_rect(Rect2(animated_foot + Vector2(16 + tell_motion * 4.0, -34), Vector2(12, 5)), VisualStyle.CYAN)
		"heel_tap":
			ink.draw_line(animated_foot + Vector2(8, -1), animated_foot + Vector2(22 + tell_motion * 5.0, 1), VisualStyle.PINK, 3)
		"glance_loop":
			ink.draw_line(animated_foot + Vector2(-10, -52), animated_foot + Vector2(12 * tell_motion, -52), VisualStyle.CYAN, 2)
		"ring_turn":
			ink.draw_circle(animated_foot + Vector2(19, -27), 4 + absf(tell_motion) * 2.0, VisualStyle.AMBER, false, 2)
		"counting_lips":
			ink.draw_rect(Rect2(animated_foot + Vector2(-6, -42), Vector2(12 + tell_motion * 3.0, 3)), VisualStyle.PINK)


func _character_style(id: String) -> Dictionary:
	match id:
		"cabinet_clerk":
			return {"skin": Color("#c18d70"), "hair": Color("#3a282c"), "jacket": Color("#927158"), "accent": VisualStyle.TEAL, "idle_primary": "adjust_cuff", "idle_secondary": "lookaround"}
		"alley_merchant":
			return {"skin": Color("#9c684f"), "hair": Color("#241910"), "jacket": Color("#28301f"), "accent": VisualStyle.AMBER, "tempo": 0.75, "phase": 1.5, "idle_primary": "pocket_check", "idle_secondary": "chin_touch"}
		"motel_clerk":
			return {"skin": Color("#c99572"), "hair": Color("#1c2630"), "jacket": Color("#30404a"), "accent": VisualStyle.TEAL, "tempo": 0.8, "phase": 2.8, "idle_primary": "adjust_cuff", "idle_secondary": "lookaround"}
		"silas":
			return {"skin": Color("#b77a62"), "hair": Color("#19151f"), "jacket": Color("#1d2535"), "accent": VisualStyle.PURPLE_2, "tempo": 1.15, "phase": 0.9, "idle_primary": "chin_touch", "idle_secondary": "card_check"}
		"vince":
			return {"skin": Color("#a66a50"), "hair": Color("#06070c"), "jacket": Color("#34102b"), "accent": VisualStyle.PINK, "tempo": 1.6, "phase": 2.1, "idle_primary": "shoulder_roll", "idle_secondary": "lookaround"}
		"lena":
			return {"skin": Color("#c98665"), "hair": Color("#161025"), "jacket": Color("#273344"), "accent": VisualStyle.AMBER, "tempo": 1.3, "phase": 0.7, "idle_primary": "lookaround", "idle_secondary": "adjust_cuff"}
		"june":
			return {"skin": Color("#d0a07c"), "hair": Color("#332010"), "jacket": Color("#21363a"), "accent": VisualStyle.TEAL, "tempo": 0.9, "phase": 1.8, "idle_primary": "card_check", "idle_secondary": "arms_folded"}
		"marco":
			return {"skin": Color("#bd7b5d"), "hair": Color("#0f0b0a"), "jacket": Color("#3d2142"), "accent": VisualStyle.ORANGE, "tempo": 1.1, "phase": 2.5, "idle_primary": "pocket_check", "idle_secondary": "shoulder_roll"}
		"rafi":
			return {"skin": Color("#b7755c"), "hair": Color("#08090e"), "jacket": Color("#2f1a18"), "accent": VisualStyle.YELLOW, "tempo": 1.4, "phase": 0.4, "idle_primary": "counter_tap", "idle_secondary": "arms_folded"}
		"dot":
			return BarInteriorArt.Regular.STYLES.Dot.duplicate()
		"nell":
			return {"skin": Color("#c48968"), "hair": Color("#513315"), "jacket": Color("#27384f"), "accent": VisualStyle.YELLOW, "tempo": 0.8, "phase": 1.4, "idle_primary": "chin_touch", "idle_secondary": "lookaround"}
		"sable":
			return {"skin": Color("#b87a63"), "hair": Color("#05060a"), "jacket": Color("#1b2f2a"), "accent": VisualStyle.TEAL, "tempo": 0.7, "phase": 2.0, "idle_primary": "arms_folded", "idle_secondary": "pocket_check"}
		"ox":
			return {"skin": Color("#8f5a48"), "hair": Color("#05060a"), "jacket": Color("#11131f"), "accent": VisualStyle.ORANGE, "tempo": 0.55, "phase": 0.0, "idle_primary": "arms_folded", "idle_secondary": "shoulder_roll"}
		"rourke":
			return {"skin": Color("#d1a072"), "hair": Color("#ede0b5"), "jacket": Color("#161017"), "accent": VisualStyle.PINK, "tempo": 0.65, "phase": 1.2, "idle_primary": "chin_touch", "idle_secondary": "adjust_cuff"}
		"iris":
			return {"skin": Color("#cca17e"), "hair": Color("#2b1630"), "jacket": Color("#20203c"), "accent": VisualStyle.CYAN, "tempo": 0.85, "phase": 2.6, "idle_primary": "card_check", "idle_secondary": "lookaround"}
		"sal":
			return {"skin": Color("#bf8366"), "hair": Color("#1b1210"), "jacket": Color("#24212a"), "accent": VisualStyle.YELLOW, "tempo": 0.60, "phase": 1.7, "idle_primary": "counter_tap", "idle_secondary": "pocket_check"}
		_:
			return {"skin": Color("#d9a36a"), "hair": Color("#271018"), "jacket": Color("#24404a"), "accent": VisualStyle.CYAN, "tempo": 1.0, "phase": 0.2, "idle_primary": "counter_tap", "idle_secondary": "lookaround"}


func draw_scenario_actor(rect: Rect2, object_data: Dictionary, active: bool) -> void:
	var behavior := str(object_data.get("behavior", "idle"))
	var pose := str(object_data.get("pose", "idle"))
	var accent := VisualStyle.ORANGE if behavior in ["guard", "fight", "flee"] else VisualStyle.TEAL
	var object_id := str(object_data.get("id", object_data.get("source_id", "scenario_actor")))
	var idle_profile := _character_idle_profile("object:%s/scenario" % object_id, behavior)
	var idle_state := _character_idle_state(idle_profile, canvas.flicker)
	var idle_pose := str(idle_state.get("pose", "idle")) if pose in ["", "idle", "watch", "watching"] else pose
	var center := rect.get_center() + Vector2(float(idle_state.get("sway", 0.0)), float(idle_state.get("bob", 0.0)))
	var head_radius := clampf(rect.size.x * 0.15, 6.0, 12.0)
	var head_center := Vector2(center.x, rect.position.y + head_radius + 4.0 + float(idle_state.get("bob", 0.0))) + Vector2(float(idle_state.get("head_x", 0.0)), float(idle_state.get("head_y", 0.0)))
	ink.draw_circle(head_center, head_radius, VisualStyle.SOFT.darkened(0.15))
	var body_top := rect.position.y + head_radius * 2.0 + 6.0
	var body := Rect2(Vector2(center.x - rect.size.x * 0.20, body_top), Vector2(rect.size.x * 0.40, maxf(16.0, rect.end.y - body_top - 8.0)))
	ink.draw_rect(body, accent.darkened(0.42))
	ink.draw_rect(body, accent.lightened(0.15) if active else accent, false, 2.0)
	var arm_y := body.position.y + body.size.y * 0.38
	var arm_spread := rect.size.x * (0.38 if pose in ["fight", "warning"] else 0.28)
	var gesture_amount := float(idle_state.get("gesture_amount", 0.0))
	var gesture_side := int(idle_state.get("gesture_side", 1))
	var left_hand_y := arm_y
	var right_hand_y := arm_y
	match idle_pose:
		"arms_folded", "card_check", "adjust_cuff":
			arm_spread = lerpf(arm_spread, rect.size.x * 0.12, gesture_amount)
			left_hand_y += 5.0 * gesture_amount
			right_hand_y -= 2.0 * gesture_amount
		"chin_touch":
			right_hand_y -= head_radius * 2.2 * gesture_amount
		"pocket_check", "counter_tap":
			left_hand_y += 8.0 * gesture_amount
		"shoulder_roll":
			left_hand_y -= 6.0 * gesture_amount
			right_hand_y += 5.0 * gesture_amount
		"head_scratch":
			if gesture_side < 0:
				left_hand_y -= head_radius * 2.4 * gesture_amount
			else:
				right_hand_y -= head_radius * 2.4 * gesture_amount
		"stretch":
			arm_spread = lerpf(arm_spread, rect.size.x * 0.46, gesture_amount)
			left_hand_y -= head_radius * 1.35 * gesture_amount
			right_hand_y -= head_radius * 1.35 * gesture_amount
		"hand_on_hip":
			arm_spread = lerpf(arm_spread, rect.size.x * 0.16, gesture_amount)
			if gesture_side < 0:
				left_hand_y += 7.0 * gesture_amount
			else:
				right_hand_y += 7.0 * gesture_amount
		"wrist_check", "rub_hands":
			arm_spread = lerpf(arm_spread, rect.size.x * 0.08, gesture_amount)
			left_hand_y += 2.0 * gesture_amount
			right_hand_y -= 1.0 * gesture_amount
	ink.draw_line(Vector2(center.x, arm_y), Vector2(center.x - arm_spread, left_hand_y), accent, 3.0)
	ink.draw_line(Vector2(center.x, arm_y), Vector2(center.x + arm_spread, right_hand_y), accent, 3.0)
	if behavior in ["guard", "watch", "patrol"]:
		canvas._neon_text("EYE", Vector2(center.x - 10.0, rect.end.y - 4.0), 8, VisualStyle.WHITE)


func _stable_character_animation_hash(value: String, salt: int = 0) -> int:
	var hash_value := 97 + salt * 131
	for index in range(value.length()):
		hash_value = int(fposmod(float(hash_value * 37 + value.unicode_at(index) + salt), 1000003.0))
	return hash_value


func _character_idle_gestures_for_role(role: String) -> Array:
	match role.to_lower():
		"watcher", "bouncer", "pit_boss", "guard", "security":
			return ["arms_folded", "lookaround", "shoulder_roll", "chin_touch", "hand_on_hip", "neck_stretch", "wrist_check", "weight_shift"]
		"dealer", "card_dealer", "croupier":
			return ["card_check", "adjust_cuff", "lookaround", "counter_tap", "wrist_check", "rub_hands", "neck_stretch", "weight_shift"]
		"bartender", "attendant", "clerk", "cashier", "vendor":
			return ["counter_tap", "adjust_cuff", "lookaround", "chin_touch", "wrist_check", "rub_hands", "stretch", "weight_shift"]
		"regular", "fixer", "patron", "customer", "guest":
			return ["pocket_check", "chin_touch", "lookaround", "arms_folded", "shoulder_roll", "head_scratch", "stretch", "hand_on_hip", "weight_shift"]
		"runner", "messenger", "lookout":
			return ["lookaround", "pocket_check", "shoulder_roll", "counter_tap", "wrist_check", "neck_stretch", "weight_shift", "stretch"]
		_:
			return ["lookaround", "adjust_cuff", "chin_touch", "pocket_check", "arms_folded", "counter_tap", "shoulder_roll", "head_scratch", "stretch", "hand_on_hip", "wrist_check", "rub_hands", "neck_stretch", "weight_shift"]


func _append_unique_character_idle_pose(poses: Array, pose: String) -> void:
	var normalized_pose := pose.strip_edges()
	if not normalized_pose.is_empty() and not poses.has(normalized_pose):
		poses.append(normalized_pose)


func _character_idle_pose_choices(role: String, authored: Dictionary, hash_a: int, hash_b: int, hash_c: int) -> Array:
	var role_gestures: Array = _character_idle_gestures_for_role(role)
	var poses: Array = []
	var primary := str(authored.get("idle_primary", role_gestures[hash_a % role_gestures.size()]))
	var secondary := str(authored.get("idle_secondary", role_gestures[hash_b % role_gestures.size()]))
	_append_unique_character_idle_pose(poses, primary)
	_append_unique_character_idle_pose(poses, secondary)
	_append_unique_character_idle_pose(poses, str(authored.get("idle_tertiary", "")))
	var role_offset := hash_c % role_gestures.size()
	for index in range(role_gestures.size()):
		_append_unique_character_idle_pose(poses, str(role_gestures[(role_offset + index) % role_gestures.size()]))
	return poses


func _build_character_idle_gesture_events(cache_key: String, poses: Array, segment_duration: float) -> Array:
	var events: Array = []
	var previous_pose := ""
	for index in range(CHARACTER_IDLE_GESTURE_SEGMENT_COUNT):
		var pose_hash := _stable_character_animation_hash(cache_key, 83 + index * 37)
		var timing_hash := _stable_character_animation_hash(cache_key, 149 + index * 53)
		var pose_index := index if index < poses.size() else pose_hash % poses.size()
		var pose := str(poses[pose_index])
		if index >= poses.size() and pose_hash % 6 == 0:
			pose = ""
		elif pose == previous_pose and poses.size() > 1:
			pose = str(poses[(pose_index + 1 + pose_hash % (poses.size() - 1)) % poses.size()])
		if not pose.is_empty():
			previous_pose = pose
		var duration_fraction := float(timing_hash % 1000) / 999.0
		var start_fraction := float(_stable_character_animation_hash(cache_key, 211 + index * 71) % 1000) / 999.0
		var duration := 0.68 + duration_fraction * 0.92
		var start_span := maxf(0.0, segment_duration - duration - 0.80)
		var start := 0.35 + start_fraction * start_span
		events.append({
			"pose": pose,
			"start": start,
			"duration": duration,
			"side": -1 if pose_hash % 2 == 0 else 1,
		})
	return events


func _build_character_idle_blink_events(cache_key: String, segment_duration: float) -> Array:
	var events: Array = []
	for index in range(CHARACTER_IDLE_BLINK_SEGMENT_COUNT):
		var blink_hash := _stable_character_animation_hash(cache_key, 307 + index * 43)
		var start_fraction := float(_stable_character_animation_hash(cache_key, 401 + index * 61) % 1000) / 999.0
		var duration := 0.075 + float(blink_hash % 45) / 1000.0
		var start_span := maxf(0.0, segment_duration - duration - 0.72)
		events.append({
			"start": 0.18 + start_fraction * start_span,
			"duration": duration,
			"double": blink_hash % 6 == 0,
		})
	return events


func _character_idle_profile(identity: String, role: String, authored: Dictionary = {}) -> Dictionary:
	var normalized_identity := identity.strip_edges()
	if normalized_identity.is_empty():
		normalized_identity = "anonymous"
	var cache_key := "%s|%s" % [normalized_identity, role.to_lower()]
	if _character_idle_profile_cache.has(cache_key):
		return _character_idle_profile_cache.get(cache_key, {})
	var hash_a := _stable_character_animation_hash(cache_key, 11)
	var hash_b := _stable_character_animation_hash(cache_key, 29)
	var hash_c := _stable_character_animation_hash(cache_key, 47)
	var hash_d := _stable_character_animation_hash(cache_key, 67)
	var gesture_poses := _character_idle_pose_choices(role, authored, hash_a, hash_b, hash_c)
	var gesture_segment_duration := 4.15 + float(hash_d % 245) / 100.0
	var gesture_events := _build_character_idle_gesture_events(cache_key, gesture_poses, gesture_segment_duration)
	var blink_segment_duration := 3.15 + float(hash_c % 245) / 100.0
	var blink_events := _build_character_idle_blink_events(cache_key, blink_segment_duration)
	var primary_event: Dictionary = gesture_events[0]
	var secondary_event: Dictionary = gesture_events[1]
	var gesture_cycle_duration := gesture_segment_duration * float(gesture_events.size())
	var authored_tempo := float(authored.get("tempo", 0.0))
	var authored_phase := float(authored.get("phase", -1.0))
	var profile := {
		"identity": normalized_identity,
		"signature": "%s:%d:%d:%d:%d" % [normalized_identity, hash_a, hash_b, hash_c, hash_d],
		"primary_pose": str(gesture_poses[0]),
		"secondary_pose": str(gesture_poses[1]),
		"gesture_poses": gesture_poses,
		"gesture_events": gesture_events,
		"gesture_segment_duration": gesture_segment_duration,
		"tempo": authored_tempo if authored_tempo > 0.0 else 0.72 + float(hash_a % 47) / 100.0,
		"phase": authored_phase if authored_phase >= 0.0 else float(hash_b % 628) / 100.0,
		"cycle_duration": gesture_cycle_duration,
		"primary_start": float(primary_event.get("start", 0.0)) / gesture_cycle_duration,
		"primary_duration": float(primary_event.get("duration", 0.0)) / gesture_cycle_duration,
		"secondary_start": (gesture_segment_duration + float(secondary_event.get("start", 0.0))) / gesture_cycle_duration,
		"secondary_duration": float(secondary_event.get("duration", 0.0)) / gesture_cycle_duration,
		"sway_amount": 0.35 + float(hash_b % 130) / 100.0,
		"sway_tempo": 0.38 + float(hash_c % 42) / 100.0,
		"sway_secondary_amount": 0.08 + float(hash_d % 34) / 100.0,
		"sway_secondary_tempo": 0.14 + float(hash_a % 23) / 100.0,
		"bob_amount": 0.22 + float(hash_a % 85) / 100.0,
		"breath_tempo": 0.72 + float(hash_b % 55) / 100.0,
		"bob_secondary_amount": 0.04 + float(hash_c % 18) / 100.0,
		"bob_secondary_tempo": 0.18 + float(hash_d % 29) / 100.0,
		"eye_range": 0.18 + float(hash_c % 68) / 100.0,
		"eye_tempo": 0.22 + float(hash_a % 49) / 100.0,
		"blink_events": blink_events,
		"blink_segment_duration": blink_segment_duration,
		"blink_period": blink_segment_duration,
		"blink_offset": float(hash_c % 300) / 100.0,
		"double_blink": hash_a % 6 == 0,
	}
	if _character_idle_profile_cache.size() >= CHARACTER_IDLE_PROFILE_CACHE_LIMIT:
		_character_idle_profile_cache.clear()
	_character_idle_profile_cache[cache_key] = profile
	return profile


func _character_idle_state(profile: Dictionary, clock: float) -> Dictionary:
	if canvas.reduce_motion:
		return {"pose": "idle", "gesture_amount": 0.0, "gesture_side": 1, "sway": 0.0, "bob": 0.0, "head_x": 0.0, "head_y": 0.0, "eye_offset": 0.0, "blink": false}
	var tempo := float(profile.get("tempo", 1.0))
	var phase := float(profile.get("phase", 0.0))
	var animation_clock := clock * tempo + phase
	var pose := "idle"
	var gesture_amount := 0.0
	var gesture_side := 1
	var gesture_events_value: Variant = profile.get("gesture_events", [])
	if typeof(gesture_events_value) == TYPE_ARRAY and not (gesture_events_value as Array).is_empty():
		var gesture_events: Array = gesture_events_value
		var gesture_segment_duration := maxf(2.0, float(profile.get("gesture_segment_duration", 5.0)))
		var gesture_schedule_position := fposmod(animation_clock, gesture_segment_duration * float(gesture_events.size()))
		var gesture_event_index := clampi(int(floor(gesture_schedule_position / gesture_segment_duration)), 0, gesture_events.size() - 1)
		var gesture_segment_position := fposmod(gesture_schedule_position, gesture_segment_duration)
		var gesture_event: Dictionary = gesture_events[gesture_event_index] if typeof(gesture_events[gesture_event_index]) == TYPE_DICTIONARY else {}
		var gesture_start := float(gesture_event.get("start", 0.0))
		var gesture_duration := maxf(0.01, float(gesture_event.get("duration", 1.0)))
		var event_pose := str(gesture_event.get("pose", "")).strip_edges()
		if not event_pose.is_empty() and gesture_segment_position >= gesture_start and gesture_segment_position < gesture_start + gesture_duration:
			pose = event_pose
			gesture_side = int(gesture_event.get("side", 1))
			gesture_amount = sin(((gesture_segment_position - gesture_start) / gesture_duration) * PI)
	else:
		var cycle_duration := maxf(4.0, float(profile.get("cycle_duration", 8.0)))
		var cycle_position := fposmod(animation_clock, cycle_duration) / cycle_duration
		var primary_start := float(profile.get("primary_start", 0.38))
		var primary_duration := float(profile.get("primary_duration", 0.16))
		var secondary_start := float(profile.get("secondary_start", 0.72))
		var secondary_duration := float(profile.get("secondary_duration", 0.14))
		if cycle_position >= primary_start and cycle_position < primary_start + primary_duration:
			pose = str(profile.get("primary_pose", "lookaround"))
			gesture_amount = sin(((cycle_position - primary_start) / primary_duration) * PI)
		elif cycle_position >= secondary_start and cycle_position < secondary_start + secondary_duration:
			pose = str(profile.get("secondary_pose", "adjust_cuff"))
			gesture_amount = sin(((cycle_position - secondary_start) / secondary_duration) * PI)
	var eye_offset := sin(clock * float(profile.get("eye_tempo", 0.5)) + phase * 0.7) * float(profile.get("eye_range", 0.5))
	if pose == "lookaround":
		eye_offset += float(gesture_side) * gesture_amount * 0.9
	var blinking := false
	var blink_events_value: Variant = profile.get("blink_events", [])
	if typeof(blink_events_value) == TYPE_ARRAY and not (blink_events_value as Array).is_empty():
		var blink_events: Array = blink_events_value
		var blink_segment_duration := maxf(1.0, float(profile.get("blink_segment_duration", 4.5)))
		var blink_schedule_position := fposmod(clock + float(profile.get("blink_offset", 0.0)), blink_segment_duration * float(blink_events.size()))
		var blink_event_index := clampi(int(floor(blink_schedule_position / blink_segment_duration)), 0, blink_events.size() - 1)
		var blink_segment_position := fposmod(blink_schedule_position, blink_segment_duration)
		var blink_event: Dictionary = blink_events[blink_event_index] if typeof(blink_events[blink_event_index]) == TYPE_DICTIONARY else {}
		var blink_start := float(blink_event.get("start", 0.0))
		var blink_duration := maxf(0.04, float(blink_event.get("duration", 0.10)))
		blinking = blink_segment_position >= blink_start and blink_segment_position < blink_start + blink_duration
		if bool(blink_event.get("double", false)):
			var double_start := blink_start + blink_duration + 0.13
			blinking = blinking or (blink_segment_position >= double_start and blink_segment_position < double_start + blink_duration * 0.92)
	else:
		var blink_position := fposmod(clock + float(profile.get("blink_offset", 0.0)), float(profile.get("blink_period", 4.5)))
		blinking = blink_position < 0.11
		if bool(profile.get("double_blink", false)):
			blinking = blinking or (blink_position > 0.22 and blink_position < 0.31)
	var head_x := 0.0
	var head_y := sin(clock * float(profile.get("breath_tempo", 1.0)) * 0.53 + phase) * 0.24
	match pose:
		"chin_touch":
			head_x = float(gesture_side) * gesture_amount * 0.8
			head_y += gesture_amount * 0.7
		"shoulder_roll":
			head_x = -float(gesture_side) * gesture_amount * 0.7
		"counter_tap", "card_check":
			head_y += gesture_amount * 0.8
		"lookaround":
			head_x = float(gesture_side) * gesture_amount * 0.8
		"head_scratch":
			head_x = float(gesture_side) * gesture_amount * 0.65
			head_y += gesture_amount * 0.45
		"stretch":
			head_y -= gesture_amount * 0.9
		"hand_on_hip", "weight_shift":
			head_x = float(gesture_side) * gesture_amount * 0.55
		"wrist_check", "rub_hands":
			head_y += gesture_amount * 0.45
		"neck_stretch":
			head_x = float(gesture_side) * gesture_amount * 1.0
			head_y += gesture_amount * 0.30
	var sway := sin(clock * float(profile.get("sway_tempo", 0.55)) + phase) * float(profile.get("sway_amount", 1.0))
	sway += sin(clock * float(profile.get("sway_secondary_tempo", 0.24)) + phase * 1.73) * float(profile.get("sway_secondary_amount", 0.2))
	var bob := sin(clock * float(profile.get("breath_tempo", 1.0)) + phase) * float(profile.get("bob_amount", 0.6))
	bob += sin(clock * float(profile.get("bob_secondary_tempo", 0.32)) + phase * 1.31) * float(profile.get("bob_secondary_amount", 0.1))
	if pose == "weight_shift":
		sway += float(gesture_side) * gesture_amount * 1.25
		bob += gesture_amount * 0.25
	return {
		"pose": pose,
		"gesture_amount": gesture_amount,
		"gesture_side": gesture_side,
		"sway": sway,
		"bob": bob,
		"head_x": head_x,
		"head_y": head_y,
		"eye_offset": eye_offset,
		"blink": blinking,
	}


func _character_actor_identity(object_data: Dictionary, actor: Dictionary, member: Dictionary, member_index: int) -> String:
	var object_id := str(object_data.get("id", object_data.get("source_id", object_data.get("icon_key", "character")))).strip_edges()
	var model: Dictionary = member.get("model", {}) if typeof(member.get("model", {})) == TYPE_DICTIONARY else {}
	var member_id := ""
	for candidate in [member.get("character_id", ""), member.get("id", ""), member.get("name", ""), model.get("id", ""), model.get("name", "")]:
		member_id = str(candidate).strip_edges()
		if not member_id.is_empty():
			break
	if member_id.is_empty():
		member_id = str(actor.get("character_id", actor.get("id", "member_%d" % member_index))).strip_edges()
	return "object:%s/member:%d:%s" % [object_id, member_index, member_id]


func draw_actor(rect: Rect2, object_data: Dictionary) -> void:
	var actor: Dictionary = object_data.get("character_actor", {}) if typeof(object_data.get("character_actor", {})) == TYPE_DICTIONARY else {}
	if actor.is_empty():
		return
	var members: Array = actor.get("members", []) if typeof(actor.get("members", [])) == TYPE_ARRAY else []
	var portrait_count := clampi(int(actor.get("portrait_count", maxi(1, members.size()))), 1, 3)
	var faceless := str(actor.get("presentation", "")) == "faceless_silhouette"
	var member_scales := _character_actor_member_scales(rect, object_data, actor)
	var foot_y := rect.end.y - 2.0
	# Stagger the full-size crew at the velvet rope so all three faces read.
	var at_rope := canvas.environment_id == "small_underground_casino" and portrait_count == 3 and _character_actor_is_crew_group(object_data, actor)
	var flank := rect.size.x * (0.35 if at_rope else 0.20)
	var back_y := foot_y - (14.0 if at_rope else 1.0)
	if portrait_count >= 2:
		var left_member: Dictionary = members[1] if members.size() > 1 and typeof(members[1]) == TYPE_DICTIONARY else {}
		draw_member(object_data, actor, left_member, 1, faceless, Vector2(rect.get_center().x - flank, back_y), float(member_scales[1]))
	if portrait_count >= 3:
		var right_member: Dictionary = members[2] if members.size() > 2 and typeof(members[2]) == TYPE_DICTIONARY else {}
		draw_member(object_data, actor, right_member, 2, faceless, Vector2(rect.get_center().x + flank, back_y), float(member_scales[2]))
	var lead_member: Dictionary = members[0] if not members.is_empty() and typeof(members[0]) == TYPE_DICTIONARY else {}
	draw_member(object_data, actor, lead_member, 0, faceless, Vector2(rect.position.x + rect.size.x * 0.50, foot_y), float(member_scales[0]))
	var show_badge := canvas.object_labels_and_borders_enabled and canvas._scene_object_cues_visible(object_data)
	var event_icon := canvas._object_icon_texture(object_data) if show_badge else null
	if event_icon != null:
		var icon_size := clampf(minf(rect.size.x, rect.size.y) * 0.30, 22.0, 32.0)
		var icon_rect := Rect2(rect.end - Vector2(icon_size + 3.0, icon_size + 3.0), Vector2(icon_size, icon_size))
		canvas._draw_live_texture_icon(event_icon, icon_rect, object_data, VisualStyle.CYAN_2, true, bool(object_data.get("disabled", false)))


func _character_actor_member_scales(rect: Rect2, object_data: Dictionary, actor: Dictionary) -> Array:
	var members: Array = actor.get("members", []) if typeof(actor.get("members", [])) == TYPE_ARRAY else []
	var portrait_count := clampi(int(actor.get("portrait_count", maxi(1, members.size()))), 1, 3)
	var width_requirement := 54.0 + float(portrait_count - 1) * 38.0
	var base_scale := clampf(minf(rect.size.y / 86.0, rect.size.x / width_requirement), 0.42, 0.74)
	var full_size_group := portrait_count >= 3 and _character_actor_is_crew_group(object_data, actor)
	var scales: Array = []
	for member_index in range(portrait_count):
		var member: Dictionary = members[member_index] if member_index < members.size() and typeof(members[member_index]) == TYPE_DICTIONARY else {}
		var depth_scale := 1.0 if member_index == 0 or full_size_group else 0.82
		scales.append(base_scale * depth_scale * _character_actor_scale(member))
	return scales


func _character_actor_is_crew_group(object_data: Dictionary, actor: Dictionary) -> bool:
	return str(actor.get("character_pool_id", "")).strip_edges() == "crew_regulars" \
		or str(actor.get("character_identity_key", "")).strip_edges() == "the_crew" \
		or str(object_data.get("source_id", "")).strip_edges() == "the_crew" \
		or str(object_data.get("id", "")).strip_edges() == "lender:the_crew"


func _scenario_actor_pose_allows_idle_routine(object_data: Dictionary, role: String, semantic_pose: String) -> bool:
	var interaction_type := str(object_data.get("interaction_type", object_data.get("type", ""))).strip_edges()
	if interaction_type != "scenario_actor":
		return semantic_pose in ["", "idle", "watch", "watching"]
	if role.to_lower() not in ["idle", "watch", "guard", "work"]:
		return false
	if semantic_pose.begins_with("aftermath_"):
		return true
	return semantic_pose in [
		"", "idle", "watch", "watching", "waiting", "working", "observing",
		"arrival", "awaiting_choice", "waiting_on_choice", "watching_return", "finished", "relieved",
	]


func _character_actor_member_idle_state(object_data: Dictionary, actor: Dictionary, member: Dictionary, member_index: int, clock: float) -> Dictionary:
	var role := str(member.get("role", actor.get("role", "staff")))
	var identity := _character_actor_identity(object_data, actor, member, member_index)
	var idle_profile := _character_idle_profile(identity, role)
	var idle_state := _character_idle_state(idle_profile, clock)
	var semantic_pose := str(member.get("pose", actor.get("pose", object_data.get("pose", "idle")))).strip_edges()
	if semantic_pose.is_empty():
		semantic_pose = "idle"
	if not _scenario_actor_pose_allows_idle_routine(object_data, role, semantic_pose):
		idle_state["pose"] = semantic_pose
		idle_state["gesture_amount"] = 1.0
	return idle_state


func draw_member(object_data: Dictionary, actor: Dictionary, member: Dictionary, member_index: int, faceless: bool, foot: Vector2, scale_value: float, target: PaintLayers = null) -> void:
	var idle_state := _character_actor_member_idle_state(object_data, actor, member, member_index, canvas.flicker)
	var animated_foot := foot + Vector2(float(idle_state.get("sway", 0.0)), float(idle_state.get("bob", 0.0)))
	var style := member_style(member, actor, faceless, idle_state)
	if style.identity.is_empty():
		style.identity = str(object_data.get("actor_id", ""))
	TableGameVisualsScript._draw_table_character(ink if target == null else target, style, animated_foot, scale_value, canvas.flicker)


func member_style(member: Dictionary, actor: Dictionary, faceless: bool, idle_state: Dictionary) -> Dictionary:
	var model: Dictionary = member.get("model", {}) if typeof(member.get("model", {})) == TYPE_DICTIONARY else {}
	return {
		"name": "",
		"identity": Wardrobe.identity(member, actor),
		"skin": VisualStyle.DARK_3 if faceless else _character_actor_color(model, "skin_color", Color("#c49371")),
		"hair": VisualStyle.DARK if faceless else _character_actor_color(model, "hair_color", _character_actor_color(actor, "hair_color", VisualStyle.SHADOW)),
		"jacket": VisualStyle.SHADOW if faceless else _character_actor_color(model, "jacket_color", _character_actor_color(actor, "jacket_color", VisualStyle.BLUE)),
		"accent": VisualStyle.SOFT if faceless else _character_actor_color(model, "accent_color", VisualStyle.CYAN_2),
		"role": str(member.get("role", actor.get("role", "staff"))),
		"pose": str(idle_state.get("pose", "idle")),
		"gesture_amount": float(idle_state.get("gesture_amount", 0.0)),
		"gesture_side": int(idle_state.get("gesture_side", 1)),
		"eye_offset": float(idle_state.get("eye_offset", 0.0)),
		"blink": bool(idle_state.get("blink", false)),
		"head_x": float(idle_state.get("head_x", 0.0)),
		"head_y": float(idle_state.get("head_y", 0.0)),
		"sway_amount": 0.0,
		"holding_card": false,
		"silhouette": str(model.get("silhouette", actor.get("silhouette", "coat"))),
		"pattern": str(model.get("pattern", "")),
		"pattern_color": Color.from_string(str(model.get("pattern_color", "")), Color("#c9973f")),
		"faceless": faceless,
	}


func _character_actor_color(source: Dictionary, field: String, fallback: Color) -> Color:
	var text := str(source.get(field, "")).strip_edges()
	return Color(text) if not text.is_empty() and Color.html_is_valid(text) else fallback


func _character_actor_scale(member: Dictionary) -> float:
	var model: Dictionary = member.get("model", {}) if typeof(member.get("model", {})) == TYPE_DICTIONARY else {}
	var authored_scale := clampf(float(model.get("scale", 1.0)), 0.75, 1.25)
	return lerpf(0.90, 1.08, (authored_scale - 0.75) / 0.50)
