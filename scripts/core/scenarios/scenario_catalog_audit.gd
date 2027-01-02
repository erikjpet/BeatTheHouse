extends ScenarioSequenceSchema

const SequenceRuntimeScript := preload("res://scripts/core/scenarios/scenario_sequence_runtime.gd")
const SequenceRolloutManifestScript := preload("res://scripts/core/scenarios/scenario_sequence_rollout_manifest.gd")
const ScenarioExtensionDispatchScript := preload("res://scripts/core/scenarios/scenario_extension_dispatch.gd")


static func validate_sequence_definition(definition: Dictionary, references: Dictionary = {}, target_inventory: Dictionary = {}) -> Array:
	var errors := validate_definition(definition, DefaultOperationRegistryScript, target_inventory)
	if not is_sequence(definition):
		return errors
	var scenario_id := str(definition.get("id", ""))
	if definition.has("sequence_package_id"):
		errors.append_array(ScenarioExtensionDispatchScript.validate_package_extensions(
			str(definition.get("sequence_package_id", "")),
			str(definition.get("sequence_handler_pack", "")),
			str(definition.get("sequence_renderer_id", ""))
		))
	var archetype_id := str(definition.get("archetype_id", ""))
	if not JsonCoerceScript._copy_dict(references.get("archetype_ids", {})).has(archetype_id):
		errors.append("scenario %s sequence references unknown archetype %s." % [scenario_id, archetype_id])
	var authoring := JsonCoerceScript._copy_dict(definition.get("sequence_authoring", {}))
	if str(authoring.get("arrival_summary", "")).strip_edges().is_empty() or JsonCoerceScript._unique_string_array(authoring.get("player_verbs", [])).is_empty() or JsonCoerceScript._unique_string_array(authoring.get("world_connections", [])).is_empty():
		errors.append("scenario %s sequence authoring requires arrival_summary, player_verbs, and world_connections." % scenario_id)
	if JsonCoerceScript._unique_string_array(authoring.get("capture_ids", [])).is_empty() or JsonCoerceScript._copy_dict(authoring.get("seed_evidence", {})).is_empty():
		errors.append("scenario %s sequence authoring requires capture_ids and seed_evidence." % scenario_id)
	var scenario_local_actor_ids := _valid_scenario_local_actor_ids(definition)
	_validate_sequence_references(scenario_id, authoring, references, scenario_local_actor_ids, errors)
	var archetype := JsonCoerceScript._copy_dict(references.get("archetype", {}))
	for operation_value in _sequence_operations(definition):
		var operation := JsonCoerceScript._copy_dict(operation_value)
		var owner := str(operation.get("owner_namespace", ""))
		var identity := DefaultOperationRegistryScript.identity(owner, str(operation.get("stable_object_id", "")))
		if owner != "scenario" and not JsonCoerceScript._unique_string_array(JsonCoerceScript._copy_dict(authoring.get("references", {})).get("objects", [])).has(identity):
			errors.append("scenario %s sequence operation %s mutates unreferenced host identity %s." % [scenario_id, str(operation.get("receipt_id", "")), identity])
		for anchor_key in ["anchor_id", "zone_id"]:
			var anchor := str(operation.get(anchor_key, "")).strip_edges()
			if anchor.is_empty():
				var payload := JsonCoerceScript._copy_dict(operation.get("object", operation.get("actor", {})))
				anchor = str(payload.get(anchor_key, "")).strip_edges()
			if not anchor.is_empty() and not _sequence_anchor_exists(archetype, anchor_key, anchor):
				errors.append("scenario %s sequence references unknown %s %s." % [scenario_id, anchor_key, anchor])
		if str(operation.get("family", "")) == "actor_ops" and str(operation.get("op", "")) == "spawn":
			var actor_id := str(JsonCoerceScript._copy_dict(operation.get("actor", {})).get("actor_id", "")).strip_edges()
			var local_identity := DefaultOperationRegistryScript.identity(str(operation.get("owner_namespace", "")).strip_edges(), str(operation.get("stable_object_id", "")).strip_edges())
			if not JsonCoerceScript._copy_dict(references.get("actor_ids", {})).has(actor_id) and str(scenario_local_actor_ids.get(local_identity, "")) != actor_id:
				errors.append("scenario %s sequence references unknown actor %s." % [scenario_id, actor_id])
	if errors.is_empty():
		var layout_environment := {
			"id": "validation_%s" % scenario_id,
			"archetype_id": archetype_id,
			"world_node_id": "validation_%s" % scenario_id,
			"layout": JsonCoerceScript._copy_dict(archetype.get("layout", {})),
			"semantic_zones": JsonCoerceScript._copy_dict(archetype.get("semantic_zones", {})),
			"semantic_anchors": JsonCoerceScript._copy_dict(archetype.get("semantic_anchors", {})),
			"scenario_semantic_inventory": JsonCoerceScript._copy_dict(references.get("scenario_semantic_inventory", {})),
			"travel_hooks": JsonCoerceScript._copy_array(archetype.get("travel_hooks", [])),
			"next_archetypes": JsonCoerceScript._copy_array(archetype.get("next_archetypes", [])),
		}
		var initial := SequenceRuntimeScript.initial_state(definition, str(layout_environment.get("world_node_id", "")), "content_validation", {
			"target_inventory": target_inventory,
			"event_choices": JsonCoerceScript._copy_dict(target_inventory.get("event_choices", {})),
		})
		var prepared := ScenarioExtensionDispatchScript.prepare_render(definition, layout_environment, SequenceRuntimeScript.public_projection(initial, definition))
		if not bool(prepared.get("ok", false)):
			for layout_error_value in JsonCoerceScript._copy_array(prepared.get("errors", [])):
				errors.append("scenario %s layout: %s" % [scenario_id, str(layout_error_value)])
	return errors


# Callers cannot request a bypass or provide validation authority.
static func validate_sequence_catalog_and_audit(definitions: Array, validation_references: Array, expected_count: int, masked_visual_explanations: Dictionary = {}, target_inventories: Dictionary = {}) -> Dictionary:
	var validation_errors: Array = []
	var validation_receipts: Array = []
	var registry_context_fingerprint := _sequence_validation_registry_context_fingerprint()
	for definition_index in range(definitions.size()):
		var definition := JsonCoerceScript._copy_dict(definitions[definition_index])
		var references := JsonCoerceScript._copy_dict(validation_references[definition_index]) if definition_index < validation_references.size() else {}
		var scenario_id := str(definition.get("id", "")).strip_edges()
		var target_inventory := JsonCoerceScript._copy_dict(target_inventories.get(scenario_id, {}))
		var definition_fingerprint_before := SequenceRuntimeScript.content_fingerprint(definition)
		var target_inventory_fingerprint_before := SequenceRuntimeScript.content_fingerprint(target_inventory)
		var definition_errors := validate_sequence_definition(definition, references, target_inventory)
		var definition_fingerprint_after := SequenceRuntimeScript.content_fingerprint(definition)
		var target_inventory_fingerprint_after := SequenceRuntimeScript.content_fingerprint(target_inventory)
		validation_errors.append_array(definition_errors)
		if definition_errors.is_empty() and definition_fingerprint_before == definition_fingerprint_after and target_inventory_fingerprint_before == target_inventory_fingerprint_after:
			# Issue the receipt only after full validation.
			validation_receipts.append(_sequence_validation_receipt(definition, target_inventory, registry_context_fingerprint, definition_fingerprint_after, target_inventory_fingerprint_after))
	var reuse_validations := _sequence_validation_receipts_match(definitions, expected_count, target_inventories, validation_receipts, registry_context_fingerprint)
	validation_receipts.clear() # One-shot authority is consumed in this call.
	var audit := _catalog_uniqueness_report(definitions, expected_count, DefaultOperationRegistryScript, masked_visual_explanations, target_inventories, reuse_validations)
	return {"validation_errors": validation_errors, "audit": audit}


static func _sequence_validation_registry_context_fingerprint() -> String:
	return SequenceRuntimeScript.content_fingerprint({
		"registry": "res://scripts/core/scenarios/scenario_operation_registry.gd",
		"operation_families": DefaultOperationRegistryScript.registered_operations(),
		"handlers": DefaultOperationRegistryScript.registered_handlers(),
		"max_operations_per_batch": DefaultOperationRegistryScript.MAX_OPERATIONS_PER_BATCH,
		"max_actions_per_interaction": DefaultOperationRegistryScript.MAX_ACTIONS_PER_INTERACTION,
		"max_variant_depth": DefaultOperationRegistryScript.MAX_VARIANT_DEPTH,
		"max_variant_values": DefaultOperationRegistryScript.MAX_VARIANT_VALUES,
		"max_variant_text": DefaultOperationRegistryScript.MAX_VARIANT_TEXT,
		"max_variant_collection": DefaultOperationRegistryScript.MAX_VARIANT_COLLECTION,
	})


static func _sequence_validation_receipt(definition: Dictionary, target_inventory: Dictionary, registry_context_fingerprint: String, definition_fingerprint: String = "", target_inventory_fingerprint: String = "") -> Dictionary:
	var authority := {
		"scenario_id": str(definition.get("id", "")).strip_edges(),
		"definition_fingerprint": definition_fingerprint if not definition_fingerprint.is_empty() else SequenceRuntimeScript.content_fingerprint(definition),
		"target_inventory_fingerprint": target_inventory_fingerprint if not target_inventory_fingerprint.is_empty() else SequenceRuntimeScript.content_fingerprint(target_inventory),
		"registry_context_fingerprint": registry_context_fingerprint,
	}
	var receipt := authority.duplicate(true)
	receipt["receipt_fingerprint"] = SequenceRuntimeScript.content_fingerprint(authority)
	return receipt


static func _sequence_validation_receipts_match(definitions: Array, expected_count: int, target_inventories: Dictionary, receipts: Array, registry_context_fingerprint: String) -> bool:
	if expected_count != SequenceRolloutManifestScript.EXPECTED_COUNT or definitions.size() != expected_count or receipts.size() != expected_count:
		return false
	var seen_ids: Dictionary = {}
	var actual_ids: Array = []
	for definition_index in range(definitions.size()):
		var definition := JsonCoerceScript._copy_dict(definitions[definition_index])
		var scenario_id := str(definition.get("id", "")).strip_edges()
		if scenario_id.is_empty() or seen_ids.has(scenario_id) or definition_index >= receipts.size():
			return false
		seen_ids[scenario_id] = true
		actual_ids.append(scenario_id)
		var expected_receipt := _sequence_validation_receipt(definition, JsonCoerceScript._copy_dict(target_inventories.get(scenario_id, {})), registry_context_fingerprint)
		var actual_receipt := JsonCoerceScript._copy_dict(receipts[definition_index])
		if str(actual_receipt.get("scenario_id", "")) != str(expected_receipt.get("scenario_id", "")) \
				or str(actual_receipt.get("definition_fingerprint", "")) != str(expected_receipt.get("definition_fingerprint", "")) \
				or str(actual_receipt.get("target_inventory_fingerprint", "")) != str(expected_receipt.get("target_inventory_fingerprint", "")) \
				or str(actual_receipt.get("registry_context_fingerprint", "")) != str(expected_receipt.get("registry_context_fingerprint", "")) \
				or str(actual_receipt.get("receipt_fingerprint", "")) != str(expected_receipt.get("receipt_fingerprint", "")):
			return false
	actual_ids.sort()
	return actual_ids == SequenceRolloutManifestScript.required_sequence_ids()


static func _validate_sequence_references(scenario_id: String, authoring: Dictionary, references: Dictionary, scenario_local_actor_ids: Dictionary, errors: Array) -> void:
	var authored_refs := JsonCoerceScript._copy_dict(authoring.get("references", {}))
	var known := {
		"events": "event_ids", "games": "game_ids", "services": "service_ids",
		"items": "item_ids", "actors": "actor_ids",
	}
	for key_value in authored_refs.keys():
		var key := str(key_value)
		if key == "objects":
			for identity_value in JsonCoerceScript._unique_string_array(authored_refs.get(key, [])):
				var identity := str(identity_value)
				var parts := identity.split("::", false)
				if parts.size() != 2 or not DefaultOperationRegistryScript.OWNER_NAMESPACES.has(str(parts[0])):
					errors.append("scenario %s sequence references invalid object identity %s." % [scenario_id, identity])
			continue
		if not known.has(key):
			errors.append("scenario %s sequence authoring references unknown registry %s." % [scenario_id, key])
			continue
		var valid := JsonCoerceScript._copy_dict(references.get(str(known.get(key, "")), {}))
		for id_value in JsonCoerceScript._unique_string_array(authored_refs.get(key, [])):
			var reference_id := str(id_value)
			if not valid.has(reference_id) and not (key == "actors" and scenario_local_actor_ids.values().has(reference_id)):
				errors.append("scenario %s sequence references unknown %s id %s." % [scenario_id, key, str(id_value)])


static func _sequence_operations(definition: Dictionary) -> Array:
	var result: Array = []
	var authored := sequence(definition)
	for phase_value in JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(authored.get("phase_graph", {})).get("phases", [])):
		var phase := JsonCoerceScript._copy_dict(phase_value)
		for family in ["scene_ops", "interaction_ops", "actor_ops", "transition_ops"]:
			result.append_array(JsonCoerceScript._copy_array(phase.get(family, [])))
	result.append_array(JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(authored.get("cleanup", {})).get("operations", [])))
	for aftermath_value in JsonCoerceScript._copy_dict(authored.get("aftermath", {})).values():
		var aftermath := JsonCoerceScript._copy_dict(aftermath_value)
		for family in ["scene_ops", "interaction_ops", "actor_ops", "service_ops", "game_ops", "route_ops"]:
			result.append_array(JsonCoerceScript._copy_array(aftermath.get(family, [])))
	return result


static func _valid_scenario_local_actor_ids(definition: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for operation_value in _sequence_operations(definition):
		var operation := JsonCoerceScript._copy_dict(operation_value)
		if str(operation.get("family", "")) != "actor_ops" or str(operation.get("op", "")) != "spawn":
			continue
		if str(operation.get("owner_namespace", "")).strip_edges() != "scenario":
			continue
		if str(operation.get("stable_object_id", "")).strip_edges().is_empty():
			continue
		var actor := JsonCoerceScript._copy_dict(operation.get("actor", {}))
		var actor_id := str(actor.get("actor_id", "")).strip_edges()
		if actor_id.is_empty() or str(actor.get("label", "")).strip_edges().is_empty():
			continue
		if str(actor.get("anchor_id", "")).strip_edges().is_empty() and str(actor.get("zone_id", "")).strip_edges().is_empty():
			continue
		result[DefaultOperationRegistryScript.identity("scenario", str(operation.get("stable_object_id", "")).strip_edges())] = actor_id
	return result


static func _sequence_anchor_exists(archetype: Dictionary, anchor_kind: String, anchor: String) -> bool:
	if anchor_kind == "zone_id":
		if JsonCoerceScript._copy_dict(archetype.get("semantic_zones", {})).has(anchor):
			return true
		return anchor in ["left", "right", "center", "foreground", "background", "exit_lane", "service_lane"]
	if JsonCoerceScript._copy_dict(archetype.get("semantic_anchors", {})).has(anchor):
		return true
	var parts := anchor.split(":", false)
	if parts.size() != 3 or str(parts[0]) != "layout" or not str(parts[2]).is_valid_int():
		return false
	var field: String = str({
		"game": "game_spots", "event": "event_spots", "item": "item_spots",
		"service": "service_spots", "lender": "lender_spots", "travel": "travel_spots",
		"shopkeeper": "shopkeeper_spots", "game_hook": "game_hook_spots",
	}.get(str(parts[1]), ""))
	if field.is_empty():
		return false
	return int(parts[2]) >= 0 and int(parts[2]) < JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(archetype.get("layout", {})).get(field, [])).size()


static func _signature_similarity_from_tokens(left_tokens: Dictionary, right_tokens: Dictionary) -> float:
	if left_tokens.is_empty() and right_tokens.is_empty():
		return 1.0
	var union: Dictionary = left_tokens.duplicate(true)
	var intersection := 0
	for token_value in right_tokens.keys():
		var token := str(token_value)
		if left_tokens.has(token):
			intersection += 1
		union[token] = true
	return float(intersection) / float(maxi(1, union.size()))


static func _catalog_uniqueness_report(definitions: Array, expected_count: int, operation_registry: Variant, masked_visual_explanations: Dictionary, target_inventories: Dictionary, definitions_validated_in_same_call: bool) -> Dictionary:
	var failures: Array = []
	var warnings: Array = []
	var rows: Array = []
	var dossiers: Array = []
	var pairs: Array = []
	var signature_tokens: Array = []
	var canonical_signature_texts: Array = []
	var ids: Dictionary = {}
	if definitions.size() != expected_count:
		failures.append("scenario sequence rollout expected %d definitions, got %d." % [expected_count, definitions.size()])
	for definition_value in definitions:
		var definition := _dict(definition_value)
		var scenario_id := str(definition.get("id", "")).strip_edges()
		if not _valid_id(scenario_id) or ids.has(scenario_id):
			failures.append("scenario sequence rollout has invalid or duplicate id %s." % scenario_id)
			continue
		ids[scenario_id] = true
		if not is_sequence(definition):
			failures.append("scenario %s is missing its required sequence." % scenario_id)
		if not definitions_validated_in_same_call:
			var validation := validate_definition(definition, operation_registry, _dict(target_inventories.get(scenario_id, {})))
			if not validation.is_empty():
				failures.append("scenario %s is invalid: %s" % [scenario_id, JSON.stringify(validation)])
		var authored := sequence(definition)
		var phases := _array(_dict(authored.get("phase_graph", {})).get("phases", []))
		var branch_count := 0
		for phase_value in phases: branch_count += _array(_dict(phase_value).get("branches", [])).size()
		var signature := normalized_signature(definition)
		var canonical_signature_text := DefaultOperationRegistryScript.canonical_json(signature)
		rows.append({"id": scenario_id, "signature": signature, "authored_signature": str(authored.get("sequence_signature", "")), "calculated_signature": canonical_signature_text.sha256_text(), "nearest_id": "", "nearest_similarity": 0.0})
		signature_tokens.append(_signature_tokens(signature))
		canonical_signature_texts.append(canonical_signature_text)
		dossiers.append({
			"id": scenario_id,
			"package_id": str(definition.get("sequence_package_id", "")),
			"handler_pack": str(definition.get("sequence_handler_pack", "")),
			"renderer_id": str(definition.get("sequence_renderer_id", "")),
			"phase_count": phases.size(),
			"branch_count": branch_count,
			"objective_count": _array(authored.get("objectives", [])).size(),
			"mechanic_tags": JsonCoerceScript._unique_string_array(authored.get("mechanic_tags", [])),
			"calculated_completion": calculated_completion_contract(definition),
			"capture_ids": JsonCoerceScript._unique_string_array(_dict(definition.get("sequence_authoring", {})).get("capture_ids", [])),
			"seed_evidence": _dict(_dict(definition.get("sequence_authoring", {})).get("seed_evidence", {})),
		})
	var comparison_count := 0
	for left_index in range(rows.size()):
		for right_index in range(left_index + 1, rows.size()):
			comparison_count += 1
			var left_row := _dict(rows[left_index])
			var right_row := _dict(rows[right_index])
			var similarity := _signature_similarity_from_tokens(_dict(signature_tokens[left_index]), _dict(signature_tokens[right_index]))
			if similarity > float(left_row.get("nearest_similarity", 0.0)):
				left_row["nearest_similarity"] = similarity
				left_row["nearest_id"] = str(right_row.get("id", ""))
				rows[left_index] = left_row
			if similarity > float(right_row.get("nearest_similarity", 0.0)):
				right_row["nearest_similarity"] = similarity
				right_row["nearest_id"] = str(left_row.get("id", ""))
				rows[right_index] = right_row
			var equal_hash := str(canonical_signature_texts[left_index]) == str(canonical_signature_texts[right_index])
			var band := uniqueness_band(similarity, equal_hash)
			var pair_ids := [str(left_row.get("id", "")), str(right_row.get("id", ""))]
			pair_ids.sort()
			var pair_key := "%s::%s" % [pair_ids[0], pair_ids[1]]
			var diagnostic := "scenario %s vs %s: %.3f (%s)." % [str(left_row.get("id", "")), str(right_row.get("id", "")), similarity, str(band.get("status", ""))]
			var evidence := _dict(masked_visual_explanations.get(pair_key, {}))
			var explanation := str(evidence.get("explanation", "")).strip_edges()
			var evidence_valid := not explanation.is_empty() and JsonCoerceScript._valid_sha256(str(evidence.get("capture_receipt_sha256", ""))) and JsonCoerceScript._valid_sha256(str(evidence.get("reviewer_receipt_sha256", "")))
			pairs.append({"left_id": str(left_row.get("id", "")), "right_id": str(right_row.get("id", "")), "similarity": similarity, "equal_normalized_hash": equal_hash, "status": str(band.get("status", "")), "blocking": bool(band.get("blocking", false)), "masked_visual_evidence": evidence.duplicate(true), "masked_visual_evidence_valid": evidence_valid})
			if bool(band.get("blocking", false)):
				failures.append(diagnostic)
			elif str(band.get("status", "")) == "warning":
				if not evidence_valid:
					failures.append("%s Missing receipt-bound masked visual evidence." % diagnostic)
				else:
					warnings.append(diagnostic)
	rows.sort_custom(func(a: Variant, b: Variant) -> bool: return str((a as Dictionary).get("id", "")) < str((b as Dictionary).get("id", "")))
	dossiers.sort_custom(func(a: Variant, b: Variant) -> bool: return str((a as Dictionary).get("id", "")) < str((b as Dictionary).get("id", "")))
	pairs.sort_custom(func(a: Variant, b: Variant) -> bool: return "%s::%s" % [str((a as Dictionary).get("left_id", "")), str((a as Dictionary).get("right_id", ""))] < "%s::%s" % [str((b as Dictionary).get("left_id", "")), str((b as Dictionary).get("right_id", ""))])
	var expected_comparisons := int(expected_count * (expected_count - 1) / 2)
	if comparison_count != expected_comparisons:
		failures.append("scenario sequence rollout expected %d pairwise comparisons, got %d." % [expected_comparisons, comparison_count])
	return {"ok": failures.is_empty(), "expected_count": expected_count, "actual_count": definitions.size(), "expected_comparison_count": expected_comparisons, "comparison_count": comparison_count, "rows": rows, "pairs": pairs, "dossiers": dossiers, "failures": failures, "warnings": warnings}


static func rollout(definitions: Array, expected_ids: Array, operation_registry: Variant = null, masked_visual_explanations: Dictionary = {}, required_sequence_ids: Array = [], target_inventories: Dictionary = {}) -> Dictionary:
	var expected := _sorted_strings(expected_ids)
	var actual: Array = []
	var by_id: Dictionary = {}
	for definition_value in definitions:
		if typeof(definition_value) == TYPE_DICTIONARY:
			var definition := definition_value as Dictionary
			var scenario_id := str(definition.get("id", "")).strip_edges()
			actual.append(scenario_id)
			by_id[scenario_id] = definition
	actual = _sorted_strings(actual)
	var required := _sorted_strings(required_sequence_ids)
	var required_definitions: Array = []
	var preflight_failures: Array = []
	for required_id_value in required:
		var required_id := str(required_id_value)
		if not expected.has(required_id):
			preflight_failures.append("sequence-required scenario %s is not declared in the production catalog manifest." % required_id)
		elif not by_id.has(required_id):
			preflight_failures.append("sequence-required scenario %s is missing from the production catalog." % required_id)
		elif not is_sequence(_dict(by_id.get(required_id, {}))):
			preflight_failures.append("sequence-required scenario %s is missing its required sequence." % required_id)
		else:
			required_definitions.append(_dict(by_id.get(required_id, {})))
	var report := catalog_uniqueness_report(required_definitions, required.size(), operation_registry, masked_visual_explanations, target_inventories)
	var failures := preflight_failures + _array(report.get("failures", []))
	if definitions.size() != expected.size():
		failures.append("scenario catalog manifest expected %d definitions, got %d." % [expected.size(), definitions.size()])
	if actual != expected:
		failures.append("scenario sequence rollout ids must exactly match the production manifest (expected %s, got %s)." % [JSON.stringify(expected), JSON.stringify(actual)])
	var status_rows: Array = []
	for scenario_id_value in expected:
		var scenario_id := str(scenario_id_value)
		status_rows.append({"id": scenario_id, "status": "sequence_required" if required.has(scenario_id) else ("fixture_driven" if scenario_id in ScenarioSequenceRolloutManifest.FIXTURE_IDS else "legacy_pending_env06_7")})
	report["expected_ids"] = expected
	report["actual_ids"] = actual
	report["catalog_expected_count"] = expected.size()
	report["catalog_actual_count"] = definitions.size()
	report["required_sequence_ids"] = required
	report["rollout_statuses"] = status_rows
	report["failures"] = failures
	report["ok"] = failures.is_empty()
	return report


static func _signature_tokens(value: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	_collect_signature_tokens(DefaultOperationRegistryScript.canonical_variant(value), result, "", 0, [])
	return result


static func _collect_signature_tokens(value: Variant, result: Dictionary, path: String, depth: int, ancestors: Array) -> void:
	if depth > MAX_DATA_DEPTH:
		result["%s=<depth-limit>" % path] = true
		return
	if typeof(value) in [TYPE_DICTIONARY, TYPE_ARRAY]:
		for ancestor in ancestors:
			if is_same(ancestor, value):
				result["%s=<cycle>" % path] = true
				return
		ancestors = ancestors.duplicate(false)
		ancestors.append(value)
	if typeof(value) == TYPE_DICTIONARY:
		for key_value in DefaultOperationRegistryScript.sorted_keys(value as Dictionary):
			_collect_signature_tokens((value as Dictionary).get(key_value), result, "%s/%s" % [path, str(key_value)], depth + 1, ancestors)
	elif typeof(value) == TYPE_ARRAY:
		for index in range((value as Array).size()):
			_collect_signature_tokens((value as Array)[index], result, "%s/%d" % [path, index], depth + 1, ancestors)
	else:
		result["%s=%s" % [path, str(value)]] = true
