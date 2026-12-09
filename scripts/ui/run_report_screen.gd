class_name RunReportScreen
extends "res://scripts/ui/victory_cashout_art.gd"

signal new_run_requested
signal home_requested
signal main_menu_requested
signal copy_seed_requested(seed: String)
signal ticket_shelf_requested
signal bag_claim_requested(marker_id: String)
signal take_home_item_claim_requested(item_id: String)

const Slip := preload("res://scripts/ui/run_report_slip.gd")
const Tab := preload("res://scripts/ui/run_report_tab.gd")
const Model := preload("res://scripts/ui/run_report_view_model.gd")
const Foley := preload("res://scripts/ui/roadside_material_audio.gd")
const Map := preload("res://scripts/ui/world_map_canvas.gd")
const Timeline := preload("res://scripts/ui/run_report_timeline_canvas.gd")
const TAB_NAMES := ["Result", "Route", "Accounts", "Inventory"]
const OXBLOOD := Color("#6d3340")
const DYES := [Color("#27574e"),Color("#38596b"),Color("#7b493d"),Color("#654459")]
const REPLAY_SECONDS := 7.0

var report_model: Dictionary = {}
var reduce_motion := false
var small_screen_mode := false
var replay_progress := 0.0
var replay_playing := false
var timeline_install_count := 0
var map_canvas: WorldMapCanvas
var timeline_canvas: RunReportTimelineCanvas
var ticket_button: Tab
var new_run_button: Tab
var home_button: Tab
var main_menu_button: Tab

var stage := Control.new()
var tray := Control.new()
var slips: Array[Slip] = []
var outgoing: Array[Slip] = []
var tabs: Array[Tab] = []
var records: Dictionary = {}
var tools_by_id := {}
var sound: Foley
var prize_stamp: Texture2D
var section := 0
var side := 0
var sheet := 0
var compact := false
var tall := false
var active_motion := ""
var elapsed := 0.0
var ticket_scale := 1.0
var slots: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var paper_area := Rect2()
var current_clock := ""
var current_heat := ""
var claim_options: Array = []
var claim_index := 0
var old_single_side := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	accessibility_name = "End of run"
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	tray.mouse_filter = MOUSE_FILTER_IGNORE
	tray.clip_contents = true
	add_child(stage)
	stage.add_child(tray)
	for i in 2:
		slips.append(_make_slip())
	for i in 2:
		outgoing.append(_make_slip())
		outgoing[i].hide()
	for i in TAB_NAMES.size():
		tabs.append(_button(TAB_NAMES[i],"index",DYES[i],_choose_section.bind(i)))
	new_run_button = _button("New run","cloth",GREEN,func(): new_run_requested.emit())
	home_button = _button("Home","cloth",OXBLOOD,func(): home_requested.emit())
	main_menu_button = _button("Main menu","cloth",BLUE,func(): main_menu_requested.emit())
	ticket_button = _button("Take tickets home","paper",PAPER,func(): ticket_shelf_requested.emit())
	ticket_button.hide()
	tools_by_id.seed = _button("Copy seed","paper",PAPER,_copy_seed)
	tools_by_id.other = _button("Settlement  ›","paper",PAPER,_other_side)
	tools_by_id.previous = _button("‹","paper",PAPER,_step_sheet.bind(-1))
	tools_by_id.next = _button("›","paper",PAPER,_step_sheet.bind(1))
	tools_by_id.play = _button("Play route","paper",PAPER,_on_play_pressed)
	tools_by_id.back_choice = _button("‹","paper",PAPER,_step_choice.bind(-1))
	tools_by_id.next_choice = _button("›","paper",PAPER,_step_choice.bind(1))
	tools_by_id.claim = _button("Bring home","cloth",GREEN,_claim)
	map_canvas = Map.new()
	map_canvas.mouse_filter = MOUSE_FILTER_STOP
	map_canvas.clip_contents = true
	map_canvas.tooltip_text = "Drag to pan. Scroll to zoom."
	slips[0].add_child(map_canvas)
	timeline_canvas = Timeline.new()
	timeline_canvas.seek_requested.connect(_on_timeline_seek)
	timeline_canvas.accessibility_name = "Heat timeline. Use the arrow keys to seek."
	timeline_canvas.focus_mode = FOCUS_ALL
	slips[1].add_child(timeline_canvas)
	resized.connect(_layout)
	get_window().size_changed.connect(_layout)
	set_process(false)
	_layout()


func _make_slip() -> Slip:
	var ticket := Slip.new()
	ticket.mouse_filter = MOUSE_FILTER_IGNORE
	ticket.size = Slip.PAGE
	tray.add_child(ticket)
	return ticket


func _button(caption: String, material: String, color: Color, action: Callable) -> Tab:
	var button := Tab.new()
	button.setup(caption,material,color)
	button.pressed.connect(action)
	stage.add_child(button)
	return button


func set_report(model: Dictionary) -> void:
	var fresh: bool = report_model.is_empty() or report_model.get("seed") != model.get("seed") or report_model.get("outcome") != model.get("outcome")
	report_model = model
	if not sound:
		sound = Foley.new()
		add_child(sound)
		prize_stamp = load("res://assets/art/victory/stamp.webp")
		for slip in slips: slip.stamp_tool = prize_stamp
	if fresh:
		section = 0
		side = 0
		sheet = 0
		claim_index = 0
	var tutorial := bool(model.get("tutorial_failure",false))
	_caption(new_run_button,"Restart tutorial" if tutorial else "New run")
	_caption(home_button,"Start normal run" if tutorial else "Home")
	_prepare_records()
	claim_options.clear()
	for kind in ["bag_reward","take_home_item_reward"]:
		var reward: Dictionary = model.get(kind,{})
		if not reward.get("pending",false): continue
		for choice: Dictionary in reward.get("choices",[]):
			var id := str(choice.get("marker_id" if kind=="bag_reward" else "id",""))
			if not id.is_empty():
				claim_options.append({"kind":kind,"id":id,"name":str(choice.get("display_name",id))})
	claim_index = clampi(claim_index,0,maxi(0,claim_options.size()-1))
	for button: Tab in [new_run_button,home_button,main_menu_button]: button.disabled = not claim_options.is_empty()
	var timeline: Dictionary = model.get("timeline",{})
	timeline_canvas.set_timeline(timeline)
	map_canvas.set_map_snapshot(model.get("map_snapshot",{}))
	map_canvas.set_run_report_replay(timeline.get("travel_keyframes",[]),reduce_motion,timeline.get("replay_segments",[]))
	timeline_install_count += 1
	replay_playing = false
	_seek(1.0 if reduce_motion else 0.0)
	var prize_kind := str(model.get("meta_reward",{}).get("kind",""))
	var plates := {"heist_gold":"bullion","players_card_minted":"players_card","grand_casino_chips":"chip_rack"}
	var path: String = "res://assets/art/victory/%s.webp" % plates[prize_kind] if plates.has(prize_kind) else str(model.get("outcome",{}).get("icon_path",""))
	slips[1].reward_art = load(path) if not path.is_empty() and ResourceLoader.exists(path) else null
	var peak := 0
	for sample: Dictionary in timeline.get("heat_samples",[]): peak = maxi(peak,int(sample.get("heat_value",0)))
	var legs := 0
	for segment: Dictionary in timeline.get("replay_segments",[]):
		if segment.get("kind")=="travel": legs += 1
	for slip in slips:
		slip.peak_heat = peak
		slip.stops = legs
		slip.award_choices = not claim_options.is_empty()
	_bind_slips()
	_layout()
	if fresh:
		_begin("issue")
		if is_visible_in_tree(): tabs[0].grab_focus.call_deferred()


func _prepare_records() -> void:
	records = {4:[],5:[],6:[],7:[]}
	for row: Dictionary in report_model.get("money_rows",[]):
		var net := int(row.get("net",0))
		var chips: bool = row.get("currency")=="chips"
		var amount := "%+d chips" % net if chips else "%s$%d" % ["+" if net>=0 else "−",absi(net)]
		records[4].append({"label":row.get("label","Source"),"detail":"Chips" if chips else "Cash","amount":amount,"ink":GREEN if net>=0 else OXBLOOD})
	for row: Dictionary in report_model.get("debts",[]):
		records[5].append({"label":row.get("lender","Lender"),"detail":str(row.get("outcome","Outstanding")).capitalize(),"amount":"$%d" % int(row.get("amount",0)),"ink":GREEN if row.get("tone")=="settled" else OXBLOOD})
	for kind in ["kept","pawned","sold"]:
		for row: Dictionary in report_model.get("items",{}).get(kind,[]):
			var path := str(row.get("icon_path",""))
			var info: String = "Carried" if kind=="kept" else str(kind).capitalize()
			if kind=="pawned": info += " · "+str(row.get("fate","held"))
			var amount := "$%d" % int(row.get("price",0)) if kind=="sold" else ""
			if int(row.get("count",1))>1: info += " ×%d" % int(row.count)
			records[6].append({"label":row.get("label","Item"),"detail":info,"amount":amount,
				"texture":load(path) if not path.is_empty() and ResourceLoader.exists(path) else null})
	var stock_update := str(report_model.get("bag_reward",{}).get("stock_update",""))
	if not stock_update.is_empty(): records[7].append({"label":"Sal’s stock","detail":stock_update})
	for line in report_model.get("release_0_6",{}).get("summary_lines",[]):
		var parts := str(line).split(" | ")
		var name := parts[0]
		parts.remove_at(0)
		# Long game lists continue as named entries on the following slip.
		while parts.size()>0:
			var detail := PackedStringArray()
			while parts.size()>0 and (detail.is_empty() or (" · ".join(detail)).length()+parts[0].length()<70):
				detail.append(parts[0])
				parts.remove_at(0)
			records[7].append({"label":name,"detail":" · ".join(detail)})
		if str(line).find(" | ")<0: records[7].append({"label":name})


func clear_report() -> void:
	report_model = {}
	records.clear()
	claim_options.clear()
	replay_playing = false
	active_motion = ""
	set_process(false)
	if sound: sound.silence()
	if map_canvas:
		map_canvas.set_map_snapshot({})
		map_canvas.set_run_report_replay([],reduce_motion,[])
		timeline_canvas.set_timeline({})
	for slip in slips+outgoing:
		slip.reward_art = null
		slip.bind({},0,[],0)
	queue_redraw()


func set_small_screen_mode(enabled: bool) -> void:
	small_screen_mode = enabled
	_layout()


func set_reduce_motion(enabled: bool) -> void:
	if reduce_motion==enabled: return
	reduce_motion = enabled
	if report_model.is_empty() or not map_canvas: return
	var timeline: Dictionary = report_model.get("timeline",{})
	map_canvas.set_run_report_replay(timeline.get("travel_keyframes",[]),enabled,timeline.get("replay_segments",[]))
	replay_playing = false
	_seek(1.0 if enabled else 0.0)
	_finish_motion()
	_controls()


func _bind_slips() -> void:
	for i in 2:
		var id := section*2+i
		slips[i].bind(report_model,id,records.get(id,[]),sheet)
		slips[i].clock_line = current_clock
		slips[i].heat_line = current_heat
	for i in tabs.size():
		tabs[i].selected = i==section
		tabs[i].queue_redraw()
	var outcome: Dictionary = report_model.get("outcome",{})
	accessibility_description = "%s. %s. Final score %d. %s." % [outcome.get("title",""),outcome.get("how",""),
		int(report_model.get("score",{}).get("final_score",0)),outcome.get("where","")]
	for i in 2:
		var slip := slips[i]
		slip.accessibility_name = Slip.SECTIONS[slip.page_id]
		var words := PackedStringArray()
		for entry: Dictionary in slip.entries.slice(sheet*Slip.ROWS,(sheet+1)*Slip.ROWS):
			words.append("%s %s %s" % [entry.get("label",""),entry.get("detail",""),entry.get("amount","")])
		if slip.page_id==1:
			words.append(str(report_model.get("meta_reward",{}).get("title","")))
			words.append(str(report_model.get("take_home_item_reward",{}).get("summary_line","")))
			var bag: Dictionary = report_model.get("bag_reward",{})
			words.append(" ".join(bag.get("stored_lines",bag.get("summary_lines",[]))))
		slip.accessibility_description = ". ".join(words)


func _switch(to: int, face: int, index: int) -> void:
	if section==to and side==face and sheet==index: return
	_finish_motion()
	old_single_side = side
	for i in 2:
		var previous := slips[i]
		outgoing[i].bind(report_model,previous.page_id,previous.entries,sheet)
		outgoing[i].reward_art = previous.reward_art
		outgoing[i].clock_line = current_clock
		outgoing[i].heat_line = current_heat
		outgoing[i].peak_heat = previous.peak_heat
		outgoing[i].stops = previous.stops
	if section!=to: replay_playing = false
	section = to
	side = face
	sheet = index
	_bind_slips()
	_begin("exchange")


func _choose_section(id: int) -> void:
	if id!=section: _switch(id,0,0)
	elif active_motion=="issue": _finish_motion()


func _other_side() -> void:
	_switch(section,1-side,0)


func _sheets() -> int:
	var n := section*2
	var count := (records.get(n+side,[]) as Array).size() if compact else maxi((records.get(n,[]) as Array).size(),(records.get(n+1,[]) as Array).size())
	return maxi(1,ceili(float(count)/Slip.ROWS))


func _step_sheet(amount: int) -> void:
	_switch(section,side,clampi(sheet+amount,0,_sheets()-1))


func _step_choice(amount: int) -> void:
	if not claim_options.is_empty():
		claim_index = posmod(claim_index+amount,claim_options.size())
		_controls()


func _claim() -> void:
	if claim_options.is_empty(): return
	var choice: Dictionary = claim_options[claim_index]
	if choice.kind=="bag_reward": bag_claim_requested.emit(choice.id)
	else: take_home_item_claim_requested.emit(choice.id)


func _copy_seed() -> void:
	copy_seed_requested.emit(str(report_model.get("seed","")))


func _on_play_pressed() -> void:
	if reduce_motion: return
	if not replay_playing and replay_progress>=1: _seek(0)
	replay_playing = not replay_playing
	_controls()
	set_process(replay_playing or not active_motion.is_empty())


func _on_timeline_seek(progress: float) -> void:
	replay_playing = false
	_seek(progress)
	_controls()
	set_process(not active_motion.is_empty())


func _seek(value: float) -> void:
	replay_progress = clampf(value,0,1)
	map_canvas.set_run_report_replay_progress(replay_progress)
	timeline_canvas.set_replay_progress(replay_progress)
	var timeline: Dictionary = report_model.get("timeline",{})
	var cursor := Model.cursor_for_progress(timeline,replay_progress)
	current_clock = "%s  ·  %s" % [Model.format_game_clock(cursor.game_clock_minutes),"Traveling" if cursor.phase=="travel" else "At venue"]
	var samples: Array = timeline.get("heat_samples",[])
	var heat := int(samples[clampi(int(cursor.sample_index),0,samples.size()-1)].get("heat_value",0)) if not samples.is_empty() else 0
	current_heat = "Heat   %d / 100" % heat
	slips[1].clock_line = current_clock
	slips[1].heat_line = current_heat
	slips[1].queue_redraw()


func _begin(kind: String) -> void:
	active_motion = kind
	elapsed = 0
	if reduce_motion:
		_finish_motion()
		return
	if sound and is_visible_in_tree(): sound.tap(Foley.SLIP if kind=="issue" else Foley.SLEEVE_FREE,-14)
	_pose()
	_controls()
	set_process(true)


func _finish_motion() -> void:
	active_motion = ""
	for old in outgoing:
		old.hide()
		old.bind({},0,[],0)
	for slip in slips:
		slip.progress = 1
		slip.queue_redraw()
	_pose()
	_controls()
	set_process(replay_playing)


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if not active_motion.is_empty():
		var before := elapsed
		elapsed += delta
		if active_motion=="issue":
			var impact := 0.74*1.18
			if before<impact and elapsed>=impact and sound: sound.tap(Foley.LID_STOP,-13)
			slips[0].progress = clampf(elapsed/1.18,0,1)
			slips[0].queue_redraw()
		if elapsed>=_duration(): _finish_motion()
		else: _pose()
	if replay_playing:
		_seek(replay_progress+delta/REPLAY_SECONDS)
		if replay_progress>=1:
			replay_playing = false
			_controls()
			set_process(not active_motion.is_empty())


func _duration() -> float:
	return 1.18 if active_motion=="issue" else 0.42


func _caption(button: Tab, label: String) -> void:
	if button.caption != label:
		button.caption = label
		button.accessibility_name = label
		button.queue_redraw()


func _layout() -> void:
	if not is_node_ready() or size.x<2 or size.y<2: return
	tall = size.aspect()<1.18
	compact = tall or small_screen_mode or mini(roundi(size.x),get_window().size.x)<730
	field = Vector2(478,598) if tall else (Vector2(664,454) if compact else Vector2(1024,580))
	var unit := minf(size.x/field.x,size.y/field.y)
	board = Transform2D(0,Vector2.ONE*unit,0,(size-field*unit)*0.5)
	stage.position = board.origin
	stage.scale = Vector2.ONE*unit
	stage.size = field
	if tall:
		paper_area = Rect2(16,98,446,399)
	elif compact:
		paper_area = Rect2(173,34,452,350)
	else:
		paper_area = Rect2(47,92,930,396)
	tray.position = paper_area.position
	tray.size = paper_area.size
	ticket_scale = minf(paper_area.size.y/Slip.PAGE.y,(paper_area.size.x-(0 if compact else 22))/(440 if compact else 880))
	var width := 440*ticket_scale
	slots[0] = Vector2((paper_area.size.x-width)*(0.5 if compact else 0),0)
	slots[1] = slots[0] if compact else Vector2(paper_area.size.x-width,0)
	for i in 4:
		var rail := Rect2(55+i*133,42,124,41)
		if tall: rail = Rect2(16+i*112,51,109,38)
		elif compact: rail = Rect2(16,62+i*45,135,39)
		_place(tabs[i],rail)
	var bottom := 517.0
	if tall: bottom=546
	elif compact: bottom=399
	var left := (field.x-((145*3+18) if tall else (144*3+22)))*0.5 if compact else 49.0
	var spacing := 149.0 if tall else 153.0
	for i in 3:
		_place([new_run_button,home_button,main_menu_button][i],Rect2(left+i*spacing,bottom,144,40))
	_place(ticket_button,Rect2(25 if compact else 535,503 if tall else (307 if compact else 518),145 if compact else 169,37))
	if compact and not tall: _place(ticket_button,Rect2(15,322,139,53))
	_place(tools_by_id.seed,Rect2(field.x-130,9 if compact else 31,109,32))
	if compact and not tall: _place(tools_by_id.seed,Rect2(16,274,135,34))
	_place(tools_by_id.other,Rect2(279 if tall else 16,502 if tall else 235,173 if tall else 135,37))
	var pager_start := field.x-146
	var pager_y := 514 if not compact else (502 if tall else 367)
	for i in 2:
		var btn: Tab = tools_by_id.previous if i==0 else tools_by_id.next
		var pos := Vector2(pager_start+i*60,pager_y)
		if compact and not tall: pos = Vector2(620,140+i*58)
		if tall: pos = Vector2(180+i*47,502)
		_place(btn,Rect2(pos,Vector2(40,37)))
	_place(map_canvas,Rect2(23,93,394,239))
	_place(timeline_canvas,Rect2(24,147,392,122))
	var p := paper_area.position+slots[1]
	_place(tools_by_id.play,Rect2(p+Vector2(284,308)*ticket_scale,Vector2(126,43)*ticket_scale))
	for i in 3:
		var rects := [Rect2(23,197,40,42),Rect2(377,197,40,42),Rect2(72,197,296,42)]
		var rect: Rect2 = rects[i]
		_place([tools_by_id.back_choice,tools_by_id.next_choice,tools_by_id.claim][i],Rect2(p+rect.position*ticket_scale,rect.size*ticket_scale))
	sheet = clampi(sheet,0,_sheets()-1)
	if not report_model.is_empty(): _bind_slips()
	_pose()
	_controls()
	queue_redraw()


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _pose() -> void:
	if not is_node_ready(): return
	var moving := not active_motion.is_empty()
	for i in 2:
		var slip := slips[i]
		slip.visible = not compact or i==side
		slip.scale = Vector2.ONE*ticket_scale
		var delay := i*0.055 if not compact else 0.0
		var feed := smoothstep(0.0,0.36,elapsed-delay) if moving else 1.0
		var length := Slip.PAGE.y*ticket_scale
		slip.position = slots[i]+Vector2(0, -length*(1-feed)+sin(PI*feed)*3)
		var old := outgoing[i]
		old.visible = active_motion=="exchange" and (not compact or i==old_single_side) and elapsed<0.27
		if old.visible:
			var fall := smoothstep(0,0.27,elapsed)
			old.scale = slip.scale
			old.position = slots[i]+Vector2(10*fall,length*fall)
			old.rotation = fall*0.035
	if not moving: queue_redraw()


func _controls() -> void:
	if not is_node_ready(): return
	var map_open := section==1 and not report_model.is_empty()
	map_canvas.visible = map_open
	timeline_canvas.visible = map_open
	tools_by_id.other.visible = compact
	_caption(tools_by_id.other,(["Outcome","Map","Cash flow","Items"][section]+"  ‹") if side==1 else (["Settlement","Heat","Debts","Field notes"][section]+"  ›"))
	var count := _sheets()
	tools_by_id.previous.visible = count>1
	tools_by_id.next.visible = count>1
	tools_by_id.previous.disabled = sheet<=0
	tools_by_id.next.disabled = sheet+1>=count
	tools_by_id.play.visible = map_open and (not compact or side==1) and not reduce_motion and active_motion.is_empty()
	_caption(tools_by_id.play,"Pause" if replay_playing else ("Replay" if replay_progress>=1 else "Play route"))
	var pending := section==0 and not claim_options.is_empty() and (not compact or side==1) and active_motion.is_empty()
	for id in ["claim","back_choice","next_choice"]: tools_by_id[id].visible = pending
	if pending: _caption(tools_by_id.claim,"Keep "+str(claim_options[claim_index].name))
	tools_by_id.seed.tooltip_text = str(report_model.get("seed",""))
	queue_redraw()


func _draw() -> void:
	if report_model.is_empty(): return
	_table()
	draw_set_transform_matrix(board)
	var title := "Beat the House   /   Run report"
	if compact and not tall:
		_wrapped("Run report",Rect2(16,13,146,41),24,CREAM,1,false,true)
	else:
		_ink(title,Vector2(19 if tall else 49,33),420,19,CREAM,false,true)
	if not compact and section!=0:
		var seed := str(report_model.get("seed",""))
		draw_string(ThemeDB.fallback_font,Vector2(608,52),seed,HORIZONTAL_ALIGNMENT_RIGHT,267,14,Color("#d9cfb7"))
	# Paired brass feed slots sit behind the paper so the teeth emerge in order.
	for i in (1 if compact else 2):
		var x := paper_area.position.x+slots[i].x
		var y := paper_area.position.y
		var width := Slip.PAGE.x*ticket_scale
		draw_rect(Rect2(x+3,y+8,width,Slip.PAGE.y*ticket_scale-2),SHADOW)
		var rail := Rect2(x-4,y-9,width+8,11)
		draw_rect(rail,Color("#624b39"))
		draw_rect(Rect2(rail.position,Vector2(rail.size.x,3)),BRASS)
		draw_rect(Rect2(x,y-4,width,6),Color("#181d1b"))
		for bolt in [x+1,x+width-1]: draw_circle(Vector2(bolt,y-5),1.5,CREAM)
	if _sheets()>1 and not compact:
		_ink("%d / %d" % [sheet+1,_sheets()],Vector2(field.x-222,540),72,15,PAPER,true)
