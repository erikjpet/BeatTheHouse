class_name ScenarioExtensionDispatch
extends RefCounted

const Layout := preload("res://scripts/core/scenarios/scenario_layout_resolver.gd")
const BASE_EXTENSION_ID := "semantic_v1"
const PACKAGE_EXTENSIONS := {
	"env06_7_shops_streets": "shops_streets",
	"env06_7_roadside_shelter": "roadside_shelter",
	"env06_7_bars_road": "bars_road",
	"env06_7_punchline_clubs": "punchline_clubs",
	"env06_7_queen_public": "queen_public",
}


static func validate_package_extensions(package_id: String, handler_pack: String, renderer_id: String) -> Array:
	var expected := str(PACKAGE_EXTENSIONS.get(package_id, ""))
	if expected.is_empty():
		return ["scenario package_id %s is outside the fixed depth-program extension registry." % package_id]
	if handler_pack != expected or renderer_id != expected:
		return ["scenario package %s must use handler_pack and renderer_id %s." % [package_id, expected]]
	return []


static func _extension_id(definition: Dictionary, field: String) -> String:
	var id := str(definition.get(field, "")).strip_edges()
	return BASE_EXTENSION_ID if id.is_empty() else id


static func _registered(id: String) -> bool:
	return id == BASE_EXTENSION_ID or PACKAGE_EXTENSIONS.find_key(id) != null


static func command_errors(definition: Dictionary, command: Dictionary) -> Array:
	var id := _extension_id(definition, "sequence_handler_pack")
	if not _registered(id):
		return ["scenario handler extension %s is outside the fixed extension allowlist." % id]
	if typeof(command.get("payload", {})) != TYPE_DICTIONARY:
		return ["scenario handler command.payload must remain a dictionary."]
	return []


static func prepare_render(definition: Dictionary, environment: Dictionary, projection: Dictionary) -> Dictionary:
	var id := _extension_id(definition, "sequence_renderer_id")
	if not _registered(id):
		return _render_failure(["scenario renderer extension %s is outside the fixed extension allowlist." % id])
	var response := Layout.prepare(environment, projection)
	var errors := _renderer_response_errors(response)
	if not errors.is_empty():
		return _render_failure(errors)
	response["renderer_id"] = id
	return response


static func _render_failure(errors: Array) -> Dictionary:
	return {"schema_version": 1, "ok": false, "errors": errors, "visual_objects": [], "interaction_overlays": []}


static func _renderer_response_errors(response: Dictionary) -> Array:
	var errors: Array = []
	if not response.has("ok") or typeof(response.get("ok")) != TYPE_BOOL:
		errors.append("scenario renderer result requires boolean ok.")
	if typeof(response.get("errors", [])) != TYPE_ARRAY:
		errors.append("scenario renderer result requires errors array.")
	for key in ["visual_objects", "interaction_overlays", "services", "games", "routes", "active_stages"]:
		if typeof(response.get(key, [])) != TYPE_ARRAY:
			errors.append("scenario renderer result requires %s array." % key)
	if not bool(response.get("ok", false)):
		if not errors.is_empty():
			return errors
		if not response.get("visual_objects", []).is_empty() or not response.get("interaction_overlays", []).is_empty():
			errors.append("scenario renderer failure must publish no visuals or interactions.")
	return errors
