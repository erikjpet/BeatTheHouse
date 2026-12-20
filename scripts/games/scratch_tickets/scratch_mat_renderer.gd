extends RefCounted

const Wrapper := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const MatStyle := preload("res://scripts/ui/tickets/scratch_mat_style.gd")
const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
const Trim := preload("res://scripts/games/salon_trim.gd")
const Model := preload("res://scripts/games/scratch_tickets/scratch_ticket_region_model.gd")
const Roll := preload("res://scripts/core/tickets/scratch_ticket_roll.gd")
const DOCKET := Rect2(26,82,176,194)
const GOLD := Color("#ecd096")
const SEAM := Color("#ae9975")
const MUTED := Color("#685446")


static func draw_counter(surface: Control, bounds: Rect2) -> void:
	surface.draw_texture_rect(ItemArt.STOCK.counter, bounds, false)


static func slip(surface: Control, box: bool, collection: String = "Roadside Lottery") -> void:
	var paper := Rect2(30, 79 if box else 28, 258, 249 if box else 221)
	var origin := paper.position
	surface.draw_rect(Rect2(origin+Vector2(4, 5), paper.size), Color("#12201edb"))
	surface.draw_rect(paper, MatStyle.PAPER)
	for tooth in 26:
		var x := origin.x + tooth*10
		surface.draw_colored_polygon(PackedVector2Array([Vector2(x, paper.end.y), Vector2(x+8, paper.end.y), Vector2(x+4, paper.end.y+4)]), MatStyle.PAPER)
	surface.draw_rect(Rect2(origin+Vector2(0, 0), Vector2(paper.size.x, 5)), MatStyle.WINE)
	surface.draw_string(surface.get_theme_default_font(), origin+Vector2(18, 37), collection.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 205, 14, MatStyle.WINE)
	var star := origin+Vector2(228, 29)
	surface.draw_colored_polygon(PackedVector2Array([star+Vector2(0, -8), star+Vector2(2, -2), star+Vector2(8, 0), star+Vector2(2, 2), star+Vector2(0, 8), star+Vector2(-2, 2), star+Vector2(-8, 0), star+Vector2(-2, -2)]), MatStyle.WINE)
	surface.draw_line(origin+Vector2(18, 51), origin+Vector2(240, 51), SEAM, 1)
	surface.draw_dashed_line(origin+Vector2(18, 132), origin+Vector2(240, 132), SEAM, 1, 4)


static func text_line(surface: Control, position: Vector2, text: String, pixels: int, color: Color) -> void:
	surface.draw_string(surface.get_theme_default_font(), position, text, HORIZONTAL_ALIGNMENT_LEFT, 225, pixels, color)


static func paragraph(surface: Control, position: Vector2, text: String, pixels: int) -> void:
	surface.draw_multiline_string(surface.get_theme_default_font(), position, text, HORIZONTAL_ALIGNMENT_LEFT, 222, pixels, 3, MUTED)


static func wrapper(surface, state: Dictionary) -> void:
	if state.get("working_seal",false): return
	var item: Dictionary = state.scratch_wrapper
	slip(surface, true, ItemArt.Series.name_of(item.series))
	text_line(surface, Vector2(48, 169), str(item.name), 27, MatStyle.INK)
	text_line(surface, Vector2(48, 196), Trade.Edition.of(item), 16, MUTED)
	var condition := "FACTORY SEALED"
	if item.get("seal_broken",false):
		condition = ItemArt.Styles.Paper.seal_condition(item,true).to_upper()
	text_line(surface, Vector2(48, 240), condition, 13, MatStyle.WINE)
	paragraph(surface, Vector2(48, 268), str(item.contents).replace(" + ", "\n").replace("rolled item", "mystery collectible").replace(" · ", "\n"), 16)
	var frame := Wrapper.frame_for(Vector2(VisualStyle.GAME_BOARD_SIZE), ItemArt.Styles.resolve(item.product,item.series))
	ItemArt.draw(surface,item,frame,false,state.get("scratch_reduce_motion",false))
	surface.surface_add_hit(frame, "open_scratch_wrapper", int(state.wrapper_generation))


static func _receipt(surface, heading: String, ink: Color, detail: String) -> void:
	var paper := DOCKET
	surface.draw_rect(Rect2(paper.position+Vector2(3,5),paper.size),Trim.SHADOW)
	surface.draw_rect(paper,MatStyle.PAPER)
	for i in 22:
		var p := paper.position+Vector2(i*8,paper.size.y)
		surface.draw_colored_polygon(PackedVector2Array([p,p+Vector2(8,0),p+Vector2(4,4)]),MatStyle.PAPER)
	var title := Rect2(paper.position,Vector2(paper.size.x,34))
	surface.draw_rect(title,ink)
	surface.surface_label_centered_plain(heading,title,16,Trim.IVORY)
	for side in [-1,1]:
		Trim.diamond(surface,title.get_center()+Vector2(side*72,0),Vector2(3,4),Trim.GOLD)
	surface.draw_dashed_line(Vector2(37,195),Vector2(191,195),SEAM,1,4)
	surface.draw_multiline_string(surface.get_theme_default_font(),Vector2(34,217),detail,HORIZONTAL_ALIGNMENT_CENTER,160,13,3,MatStyle.INK)


static func focus_ticket(surface, frame: Rect2, ticket: Dictionary, rules: String) -> void:
	VisualStyle.draw_object_focus(surface,frame.grow(5))
	var regions: Array = ticket.get("scratch_regions",[])
	var cleared := 0
	var progress := 0.0
	for region: Dictionary in regions:
		progress += float(region.get("coverage",0.0))
		if region.get("revealed",false): cleared += 1
	var detail := "%s · #%03d" % [Trade.Edition.of(ticket),int(ticket.get("serial",0))]
	var finish := "Foil · 2× prize" if ticket.get("foil",false) else "Standard"
	_receipt(surface,"HOW TO WIN",MatStyle.WINE,"%s\n%s · $%d" % [detail,finish,ticket.price])
	surface.draw_multiline_string(surface.get_theme_default_font(),Vector2(35,139),rules,HORIZONTAL_ALIGNMENT_CENTER,158,14,3,MatStyle.INK)
	surface.surface_label_centered_plain("%d / %d spots clear" % [cleared,regions.size()],Rect2(29,238,170,20),12,Trim.FELT)
	surface.draw_rect(Rect2(39,260,150,6),Color("#c5b392"))
	surface.draw_rect(Rect2(39,260,150*progress/maxi(1,regions.size()),6),Trim.FELT)
	if cleared > 0 and regions.size()-cleared <= 3:
		for region: Dictionary in regions:
			if not region.revealed:
				Trim.rim(surface,Model.rect_for(region,frame).grow(1),Trim.MINT)


static func ticket_slip(surface: Control, state: Dictionary, rules: String) -> void:
	var ticket: Dictionary = state.get("scratch_ticket", {})
	slip(surface, false,ticket.get("collection","Roadside Lottery"))
	if ticket.is_empty():
		text_line(surface, Vector2(48, 115), "Ticket wallet", 25, MatStyle.INK)
		text_line(surface, Vector2(48, 145), "%d of %d prints found" % [state.scratch_collection_count, state.scratch_collection_total], 15, MUTED)
		paragraph(surface, Vector2(48, 192), "%d loose prints  ·  %d sealed" % [int(state.get("scratch_mat_print_count", 0)), int(state.get("scratch_mat_sealed_count", 0))], 16)
		return
	text_line(surface, Vector2(48, 114), str(ticket.display_name), 23, MatStyle.INK)
	text_line(surface, Vector2(48, 145), "%s  /  #%03d  /  $%d" % [Trade.Edition.of(ticket), int(ticket.get("serial", 0)), int(ticket.get("price", 0))], 15, MUTED)
	var condition := Trade.condition(ticket)
	if ticket.get("foil", false): condition += "  ·  Foil"
	text_line(surface, Vector2(48, 186), condition, 17, MatStyle.WINE)
	paragraph(surface, Vector2(48, 210), state.scratch_result_reason if ticket.get("result_ready", false) else rules, 13)


static func prize_slip(surface, ticket: Dictionary, reason: String, beat: float) -> void:
	var payout := int(ticket.payout)
	var won := payout > 0
	var ink := Trim.FELT if won else MatStyle.WINE
	var title := "WINNER" if won else "NO PRIZE"
	if won and payout >= int(ticket.get("top_prize",payout+1)): title = "TOP PRIZE"
	_receipt(surface,title,ink,reason)
	var amount := "$%d" % payout
	var pop := sin(PI*minf(1.0,beat*2.5)) if won else 0.0
	var size := mini(46,228/amount.length()) + roundi(5*pop)
	surface.surface_label_centered_plain(amount,Rect2(27,116,174,75),size,ink)
	if won and ticket.has("foil_base_prize"):
		surface.surface_label_centered_plain("Foil   $%d × 2" % int(ticket.foil_base_prize),Rect2(27,250,174,20),13,ink)
	if won and beat < 1.0:
		for i in 18:
			var dir := Vector2.from_angle(TAU*i/18)
			var center := Vector2(114,149) + dir*Vector2(96,52)*(0.82+0.27*beat)
			center.y += 39*beat*beat
			var scale := sin(PI*beat)*(1.0+0.3*(i%3))
			Trim.diamond(surface,center,Vector2(1.7,3.6)*scale,Trim.GOLD if i%2 else Trim.MINT)


# Only mark spots from the finished print. The game already decided the
# outcome at purchase, including bonuses and prize multipliers.
static func winning_marks(ticket: Dictionary) -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	if not ticket.get("result_ready",false) or int(ticket.get("payout",0)) <= 0: return marks
	var result: Dictionary = ticket.get("mechanic_result",{})
	var spots: Array = ticket.get("spots",[])
	var line_cells := []
	for line in result.get("completed_lines",[]): line_cells.append_array(Roll.TIC_LINES[int(line)])
	for region: Dictionary in ticket.get("scratch_regions",[]):
		var index := int(region.spot_index)
		if index < 0 or index >= spots.size(): continue
		var spot: Dictionary = spots[index]
		var lit := false
		match str(spot.role):
			"pair_spot": lit = result.symbols.count(spot.symbol) >= 2
			"winning_number":
				lit = spot.number == 7 or result.your_numbers.any(func(number): return number.number == spot.number)
			"your_number", "bonus_number": lit = spot.winner
			"board_mark": lit = index in line_cells
			"bonus": lit = spot.mark == "GOLD"
			"crossword_cell": lit = spot.complete
			"bingo_cell":
				var card := int(str(spot.section_id).get_slice("_",1))-1
				lit = spot.daubed and int(result.cards[card].payout) > 0
			"your_card": lit = true
			"wild": lit = result.wild
			"ladder", "vault": lit = int(spot.payout) > 0
			"gold_bar": lit = spot.win_all
		if lit: marks.append(region)
	return marks


static func light_wins(surface, frame: Rect2, marks: Array, beat: float, alpha: float) -> void:
	var flare := sin(PI*beat)
	if beat < 1.0:
		# Throw a few sparks past the print without covering the prize or the play area.
		for i in 22:
			var side := 1 if i%2 else -1
			var t := float(i/2)/10.0
			var start := Vector2(frame.end.x if side > 0 else frame.position.x,frame.position.y+t*frame.size.y)
			var velocity := Vector2(side*(28+(i*17)%51),-56-(i*13)%48)
			var pos := start+velocity*beat+Vector2(0,105*beat*beat)
			var tint := Trim.MINT if i%3 == 1 else Trim.GOLD
			Trim.diamond(surface,pos,Vector2(3,6)*flare,tint)
			surface.draw_line(pos-Vector2(6,0)*flare,pos+Vector2(6,0)*flare,Color(Trim.IVORY,flare),1.5)
	for i in marks.size():
		var box := Model.rect_for(marks[i],frame)
		var pulse := sin(PI*clampf((beat-0.18*i/marks.size())*1.4,0.0,1.0))
		var small := minf(box.size.x,box.size.y) < 20.0
		var width := 1.0 if small else 2.0
		surface.draw_rect(box,Color(Trim.GOLD,alpha*(0.06+0.20*pulse)))
		surface.draw_rect(box,Color(Trim.FELT,alpha),false,width+(1.5 if small else 4.0))
		surface.draw_rect(box,Color(Trim.MINT.lerp(Trim.IVORY,pulse),alpha),false,width)
		if small: continue
		for corner in [box.position,box.end]:
			var size := 2.0 + 4.0*pulse
			Trim.diamond(surface,corner,Vector2(size,size*1.45),Color(Trim.IVORY,alpha))


static func pocket_slot(rect: Rect2, depth: int) -> Rect2:
	return Rect2(rect.position+Vector2(12+depth*5,-8-depth*2),Vector2(52,44))


static func pocket(surface, rect: Rect2, count: int, winner: bool, tickets: Array, still: bool) -> void:
	var piping := Color("#b59062")
	surface.draw_rect(Rect2(rect.position+Vector2(2, 3), rect.size), Color("#11201d"))
	surface.draw_rect(rect, Color("#241e22"))
	surface.draw_rect(rect, piping, false, 1)
	var shown := mini(3, tickets.size())
	for i in shown:
		var ticket: Dictionary = tickets[tickets.size()-shown+i]
		var opening := pocket_slot(rect,i)
		ItemArt.draw(surface, ticket, opening, false, still)
	pocket_front(surface,rect,count,winner)


static func pocket_front(surface, rect: Rect2, count: int, winner: bool) -> void:
	var piping := Color("#b59062")
	var leather := Color("#683d45") if winner else Color("#39484a")
	var top := rect.position.y+rect.size.y*0.32
	var edge := PackedVector2Array([Vector2(rect.position.x, top), Vector2(rect.position.x+12, top),
		Vector2(rect.position.x+21, top+6), Vector2(rect.end.x-21, top+6),
		Vector2(rect.end.x-12, top), Vector2(rect.end.x, top), rect.end, Vector2(rect.position.x, rect.end.y)])
	surface.draw_colored_polygon(edge, leather)
	surface.draw_polyline(edge.slice(0, 6), piping, 1)
	surface.draw_dashed_line(Vector2(rect.position.x+5, rect.end.y-4), rect.end-Vector2(5, 4), piping, 1, 3)
	for x: float in [rect.position.x+4, rect.end.x-4]:
		surface.draw_rect(Rect2(x, top+4, 2, 2), GOLD)
	surface.surface_label_centered("%s  %d" % ["Wins" if winner else "Duds", count], Rect2(rect.position.x, top+7, rect.size.x, rect.end.y-top-12), 12, Color("#fff1d0"))


static func discard(surface, rect: Rect2, armed: bool) -> void:
	var rim := VisualStyle.PINK_2 if armed else Color("#bdab94")
	var left := rect.position.x
	var top := rect.position.y+3
	var right := rect.end.x
	var bottom := rect.end.y
	var basket := PackedVector2Array([Vector2(left+1, top+5), Vector2(right-1, top+5),
		Vector2(right-6, bottom), Vector2(left+6, bottom)])
	surface.draw_colored_polygon(basket, Color("#483840") if armed else Color("#3a4041"))
	surface.draw_polyline(PackedVector2Array([basket[0], basket[3], basket[2], basket[1]]), rim, 2)
	for i in 5:
		var fraction := float(i+1)/6.0
		surface.draw_line(basket[0].lerp(basket[1], fraction), basket[3].lerp(basket[2], fraction), Color("#707476"), 1)
	for fraction: float in [0.35, 0.60, 0.85]:
		surface.draw_line(basket[0].lerp(basket[3], fraction), basket[1].lerp(basket[2], fraction), Color("#858884"), 1)
	surface.draw_rect(Rect2(left-2, top-2, rect.size.x+4, 9), rim)
	surface.draw_rect(Rect2(left+1, top, rect.size.x-2, 5), Color("#222329"))
	surface.surface_label_centered("Discard", Rect2(rect.position-Vector2(9, 24), Vector2(rect.size.x+18, 21)), 12, GOLD)
