extends ScenarioSequenceSchema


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
