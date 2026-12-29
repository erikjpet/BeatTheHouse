extends RefCounted

const State := preload("res://scripts/core/home/home_state.gd")
const NOT_YOURS := "This isn’t your place."
const BASE := ["home_console", "home_storage", "home_sleep", "home_tenure", "home_container"]
const PLACES := {
	"home_storage:place": Rect2(0.17, 0.80, 0.10, 0.12),
	"home_tenure:status": Rect2(0.84, 0.10, 0.08, 0.08),
	"home_sleep:bed": Rect2(0.40, 0.47, 0.19, 0.15),
	"home_console:tv": Rect2(0.07, 0.49, 0.14, 0.14),
	"meta_bags:all": Rect2(0.58, 0.78, 0.10, 0.10),
	"meta_trade_up:station": Rect2(0.72, 0.68, 0.10, 0.12),
	"home_coffee:pot": Rect2(0.82, 0.35, 0.06, 0.09),
	"home_tickets:wall": Rect2(0.25, 0.07, 0.16, 0.19),
	"home_trophies:wall": Rect2(0.59, 0.08, 0.12, 0.12),
	"travel:leave": Rect2(0.89, 0.80, 0.09, 0.14),
}


static func _entry(id: String, name: String, line: String, action: String, verb: String, prop: String, reason := "", state := {}) -> Dictionary:
	var kind := id.get_slice(":", 0)
	if id == "meta_bags:all": kind = "meta_bag"
	var enabled := reason.is_empty() and not action.is_empty()
	return {
		"object_id": id, "object_type": kind, "visual_type": kind, "visual_key": kind,
		"label": name, "short_description": line, "prop": prop, "icon_key": state.get("item_id", "service"),
		"presence": "fixture", "source_id": id.get_slice(":", 1), "interactive": true,
		"enabled": enabled, "disabled_reason": reason, "action_summary": verb if enabled else reason,
		"available_actions": [{"id": action, "label": verb}] if enabled else [],
		"confirm_action_id": action if enabled else "", "visual_state": state,
		"focus_rect": PLACES.get(id, Rect2()),
	}


static func list_for(home: Dictionary) -> Array:
	var between: bool = home.between
	var row: Dictionary = home.row
	var lock := "" if home.owned else NOT_YOURS
	var entries: Array = [_entry("travel:leave", "Front door", "Check your bag, then start a night or visit Sal." if between else "Leave the House and choose a destination on the city map.", "open_meta_map" if between else "open_map", "Leave", "door")]
	if row.get("tv", false):
		entries.append(_entry("home_console:tv", "TV", "Practice a game without risking anything.", "open_practice_console", "Play", "crt_console"))
	if row.get("bed", false):
		entries.append(_entry("home_sleep:bed", "Bed", "Look back on a night or sleep until morning.", "last_night" if between else "home_sleep", "Last night" if between else "Sleep", "bed"))
	if home.owned:
		var next: Dictionary = home.next
		var note := "You own this place." if next.is_empty() else "%s costs %d gold." % [next.display_name, next.price]
		entries.append(_entry("home_tenure:status", "Deed" if next.is_empty() else "Letter", note, "moving_letter", "Read", "paper_note"))
	else:
		var bill: Dictionary = home.rent
		entries.append(_entry("home_tenure:status", "Rent", home.bill, "home_tenure_action", bill.get("label", "Read"), "paper_note", "" if bill.get("enabled", false) else bill.get("disabled_reason", home.bill)))
	var storage_line := "Choose a bag and pack for the next night." if between else "Store items here or take them with you tonight."
	if not home.owned and not home.tutorial:
		storage_line = "Storage is locked."
	entries.append(_entry("home_storage:place", "Storage", storage_line, "open_home_storage", "Open", "crate", lock if not home.tutorial else "Carry a container first."))
	for i in home.containers.size():
		var bag: Dictionary = home.containers[i]
		var item := str(bag.get("item_id", "bag"))
		var entry := _entry("home_container:" + str(bag.id), item.capitalize(), "Choose what to carry.", "open_home_container", "Open", "satchel", lock if not home.tutorial else "", {"item_id": item, "index": i})
		entry.focus_rect = Rect2(0.32 + i * 0.08, 0.82, 0.07, 0.11)
		entries.append(entry)
	if home.tutorial:
		return entries
	var sealed := "Nothing sealed here."
	if home.bags.size() == 1: sealed = "1 sealed reward."
	elif home.bags.size() > 1: sealed = "%d sealed rewards." % home.bags.size()
	entries.append(_entry("meta_bags:all", "Coffee table" if row.get("bed", false) else "Sealed bags", sealed, "open_meta_bag", "Open", "paper_bag", lock if not lock.is_empty() or between else "Open at Home after the night.", {"count": home.bags.size()}))
	if row.get("trade_up", false):
		entries.append(_entry("meta_trade_up:station", "Trade-up bench", "Trade five matching items for one from the next tier.", "open_trade_up", "Trade", "workbench", lock if not lock.is_empty() or between else "Trade after the night."))
	if row.get("coffee", false):
		entries.append(_entry("home_coffee:pot", "Coffee maker", "One cup a day takes ten minutes and lowers Drunk by 10.", "make_coffee", "Pour", "coffee"))
	entries.append(_entry("home_tickets:wall", "Ticket wall", "Open Master binders to file matching scratch tickets by series and finish." if between else "Browse your scratch tickets.", "look_tickets", "Browse", "frame", lock))
	for i in int(row.get("display_slots", 0)):
		var spot := _entry("home_display:%d" % i, "Display", "Keep a favorite on show.", "show_item", "Choose" if between else "Look", "frame", lock, {"instance_id": home.shown.get(str(i), 0), "item_id": home.icons.get(str(i), "")})
		spot.focus_rect = Rect2(0.09 + 0.12 * i, 0.32, 0.055, 0.08)
		entries.append(spot)
	if row.get("trophy_wall", false):
		entries.append(_entry("home_trophies:wall", "Trophy wall", "See what you’ve earned.", "look_trophies", "Look", "frame", lock))
	return entries
