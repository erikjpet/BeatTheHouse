extends RefCounted

const Series := preload("res://scripts/core/scratch_pack_series.gd")
const Edition := preload("res://scripts/core/tickets/scratch_print_edition.gd")
const Exchange := preload("res://scripts/core/tickets/ticket_exchange.gd")
const START := "scratch_premium_market_start"
const APPRECIATION_START := "scratch_appreciation_start"
const DAILY_PREMIUM := 0.02
const PROFILES := {
	"set": Vector2(0.44, 80), "sealed": Vector2(0.28, 90),
	"pack": Vector2(0.40, 45), "bundle": Vector2(0.37, 65), "booster": Vector2(0.48, 75),
	"foil": Vector2(0.62, 55), "misprint": Vector2(0.55, 100),
	"ink": Vector2(0.19, 70), "copy": Vector2(0.16, 40), "lot": Vector2(0.12, 85),
}
const PREMIUMS := {"sealed":"Sealed premium", "pack":"Pack premium", "bundle":"Bundle premium",
	"booster":"Box premium", "foil":"Foil premium", "misprint":"Misprint premium",
	"ink/Blue":Edition.NORMAL, "ink/Copper":Edition.ALTERNATE, "ink/Ivory":Edition.FIRST, "ink/Original":Edition.ORIGINAL}
static var _sets_by_title := {}


static func set_of(title: String) -> String:
	if _sets_by_title.is_empty():
		for series: String in Series.SETS:
			for id: String in Series.titles(series): _sets_by_title[id] = series
	return _sets_by_title.get(title,"")


static func start(run: RunState) -> int:
	return int(run.narrative_flags.get(START,-1))


static func _target(run: RunState, key: String, period: int) -> float:
	if period == 0: return 0.0
	var cache: Dictionary = run.ticket_exchange_cache.get_or_add("premium_targets", {})
	var tape: Dictionary = cache.get_or_add(key,{})
	if not tape.has(period):
		var draw := ("%s/premium/%s/%d" % [run.seed_text,key,period]).sha256_text().left(8).hex_to_int()
		tape[period] = (draw % 2001 - 1000) / 1000.0
	return tape[period]


static func _demand(run: RunState, key: String, age: int, span: int) -> float:
	var period := age / span
	return lerpf(_target(run,key,period), _target(run,key,period+1), smoothstep(0.0,span,age % span))


static func level(run: RunState, key: String, minute: int) -> float:
	var opening := start(run)
	if opening < 0 or minute <= opening: return 1.0
	# Formats, editions and title histories reuse the same demand curves.
	# Keep at most a day's worth of quotes per curve, excluding unique items.
	if key.begins_with("copy/") or key.begins_with("lot/"):
		return _level_at(run, key, minute, opening)
	var clock := Vector4i(minute, opening, int(run.narrative_flags.get(Exchange.SLOW_START, -1)),
		int(run.narrative_flags.get(Exchange.INTRADAY_START, -1)))
	var curves: Dictionary = run.ticket_exchange_cache.get_or_add("premium_levels", {})
	var quotes: Dictionary = curves.get_or_add(key, {})
	if not quotes.has(clock):
		if quotes.size() >= EnvironmentHours.MINUTES_PER_DAY / Exchange.INDICATION:
			quotes.clear()
		quotes[clock] = _level_at(run, key, minute, opening)
	return quotes[clock]


static func _level_at(run: RunState, key: String, minute: int, opening: int) -> float:
	var age := (minute - opening) / Exchange.INDICATION * Exchange.INDICATION
	var profile: Vector2 = PROFILES[key.get_slice("/",0)]
	if Exchange.slow_at(run, minute):
		var handover := maxi(opening, int(run.narrative_flags[Exchange.SLOW_START]))
		var baseline := 1.0
		if handover > opening:
			baseline = _profile_level(run, key, handover-opening, profile)
		var slow_profile := Vector2(profile.x * 0.14, profile.y * 8)
		var intraday_start := int(run.narrative_flags.get(Exchange.INTRADAY_START, -1))
		if intraday_start >= 0 and minute >= intraday_start:
			var changeover := maxi(handover, intraday_start)
			if changeover > handover:
				baseline *= _profile_level(run, key, changeover - handover, slow_profile)
			var intraday_profile := Vector2(profile.x * 0.13, clampf(profile.y, 45, 90))
			return baseline * _profile_level(run, key, age - (changeover - opening), intraday_profile)
		return baseline * _profile_level(run, key, age - (handover - opening), slow_profile)
	return _profile_level(run, key, age, profile)


static func _profile_level(run: RunState, key: String, age: int, profile: Vector2) -> float:
	var span := int(profile.y)
	var pressure := 0.70 * _demand(run,key,age,span) + 0.30 * _demand(run,key+"/slow",age,span*3)
	return 1.0 + profile.x * pressure


static func run_premium(run: RunState, minute: int) -> float:
	var opening := int(run.narrative_flags.get(APPRECIATION_START,-1))
	if opening < 0 or minute <= opening: return 1.0
	var quoted_minutes := (minute-opening) / Exchange.INDICATION * Exchange.INDICATION
	return 1.0 + DAILY_PREMIUM * quoted_minutes / EnvironmentHours.MINUTES_PER_DAY


static func title_mark(run: RunState, title: String, raw: float, minute: int, include_run_premium := true, paper = null) -> int:
	var series := set_of(title)
	if not series.is_empty(): raw *= level(run,"set/"+series,minute)
	# The index also needs the rounded print inside a sealed wrapper.
	# Only apply appreciation once, to the entire wrapper at the end.
	if paper != null: paper[title] = maxi(1,roundi(raw))
	if include_run_premium: raw *= run_premium(run,minute)
	return maxi(1,roundi(raw))


static func ink_key(item: Dictionary) -> String:
	var ink := Edition.saved_name(Edition.of(item))
	return "ink/"+ink if PREMIUMS.has("ink/"+ink) else "ink/Original"


static func copy_key(item: Dictionary) -> String:
	return "copy/" + str(item.get("copy_id",item.get("id","%s/%s" % [item.get("type_id",""),item.get("serial",0)])))


static func lot_id(bag: Dictionary) -> String:
	var id := str(bag.get("market_lot",bag.get("vendor_key",bag.get("instance_id",""))))
	var split := id.rfind("/pack/")
	return id.left(split) if split >= 0 and id.substr(split+6).is_valid_int() else id


static func wrapper_multiplier(run: RunState, bag: Dictionary, minute: int) -> float:
	var format := str(bag.get("product",""))
	var opening := start(run)
	if opening < 0 or minute < opening: return 1.0
	# Old saves acquire the structural markup gradually after their first auction.
	var phase := 1.0 if opening == 0 else smoothstep(0.0,60.0,(minute-opening)/Exchange.INDICATION * Exchange.INDICATION)
	var format_markup := 0.09 if format == "booster" else (0.04 if format == "bundle" else 0.0)
	var gain := level(run,"sealed",minute) * level(run,"pack",minute) * level(run,ink_key(bag),minute)
	if format in ["bundle","booster"]: gain *= level(run,format,minute)
	var lot := lot_id(bag)
	if not lot.is_empty(): gain *= level(run,"lot/"+lot,minute)
	return gain * (1.0 + 0.06*phase) * (1.0 + format_markup*phase)


static func description(run: RunState, item: Dictionary, minute: int) -> String:
	var keys := PackedStringArray()
	var format := str(item.get("product",""))
	var series := str(item.get("series","")) if not format.is_empty() else set_of(str(item.get("type_id","")))
	if Series.SETS.has(series): keys.append("set/"+series)
	if format in ["pack","bundle","booster"]:
		keys.append_array(["sealed","pack","foil"])
		if format != "pack": keys.append(format)
		var lot := lot_id(item)
		if not lot.is_empty(): keys.append("lot/"+lot)
	elif item.get("foil",false): keys.append("foil")
	if item.get("misprint",false): keys.append("misprint")
	keys.append(ink_key(item))
	if item.has("serial"): keys.append(copy_key(item))
	var changes := PackedStringArray()
	changes.append("Run premium %+.1f%%" % (100.0*(run_premium(run,minute)-1.0)))
	for key in keys:
		var label := str(PREMIUMS.get(key,"Set demand"))
		if key.begins_with("copy/"): label = "Serial demand"
		if key.begins_with("lot/"): label = "Lot demand"
		changes.append("%s %+.0f%%" % [label,100.0*(level(run,key,minute)-1.0)])
	return " · ".join(changes)
