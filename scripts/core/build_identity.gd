class_name BuildIdentity
extends RefCounted


const PersistencePathsScript := preload("res://scripts/core/persistence/persistence_paths.gd")
const MANIFEST_PATH := "res://build_manifest.json"
const NEXT_WEB_PATH := "/p/beat-the-house/play/dev/"
const REQUIRED_FIELDS := [
	"build_version",
	"source_commit",
	"source_tree",
	"dirty_state_digest",
	"engine_sha256",
	"export_presets_sha256",
	"platform",
	"native_library_sha256",
]

static var _manifest_loaded := false
static var _manifest_cache: Dictionary = {}


static func manifest() -> Dictionary:
	if _manifest_loaded:
		return _manifest_cache.duplicate(true)
	_manifest_loaded = true
	_manifest_cache = {}
	if not FileAccess.file_exists(MANIFEST_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		_manifest_cache = (parsed as Dictionary).duplicate(true)
	return _manifest_cache.duplicate(true)


static func manifest_is_valid(value: Dictionary = {}) -> bool:
	var candidate := value if not value.is_empty() else manifest()
	if str(candidate.get("schema", "")) != "beat_the_house.build_manifest/v1":
		return false
	for field in REQUIRED_FIELDS:
		if str(candidate.get(field, "")).strip_edges().is_empty():
			return false
	return true


static func release_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))


static func is_next_playtest_page(page_path: String) -> bool:
	if not page_path.begins_with(NEXT_WEB_PATH):
		return false
	var value := manifest()
	if not manifest_is_valid(value) or value.get("platform") != "web":
		return false
	var commit := str(value.source_commit)
	if commit.length() != 40 or not commit.is_valid_hex_number(false):
		return false
	if not str(value.build_version).ends_with("-dev+" + commit.left(12)):
		return false
	# The NEXT entry redirects to the immutable directory for this build.
	var directory := NEXT_WEB_PATH + commit + "/"
	return page_path == directory or page_path == directory + "index.html"


# Keep the distribution save namespace and every non-placement debug gate intact.
static func developer_placement_tools_available() -> bool:
	if not PersistencePathsScript.distribution_build():
		return true
	if not OS.has_feature("web"):
		return false
	if JavaScriptBridge.eval("window.isSecureContext && window.top === window", true) != true:
		return false
	return is_lan_next_developer_page(
		str(JavaScriptBridge.eval("window.location.protocol", true)),
		str(JavaScriptBridge.eval("window.location.hostname", true)),
		str(JavaScriptBridge.eval("window.location.port", true)),
		str(JavaScriptBridge.eval("window.location.pathname", true))
	)


static func is_lan_next_developer_page(protocol: String, host: String, port: String, path: String) -> bool:
	# The LAN NEXT preview uses HTTPS on 8443. A mirrored build has the same
	# path and manifest, but its public origin is not a private IPv4 address.
	if protocol != "https:" or port != "8443":
		return false
	var octets := host.split(".")
	if octets.size() != 4:
		return false
	for octet in octets:
		if not octet.is_valid_int() or str(octet.to_int()) != octet or octet.to_int() < 0 or octet.to_int() > 255:
			return false
	var first := octets[0].to_int()
	var second := octets[1].to_int()
	var private_host := first == 10 or (first == 172 and second >= 16 and second <= 31) or (first == 192 and second == 168)
	return private_host and is_next_playtest_page(path)


static func display_version() -> String:
	if _distribution_build() and not manifest_is_valid():
		return "UNBOUND-DISTRIBUTION-BUILD"
	return release_version()


static func telemetry_identity(runtime_options: Dictionary = {}) -> Dictionary:
	var value := manifest()
	if manifest_is_valid(value):
		# Compute the export hash after packaging.
		var export_sha256 := str(value.get("export_identity_sha256", "")).strip_edges()
		if export_sha256.is_empty():
			var runtime_export_sha256 := str(runtime_options.get("bth_perf_export_sha256", "")).strip_edges()
			if runtime_export_sha256.length() == 64 and runtime_export_sha256.is_valid_hex_number(false):
				export_sha256 = runtime_export_sha256.to_lower()
		return {
			"source_commit": str(value.get("source_commit", "")),
			"source_tree": str(value.get("source_tree", "")),
			"dirty_state_digest": str(value.get("dirty_state_digest", "")),
			"export_sha256": export_sha256,
			"build_version": str(value.get("build_version", "")),
			"platform": str(value.get("platform", "")),
			"manifest_schema": str(value.get("schema", "")),
			"identity_source": "embedded_manifest",
		}
	if not _distribution_build():
		return {
			"source_commit": str(runtime_options.get("bth_perf_source_commit", "")),
			"export_sha256": str(runtime_options.get("bth_perf_export_sha256", "")),
			"identity_source": "source_harness",
		}
	return {"source_commit": "", "export_sha256": "", "identity_source": "missing_embedded_manifest"}


static func _distribution_build() -> bool:
	var override := OS.get_environment("BTH_FORCE_DISTRIBUTION_BUILD").strip_edges().to_lower()
	return PersistencePathsScript.distribution_build() or ["1", "true", "yes", "on"].has(override)
