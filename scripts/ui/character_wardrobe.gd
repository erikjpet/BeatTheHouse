extends RefCounted

# Use the stable roster identity everywhere it appears. A table can change the
# person's glance, pose or tell without changing their clothes or drawing RNG.
enum Cut {
	SHADOW, CLOAK, DEALER, SUIT, VEST, SHAWL, DOUBLE_BREASTED,
	APRON, CLERK, PATROL, BOMBER, HOODIE, KNIT, LEATHER, FLANNEL,
}

const ROSTER := {
	"crew_rook": Cut.BOMBER, "crew_velvet": Cut.SHAWL, "crew_knuckles": Cut.LEATHER,
	"crew_switch": Cut.HOODIE, "crew_mags": Cut.KNIT, "crew_bishop": Cut.SUIT,
	"crew_lucky": Cut.VEST,
	"vic_street_lender": Cut.DOUBLE_BREASTED, "nico_motel_friend": Cut.FLANNEL,
	"gabe_brother_in_law": Cut.KNIT, "sal_pawn_broker": Cut.VEST,
	"mara_late_shift_clerk": Cut.CLERK, "june_chatty_clerk": Cut.APRON,
	"dorian_room_host": Cut.SHAWL, "linda_cage_host": Cut.VEST,
	"rourke_pit_boss": Cut.DOUBLE_BREASTED, "niles_suspicious_patron": Cut.SUIT,
	"trio_elle_sax": Cut.SHAWL, "trio_mo_bass": Cut.VEST, "trio_finch_keys": Cut.DEALER,
	"vivian_velvet_regular": Cut.SHAWL, "celeste_after_hours_host": Cut.SUIT,
	"dave_bus_regular": Cut.FLANNEL, "cass_rival_counter": Cut.SUIT,
	"elliot_counter_runner": Cut.BOMBER, "silas_snitch": Cut.LEATHER,
	"ava_casino_host": Cut.SHAWL, "sweep_officer": Cut.PATROL,
	"marrow_collector": Cut.DOUBLE_BREASTED, "tess_rookie_floor": Cut.CLERK,
	"omar_shift_dealer": Cut.DEALER, "mina_blackjack_counter": Cut.KNIT,
	"remy_roulette_regular": Cut.VEST, "ines_off_duty_dealer": Cut.SUIT,
	"leo_video_poker_neighbor": Cut.HOODIE, "buck_tipsy_braggart": Cut.LEATHER,
	"jo_pull_tab_local": Cut.FLANNEL, "nadia_floor_staff": Cut.DOUBLE_BREASTED,
	"ada_corner_merchant": Cut.APRON, "malik_night_merchant": Cut.CLERK,
	"priya_travel_merchant": Cut.SHAWL, "pal_tutorial_guide": Cut.BOMBER,
	"vivienne_grand_host": Cut.SHAWL, "tomas_market_merchant": Cut.APRON,
	"vince_ticket_scalper": Cut.HOODIE, "par": Cut.CLOAK,
}

const INK := Color("#0b0b16")
const LINEN := Color("#fff1d5")
const BRASS := Color("#ecb65e")
const VELVET := Color("#9c2842")
const LININGS := [
	Color("#70d9cb"), Color("#ef847f"), Color("#deb469"),
	Color("#adb1fb"), Color("#a5cc81"), Color("#e394cc"),
]


# CharacterRoster snapshots carry character_id, while e.g. the ticket vendor
# passes the original definition. Table guests have a name and no roster ID.
static func identity(member: Dictionary, speaker: Dictionary) -> String:
	var key := str(member.get("character_id", member.get("id", speaker.get("character_id", ""))))
	return key if not key.is_empty() else str(speaker.get("name", ""))


static func resolve(style: Dictionary) -> Cut:
	if style.get("faceless", false):
		return Cut.SHADOW
	var key := str(style.get("identity", style.get("name", "")))
	if style.get("silhouette", "") == "cloak":
		return Cut.CLOAK
	if ROSTER.has(key):
		return ROSTER[key]
	var role := str(style.get("role", ""))
	var shape := str(style.get("silhouette", ""))
	var seat := str(style.get("seat_style", ""))
	match role:
		"dealer", "stickperson":
			match style.get("uniform_accent", ""):
				"bar towel": return Cut.APRON
				"black vest": return Cut.VEST
			return Cut.DEALER
		"pit_boss", "lender":
			return Cut.DOUBLE_BREASTED
		"player", "guide":
			return Cut.BOMBER
		"bouncer":
			return Cut.PATROL
		"host":
			return Cut.SHAWL
		"attendant":
			return Cut.VEST
		"pool":
			match key:
				"Dot": return Cut.SHAWL
				"Mae": return Cut.KNIT
			return Cut.FLANNEL
	if style.get("formal", false):
		match seat:
			"vest": return Cut.VEST
			"jacket": return Cut.SUIT
		return Cut.SHAWL
	# Scenario cast uses actor IDs, since the animation role can change with
	# the sequence. Match jobs before falling back to generic uniforms.
	match key:
		"actor_bartender", "actor_bartender_zone_kept", "beach_stall_vendor", "Bartender", "Luke":
			return Cut.APRON
		"actor_band_leader", "actor_best_man", "actor_gala_host", "actor_whale_host", "motel_best_person":
			return Cut.DEALER
		"actor_club_manager", "actor_pit_manager", "actor_creditor", "actor_lead_auditor", "Rourke":
			return Cut.DOUBLE_BREASTED
		"actor_stage_hand", "actor_engineer", "actor_engine_mate", "gas_crew_foreman", "actor_left_brawler":
			return Cut.FLANNEL
		"actor_right_brawler", "actor_raid_lookout", "plainclothes_officer", "silas", "marco":
			return Cut.LEATHER
		"dot": return Cut.SHAWL
		"sal": return Cut.VEST
		"vince", "alley_merchant": return Cut.HOODIE
		"lena": return Cut.SUIT
		"june": return Cut.KNIT
	if key.ends_with("_guard") or key.ends_with("_officer") or role in ["guard", "security"]:
		return Cut.PATROL
	if key.ends_with("_clerk"):
		return Cut.CLERK
	if key.ends_with("_driver") or key.ends_with("_runner"):
		return Cut.BOMBER
	if key.ends_with("_host") or shape == "suit":
		return Cut.SUIT
	if shape == "vest" or seat == "vest":
		return Cut.VEST
	if seat == "jacket":
		return Cut.LEATHER if shape == "cap" else Cut.SUIT
	match shape:
		"hoodie": return Cut.HOODIE
		"cap": return Cut.BOMBER
		"glasses": return Cut.KNIT
		"rings": return Cut.SHAWL
		"jacket": return Cut.LEATHER
	match role:
		"staff", "work", "clerk": return Cut.CLERK
		"shopkeeper", "bartender": return Cut.APRON
		"musician": return Cut.VEST
	return Cut.FLANNEL if absi(key.hash()) % 2 == 0 else Cut.LEATHER


# The same local coordinates are used by every size of figure. The origin
# here is the collar. The 38 x 48 cloth panel ends just above the waist.
static func draw(surface, style: Dictionary, foot: Vector2, unit: float, jacket: Color, accent: Color, cut: Cut) -> void:
	var p := foot - Vector2(0, 54) * unit
	var key := str(style.get("identity", style.get("name", "")))
	var trim: Color = accent if ROSTER.has(key) else LININGS[absi(key.to_lower().hash()) % LININGS.size()]
	var back := bool(style.get("facing_away", false))
	var uniform := str(style.get("uniform_accent", ""))
	# The caller may reuse its style dictionary for the next seat.
	if surface is PaintLayers and cut != Cut.SHADOW:
		surface.still_at(&"jacket", p, [unit, cut, jacket, accent, trim, back, uniform],
			_draw_jacket.bind(surface, Vector2.ZERO, unit, cut, jacket, accent, trim, back, uniform))
	else:
		_draw_jacket(surface, p, unit, cut, jacket, accent, trim, back, uniform)


static func _draw_jacket(surface, p: Vector2, unit: float, cut: Cut, jacket: Color,
		accent: Color, trim: Color, back: bool, uniform: String) -> void:
	_rect(surface, p, unit, -23, 0, 46, 52, INK)
	_rect(surface, p, unit, -19, 3, 38, 45, jacket)
	if cut == Cut.SHADOW:
		return
	var seam := jacket.lerp(trim, 0.32)
	var shade := jacket.darkened(0.42)
	_rect(surface, p, unit, -19, 0, 38, 5, seam)
	_rect(surface, p, unit, -19, 43, 38, 5, shade)
	if back:
		_rect(surface, p, unit, -13, 0, 26, 6, shade)
		_rect(surface, p, unit, -19, 10, 38, 2, seam)
		if cut == Cut.BOMBER:
			_rect(surface, p, unit, -19, 44, 38, 2, accent)
			_diamond(surface, p + Vector2(0, 23) * unit, unit, accent)
		return
	match cut:
		Cut.DEALER, Cut.SUIT, Cut.VEST, Cut.DOUBLE_BREASTED, Cut.SHAWL:
			_formal(surface, p, unit, cut, jacket, accent, trim, uniform)
		Cut.APRON, Cut.CLERK, Cut.PATROL:
			_uniform(surface, p, unit, cut, jacket, accent)
		_:
			_casual(surface, p, unit, cut, jacket, accent, trim)


static func draw_sleeve(surface, shoulder: Vector2, hand: Vector2, side: float, scale_value: float,
		sleeve: Color, cuff_color: Color) -> void:
	var elbow := shoulder.lerp(hand, 0.52) + Vector2(side * 5, 5) * scale_value
	var cuff := elbow.lerp(hand, 0.76)
	for i in range(2):
		var width := (12.0 if i == 0 else 8.0) * scale_value
		var fabric := Color("#080917") if i == 0 else sleeve.lightened(0.09)
		surface.draw_line(shoulder, elbow, fabric, width)
		surface.draw_circle(elbow, width * 0.5, fabric)
		surface.draw_line(elbow, cuff, fabric, width)
	surface.draw_line(cuff, hand, cuff_color, scale_value * 7.0)


static func sleeve_color(cut: Cut, jacket: Color) -> Color:
	return LINEN.darkened(0.16) if cut in [Cut.VEST, Cut.APRON] else jacket


static func cuff_color(cut: Cut, jacket: Color, uniform: String) -> Color:
	if cut == Cut.SHADOW:
		return jacket
	if uniform == "pink cuffs":
		return Color("#ff75aa")
	if cut in [Cut.SUIT, Cut.DOUBLE_BREASTED, Cut.DEALER, Cut.CLERK]:
		return LINEN
	return jacket.lightened(0.25)


static func _formal(s, p: Vector2, u: float, cut: Cut, fabric: Color, accent: Color, trim: Color, uniform: String) -> void:
	var bib := 30.0 if cut == Cut.VEST else 24.0
	var shirt := LINEN if cut != Cut.SHAWL else fabric.darkened(0.54)
	s.draw_polygon([p + Vector2(-12, 0) * u, p + Vector2(12, 0) * u, p + Vector2(0, bib) * u], [shirt])
	var lapel := fabric.lerp(trim, 0.44 if cut == Cut.SHAWL else 0.24)
	for side in [-1, 1]:
		if cut == Cut.VEST:
			_rect(s, p, u, 16 * side - 3, 0, 6, 9, LINEN)
		else:
			s.draw_polygon([p + Vector2(17 * side, 1) * u, p + Vector2(10 * side, 0) * u,
				p + Vector2(0, bib + 2) * u, p + Vector2(14 * side, 12) * u], [lapel])
	if cut == Cut.SHAWL:
		s.draw_line(p + Vector2(-8, 0) * u, p + Vector2(0, 12) * u, BRASS, u)
		s.draw_line(p + Vector2(8, 0) * u, p + Vector2(0, 12) * u, BRASS, u)
		_diamond(s, p + Vector2(0, 13) * u, u, accent)
	elif (cut == Cut.DEALER and uniform != "cyan tie") or uniform == "black vest":
		for side in [-1, 1]:
			s.draw_polygon([p + Vector2(0, 5) * u, p + Vector2(7 * side, 1) * u,
				p + Vector2(7 * side, 9) * u], [VELVET])
		_rect(s, p, u, -2, 3, 4, 4, BRASS if uniform == "house_gold" else INK)
	elif cut != Cut.VEST:
		var silk := Color("#4adbed") if uniform == "cyan tie" else VELVET if cut == Cut.DOUBLE_BREASTED else trim
		_rect(s, p, u, -3, 0, 6, 5, silk.darkened(0.25))
		_rect(s, p, u, -2, 5, 4, 14, silk)
	var offset := 6 if cut == Cut.DOUBLE_BREASTED else 0
	for y in [30, 37, 44]:
		_rect(s, p, u, offset - 1, y, 2, 2, BRASS)
		if offset != 0:
			_rect(s, p, u, -offset - 1, y, 2, 2, BRASS)
	_rect(s, p, u, 8, 21, 9, 3, accent)
	if uniform == "gold pin":
		_diamond(s, p + Vector2(-11, 12) * u, u, BRASS)


static func _uniform(s, p: Vector2, u: float, cut: Cut, fabric: Color, accent: Color) -> void:
	var dark := fabric.darkened(0.44)
	if cut == Cut.APRON:
		_rect(s, p, u, -19, 1, 38, 26, LINEN)
		for x in [-12, 8]:
			_rect(s, p, u, x, 0, 4, 15, fabric)
		_rect(s, p, u, -14, 12, 28, 16, fabric)
		_rect(s, p, u, -19, 26, 38, 4, accent)
		_rect(s, p, u, -11, 34, 22, 8, dark)
		_rect(s, p, u, -11, 32, 22, 2, fabric.lightened(0.24))
		return
	_rect(s, p, u, -1, 0, 2, 43, dark)
	for side in [-1, 1]:
		s.draw_polygon([p, p + Vector2(11 * side, 0) * u, p + Vector2(6 * side, 10) * u], [LINEN])
		_rect(s, p, u, 11 * side - 5, 18, 10, 9, dark)
		_rect(s, p, u, 11 * side - 5, 17, 10, 3, fabric.lightened(0.24))
	if cut == Cut.PATROL:
		for x in [-19, 10]:
			_rect(s, p, u, x, 2, 9, 4, accent)
		_diamond(s, p + Vector2(10, 16) * u, u, BRASS)
		_rect(s, p, u, -19, 37, 38, 6, INK)
		_rect(s, p, u, -4, 38, 8, 4, BRASS)
	else:
		_rect(s, p, u, -19, 30, 38, 4, accent)
		_rect(s, p, u, 5, 13, 12, 6, LINEN)
		_rect(s, p, u, 7, 15, 8, 2, dark)


static func _casual(s, p: Vector2, u: float, cut: Cut, fabric: Color, accent: Color, trim: Color) -> void:
	var dark := fabric.darkened(0.42)
	var thread := fabric.lerp(trim, 0.46)
	match cut:
		Cut.HOODIE:
			for side in [-1, 1]:
				s.draw_polygon([p, p + Vector2(16 * side, -4) * u, p + Vector2(19 * side, 4) * u,
					p + Vector2(7 * side, 13) * u], [thread])
				_rect(s, p, u, side * 6 - 1, 8, 2, 12, LINEN)
			_rect(s, p, u, -13, 29, 26, 10, dark)
			_rect(s, p, u, -9, 26, 18, 3, accent)
		Cut.KNIT:
			for offset in [12, 28]:
				_rect(s, p, u, -19, offset, 38, 5, thread)
				_rect(s, p, u, -19, offset + 6, 38, 2, accent)
			_rect(s, p, u, -12, 0, 24, 7, dark)
		Cut.FLANNEL:
			for x in [-13, 8]:
				_rect(s, p, u, x, 0, 5, 43, dark)
			for y in [10, 25, 40]:
				_rect(s, p, u, -19, y, 38, 4, thread)
			_rect(s, p, u, -5, 0, 10, 43, LINEN.darkened(0.16))
			_rect(s, p, u, 7, 14, 9, 3, accent)
		Cut.LEATHER:
			s.draw_polygon([p - Vector2(12, 0) * u, p + Vector2(13, 0) * u,
				p + Vector2(-7, 24) * u], [dark])
			s.draw_line(p + Vector2(14, 0) * u, p + Vector2(-7, 25) * u, BRASS, 2 * u)
			_rect(s, p, u, -8, 24, 2, 19, BRASS)
			_rect(s, p, u, 6, 21, 11, 3, accent)
		Cut.BOMBER:
			_rect(s, p, u, -12, 0, 24, 6, dark)
			_rect(s, p, u, -1, 0, 2, 43, LINEN)
			_rect(s, p, u, -19, 44, 38, 2, accent)
			_diamond(s, p + Vector2(10, 16) * u, u, accent)
			for side in [-1, 1]:
				s.draw_line(p + Vector2(8 * side, 30) * u, p + Vector2(15 * side, 37) * u, thread, 3 * u)


static func _rect(s, p: Vector2, u: float, x: float, y: float, w: float, h: float, ink: Color) -> void:
	s.draw_rect(Rect2(p + Vector2(x, y) * u, Vector2(w, h) * u), ink)


static func _diamond(s, p: Vector2, u: float, ink: Color) -> void:
	var x := Vector2(4, 0) * u
	var y := Vector2(0, 5) * u
	s.draw_polygon([p - x, p - y, p + x, p + y], [ink])
	_rect(s, p, u, -1, -2, 2, 3, LINEN)
