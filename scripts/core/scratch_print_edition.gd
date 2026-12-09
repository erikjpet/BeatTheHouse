extends RefCounted

const NORMAL := "Normal"
const ALTERNATE := "Alternate"
const FIRST := "First Edition"
const ORIGINAL := "Original"
const CURRENT := [NORMAL, ALTERNATE, FIRST]

# These names are part of durable binder keys, catalog IDs and market streams.
const SAVED_NAMES := {NORMAL: "Blue", ALTERNATE: "Copper", FIRST: "Ivory"}
const LEGACY_NAMES := {"Blue": NORMAL, "Copper": ALTERNATE, "Ivory": FIRST}


static func canonical(edition: String) -> String:
	return LEGACY_NAMES.get(edition, edition)


static func of(item: Dictionary) -> String:
	return canonical(str(item.get("edition", ORIGINAL)))


static func saved_name(edition: String) -> String:
	return SAVED_NAMES.get(edition, edition)


static func from_roll(roll: int) -> String:
	var percentile := posmod(roll, 100)
	if percentile < 80:
		return NORMAL
	if percentile < 95:
		return ALTERNATE
	return FIRST


static func for_seed(seed_key: String) -> String:
	return from_roll((seed_key + "/edition").sha256_text().left(8).hex_to_int())
