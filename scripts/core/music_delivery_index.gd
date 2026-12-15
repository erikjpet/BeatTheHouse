class_name MusicDeliveryIndex
extends RefCounted

# Runtime playback consumes manifest entries produced from this index; it never scans music folders in
# a frame callback.

const DEFAULT_CLASSIFICATION_ALIASES := {
	"Chords": "pad",
	"Bass": "bass",
	"Lead": "lead",
	"DrumsLow": "drums_low",
	"DrumsHigh": "drums_high",
	"Tension": "tension",
	"Texture": "texture",
	"Fill": "fill",
	"Stinger": "stinger",
}


static func parse_filename(filename: String, classification_aliases: Dictionary = {}) -> Dictionary:
	var original := filename.strip_edges()
	if original.is_empty():
		return _failure(original, "filename is empty")
	if not original.to_lower().ends_with(".wav"):
		return _failure(original, "file extension must be .wav (case-insensitive)")
	var basename := original.left(original.length() - 4)
	var parts := basename.split("_", false)
	if parts.size() != 4:
		return _failure(original, "expected Environment_Classification_Instrument_PatternNumber.wav")
	var environment := str(parts[0]).strip_edges()
	var classification := str(parts[1]).strip_edges()
	var instrument := str(parts[2]).strip_edges()
	var pattern_text := str(parts[3]).strip_edges()
	if not _is_stable_token(environment):
		return _failure(original, "Environment must contain only letters and numbers")
	if not _is_stable_token(classification):
		return _failure(original, "Classification must contain only letters and numbers")
	if not _is_stable_token(instrument):
		return _failure(original, "Instrument must be a stable letters-and-numbers ID")
	if not pattern_text.is_valid_int() or int(pattern_text) <= 0:
		return _failure(original, "PatternNumber must be a positive integer")
	var aliases := DEFAULT_CLASSIFICATION_ALIASES.duplicate(true)
	for key_value in classification_aliases.keys():
		aliases[str(key_value)] = str(classification_aliases.get(key_value, "")).strip_edges()
	var canonical_classification := _matching_alias_key(classification, aliases)
	if canonical_classification.is_empty():
		return _failure(original, "unknown Classification '%s'" % classification)
	var role := str(aliases.get(canonical_classification, "")).strip_edges()
	if role.is_empty():
		return _failure(original, "Classification '%s' has an empty role mapping" % classification)
	var pattern_number := int(pattern_text)
	var semantic_id := "%s:%s:%s:%d" % [environment.to_lower(), role, instrument.to_lower(), pattern_number]
	return {
		"ok": true,
		"original_filename": original,
		"environment": environment,
		"classification": canonical_classification,
		"instrument": instrument,
		"pattern_number": pattern_number,
		"role": role,
		"kind": "one_shot" if role == "fill" or role == "stinger" else "loop_stem",
		"semantic_id": semantic_id,
		"variant_id": "%s_%s_%d" % [role, instrument.to_snake_case(), pattern_number],
		"error": "",
	}


static func _matching_alias_key(classification: String, aliases: Dictionary) -> String:
	for key_value in aliases.keys():
		var key := str(key_value)
		if key.to_lower() == classification.to_lower():
			return key
	return ""


static func _is_stable_token(value: String) -> bool:
	if value.is_empty():
		return false
	for index in range(value.length()):
		var code := value.unicode_at(index)
		if not (code >= 48 and code <= 57) and not (code >= 65 and code <= 90) and not (code >= 97 and code <= 122):
			return false
	return true


static func _failure(filename: String, reason: String) -> Dictionary:
	return {
		"ok": false,
		"original_filename": filename,
		"error": reason,
	}
