extends RefCounted

# Turns a Decision into the four lines the player can read:
# hud (top bar), ball (reveal triangle), teller (Par), cookie.
# Pure: same Decision + tips -> same text.

const FIELDS := ["hud", "ball", "teller", "cookie"]
const FALLBACK_INTENT := "steady"


static func lines_for(decision: Dictionary, tips: Dictionary) -> Dictionary:
	var intents: Dictionary = tips.get("intents", {})
	var intent := str(decision.get("intent", ""))
	var params: Dictionary = decision.get("params", {})
	if not intents.has(intent) or _missing_param(intents.get(intent, {}), params):
		intent = FALLBACK_INTENT
	var entry: Dictionary = intents.get(intent, {})
	var steady: Dictionary = intents.get(FALLBACK_INTENT, {})
	var out := {"intent": intent}
	for field in FIELDS:
		var template := str(entry.get(field, steady.get(field, "")))
		out[field] = fill(template, params)
	return out


static func fill(template: String, params: Dictionary) -> String:
	var text := template
	for key in ["place", "person", "game", "item", "label"]:
		text = text.replace("{%s}" % key, str(params.get(key, "")))
	return text


# A template that needs a name we don't have would read "Travel to ." -> use steady.
static func _missing_param(entry: Dictionary, params: Dictionary) -> bool:
	var hud := str(entry.get("hud", ""))
	for key in ["place", "person", "game", "item", "label"]:
		if hud.contains("{%s}" % key) and str(params.get(key, "")).strip_edges().is_empty():
			return true
	return false
