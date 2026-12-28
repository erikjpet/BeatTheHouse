extends RefCounted

const CarryRules := preload("res://scripts/core/run/player/carry_rules.gd")
const ItemGain := preload("res://scripts/core/items/item_gain.gd")


static func grant(run: RunState, item: Variant, reason: String) -> Dictionary:
	var allowed := CarryRules.can_take(run, item, reason)
	if not allowed.ok:
		return allowed
	var id := RunState._inventory_item_id(item)
	if id.is_empty():
		return {"ok": false, "message": "That item is unavailable."}
	# Keepsakes use the ordinary run id for activation and sale. Rolled
	# collectibles retain their individual identity and resolved attributes.
	var entry: Variant = item
	if item is Dictionary and item.get("meta_collection", {}).get("item_class") == CollectionItemResolver.ITEM_CLASS_KEEPSAKE:
		entry = id
	if run.inventory.has(entry):
		return allowed
	run.inventory.append(entry.duplicate(true) if entry is Dictionary else entry)
	run.invalidate_inventory_effect_cache()
	ItemGain.apply(run, item, reason)
	return allowed
