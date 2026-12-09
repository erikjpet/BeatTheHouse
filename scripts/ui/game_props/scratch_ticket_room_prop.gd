class_name ScratchTicketRoomProp
extends RefCounted

const Kit := preload("res://scripts/ui/game_props/game_prop_kit.gd")
const Layout := preload("res://scripts/games/scratch_vending_layout.gd")
const StockArt := preload("res://scripts/ui/scratch_vendor_item_art.gd")
const BRASS := Color("#d5b16b")
const CREAM := Color("#f2e5c3")


static func draw(c: CanvasItem, rect: Rect2, object: Dictionary, accent: Color, selected: bool, disabled: bool, flicker: float) -> void:
	var face := Rect2(rect.position + rect.size * Vector2(0.035, 0.055), rect.size * Vector2(0.87, 0.86))
	var visual: Dictionary = object.get("visual_state", {})
	var rows: Array = visual.get("stock_rows", [])
	var pulse := Kit.pulse(flicker, Kit.phase(object), selected)
	Kit.draw_base_shadow(c, rect, accent)
	var side := face.size * Vector2(0.075, 0.055)
	c.draw_colored_polygon(PackedVector2Array([Vector2(face.end.x, face.position.y), Vector2(face.end.x, face.position.y) + side, face.end + side, face.end]), Color("#462332"))
	c.draw_rect(face, Color("#902a40"))
	c.draw_rect(face, BRASS, false, maxf(0.7, face.size.x * 0.012))
	var header := Rect2(face.position + face.size * 0.035, face.size * Vector2(0.93, 0.12))
	c.draw_rect(header, Color("#621f33"))
	for i in 4:
		var size := minf(header.size.y * 0.3, header.size.x * 0.032)
		c.draw_rect(Rect2(header.position + Vector2(2 + i * size, 1 + i % 2 * size), Vector2.ONE * size), BRASS)
	if header.size.y >= 7 and not object.get("hide_prop_text", false):
		c.draw_string(c.get_theme_default_font(), header.position + Vector2(0, header.size.y * 0.85), "LUCKY ROAD", HORIZONTAL_ALIGNMENT_CENTER, header.size.x, maxi(6, floori(header.size.y * 0.78)), CREAM)
	c.draw_circle(header.end - header.size * Vector2(0.045, 0.5), maxf(0.7, header.size.y * 0.22), Color(0.63, 0.94, 0.87, 0.55 + pulse * 0.4))
	var glass := Rect2(face.position + face.size * Vector2(0.035, 0.17), face.size * Vector2(0.93, 0.63))
	c.draw_rect(glass, Color("#152635"))
	for i in range(11):
		var bay := Layout.bay(glass, i)
		var row: Dictionary = rows[i] if i < rows.size() else {}
		var available := int(row.get("remaining", 1)) > 0
		c.draw_rect(bay, CREAM if available else Color("#3c4650"))
		var item_color: Color = row.get("accent_color", Color(str(row.get("palette", {}).get("accent", "#934d52" if i < Layout.SINGLES else "#35676e"))))
		var art := Rect2(bay.position + bay.size * Vector2(0.24, 0.13), bay.size * Vector2(0.52, 0.62))
		if not row.is_empty() and available and art.size.y >= 11 and art.size.x >= 8:
			StockArt.draw(c, row.merged({"box": row.has("product"), "condition": "Untouched"}, true), art, false, true, false)
		else:
			c.draw_rect(art, item_color if available else item_color.darkened(0.55))
	var dock := Rect2(face.position + face.size * Vector2(0.04, 0.84), face.size * Vector2(0.92, 0.105))
	c.draw_rect(Rect2(dock.position, dock.size * Vector2(0.25, 1.0)), Color("#090f16"))
	if int(visual.get("tray_count", 0)) > 0: c.draw_rect(Rect2(dock.position + dock.size * 0.03, dock.size * Vector2(0.13, 0.52)), BRASS)
	for i in 4:
		c.draw_rect(Rect2(dock.position + dock.size * Vector2(0.29 + 0.18 * i, 0.04), dock.size * Vector2(0.15, 0.92)), Color("#27514d"))
	Kit.draw_state(c, rect, selected, disabled)
