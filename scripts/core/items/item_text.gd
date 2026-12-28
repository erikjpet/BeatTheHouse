extends RefCounted

const Badges := preload("res://scripts/core/attribute_badges.gd")


static func describe(item: Dictionary, context: Dictionary = {}) -> Dictionary:
	var lines: Array = context.get("lines", item.get("effect_lines", []))
	var summary := str(context.get("summary", item.get("effect_summary", item.get("effect_description", ""))))
	if summary.is_empty():
		summary = ". ".join(lines)
	var badges: Array = context.get("badges", item.get("attribute_badges", []))
	if badges.is_empty():
		badges = Badges.for_item(item)
	return {
		"name": str(context.get("name", item.get("display_name", item.get("id", "Item")))).strip_edges(),
		"summary": summary,
		"lines": lines,
		"badges": badges,
	}
