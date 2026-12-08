extends RefCounted

const Wrapper := preload("res://scripts/ui/scratch_wrapper_animation.gd")
const MatStyle := preload("res://scripts/ui/scratch_mat_style.gd")
const ItemArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const Trade := preload("res://scripts/core/scratch_ticket_trade.gd")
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
	text_line(surface, Vector2(48, 196), "%s edition" % item.edition, 16, MUTED)
	var condition := "FACTORY SEALED"
	if item.get("seal_broken",false):
		condition = ItemArt.Styles.Paper.seal_condition(item,true).to_upper()
	text_line(surface, Vector2(48, 240), condition, 13, MatStyle.WINE)
	paragraph(surface, Vector2(48, 268), str(item.contents).replace(" + ", "\n").replace("rolled item", "mystery collectible").replace(" · ", "\n"), 16)
	var frame := Wrapper.frame_for(Vector2(VisualStyle.GAME_BOARD_SIZE), ItemArt.Styles.resolve(item.product,item.series))
	ItemArt.draw(surface,item,frame,false,state.get("scratch_reduce_motion",false))
	surface.surface_add_hit(frame, "open_scratch_wrapper", int(state.wrapper_generation))


static func focus_ticket(surface: Control, frame: Rect2, ticket: Dictionary, board: Vector2) -> void:
	VisualStyle.draw_object_focus(surface,frame.grow(5))
	var width := minf(178,frame.position.x-24)
	if width < 90: return
	var card := Rect2(frame.position.x-width-12,clampf(frame.position.y+10,8,board.y-94),width,82)
	surface.draw_rect(card,Color(VisualStyle.DARK_2,0.96))
	surface.draw_rect(card,Color(VisualStyle.CYAN,0.82),false,1)
	var font := surface.get_theme_default_font()
	var pos := card.position+Vector2(8,17)
	surface.draw_string(font,pos,str(ticket.display_name),HORIZONTAL_ALIGNMENT_LEFT,width-15,13,VisualStyle.WHITE)
	surface.draw_line(card.position+Vector2(0,24),card.position+Vector2(width,24),Color(VisualStyle.CYAN,0.34))
	var finish := "Foil" if ticket.get("foil",false) else "Standard"
	var detail := "%s · %s" % [ticket.get("edition","Original"),finish]
	surface.draw_string(font,pos+Vector2(0,24),detail,HORIZONTAL_ALIGNMENT_LEFT,width-15,11,VisualStyle.SOFT)
	surface.draw_string(font,pos+Vector2(0,40),"#%03d  ·  $%d face" % [ticket.get("serial",0),ticket.price],HORIZONTAL_ALIGNMENT_LEFT,width-15,11,VisualStyle.YELLOW)
	surface.draw_string(font,pos+Vector2(0,56),"Press felt to put back",HORIZONTAL_ALIGNMENT_LEFT,width-15,10,VisualStyle.SOFT)


static func ticket_slip(surface: Control, state: Dictionary, rules: String) -> void:
	var ticket: Dictionary = state.get("scratch_ticket", {})
	slip(surface, false,ticket.get("collection","Roadside Lottery"))
	if ticket.is_empty():
		text_line(surface, Vector2(48, 115), "Ticket wallet", 25, MatStyle.INK)
		text_line(surface, Vector2(48, 145), "%d of %d prints found" % [state.scratch_collection_count, state.scratch_collection_total], 15, MUTED)
		paragraph(surface, Vector2(48, 192), "%d loose prints  ·  %d sealed" % [int(state.get("scratch_mat_print_count", 0)), int(state.get("scratch_mat_sealed_count", 0))], 16)
		return
	text_line(surface, Vector2(48, 114), str(ticket.display_name), 23, MatStyle.INK)
	text_line(surface, Vector2(48, 145), "%s  /  #%03d  /  $%d" % [ticket.get("edition", "Original"), int(ticket.get("serial", 0)), int(ticket.get("price", 0))], 15, MUTED)
	var condition := Trade.condition(ticket)
	if ticket.get("foil", false): condition += "  ·  Foil"
	text_line(surface, Vector2(48, 186), condition, 17, MatStyle.WINE)
	paragraph(surface, Vector2(48, 210), state.scratch_result_reason if ticket.get("result_ready", false) else rules, 13)


static func prize_slip(surface, payout: int) -> void:
	var paper := Rect2(25,83,181,148)
	surface.draw_rect(Rect2(paper.position+Vector2(3,5),paper.size),Color("#182a24"))
	surface.draw_rect(paper,MatStyle.PAPER)
	for i in 18:
		var edge := paper.position + Vector2(i*10,paper.size.y)
		surface.draw_colored_polygon(PackedVector2Array([edge,edge+Vector2(10,0),edge+Vector2(5,4)]),MatStyle.PAPER)
	var ink := Color("#25543f") if payout>0 else MatStyle.INK
	surface.draw_rect(Rect2(paper.position,Vector2(paper.size.x,5)),ink)
	surface.surface_label_centered_plain("PRINTED PRIZE",Rect2(25,96,181,25),16,MatStyle.INK)
	surface.surface_label_centered_plain("$%d" % payout,Rect2(25,120,181,65),48,ink)
	surface.draw_dashed_line(Vector2(37,189),Vector2(194,189),SEAM,1,4)
	surface.surface_label_centered_plain("Winning ticket" if payout>0 else "No prize",Rect2(25,196,181,23),16,ink)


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
