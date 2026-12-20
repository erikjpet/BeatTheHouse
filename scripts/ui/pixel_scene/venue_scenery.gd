extends RefCounted
## Venue backgrounds and animated lighting.

const BackRoom := preload("res://scripts/games/blackjack/back_room.gd")
const SCENE_SPARKLES_CORNER_STORE := [Vector2(384, 220), Vector2(478, 224), Vector2(668, 138), Vector2(746, 144)]
const SCENE_PUDDLES_BACK_ALLEY := [Vector2(180, 304), Vector2(420, 292), Vector2(710, 312)]
const SCENE_SPARKLES_BACK_ALLEY := [Vector2(112, 172), Vector2(792, 174)]
const SCENE_SPARKLES_MOTEL := [Vector2(420, 148), Vector2(524, 154), Vector2(746, 194)]
const SCENE_SPARKLES_BAR := [Vector2(98, 92), Vector2(190, 86), Vector2(362, 92), Vector2(780, 166)]
const SCENE_SPARKLES_JAZZ_CLUB := [Vector2(184, 118), Vector2(322, 116), Vector2(466, 118), Vector2(704, 196)]
const SCENE_SPARKLES_KITTY_CAT := [Vector2(168, 166), Vector2(318, 164), Vector2(456, 166), Vector2(704, 236)]
const SCENE_SPARKLES_DELTA_QUEEN := [Vector2(128, 96), Vector2(448, 96), Vector2(744, 96)]
const SCENE_SPARKLES_UNDERGROUND := [Vector2(154, 134), Vector2(505, 136), Vector2(772, 142)]
const SCENE_SPARKLES_GRAND_CASINO := [Vector2(132, 118), Vector2(728, 118), Vector2(444, 154)]
const SCENE_SPARKLES_PAWN_SHOP := [Vector2(150, 84), Vector2(414, 118), Vector2(690, 154)]

var canvas: PixelSceneCanvas


func _init(target: PixelSceneCanvas) -> void:
	canvas = target


func draw_venue() -> void:
	match canvas.environment_id:
		"corner_store":
			_draw_corner_store()
		"back_alley":
			_draw_back_alley()
		"motel":
			_draw_motel()
		"motel_room":
			_draw_motel_room()
		"house":
			_draw_house()
		"pawn_shop":
			_draw_pawn_shop()
		"bar":
			_draw_bar()
		"jazz_club":
			_draw_jazz_club()
		"kitty_cat_lounge":
			_draw_kitty_cat_lounge()
		"delta_queen":
			_draw_delta_queen()
		"beach":
			_draw_beach()
		"gas_station_casino":
			_draw_gas_station()
		"small_underground_casino":
			_draw_underground()
		"punchline_club":
			_draw_punchline_club()
		"punchline_back_room":
			_draw_punchline_back_room()
		"grand_casino":
			_draw_grand_casino()
		"grand_casino_high_limit":
			_draw_grand_casino_private_room("HIGH LIMIT", "PRIVATE TABLES", VisualStyle.CYAN)
		"grand_casino_back_room":
			_draw_rourke_office()
		"grand_casino_cage":
			_draw_grand_casino_cage()
		_:
			_draw_corner_store()


func draw_base() -> void:
	var board_size := Vector2(VisualStyle.ENVIRONMENT_BOARD_SIZE)
	canvas.draw_rect(Rect2(Vector2.ZERO, board_size), VisualStyle.DARK)
	for y in range(0, VisualStyle.ENVIRONMENT_BOARD_SIZE.y, 17):
		var shade := VisualStyle.DARK_2 if (y / 17) % 2 == 0 else VisualStyle.DARK_3
		canvas.draw_rect(Rect2(0, y, board_size.x, 17), shade)
	canvas.draw_rect(Rect2(0, 250, board_size.x, board_size.y - 250), Color("#070710"))


func _draw_corner_store() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 245), Color("#10101d"))
	for x in [78, 212, 620, 758]:
		canvas.draw_rect(Rect2(x, 0, 18, 238), Color("#16162a"))
		canvas.draw_rect(Rect2(x + 4, 0, 4, 238), VisualStyle.CYAN_2.darkened(0.35))
	for x in range(24, 830, 84):
		var a := 0.45 + sin(canvas.flicker * 9.0 + x) * 0.12
		canvas.draw_rect(Rect2(x, 22, 60, 8), Color(0.85, 1.0, 1.0, a))
	canvas.draw_rect(Rect2(42, 64, 258, 148), VisualStyle.BLUE)
	canvas.draw_rect(Rect2(58, 84, 228, 12), VisualStyle.TEAL)
	for y in [108, 136, 164, 192]:
		canvas.draw_rect(Rect2(60, y, 220, 8), VisualStyle.SHADOW)
		for x in range(70, 268, 28):
			canvas.draw_rect(Rect2(x, y - 20, 16, 18), canvas._cycle_color(x + y))
	canvas.draw_rect(Rect2(338, 92, 246, 114), Color("#070712"))
	canvas.draw_rect(Rect2(352, 106, 218, 88), Color("#181834"))
	canvas.draw_rect(Rect2(430, 116, 60, 72), Color("#111120"))
	canvas.draw_rect(Rect2(352, 142, 218, 7), VisualStyle.CYAN)
	canvas.draw_rect(Rect2(338, 206, 246, 48), Color("#20203c"))
	for x in range(360, 552, 38):
		canvas.draw_rect(Rect2(x, 216, 28, 28), VisualStyle.AMBER)
		canvas.draw_rect(Rect2(x + 4, 220, 20, 4), VisualStyle.PINK)
		canvas.draw_rect(Rect2(x + 6, 230, 16, 3), VisualStyle.CYAN)
	canvas._neon_text("LOTTO", Vector2(386, 78), 26, VisualStyle.YELLOW)
	canvas._neon_text("BEER", Vector2(646, 80), 30, VisualStyle.CYAN)
	canvas.draw_rect(Rect2(642, 114, 168, 94), Color("#101028"))
	for x in range(656, 792, 42):
		canvas.draw_rect(Rect2(x, 134, 28, 56), VisualStyle.ORANGE.darkened(0.15))
		canvas.draw_rect(Rect2(x + 6, 122, 16, 14), VisualStyle.AMBER)
	for i in range(4):
		canvas.draw_rect(Rect2(642 + i * 48, 220 - i * 9, 42, 32), Color("#513315"))
		canvas.draw_rect(Rect2(648 + i * 48, 228 - i * 9, 16, 4), VisualStyle.AMBER)
	canvas.draw_rect(Rect2(170, 270, 100, 16), Color("#2b2036"))
	canvas.draw_line(Vector2(174, 270), Vector2(266, 270), VisualStyle.CYAN_2.darkened(0.20), 3)
	canvas.draw_rect(Rect2(180, 286, 10, 58), Color("#151522"))
	canvas.draw_rect(Rect2(250, 286, 10, 58), Color("#151522"))
	canvas.draw_rect(Rect2(194, 292, 52, 24), Color("#11111d"))
	canvas.draw_line(Vector2(202, 304), Vector2(238, 304), VisualStyle.AMBER.darkened(0.35), 2)
	_floor_reflections()


func _draw_back_alley() -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(VisualStyle.ENVIRONMENT_BOARD_SIZE)), Color("#090911"))
	for x in range(0, 900, 54):
		for y in range(0, 236, 24):
			canvas.draw_rect(Rect2(x + (27 if y % 48 == 0 else 0), y, 50, 20), Color("#23122a"))
			canvas.draw_rect(Rect2(x + (27 if y % 48 == 0 else 0), y + 18, 50, 2), Color("#321844"))
	canvas._neon_text("NO HEAT", Vector2(54, 72), 24, VisualStyle.PINK)
	canvas._neon_text("PAY CASH", Vector2(642, 58), 22, VisualStyle.CYAN)
	canvas.draw_line(Vector2(450, 0), Vector2(450, 104), VisualStyle.SOFT, 2)
	canvas.draw_rect(Rect2(420, 104, 60, 16), VisualStyle.AMBER)
	canvas.draw_rect(Rect2(432, 120, 36, 10), Color(1.0, 0.9, 0.35, 0.6))
	canvas.draw_rect(Rect2(282, 192, 336, 24), Color("#4a2d1f"))
	canvas.draw_rect(Rect2(318, 216, 14, 78), Color("#241717"))
	canvas.draw_rect(Rect2(572, 216, 14, 78), Color("#241717"))
	for x in [334, 388, 442, 496, 550]:
		canvas.draw_rect(Rect2(x, 172, 36, 20), canvas._cycle_color(x))
		canvas.draw_rect(Rect2(x + 6, 177, 24, 4), VisualStyle.WHITE)
	canvas._silhouette(Vector2(102, 226), 1.15, VisualStyle.SHADOW)
	canvas._silhouette(Vector2(790, 228), 1.1, VisualStyle.SHADOW)
	for x in [118, 742]:
		canvas.draw_rect(Rect2(x, 246, 42, 56), Color("#222232"))
		canvas.draw_rect(Rect2(x - 4, 238, 50, 10), VisualStyle.CYAN_2.darkened(0.2))
	for x in range(0, 900, 36):
		canvas.draw_line(Vector2(x, 0), Vector2(x - 38, VisualStyle.ENVIRONMENT_BOARD_SIZE.y), Color(0.0, 0.95, 1.0, 0.15), 1)
	_floor_reflections()


func _draw_motel() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 246), Color("#141025"))
	canvas.draw_rect(Rect2(42, 56, 242, 168), Color("#221239"))
	canvas.draw_rect(Rect2(62, 72, 202, 116), Color("#090914"))
	canvas._neon_text("MOTEL", Vector2(76, 112), 34, VisualStyle.PINK)
	canvas.draw_rect(Rect2(288, 44, 26, 192), Color("#080812"))
	canvas.draw_rect(Rect2(586, 44, 26, 192), Color("#080812"))
	for x in range(326, 572, 18):
		canvas.draw_rect(Rect2(x, 50, 8, 178), Color("#10101c"))
	canvas.draw_rect(Rect2(260, 84, 86, 126), Color("#10131f"))
	canvas.draw_rect(Rect2(274, 98, 58, 112), Color("#1d2840"))
	canvas.draw_rect(Rect2(282, 112, 42, 72), Color("#111827"))
	canvas.draw_rect(Rect2(324, 142, 6, 6), VisualStyle.AMBER)
	canvas.draw_line(Vector2(268, 90), Vector2(338, 72), VisualStyle.PINK.darkened(0.25), 2)
	canvas.draw_rect(Rect2(96, 224, 452, 72), Color("#302049"))
	for x in range(116, 520, 36):
		canvas.draw_rect(Rect2(x, 240 + int(sin(float(x)) * 4.0), 22, 12), VisualStyle.PINK_2.darkened(0.2))
	canvas.draw_rect(Rect2(370, 176, 258, 52), Color("#332a1f"))
	for x in range(408, 574, 42):
		canvas._card_back(Rect2(x, 152, 30, 42))
	canvas.draw_rect(Rect2(664, 106, 146, 112), Color("#101018"))
	canvas.draw_rect(Rect2(680, 122, 114, 68), Color("#20203a"))
	for y in range(128, 186, 10):
		canvas.draw_line(Vector2(686, y), Vector2(788, y + 4), Color("#e0e0e0"), 1)
	canvas.draw_rect(Rect2(686, 196, 102, 10), VisualStyle.PURPLE_2)
	canvas.draw_rect(Rect2(742, 58, 54, 146), Color("#13283a"))
	for y in range(78, 172, 22):
		canvas.draw_rect(Rect2(752, y, 34, 12), canvas._cycle_color(y))
	canvas.draw_rect(Rect2(450, 286, 224, 38), Color("#241a2d"))
	canvas.draw_line(Vector2(454, 286), Vector2(670, 286), VisualStyle.CYAN_2.darkened(0.28), 3)
	canvas.draw_rect(Rect2(466, 324, 12, 48), Color("#11111d"))
	canvas.draw_rect(Rect2(646, 324, 12, 48), Color("#11111d"))
	_floor_reflections()


func _draw_motel_room() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 246), Color("#151024"))
	canvas.draw_rect(Rect2(52, 54, 260, 168), Color("#211536"))
	canvas.draw_rect(Rect2(72, 74, 220, 120), Color("#0a0a13"))
	canvas._neon_text("NO VACANCY", Vector2(92, 120), 25, VisualStyle.PINK)
	canvas.draw_rect(Rect2(352, 114, 286, 104), Color("#38264a"))
	canvas.draw_rect(Rect2(372, 130, 242, 34), Color("#55315e"))
	for x in range(390, 602, 34):
		canvas.draw_rect(Rect2(x, 154 + int(sin(canvas.flicker * 1.2 + x) * 2.0), 20, 12), VisualStyle.PINK_2.darkened(0.25))
	canvas.draw_rect(Rect2(650, 84, 116, 148), Color("#171a28"))
	canvas.draw_rect(Rect2(668, 104, 78, 58), Color("#202b3e"))
	_draw_scan_bands(670, 744, 108, 158, VisualStyle.SOFT, 0.12, 5.0)
	canvas.draw_rect(Rect2(744, 188, 82, 46), Color("#30241e"))
	canvas.draw_rect(Rect2(760, 174, 50, 18), Color("#4d3424"))
	canvas.draw_rect(Rect2(204, 236, 514, 58), Color("#241632"))
	_floor_reflections()


func _draw_house() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 246), Color("#10131d"))
	canvas.draw_rect(Rect2(42, 46, 490, 190), Color("#1d1730"))
	canvas.draw_rect(Rect2(554, 46, 298, 190), Color("#171b25"))
	canvas.draw_line(Vector2(536, 48), Vector2(536, 236), Color("#332744"), 3)
	if canvas.ticket_desk_mode != "Ticket Shelf":
		canvas.draw_rect(Rect2(76, 72, 132, 94), Color("#08101b"))
		canvas.draw_rect(Rect2(92, 88, 100, 52), Color("#162f43"))
		for x in range(104, 184, 18):
			canvas.draw_rect(Rect2(x, 92, 8, 44), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.10 + abs(sin(canvas.flicker * 1.7 + x)) * 0.10))
	canvas.draw_rect(Rect2(250, 82, 170, 78), Color("#131722"))
	canvas.draw_rect(Rect2(264, 96, 142, 48), Color("#06131e"))
	canvas.draw_rect(Rect2(450, 102, 46, 74), Color("#2e1720"))
	canvas.draw_rect(Rect2(122, 174, 244, 50), Color("#382333"))
	canvas.draw_rect(Rect2(146, 150, 184, 42), Color("#4a2940"))
	canvas.draw_rect(Rect2(170, 134, 62, 28), Color("#352037"))
	canvas.draw_rect(Rect2(354, 184, 108, 38), Color("#342015"))
	canvas.draw_rect(Rect2(370, 166, 76, 22), Color("#50311f"))
	canvas.draw_rect(Rect2(576, 70, 248, 54), Color("#242b32"))
	canvas.draw_rect(Rect2(590, 84, 54, 26), Color("#334653"))
	canvas.draw_rect(Rect2(660, 84, 54, 26), Color("#334653"))
	canvas.draw_rect(Rect2(730, 84, 70, 26), Color("#3d3030"))
	canvas.draw_rect(Rect2(616, 150, 150, 60), Color("#37261c"))
	canvas.draw_rect(Rect2(642, 132, 96, 28), Color("#503520"))
	for x in [636, 704]:
		canvas.draw_rect(Rect2(x, 204, 14, 34), Color("#21140f"))
	for x in range(594, 796, 42):
		canvas.draw_rect(Rect2(x, 60 + int(abs(sin(canvas.flicker + x)) * 3.0), 16, 8), canvas._cycle_color(x).darkened(0.15))
	canvas.draw_rect(Rect2(218, 234, 610, 62), Color("#191421"))
	_floor_reflections()


func _draw_pawn_shop() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 246), Color("#0d1018"))
	for x in range(0, 900, 90):
		canvas.draw_rect(Rect2(x, 0, 90, 246), Color("#141824") if int(x / 90) % 2 == 0 else Color("#10131d"))
	canvas.draw_rect(Rect2(0, 0, 900, 32), Color("#07090f"))
	canvas.draw_rect(Rect2(0, 32, 900, 6), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.36))
	canvas._neon_text("SAL'S PAWN", Vector2(306, 58), 31, VisualStyle.YELLOW)
	canvas._neon_text("BUY SELL TRADE", Vector2(330, 94), 16, VisualStyle.CYAN)
	canvas.draw_rect(Rect2(56, 70, 218, 146), Color("#151321"))
	canvas.draw_rect(Rect2(72, 86, 186, 104), Color("#080a10"))
	for y in [98, 126, 154, 182]:
		canvas.draw_rect(Rect2(78, y, 174, 5), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.18))
		for x in range(92, 236, 36):
			canvas.draw_rect(Rect2(x, y - 18, 20, 14), canvas._cycle_color(x + y).darkened(0.18))
	canvas.draw_rect(Rect2(316, 92, 268, 132), Color("#07080e"))
	for x in range(332, 570, 22):
		canvas.draw_line(Vector2(x, 96), Vector2(x - 24, 222), Color(VisualStyle.SOFT.r, VisualStyle.SOFT.g, VisualStyle.SOFT.b, 0.20), 1)
	canvas.draw_rect(Rect2(342, 116, 214, 74), Color("#151b23"))
	canvas.draw_rect(Rect2(358, 132, 182, 42), Color("#222b34"))
	canvas.draw_rect(Rect2(408, 148, 76, 16), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.42))
	canvas.draw_rect(Rect2(316, 224, 268, 54), Color("#3b2a18"))
	canvas.draw_line(Vector2(330, 232), Vector2(570, 232), Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.42), 3)
	canvas.draw_rect(Rect2(612, 72, 224, 150), Color("#111621"))
	canvas.draw_rect(Rect2(630, 92, 188, 108), Color("#080b12"))
	for x in [648, 690, 732, 774]:
		canvas.draw_rect(Rect2(x, 108, 22, 42), Color("#2c2230"))
		canvas.draw_rect(Rect2(x + 4, 114, 14, 5), VisualStyle.AMBER)
		canvas.draw_rect(Rect2(x + 5, 132, 12, 4), VisualStyle.PINK_2)
	canvas.draw_rect(Rect2(652, 170, 142, 18), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.16))
	canvas.draw_rect(Rect2(58, 236, 792, 62), Color("#18161f"))
	for x in range(84, 826, 68):
		canvas.draw_rect(Rect2(x, 248 + int(sin(float(x)) * 3.0), 42, 5), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.14))
	_floor_reflections()


func _draw_bar() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 244), Color("#0f1320"))
	canvas.draw_rect(Rect2(54, 52, 498, 130), Color("#151c2d"))
	canvas.draw_rect(Rect2(72, 70, 462, 84), Color("#202842"))
	for x in range(90, 518, 34):
		canvas.draw_rect(Rect2(x, 84, 14, 54), canvas._cycle_color(x).darkened(0.15))
		canvas.draw_rect(Rect2(x + 3, 74, 8, 10), VisualStyle.AMBER)
	canvas._neon_text("DIVE", Vector2(620, 58), 28, VisualStyle.PINK)
	canvas._neon_text("COLD BEER", Vector2(604, 104), 22, VisualStyle.CYAN)
	canvas.draw_circle(Vector2(824, 92), 24, Color("#1a1422"))
	canvas.draw_circle(Vector2(824, 92), 19, VisualStyle.AMBER.darkened(0.25))
	canvas.draw_circle(Vector2(824, 92), 13, Color("#4b1730"))
	canvas.draw_circle(Vector2(824, 92), 5, VisualStyle.CYAN_2)
	canvas.draw_rect(Rect2(38, 178, 548, 56), Color("#3a1c16"))
	for x in [106, 186, 266, 346, 426, 506]:
		canvas.draw_rect(Rect2(x, 230, 42, 12), VisualStyle.SHADOW)
		canvas.draw_rect(Rect2(x + 16, 242, 10, 48), VisualStyle.SHADOW)
	canvas._silhouette(Vector2(186, 174), 0.9, VisualStyle.SHADOW)
	canvas._silhouette(Vector2(496, 174), 0.85, VisualStyle.SHADOW)
	canvas.draw_rect(Rect2(598, 188, 224, 76), Color("#12412e"))
	canvas.draw_rect(Rect2(612, 200, 196, 48), Color("#176b4d"))
	canvas.draw_rect(Rect2(654, 124, 112, 14), VisualStyle.AMBER)
	canvas.draw_line(Vector2(710, 80), Vector2(710, 124), VisualStyle.SOFT, 2)
	canvas.draw_rect(Rect2(654, 302, 142, 42), Color("#23172b"))
	canvas.draw_rect(Rect2(662, 310, 126, 22), Color("#42213a"))
	canvas.draw_rect(Rect2(670, 332, 110, 14), VisualStyle.PINK_2.darkened(0.38))
	canvas.draw_rect(Rect2(672, 346, 10, 38), Color("#16101c"))
	canvas.draw_rect(Rect2(768, 346, 10, 38), Color("#16101c"))
	_floor_reflections()


func _draw_jazz_club() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 246), Color("#120d17"))
	for x in range(0, 900, 72):
		var panel_color := Color("#1a111c") if int(x / 72) % 2 == 0 else Color("#211420")
		canvas.draw_rect(Rect2(x, 0, 72, 246), panel_color)
		canvas.draw_line(Vector2(x + 70, 0), Vector2(x + 70, 246), Color(0.0, 0.0, 0.0, 0.24), 1)
	canvas.draw_rect(Rect2(0, 0, 900, 28), Color("#0a0710"))
	canvas.draw_rect(Rect2(0, 28, 900, 5), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.34))
	canvas.draw_rect(Rect2(48, 58, 510, 190), Color("#21101a"))
	canvas.draw_rect(Rect2(70, 76, 466, 138), Color("#120b12"))
	for x in range(84, 526, 54):
		canvas.draw_rect(Rect2(x, 70, 26, 148), Color("#2b1420"))
		canvas.draw_rect(Rect2(x + 5, 76, 5, 132), Color("#3a1b2a"))
	canvas.draw_rect(Rect2(66, 208, 476, 34), Color("#3a2114"))
	canvas.draw_rect(Rect2(82, 216, 444, 8), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.36))
	canvas.draw_rect(Rect2(66, 146, 476, 8), Color("#3a2114"))
	canvas.draw_line(Vector2(78, 146), Vector2(530, 146), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.30), 2)
	_draw_light_cone(Vector2(190, 34), Vector2(-54, 194), VisualStyle.AMBER, 0.12)
	_draw_light_cone(Vector2(330, 34), Vector2(0, 194), VisualStyle.AMBER, 0.10)
	_draw_light_cone(Vector2(470, 34), Vector2(54, 194), VisualStyle.AMBER, 0.12)
	canvas._neon_text("AFTER HOURS", Vector2(126, 62), 18, VisualStyle.CYAN)
	canvas._neon_text("JAZZ", Vector2(374, 62), 24, VisualStyle.YELLOW)
	canvas.draw_rect(Rect2(600, 72, 254, 122), Color("#17101a"))
	canvas.draw_rect(Rect2(618, 88, 218, 62), Color("#241622"))
	for x in range(630, 826, 28):
		canvas.draw_rect(Rect2(x, 104, 10, 36), canvas._cycle_color(x).darkened(0.22))
		canvas.draw_rect(Rect2(x + 2, 96, 6, 8), VisualStyle.AMBER)
	canvas.draw_rect(Rect2(590, 188, 284, 48), Color("#3b1f15"))
	canvas.draw_line(Vector2(602, 197), Vector2(862, 197), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.48), 3)
	for table_x in [112, 244, 612]:
		var table_y := 304 + int(sin(float(table_x)) * 5.0)
		canvas.draw_rect(Rect2(table_x - 38, table_y, 76, 14), Color("#241315"))
		canvas.draw_rect(Rect2(table_x - 28, table_y + 4, 56, 6), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.18))
		canvas._silhouette(Vector2(table_x - 26, table_y - 6), 0.32, Color("#05050a"))
		canvas._silhouette(Vector2(table_x + 28, table_y - 4), 0.30, Color("#05050a"))
	for x in range(0, 900, 45):
		canvas.draw_rect(Rect2(x, 246, 45, 184), Color("#130b0d") if int(x / 45) % 2 == 0 else Color("#1a0f10"))
	for y in range(270, 416, 28):
		canvas.draw_line(Vector2(0, y), Vector2(900, y + 34), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.045), 1)
	canvas.draw_rect(Rect2(40, 400, 820, 8), Color("#3a2114"))
	canvas.draw_line(Vector2(50, 408), Vector2(850, 408), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.26), 2)
	_floor_reflections()


func _draw_kitty_cat_lounge() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 246), Color("#130918"))
	for x in range(0, 900, 60):
		var panel := Color("#241022") if int(x / 60) % 2 == 0 else Color("#1a0d1d")
		canvas.draw_rect(Rect2(x, 0, 60, 246), panel)
	canvas.draw_rect(Rect2(0, 0, 900, 32), Color("#09060c"))
	canvas.draw_rect(Rect2(0, 32, 900, 6), VisualStyle.PINK_2)
	canvas.draw_rect(Rect2(62, 58, 470, 184), Color("#24101a"))
	canvas.draw_rect(Rect2(82, 78, 430, 126), Color("#10080e"))
	canvas.draw_rect(Rect2(94, 196, 406, 38), Color("#3a1818"))
	canvas.draw_rect(Rect2(94, 146, 406, 8), Color("#3a1818"))
	canvas.draw_line(Vector2(106, 146), Vector2(488, 146), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.30), 2)
	_draw_light_cone(Vector2(180, 34), Vector2(-42, 190), VisualStyle.PINK, 0.12)
	_draw_light_cone(Vector2(318, 34), Vector2(0, 190), VisualStyle.AMBER, 0.10)
	_draw_light_cone(Vector2(456, 34), Vector2(42, 190), VisualStyle.CYAN, 0.11)
	canvas._neon_text("KITTY CAT", Vector2(126, 62), 26, VisualStyle.PINK)
	canvas._neon_text("LOUNGE", Vector2(354, 66), 22, VisualStyle.YELLOW)
	for x in [142, 250, 358]:
		canvas._silhouette(Vector2(x, 205), 0.72, Color("#05050a"))
		canvas.draw_rect(Rect2(x - 14, 164, 28, 5), VisualStyle.AMBER)
	canvas.draw_rect(Rect2(516, 154, 64, 80), Color("#10080e"))
	canvas.draw_rect(Rect2(522, 204, 56, 30), Color("#3a181f"))
	canvas.draw_line(Vector2(522, 204), Vector2(578, 204), VisualStyle.AMBER.darkened(0.25), 3)
	canvas.draw_rect(Rect2(584, 72, 260, 124), Color("#170b12"))
	canvas.draw_rect(Rect2(602, 88, 222, 64), Color("#2a1118"))
	for x in range(620, 808, 28):
		canvas.draw_rect(Rect2(x, 104, 10, 34), canvas._cycle_color(x).darkened(0.18))
		canvas.draw_rect(Rect2(x + 2, 94, 6, 8), VisualStyle.AMBER)
	canvas.draw_rect(Rect2(584, 190, 268, 48), Color("#3d1b14"))
	canvas.draw_line(Vector2(596, 199), Vector2(840, 199), Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.46), 3)
	for table_x in [130, 300, 472]:
		canvas.draw_rect(Rect2(table_x - 42, 308, 84, 14), Color("#251015"))
		canvas.draw_rect(Rect2(table_x - 20, 298, 12, 20), VisualStyle.AMBER)
		canvas.draw_rect(Rect2(table_x + 12, 300, 10, 18), VisualStyle.PINK_2)
	_floor_reflections()


func _draw_delta_queen() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 246), Color("#071018"))
	for x in range(0, 900, 72):
		canvas.draw_rect(Rect2(x, 0, 72, 246), Color("#0d1822") if int(x / 72) % 2 == 0 else Color("#101b26"))
	canvas.draw_rect(Rect2(0, 28, 900, 8), VisualStyle.AMBER)
	for x in range(42, 846, 92):
		canvas.draw_rect(Rect2(x, 54, 58, 112), Color("#071421"))
		canvas.draw_rect(Rect2(x + 6, 62, 46, 86), Color("#132b3a"))
		canvas.draw_line(Vector2(x + 4, 132), Vector2(x + 54, 104), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.28), 2)
	canvas._neon_text("DELTA QUEEN", Vector2(266, 62), 28, VisualStyle.YELLOW)
	canvas.draw_rect(Rect2(42, 46, 816, 8), Color("#493116"))
	canvas.draw_line(Vector2(52, 54), Vector2(848, 54), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.34), 2)
	canvas.draw_rect(Rect2(42, 146, 816, 8), Color("#493116"))
	canvas.draw_line(Vector2(52, 146), Vector2(848, 146), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.42), 2)
	canvas.draw_rect(Rect2(64, 178, 238, 84), Color("#123f30"))
	canvas.draw_rect(Rect2(84, 194, 198, 46), Color("#1a7755"))
	canvas.draw_rect(Rect2(360, 170, 212, 92), Color("#143b31"))
	canvas.draw_rect(Rect2(378, 188, 176, 48), Color("#1b7555"))
	for x in [122, 172, 222, 410, 460, 510]:
		canvas._card_back(Rect2(x, 154 + (x % 3) * 4, 26, 36))
	canvas.draw_rect(Rect2(0, 292, 900, 16), Color("#493116"))
	for x in range(0, 900, 60):
		canvas.draw_line(Vector2(x, 278), Vector2(x + 28, 328), VisualStyle.AMBER, 3)
	canvas.draw_line(Vector2(0, 278), Vector2(900, 278), VisualStyle.AMBER, 4)
	canvas.draw_line(Vector2(0, 328), Vector2(900, 328), VisualStyle.AMBER, 3)
	canvas.draw_rect(Rect2(100, 346, 550, 6), Color("#493116"))
	canvas.draw_rect(Rect2(700, 346, 150, 6), Color("#493116"))
	for i in range(7):
		var y := 352 + i * 9 + int(sin(canvas.flicker * 1.4 + i) * 3.0)
		canvas.draw_line(Vector2(0, y), Vector2(900, y + 10), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.13), 2)
	_floor_reflections()


func _draw_beach() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 246), Color("#071221"))
	canvas.draw_rect(Rect2(0, 0, 900, 80), Color("#061025"))
	for x in range(0, 900, 120):
		canvas.draw_rect(Rect2(x + 18, 26, 64, 8), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.16))
		canvas.draw_rect(Rect2(x + 40, 42, 84, 6), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.12))
	canvas.draw_rect(Rect2(0, 78, 900, 112), Color("#08233a"))
	for i in range(8):
		var y := 90 + i * 13 + int(sin(canvas.flicker * 1.1 + i) * 2.0)
		canvas.draw_line(Vector2(0, y), Vector2(900, y - 8), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.14), 2)
	canvas.draw_rect(Rect2(0, 180, 900, 120), Color("#a36832"))
	for x in range(0, 900, 48):
		canvas.draw_rect(Rect2(x, 184 + int(sin(float(x)) * 3.0), 34, 3), Color("#d18d45"))
	canvas.draw_rect(Rect2(0, 238, 900, 78), Color("#3c2517"))
	for x in range(0, 900, 64):
		canvas.draw_line(Vector2(x, 238), Vector2(x + 16, 316), Color("#6b4624"), 2)
	canvas.draw_line(Vector2(0, 238), Vector2(900, 238), VisualStyle.AMBER, 3)
	canvas.draw_rect(Rect2(76, 198, 170, 36), Color("#151025"))
	canvas.draw_rect(Rect2(88, 206, 146, 10), VisualStyle.PINK_2.darkened(0.10))
	canvas.draw_rect(Rect2(106, 214, 112, 7), VisualStyle.CYAN.darkened(0.20))
	canvas.draw_line(Vector2(300, 198), Vector2(300, 272), VisualStyle.AMBER, 3)
	canvas.draw_line(Vector2(300, 198), Vector2(248, 232), VisualStyle.PINK, 8)
	canvas.draw_line(Vector2(300, 198), Vector2(352, 232), VisualStyle.PINK, 8)
	canvas.draw_line(Vector2(248, 232), Vector2(352, 232), VisualStyle.PINK, 5)
	canvas.draw_line(Vector2(300, 198), Vector2(270, 238), VisualStyle.CYAN, 7)
	canvas.draw_line(Vector2(300, 198), Vector2(330, 238), VisualStyle.CYAN, 7)
	canvas.draw_line(Vector2(270, 238), Vector2(330, 238), VisualStyle.CYAN, 4)
	canvas.draw_rect(Rect2(616, 192, 130, 42), Color("#080d16"))
	canvas._neon_text("BEACH", Vector2(634, 220), 21, VisualStyle.YELLOW)
	_floor_reflections()


func _draw_gas_station() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 248), Color("#101122"))
	canvas.draw_rect(Rect2(0, 34, 900, 36), Color("#1f1f31"))
	canvas.draw_rect(Rect2(0, 70, 900, 8), VisualStyle.CYAN_2)
	canvas.draw_rect(Rect2(16, 78, 868, 6), Color("#343447"))
	canvas.draw_line(Vector2(24, 84), Vector2(876, 84), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.24), 2)
	canvas.draw_rect(Rect2(16, 166, 868, 6), Color("#343447"))
	canvas.draw_line(Vector2(24, 172), Vector2(876, 172), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.20), 2)
	for x in [90, 412, 770]:
		canvas.draw_rect(Rect2(x, 0, 22, 212), Color("#25253a"))
	canvas.draw_rect(Rect2(50, 96, 258, 96), Color("#060611"))
	canvas.draw_line(Vector2(64, 154), Vector2(294, 132), VisualStyle.PINK, 2)
	canvas.draw_line(Vector2(64, 170), Vector2(294, 160), VisualStyle.PURPLE_2, 2)
	canvas._neon_text("HIGHWAY", Vector2(82, 116), 18, VisualStyle.CYAN)
	for shelf in [Rect2(320, 76, 104, 8), Rect2(532, 76, 104, 8), Rect2(660, 76, 104, 8), Rect2(788, 76, 96, 8)]:
		canvas.draw_rect(shelf, Color("#493116"))
		canvas.draw_line(Vector2(shelf.position.x, shelf.end.y), Vector2(shelf.end.x, shelf.end.y), VisualStyle.AMBER.darkened(0.22), 2)
	canvas.draw_rect(Rect2(408, 192, 104, 8), Color("#493116"))
	canvas.draw_line(Vector2(408, 200), Vector2(512, 200), VisualStyle.AMBER.darkened(0.22), 2)
	canvas.draw_rect(Rect2(660, 104, 166, 120), Color("#171726"))
	for x in range(672, 810, 18):
		canvas.draw_line(Vector2(x, 106), Vector2(x, 222), VisualStyle.SOFT.darkened(0.2), 1)
	canvas._silhouette(Vector2(744, 182), 0.8, VisualStyle.SHADOW)
	canvas.draw_rect(Rect2(720, 70, 38, 24), VisualStyle.SHADOW)
	canvas.draw_line(Vector2(739, 94), Vector2(782, 126), VisualStyle.CYAN, 2)
	canvas.draw_rect(Rect2(780, 124, 20, 16), Color("#05050b"))
	canvas.draw_rect(Rect2(100, 244, 700, 10), Color("#202838"))
	canvas.draw_line(Vector2(108, 254), Vector2(792, 254), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.30), 2)
	for post_x in [116, 450, 784]:
		canvas.draw_rect(Rect2(post_x, 254, 4, 72), VisualStyle.SOFT.darkened(0.48))
	canvas.draw_rect(Rect2(100, 400, 700, 8), Color("#343447"))
	canvas.draw_line(Vector2(110, 408), Vector2(790, 408), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.24), 2)
	_floor_reflections()


func _draw_underground() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 245), Color("#0d0a18"))
	for y in [34, 68, 102]:
		canvas.draw_rect(Rect2(0, y, 900, 8), Color("#1d1730"))
	canvas.draw_rect(Rect2(0, 0, 900, 26), Color("#21173a"))
	for x in range(54, 850, 72):
		canvas.draw_line(Vector2(x, 28), Vector2(x + 42, 56), VisualStyle.SHADOW, 2)
		canvas.draw_circle(Vector2(x + 42, 56), 5, canvas._cycle_color(x))
	canvas.draw_rect(Rect2(100, 154, 242, 86), Color("#12402f"))
	canvas.draw_rect(Rect2(118, 168, 206, 54), Color("#176d4f"))
	canvas.draw_rect(Rect2(438, 142, 258, 98), Color("#123c30"))
	canvas.draw_rect(Rect2(456, 158, 222, 62), Color("#187452"))
	for x in [150, 196, 242, 504, 550, 596]:
		canvas._card_back(Rect2(x, 134 + (x % 2) * 8, 28, 38))
	canvas.draw_rect(Rect2(744, 88, 108, 178), Color("#08080f"))
	canvas.draw_rect(Rect2(40, 188, 70, 82), Color("#352214"))
	canvas.draw_rect(Rect2(48, 168, 54, 20), VisualStyle.AMBER)
	canvas.draw_rect(Rect2(58, 146, 12, 22), VisualStyle.PURPLE_2)
	canvas.draw_rect(Rect2(78, 142, 12, 26), VisualStyle.TEAL)
	for i in range(8):
		canvas.draw_rect(Rect2(i * 120, 96 + i % 3 * 16, 240, 28), Color(1.0, 0.45, 0.7, 0.035))
	_floor_reflections()


func _draw_punchline_club() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 245), Color("#130d18"))
	for y in range(18, 238, 28):
		for x in range(-12 if int(y / 28) % 2 == 0 else 20, 900, 64):
			canvas.draw_rect(Rect2(x, y, 58, 22), Color("#321b26"))
	canvas.draw_rect(Rect2(248, 62, 404, 192), Color("#08070d"))
	canvas.draw_rect(Rect2(264, 80, 372, 150), Color("#50142d"))
	canvas.draw_rect(Rect2(302, 202, 296, 50), Color("#25121f"))
	canvas.draw_circle(Vector2(450, 138), 36, Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.14))
	canvas.draw_line(Vector2(450, 120), Vector2(450, 192), VisualStyle.SOFT, 3)
	canvas.draw_circle(Vector2(450, 116), 8, VisualStyle.SHADOW)
	canvas._neon_text("THE PUNCHLINE", Vector2(319, 42), 24, VisualStyle.YELLOW)
	_draw_punchline_table(Vector2(202, 222))
	_draw_punchline_table(Vector2(704, 194))
	_draw_punchline_table(Vector2(790, 222))
	canvas._silhouette(Vector2(716, 166), 0.78, VisualStyle.SHADOW)
	canvas._silhouette(Vector2(798, 192), 0.66, VisualStyle.SHADOW)
	canvas.draw_rect(Rect2(814, 78, 64, 164), Color("#17121d"))
	canvas.draw_rect(Rect2(826, 96, 40, 108), Color("#23182b"))
	canvas.draw_circle(Vector2(854, 156), 3, VisualStyle.AMBER)
	_floor_reflections()


func _draw_punchline_table(position: Vector2) -> void:
	canvas.draw_circle(position, 28, Color("#241628"))
	canvas.draw_circle(position, 20, Color("#563247"))
	canvas.draw_rect(Rect2(position.x - 3, position.y - 15, 6, 18), VisualStyle.AMBER)


func _draw_punchline_back_room() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 245), Color("#090b10"))
	for x in range(0, 900, 76):
		canvas.draw_rect(Rect2(x, 0, 38, 245), Color("#10151d"))
		canvas.draw_rect(Rect2(x + 38, 0, 38, 245), Color("#0c1117"))
	canvas._neon_text("THE BACK ROOM", Vector2(682, 23), 15, VisualStyle.PINK)
	canvas.draw_rect(Rect2(42, 54, 170, 104), Color("#402c20"))
	canvas.draw_rect(Rect2(49, 61, 156, 90), Color("#6b4a2d"))
	for note in [Rect2(60, 70, 38, 26), Rect2(108, 68, 42, 32), Rect2(159, 78, 34, 24), Rect2(76, 110, 48, 28), Rect2(139, 114, 46, 26)]:
		canvas.draw_rect(note, VisualStyle.SOFT.darkened(0.12))
		canvas.draw_circle(note.position + Vector2(note.size.x * 0.5, 4), 2, VisualStyle.PINK)
	canvas._neon_text("WORK", Vector2(92, 49), 13, VisualStyle.AMBER)
	canvas.draw_rect(Rect2(264, 151, 372, 74), Color("#1b2027"))
	canvas.draw_rect(Rect2(282, 162, 336, 44), Color("#3d464b"))
	canvas.draw_rect(Rect2(382, 170, 136, 28), Color("#27343b"))
	for x in [304, 346, 552, 592]:
		canvas._card_back(Rect2(x, 135 + (x % 3) * 4, 24, 34))
	canvas.draw_rect(Rect2(42, 184, 170, 52), Color("#26201c"))
	canvas.draw_rect(Rect2(58, 173, 64, 30), Color("#d3c39a"))
	for y in [181, 188, 195]:
		canvas.draw_line(Vector2(64, y), Vector2(114, y), Color("#5c5544"), 1)
	canvas.draw_rect(Rect2(142, 168, 46, 36), Color("#232a2d"))
	canvas.draw_rect(Rect2(680, 62, 154, 46), Color("#33281e"))
	for x in [694, 732, 770, 808]:
		canvas.draw_rect(Rect2(x, 48, 20, 18), VisualStyle.AMBER.darkened(0.45))
	canvas._neon_text("MAGS", Vector2(731, 42), 12, VisualStyle.CYAN)
	canvas.draw_rect(Rect2(674, 142, 172, 82), Color("#18252a"))
	canvas.draw_line(Vector2(698, 196), Vector2(742, 152), VisualStyle.TEAL, 5)
	canvas.draw_line(Vector2(778, 152), Vector2(822, 196), VisualStyle.TEAL, 5)
	canvas.draw_circle(Vector2(760, 177), 12, VisualStyle.YELLOW.darkened(0.2))
	canvas.draw_circle(Vector2(760, 177), 4, VisualStyle.SHADOW)
	canvas._neon_text("RIG", Vector2(742, 132), 12, VisualStyle.YELLOW)
	canvas.draw_rect(Rect2(790, 70, 80, 174), Color("#12151b"))
	canvas.draw_circle(Vector2(808, 158), 3, VisualStyle.AMBER)
	_floor_reflections()


func _draw_grand_casino() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 430), Color("#090914"))
	for x in range(0, 900, 90):
		canvas.draw_rect(Rect2(x, 0, 48, 246), Color("#11112a"))
		canvas.draw_rect(Rect2(x + 48, 0, 42, 246), Color("#0d0d1a"))
	canvas.draw_rect(Rect2(0, 0, 900, 32), Color("#1b1034"))
	canvas.draw_rect(Rect2(0, 32, 900, 5), VisualStyle.PINK)
	canvas._neon_text("GRAND CASINO", Vector2(330, 48), 24, VisualStyle.YELLOW)
	canvas.draw_line(Vector2(282, 72), Vector2(618, 72), Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.32), 2)

	for machine_x in [90, 246, 402, 558, 714]:
		canvas.draw_rect(Rect2(machine_x - 6, 78, 108, 120), Color("#160f27"))
		canvas.draw_rect(Rect2(machine_x, 84, 96, 108), Color("#21113a"), false, 2)
		canvas.draw_rect(Rect2(machine_x + 10, 94, 76, 48), Color("#080914"))
		canvas.draw_rect(Rect2(machine_x + 14, 150, 68, 28), Color("#100d1c"))
		canvas.draw_line(Vector2(machine_x + 12, 186), Vector2(machine_x + 84, 186), VisualStyle.AMBER.darkened(0.20), 4)

	canvas.draw_rect(Rect2(8, 84, 72, 112), Color("#161226"))
	canvas.draw_rect(Rect2(14, 96, 60, 52), Color("#080914"))
	canvas._neon_text("CAGE", Vector2(16, 88), 10, VisualStyle.CYAN)
	canvas.draw_rect(Rect2(16, 156, 56, 30), Color("#21182b"))
	canvas.draw_rect(Rect2(816, 112, 76, 72), Color("#151326"))
	canvas._neon_text("BAR", Vector2(830, 122), 12, VisualStyle.PINK)
	canvas.draw_rect(Rect2(816, 170, 76, 14), VisualStyle.AMBER.darkened(0.24))

	for table_x in [82, 546]:
		canvas.draw_rect(Rect2(table_x, 206, 272, 88), Color("#0c2e25"))
		canvas.draw_rect(Rect2(table_x + 12, 214, 248, 44), Color("#1a7755"))
		canvas.draw_rect(Rect2(table_x + 22, 222, 228, 28), Color("#145b43"), false, 2)
		canvas.draw_rect(Rect2(table_x, 258, 272, 36), Color("#123f30"))
		canvas.draw_line(Vector2(table_x, 258), Vector2(table_x + 272, 258), VisualStyle.AMBER.darkened(0.10), 4)
		canvas.draw_line(Vector2(table_x + 20, 286), Vector2(table_x + 252, 286), Color("#08231c"), 3)

	canvas.draw_rect(Rect2(344, 318, 212, 48), Color("#171225"))
	canvas.draw_line(Vector2(344, 318), Vector2(556, 318), VisualStyle.AMBER, 4)
	canvas.draw_rect(Rect2(364, 330, 172, 20), Color("#0e0b18"))
	canvas._neon_text("HOST", Vector2(418, 334), 14, VisualStyle.CYAN)
	canvas.draw_line(Vector2(370, 366), Vector2(364, 394), VisualStyle.SOFT.darkened(0.45), 4)
	canvas.draw_line(Vector2(530, 366), Vector2(536, 394), VisualStyle.SOFT.darkened(0.45), 4)

	canvas.draw_rect(Rect2(72, 302, 756, 6), Color("#2d2037"))
	canvas.draw_rect(Rect2(96, 398, 708, 6), VisualStyle.AMBER.darkened(0.35))
	_floor_reflections()


func _draw_grand_casino_private_room(title: String, subtitle: String, accent: Color) -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 430), Color("#080812"))
	for x in range(0, 900, 112):
		canvas.draw_rect(Rect2(x, 0, 56, 246), Color("#111126"))
		canvas.draw_rect(Rect2(x + 56, 0, 56, 246), Color("#0c0c18"))
	canvas.draw_rect(Rect2(0, 0, 900, 32), Color("#1b1034"))
	canvas.draw_rect(Rect2(0, 32, 900, 5), accent)
	canvas._neon_text(title, Vector2(450.0 - float(title.length()) * 8.0, 48), 24, VisualStyle.YELLOW)
	canvas._neon_text(subtitle, Vector2(450.0 - float(subtitle.length()) * 5.0, 78), 12, accent)
	for table_x in [82, 546]:
		canvas.draw_rect(Rect2(table_x, 206, 272, 88), Color("#0c2e25"))
		canvas.draw_rect(Rect2(table_x + 12, 214, 248, 44), Color("#1a7755"))
		canvas.draw_rect(Rect2(table_x + 22, 222, 228, 28), Color("#145b43"), false, 2)
		canvas.draw_rect(Rect2(table_x, 258, 272, 36), Color("#123f30"))
		canvas.draw_line(Vector2(table_x, 258), Vector2(table_x + 272, 258), VisualStyle.AMBER.darkened(0.10), 4)
		canvas.draw_line(Vector2(table_x + 20, 286), Vector2(table_x + 252, 286), Color("#08231c"), 3)
	canvas.draw_rect(Rect2(344, 318, 212, 48), Color("#171225"))
	canvas.draw_line(Vector2(344, 318), Vector2(556, 318), accent, 4)
	canvas.draw_rect(Rect2(364, 330, 172, 20), Color("#0e0b18"))
	canvas._neon_text("VIP" if canvas.environment_id == "grand_casino_high_limit" else "OFFICE", Vector2(420, 334), 14, accent)
	canvas.draw_line(Vector2(370, 366), Vector2(364, 394), VisualStyle.SOFT.darkened(0.45), 4)
	canvas.draw_line(Vector2(530, 366), Vector2(536, 394), VisualStyle.SOFT.darkened(0.45), 4)
	canvas.draw_rect(Rect2(8, 36, 72, 48), Color("#171326"))
	canvas.draw_rect(Rect2(16, 44, 56, 32), Color(accent.r, accent.g, accent.b, 0.16), false, 2)
	canvas.draw_rect(Rect2(820, 36, 72, 48), Color("#171326"))
	canvas.draw_rect(Rect2(828, 44, 56, 32), Color(accent.r, accent.g, accent.b, 0.16), false, 2)
	canvas.draw_rect(Rect2(72, 302, 756, 6), Color("#2d2037"))
	canvas.draw_rect(Rect2(96, 398, 708, 6), VisualStyle.AMBER.darkened(0.35))
	_floor_reflections()


func _draw_rourke_office() -> void:
	BackRoom.office_wall(canvas, Rect2(0, 0, 900, 430), 342.0)
	BackRoom._cabinet(canvas, 178, 1)
	var font := canvas.get_theme_default_font()
	var plaque := Rect2(331, 10, 238, 62)
	BackRoom.wash(canvas, plaque, BackRoom.WALNUT, BackRoom.NIGHT)
	BackRoom.rim(canvas, plaque, BackRoom.BRASS)
	canvas.draw_string(font, Vector2(331, 39), "BACK ROOM", HORIZONTAL_ALIGNMENT_CENTER, 238, 24, BackRoom.IVORY)
	canvas.draw_string(font, Vector2(331, 59), "ROURKE'S TABLES", HORIZONTAL_ALIGNMENT_CENTER, 238, 12, BackRoom.GOLD)
	# A woven runner narrows toward the wall. Leave the aisle open for the
	# Ledger encounter and the two existing game positions on either side.
	BackRoom.wash(canvas, Rect2(0, 160, 900, 270), Color("#170f20"), Color("#472035"))
	canvas.draw_polygon([Vector2(394, 160), Vector2(506, 160), Vector2(610, 430), Vector2(290, 430)],
		[Color("#2d1326"), Color("#2d1326"), Color("#671e33"), Color("#671e33")])
	for side: int in [-1, 1]:
		for edge in [54, 60]:
			canvas.draw_line(Vector2(450 + side * edge, 160), Vector2(450 + side * (edge + 101), 430), BackRoom.COPPER, 1)
		for i in range(4):
			var knot := Vector2(450 + side * (202 + i * 48), 354)
			BackRoom.diamond(canvas, knot, Vector2(18, 11), Color("#693044"))
			BackRoom.diamond(canvas, knot, Vector2(10, 6), Color("#321629"))
			BackRoom.diamond(canvas, knot, Vector2(4, 2), BackRoom.BRASS)
		var foot := Vector2(450 + side * 86, 393)
		canvas.draw_line(Vector2(450 + side * 80, 364), foot, BackRoom.CARVING, 9)
		canvas.draw_rect(Rect2(foot - Vector2(6, 2), Vector2(12, 5)), BackRoom.BRASS)
	var desk := Rect2(344, 318, 212, 48)
	BackRoom.wash(canvas, desk, BackRoom.WALNUT, BackRoom.CARVING)
	BackRoom.rim(canvas, desk, BackRoom.BRASS)
	canvas.draw_rect(desk.grow(-7), BackRoom.NIGHT)
	canvas.draw_string(font, Vector2(344, 348), "OFFICE", HORIZONTAL_ALIGNMENT_CENTER, 212, 15, BackRoom.GOLD)
	for x in [379, 521]:
		BackRoom.diamond(canvas, Vector2(x, 342), Vector2(5, 9), BackRoom.BRASS)


func _draw_rourke_tables() -> void:
	# This pass follows the shared Grand counter fronts and precedes room actors.
	var clock := 0.0 if canvas.reduce_motion else canvas.flicker
	for x: int in [82, 546]:
		var table := Rect2(x, 206, 272, 88)
		canvas.draw_rect(Rect2(x + 2, 287, 272, 14), BackRoom.SHADOW)
		BackRoom.wash(canvas, table, BackRoom.WALNUT, BackRoom.CARVING)
		BackRoom.rim(canvas, table, BackRoom.BRASS)
		var felt := Rect2(x + 7, 213, 258, 43)
		BackRoom.wash(canvas, felt, Color("#84283e"), Color("#51172b"))
		canvas.draw_rect(felt.grow(-5), Color("#eeac6778"), false, 1)
		canvas.draw_rect(Rect2(x, 256, 272, 5), BackRoom.INK)
		canvas.draw_rect(Rect2(x, 257, 272, 2), BackRoom.GOLD)
		canvas.draw_rect(Rect2(x + 8, 266, 256, 21), BackRoom.NIGHT)
		for i in range(7):
			var pin := Vector2(x + 28 + i * 36, 276)
			BackRoom.diamond(canvas, pin, Vector2(11, 8), BackRoom.WALNUT)
			BackRoom.diamond(canvas, pin, Vector2(5, 4), BackRoom.BRASS)
	BackRoom.monitors(canvas, "full", clock)
	BackRoom.doorway(canvas, "low", clock, 0.0, "", 0.0)
	BackRoom.lamp(canvas, clock, 0.0, true)


func _draw_grand_casino_cage() -> void:
	canvas.draw_rect(Rect2(0, 0, 900, 420), Color("#080914"))
	for x in range(0, 900, 72):
		canvas.draw_rect(Rect2(x, 0, 34, 250), Color("#11132a"))
		canvas.draw_rect(Rect2(x + 34, 0, 38, 250), Color("#0c0d1d"))
	canvas.draw_rect(Rect2(0, 0, 900, 34), Color("#1b1034"))
	canvas.draw_rect(Rect2(0, 34, 900, 5), VisualStyle.CYAN)
	canvas._neon_text("THE CAGE", Vector2(350, 66), 30, VisualStyle.YELLOW)
	canvas.draw_rect(Rect2(54, 124, 190, 150), Color("#090b16"))
	canvas.draw_rect(Rect2(62, 132, 174, 112), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.13))
	for shelf_y in [178, 238]:
		canvas.draw_line(Vector2(66, shelf_y), Vector2(232, shelf_y), VisualStyle.SOFT.darkened(0.35), 3)
	var shop_state: Dictionary = canvas.foundation_snapshot.get("cage_gift_shop_state", {}) if typeof(canvas.foundation_snapshot.get("cage_gift_shop_state", {})) == TYPE_DICTIONARY else {}
	var available_stock: Array = []
	for stock_value in shop_state.get("stock", []):
		if typeof(stock_value) == TYPE_DICTIONARY and not bool((stock_value as Dictionary).get("sold", false)):
			available_stock.append(stock_value)
	if available_stock.is_empty():
		canvas._neon_text("EMPTY", Vector2(116, 198), 13, VisualStyle.SOFT.darkened(0.25))
	canvas.draw_rect(Rect2(60, 246, 178, 20), Color("#241331"))
	canvas._neon_text("CHIPS ONLY", Vector2(92, 260), 12, VisualStyle.PINK)
	canvas.draw_rect(Rect2(274, 112, 356, 168), Color("#050711"))
	for window_index in range(3):
		var window_x := 286 + window_index * 112
		canvas.draw_rect(Rect2(window_x, 124, 98, 112), Color("#13152b"))
		for bar_x in range(window_x + 8, window_x + 98, 15):
			canvas.draw_rect(Rect2(bar_x, 124, 4, 112), Color("#6b7080"))
		canvas.draw_rect(Rect2(window_x + 10, 218, 78, 10), Color("#020309"))
	canvas.draw_rect(Rect2(260, 260, 388, 56), Color("#2b1a25"))
	canvas.draw_rect(Rect2(270, 270, 368, 34), Color("#5b3a38"))
	for tray_x in [304, 416, 528]:
		canvas.draw_rect(Rect2(tray_x, 280, 72, 15), Color("#11131d"))
		canvas.draw_rect(Rect2(tray_x + 8, 283, 56, 5), VisualStyle.AMBER.darkened(0.3))
	canvas.draw_rect(Rect2(464, 246, 58, 10), Color("#d5d0b2"))
	for line_y in range(248, 255, 3):
		canvas.draw_line(Vector2(470, line_y), Vector2(516, line_y), Color("#43384a"), 1)
	for rail_x in [296, 430, 604]:
		canvas.draw_line(Vector2(rail_x, 320), Vector2(rail_x, 370), VisualStyle.AMBER, 4)
	canvas.draw_line(Vector2(296, 330), Vector2(430, 330), VisualStyle.PINK_2, 3)
	canvas.draw_line(Vector2(430, 330), Vector2(604, 330), VisualStyle.PINK_2, 3)
	canvas.draw_rect(Rect2(668, 116, 104, 174), Color("#10172a"))
	canvas.draw_rect(Rect2(680, 132, 80, 54), Color("#143f49"))
	canvas.draw_rect(Rect2(690, 144, 60, 10), VisualStyle.CYAN.darkened(0.25))
	canvas.draw_rect(Rect2(692, 198, 56, 8), VisualStyle.SOFT.darkened(0.4))
	for key_index in range(12):
		var key_x := 688 + (key_index % 3) * 21
		var key_y := 218 + int(key_index / 3) * 15
		canvas.draw_rect(Rect2(key_x, key_y, 13, 8), Color("#51566b"))
	canvas.draw_rect(Rect2(782, 102, 5, 204), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.35))
	canvas.draw_rect(Rect2(812, 118, 70, 206), Color("#23152e"))
	canvas.draw_rect(Rect2(820, 128, 54, 184), Color("#100d1d"))
	canvas.draw_rect(Rect2(862, 220, 7, 7), VisualStyle.YELLOW)
	canvas._neon_text("FLOOR", Vector2(824, 152), 11, VisualStyle.CYAN)
	_floor_reflections()


func draw_ambient_effects() -> void:
	if canvas.environment_id == "grand_casino_back_room":
		_draw_rourke_tables()
		return
	_draw_floor_sheen()
	match canvas.environment_id:
		"corner_store":
			_draw_sign_pulse(Rect2(642, 64, 172, 58), VisualStyle.CYAN, 0.20, 4.6)
			_draw_sign_pulse(Rect2(376, 42, 168, 34), VisualStyle.YELLOW, 0.18, 6.2)
			_draw_scan_bands(36, 820, 20, 72, VisualStyle.SOFT, 0.10, 1.9)
			var scan_x := 372 + int(abs(sin(canvas.flicker * 3.0)) * 164.0)
			canvas.draw_rect(Rect2(scan_x, 206, 22, 5), Color(VisualStyle.TEAL.r, VisualStyle.TEAL.g, VisualStyle.TEAL.b, 0.72))
			_draw_sparkles(SCENE_SPARKLES_CORNER_STORE, VisualStyle.TEAL, 0.18)
		"back_alley":
			var bulb_alpha: float = 0.18 + absf(sin(canvas.flicker * 4.0)) * 0.18
			canvas.draw_rect(Rect2(374, 124, 152, 102), Color(1.0, 0.85, 0.28, bulb_alpha))
			_draw_light_cone(Vector2(450, 116), Vector2(0, 128), VisualStyle.AMBER, 0.10 + bulb_alpha * 0.22)
			_draw_rain_streaks(18, 92.0, VisualStyle.CYAN, 0.18)
			for i in range(8):
				var x := int(fmod(canvas.flicker * 90.0 + float(i * 113), float(VisualStyle.ENVIRONMENT_BOARD_SIZE.x)))
				canvas.draw_rect(Rect2(x, 282 + i % 3 * 12, 34, 2), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.28))
			_draw_puddle_ripples(SCENE_PUDDLES_BACK_ALLEY, VisualStyle.CYAN)
			_draw_sparkles(SCENE_SPARKLES_BACK_ALLEY, VisualStyle.ORANGE, 0.30)
		"motel":
			_draw_sign_pulse(Rect2(62, 72, 202, 116), VisualStyle.PINK, 0.16, 5.0)
			for i in range(10):
				var y := 126 + i * 6
				canvas.draw_rect(Rect2(684, y, 106, 2), Color(VisualStyle.SOFT.r, VisualStyle.SOFT.g, VisualStyle.SOFT.b, 0.12 + fmod(canvas.flicker + i, 1.0) * 0.18))
			canvas.draw_rect(Rect2(82, 118, 150, 8), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.22 + abs(sin(canvas.flicker * 5.0)) * 0.18))
			_draw_scan_bands(680, 790, 126, 188, VisualStyle.SOFT, 0.16, 8.0)
			_draw_sparkles(SCENE_SPARKLES_MOTEL, VisualStyle.CYAN, 0.16)
		"motel_room":
			_draw_sign_pulse(Rect2(72, 74, 220, 120), VisualStyle.PINK, 0.14, 4.8)
			_draw_scan_bands(670, 744, 108, 158, VisualStyle.SOFT, 0.14, 6.0)
			canvas.draw_rect(Rect2(372, 130, 242, 6), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.18 + abs(sin(canvas.flicker * 3.0)) * 0.15))
		"house":
			_draw_sign_pulse(Rect2(648, 88, 136, 110), VisualStyle.YELLOW, 0.08, 2.8)
			_draw_smoke_bands(342, 536, 112, VisualStyle.AMBER, 0.024)
			canvas.draw_rect(Rect2(350, 116, 188, 7), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.12 + abs(sin(canvas.flicker * 2.1)) * 0.10))
		"pawn_shop":
			_draw_sign_pulse(Rect2(292, 42, 320, 68), VisualStyle.YELLOW, 0.13, 4.0)
			_draw_scan_bands(332, 570, 98, 218, VisualStyle.SOFT, 0.12, 3.6)
			canvas.draw_rect(Rect2(410, 148, 72, 14), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.20 + abs(sin(canvas.flicker * 3.4)) * 0.16))
			_draw_smoke_bands(66, 826, 86, VisualStyle.CYAN, 0.018)
			_draw_sparkles(SCENE_SPARKLES_PAWN_SHOP, VisualStyle.YELLOW, 0.18)
		"bar":
			if canvas.bar_interior != null and canvas.bar_interior.visible:
				return
			_draw_sign_pulse(Rect2(616, 52, 122, 40), VisualStyle.PINK, 0.22, 4.0)
			_draw_sign_pulse(Rect2(596, 102, 172, 34), VisualStyle.CYAN, 0.17, 5.4)
			canvas.draw_circle(Vector2(642 + sin(canvas.flicker * 1.5) * 7.0, 222), 5, VisualStyle.WHITE)
			canvas.draw_circle(Vector2(756 + cos(canvas.flicker * 1.7) * 5.0, 232), 4, VisualStyle.WHITE)
			_draw_smoke_bands(96, 520, 72, VisualStyle.CYAN, 0.035)
			_draw_sparkles(SCENE_SPARKLES_BAR, VisualStyle.YELLOW, 0.20)
		"jazz_club":
			_draw_sign_pulse(Rect2(116, 38, 302, 54), VisualStyle.AMBER, 0.16, 3.6)
			_draw_sign_pulse(Rect2(696, 146, 124, 34), VisualStyle.PINK, 0.20, 4.8)
			_draw_smoke_bands(58, 826, 76, VisualStyle.AMBER, 0.045)
			_draw_smoke_bands(140, 760, 132, VisualStyle.CYAN, 0.026)
			_draw_sparkles(SCENE_SPARKLES_JAZZ_CLUB, VisualStyle.YELLOW, 0.18)
		"kitty_cat_lounge":
			_draw_sign_pulse(Rect2(116, 46, 404, 48), VisualStyle.PINK, 0.18, 3.8)
			_draw_smoke_bands(70, 820, 92, VisualStyle.PINK, 0.044)
			_draw_smoke_bands(120, 760, 138, VisualStyle.CYAN, 0.026)
			for x in [122, 292, 464, 622, 762]:
				canvas.draw_rect(Rect2(x, 302 + int(sin(canvas.flicker * 2.0 + x) * 2.0), 16, 4), Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.30))
			_draw_sparkles(SCENE_SPARKLES_KITTY_CAT, VisualStyle.YELLOW, 0.20)
		"delta_queen":
			_draw_sign_pulse(Rect2(254, 46, 372, 52), VisualStyle.YELLOW, 0.14, 3.5)
			for i in range(7):
				var y := 354 + i * 10 + int(sin(canvas.flicker * 1.7 + i) * 4.0)
				canvas.draw_line(Vector2(0, y), Vector2(900, y + 9), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.10), 2)
			var dock_x := int(fmod(canvas.flicker * 28.0, 960.0)) - 60
			canvas.draw_rect(Rect2(dock_x, 108, 52, 8), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.32))
			canvas.draw_rect(Rect2(dock_x + 8, 116, 6, 42), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.22))
			_draw_sparkles(SCENE_SPARKLES_DELTA_QUEEN, VisualStyle.CYAN, 0.16)
		"beach":
			for i in range(8):
				var y := 92 + i * 13 + int(sin(canvas.flicker * 1.6 + i) * 4.0)
				canvas.draw_line(Vector2(0, y), Vector2(900, y - 8), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.12), 2)
			var boat_x := int(fmod(canvas.flicker * 16.0, 980.0)) - 80
			canvas.draw_rect(Rect2(boat_x, 72, 64, 9), Color(VisualStyle.AMBER.r, VisualStyle.AMBER.g, VisualStyle.AMBER.b, 0.26))
			canvas.draw_rect(Rect2(boat_x + 16, 56, 28, 16), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.20))
			_draw_sign_pulse(Rect2(650, 66, 132, 44), VisualStyle.YELLOW, 0.12, 4.2)
			_draw_sparkles(SCENE_SPARKLES_DELTA_QUEEN, VisualStyle.YELLOW, 0.12)
		"gas_station_casino":
			var sweep := 724 + int(abs(sin(canvas.flicker * 1.8)) * 72.0)
			var hot := sin(canvas.flicker * 1.8) > 0.25
			var laser_color := VisualStyle.PINK if hot else VisualStyle.CYAN
			_draw_camera_sweep(Vector2(739, 94), Vector2(sweep, 190), laser_color, 0.42)
			canvas.draw_rect(Rect2(sweep - 10, 190, 20, 5), Color(laser_color.r, laser_color.g, laser_color.b, 0.36))
			_draw_headlights()
			_draw_scan_bands(0, 900, 42, 76, VisualStyle.SOFT, 0.08, 2.4)
		"small_underground_casino":
			for i in range(6):
				var x := int(fmod(canvas.flicker * 16.0 + float(i * 160), 1040.0)) - 120
				canvas.draw_rect(Rect2(x, 116 + i * 18, 260, 16), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.045))
			_draw_smoke_bands(24, 840, 92, VisualStyle.PINK, 0.05)
			_draw_string_lights()
			_draw_sparkles(SCENE_SPARKLES_UNDERGROUND, VisualStyle.TEAL, 0.16)
		"grand_casino", "grand_casino_high_limit":
			var low_detail := canvas._grand_casino_web_low_detail()
			var light_count := 3 if low_detail else 5
			for i in range(light_count):
				var x := 300 + i * 150 if low_detail else 250 + i * 100
				canvas.draw_rect(Rect2(x, 124, 52, 8), Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.12 + abs(sin(canvas.flicker * 3.2 + i)) * (0.12 if low_detail else 0.20)))
			_draw_sign_pulse(Rect2(336, 58, 226, 54), VisualStyle.YELLOW, 0.14, 3.8)
			if not low_detail:
				_draw_sparkles(SCENE_SPARKLES_GRAND_CASINO, VisualStyle.YELLOW, 0.18)
		"grand_casino_cage":
			_draw_sign_pulse(Rect2(338, 40, 224, 48), VisualStyle.YELLOW, 0.12, 3.4)
			var terminal_scan := 138 + int(abs(sin(canvas.flicker * 1.6)) * 38.0)
			canvas.draw_rect(Rect2(682, terminal_scan, 76, 3), Color(VisualStyle.CYAN.r, VisualStyle.CYAN.g, VisualStyle.CYAN.b, 0.30))
			for bar_x in range(294, 620, 30):
				canvas.draw_rect(Rect2(bar_x, 124, 3, 112), Color(VisualStyle.SOFT.r, VisualStyle.SOFT.g, VisualStyle.SOFT.b, 0.12 + abs(sin(canvas.flicker * 1.8 + bar_x)) * 0.08))


func _draw_floor_sheen() -> void:
	var sheen_count := 3 if canvas._grand_casino_web_low_detail() else 7
	for i in range(sheen_count):
		var x := int(fmod(canvas.flicker * (18.0 + float(i) * 2.5) + float(i * 137), 1040.0)) - 90
		var y := 274 + (i % 4) * 14
		var color := canvas._cycle_color(i * 31)
		canvas.draw_rect(Rect2(x, y, 72 - i * 4, 2), Color(color.r, color.g, color.b, 0.08))


func _draw_sign_pulse(rect: Rect2, color: Color, base_alpha: float, speed: float) -> void:
	var alpha := base_alpha + absf(sin(canvas.flicker * speed + rect.position.x * 0.01)) * base_alpha
	canvas.draw_rect(rect.grow(4.0), Color(color.r, color.g, color.b, alpha * 0.18))
	canvas.draw_rect(Rect2(rect.position + Vector2(4, rect.size.y - 6), Vector2(rect.size.x - 8, 3)), Color(color.r, color.g, color.b, alpha))


func _draw_scan_bands(x0: int, x1: int, y0: int, y1: int, color: Color, alpha: float, speed: float) -> void:
	var height := maxi(1, y1 - y0)
	var band_y := y0 + int(fmod(canvas.flicker * speed * 20.0, float(height)))
	canvas.draw_rect(Rect2(x0, band_y, x1 - x0, 2), Color(color.r, color.g, color.b, alpha))
	canvas.draw_rect(Rect2(x0, y0 + int(fmod(float(band_y - y0 + 19), float(height))), x1 - x0, 1), Color(color.r, color.g, color.b, alpha * 0.55))


func _draw_sparkles(points: Array, color: Color, alpha: float) -> void:
	for i in range(points.size()):
		var p: Vector2 = points[i]
		var pulse := alpha + absf(sin(canvas.flicker * 4.2 + float(i) * 1.7)) * alpha
		canvas.draw_rect(Rect2(p + Vector2(-1, -4), Vector2(2, 8)), Color(color.r, color.g, color.b, pulse))
		canvas.draw_rect(Rect2(p + Vector2(-4, -1), Vector2(8, 2)), Color(color.r, color.g, color.b, pulse))


func _draw_light_cone(origin: Vector2, fall: Vector2, color: Color, alpha: float) -> void:
	var top := origin + Vector2(-38, 0)
	var bottom_left := origin + Vector2(-118, fall.y)
	var bottom_right := origin + Vector2(118, fall.y)
	canvas.draw_polygon([top, origin + Vector2(38, 0), bottom_right, bottom_left], [Color(color.r, color.g, color.b, alpha)])


func _draw_rain_streaks(count: int, speed: float, color: Color, alpha: float) -> void:
	for i in range(count):
		var x := int(fmod(canvas.flicker * speed + float(i * 53), 960.0)) - 40
		var y := int(fmod(canvas.flicker * (speed * 1.7) + float(i * 71), 360.0)) - 20
		canvas.draw_line(Vector2(x, y), Vector2(x - 16, y + 48), Color(color.r, color.g, color.b, alpha), 1)


func _draw_puddle_ripples(points: Array, color: Color) -> void:
	for i in range(points.size()):
		var p: Vector2 = points[i]
		var phase := absf(sin(canvas.flicker * 2.8 + float(i)))
		var w := 18.0 + phase * 34.0
		canvas.draw_rect(Rect2(p + Vector2(-w * 0.5, 0), Vector2(w, 2)), Color(color.r, color.g, color.b, 0.16 * (1.0 - phase * 0.35)))


func _draw_smoke_bands(x0: int, x1: int, y: int, color: Color, alpha: float) -> void:
	for i in range(5):
		var x := int(fmod(canvas.flicker * (10.0 + i * 2.0) + float(i * 150), float(x1 - x0 + 220))) + x0 - 110
		var yy := y + i * 18 + int(sin(canvas.flicker * 1.4 + float(i)) * 5.0)
		canvas.draw_rect(Rect2(x, yy, 180 - i * 16, 10), Color(color.r, color.g, color.b, alpha))


func _draw_camera_sweep(origin: Vector2, target: Vector2, color: Color, alpha: float) -> void:
	canvas.draw_line(origin, target, Color(color.r, color.g, color.b, alpha), 3)
	canvas.draw_line(origin + Vector2(-8, 0), target + Vector2(-18, 8), Color(color.r, color.g, color.b, alpha * 0.30), 1)
	canvas.draw_line(origin + Vector2(8, 0), target + Vector2(18, 8), Color(color.r, color.g, color.b, alpha * 0.30), 1)


func _draw_headlights() -> void:
	var x := int(fmod(canvas.flicker * 150.0, 980.0)) - 80
	canvas.draw_rect(Rect2(x, 150, 58, 3), Color(VisualStyle.YELLOW.r, VisualStyle.YELLOW.g, VisualStyle.YELLOW.b, 0.34))
	canvas.draw_rect(Rect2(x + 24, 166, 86, 2), Color(VisualStyle.PINK.r, VisualStyle.PINK.g, VisualStyle.PINK.b, 0.20))


func _draw_string_lights() -> void:
	for i in range(10):
		var x := 58 + i * 74
		var alpha := 0.16 + absf(sin(canvas.flicker * 3.2 + float(i) * 0.8)) * 0.24
		var color := canvas._cycle_color(x)
		canvas.draw_rect(Rect2(x + 39, 55, 8, 8), Color(color.r, color.g, color.b, alpha))


func _floor_reflections() -> void:
	var reflection_y := float(VisualStyle.ENVIRONMENT_BOARD_SIZE.y) - 52.0
	var glint_y := float(VisualStyle.ENVIRONMENT_BOARD_SIZE.y) - 38.0
	var low_detail := canvas._grand_casino_web_low_detail()
	var step := 108 if low_detail else 54
	for x in range(24, 880, step):
		var color := canvas._cycle_color(x)
		canvas.draw_rect(Rect2(x, reflection_y + int(sin(canvas.flicker * 2.0 + x) * 4.0), 38, 4), Color(color.r, color.g, color.b, 0.35))
		if not low_detail:
			canvas.draw_rect(Rect2(x + 8, glint_y, 68, 2), Color(color.r, color.g, color.b, 0.18))
