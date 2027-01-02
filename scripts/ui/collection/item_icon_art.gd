extends RefCounted

const ASSET_PATH_CACHE_LIMIT := 256
const ITEM_DIR := "res://assets/art/items/"
const ALTERNATE_DIR := ITEM_DIR + "alternate/"
const DEDICATED_ICONS := {
	"pickled_olive_jar": true, "lucky_bar_napkin": true, "false_bottom_cup": true,
	"pile_of_pull_tabs": true, "pile_of_scratch_tickets": true,
}

static var enabled := false
static var _alternate_paths: Dictionary = {}
static var _asset_path_cache: Dictionary = {}


static func asset_path_for_icon(icon_key: String) -> String:
	var clean_key := icon_key.strip_edges()
	if clean_key.is_empty():
		return ""
	if _asset_path_cache.has(clean_key):
		return str(_asset_path_cache.get(clean_key, ""))
	var candidate := ITEM_DIR + clean_key + ".png"
	var resolved := candidate if ResourceLoader.exists(candidate) else ""
	if _asset_path_cache.size() >= ASSET_PATH_CACHE_LIMIT:
		_asset_path_cache.clear()
	_asset_path_cache[clean_key] = resolved
	return resolved


static func resource_exists(asset_path: String) -> bool:
	# Inventory rows have already checked their icon paths before loading art.
	if asset_path.begins_with(ITEM_DIR):
		var stem := asset_path.get_file().get_basename()
		if _asset_path_cache.get(stem) == asset_path or _alternate_paths.get(stem) == asset_path:
			return true
	return ResourceLoader.exists(asset_path)


static func texture(provider: Callable, asset_path: String) -> Texture2D:
	if asset_path.is_empty():
		return null
	if provider.is_valid():
		var provided: Variant = provider.call(asset_path)
		if provided is Texture2D:
			return provided
	return load(asset_path) as Texture2D


static func path(original: String, item_id: String = "") -> String:
	if not enabled or original.is_empty() or original.begins_with(ALTERNATE_DIR):
		return original
	var stem: String
	if DEDICATED_ICONS.has(item_id):
		stem = item_id
	elif original.begins_with(ITEM_DIR):
		stem = original.get_file().get_basename()
	else:
		return original
	if not _alternate_paths.has(stem):
		var candidate := ALTERNATE_DIR + stem + ".png"
		_alternate_paths[stem] = candidate if ResourceLoader.exists(candidate, "Texture2D") else ""
	var alternate: String = _alternate_paths[stem]
	return original if alternate.is_empty() else alternate
