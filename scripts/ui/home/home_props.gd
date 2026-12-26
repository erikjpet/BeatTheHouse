extends RefCounted

# Sixteen-pixel silhouettes for rooms that still use a venue backdrop.
const SHAPES := {
	"home_container": ["    ####    ", "   #    #   ", " ########## ", "#++++++++++#", "#----------#", "#++++@@++++#", "#====##====#", "#==========#", " ########## "],
	"meta_bag": ["  #++++++#  ", " #--------# ", " #++++++++# ", " #+@@+++++# ", " #+@@+++++# ", " #++++++++# ", " #========# ", "  ########  "],
	"home_storage": ["############", "#----------#", "#====@@====#", "############", "#====@@====#", "############", "#====@@====#", "############", " #        # "],
	"home_sleep": ["############", "#----##----#", "#----##----#", "#++++++++++#", "#==========#", "#==========#", "############", " #        # "],
	"home_tenure": ["############", "#----------#", " #--------# ", " #---@@---# ", " #+++@@+++# ", " #++++++++# ", " ########## "],
	"home_coffee": [" ########  ", " #++++@@#  ", " ########  ", " #   +     ", " # -----## ", " # -----## ", " # =====   ", " ########  "],
	"meta_trade_up": ["    #@@#    ", "  ###++###  ", "   #++++#   ", "############", "#----------#", " #========# ", " #========# ", " ##      ## "],
	"home_display": [" ########## ", " #-======-# ", " #=      =# ", " #=  @@  =# ", " #=  @@  =# ", " #=      =# ", " #-======-# ", " ########## "],
	"home_trophies": ["  --------  ", " #++++++++# ", " #++++++++# ", "  #@@@@@@#  ", "    #@@#    ", "    #@@#    ", "  ########  "],
}


static func draw(ink, data: Dictionary, rect: Rect2, tint := Color.WHITE) -> void:
	var kind := str(data.get("type", ""))
	var rows: Array = SHAPES.get(kind, SHAPES.home_container)
	var scale := maxf(1.0, floorf(minf(4.0, minf(rect.size.x / 12.0, rect.size.y / rows.size()))))
	var base := (rect.get_center() - Vector2(6 * scale, rows.size() * scale * 0.5)).round()
	var colors := {"#": Color("211923"), "=": Color("65433e"), "+": Color("a66c49"), "-": Color("f0d19a"), "@": Color("dc7351")}
	ink.draw_rect(Rect2(base + Vector2(scale, (rows.size() - 1) * scale), Vector2(11, 1.5) * scale), Color(0.06, 0.04, 0.07, 0.5))
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key != " ":
				ink.draw_rect(Rect2(base + Vector2(x, y) * scale, Vector2.ONE * scale), colors[key] * tint)
