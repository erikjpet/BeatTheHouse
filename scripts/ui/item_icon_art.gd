extends RefCounted

const ITEM_DIR := "res://assets/art/items/"
const ALTERNATE_DIR := ITEM_DIR + "alternate/"
# These items share art with a different item or a game cabinet in the original set.
const DEDICATED_ICONS := {
	"pickled_olive_jar": true, "lucky_bar_napkin": true, "false_bottom_cup": true,
	"pile_of_pull_tabs": true, "pile_of_scratch_tickets": true,
}

static var enabled := false
static var _alternate_paths: Dictionary = {}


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
