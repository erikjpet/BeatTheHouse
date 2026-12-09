class_name RunReportScreen
extends "res://scripts/ui/run_report_counter_art.gd"

signal new_run_requested
signal home_requested
signal main_menu_requested
signal copy_seed_requested(seed: String)
signal ticket_shelf_requested
signal bag_claim_requested(marker_id: String)
signal take_home_item_claim_requested(item_id: String)

const Tab := preload("res://scripts/ui/run_report_tab.gd")
const Model := preload("res://scripts/ui/run_report_view_model.gd")
const Foley := preload("res://scripts/ui/roadside_material_audio.gd")
const TravelArt := preload("res://scripts/ui/travel_presentation_catalog.gd")
const Map := preload("res://scripts/ui/world_map_canvas.gd")
const Timeline := preload("res://scripts/ui/run_report_timeline_canvas.gd")
const REPLAY_SECONDS := 7.0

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
var buttons := {}
var page_buttons := {}
var note_labels := {}
var hints := {}
var sound: Foley
var claim_options: Array = []
var claim_index := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	accessibility_name = "End-of-run recap"
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(stage)
	map_canvas = Map.new()
	map_canvas.clip_contents = true
	map_canvas.tooltip_text = "Drag to pan. Scroll to zoom."
	stage.add_child(map_canvas)
	timeline_canvas = Timeline.new()
	timeline_canvas.seek_requested.connect(_on_timeline_seek)
	timeline_canvas.accessibility_name = "Heat timeline. Use the arrow keys to seek."
	timeline_canvas.focus_mode = FOCUS_ALL
	stage.add_child(timeline_canvas)
	new_run_button = _button("New run","cloth",GREEN,func(): new_run_requested.emit())
	home_button = _button("Home","cloth",OXBLOOD,func(): home_requested.emit())
	main_menu_button = _button("Main menu","cloth",BLUE,func(): main_menu_requested.emit())
	ticket_button = _button("Take tickets home","paper",PAPER,func(): ticket_shelf_requested.emit())
	ticket_button.hide()
	buttons.seed = _button("Copy seed","paper",PAPER,func(): copy_seed_requested.emit(str(report_model.get("seed",""))))
	buttons.play = _button("Play route","paper",PAPER,_on_play_pressed)
	for key in ROW_COUNTS:
		page_buttons[key] = _button("More  ›","paper",PAPER,_next_page.bind(key))
	buttons.previous = _button("‹","paper",PAPER,_step_choice.bind(-1))
	buttons.next = _button("›","paper",PAPER,_step_choice.bind(1))
	buttons.claim = _button("Bring home","cloth",GREEN,_claim)
	for key in ["header","payout","money","debt","items"]:
		hints[key] = _hint()
	for name in NOTE_NAMES: note_labels[name] = _hint()
	resized.connect(_layout)
	get_window().size_changed.connect(_layout)
	set_process(false)
	_layout()


func _hint() -> Control:
	var area := Control.new()
	area.mouse_filter = MOUSE_FILTER_PASS
	area.focus_mode = FOCUS_ACCESSIBILITY
	stage.add_child(area)
	stage.move_child(area,0)
	return area


func _button(caption: String, material: String, color: Color, action: Callable) -> Tab:
	var button := Tab.new()
	button.setup(caption,material,color)
	button.pressed.connect(action)
	stage.add_child(button)
	return button


func _texture(path: String) -> Texture2D:
	return load(path) if not path.is_empty() and ResourceLoader.exists(path) else null


func _art() -> void:
	if not sound:
		sound = Foley.new()
		add_child(sound)
		for i in NOTE_NAMES.size():
			pictures[NOTE_NAMES[i]] = _texture("res://assets/art/"+str(NOTE_ART[i]))
		for key in ["wallet","debt"]: pictures[key] = _texture("res://assets/art/ui/icons/"+key+".png")
		pictures.bag = _texture("res://assets/art/items/backpack.png")
		pictures.stamp = _texture("res://assets/art/victory/stamp.webp")
	var outcome: Dictionary = report_model.get("outcome",{})
	var venue := TravelArt.exterior_contract(str(outcome.get("venue_id","")))
	pictures.venue = _texture(str(venue.get("texture","")))
	pictures.backdrop = _texture(str(venue.get("backdrop_texture","")))
	pictures.outcome = _texture(str(outcome.get("icon_path","")))
	var reward_kind := str(report_model.get("meta_reward",{}).get("kind",""))
	var plates := {"heist_gold":"bullion","players_card_minted":"players_card","grand_casino_chips":"chip_rack"}
	pictures.reward = _texture("res://assets/art/victory/%s.webp" % plates[reward_kind]) if plates.has(reward_kind) else pictures.outcome
	if not pictures.reward: pictures.reward = pictures.wallet


func set_report(model: Dictionary) -> void:
	var fresh: bool = report_model.is_empty() or report_model.get("seed")!=model.get("seed") or report_model.get("outcome")!=model.get("outcome")
	report_model = model
	_art()
	_records()
	_rewards()
	_ledger()
	for key in pages:
		pages[key] = 0 if fresh else clampi(pages[key],0,_page_count(key)-1)
	var tutorial := bool(model.get("tutorial_failure",false))
	_caption(new_run_button,"Restart tutorial" if tutorial else "New run")
	_caption(home_button,"Start normal run" if tutorial else "Home")
	var timeline: Dictionary = model.get("timeline",{})
	timeline_canvas.set_timeline(timeline)
	map_canvas.set_map_snapshot(model.get("map_snapshot",{}))
	map_canvas.set_run_report_replay(timeline.get("travel_keyframes",[]),reduce_motion,timeline.get("replay_segments",[]))
	timeline_install_count += 1
	peak_heat = 0
	legs = 0
	for sample: Dictionary in timeline.get("heat_samples",[]): peak_heat=maxi(peak_heat,int(sample.get("heat_value",0)))
	for segment: Dictionary in timeline.get("replay_segments",[]):
		if segment.get("kind")=="travel": legs+=1
	replay_playing = false
	_seek(1.0)
	_describe()
	if fresh:
		issue = 1.0 if reduce_motion else 0.0
		if not reduce_motion and is_visible_in_tree(): sound.tap(Foley.SLIP,-15)
	_layout()
	set_process(issue<1)
	queue_redraw()


func _records() -> void:
	lists.money = report_model.get("money_rows",[])
	lists.debt = report_model.get("debts",[])
	lists.items = []
	money_max = {"cash":1,"chips":1}
	for row: Dictionary in lists.money:
		var currency := str(row.get("currency","cash"))
		money_max[currency] = maxi(int(money_max.get(currency,1)),absi(int(row.get("net",0))))
	for kind in ["kept","pawned","sold"]:
		for row: Dictionary in report_model.get("items",{}).get(kind,[]):
			var fate := "Carried"
			if kind=="pawned": fate = str(row.get("fate","Pawned")).capitalize()
			if kind=="sold": fate = "Sold $%d" % int(row.get("price",0))
			var name := str(row.get("label","Item"))
			if int(row.get("count",1))>1: name += " ×%d" % int(row.count)
			lists.items.append({"label":name,"fate":fate,"texture":_texture(str(row.get("icon_path","")))})


func _rewards() -> void:
	var item: Dictionary = report_model.get("take_home_item_reward",{})
	var bag: Dictionary = report_model.get("bag_reward",{})
	var text := str(item.get("summary_line",""))
	if text.is_empty(): text = " · ".join(bag.get("stored_lines",bag.get("summary_lines",[])))
	kept_name = text.get_slice(":",0)
	kept_detail = text
	pictures.keepsake = _texture(str(item.get("selected_icon","")))
	if not pictures.keepsake and not kept_name.is_empty():
		var art := "cashout_envelope.png"
		if kept_name.to_lower().contains("bag"): art = "bag.png"
		pictures.keepsake = _texture("res://assets/art/items/"+art)
	claim_options.clear()
	for key in ["bag_reward","take_home_item_reward"]:
		var reward: Dictionary = report_model.get(key,{})
		if not reward.get("pending",false): continue
		for choice: Dictionary in reward.get("choices",[]):
			var id := str(choice.get("marker_id" if key=="bag_reward" else "id",""))
			if not id.is_empty(): claim_options.append({"kind":key,"id":id,"name":str(choice.get("display_name",id))})
	pending_choice = not claim_options.is_empty()
	claim_index = clampi(claim_index,0,maxi(0,claim_options.size()-1))
	for button: Tab in [new_run_button,home_button,main_menu_button]: button.disabled = pending_choice


func _ledger() -> void:
	var ledger: Dictionary = report_model.get("release_0_6",{})
	var crew: Dictionary = ledger.get("crew",{})
	var world: Dictionary = ledger.get("world",{})
	var numbers: Dictionary = ledger.get("numbers",{})
	var deliveries: Dictionary = ledger.get("deliveries",{})
	var games: Array = ledger.get("games",[])
	var plays := 0
	for game: Dictionary in games: plays += int(game.get("value",0))
	notes = ["%s · %d jobs" % [str(crew.get("standing","stranger")).capitalize(),int(crew.get("jobs_completed",0))],
		"%d nights · %d scenarios" % [int(world.get("nights_survived",0)),world.get("scenarios",[]).size()],
		"%d slips · %d hits" % [int(numbers.get("slips_placed",0)),int(numbers.get("hits",0))],
		"%d played · %d types" % [plays,games.size()],
		"%d complete · %d lost" % [int(deliveries.get("runs_completed",0)),int(deliveries.get("packages_lost",0))]]
	var most_played := {}
	for game: Dictionary in games:
		if int(game.get("value",0))>int(most_played.get("value",0)): most_played = game
	note_details = ["%d met · %d abandoned" % [crew.get("members_met",[]).size(),int(crew.get("jobs_abandoned",0))],
		"%d aftermath · %d sweeps" % [world.get("notable_outcomes",[]).size(),int(world.get("sweeps_encountered",0))],
		"Rig used" if numbers.get("rig_route_used",false) else "Rig unused",
		"Most played · "+str(most_played.get("label","")) if not most_played.is_empty() else "No tables played",
		str(report_model.get("bag_reward",{}).get("stock_update",""))]
	for i in NOTE_NAMES.size():
		var label: Control = note_labels[NOTE_NAMES[i]]
		var lines := PackedStringArray([NOTE_NAMES[i]+" · "+str(notes[i])])
		for value in ledger.get("summary_lines",[]):
			if str(value).begins_with(NOTE_NAMES[i]+" |") or (i==0 and str(value).begins_with("The Turn")):
				lines.append(str(value).replace(" | "," · "))
		if i==1 and not str(report_model.get("bag_reward",{}).get("stock_update","")).is_empty():
			lines.append(str(report_model.bag_reward.stock_update))
		_describe_area(label,"\n".join(lines))


func _describe() -> void:
	var outcome: Dictionary = report_model.get("outcome",{})
	var seed := str(report_model.get("seed",""))
	var summary := "%s. %s. %s. Final score %d. Seed %s." % [outcome.get("title",""),outcome.get("how",""),outcome.get("where",""),int(report_model.get("score",{}).get("final_score",0)),seed]
	accessibility_description = summary
	_describe_area(hints.header,summary)
	var prize: Dictionary = report_model.get("meta_reward",{})
	_describe_area(hints.payout," ".join([str(prize.get("prize",prize.get("title",""))),str(prize.get("detail","")),kept_detail,str(outcome.get("where",""))]).strip_edges())
	for key in ROW_COUNTS:
		var lines := PackedStringArray()
		for row: Dictionary in _visible_rows(key):
			if key=="items": lines.append("%s · %s" % [row.label,row.fate])
			elif key=="debt": lines.append("%s · $%d · %s" % [row.get("lender",""),int(row.get("amount",0)),row.get("outcome","")])
			else: lines.append("%s · %+d %s" % [row.get("label",""),int(row.get("net",0)),row.get("currency","cash")])
		_describe_area(hints[key],"\n".join(lines))
	buttons.seed.tooltip_text = seed


func _describe_area(area: Control, description: String) -> void:
	area.tooltip_text = description
	area.accessibility_name = description


func clear_report() -> void:
	report_model = {}
	lists = {"money":[],"debt":[],"items":[]}
	notes.clear()
	note_details.clear()
	claim_options.clear()
	pending_choice = false
	replay_playing = false
	issue = 1
	set_process(false)
	if map_canvas:
		map_canvas.set_map_snapshot({})
		map_canvas.set_run_report_replay([],reduce_motion,[])
		timeline_canvas.set_timeline({})
	if sound: sound.silence()
	for key in ["venue","backdrop","reward","outcome","keepsake"]: pictures.erase(key)
	for area in hints.values()+note_labels.values(): _describe_area(area,"")
	queue_redraw()


func _page_count(key: String) -> int:
	return maxi(1,ceili(float(lists[key].size())/int(ROW_COUNTS[key])))


func _next_page(key: String) -> void:
	pages[key] = (int(pages[key])+1)%_page_count(key)
	if sound and not reduce_motion: sound.tap(Foley.SLIP,-17)
	_describe()
	_controls()
	queue_redraw()


func _step_choice(amount: int) -> void:
	if pending_choice:
		claim_index = posmod(claim_index+amount,claim_options.size())
		_controls()


func _claim() -> void:
	if not pending_choice: return
	var choice: Dictionary = claim_options[claim_index]
	if choice.kind=="bag_reward": bag_claim_requested.emit(choice.id)
	else: take_home_item_claim_requested.emit(choice.id)


func _on_play_pressed() -> void:
	if reduce_motion: return
	if not replay_playing and replay_progress>=1: _seek(0)
	replay_playing = not replay_playing
	_controls()
	set_process(replay_playing or issue<1)


func _on_timeline_seek(progress: float) -> void:
	replay_playing = false
	_seek(progress)
	_controls()
	set_process(issue<1)


func _seek(value: float) -> void:
	replay_progress = clampf(value,0,1)
	map_canvas.set_run_report_replay_progress(replay_progress)
	timeline_canvas.set_replay_progress(replay_progress)
	var timeline: Dictionary = report_model.get("timeline",{})
	var cursor := Model.cursor_for_progress(timeline,replay_progress)
	current_clock = "%s · %s" % [Model.format_game_clock(cursor.game_clock_minutes),"Traveling" if cursor.phase=="travel" else "At venue"]
	var samples: Array = timeline.get("heat_samples",[])
	heat = int(samples[clampi(int(cursor.sample_index),0,samples.size()-1)].get("heat_value",0)) if not samples.is_empty() else 0
	queue_redraw()


func set_small_screen_mode(enabled: bool) -> void:
	small_screen_mode = enabled
	_layout()


func set_reduce_motion(enabled: bool) -> void:
	if reduce_motion==enabled: return
	reduce_motion = enabled
	if report_model.is_empty(): return
	var timeline: Dictionary = report_model.get("timeline",{})
	map_canvas.set_run_report_replay(timeline.get("travel_keyframes",[]),enabled,timeline.get("replay_segments",[]))
	replay_playing = false
	issue = 1
	_seek(1.0)
	_controls()
	set_process(false)


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if issue<1:
		var before := issue
		issue = minf(1,issue+delta/1.10)
		if before<0.74 and issue>=0.74 and sound: sound.tap(Foley.LID_STOP,-14)
		queue_redraw()
	if replay_playing:
		_seek(replay_progress+delta/REPLAY_SECONDS)
		if replay_progress>=1:
			replay_playing = false
			_controls()
	set_process(replay_playing or issue<1)


func _layout() -> void:
	if not is_node_ready() or size.x<2 or size.y<2: return
	var narrow := size.aspect()<1.17
	var compact_width := mini(roundi(size.x),get_window().size.x)<750 or small_screen_mode
	field = Vector2(660,812) if narrow else (Vector2(975,574) if compact_width else Vector2(1100,626))
	var unit := minf(size.x/field.x,size.y/field.y)
	board = Transform2D(0,Vector2.ONE*unit,0,(size-field*unit)*0.5)
	stage.position = board.origin
	stage.scale = Vector2.ONE*unit
	stage.size = field
	var w := field.x
	var h := field.y
	if narrow:
		areas = {"header":Rect2(13,12,634,133),"route":Rect2(13,153,342,222),"heat":Rect2(13,382,342,111),
			"payout":Rect2(363,153,284,161),"items":Rect2(363,323,284,170),"money":Rect2(13,501,335,154),
			"debt":Rect2(356,501,291,154),"notes":Rect2(13,663,634,88)}
	else:
		var center := floorf(w*0.422)
		var right := floorf(w*0.71)
		var head := 123.0 if compact_width else 135.0
		var y := head+21
		var bottom := h-147
		var height := bottom-y
		var money_h := floorf(height*0.58)
		var payout_h := floorf(height*0.51)
		areas = {"header":Rect2(14,12,w-28,head),"route":Rect2(14,y,center-22,height-99),"heat":Rect2(14,bottom-91,center-22,91),
			"money":Rect2(center,y,right-center-8,money_h),"debt":Rect2(center,y+money_h+8,right-center-8,height-money_h-8),
			"payout":Rect2(right,y,w-right-14,payout_h),"items":Rect2(right,y+payout_h+8,w-right-14,height-payout_h-8),
			"notes":Rect2(14,bottom+9,w-28,84)}
	var footer_y := h-45
	var widths: Array = [133,133,133,154,106] if not narrow else [117,117,117,139,102]
	var x := 15.0
	for i in 5:
		var btn: Control = [new_run_button,home_button,main_menu_button,ticket_button,buttons.seed][i]
		if i==4: x = w-float(widths[i])-16
		_place(btn,Rect2(x,footer_y,float(widths[i]),33))
		x+=float(widths[i])+6
	var route: Rect2 = areas.route
	var graph: Rect2 = areas.heat
	_place(map_canvas,Rect2(route.position+Vector2(9,35),route.size-Vector2(18,69)))
	_place(timeline_canvas,Rect2(graph.position+Vector2(9,34),graph.size-Vector2(18,42)))
	_place(buttons.play,Rect2(route.end-Vector2(97,32),Vector2(88,29)))
	for key in ROW_COUNTS:
		var panel: Rect2 = areas[key]
		_place(page_buttons[key],Rect2(panel.end.x-63,panel.position.y+3,53,26))
	var payout: Rect2 = areas.payout
	_place(buttons.previous,Rect2(payout.position+Vector2(10,53),Vector2(35,39)))
	_place(buttons.next,Rect2(payout.end.x-45,payout.position.y+53,35,39))
	_place(buttons.claim,Rect2(payout.position+Vector2(48,50),Vector2(payout.size.x-96,59)))
	for key in hints: _place(hints[key],areas[key])
	var band: Rect2 = areas.notes
	var cw := (band.size.x-16)/5
	for i in NOTE_NAMES.size():
		_place(note_labels[NOTE_NAMES[i]],Rect2(band.position+Vector2(8+i*cw,4),Vector2(cw,band.size.y-8)))
	_controls()
	queue_redraw()


func _controls() -> void:
	if not is_node_ready(): return
	buttons.play.visible = not reduce_motion
	_caption(buttons.play,"Pause" if replay_playing else ("Replay route" if replay_progress>=1 else "Play route"))
	for key in ROW_COUNTS:
		var count := _page_count(key)
		page_buttons[key].visible = count>1
		_caption(page_buttons[key],"%d/%d ›" % [int(pages[key])+1,count])
		page_buttons[key].accessibility_name = "More "+str(key)+" entries"
	for id in ["claim","previous","next"]: buttons[id].visible = pending_choice
	if pending_choice: _caption(buttons.claim,"Keep "+str(claim_options[claim_index].name))


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func _caption(button: Tab, label: String) -> void:
	if button.caption==label: return
	button.caption = label
	button.accessibility_name = label
	button.queue_redraw()
