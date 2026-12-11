class_name EnvironmentInstance
extends RefCounted

const PureValueMemo := preload("res://scripts/core/pure_value_memo.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

# One deterministic generated location regardless of venue type. It combines
# archetype content, games/services/items/events, layered scenarios, semantic
# inventory, object manifests, and sealed placement bindings for persistence.

const ScenarioEngineScript := preload("res://scripts/core/scenario_engine.gd")
const ScenarioOperationRegistryScript := preload("res://scripts/core/scenario_operation_registry.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenario_sequence_runtime.gd")
const CrewWorldSequenceAdapterScript := preload("res://scripts/core/crew_world_sequence_adapter.gd")
const EnvironmentSemanticInventoryScript := preload("res://scripts/core/environment_semantic_inventory.gd")
const EnvironmentEventResolverScript := preload("res://scripts/core/environment_event_resolver.gd")
const EnvironmentPlacementScript := preload("res://scripts/core/environment_placement.gd")
const EnvironmentSlotBinderScript := preload("res://scripts/core/environment_slot_binder.gd")
const EnvironmentObjectManifestScript := preload("res://scripts/core/environment_object_manifest.gd")

const GENERATED_LAYOUT_VERSION := 15
const ENVIRONMENT_LAYER_SCHEMA_VERSION := 1
const EMPTY_MUSIC_NOTE := -999
const SALS_PAWN_COUNTER_ID := "sals_pawn_counter"
const PAWN_SHOP_ARCHETYPE_ID := "pawn_shop"

var id: String = ""
var archetype_id: String = ""
var world_node_id: String = ""
var environment_visit_id: String = ""
var night_instance_id: String = ""
var environment_situation_cycle_id: String = ""
var context_instance_id: String = ""
var world_map_travel: bool = false
var kind: String = ""
var display_name: String = ""
var tier: int = 1
var depth: int = 0
var art_key: String = ""
var visual_context: Dictionary = {}
var layout: Dictionary = {}
var object_manifest: Dictionary = {}
var object_manifest_digest: String = ""
var object_manifest_revision: int = 0
# Selected runtime-owned room objects are part of the active environment's
# saveable projection. They are removed from inactive rooms by RunState, but an
# EnvironmentInstance round trip must retain them so its sealed manifest and
# layout can be validated without silently dropping live occupants.
var runtime_object_manifest_entries: Array = []
var security_profile: Dictionary = {}
var music_profile: Dictionary = {}
var economic_profile: Dictionary = {}
var objective_hint: String = ""
var demo_objective: Dictionary = {}
var game_ids: Array = []
var game_states: Dictionary = {}
var room_observers: Dictionary = {}
var event_ids: Array = []
var item_offers: Array = []
var home_profile: Dictionary = {}
var home_containers: Array = []
var home_container_index: int = 0
var home_lost: bool = false
var parent_archetype: String = ""
var service_ids: Array = []
var lender_hooks: Array = []
var suspicion_cues: Array = []
var travel_hooks: Array = []
var next_archetypes: Array = []
var object_fixtures: Array = []
var semantic_anchors: Dictionary = {}
var semantic_zones: Dictionary = {}
var semantic_actors: Array = []
var local_narrative_flags: Dictionary = {}
var mood: String = ""
var turns: int = 0
var resolved_event_ids: Array = []
var travel_locked_actions: int = 0
var travel_lock_remaining: int = 0
var scenario_state: Dictionary = {}
var scenario_patron_ids: Array = []
var scenario_staff_ids: Array = []
var scenario_game_modifiers: Dictionary = {}
var scenario_presentation: Dictionary = {}
var scenario_exclusive_opportunity: Dictionary = {}
var scenario_hook_flags: Dictionary = {}
var scenario_semantic_inventory_version: int = 0
var scenario_semantic_digest: String = ""
var scenario_sequence_state: Dictionary = {}
var scenario_sequence_migration_error: String = ""
var scenario_sequence_projection: Dictionary = {}
var scenario_render_snapshot: Dictionary = {}
var scenario_sequence_migration: Dictionary = {}
var scenario_sequence_base_game_ids: Array = []
var scenario_sequence_base_service_ids: Array = []
var scenario_sequence_base_travel_hooks: Array = []
var scenario_sequence_base_game_modifiers: Dictionary = {}
var scenario_event_choices: Dictionary = {}
var world_sequence_instances: Dictionary = {}
var environment_layer_schema_version: int = 0
var current_layer_id: String = ""
var default_layer_id: String = ""
var layer_ids: Array = []
var layer_display_name: String = ""
var layer_transitions: Array = []
var layer_discovery: Dictionary = {}
var layer_states: Dictionary = {}
var layer_ambient_lines: Array = []
var layer_ambient_label: String = ""
var layer_ambient_prop: String = ""
var layer_ambient_rotate_actions: int = 1
var layer_ambient_index: int = 0
var layer_ambient_line: String = ""


# Builds one environment from an archetype and content library.
static func from_archetype(archetype: Dictionary, p_depth: int, rng: RngStream, library: ContentLibrary = null, challenge_config: Dictionary = {}, selected_scenario: Dictionary = {}) -> EnvironmentInstance:
	return from_archetype_in_steps.call(archetype, p_depth, rng, library, challenge_config, selected_scenario)


static func from_archetype_in_steps(archetype: Dictionary, p_depth: int, rng: RngStream, library: ContentLibrary, challenge_config: Dictionary, selected_scenario: Dictionary, frame_boundary: Signal = Signal()) -> EnvironmentInstance:
	if _is_layered_archetype(archetype):
		return await _from_layered_archetype(archetype, p_depth, rng, library, challenge_config, selected_scenario, frame_boundary)
	if library != null:
		archetype = library.environment_archetype_for_challenge(archetype, challenge_config)
	# Sequence definitions also publish their own schema_version. Runtime scenario
	# state is identified by its progress fields; treating every versioned
	# definition as state discards its legacy mutations before room generation.
	var selected_is_state := selected_scenario.has("phase_index") or selected_scenario.has("phase_action_counter")
	var selected_state := ScenarioEngineScript.normalize_state(selected_scenario) if selected_is_state else ScenarioEngineScript.initial_state(selected_scenario)
	if not selected_state.is_empty():
		archetype = ScenarioEngineScript.apply_to_archetype(archetype, selected_state)
	var environment := EnvironmentInstance.new()
	environment.depth = p_depth
	environment.tier = int(archetype.get("tier", 1))
	environment.kind = archetype.get("kind", "unknown")
	environment.archetype_id = archetype.get("id", "unknown")
	# Legacy travel still needs a stable physical-node identity. World-map
	# generation replaces this with the concrete node id before installation.
	environment.world_node_id = environment.archetype_id
	environment.id = "%s_%03d" % [environment.archetype_id, p_depth + 1]
	environment.display_name = _build_name(archetype, rng)
	environment.art_key = _art_key(archetype)
	environment.visual_context = _simulation_visual_context(archetype, environment.art_key)
	environment.layout = _generated_layout_variant(archetype, rng.fork("layout:%s" % environment.id))
	environment.security_profile = JsonCoerceScript._copy_dict(archetype.get("security_profile", {}))
	environment.music_profile = _generated_music_profile(archetype, environment, rng)
	environment.economic_profile = JsonCoerceScript._copy_dict(archetype.get("economic_profile", {}))
	environment.objective_hint = str(archetype.get("objective_hint", ""))
	environment.demo_objective = JsonCoerceScript._copy_dict(archetype.get("demo_objective", {}))
	environment.game_ids = _pick_room_games(archetype, library, challenge_config, rng)
	environment.game_states = {}
	environment.event_ids = _pick_events(archetype, rng.fork("events:%s" % environment.id), library)
	if not selected_state.is_empty() and ScenarioEngineScript.SequenceSchemaScript.is_sequence(selected_scenario):
		environment.scenario_event_choices = EnvironmentSemanticInventoryScript.event_choice_index(environment.event_ids, library)
	environment.item_offers = _build_offers(archetype, rng, library, challenge_config)
	for scenario_offer_value in JsonCoerceScript._copy_array(archetype.get("scenario_item_offers", [])):
		if typeof(scenario_offer_value) != TYPE_DICTIONARY:
			continue
		var scenario_offer := (scenario_offer_value as Dictionary).duplicate(true)
		var scenario_item_id := str(scenario_offer.get("id", "")).strip_edges()
		if scenario_item_id.is_empty():
			continue
		for offer_index in range(environment.item_offers.size() - 1, -1, -1):
			if typeof(environment.item_offers[offer_index]) == TYPE_DICTIONARY and str((environment.item_offers[offer_index] as Dictionary).get("id", "")) == scenario_item_id:
				environment.item_offers.remove_at(offer_index)
		environment.item_offers.append(scenario_offer)
	environment.home_profile = JsonCoerceScript._copy_dict(archetype.get("home_profile", {}))
	environment.home_containers = []
	environment.parent_archetype = str(archetype.get("parent_archetype", ""))
	environment.service_ids = JsonCoerceScript._copy_array(archetype.get("service_pool", []))
	environment.lender_hooks = _pick_lenders(archetype, rng.fork("lenders:%s" % environment.id))
	var base_placement_hints := _base_placement_hints(environment.to_dict(), library)
	if not base_placement_hints.is_empty():
		environment.layout["object_placement_hints"] = base_placement_hints
	environment.suspicion_cues = JsonCoerceScript._copy_array(archetype.get("suspicion_cues", environment.security_profile.get("visible_cues", [])))
	environment.travel_hooks = JsonCoerceScript._copy_array(archetype.get("travel_hooks", []))
	environment.next_archetypes = JsonCoerceScript._copy_array(archetype.get("next_archetypes", []))
	environment.object_fixtures = JsonCoerceScript._copy_array(archetype.get("object_fixtures", []))
	# Semantic zones are authored base-room authority. Keep them on every room so
	# a world sequence mounted after generation can prove its physical zone.
	environment.semantic_zones = JsonCoerceScript._copy_dict(archetype.get("semantic_zones", {}))
	# Expanded anchors and actors belong to an installed room sequence. Keep
	# legacy no-sequence room snapshots compact unless that catalog is active.
	if not selected_state.is_empty():
		environment.semantic_anchors = JsonCoerceScript._copy_dict(archetype.get("semantic_anchors", {}))
		environment.semantic_actors = JsonCoerceScript._copy_array(archetype.get("semantic_actors", []))
	var rare_route_rng := rng.fork("rare_next:%s" % environment.id)
	_append_rare_archetypes(environment.next_archetypes, archetype, rare_route_rng)
	environment.local_narrative_flags = JsonCoerceScript._copy_dict(archetype.get("local_narrative_flags", {}))
	environment.mood = rng.pick(archetype.get("moods", ["watchful"]), "watchful")
	environment.travel_locked_actions = maxi(0, int(archetype.get("travel_locked_actions", 0)))
	environment.travel_lock_remaining = environment.travel_locked_actions
	environment.scenario_patron_ids = JsonCoerceScript._copy_array(archetype.get("scenario_patron_ids", []))
	environment.scenario_staff_ids = JsonCoerceScript._copy_array(archetype.get("scenario_staff_ids", []))
	environment.scenario_game_modifiers = JsonCoerceScript._copy_dict(archetype.get("scenario_game_modifiers", {}))
	environment.scenario_presentation = JsonCoerceScript._copy_dict(archetype.get("scenario_presentation", {}))
	environment.scenario_exclusive_opportunity = JsonCoerceScript._copy_dict(archetype.get("scenario_exclusive_opportunity", {}))
	environment.scenario_hook_flags = JsonCoerceScript._copy_dict(archetype.get("scenario_hook_flags", {}))
	var construction_render_snapshot: Dictionary = {}
	if not selected_state.is_empty():
		environment.scenario_state = selected_state
		var scenario_environment := environment.to_dict()
		# Layer metadata is finalized by _apply_layer_metadata after flat generation,
		# but scenario attachment must know the physical floor before it decides
		# whether to install room-local mutations and sequence visuals.
		if archetype.has("current_layer_id"):
			scenario_environment["current_layer_id"] = str(archetype.get("current_layer_id", "")).strip_edges()
		ScenarioEngineScript.attach_to_environment(scenario_environment, selected_state, selected_scenario)
		construction_render_snapshot = JsonCoerceScript._copy_dict(scenario_environment.get("scenario_render_snapshot", {}))
		if not frame_boundary.is_null():
			await frame_boundary
		environment = from_dict(scenario_environment)
	var finalized_environment_data := environment.to_dict()
	# Renderer snapshots are deliberately non-durable, so from_dict strips the
	# fresh attachment snapshot. Reinsert that trusted construction-only authority
	# for the final library-backed manifest/layout pass. The manifest produced by
	# that internal from_dict pass is likewise only a libraryless provisional
	# projection; remove it so refreshed catalog hints and the trusted snapshot are
	# sealed together as one fresh authority. Neither transient input is copied
	# back onto the saveable EnvironmentInstance below.
	if not selected_state.is_empty():
		finalized_environment_data.erase("object_manifest")
		finalized_environment_data.erase("object_manifest_digest")
		finalized_environment_data.erase("object_manifest_revision")
	if not construction_render_snapshot.is_empty():
		finalized_environment_data["scenario_render_snapshot"] = construction_render_snapshot
	if not frame_boundary.is_null():
		await frame_boundary
	environment.layout = await ensure_generated_layout_in_steps(finalized_environment_data, library, {}, frame_boundary)
	environment.object_manifest = JsonCoerceScript._copy_dict(finalized_environment_data.get("object_manifest", {}))
	environment.object_manifest_digest = str(environment.object_manifest.get("digest", ""))
	environment.object_manifest_revision = maxi(0, int(environment.object_manifest.get("revision", 0)))
	return environment


# Generates the exact fields shown by a travel scout while preserving the RNG
# sequence used by full room generation. Presentation layout, events, semantic
# inventories, and machine state are intentionally outside this projection.
static func travel_preview_from_archetype(archetype: Dictionary, p_depth: int, rng: RngStream, library: ContentLibrary = null, challenge_config: Dictionary = {}, selected_scenario: Dictionary = {}) -> Dictionary:
	if _is_layered_archetype(archetype):
		var layers := JsonCoerceScript._copy_dict(archetype.get("layers", {}))
		var layer_ids := JsonCoerceScript._string_array(layers.keys())
		if layer_ids.is_empty():
			return {}
		var configured_default := str(archetype.get("default_layer_id", layer_ids[0])).strip_edges()
		var modifiers := JsonCoerceScript._copy_dict(challenge_config.get("modifiers", {}))
		var overrides := JsonCoerceScript._copy_dict(modifiers.get("environment_layer_overrides", {}))
		var default_id := str(overrides.get(str(archetype.get("id", "")), configured_default)).strip_edges()
		if not layer_ids.has(default_id):
			default_id = configured_default if layer_ids.has(configured_default) else str(layer_ids[0])
		var primary_id := str(archetype.get("compatibility_primary_layer_id", default_id)).strip_edges()
		if not layer_ids.has(primary_id):
			primary_id = default_id
		# Full generation forks every non-primary floor before generating the
		# primary one. A scout only renders the configured active floor, so select
		# that same stream without materializing the other layer states.
		var layer_rng := rng if default_id == primary_id else rng.fork("environment_layer:%s:%s" % [str(archetype.get("id", "")), default_id])
		return travel_preview_from_archetype(_archetype_for_layer(archetype, default_id), p_depth, layer_rng, library, challenge_config, selected_scenario)
	if library != null:
		archetype = library.environment_archetype_for_challenge(archetype, challenge_config)
	var selected_is_state := selected_scenario.has("phase_index") or selected_scenario.has("phase_action_counter")
	var selected_state := ScenarioEngineScript.normalize_state(selected_scenario) if selected_is_state else ScenarioEngineScript.initial_state(selected_scenario)
	if not selected_state.is_empty():
		archetype = ScenarioEngineScript.apply_to_archetype(archetype, selected_state)
	var environment := EnvironmentInstance.new()
	environment.depth = p_depth
	environment.tier = int(archetype.get("tier", 1))
	environment.kind = str(archetype.get("kind", "unknown"))
	environment.archetype_id = str(archetype.get("id", "unknown"))
	environment.id = "%s_%03d" % [environment.archetype_id, p_depth + 1]
	# Name and generated music precede games/offers on the authoritative stream.
	# Compute them even though the route card does not render either value.
	_build_name(archetype, rng)
	_generated_music_profile(archetype, environment, rng)
	var game_ids := _pick_room_games(archetype, library, challenge_config, rng)
	# attach_to_environment materializes a scenario's exclusive game after base
	# selection. Mirror that one player-visible delta without constructing the
	# complete semantic environment.
	var exclusive_opportunity := JsonCoerceScript._copy_dict(archetype.get("scenario_exclusive_opportunity", {}))
	var exclusive_game_id := str(exclusive_opportunity.get("game_id", "")).strip_edges()
	if not exclusive_game_id.is_empty() and not game_ids.has(exclusive_game_id):
		game_ids.append(exclusive_game_id)
	var item_offers := _build_offers(archetype, rng, library, challenge_config)
	for scenario_offer_value in JsonCoerceScript._copy_array(archetype.get("scenario_item_offers", [])):
		if typeof(scenario_offer_value) != TYPE_DICTIONARY:
			continue
		var scenario_offer := (scenario_offer_value as Dictionary).duplicate(true)
		var scenario_item_id := str(scenario_offer.get("id", "")).strip_edges()
		if scenario_item_id.is_empty():
			continue
		for offer_index in range(item_offers.size() - 1, -1, -1):
			if typeof(item_offers[offer_index]) == TYPE_DICTIONARY and str((item_offers[offer_index] as Dictionary).get("id", "")) == scenario_item_id:
				item_offers.remove_at(offer_index)
		item_offers.append(scenario_offer)
	return {
		"tier": environment.tier,
		"kind": environment.kind,
		"game_ids": game_ids,
		"service_ids": JsonCoerceScript._copy_array(archetype.get("service_pool", [])),
		"lender_hooks": _pick_lenders(archetype, rng.fork("lenders:%s" % environment.id)),
		"item_offers": item_offers,
		"travel_locked_actions": maxi(0, int(archetype.get("travel_locked_actions", 0))),
	}


# Restores a generated environment from saveable data.
static func from_dict(data: Dictionary) -> EnvironmentInstance:
	var environment := EnvironmentInstance.new()
	environment.id = str(data.get("id", ""))
	environment.archetype_id = str(data.get("archetype_id", ""))
	environment.world_node_id = str(data.get("world_node_id", environment.archetype_id)).strip_edges()
	environment.environment_visit_id = str(data.get("environment_visit_id", "")).strip_edges()
	environment.night_instance_id = str(data.get("night_instance_id", "")).strip_edges()
	environment.environment_situation_cycle_id = str(data.get("environment_situation_cycle_id", "")).strip_edges()
	environment.context_instance_id = str(data.get("context_instance_id", "")).strip_edges()
	environment.world_map_travel = bool(data.get("world_map_travel", false))
	environment.kind = str(data.get("kind", ""))
	environment.display_name = str(data.get("display_name", ""))
	environment.tier = int(data.get("tier", 1))
	environment.depth = int(data.get("depth", 0))
	environment.art_key = str(data.get("art_key", JsonCoerceScript._copy_dict(data.get("visual_context", {})).get("art_key", "")))
	environment.visual_context = _strip_presentation_paths(JsonCoerceScript._copy_dict(data.get("visual_context", {})), environment.art_key)
	environment.layout = ensure_generated_layout(data)
	environment.runtime_object_manifest_entries = JsonCoerceScript._copy_array(data.get("runtime_object_manifest_entries", []))
	environment.security_profile = JsonCoerceScript._copy_dict(data.get("security_profile", {}))
	environment.music_profile = JsonCoerceScript._copy_dict(data.get("music_profile", {}))
	environment.economic_profile = JsonCoerceScript._copy_dict(data.get("economic_profile", {}))
	environment.objective_hint = str(data.get("objective_hint", ""))
	environment.demo_objective = JsonCoerceScript._copy_dict(data.get("demo_objective", {}))
	environment.game_ids = JsonCoerceScript._copy_array(data.get("game_ids", []))
	environment.game_states = JsonCoerceScript._copy_dict(data.get("game_states", {}))
	environment.room_observers = JsonCoerceScript._copy_dict(data.get("room_observers", {}))
	environment.event_ids = JsonCoerceScript._copy_array(data.get("event_ids", []))
	environment.item_offers = JsonCoerceScript._copy_array(data.get("item_offers", []))
	environment.home_profile = JsonCoerceScript._copy_dict(data.get("home_profile", {}))
	environment.home_containers = JsonCoerceScript._copy_array(data.get("home_containers", []))
	environment.home_container_index = maxi(0, int(data.get("home_container_index", 0)))
	environment.home_lost = bool(data.get("home_lost", false))
	environment.parent_archetype = str(data.get("parent_archetype", ""))
	environment.service_ids = JsonCoerceScript._copy_array(data.get("service_ids", []))
	environment.lender_hooks = JsonCoerceScript._copy_array(data.get("lender_hooks", []))
	environment.suspicion_cues = JsonCoerceScript._copy_array(data.get("suspicion_cues", []))
	environment.travel_hooks = JsonCoerceScript._copy_array(data.get("travel_hooks", []))
	environment.next_archetypes = JsonCoerceScript._copy_array(data.get("next_archetypes", []))
	environment.object_fixtures = JsonCoerceScript._copy_array(data.get("object_fixtures", []))
	environment.semantic_anchors = JsonCoerceScript._copy_dict(data.get("semantic_anchors", {}))
	environment.semantic_zones = JsonCoerceScript._copy_dict(data.get("semantic_zones", {}))
	environment.semantic_actors = JsonCoerceScript._copy_array(data.get("semantic_actors", []))
	environment.local_narrative_flags = JsonCoerceScript._copy_dict(data.get("local_narrative_flags", {}))
	environment.mood = str(data.get("mood", ""))
	environment.turns = int(data.get("turns", 0))
	environment.resolved_event_ids = JsonCoerceScript._copy_array(data.get("resolved_event_ids", []))
	environment.travel_locked_actions = maxi(0, int(data.get("travel_locked_actions", 0)))
	environment.travel_lock_remaining = maxi(0, int(data.get("travel_lock_remaining", environment.travel_locked_actions)))
	environment.scenario_state = ScenarioEngineScript.normalize_state(data.get("scenario_state", {}))
	environment.scenario_patron_ids = JsonCoerceScript._copy_array(data.get("scenario_patron_ids", []))
	environment.scenario_staff_ids = JsonCoerceScript._copy_array(data.get("scenario_staff_ids", []))
	environment.scenario_game_modifiers = JsonCoerceScript._copy_dict(data.get("scenario_game_modifiers", {}))
	environment.scenario_presentation = JsonCoerceScript._copy_dict(data.get("scenario_presentation", {}))
	environment.scenario_exclusive_opportunity = JsonCoerceScript._copy_dict(data.get("scenario_exclusive_opportunity", {}))
	environment.scenario_hook_flags = JsonCoerceScript._copy_dict(data.get("scenario_hook_flags", {}))
	var semantic_inventory_version := maxi(0, int(data.get("scenario_semantic_inventory_version", 0)))
	var semantic_digest := str(data.get("scenario_semantic_digest", "")).strip_edges()
	if semantic_inventory_version > 0 and not semantic_digest.is_empty():
		environment.scenario_semantic_inventory_version = semantic_inventory_version
		environment.scenario_semantic_digest = semantic_digest
	var raw_sequence_state: Variant = data.get("scenario_sequence_state", {})
	environment.scenario_sequence_state = _durable_sequence_state(raw_sequence_state)
	environment.scenario_sequence_migration_error = str(data.get("scenario_sequence_migration_error", ""))
	if data.has("scenario_sequence_state") and _persisted_sequence_state_requires_migration(raw_sequence_state, environment.scenario_sequence_state):
		environment.scenario_sequence_migration_error = "Persisted dynamic room sequence state is malformed, unsupported, or overbound; explicit migration is required."
	environment.scenario_sequence_projection = {}
	environment.scenario_render_snapshot = {}
	environment.scenario_sequence_migration = JsonCoerceScript._copy_dict(data.get("scenario_sequence_migration", {}))
	environment.scenario_sequence_base_game_ids = JsonCoerceScript._copy_array(data.get("scenario_sequence_base_game_ids", []))
	environment.scenario_sequence_base_service_ids = JsonCoerceScript._copy_array(data.get("scenario_sequence_base_service_ids", []))
	environment.scenario_sequence_base_travel_hooks = JsonCoerceScript._copy_array(data.get("scenario_sequence_base_travel_hooks", []))
	environment.scenario_sequence_base_game_modifiers = JsonCoerceScript._copy_dict(data.get("scenario_sequence_base_game_modifiers", {}))
	environment.scenario_event_choices = {}
	environment.world_sequence_instances = CrewWorldSequenceAdapterScript.durable_container(data.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {}))
	environment.environment_layer_schema_version = maxi(0, int(data.get("environment_layer_schema_version", 0)))
	environment.current_layer_id = str(data.get("current_layer_id", "")).strip_edges()
	environment.default_layer_id = str(data.get("default_layer_id", "")).strip_edges()
	environment.layer_ids = JsonCoerceScript._string_array(data.get("layer_ids", []))
	environment.layer_display_name = str(data.get("layer_display_name", "")).strip_edges()
	environment.layer_transitions = JsonCoerceScript._copy_array(data.get("layer_transitions", []))
	environment.layer_discovery = JsonCoerceScript._copy_dict(data.get("layer_discovery", {}))
	environment.layer_states = _durable_layer_states(data.get("layer_states", {}))
	environment.layer_ambient_lines = JsonCoerceScript._string_array(data.get("layer_ambient_lines", []))
	environment.layer_ambient_label = str(data.get("layer_ambient_label", "")).strip_edges()
	environment.layer_ambient_prop = str(data.get("layer_ambient_prop", "")).strip_edges()
	environment.layer_ambient_rotate_actions = maxi(1, int(data.get("layer_ambient_rotate_actions", 1)))
	environment.layer_ambient_index = maxi(0, int(data.get("layer_ambient_index", 0)))
	environment.layer_ambient_line = str(data.get("layer_ambient_line", "")).strip_edges()
	var manifest := JsonCoerceScript._copy_dict(data.get("object_manifest", {}))
	if EnvironmentObjectManifestScript.validate(manifest).is_empty():
		environment.object_manifest = manifest
		environment.object_manifest_digest = str(manifest.get("digest", ""))
		environment.object_manifest_revision = maxi(0, int(manifest.get("revision", 0)))
	return environment


# Converts the environment to saveable data.
func to_dict() -> Dictionary:
	var result := {
		"id": id,
		"archetype_id": archetype_id,
		"world_node_id": world_node_id,
		"world_map_travel": world_map_travel,
		"kind": kind,
		"display_name": display_name,
		"tier": tier,
		"depth": depth,
		"art_key": art_key,
		"visual_context": visual_context.duplicate(true),
		"layout": layout.duplicate(true),
		"security_profile": security_profile.duplicate(true),
		"music_profile": music_profile.duplicate(true),
		"economic_profile": economic_profile.duplicate(true),
		"objective_hint": objective_hint,
		"demo_objective": demo_objective.duplicate(true),
		"game_ids": game_ids.duplicate(true),
		"game_states": game_states.duplicate(true),
		"event_ids": event_ids.duplicate(true),
		"item_offers": item_offers.duplicate(true),
		"home_profile": home_profile.duplicate(true),
		"home_containers": home_containers.duplicate(true),
		"home_container_index": home_container_index,
		"home_lost": home_lost,
		"parent_archetype": parent_archetype,
		"service_ids": service_ids.duplicate(true),
		"lender_hooks": lender_hooks.duplicate(true),
		"suspicion_cues": suspicion_cues.duplicate(true),
		"travel_hooks": travel_hooks.duplicate(true),
		"next_archetypes": next_archetypes.duplicate(true),
		"object_fixtures": object_fixtures.duplicate(true),
		"local_narrative_flags": local_narrative_flags.duplicate(true),
		"mood": mood,
		"turns": turns,
		"resolved_event_ids": resolved_event_ids.duplicate(true),
		"travel_locked_actions": travel_locked_actions,
		"travel_lock_remaining": travel_lock_remaining,
	}
	if not object_manifest.is_empty():
		result["object_manifest"] = object_manifest.duplicate(true)
		result["object_manifest_digest"] = object_manifest_digest
		result["object_manifest_revision"] = object_manifest_revision
	if not room_observers.is_empty():
		result["room_observers"] = room_observers.duplicate(true)
	if not runtime_object_manifest_entries.is_empty():
		result["runtime_object_manifest_entries"] = runtime_object_manifest_entries.duplicate(true)
	if not scenario_state.is_empty():
		result["scenario_state"] = scenario_state.duplicate(true)
		result["scenario_id"] = str(scenario_state.get("id", ""))
		result["scenario_phase_index"] = int(scenario_state.get("phase_index", 0))
		result["scenario_phase_action_counter"] = int(scenario_state.get("phase_action_counter", 0))
		result["scenario_patron_ids"] = scenario_patron_ids.duplicate(true)
		result["scenario_staff_ids"] = scenario_staff_ids.duplicate(true)
		result["scenario_game_modifiers"] = scenario_game_modifiers.duplicate(true)
		result["scenario_presentation"] = scenario_presentation.duplicate(true)
		result["scenario_exclusive_opportunity"] = scenario_exclusive_opportunity.duplicate(true)
		result["scenario_hook_flags"] = scenario_hook_flags.duplicate(true)
	var sequence_migration_error := scenario_sequence_migration_error
	if not scenario_sequence_state.is_empty():
		var durable_sequence_state := _durable_sequence_state(scenario_sequence_state)
		if _persisted_sequence_state_requires_migration(scenario_sequence_state, durable_sequence_state):
			sequence_migration_error = "Persisted dynamic room sequence state is malformed, unsupported, or overbound; explicit migration is required."
		else:
			result["scenario_sequence_state"] = durable_sequence_state
		result["scenario_sequence_base_game_ids"] = scenario_sequence_base_game_ids.duplicate(true)
		result["scenario_sequence_base_service_ids"] = scenario_sequence_base_service_ids.duplicate(true)
		result["scenario_sequence_base_travel_hooks"] = scenario_sequence_base_travel_hooks.duplicate(true)
		result["scenario_sequence_base_game_modifiers"] = scenario_sequence_base_game_modifiers.duplicate(true)
	if not scenario_sequence_migration.is_empty():
		result["scenario_sequence_migration"] = scenario_sequence_migration.duplicate(true)
	if not sequence_migration_error.is_empty(): result["scenario_sequence_migration_error"] = sequence_migration_error
	if not world_sequence_instances.is_empty():
		result[CrewWorldSequenceAdapterScript.CONTAINER_KEY] = CrewWorldSequenceAdapterScript.durable_container(world_sequence_instances)
	if scenario_semantic_inventory_version > 0 and not scenario_semantic_digest.strip_edges().is_empty():
		result["scenario_semantic_inventory_version"] = scenario_semantic_inventory_version
		result["scenario_semantic_digest"] = scenario_semantic_digest.strip_edges()
	if not semantic_anchors.is_empty(): result["semantic_anchors"] = semantic_anchors.duplicate(true)
	if not semantic_zones.is_empty(): result["semantic_zones"] = semantic_zones.duplicate(true)
	if not semantic_actors.is_empty(): result["semantic_actors"] = semantic_actors.duplicate(true)
	if not environment_visit_id.is_empty() or not night_instance_id.is_empty() or not context_instance_id.is_empty():
		result["environment_visit_id"] = environment_visit_id
		result["night_instance_id"] = night_instance_id
		result["context_instance_id"] = context_instance_id
	if not environment_situation_cycle_id.is_empty(): result["environment_situation_cycle_id"] = environment_situation_cycle_id
	if environment_layer_schema_version > 0 and not current_layer_id.is_empty():
		result["environment_layer_schema_version"] = environment_layer_schema_version
		result["current_layer_id"] = current_layer_id
		result["default_layer_id"] = default_layer_id
		result["layer_ids"] = layer_ids.duplicate(true)
		result["layer_display_name"] = layer_display_name
		result["layer_transitions"] = layer_transitions.duplicate(true)
		result["layer_discovery"] = layer_discovery.duplicate(true)
		result["layer_states"] = _durable_layer_states(layer_states)
		result["layer_ambient_lines"] = layer_ambient_lines.duplicate(true)
		result["layer_ambient_label"] = layer_ambient_label
		result["layer_ambient_prop"] = layer_ambient_prop
		result["layer_ambient_rotate_actions"] = layer_ambient_rotate_actions
		result["layer_ambient_index"] = layer_ambient_index
		result["layer_ambient_line"] = layer_ambient_line
	return result


static func _durable_sequence_state(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY: return {}
	if (value as Dictionary).is_empty(): return {}
	if not ScenarioOperationRegistryScript.validate_bounded_variant("persisted environment scenario sequence state", value).is_empty(): return {}
	if not ScenarioSequenceRuntimeScript._persisted_collections_within_limits(value as Dictionary): return {}
	var state := (value as Dictionary).duplicate(true)
	var semantic := JsonCoerceScript._copy_dict(state.get("semantic_state", {}))
	for key in ["target_inventory", "declared_targets", "base_interactions", "event_choices", "scene_objects", "interactions", "actors", "services", "games", "routes", "transition_queue", "tombstones"]: semantic.erase(key)
	state["semantic_state"] = semantic
	state.erase("resolved_branches")
	state.erase("resolved_outcomes")
	return state


static func _persisted_sequence_state_requires_migration(raw_value: Variant, durable_state: Dictionary) -> bool:
	if typeof(raw_value) != TYPE_DICTIONARY or durable_state.is_empty(): return true
	var raw := raw_value as Dictionary
	return typeof(raw.get("schema_version")) != TYPE_INT \
		or int(raw.get("schema_version", 0)) != ScenarioSequenceRuntimeScript.STATE_SCHEMA_VERSION \
		or typeof(raw.get("scenario_id")) != TYPE_STRING \
		or str(raw.get("scenario_id", "")).strip_edges().is_empty()


static func _durable_layer_states(value: Variant) -> Dictionary:
	var result: Dictionary = {}
	for layer_id_value in JsonCoerceScript._copy_dict(value).keys():
		var body := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(value).get(layer_id_value, {})).duplicate(true)
		# Base/live producer context belongs to the ephemeral proof. The separately
		# named sealed context is durable rebuild authority and remains in layer state.
		for key in ["scenario_semantic_ready", "scenario_semantic_inventory", "scenario_semantic_action_digest", "scenario_base_interactions", "scenario_base_actors", "scenario_base_producer_context", "scenario_event_choices", "scenario_sequence_projection", "scenario_sequence_lifecycle_errors", "scenario_live_producer_projection"]: body.erase(key)
		if body.has(CrewWorldSequenceAdapterScript.CONTAINER_KEY):
			var world_instances := CrewWorldSequenceAdapterScript.durable_container(body.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {}))
			if world_instances.is_empty(): body.erase(CrewWorldSequenceAdapterScript.CONTAINER_KEY)
			else: body[CrewWorldSequenceAdapterScript.CONTAINER_KEY] = world_instances
		if body.has("scenario_sequence_state"):
			var raw_sequence_state: Variant = body.get("scenario_sequence_state", {})
			var durable := _durable_sequence_state(raw_sequence_state)
			if _persisted_sequence_state_requires_migration(raw_sequence_state, durable):
				body.erase("scenario_sequence_state")
				body["scenario_sequence_migration_error"] = "Persisted dynamic room sequence state is malformed, unsupported, or overbound; explicit migration is required."
			else: body["scenario_sequence_state"] = durable
		body.erase("layer_states")
		result[str(layer_id_value)] = body
	return result


# Generates every layer from independent deterministic data while exposing the
# active layer through the unchanged flat environment contract.
static func _from_layered_archetype(archetype: Dictionary, p_depth: int, rng: RngStream, library: ContentLibrary, challenge_config: Dictionary, selected_scenario: Dictionary, frame_boundary: Signal) -> EnvironmentInstance:
	var layers := JsonCoerceScript._copy_dict(archetype.get("layers", {}))
	var ids := JsonCoerceScript._string_array(layers.keys())
	if ids.is_empty():
		return EnvironmentInstance.new()
	var configured_default := str(archetype.get("default_layer_id", ids[0])).strip_edges()
	var modifiers := JsonCoerceScript._copy_dict(challenge_config.get("modifiers", {}))
	var overrides := JsonCoerceScript._copy_dict(modifiers.get("environment_layer_overrides", {}))
	var default_id := str(overrides.get(str(archetype.get("id", "")), configured_default)).strip_edges()
	if not ids.has(default_id):
		default_id = configured_default if ids.has(configured_default) else str(ids[0])
	var discovery := JsonCoerceScript._copy_dict(archetype.get("layer_discovery_defaults", {}))
	discovery[default_id] = true
	var generated_states: Dictionary = {}
	var primary_layer_id := str(archetype.get("compatibility_primary_layer_id", default_id)).strip_edges()
	if not ids.has(primary_layer_id):
		primary_layer_id = default_id
	var forked_rngs: Dictionary = {}
	for layer_id_value in ids:
		var layer_id := str(layer_id_value)
		if layer_id != primary_layer_id:
			forked_rngs[layer_id] = rng.fork("environment_layer:%s:%s" % [str(archetype.get("id", "")), layer_id])
	var generation_order: Array = [primary_layer_id]
	for layer_id_value in ids:
		if str(layer_id_value) != primary_layer_id:
			generation_order.append(str(layer_id_value))
	for layer_id_value in generation_order:
		var layer_id := str(layer_id_value)
		var layer_rng: RngStream = rng if layer_id == primary_layer_id else forked_rngs.get(layer_id) as RngStream
		var flat := _archetype_for_layer(archetype, layer_id)
		if not frame_boundary.is_null() and not generated_states.is_empty():
			await frame_boundary
		var layer_environment := await from_archetype_in_steps(flat, p_depth, layer_rng, library, challenge_config, selected_scenario, frame_boundary)
		var layer_data := layer_environment.to_dict()
		_apply_layer_metadata(layer_data, archetype, layer_id, ids, discovery)
		generated_states[layer_id] = _layer_state_body(layer_data)
	var active_data := JsonCoerceScript._copy_dict(generated_states.get(default_id, {}))
	_apply_layer_metadata(active_data, archetype, default_id, ids, discovery)
	active_data["layer_states"] = generated_states
	active_data["display_name"] = str(archetype.get("display_name", "The Punchline"))
	return from_dict(active_data)


# Generates one missing layer for schema migration without rebuilding the node.
static func from_archetype_layer(archetype: Dictionary, layer_id: String, p_depth: int, rng: RngStream, library: ContentLibrary = null, challenge_config: Dictionary = {}, selected_scenario: Dictionary = {}) -> EnvironmentInstance:
	if not _is_layered_archetype(archetype):
		return from_archetype(archetype, p_depth, rng, library, challenge_config, selected_scenario)
	var layers := JsonCoerceScript._copy_dict(archetype.get("layers", {}))
	var ids := JsonCoerceScript._string_array(layers.keys())
	var clean_layer_id := layer_id.strip_edges()
	if not ids.has(clean_layer_id):
		return EnvironmentInstance.new()
	var flat := _archetype_for_layer(archetype, clean_layer_id)
	var environment := from_archetype(flat, p_depth, rng, library, challenge_config, selected_scenario)
	var data := environment.to_dict()
	var discovery := JsonCoerceScript._copy_dict(archetype.get("layer_discovery_defaults", {}))
	_apply_layer_metadata(data, archetype, clean_layer_id, ids, discovery)
	return from_dict(data)


static func _archetype_for_layer(archetype: Dictionary, layer_id: String) -> Dictionary:
	var result := archetype.duplicate(true)
	var layers := JsonCoerceScript._copy_dict(result.get("layers", {}))
	var overlay := JsonCoerceScript._copy_dict(layers.get(layer_id, {}))
	for key_value in ["layers", "default_layer_id", "layer_discovery_defaults", "compatibility_primary_layer_id", "environment_layer_schema_version"]:
		result.erase(key_value)
	result = _deep_merge(result, overlay)
	result["current_layer_id"] = layer_id
	return result


static func _apply_layer_metadata(target: Dictionary, archetype: Dictionary, layer_id: String, ids: Array, discovery: Dictionary) -> void:
	var layers := JsonCoerceScript._copy_dict(archetype.get("layers", {}))
	var layer := JsonCoerceScript._copy_dict(layers.get(layer_id, {}))
	target["display_name"] = str(archetype.get("display_name", target.get("display_name", "")))
	target["environment_layer_schema_version"] = ENVIRONMENT_LAYER_SCHEMA_VERSION
	target["current_layer_id"] = layer_id
	target["default_layer_id"] = str(archetype.get("default_layer_id", ids[0] if not ids.is_empty() else layer_id))
	target["layer_ids"] = ids.duplicate(true)
	target["layer_display_name"] = str(layer.get("layer_display_name", layer_id.replace("_", " ").capitalize()))
	target["layer_transitions"] = JsonCoerceScript._copy_array(layer.get("layer_transitions", []))
	target["layer_discovery"] = discovery.duplicate(true)
	target["layer_ambient_lines"] = JsonCoerceScript._string_array(layer.get("ambient_lines", []))
	target["layer_ambient_label"] = str(layer.get("ambient_label", "")).strip_edges()
	target["layer_ambient_prop"] = str(layer.get("ambient_prop", "")).strip_edges()
	target["layer_ambient_rotate_actions"] = maxi(1, int(layer.get("ambient_rotate_actions", 1)))
	target["layer_ambient_index"] = 0
	var ambient_lines := JsonCoerceScript._string_array(target.get("layer_ambient_lines", []))
	target["layer_ambient_line"] = str(ambient_lines[0]) if not ambient_lines.is_empty() else ""


static func _layer_state_body(environment: Dictionary) -> Dictionary:
	var result := environment.duplicate(true)
	result.erase("layer_states")
	return result


static func _is_layered_archetype(archetype: Dictionary) -> bool:
	return not JsonCoerceScript._copy_dict(archetype.get("layers", {})).is_empty()


# Ensures a generated environment owns stable object placement keyed by object id.
static func ensure_generated_layout(environment_data: Dictionary, library: ContentLibrary = null, placement_context: Dictionary = {}) -> Dictionary:
	return ensure_generated_layout_in_steps.call(environment_data, library, placement_context)


static func ensure_generated_layout_in_steps(environment_data: Dictionary, library: ContentLibrary = null, placement_context: Dictionary = {}, frame_boundary: Signal = Signal()) -> Dictionary:
	# The physical inventory is sealed before geometry so every binder and caller
	# sees the same zero-RNG source of truth. Dictionary arguments are shared in
	# GDScript, so this also refreshes the caller's durable manifest envelope.
	reconcile_object_manifest(environment_data, library, placement_context)
	if not frame_boundary.is_null():
		await frame_boundary
	var layout := JsonCoerceScript._copy_dict(environment_data.get("layout", {}))
	# Town/scenario modifiers can add catalog objects after the EnvironmentInstance
	# was first built. reconcile_object_manifest refreshed and persisted those
	# hints above, so do not rebuild the full catalog projection a second time.
	var placement_environment := environment_data.duplicate(false)
	placement_environment["layout"] = layout
	var surface_map: Dictionary = placement_context["surface_map"] if placement_context.has("surface_map") else EnvironmentPlacementScript.surface_map(placement_environment)
	# Keep the exact-layout action attachment authority in the durable generated
	# layout as well as the shipping surface map. Scenario actions that borrow a
	# tangible host need this receipt when their sequence reaches aftermath and
	# that host is removed from the room.
	var action_host_ids := JsonCoerceScript._copy_dict(surface_map.get("scenario_instance_action_host_ids", {}))
	if action_host_ids.is_empty():
		layout.erase("scenario_instance_action_host_ids")
	else:
		layout["scenario_instance_action_host_ids"] = action_host_ids
	placement_environment["layout"] = layout
	var active_entries := active_object_manifest_rows(placement_environment)
	var grounding_signature := _grounding_signature(environment_data, layout, active_entries, surface_map)
	var current_slot_map_digest := str(placement_context.get("slot_map_digest", ""))
	if current_slot_map_digest.is_empty():
		current_slot_map_digest = EnvironmentSlotBinderScript.slot_map_digest(surface_map)
	var validation_context := {"surface_map": surface_map, "slot_map_digest": current_slot_map_digest}
	if int(layout.get("generated_object_rect_version", 0)) == GENERATED_LAYOUT_VERSION \
			and str(layout.get("grounding_signature", "")) == grounding_signature \
			and int(layout.get("slot_schema_version", 0)) == EnvironmentSlotBinderScript.SLOT_SCHEMA_VERSION \
			and str(layout.get("slot_map_digest", "")) == current_slot_map_digest:
		var persisted_slot_authority := EnvironmentSlotBinderScript.validate_base_layout_authority(placement_environment, [], false, validation_context)
		if bool(persisted_slot_authority.get("ok", false)):
			return layout
	var room_slot_occupancy: Dictionary = {}
	var binding_result := EnvironmentSlotBinderScript.bind_base_layout(placement_environment, active_entries, room_slot_occupancy, validation_context)
	if not bool(binding_result.get("ok", false)):
		# Family/schema/capacity failures are not valid partial rooms. Preserve the
		# diagnostics, but clear every derived binding and leave the version unset
		# so a corrected authority is rebuilt on the next reconciliation.
		layout["object_rects"] = {}
		layout["slot_bindings"] = {}
		layout["slot_overflow_ids"] = []
		layout["slot_schema_version"] = int(binding_result.get("slot_schema_version", 0))
		layout["slot_map_digest"] = str(binding_result.get("slot_map_digest", ""))
		layout["slot_binding_digest"] = ""
		layout["placement_errors"] = JsonCoerceScript._copy_array(binding_result.get("errors", []))
		layout["placement_warnings"] = JsonCoerceScript._copy_array(binding_result.get("warnings", []))
		layout["generated_object_rect_version"] = 0
		layout["grounding_signature"] = grounding_signature
		return layout
	layout["object_rects"] = JsonCoerceScript._copy_dict(binding_result.get("object_rects", {}))
	layout["slot_bindings"] = JsonCoerceScript._copy_dict(binding_result.get("slot_bindings", {}))
	layout["slot_overflow_ids"] = JsonCoerceScript._copy_array(binding_result.get("overflow_ids", []))
	layout["slot_schema_version"] = int(binding_result.get("slot_schema_version", 0))
	layout["slot_map_digest"] = str(binding_result.get("slot_map_digest", ""))
	layout["slot_binding_digest"] = str(binding_result.get("binding_digest", ""))
	# Legacy recovery diagnostics are removed deliberately. Overflow is a normal,
	# first-class presentation mode and is never an emergency placement fallback.
	layout.erase("placement_classes")
	layout.erase("placement_surfaces")
	layout.erase("placement_errors")
	var placement_warnings := JsonCoerceScript._copy_array(binding_result.get("warnings", []))
	if placement_warnings.is_empty():
		layout.erase("placement_warnings")
	else:
		layout["placement_warnings"] = placement_warnings
	layout.erase("placement_fallback_ids")
	layout["generated_object_rect_version"] = GENERATED_LAYOUT_VERSION
	layout["grounding_signature"] = grounding_signature
	return layout


# Returns the exact scenario action-to-physical-host authority for this room.
# This is deliberately exposed through EnvironmentInstance so RunState does not
# need to introduce another direct placement preload into its dependency graph.
static func scenario_action_host_ids(environment_data: Dictionary) -> Dictionary:
	return JsonCoerceScript._copy_dict(
		EnvironmentPlacementScript.surface_map(environment_data).get("scenario_instance_action_host_ids", {})
	)


# Reconciles the versioned physical-object manifest in place and returns it.
# Selection has already happened by this boundary; this projection consumes no
# RNG and leaves gameplay arrays untouched.
static func reconcile_object_manifest(environment_data: Dictionary, library: ContentLibrary = null, placement_context: Dictionary = {}) -> Dictionary:
	var working := environment_data.duplicate(false)
	var layout := JsonCoerceScript._copy_dict(environment_data.get("layout", {}))
	if library != null:
		var refreshed_hints := _base_placement_hints(environment_data, library)
		if not refreshed_hints.is_empty():
			layout["object_placement_hints"] = refreshed_hints
			# The manifest source seal below includes the placement class derived
			# from these hints. Keep that exact input on the durable environment so
			# later libraryless validation cannot recompute against stale hints.
			environment_data["layout"] = layout.duplicate(true)
	working["layout"] = layout
	var surface_map: Dictionary = placement_context["surface_map"] if placement_context.has("surface_map") else EnvironmentPlacementScript.surface_map(working)
	var entries := _physical_manifest_layout_entries(working, surface_map)
	var manifest := EnvironmentObjectManifestScript.reconcile(
		working,
		entries,
		surface_map,
		JsonCoerceScript._copy_dict(environment_data.get("object_manifest", {}))
	)
	environment_data["object_manifest"] = manifest.duplicate(true)
	environment_data["object_manifest_digest"] = str(manifest.get("digest", ""))
	environment_data["object_manifest_revision"] = maxi(0, int(manifest.get("revision", 0)))
	return manifest


static func object_manifest_errors(environment_data: Dictionary, placement_context: Dictionary = {}) -> Array:
	var surface_map: Dictionary = placement_context["surface_map"] if placement_context.has("surface_map") else EnvironmentPlacementScript.surface_map(environment_data)
	var entries := _physical_manifest_layout_entries(environment_data, surface_map)
	var errors := EnvironmentObjectManifestScript.validate_for_environment(
		environment_data.get("object_manifest", {}),
		environment_data,
		entries,
		surface_map
	)
	var manifest := JsonCoerceScript._copy_dict(environment_data.get("object_manifest", {}))
	if str(environment_data.get("object_manifest_digest", "")) != str(manifest.get("digest", "")):
		errors.append("Environment object manifest digest mirror is stale.")
	if int(environment_data.get("object_manifest_revision", 0)) != int(manifest.get("revision", 0)):
		errors.append("Environment object manifest revision mirror is stale.")
	errors.append_array(ticket_redemption_manifest_errors(environment_data))
	return errors


# Ticket games may never finish installation without a physical cash-out host.
# Initial layout passes precede machine creation; enforce this once the module
# has installed its state, including when validating a saved room on Continue.
static func ticket_redemption_manifest_errors(environment_data: Dictionary) -> Array:
	var errors: Array = []
	var hooks := {"pull_tabs": "ticket_redeemer", "scratch_tickets": "scratch_ticket_clerk"}
	# Membership consumes only hooks/presence. Read opaque paid-machine buffers
	# in place; copying their complete ledgers here repeats on every room proof.
	var states: Dictionary = environment_data.get("game_states", {}) if typeof(environment_data.get("game_states", {})) == TYPE_DICTIONARY else {}
	var rows: Array
	for game_id in JsonCoerceScript._string_array(environment_data.get("game_ids", [])):
		if not hooks.has(game_id):
			continue
		var state: Variant = states.get(game_id)
		if typeof(state) != TYPE_DICTIONARY or state.is_empty():
			continue
		if rows.is_empty():
			rows = active_object_manifest_rows(environment_data)
		var action_id := "game_hook:%s:%s" % [game_id, hooks[game_id]]
		var reachable := false
		for row_value in rows:
			var row := row_value as Dictionary
			if JsonCoerceScript._string_array(row.get("action_ids", [])).has(action_id):
				reachable = true
				break
		if not reachable:
			errors.append("Ticket game %s has no physical cash-out host for %s." % [game_id, action_id])
	return errors


static func active_object_manifest_rows(environment_data: Dictionary, family: String = "") -> Array:
	var rows := EnvironmentObjectManifestScript.active_rows(environment_data.get("object_manifest", {}), family)
	# Manifest metadata is the durable home for attachment authority, while the
	# binder consumes a flat runtime record. Restore this one routing field on the
	# transient projection so hosted actions remain nonphysical after reconcile.
	for row_value in rows:
		if typeof(row_value) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = row_value
		var binding_source_id := str(JsonCoerceScript._copy_dict(row.get("metadata", {})).get("slot_binding_source_id", "")).strip_edges()
		if not binding_source_id.is_empty():
			row["slot_binding_source_id"] = binding_source_id
	return rows


static func _physical_manifest_layout_entries(environment_data: Dictionary, surface_map: Dictionary) -> Array:
	var result: Array = []
	var class_overrides := JsonCoerceScript._copy_dict(surface_map.get("class_overrides", {}))
	# Exact scenario actions borrow an already-authored tangible host. Apply that
	# authority at the shared manifest boundary so event and service actions follow
	# the same generation path and can never acquire a second room slot.
	var action_host_ids := JsonCoerceScript._copy_dict(surface_map.get("scenario_instance_action_host_ids", {}))
	for entry_value in _active_object_layout_entries(environment_data, surface_map):
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry := (entry_value as Dictionary).duplicate(true)
		var object_id := str(entry.get("object_id", "")).strip_edges()
		if object_id.is_empty():
			continue
		var exact_host_id := str(action_host_ids.get(object_id, "")).strip_edges()
		if not exact_host_id.is_empty() and exact_host_id != object_id:
			# Hosted actions are interaction authority, not room occupants. Their
			# exact source is injected when interaction records are composed; keeping
			# them out of the physical manifest makes slotlessness structural.
			continue
		var object_type := str(entry.get("object_type", ""))
		var actual_exit := object_type == "travel" or object_id.begins_with("travel:") \
				or object_type == "environment_layer" and object_id != "environment_layer:ambient"
		var requires_room_slot := EnvironmentSlotBinderScript.base_record_requires_room_slot(entry)
		# Identity-local family declarations are themselves physical-presence
		# authority. Category mappings describe capacity only: leave category-only
		# physical rows unstamped so manifest provenance can still distinguish a
		# scenario mutation from an ordinary fixed/event object before binding.
		var explicit_family := EnvironmentSlotBinderScript.authored_entry_slot_family(
			surface_map,
			entry,
			object_id,
			"",
			false
		)
		if explicit_family.is_empty() and not actual_exit and not requires_room_slot:
			continue
		if explicit_family in EnvironmentSlotBinderScript.SLOT_FAMILIES:
			entry["slot_family"] = explicit_family
		var class_override := str(class_overrides.get(object_id, "")).strip_edges()
		var placement_class := class_override if class_override in EnvironmentPlacementScript.CLASSES else EnvironmentPlacementScript.classify(
			entry,
			object_type,
			object_id,
			str(entry.get("visual_prop", entry.get("prop", "")))
		)
		if placement_class == "shop_item" and class_override != "shop_item" and _manifest_shop_item_order(environment_data, object_id) < 0:
			placement_class = "surface_item"
		entry["placement_class"] = placement_class
		entry["physical"] = true
		entry["active"] = true
		entry["required"] = true
		result.append(entry)
	return result


static func _manifest_shop_item_order(environment_data: Dictionary, object_id: String) -> int:
	# Home item offers represent belongings/pickups placed on ordinary household
	# surfaces. Keep manifest classification identical to the slot binder: a home
	# never turns those rows into shop merchandise merely because they share the
	# durable item_offers collection.
	if str(environment_data.get("kind", "")) == "home":
		return -1
	if object_id.begins_with("item:"):
		var item_id := object_id.trim_prefix("item:")
		var order := 0
		for offer_value in JsonCoerceScript._copy_array(environment_data.get("item_offers", [])):
			if typeof(offer_value) != TYPE_DICTIONARY:
				continue
			if str((offer_value as Dictionary).get("id", "")) == item_id:
				return order
			order += 1
	if object_id.begins_with("cage_gift_item:"):
		var stock_index := object_id.trim_prefix("cage_gift_item:").to_int()
		var stock := JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(environment_data.get("cage_gift_shop_state", {})).get("stock", []))
		if stock_index >= 0 and stock_index < stock.size() and typeof(stock[stock_index]) == TYPE_DICTIONARY \
				and not bool((stock[stock_index] as Dictionary).get("sold", false)):
			return stock_index
	return -1


static func _grounding_signature(
	environment_data: Dictionary,
	layout: Dictionary,
	active_entries: Array,
	surface_map: Dictionary
) -> String:
	var layout_source := layout.duplicate(false)
	for generated_key in ["object_rects", "slot_bindings", "slot_overflow_ids", "slot_schema_version", "slot_map_digest", "slot_binding_digest", "placement_classes", "placement_surfaces", "placement_errors", "placement_warnings", "placement_fallback_ids", "scenario_instance_action_host_ids", "grounding_signature", "generated_object_rect_version"]:
		layout_source.erase(generated_key)
	var signature_source := {
		"version": GENERATED_LAYOUT_VERSION,
		"placement_authority_version": 4,
		"archetype_id": str(environment_data.get("archetype_id", environment_data.get("id", ""))),
		"layer_id": str(environment_data.get("current_layer_id", environment_data.get("layer_id", ""))),
		"surface_map": surface_map,
		"active_entries": active_entries,
		"layout_source": layout_source,
	}
	return PureValueMemo.get_value(&"grounding_signature", signature_source, _hash_grounding_inputs.bind(signature_source))


static func _hash_grounding_inputs(value: Dictionary) -> String:
	return JSON.stringify(value).sha256_text()


static func _build_name(archetype: Dictionary, rng: RngStream) -> String:
	var prefixes: Array = archetype.get("name_prefixes", ["Unnamed"])
	var nouns: Array = archetype.get("name_nouns", ["Room"])
	return "%s %s" % [rng.pick(prefixes, "Unnamed"), rng.pick(nouns, "Room")]


# Adds rare route hooks with deterministic per-instance odds.
static func _append_rare_archetypes(target: Array, archetype: Dictionary, rng: RngStream) -> void:
	var rare_ids := JsonCoerceScript._string_array(archetype.get("rare_next_archetypes", []))
	if rare_ids.is_empty():
		return
	var chance := clampi(int(archetype.get("rare_next_chance_percent", 8)), 0, 100)
	if chance <= 0 or rng.randi_range(1, 100) > chance:
		return
	for archetype_id in rare_ids:
		if not target.has(archetype_id):
			target.append(archetype_id)


# Generates one saved composition profile for venues that request unique music.
static func _generated_music_profile(archetype: Dictionary, environment: EnvironmentInstance, rng: RngStream) -> Dictionary:
	var profile := JsonCoerceScript._copy_dict(archetype.get("music_profile", {}))
	if str(profile.get("procedural_variant", "")) != "jazz_club":
		return profile
	var progression_options := [
		[0, 3, 4, 5],
		[0, 5, 3, 4],
		[0, 2, 5, 4],
		[0, 6, 3, 5],
	]
	var mode_options := ["dorian", "minor", "harmonic_minor"]
	var texture_options := ["jazz", "funk_jazz"]
	var root_options := [41, 43, 46, 48, 50]
	var title_prefixes := ["Blue", "Velvet", "After Hours", "Fifth Street", "Midnight"]
	var title_nouns := ["Turnaround", "Pocket", "Standard", "Break", "Cadence"]
	var progression_value: Variant = rng.pick(progression_options, [0, 3, 4, 5])
	var progression: Array = [0, 3, 4, 5]
	if typeof(progression_value) == TYPE_ARRAY:
		progression = (progression_value as Array).duplicate(true)
	var motif := _generated_jazz_motif(rng)
	profile["theme"] = "classical jazz club"
	profile["texture"] = str(rng.pick(texture_options, "jazz"))
	profile["mode"] = str(rng.pick(mode_options, "dorian"))
	profile["bpm"] = rng.randi_range(88, 116)
	profile["root_midi"] = int(rng.pick(root_options, 46))
	profile["progression"] = progression.duplicate(true)
	profile["motif"] = motif
	profile["arrangement_phrases"] = rng.randi_range(4, 6)
	profile["generated_title"] = "%s %s" % [str(rng.pick(title_prefixes, "Blue")), str(rng.pick(title_nouns, "Standard"))]
	profile["generated_signature"] = "%s:%s:%d:%s:%s" % [
		str(environment.id),
		str(profile.get("mode", "")),
		int(profile.get("root_midi", 0)),
		JSON.stringify(profile.get("progression", [])),
		JSON.stringify(profile.get("motif", [])),
	]
	return profile


static func _generated_jazz_motif(rng: RngStream) -> Array:
	var degrees := [0, 1, 2, 3, 4, 5, 6, 7]
	var motif: Array = []
	for index in range(16):
		if index % 4 == 3 and rng.randi_range(1, 100) <= 72:
			motif.append(EMPTY_MUSIC_NOTE)
		elif index % 2 == 1 and rng.randi_range(1, 100) <= 42:
			motif.append(EMPTY_MUSIC_NOTE)
		else:
			motif.append(int(rng.pick(degrees, 0)))
	return motif


# Returns the presentation manifest key for this environment.
static func _art_key(archetype: Dictionary) -> String:
	var visual := JsonCoerceScript._copy_dict(archetype.get("visual_context", {}))
	var key := str(archetype.get("art_key", visual.get("art_key", "")))
	if not key.is_empty():
		return key
	return str(archetype.get("id", "unknown"))


# Keeps first-person visual identity in simulation without concrete asset paths.
static func _simulation_visual_context(archetype: Dictionary, p_art_key: String) -> Dictionary:
	return _strip_presentation_paths(JsonCoerceScript._copy_dict(archetype.get("visual_context", {})), p_art_key)


# Builds the per-instance room layout variant without randomizing spatial data.
static func _generated_layout_variant(archetype: Dictionary, _rng: RngStream) -> Dictionary:
	# Spatial composition is authored data. Run RNG may select content, but may
	# never permute the slots to which that content binds.
	return JsonCoerceScript._copy_dict(archetype.get("layout", {}))


# Removes presentation-only paths from generated environment state.
static func _strip_presentation_paths(visual: Dictionary, p_art_key: String) -> Dictionary:
	visual.erase("asset_path")
	visual.erase("scene_asset_path")
	visual["art_key"] = p_art_key
	return visual


# Builds priced item offers from the archetype item pool.
static func _build_offers(archetype: Dictionary, rng: RngStream, library: ContentLibrary, challenge_config: Dictionary = {}) -> Array:
	if library == null:
		return []
	var offers: Array = []
	var economic_profile := JsonCoerceScript._copy_dict(archetype.get("economic_profile", {}))
	var price_multiplier := 1.0
	if economic_profile.has("shop_price_multiplier"):
		price_multiplier = clampf(float(economic_profile.get("shop_price_multiplier", 1.0)), 0.5, 1.5)
	var sale_price_multiplier := maxf(0.0, float(economic_profile.get("shop_sale_price_multiplier", 0.0)))
	var item_pool := library.shop_item_pool_for_challenge(archetype.get("item_pool", []), challenge_config)
	var item_ids := _pick_ids(item_pool, archetype.get("item_count", 0), rng)
	for item_id in item_ids:
		var item := library.item(item_id)
		if item.is_empty():
			continue
		var min_price := int(item.get("price_min", 1))
		var max_price := int(item.get("price_max", min_price))
		var price := rng.randi_range(min_price, max_price)
		if not is_equal_approx(price_multiplier, 1.0):
			price = maxi(1, int(floor(float(price) * price_multiplier)))
		if sale_price_multiplier > 0.0:
			var sale_price := _item_sale_price(item)
			price = maxi(1, int(ceil(float(sale_price) * sale_price_multiplier)))
		offers.append({
			"id": item_id,
			"display_name": item.get("display_name", item_id),
			"price": price,
			"price_min": min_price,
			"price_max": max_price,
		})
	return offers


static func _item_sale_price(item: Dictionary) -> int:
	if item.has("sale_price"):
		return maxi(0, int(item.get("sale_price", 0)))
	var price_min := int(item.get("price_min", 0))
	var price_max := int(item.get("price_max", price_min))
	return maxi(0, int(round(float(price_min + price_max) * 0.25)))


static func _pick_room_games(archetype: Dictionary, library: ContentLibrary, challenge: Dictionary, rng: RngStream) -> Array:
	var pool := _filtered_game_pool(archetype, library, challenge)
	var required := _filtered_required_games(archetype, pool)
	var count: Variant = archetype.get("game_count", 1)
	if not archetype.get("layout", {}).get("seeded_cabinets", false):
		return _pick_ids_with_required(pool, count, required, rng)

	# A venue's cabinets belong to the seed, independent of route, scenario and scout order.
	var seed_text := str(challenge.get("seed_text", ""))
	if challenge.get("modifiers", {}).get("environment_practice", false):
		seed_text = seed_text.trim_prefix("ENVIRONMENT-PRACTICE-v1:")
	var seed_value := rng.seed_value if seed_text.is_empty() else RunState.text_to_seed(seed_text)
	var venue_key := "cabinet:%s:%s" % [archetype.id, archetype.get("current_layer_id", "")]
	var cabinet_rng := RngStream.new()
	cabinet_rng.configure(RngStream.derive_seed(seed_value, 0, venue_key))
	var games := _pick_ids_with_required(pool, count, required, cabinet_rng)
	var cabinet_indices: Array[int] = []
	for index in games.size():
		if games[index] in EnvironmentPlacementScript.CABINET_GAMES:
			cabinet_indices.append(index)
	for index in range(cabinet_indices.size() - 1, 0, -1):
		var a := cabinet_indices[index]
		var b := cabinet_indices[cabinet_rng.randi_range(0, index)]
		var game_id: String = games[a]
		games[a] = games[b]
		games[b] = game_id
	return games


static func _filtered_game_pool(archetype: Dictionary, library: ContentLibrary, challenge_config: Dictionary = {}) -> Array:
	var pool := JsonCoerceScript._copy_array(archetype.get("game_pool", []))
	if library == null:
		return JsonCoerceScript._string_array(pool)
	return library.filter_game_ids_for_challenge(pool, challenge_config)


static func _filtered_required_games(archetype: Dictionary, filtered_pool: Array) -> Array:
	var required: Array = []
	for required_id in JsonCoerceScript._string_array(archetype.get("required_game_ids", [])):
		if filtered_pool.has(required_id):
			required.append(required_id)
	return required


# Picks a per-instance subset of lender hooks when the archetype declares a count.
static func _pick_lenders(archetype: Dictionary, rng: RngStream) -> Array:
	var pool := JsonCoerceScript._string_array(archetype.get("lender_hooks", []))
	var archetype_id := str(archetype.get("id", "")).strip_edges()
	if archetype_id != PAWN_SHOP_ARCHETYPE_ID:
		pool.erase(SALS_PAWN_COUNTER_ID)
	if pool.is_empty():
		return []
	if not archetype.has("lender_count"):
		return rng.shuffled(pool)
	var required_lenders := JsonCoerceScript._string_array(archetype.get("required_lender_hooks", []))
	if archetype_id != PAWN_SHOP_ARCHETYPE_ID:
		required_lenders.erase(SALS_PAWN_COUNTER_ID)
	var selected := _pick_ids_with_required(pool, archetype.get("lender_count", pool.size()), required_lenders, rng)
	return rng.shuffled(selected)


# Picks event ids that match the environment scopes.
static func _pick_events(archetype: Dictionary, rng: RngStream, library: ContentLibrary) -> Array:
	var definitions: Array = [] if library == null else library.events
	return EnvironmentEventResolverScript.select_ids(archetype, definitions, rng)


static func _base_placement_hints(environment_data: Dictionary, library: ContentLibrary) -> Dictionary:
	var result := _event_placement_hints(
		JsonCoerceScript._copy_array(environment_data.get("event_ids", [])),
		library,
		environment_data
	)
	if library == null:
		return result
	for service_id in JsonCoerceScript._string_array(environment_data.get("service_ids", [])):
		var definition := library.service(service_id)
		if definition.is_empty():
			continue
		result["service:%s" % service_id] = {
			"visual_type": "drink" if str(definition.get("category", "")) == "alcohol" else "service",
			"visual_prop": str(definition.get("environment_prop", "")),
			"asset_path": str(definition.get("asset_path", "")),
		}
	for lender_id in JsonCoerceScript._string_array(environment_data.get("lender_hooks", [])):
		var definition := library.lender(lender_id)
		if definition.is_empty():
			continue
		var speaker := JsonCoerceScript._copy_dict(definition.get("speaker", {}))
		var physical_person := str(definition.get("lender_type", "")) != "family_phone" \
				and not speaker.is_empty() and bool(speaker.get("environment_actor", true))
		var hint := {
			"visual_type": "character" if physical_person else "lender",
			"asset_path": str(definition.get("asset_path", "")),
			"physical_person": physical_person,
		}
		result["lender:%s" % lender_id] = hint
	return result


static func _event_placement_hints(event_ids: Array, library: ContentLibrary, environment_data: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {}
	if library == null:
		return result
	var surfaces := EnvironmentPlacementScript.surface_map(environment_data)
	var has_counters := not JsonCoerceScript._copy_array(surfaces.get("counters", [])).is_empty()
	# Background stools are not bindable event slots. Only infer a seated
	# patron where the authored event inventory can actually place one.
	var has_event_seats := JsonCoerceScript._copy_array(surfaces.get("event_slots", [])).any(
		func(slot: Dictionary) -> bool: return str(slot.get("footprint_class", "")) == "seated_person"
	)
	for event_id in JsonCoerceScript._string_array(event_ids):
		var definition := library.event(event_id)
		if definition.is_empty():
			continue
		var speaker := JsonCoerceScript._copy_dict(definition.get("speaker", {}))
		var visual_prop := str(definition.get("environment_prop", ""))
		var speaker_role := str(speaker.get("role", ""))
		var hint := {
			"visual_prop": visual_prop,
			"icon_key": str(definition.get("icon_key", "")),
			"asset_path": str(definition.get("asset_path", "")),
			"physical_person": not speaker.is_empty() and bool(speaker.get("environment_actor", true)),
			"role": speaker_role,
		}
		var authored_placement_class := str(definition.get("placement_class", "")).strip_edges()
		if authored_placement_class in EnvironmentPlacementScript.CLASSES:
			hint["placement_class"] = authored_placement_class
		var counter_staff: bool = visual_prop in ["clerk_counter", "host_station"] \
				or event_id == "town_rumor_staff" and str(environment_data.get("archetype_id", "")) == "bar"
		if not hint.has("placement_class") and has_counters and counter_staff \
				and speaker_role in ["staff", "clerk", "cashier", "dealer", "vendor"]:
			hint["placement_class"] = "behind_counter_person"
		elif not hint.has("placement_class") and has_event_seats and str(environment_data.get("archetype_id", "")) == "bar" \
				and visual_prop in ["bar_patron", "patron", "patron_talk", "rowdy_patron"]:
			hint["placement_class"] = "seated_person"
		elif not hint.has("placement_class") and not str(speaker.get("character_id", "")).strip_edges().is_empty():
			hint["placement_class"] = "standing_person"
		result["event:%s" % event_id] = hint
	return result


# Picks a fixed or ranged number of unique ids from a pool.
static func _pick_ids(pool: Array, requested_count: Variant, rng: RngStream) -> Array:
	var count := _count(requested_count, rng)
	return rng.pick_many(pool, max(0, count))


# Picks unique ids while preserving explicit must-spawn ids.
static func _pick_ids_with_required(pool: Array, requested_count: Variant, required_ids: Variant, rng: RngStream) -> Array:
	var normalized_pool := JsonCoerceScript._string_array(pool)
	var required: Array = []
	for required_id in JsonCoerceScript._string_array(required_ids):
		if normalized_pool.has(required_id) and not required.has(required_id):
			required.append(required_id)
	var count := maxi(_count(requested_count, rng), required.size())
	var remaining_pool: Array = []
	for pool_id in normalized_pool:
		if not required.has(pool_id):
			remaining_pool.append(pool_id)
	var picks := rng.pick_many(remaining_pool, maxi(0, count - required.size()))
	var selected := {}
	for required_id in required:
		selected[required_id] = true
	for pick_value in picks:
		var pick_id := str(pick_value)
		if not pick_id.is_empty():
			selected[pick_id] = true
	var result: Array = []
	for pool_id in normalized_pool:
		if bool(selected.get(pool_id, false)):
			result.append(pool_id)
	return result


# Resolves a fixed count or random count range.
static func _count(requested_count: Variant, rng: RngStream) -> int:
	if typeof(requested_count) == TYPE_ARRAY:
		var range_values: Array = requested_count
		if range_values.size() >= 2:
			return rng.randi_range(int(range_values[0]), int(range_values[1]))
	return int(requested_count)


# Assigns stable rects to simple string-id object families.
static func _game_layout_entries(environment_data: Dictionary) -> Array:
	var entries: Array = []
	var layout := JsonCoerceScript._copy_dict(environment_data.get("layout", {}))
	var fixture_counts := JsonCoerceScript._copy_dict(layout.get("game_fixture_counts", {}))
	var layout_index := 0
	var counter_tabs := EnvironmentPlacementScript.gas_tabs_at_counter(environment_data)
	for game_id in JsonCoerceScript._string_array(environment_data.get("game_ids", [])):
		if counter_tabs and game_id == "pull_tabs":
			continue
		var fixture_count := maxi(1, int(fixture_counts.get(game_id, 1)))
		for fixture_index in range(fixture_count):
			entries.append({
				"object_id": "game:%s" % game_id if fixture_index == 0 else "game:%s:%d" % [game_id, fixture_index + 1],
				"object_type": "game",
				"index": layout_index,
				"spot_field": "game_spots",
			})
			layout_index += 1
	return entries
static func _active_object_layout_entries(environment_data: Dictionary, surface_map: Dictionary) -> Array:
	var entries: Array = []
	entries.append_array(_game_layout_entries(environment_data))
	# Resolved event-family interactions remain in event_ids as durable
	# selection/history authority, but no longer own a physical object in the live
	# room. An event-shaped action may instead be authored as a fixed fixture (the
	# Punchline Side Door, for example); fixed-family presence survives resolution
	# even though that fixture's event action has been consumed.
	var resolved_event_ids: Dictionary = {}
	for event_id_value in JsonCoerceScript._copy_array(environment_data.get("resolved_event_ids", [])):
		var resolved_event_id := str(event_id_value).strip_edges()
		if not resolved_event_id.is_empty():
			resolved_event_ids[resolved_event_id] = true
	var active_event_ids: Array = []
	for event_id_value in JsonCoerceScript._copy_array(environment_data.get("event_ids", [])):
		var event_id := str(event_id_value).strip_edges()
		if event_id.is_empty():
			continue
		var presentation_id := "event:%s" % event_id
		var authored_family := EnvironmentSlotBinderScript.authored_entry_slot_family(
			surface_map,
			{
				"object_id": presentation_id,
				"object_type": "event",
				"source_id": event_id,
			},
			presentation_id,
			"event",
			false
		)
		if not resolved_event_ids.has(event_id) or authored_family == "fixed":
			active_event_ids.append(event_id)
	_append_string_layout_entries(entries, "event", active_event_ids, "event_spots")
	entries.append_array(_environment_layer_layout_entries(environment_data))
	var layout := JsonCoerceScript._copy_dict(environment_data.get("layout", {}))
	var prioritize_services := bool(layout.get("prioritize_service_spots", false))
	if not prioritize_services:
		_append_item_offer_layout_entries(entries, JsonCoerceScript._copy_array(environment_data.get("item_offers", [])))
	entries.append_array(_cage_gift_layout_entries(environment_data))
	if _shopkeeper_should_exist(environment_data):
		entries.append({"object_id": "shopkeeper:merchant", "object_type": "shopkeeper", "index": 0, "spot_field": "shopkeeper_spots"})
	var local_flags := JsonCoerceScript._copy_dict(environment_data.get("local_narrative_flags", {}))
	if not _travel_target_ids(environment_data).is_empty() or bool(local_flags.get("environment_test_session", false)):
		entries.append({"object_id": "travel:leave", "object_type": "travel", "index": 0, "spot_field": "travel_spots"})
	_append_string_layout_entries(entries, "travel", _grand_casino_local_target_ids(environment_data), "casino_door_spots")
	_append_string_layout_entries(entries, "casino_fixture", _casino_fixture_ids(environment_data), "casino_fixture_spots")
	_append_string_layout_entries(entries, "service", JsonCoerceScript._copy_array(environment_data.get("service_ids", [])), "service_spots")
	_append_string_layout_entries(entries, "lender", JsonCoerceScript._copy_array(environment_data.get("lender_hooks", [])), "lender_spots")
	entries.append_array(_game_hook_layout_entries(environment_data))
	entries.append_array(_numbers_layout_entries(environment_data))
	if _home_tenure_should_exist(environment_data):
		entries.append({"object_id": "home_tenure:status", "object_type": "home_tenure", "index": 0, "spot_field": "home_tenure_spots"})
	if _home_sleep_should_exist(environment_data):
		entries.append({"object_id": "home_sleep:bed", "object_type": "home_sleep", "index": 0, "spot_field": "home_sleep_spots"})
	if EnvironmentPlacementScript.HomePracticeConsoleScript.eligible(environment_data):
		entries.append({"object_id": "home_console:tv", "object_type": "home_console", "index": 0, "spot_field": "home_console_spots", "placement_class": "floor_fixture", "visual_prop": "crt_console"})
	if _home_storage_should_exist(environment_data):
		entries.append({"object_id": "home_storage:place", "object_type": "home_storage", "index": 0, "spot_field": "home_storage_spots"})
	_append_string_layout_entries(entries, "home_container", _home_container_ids(environment_data), "home_container_spots")
	# Run-state projections (currently Grand Casino living-floor people) are
	# already-selected, zero-RNG physical inventory. They join the same manifest
	# and binder as catalog objects instead of bypassing placement in the canvas.
	for runtime_value in JsonCoerceScript._copy_array(environment_data.get("runtime_object_manifest_entries", [])):
		if typeof(runtime_value) != TYPE_DICTIONARY:
			continue
		var runtime_entry := (runtime_value as Dictionary).duplicate(true)
		if str(runtime_entry.get("object_id", "")).strip_edges().is_empty():
			continue
		entries.append(runtime_entry)
	if prioritize_services:
		_append_item_offer_layout_entries(entries, JsonCoerceScript._copy_array(environment_data.get("item_offers", [])))
	_attach_lottery_counter_manifest_actions(entries, environment_data, surface_map)
	var filtered := _filter_unique_object_layout_entries(entries)
	var placement_hints := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(environment_data.get("layout", {})).get("object_placement_hints", {}))
	var class_overrides := JsonCoerceScript._copy_dict(surface_map.get("class_overrides", {}))
	for entry_value in filtered:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var hint := JsonCoerceScript._copy_dict(placement_hints.get(str(entry.get("object_id", "")), {}))
		for key in hint.keys():
			entry[key] = hint[key]
		var object_id := str(entry.get("object_id", ""))
		var class_override := str(class_overrides.get(object_id, ""))
		if class_override in EnvironmentPlacementScript.CLASSES:
			entry["placement_class"] = class_override
	return filtered


static func _environment_layer_layout_entries(environment_data: Dictionary) -> Array:
	var entries: Array = []
	var index := 0
	var ambient_line := str(environment_data.get("layer_ambient_line", "")).strip_edges()
	var ambient_prop := str(environment_data.get("layer_ambient_prop", "")).strip_edges()
	# Some systems add ambient narration without introducing a tangible room
	# actor. Only authored visual props own physical manifest/slot authority.
	if not ambient_line.is_empty() and not ambient_prop.is_empty():
		entries.append({
			"object_id": "environment_layer:ambient",
			"object_type": "environment_layer",
			"visual_prop": ambient_prop,
			"label": str(environment_data.get("layer_ambient_label", "")).strip_edges(),
			"index": index,
			"spot_field": "layer_spots",
		})
		index += 1
	for transition_value in JsonCoerceScript._copy_array(environment_data.get("layer_transitions", [])):
		if typeof(transition_value) != TYPE_DICTIONARY:
			continue
		var target_id := str((transition_value as Dictionary).get("target_layer_id", "")).strip_edges()
		if target_id.is_empty():
			continue
		entries.append({"object_id": "environment_layer:%s" % target_id, "object_type": "environment_layer", "index": index, "spot_field": "layer_spots"})
		index += 1
	return entries


# Numbers capacity is authored, but both the book and Silas are conditional
# run-state presence. RunState projects them only after the room is installed;
# reserving either here would turn empty capacity into unconditional content.
static func _numbers_layout_entries(environment_data: Dictionary) -> Array:
	# Capacity is not presence authority. RunState projects the current
	# numbers_state.venue_status (and Town-owned Silas location) into
	# runtime_object_manifest_entries after the environment is installed.
	return []


static func _append_string_layout_entries(entries: Array, object_type: String, ids: Array, spot_field: String) -> void:
	var stable_ids := JsonCoerceScript._string_array(ids)
	for index in range(stable_ids.size()):
		entries.append({
			"object_id": "%s:%s" % [object_type, stable_ids[index]],
			"object_type": object_type,
			"index": index,
			"spot_field": spot_field,
		})


static func _append_item_offer_layout_entries(entries: Array, offers: Array) -> void:
	var item_ids: Array = []
	for offer in offers:
		if typeof(offer) != TYPE_DICTIONARY:
			continue
		var item_id := str((offer as Dictionary).get("id", ""))
		if not item_id.is_empty() and not item_ids.has(item_id):
			item_ids.append(item_id)
	for index in range(item_ids.size()):
		entries.append({
			"object_id": "item:%s" % item_ids[index],
			"object_type": "item",
			"index": index,
			"spot_field": "item_spots",
		})


static func _cage_gift_layout_entries(environment_data: Dictionary) -> Array:
	var result: Array = []
	var shop_state := JsonCoerceScript._copy_dict(environment_data.get("cage_gift_shop_state", {}))
	var stock := JsonCoerceScript._copy_array(shop_state.get("stock", []))
	for stock_index in range(stock.size()):
		if typeof(stock[stock_index]) != TYPE_DICTIONARY or bool((stock[stock_index] as Dictionary).get("sold", false)):
			continue
		result.append({
			"object_id": "cage_gift_item:%d" % stock_index,
			"object_type": "item",
			"index": stock_index,
			"spot_field": "item_spots",
		})
	return result


# Returns unique route target ids in the same order the UI exposes them.
static func _travel_target_ids(environment_data: Dictionary) -> Array:
	var result: Array = []
	for source in [
		environment_data.get("next_archetypes", []),
		environment_data.get("travel_hooks", []),
	]:
		for target_id in JsonCoerceScript._string_array(source):
			if not result.has(target_id):
				result.append(target_id)
	return result


static func _casino_fixture_ids(environment_data: Dictionary) -> Array:
	if not _is_grand_casino_archetype(environment_data):
		return []
	var flags: Dictionary = environment_data.get("local_narrative_flags", {}) if typeof(environment_data.get("local_narrative_flags", {})) == TYPE_DICTIONARY else {}
	var result: Array = []
	for fixture_value in flags.get("casino_fixtures", []):
		if typeof(fixture_value) != TYPE_DICTIONARY:
			continue
		var fixture_id := str((fixture_value as Dictionary).get("id", "")).strip_edges()
		if not fixture_id.is_empty() and not result.has(fixture_id):
			result.append(fixture_id)
	return result


static func _grand_casino_local_target_ids(environment_data: Dictionary) -> Array:
	if not _is_grand_casino_archetype(environment_data):
		return []
	var flags: Dictionary = environment_data.get("local_narrative_flags", {}) if typeof(environment_data.get("local_narrative_flags", {})) == TYPE_DICTIONARY else {}
	return JsonCoerceScript._string_array(flags.get("casino_room_targets", []))


static func _is_grand_casino_archetype(environment_data: Dictionary) -> bool:
	var archetype_id := str(environment_data.get("archetype_id", environment_data.get("id", ""))).strip_edges()
	return archetype_id == "grand_casino" or archetype_id == "grand_casino_high_limit" or archetype_id == "grand_casino_back_room" or archetype_id == "grand_casino_cage"


static func _game_hook_layout_entries(environment_data: Dictionary) -> Array:
	var result: Array = []
	var game_states: Dictionary = environment_data.get("game_states", {}) if typeof(environment_data.get("game_states", {})) == TYPE_DICTIONARY else {}
	var counter_service_game_ids := _lottery_counter_game_ids(environment_data, "service_game_ids")
	for game_id in JsonCoerceScript._string_array(environment_data.get("game_ids", [])):
		var machine: Variant = game_states.get(game_id, {})
		if typeof(machine) != TYPE_DICTIONARY:
			continue
		for hook in JsonCoerceScript._copy_array((machine as Dictionary).get("environment_hooks", [])):
			if typeof(hook) != TYPE_DICTIONARY:
				continue
			var hook_data: Dictionary = hook
			var hook_id := str(hook_data.get("id", ""))
			if hook_id.is_empty():
				continue
			# Help and redemption remain actionable, but live on the configured
			# counter host. They are not additional people or counter fixtures.
			if counter_service_game_ids.has(game_id) and hook_id != "scratch_ticket_scalper":
				continue
			# Legacy/custom environments may still expose separate action providers.
			# Normalize those before the unique-object filter so they consume at
			# most one authored person slot. Production counters skip this path.
			# scalper is a separate person and exists only while its state says so.
			var unique_object_class := str(hook_data.get("unique_object_class", "")).strip_edges()
			var physical_person := false
			if unique_object_class in ["scratch_ticket_clerk", "pull_tab_clerk", "lottery_redemption_clerk"]:
				unique_object_class = "lottery_redemption_clerk"
				physical_person = true
			elif hook_id == "scratch_ticket_scalper":
				if not bool((machine as Dictionary).get("scalper_present", false)):
					continue
				physical_person = true
			var object_id := str(hook_data.get("object_id", "")).strip_edges()
			if object_id.is_empty():
				var dialogue_id := str(hook_data.get("dialogue_id", "")).strip_edges()
				object_id = "dialogue:%s" % dialogue_id if not dialogue_id.is_empty() else "game_hook:%s:%s" % [game_id, hook_id]
			# This machine-owned person can arrive after the immutable scenario
			# baseline is sealed. Keep normal physical slot/manifest validation while
			# classifying only this exact hook as a live runtime projection.
			var runtime_scalper: bool = game_id == "scratch_tickets" and hook_id == "scratch_ticket_scalper"
			result.append({
				"object_id": object_id,
				"object_type": "game_hook",
				"index": result.size(),
				"spot_field": "runtime_object_manifest_entries" if runtime_scalper else "game_hook_spots",
				"unique_object_class": unique_object_class,
				"unique_object_priority": 121 if hook_id == "scratch_ticket_clerk" else int(hook_data.get("unique_object_priority", 0)),
				"allow_duplicate_unique_class": bool(hook_data.get("allow_duplicate_unique_class", false)),
				"physical_person": physical_person,
			})
	return result


static func _lottery_counter_game_ids(environment_data: Dictionary, field: String) -> Array:
	var flags := JsonCoerceScript._copy_dict(environment_data.get("local_narrative_flags", {}))
	var counter := JsonCoerceScript._copy_dict(flags.get("lottery_counter", {}))
	if str(counter.get("host_object_id", "")).strip_edges().is_empty():
		return []
	return JsonCoerceScript._string_array(counter.get(field, []))


static func _attach_lottery_counter_manifest_actions(entries: Array, environment_data: Dictionary, surface_map: Dictionary) -> void:
	var flags := JsonCoerceScript._copy_dict(environment_data.get("local_narrative_flags", {}))
	var counter := JsonCoerceScript._copy_dict(flags.get("lottery_counter", {}))
	var host_object_id := str(counter.get("host_object_id", "")).strip_edges()
	if host_object_id.is_empty():
		return
	var selected_game_ids := JsonCoerceScript._string_array(environment_data.get("game_ids", []))
	var physical_object_ids: Dictionary = {}
	for entry_value in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var physical_object_id := str((entry_value as Dictionary).get("object_id", "")).strip_edges()
		if not physical_object_id.is_empty():
			physical_object_ids[physical_object_id] = true
	var action_ids: Array = []
	for game_id in JsonCoerceScript._string_array(counter.get("sale_game_ids", [])):
		if not selected_game_ids.has(game_id):
			continue
		# A stocked machine owns its own launch action. The counter only inherits
		# the sale action in legacy/custom rooms that truly have no physical row.
		var game_object_id := "game:%s" % game_id
		if not physical_object_ids.has(game_object_id):
			action_ids.append(game_object_id)
	for game_id in JsonCoerceScript._string_array(counter.get("service_game_ids", [])):
		if not selected_game_ids.has(game_id):
			continue
		match game_id:
			"pull_tabs":
				action_ids.append("dialogue:pull_tab_clerk")
				action_ids.append("game_hook:pull_tabs:ticket_redeemer")
			"scratch_tickets":
				action_ids.append("game_hook:scratch_tickets:scratch_ticket_clerk")
	for index in range(entries.size()):
		if typeof(entries[index]) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entries[index]
		if str(entry.get("object_id", "")) != host_object_id:
			continue
		var merged_actions := JsonCoerceScript._string_array(entry.get("action_ids", [host_object_id]))
		for action_id in action_ids:
			if not merged_actions.has(action_id):
				merged_actions.append(action_id)
		entry["action_ids"] = merged_actions
		entries[index] = entry
		return
	if action_ids.is_empty():
		return
	# Some guaranteed people exist only as authored fixed declarations. Add a
	# matching generated row solely to merge visit-specific action ownership into
	# that declaration; the declaration remains the single physical identity.
	for declaration_value in JsonCoerceScript._copy_array(surface_map.get("fixed_objects", [])):
		if typeof(declaration_value) != TYPE_DICTIONARY:
			continue
		var declaration: Dictionary = declaration_value
		var presentation_id := str(declaration.get("presentation_id", declaration.get("presentation_object_id", declaration.get("object_id", "")))).strip_edges()
		if presentation_id != host_object_id:
			continue
		var merged_actions: Array = [host_object_id]
		for action_id in action_ids:
			if not merged_actions.has(action_id):
				merged_actions.append(action_id)
		entries.append({
			"object_id": host_object_id,
			"object_type": str(declaration.get("object_type", declaration.get("visual_type", "character"))),
			"placement_class": str(declaration.get("placement_class", "")),
			"render_key": str(declaration.get("render_key", "")),
			"index": maxi(0, int(declaration.get("index", declaration.get("source_index", 0)))),
			"spot_field": "fixed_objects",
			"action_ids": merged_actions,
		})
		return


static func _filter_unique_object_layout_entries(entries: Array) -> Array:
	var result: Array = []
	var class_indexes: Dictionary = {}
	for entry_value in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = (entry_value as Dictionary).duplicate(true)
		var unique_class := str(entry.get("unique_object_class", "")).strip_edges()
		if unique_class.is_empty() or bool(entry.get("allow_duplicate_unique_class", false)):
			result.append(entry)
			continue
		if not class_indexes.has(unique_class):
			class_indexes[unique_class] = result.size()
			result.append(entry)
			continue
		var existing_index := int(class_indexes[unique_class])
		var existing: Dictionary = result[existing_index]
		if int(entry.get("unique_object_priority", 0)) > int(existing.get("unique_object_priority", 0)):
			result[existing_index] = entry
	return result


static func _home_container_ids(environment_data: Dictionary) -> Array:
	var result: Array = []
	for container_value in JsonCoerceScript._copy_array(environment_data.get("home_containers", [])):
		if typeof(container_value) != TYPE_DICTIONARY:
			continue
		var container: Dictionary = container_value
		var container_id := str(container.get("id", "")).strip_edges()
		if not container_id.is_empty() and not result.has(container_id):
			result.append(container_id)
	return result


static func _home_tenure_should_exist(environment_data: Dictionary) -> bool:
	return str(environment_data.get("kind", "")) == "home" \
		and not bool(environment_data.get("meta_session", false)) \
		and not bool(environment_data.get("home_lost", false))


static func _home_sleep_should_exist(environment_data: Dictionary) -> bool:
	return str(environment_data.get("kind", "")) == "home" \
		and not bool(environment_data.get("meta_session", false)) \
		and not bool(environment_data.get("home_lost", false))


static func _home_storage_should_exist(environment_data: Dictionary) -> bool:
	return str(environment_data.get("kind", "")) == "home" \
		and not bool(environment_data.get("meta_session", false)) \
		and not bool(environment_data.get("home_lost", false))


# Returns whether this environment should expose a merchant prop.
static func _shopkeeper_should_exist(environment_data: Dictionary) -> bool:
	if _object_fixture_declared(environment_data, "shopkeeper:merchant"):
		return true
	# Starting possessions are represented as zero-price pickup offers so they
	# can use the ordinary item interaction path. They do not turn a home into a
	# shop and must not synthesize a merchant object there.
	if str(environment_data.get("kind", "")) == "home":
		return false
	if not JsonCoerceScript._copy_array(environment_data.get("item_offers", [])).is_empty():
		return true
	return str(environment_data.get("kind", "")) == "shop"


static func _object_fixture_declared(environment_data: Dictionary, object_id: String) -> bool:
	if object_id.is_empty():
		return false
	for fixture_id in JsonCoerceScript._string_array(environment_data.get("object_fixtures", [])):
		if fixture_id == object_id:
			return true
	return false


static func _deep_merge(base: Dictionary, overlay: Dictionary) -> Dictionary:
	var result := base.duplicate(true)
	for key_value in overlay.keys():
		var value: Variant = overlay.get(key_value)
		if typeof(value) == TYPE_DICTIONARY and typeof(result.get(key_value)) == TYPE_DICTIONARY:
			result[key_value] = _deep_merge(result.get(key_value, {}) as Dictionary, value as Dictionary)
		elif typeof(value) == TYPE_DICTIONARY:
			result[key_value] = (value as Dictionary).duplicate(true)
		elif typeof(value) == TYPE_ARRAY:
			result[key_value] = (value as Array).duplicate(true)
		else:
			result[key_value] = value
	return result


# Safely duplicates array content.
# Safely converts an array-like value to non-empty strings.
# Safely duplicates dictionary content.
