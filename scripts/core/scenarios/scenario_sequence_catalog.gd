class_name ScenarioSequenceCatalog
extends RefCounted

const OperationRegistryScript := preload("res://scripts/core/scenarios/scenario_operation_registry.gd")
const ScenarioExtensionDispatchScript := preload("res://scripts/core/scenarios/scenario_extension_dispatch.gd")

# Load overlays in lexical order.

const PACKAGE_SCHEMA_VERSION := 1
const DEFAULT_ROOT := "res://data/environments/scenario_sequences"
const LEGACY_CATALOG_PATH := "res://data/environments/scenarios.json"
const PACKAGE_KEYS := ["schema_version", "package_id", "handler_pack", "renderer_id", "scenarios"]
const ENTRY_KEYS := ["scenario_id", "sequence", "authoring"]
const AUTHORING_KEYS := [
	"arrival_summary", "player_verbs", "world_connections", "references",
	"capture_ids", "seed_evidence", "masked_visual_explanations",
	"crew_poker_turn_engine", "crew_poker_night_id",
]
const PACKAGE_ORDER := [
	"env06_7_shops_streets",
	"env06_7_roadside_shelter",
	"env06_7_bars_road",
	"env06_7_punchline_clubs",
	"env06_7_queen_public",
]

const MAX_RECENT_OVERLAYS := 4
static var _default_content_mutex := Mutex.new()
static var _default_catalog_cache: Dictionary = {}
static var _packed_overlays: Dictionary = {}
static var _default_legacy_definitions: Dictionary = {}
static var _web_packages: Dictionary = {}


# Read at most one package per title frame. Keep failures with their
# source so load_catalog still validates and reports in file order.
static func prefetch_default_package() -> bool:
	for file_name in _json_files(DEFAULT_ROOT, []):
		if not _web_packages.has(file_name):
			_web_packages[file_name] = _read_package(DEFAULT_ROOT, file_name)
			return true
	return false


static func discard_prefetched_packages() -> void:
	_web_packages.clear()


static func load_catalog(root_path: String = DEFAULT_ROOT) -> Dictionary:
	var overlays: Dictionary = {}
	var packages: Array = []
	var failures: Array = []
	var claimed_packages: Dictionary = {}
	var claimed_handlers: Dictionary = {}
	var claimed_renderers: Dictionary = {}
	var files := _json_files(root_path, failures)
	# Parse independent files concurrently on desktop. Keep validation,
	# duplicate claims and diagnostics in the original file order.
	var split := files.size() >> 1
	var reader := Thread.new()
	if split > 0 and not OS.has_feature("web"):
		reader.start(_read_packages.bind(root_path, files.slice(split)))
	var sources := _read_packages(root_path, files.slice(0, split) if reader.is_started() else files)
	if reader.is_started():
		sources.append_array(reader.wait_to_finish())
	for source in sources:
		var file_name: String = source.file_name
		var package_failures: Array = source.failures
		var parsed: Dictionary = source.parsed
		if parsed.is_empty():
			failures.append_array(package_failures)
			continue
		_validate_keys("scenario sequence package %s" % file_name, parsed, PACKAGE_KEYS, package_failures)
		if int(parsed.get("schema_version", 0)) != PACKAGE_SCHEMA_VERSION:
			package_failures.append("scenario sequence package %s schema_version must be %d." % [file_name, PACKAGE_SCHEMA_VERSION])
		var package_id := str(parsed.get("package_id", "")).strip_edges()
		var handler_pack := str(parsed.get("handler_pack", "")).strip_edges()
		var renderer_id := str(parsed.get("renderer_id", "")).strip_edges()
		if not _valid_id(package_id) or not _valid_id(handler_pack) or not _valid_id(renderer_id):
			package_failures.append("scenario sequence package %s requires stable package_id, handler_pack, and renderer_id." % file_name)
		if claimed_packages.has(package_id): package_failures.append("scenario sequence package_id %s is duplicated." % package_id)
		if claimed_handlers.has(handler_pack): package_failures.append("scenario sequence handler_pack %s is duplicated." % handler_pack)
		if claimed_renderers.has(renderer_id): package_failures.append("scenario sequence renderer_id %s is duplicated." % renderer_id)
		package_failures.append_array(ScenarioExtensionDispatchScript.validate_package_extensions(package_id, handler_pack, renderer_id))
		var package_row := {
			"package_id": package_id,
			"file_name": file_name,
			"handler_pack": handler_pack,
			"renderer_id": renderer_id,
			"scenario_ids": [],
		}
		var entries_value: Variant = parsed.get("scenarios", [])
		if typeof(entries_value) != TYPE_ARRAY:
			package_failures.append("scenario sequence package %s scenarios must be an array." % file_name)
			entries_value = []
		elif (entries_value as Array).is_empty():
			package_failures.append("scenario sequence package %s must not be empty." % file_name)
		var local_overlays: Dictionary = {}
		for index in range((entries_value as Array).size()):
			var entry_value: Variant = (entries_value as Array)[index]
			if typeof(entry_value) != TYPE_DICTIONARY:
				package_failures.append("scenario sequence package %s scenarios[%d] must be a dictionary." % [file_name, index])
				continue
			# Each package is freshly parsed. The catalog can keep its nested
			# dictionaries directly once the temporary package goes out of scope.
			var entry := entry_value as Dictionary
			_validate_keys("scenario sequence package %s scenarios[%d]" % [file_name, index], entry, ENTRY_KEYS, package_failures)
			var scenario_id := str(entry.get("scenario_id", "")).strip_edges()
			if not _valid_id(scenario_id):
				package_failures.append("scenario sequence package %s scenarios[%d] has invalid scenario_id." % [file_name, index])
				continue
			if overlays.has(scenario_id) or local_overlays.has(scenario_id):
				package_failures.append("scenario sequence scenario_id %s is claimed more than once." % scenario_id)
				continue
			if typeof(entry.get("sequence", {})) != TYPE_DICTIONARY or (entry.get("sequence", {}) as Dictionary).is_empty():
				package_failures.append("scenario sequence package %s scenario %s requires a sequence dictionary." % [file_name, scenario_id])
				continue
			var authoring: Dictionary = entry["authoring"] if entry.get("authoring") is Dictionary else {}
			_validate_keys("scenario sequence package %s scenario %s authoring" % [file_name, scenario_id], authoring, AUTHORING_KEYS, package_failures)
			_validate_authoring(scenario_id, authoring, package_failures)
			local_overlays[scenario_id] = {
				"scenario_id": scenario_id,
				"package_id": package_id,
				"package_file": file_name,
				"handler_pack": handler_pack,
				"renderer_id": renderer_id,
				"sequence": entry["sequence"],
				"authoring": authoring,
			}
			(package_row["scenario_ids"] as Array).append(scenario_id)
		(package_row["scenario_ids"] as Array).sort()
		if not package_failures.is_empty():
			failures.append_array(package_failures)
			continue
		claimed_packages[package_id] = file_name
		claimed_handlers[handler_pack] = file_name
		claimed_renderers[renderer_id] = file_name
		for scenario_id_value in local_overlays.keys(): overlays[scenario_id_value] = local_overlays.get(scenario_id_value)
		packages.append(package_row)
	packages.sort_custom(Callable(ScenarioSequenceCatalog, "_sort_packages"))
	var active_overlays := overlays if failures.is_empty() else {}
	return {
		"ok": failures.is_empty(),
		"root_path": root_path,
		"files": files,
		"package_order": PACKAGE_ORDER.duplicate(),
		"packages": packages,
		"overlays": active_overlays,
		"rejected_overlay_count": overlays.size() if not failures.is_empty() else 0,
		"failures": failures,
	}


static func overlay_for(scenario_id: String, catalog: Dictionary = {}) -> Dictionary:
	return overlay_for_readonly(scenario_id, catalog).duplicate(true)


static func overlay_for_readonly(scenario_id: String, catalog: Dictionary = {}) -> Dictionary:
	var id := scenario_id.strip_edges()
	if catalog.is_empty():
		return _default_overlay(id)
	return _lookup_overlay(id, catalog)


static func _lookup_overlay(id: String, source: Dictionary) -> Dictionary:
	if not bool(source.get("ok", false)):
		return {}
	var overlays_value: Variant = source.get("overlays", {})
	if typeof(overlays_value) != TYPE_DICTIONARY:
		return {}
	var overlay_value: Variant = (overlays_value as Dictionary).get(id, {})
	return overlay_value as Dictionary if typeof(overlay_value) == TYPE_DICTIONARY else {}


static func apply_overlay(definition: Dictionary, catalog: Dictionary = {}) -> Dictionary:
	if definition.is_empty():
		return {}
	var scenario_id := str(definition.get("id", definition.get("scenario_id", ""))).strip_edges()
	return _with_overlay(definition, overlay_for(scenario_id, catalog))


# The save codec owns a long-lived copy. Decode its overlay straight into
# that copy without evicting the last scenes used for play.
static func save_definition(scenario_id: String) -> Dictionary:
	var id := scenario_id.strip_edges()
	_default_content_mutex.lock()
	var packed: PackedByteArray = _packed_overlays.get(id, PackedByteArray())
	var definition: Dictionary = _default_legacy_definitions.get(id, {})
	_default_content_mutex.unlock()
	if packed.is_empty() or definition.is_empty():
		return legacy_definition(id)
	return _with_overlay(definition, bytes_to_var(packed))


# Only the base definition still needs a private copy.
static func _with_overlay(definition: Dictionary, overlay: Dictionary) -> Dictionary:
	var result := definition.duplicate(true)
	if overlay.is_empty():
		return result
	result["sequence"] = overlay["sequence"] if overlay.get("sequence") is Dictionary else {}
	result["sequence_package_id"] = str(overlay.get("package_id", ""))
	result["sequence_handler_pack"] = str(overlay.get("handler_pack", ""))
	result["sequence_renderer_id"] = str(overlay.get("renderer_id", ""))
	result["sequence_authoring"] = overlay["authoring"] if overlay.get("authoring") is Dictionary else {}
	return result


static func legacy_definition(scenario_id: String, path: String = LEGACY_CATALOG_PATH, catalog: Dictionary = {}) -> Dictionary:
	var wanted := scenario_id.strip_edges()
	if wanted.is_empty():
		return {}
	var definition: Dictionary
	if path == LEGACY_CATALOG_PATH:
		_default_content_mutex.lock()
		if _default_legacy_definitions.is_empty():
			_default_legacy_definitions = _index_legacy_definitions(_parse_dictionary(path, []))
		definition = _default_legacy_definitions.get(wanted, {})
		_default_content_mutex.unlock()
	else:
		definition = _index_legacy_definitions(_parse_dictionary(path, [])).get(wanted, {})
	return apply_overlay(definition, catalog)


# Keep an independent snapshot without allocating a second tree of every
# scenario in the game. The Web title can start this before the last pack.
static func pack_default_overlays(catalog: Dictionary, packed: Dictionary, deadline_usec := 0) -> Error:
	if not catalog.get("ok", false) or catalog.get("overlays") is not Dictionary:
		return ERR_INVALID_DATA
	var overlays: Dictionary = catalog.overlays
	for id in overlays:
		if packed.has(id):
			continue
		if deadline_usec > 0 and Time.get_ticks_usec() >= deadline_usec:
			return ERR_BUSY
		var bytes := var_to_bytes(overlays[id])
		if bytes.is_empty():
			return ERR_INVALID_DATA
		packed[id] = bytes
	return OK


static func retain_default_content(legacy_catalog: Dictionary, sequence_catalog: Dictionary, packed: Dictionary = {}) -> void:
	# Own a separate snapshot so library consumers cannot change save-codec definitions.
	_default_content_mutex.lock()
	if _default_legacy_definitions.is_empty():
		_default_legacy_definitions = _index_legacy_definitions(legacy_catalog).duplicate(true)
	if _default_catalog_cache.is_empty():
		if pack_default_overlays(sequence_catalog, packed) == OK:
			_packed_overlays = packed
			_default_catalog_cache = {"ok": true, "overlays": {}}
		else:
			_default_catalog_cache = sequence_catalog.duplicate(true)
	_default_content_mutex.unlock()


static func _index_legacy_definitions(source: Dictionary) -> Dictionary:
	var index := {}
	for pool_value in source.values():
		if pool_value is not Array:
			continue
		for definition_value in pool_value:
			if definition_value is not Dictionary:
				continue
			var id := str(definition_value.get("id", ""))
			if not id.is_empty() and not index.has(id):
				index[id] = definition_value
	return index


static func _default_overlay(id: String) -> Dictionary:
	_default_content_mutex.lock()
	if _default_catalog_cache.is_empty():
		_default_catalog_cache = load_catalog(DEFAULT_ROOT)
	if _packed_overlays.has(id):
		var recent: Dictionary = _default_catalog_cache.overlays
		if not recent.has(id):
			if recent.size() >= MAX_RECENT_OVERLAYS:
				recent.erase(recent.keys()[0])
			recent[id] = bytes_to_var(_packed_overlays[id])
	var overlay := _lookup_overlay(id, _default_catalog_cache)
	_default_content_mutex.unlock()
	return overlay


static func _json_files(root_path: String, failures: Array) -> Array:
	var directory := DirAccess.open(root_path)
	if directory == null:
		failures.append("scenario sequence package directory is missing: %s" % root_path)
		return []
	var result: Array = []
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while not file_name.is_empty():
		if not directory.current_is_dir() and file_name.to_lower().ends_with(".json"):
			result.append(file_name)
		file_name = directory.get_next()
	directory.list_dir_end()
	result.sort()
	return result


static func _read_packages(root_path: String, files: Array) -> Array:
	var sources: Array = []
	for file_name in files:
		if root_path == DEFAULT_ROOT and _web_packages.has(file_name):
			sources.append(_web_packages[file_name])
			_web_packages.erase(file_name)
		else:
			sources.append(_read_package(root_path, file_name))
	return sources


static func _read_package(root_path: String, file_name: String) -> Dictionary:
	var failures: Array = []
	var parsed := _parse_dictionary("%s/%s" % [root_path.trim_suffix("/"), file_name], failures)
	if root_path == DEFAULT_ROOT and parsed.has("web_sequence_fields"):
		parsed["scenarios"] = _unpack_web_records(parsed["scenarios"], parsed["web_sequence_fields"])
		parsed.erase("web_sequence_fields")
	return {"file_name": file_name, "parsed": parsed, "failures": failures}


# Web staging puts a field list index after each record's values and
# null after plain arrays. Only the freshly parsed package owns these arrays.
static func _unpack_web_records(values: Array, fields: Array) -> Variant:
	var group: Variant = values.pop_back()
	if group == null:
		for i in values.size():
			if values[i] is Array:
				values[i] = _unpack_web_records(values[i], fields)
		return values
	var record := {}
	var keys: Array = fields[int(group)]
	for i in keys.size():
		var value: Variant = values[i]
		record[keys[i]] = _unpack_web_records(value, fields) if value is Array else value
	return record


static func _parse_dictionary(path: String, failures: Array) -> Dictionary:
	if not FileAccess.file_exists(path):
		failures.append("scenario sequence content file is missing: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		failures.append("scenario sequence content file must contain a JSON dictionary: %s" % path)
		return {}
	return parsed as Dictionary


static func _validate_keys(label: String, value: Dictionary, allowed: Array, failures: Array) -> void:
	for key_value in value.keys():
		if not allowed.has(str(key_value)):
			failures.append("%s contains unknown key: %s." % [label, str(key_value)])


static func _validate_authoring(scenario_id: String, authoring: Dictionary, failures: Array) -> void:
	for key in ["arrival_summary", "player_verbs", "world_connections", "references", "capture_ids", "seed_evidence", "masked_visual_explanations"]:
		if not authoring.has(key): failures.append("scenario %s authoring is missing %s." % [scenario_id, key])
	if str(authoring.get("arrival_summary", "")).strip_edges().is_empty(): failures.append("scenario %s authoring arrival_summary is empty." % scenario_id)
	for key in ["player_verbs", "world_connections", "capture_ids"]:
		if _strict_id_array(authoring.get(key)).is_empty():
			failures.append("scenario %s authoring %s must be a non-empty unique stable-id array." % [scenario_id, key])
	var references: Dictionary = authoring["references"] if authoring.get("references") is Dictionary else {}
	if references.is_empty(): failures.append("scenario %s authoring references must be a non-empty dictionary." % scenario_id)
	for registry_value in references:
		var registry := str(registry_value)
		var entries: Variant = references.get(registry)
		if not ["events", "games", "services", "items", "actors", "objects"].has(registry):
			failures.append("scenario %s authoring references unknown registry %s." % [scenario_id, registry])
		elif entries is Array and not entries.is_empty():
			if registry == "objects":
				if _strict_object_reference_array(entries).is_empty():
					failures.append("scenario %s authoring references.objects must use unique owner::stable_id identities." % scenario_id)
			elif _strict_id_array(entries).is_empty():
				failures.append("scenario %s authoring references.%s must be a unique stable-id array." % [scenario_id, registry])
	var seed_evidence: Dictionary = authoring["seed_evidence"] if authoring.get("seed_evidence") is Dictionary else {}
	if seed_evidence.is_empty(): failures.append("scenario %s authoring seed_evidence must be non-empty." % scenario_id)
	for seed_key_value in seed_evidence:
		if not _valid_id(str(seed_key_value)) or not _bounded_evidence_value(seed_evidence.get(seed_key_value)):
			failures.append("scenario %s authoring seed_evidence.%s is not a bounded scalar/string-array value." % [scenario_id, str(seed_key_value)])
	var explanations: Dictionary = authoring["masked_visual_explanations"] if authoring.get("masked_visual_explanations") is Dictionary else {}
	for pair_key_value in explanations:
		var pair_key := str(pair_key_value)
		if pair_key.split("::", false).size() != 2 or str(explanations.get(pair_key_value, "")).strip_edges().is_empty():
			failures.append("scenario %s authoring masked_visual_explanations requires canonical id::id keys and non-empty text." % scenario_id)


static func _strict_id_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY: return result
	for item_value in value as Array:
		var item := str(item_value).strip_edges()
		if not _valid_id(item) or result.has(item): return []
		result.append(item)
	return result


static func _strict_object_reference_array(value: Variant) -> Array:
	var result: Array = []
	if typeof(value) != TYPE_ARRAY: return result
	for item_value in value as Array:
		var item := str(item_value).strip_edges()
		var parts := item.split("::", false)
		if parts.size() != 2 or not ["base", "traveler", "service", "game", "event", "crew", "scenario", "sweep"].has(str(parts[0])) or not _valid_semantic_id(str(parts[1])) or result.has(item):
			return []
		result.append(item)
	return result


static func _valid_semantic_id(value: String) -> bool:
	return not value.contains("::") and _valid_id(value.replace(":", "_"))


static func _bounded_evidence_value(value: Variant) -> bool:
	if typeof(value) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]: return true
	if typeof(value) == TYPE_STRING: return not str(value).strip_edges().is_empty() and str(value).length() <= 256
	return not _strict_id_array(value).is_empty()


static func _sort_packages(a: Dictionary, b: Dictionary) -> bool:
	return PACKAGE_ORDER.find(str(a.get("package_id", ""))) < PACKAGE_ORDER.find(str(b.get("package_id", "")))


static func _valid_id(value: String) -> bool:
	return OperationRegistryScript.valid_id_characters(value.strip_edges())
