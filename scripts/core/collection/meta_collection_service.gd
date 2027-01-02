class_name MetaCollectionService
extends RefCounted

const Carry := preload("res://scripts/core/run/player/carry_rules.gd")

const PlayerTextScript := preload("res://scripts/ui/player_text.gd")

signal gold_delta_applied(amount: int)


const ContainerCarry := preload("res://scripts/core/collection/sealed_container_carry.gd")
const Collectibles := preload("res://scripts/core/collection/collectible_catalog.gd")
const SalPrints := preload("res://scripts/core/tickets/sal_ticket_stock.gd")
const TicketCollection := preload("res://scripts/core/scratch_ticket_collection.gd")
const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")

const CollectionItemResolverScript := preload("res://scripts/core/collection/collection_item_resolver.gd")
const RngStreamScript := preload("res://scripts/core/rng_stream.gd")
const DurableStoreScript := preload("res://scripts/core/persistence/durable_store.gd")

const STORE_PATH := "user://meta_collection.json"
const STORE_PATH_ENV := "BTH_META_COLLECTION_PATH"
const PersistencePathsScript := preload("res://scripts/core/persistence/persistence_paths.gd")
const SCHEMA_VERSION := 4
const FIRST_INSTANCE_ID := 1
const SAL_RESALE_SCHEMA_VERSION := 1
const SAL_SHELF_SLOT_COUNT := 6
const SAL_HISTORY_LIMIT := 64
const SAL_RECEIPT_LIMIT := 256
const META_TRANSACTION_HISTORY_LIMIT := 256
const DIVE_BAR_REWARD_SLOTS := 1_500
const DIVE_BAR_RARE_SLOTS := 3  # One slot each for gold, an item and a ticket product.
const DIVE_BAR_CHANGE_SLOTS := 20  # 20 / 1,500 = 1 / 75 bottles.
const DIVE_BAR_CHANGE_TARGET := 100
const DIVE_BAR_DENOMINATIONS := [1, 5, 10]
const SAL_STARTER_CONDITION := 0.18
const SAL_STARTER_RARE_VALUE := 0.01
const REVEAL_BAG_KEY := "bag"
const HOUSING_BACK_ALLEY := "back_alley"
const HOUSING_MOTEL_ROOM := "motel_room"
const HOUSING_APARTMENT := "apartment"
const HOUSING_HOUSE := "house"
const SALE_KIND_ITEM := "item"
const SALE_KIND_BAG := "bag"
const LISTING_MODE_PAWN := "pawn"
const LISTING_MODE_NORMAL := "normal"
const LISTING_MODE_STARTER_DISCOUNT := "starter_discount"
const LISTING_MODE_STARTER_BUYBACK := "starter_buyback"
const LISTING_MODE_MOCKING_RELIST := "mocking_relist"
const FAILURE_DECAY_FLAG := "_meta_collection_failure_decay_applied"
const FIXTURE_POLLUTION_MIGRATION_FLAG := "_fixture_pollution_quarantined_v1"
const AWAY_MESSAGE := "Out on tonight’s run"
const PLAYERS_CARD_ITEMDEF_ID := 9500
const GRAND_CASINO_CHIPS_ITEMDEF_ID := 9501
const PRESTIGE_RECOGNITION_HEAT_DELTA := -10
const PRESTIGE_CLEAN_HEAT_CEILING_DELTA := -5
const PRESTIGE_DROP_TIER_BONUS_STEPS := 1
const FIXTURE_PROVENANCE_TOKENS := [
	"ui-",
	"fixture",
	"test",
	"dry-run",
	"meta-home-review",
	"screenshot",
	"post-release",
	"foundation-",
	"layout-",
	"v04-",
]

var _store: Dictionary = {}
var _shared_collection_resolver: CollectionItemResolver
var _home_config: Dictionary = {}
var _owned_instance_index: Dictionary = {}
var _owned_instance_index_source_count := -1
var _unopened_bag_index: Dictionary = {}
var _unopened_bag_index_source_count := -1
var _state_revision := 0
var last_load_outcome: Dictionary = {"ok": false, "outcome": DurableStoreScript.OUTCOME_NONE}


# The autosave is authoritative. Derive leases on entry to Home so even a
# crash between saving a run and saving the collection cannot free its items.
var item_leases := {}
var away_container := -1
var _backup_error := OK
var _validated_primary_sha256 := ""


func start_home_guide() -> void:
	if _store.has("tour"): return
	_store.tour = "card"
	if unopened_bag_count() == 0:
		grant_bag(9000, "first-night/" + str(ticket_shelf().profile_namespace), {"source": "first_night"})


func set_tour(stage: String) -> void:
	_store.tour = stage


func take_packing_notice() -> bool:
	return _store.erase("packing_notice")


func bind_saved_gear(gear: Dictionary) -> void:
	var leases := {}
	away_container = int(gear.get("container", -1))
	for id in gear.get("items", []):
		leases[int(id)] = gear.token
	if item_leases != leases:
		item_leases = leases
		_state_revision += 1


func _init() -> void:
	_replace_store(_default_store())


func _replace_store(store: Dictionary) -> void:
	_store = store
	_rebuild_owned_instance_index()
	_state_revision += 1


func load(backup_on_failure_only := false) -> void:
	var path := store_path()
	last_load_outcome = DurableStoreScript.read_json(path, Callable(self, "_meta_payload_valid"), true, backup_on_failure_only)
	_validated_primary_sha256 = str(last_load_outcome.get("validated_sha256", ""))
	last_load_outcome.erase("validated_sha256")
	var data: Dictionary = last_load_outcome.get("data", {})
	# Keep recovery status for the menu without retaining the entire disk image.
	last_load_outcome.erase("data")
	if not bool(last_load_outcome.get("ok", false)):
		_replace_store(_default_store())
		return
	var legacy := int(data.get("schema_version", 0)) < SCHEMA_VERSION
	_backup_error = OK
	if legacy:
		_backup_error = _preserve_original(path, data)
		if _backup_error != OK:
			last_load_outcome["migration_save_error"] = _backup_error
	var shelf: Variant = data.get("ticket_shelf")
	var needs_save := legacy or not data.has("chosen_container") or not shelf is Dictionary or str(shelf.get("profile_namespace", "")).is_empty()
	# The load result has relinquished its payload. Normalize its records in place.
	var migration := _migrate_fixture_pollution(_normalize_store(data, true))
	_replace_store(migration.store)
	if needs_save or migration.migrated:
		var migration_error := save()
		if migration_error != OK:
			last_load_outcome["migration_save_error"] = migration_error


func _preserve_original(path: String, data: Dictionary) -> Error:
	var original := path + ".pre-home-08"
	if FileAccess.file_exists(original):
		if DurableStoreScript.read_json(original, Callable(self, "_meta_payload_valid")).ok:
			return OK
		return ERR_FILE_CORRUPT
	var source := DurableStoreScript.backup_path(path) if last_load_outcome.get("outcome") == "loaded-backup" else path
	var temp := original + ".tmp"
	var error := DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(temp))
	if error != OK:
		return error
	if DurableStoreScript.read_json(temp, Callable(self, "_meta_payload_valid")).get("data") != data:
		return ERR_FILE_CORRUPT
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(original))


func save() -> Error:
	var records := _store.duplicate(false)
	records.ticket_shelf = _store.ticket_shelf.merged({"copies": {}}, true)
	records = records.duplicate(true)
	var copies: Dictionary = _store.ticket_shelf.copies
	for id in copies:
		records.ticket_shelf.copies[id] = TicketCollection.detached_print(copies[id])
	_replace_store(_normalize_store(records, true))
	return _write_current_store()


func _write_current_store() -> Error:
	if _backup_error != OK:
		return _backup_error
	var payload := _store.duplicate(false)
	payload.ticket_shelf = TicketCollection.for_storage(_store.ticket_shelf)
	# Reuse the schema check only when DurableStore verifies identical bytes.
	var result := DurableStoreScript.write_json_text(store_path(), JSON.stringify(payload), Callable(self, "_meta_payload_valid"), true, _validated_primary_sha256)
	_validated_primary_sha256 = str(result.get("validated_sha256", ""))
	return int(result.get("error", FAILED))


func last_load_result() -> Dictionary:
	return last_load_outcome.duplicate(true)


func _meta_payload_valid(data: Dictionary) -> bool:
	return not data.is_empty() and int(data.get("schema_version", 0)) >= 0


func grant_instance(instance: Dictionary) -> Dictionary:
	_ensure_store_ready()
	var resolver: Variant = _collection_resolver()
	var normalized: Dictionary = resolver.normalize_instance_for_definition(instance)
	var instance_id := _take_next_instance_id()
	normalized["schema_version"] = SCHEMA_VERSION
	normalized["instance_id"] = instance_id
	var instances := JsonCoerceScript._copy_array(_store.get("owned_instances", []))
	instances.append(normalized)
	_store["owned_instances"] = instances
	ticket_shelf().discovered_assets[str(normalized.itemdef_id)] = true
	_owned_instance_index[instance_id] = normalized
	_owned_instance_index_source_count = instances.size()
	return normalized.duplicate(true)


func mint_players_card(instance_data: Dictionary) -> Dictionary:
	var starter_card := bool(instance_data.get("starter_card", false))
	if starter_card:
		for instance_value in owned_instances():
			var existing := JsonCoerceScript._copy_dict(instance_value)
			var existing_stamp := JsonCoerceScript._copy_dict(existing.get("instance_data", {}))
			if _collection_resolver().is_players_card_instance(existing) and bool(existing_stamp.get("starter_card", false)):
				ensure_players_card_carried(int(existing.get("instance_id", 0)))
				_store["starter_card_home_grant_applied"] = true
				return existing
	var instance := {
		"itemdef_id": PLAYERS_CARD_ITEMDEF_ID,
		"potency": 1.0,
		"condition": 0.08,
		"resonance": 1.0,
		"usage": 1.0,
		"source": "grand_casino_players_card",
		"source_id": str(instance_data.get("route", "high_roller_cashout")),
		"instance_data": instance_data.duplicate(true),
	}
	var granted := grant_instance(instance)
	# Keep the exact collection instance in upgraded home loadouts.
	if starter_card:
		ensure_players_card_carried(int(granted.get("instance_id", 0)))
		_store["starter_card_home_grant_applied"] = true
	return granted


func ensure_players_card_carried(instance_id: int) -> Dictionary:
	_ensure_store_ready()
	var instance := _owned_instance(instance_id)
	var resolver: Variant = _collection_resolver()
	if instance.is_empty() or not resolver.is_players_card_instance(instance):
		return {"ok": false, "carried": false, "message": "That Players Card is not owned."}
	var capacity: int = carry_capacity() - ticket_shelf().packed.size() - ticket_shelf().container_packed.size()
	if capacity <= 0:
		return {"ok": false, "carried": false, "message": "The home has no carry container."}
	var loadout := _filtered_packed_ids(_store)
	if loadout.has(instance_id):
		return {"ok": true, "carried": true, "packed_instance_ids": loadout}
	# Starter-card priority never deletes another possession.
	loadout.push_front(instance_id)
	var displaced_instance_ids: Array = []
	while loadout.size() > capacity:
		displaced_instance_ids.append(int(loadout.pop_back()))
	_store["loadout"] = loadout
	return {
		"ok": true,
		"carried": true,
		"packed_instance_ids": loadout.duplicate(),
		"displaced_instance_ids": displaced_instance_ids,
	}


func mint_grand_casino_chip_stack(chip_amount: int, instance_data: Dictionary = {}) -> Dictionary:
	var amount := maxi(0, chip_amount)
	if amount <= 0:
		return {}
	var stamp := instance_data.duplicate(true)
	stamp["chip_amount"] = amount
	stamp["face_value"] = amount
	var instance := {
		"itemdef_id": GRAND_CASINO_CHIPS_ITEMDEF_ID,
		"potency": 1.0,
		"condition": 1.0,
		"resonance": 1.0,
		"usage": 1.0,
		"stack_amount": amount,
		"face_value": amount,
		"source": "grand_casino_shown_the_door",
		"source_id": str(stamp.get("route", "pit_boss_showdown")),
		"instance_data": stamp,
	}
	return grant_instance(instance)


func grant_bag(bagdef_id: int, rng_seed: String = "", metadata: Dictionary = {}) -> Dictionary:
	_ensure_store_ready()
	var receipt := str(metadata.get("ticket_reward_receipt", ""))
	if not receipt.is_empty() and ticket_shelf().reward_receipts.has(receipt):
		return ticket_shelf().reward_receipts[receipt].duplicate(true)
	var bags := JsonCoerceScript._copy_array(_store.get("unopened_bags", []))
	return _append_bag(bags, bagdef_id, rng_seed, metadata, receipt)


# The caller has detached the shelf once for this grant or box opening.
func _append_bag(bags: Array, bagdef_id: int, rng_seed: String, metadata: Dictionary, receipt := "") -> Dictionary:
	var bag := metadata.duplicate(true)
	if bag.has("vendor_key") and not bag.has("instance_id"):
		bag["roll_instance"] = TicketCollection.roll_instance(bag)
	bag["schema_version"] = SCHEMA_VERSION
	bag["instance_id"] = _take_next_instance_id()
	bag["bagdef_id"] = bagdef_id
	bag["rng_seed"] = rng_seed
	if bag.has("product") and not bag.has("opening_seed"):
		bag["opening_seed"] = "%s/%d" % [rng_seed, TicketCollection.roll_instance(bag)]
	var asset_def := Collectibles.wrapper_definition(bag)
	if asset_def > 0:
		ticket_shelf().discovered_assets[str(asset_def)] = true
	if not bag.has("source"):
		bag["source"] = "grant"
	if not bag.has("source_id"):
		bag["source_id"] = ""
	bags.append(bag)
	_store["unopened_bags"] = bags
	_unopened_bag_index[int(bag.get("instance_id", 0))] = bag
	_unopened_bag_index_source_count = bags.size()
	if not receipt.is_empty():
		ticket_shelf().reward_receipts[receipt] = bag.duplicate(true)
	return bag.duplicate(true)


# One durable choice per completed run, retained even after its bag is opened.
func _terminal_bag_claims() -> Dictionary:
	var claims: Variant = _store.get("terminal_bag_claims")
	return claims if claims is Dictionary else {}


func terminal_bag_claim(run_receipt: String) -> Dictionary:
	return JsonCoerceScript._copy_dict(_terminal_bag_claims().get(run_receipt, {}))


func commit_terminal_bag_claim(run_receipt: String, marker: Dictionary, existing_bag: Dictionary = {}) -> Dictionary:
	var receipt := run_receipt.strip_edges()
	if receipt.is_empty():
		return {"ok": false, "message": PlayerTextScript.support_message("The completed run's reward receipt is unavailable.")}
	if not terminal_container_claim(receipt).is_empty():
		return {"ok": false, "message": "Your carried item is already stored at home."}
	var claims := _terminal_bag_claims()
	if claims.has(receipt):
		var recorded := terminal_bag_claim(receipt)
		if int(recorded.get("instance_id", 0)) <= 0 or str(recorded.get("marker_id", "")).is_empty():
			return {"ok": false, "message": PlayerTextScript.support_message("The stored reward receipt could not be verified.")}
		return {"ok": true, "bag": recorded, "reused": true}
	if int(marker.get("bagdef_id", -1)) < 0 or str(marker.get("marker_id", "")).is_empty():
		return {"ok": false, "message": "That bag cannot be extracted."}
	var before := _ticket_rollback()
	var bag := existing_bag.duplicate(true)
	if bag.is_empty():
		bag = grant_bag(int(marker.get("bagdef_id", -1)), str(marker.get("rng_seed", "")), marker)
	claims = claims.duplicate(true)
	claims[receipt] = bag.duplicate(true)
	_store["terminal_bag_claims"] = claims
	var save_error := save()
	if save_error != OK:
		# Discard uncommitted staging without restoring older state.
		_replace_store(before.duplicate(true))
		return {"ok": false, "save_error": save_error, "message": "Collection bag could not be saved. Please try again."}
	return {"ok": true, "bag": bag, "reused": not existing_bag.is_empty()}


# Require the prior generation to prove one matching grant.
func legacy_terminal_bag_claim(run_receipt: String, markers: Array) -> Dictionary:
	var marker_ids := {}
	var marker_seeds := {}
	for value in markers:
		var marker := JsonCoerceScript._copy_dict(value)
		marker_ids[str(marker.get("marker_id", ""))] = true
		marker_seeds[str(marker.get("rng_seed", ""))] = true
	var recorded_ids := {}
	for value in _terminal_bag_claims().values():
		var instance_id := int(value.get("instance_id", 0)) if value is Dictionary else 0
		recorded_ids[instance_id] = true
	var matches: Array = []
	for bag in unopened_bags():
		if not recorded_ids.has(int(bag.get("instance_id", 0))) and marker_ids.has(str(bag.get("marker_id", ""))):
			matches.append(bag)
	for item in owned_instances():
		if not recorded_ids.has(int(item.get("source_bag_instance_id", 0))) and marker_seeds.has(str(item.get("source_rng_seed", ""))):
			return {"ok": false, "message": "An earlier reward may already have been opened. Its claim needs recovery before another bag can be chosen."}
	if matches.is_empty():
		return {"ok": true, "bag": {}}
	var ambiguous := {"ok": false, "message": "An earlier matching reward could not be verified safely. No additional bag was granted."}
	if matches.size() != 1:
		return ambiguous
	var bag := JsonCoerceScript._copy_dict(matches[0])
	var bag_id := int(bag.get("instance_id", 0))
	var backup := DurableStoreScript.read_json(DurableStoreScript.backup_path(store_path()), Callable(self, "_meta_payload_valid"))
	if not bool(backup.get("ok", false)):
		return ambiguous
	var previous := JsonCoerceScript._copy_dict(backup.get("data", {}))
	var previous_ids: Array = []
	for value in JsonCoerceScript._copy_array(previous.get("unopened_bags", [])):
		previous_ids.append(int(JsonCoerceScript._copy_dict(value).get("instance_id", 0)))
	var prior_receipts := JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(previous.get("sal_resale", {})).get("processed_run_receipts", []))
	if bag_id <= 0 or previous_ids.has(bag_id) or int(previous.get("next_instance_id", 0)) != bag_id \
			or int(_store.get("next_instance_id", 0)) != bag_id + 1 or not prior_receipts.has(run_receipt) \
			or not sal_run_receipt_processed(run_receipt):
		return ambiguous
	return {"ok": true, "bag": bag}


func ticket_shelf() -> Dictionary:
	_ensure_store_ready()
	return _store.ticket_shelf


func chase_print() -> Dictionary:
	return ticket_shelf().get("chase_print", {}).duplicate()


func toggle_chase_print(series: String, title: String, edition: String, foil: bool) -> bool:
	var target := TicketCollection.chase_print({"series": series, "type_id": title, "edition": edition, "foil": foil})
	if target.is_empty():
		return false
	var shelf := ticket_shelf()
	var previous := chase_print()
	shelf["chase_print"] = {} if previous.get("slot") == target["slot"] else target
	if save() == OK:
		return true
	ticket_shelf()["chase_print"] = previous
	return false


func note_print_seen(ticket: Dictionary) -> void:
	var key := TicketCollection.Trade.variant_key(ticket)
	if ticket_shelf().discoveries.has(key): return
	ticket_shelf().discoveries[key] = false
	if save() != OK:
		ticket_shelf().discoveries.erase(key)


func collectible_inventory(active_run: RunState = null) -> Dictionary:
	var shelf := ticket_shelf()
	var assets: Array = []
	var reservations: Array = []
	var profile: String = shelf.profile_namespace
	var packed_items := carried_instance_ids()
	var token := str(active_run.narrative_flags.get("scratch_run_token", "")) if active_run != null else ""
	var cargo: Dictionary = active_run.narrative_flags.get(ContainerCarry.CARGO, {}) if active_run != null else {}
	var owned: Dictionary = TicketCollection.Trade.owned(active_run) if active_run != null else {}
	for bag: Dictionary in unopened_bags():
		var id := str(int(bag.instance_id))
		if shelf.container_leases.has(id):
			if shelf.container_leases[id] != token:
				reservations.append(Collectibles.instance_key(profile, bag.get("vendor_key",bag.instance_id)))
			elif cargo.has(id):
				assets.append(Collectibles.record(profile, "container", bag, "in_run"))
		else:
			var place := "hand" if shelf.hand_wrappers.has(id) else "packed" if shelf.container_packed.has(id) else ("opened_seal" if bag.get("seal_broken",false) else "sealed")
			assets.append(Collectibles.record(profile, "container", bag, place))
	for key in cargo:
		var bag: Dictionary = cargo[key]
		if str(bag.get("vendor_key",""))==str(key) and not shelf.container_returns.has(str(key)):
			assets.append(Collectibles.record(profile,"container",bag,"in_run"))
	if active_run != null:
		for gear in active_run.inventory:
			if gear is Dictionary and gear.has("wrapper_collectible"):
				var bonus: Dictionary = gear.wrapper_collectible
				if not shelf.container_returns.has(str(bonus.wrapper_item_key)):
					assets.append(Collectibles.record(profile,"item",bonus,"in_run"))
	for key in owned:
		if not shelf.copies.has(key):
			assets.append(Collectibles.record(profile,"ticket",owned[key],"in_run"))
	for item: Dictionary in owned_instances():
		var place := "loadout" if packed_items.has(int(item.instance_id)) else "home"
		assets.append(Collectibles.record(profile, "item", item, place))
	for id in shelf.copies:
		if shelf.leases.has(id):
			if shelf.leases[id] != token:
				reservations.append(Collectibles.instance_key(profile, id, true))
			elif owned.has(id):
				assets.append(Collectibles.record(profile, "ticket", owned[id], "in_run"))
		else:
			var place := "hand" if shelf.hand_tickets.has(id) else "framed" if shelf.frames.has(id) else "packed" if shelf.packed.has(id) else "home"
			if shelf.binder_slots.values().has(id):
				place = "master_binder"
			elif not shelf.hand_tickets.has(id) and TicketCollection.marked(shelf.copies[id]):
				place = "awaiting_filing"
			assets.append(Collectibles.record(profile, "ticket", shelf.copies[id], place))
	return {"version": 1, "profile_namespace": profile, "assets": assets, "reservations": reservations}


# Transfers never duplicate or reroll it.
func set_home_hand(id: String, wrapper: bool, held: bool) -> bool:
	var shelf := ticket_shelf()
	var members: Dictionary = shelf.hand_wrappers if wrapper else shelf.hand_tickets
	if held:
		if wrapper:
			if not TicketCollection.PRODUCTS.has(sealed_container(int(id)).get("product", "")) or shelf.container_leases.has(id) or id in shelf.container_packed:
				return false
		elif not TicketCollection.available_for_home_hand(shelf, id):
			return false
	if members.has(id) == held: return true
	if held: members[id] = true
	else: members.erase(id)
	if save() == OK: return true
	members = ticket_shelf().hand_wrappers if wrapper else ticket_shelf().hand_tickets
	if held: members.erase(id)
	else: members[id] = true
	return false


func sealed_container(id: int) -> Dictionary:
	_ensure_store_ready()
	return JsonCoerceScript._copy_dict(_unopened_bag_index.get(id, {}))


# These edits change shelf membership only. Save normalizes a private store.
# On failure, detach the restored records from any outstanding shelf views.
func _shelf_rollback(fields: Array) -> Dictionary:
	var before := presentation_snapshot()
	var shelf: Dictionary = before.ticket_shelf.duplicate(false)
	for field in fields:
		shelf[field] = shelf[field].duplicate(false)
	before.ticket_shelf = shelf
	return before


# Rewards can add prints or receipts but never edit a prior one.
# Copy their indexes and detach the full store on failure as above.
func _ticket_rollback() -> Dictionary:
	var before := presentation_snapshot()
	var receipts := {}
	for key in ["terminal_bag_claims", "terminal_container_claims", "terminal_special_outcomes"]:
		receipts[key] = before[key].duplicate(false)
		before[key] = {}
	before.ticket_shelf = before.ticket_shelf.merged({"copies": {}}, true)
	before = before.duplicate(true)
	before.merge(receipts, true)
	before.ticket_shelf.copies = _store.ticket_shelf.copies.duplicate(false)
	return before


# Save before the renderer may disclose a private finish.
func break_wrapper_seal(bag: Dictionary) -> bool:
	var key := TicketCollection.wrapper_key(bag)
	if key.is_empty() or not TicketCollection.PRODUCTS.has(bag.get("product","")): return false
	if ticket_shelf().broken_seals.has(key): return true
	var previous := _shelf_rollback(["broken_seals"])
	ticket_shelf().broken_seals[key] = true
	if save() == OK: return true
	_replace_store(previous.duplicate(true))
	return false


func available_ticket_slots() -> int:
	return maxi(0, carry_capacity() - carried_count(false) - ticket_shelf().container_packed.size())


func pack_container(id: int) -> String:
	var shelf := ticket_shelf()
	var key := str(id)
	if sealed_container(id).is_empty() or shelf.container_leases.has(key):
		return "That container is away from home."
	if shelf.hand_wrappers.has(key): return "Return this wrapper to the shelf first."
	if shelf.container_packed.has(key):
		shelf.container_packed.erase(key)
		return "Container unpacked."
	if shelf.packed.size() >= available_ticket_slots():
		return "Your loadout is full."
	shelf.container_packed.append(key)
	return "Packed for the Punchline. Unopened containers return home."


func retire_missing_loan(kind: String, id: String, resumable_token: String) -> String:
	if kind not in ["ticket", "container"]:
		return "Unknown collectible."
	var shelf := ticket_shelf()
	var paper := kind == "ticket"
	var leases: Dictionary = shelf.leases if paper else shelf.container_leases
	var token := str(leases.get(id, ""))
	if token.is_empty() or token == resumable_token:
		return "Resume this run to return the asset normally."
	if paper:
		shelf.receipts[token + "/" + id] = true
		shelf.copies.erase(id)
	else:
		shelf.container_returns[token + "/" + id] = true
		_remove_bags({int(id): true})
	leases.erase(id)
	return "Missing copy retired. Your discovery stays in the album."


func release_shelf_copy(id: String) -> String:
	var shelf := ticket_shelf()
	if shelf.binder_slots.values().has(id):
		return "Remove this copy from its master binder first."
	if not shelf.copies.has(id) or shelf.hand_tickets.has(id) or shelf.leases.has(id) or shelf.packed.has(id) or shelf.frames.has(id):
		return "Unpack and unframe this copy at home first."
	shelf.copies.erase(id)
	return "Copy retired. Your discovery stays in the album."


func ticket_capacity() -> int:
	return 12 + storage_slots()


func _award_set(series: String) -> void:
	var shelf := ticket_shelf()
	if shelf.trophies.has(series): return
	var progress := TicketCollection.progress(shelf, series)
	if progress.x == 0 or progress.x != progress.y: return
	shelf.trophies[series] = TicketCollection.Series.name_of(series)
	var key := "master/" + series
	grant_bag(int(_meta_home_config().set_reward), key, {"ticket_reward_receipt": key, "source": "master_binder", "source_id": series})


func move_ticket(id: String, target: String) -> String:
	var shelf := ticket_shelf()
	if not shelf.copies.has(id) or shelf.leases.has(id): return "Finish the saved night to bring this ticket back."
	var copy: Dictionary = shelf.copies[id]
	var marked := TicketCollection.marked(copy)
	var slot := TicketCollection.Trade.variant_key(copy)
	if target == TicketCollection.location(shelf, id): return "Already there."
	if target not in ["Shelf", "Box", "Frame", "Hand", "Binder", "Packed"]: return "Choose a place."
	if marked and target in ["Frame", "Packed", "Shelf"]: return "Only untouched tickets go there."
	if target == "Frame" and shelf.frames.size() >= TicketCollection.FRAME_CAPACITY: return "All six frames are full."
	if target == "Packed" and shelf.packed.size() >= available_ticket_slots(): return "Your bag is full."
	if target == "Binder" and shelf.binder_slots.has(slot): return "That space is taken. Choose a replacement in the binder."
	var before := _ticket_rollback() if target == "Binder" else _shelf_rollback(["frames", "packed", "hand_tickets", "binder_slots"])
	shelf.frames.erase(id)
	shelf.packed.erase(id)
	shelf.hand_tickets.erase(id)
	if shelf.binder_slots.get(slot) == id: shelf.binder_slots.erase(slot)
	match target:
		"Frame": shelf.frames.append(id)
		"Packed": shelf.packed.append(id)
		"Hand":
			if not TicketCollection.available_for_home_hand(shelf, id):
				_replace_store(before.duplicate(true))
				return "That ticket is finished."
			shelf.hand_tickets[id] = true
		"Binder":
			var message := change_binder_slot(TicketCollection.set_for_print(copy), TicketCollection.Edition.of(copy), bool(copy.get("foil",false)), copy.type_id, id, false)
			if ticket_shelf().binder_slots.get(slot) != id: _replace_store(before.duplicate(true))
			return message
	if save() != OK:
		_replace_store(before.duplicate(true))
		return "Couldn’t save. The ticket stayed where it was."
	return "Moved to " + target.to_lower() + "."


func dead_tickets() -> Array:
	var shelf := ticket_shelf()
	return TicketCollection.shelf_ids(shelf).filter(func(id):
		var copy: Dictionary = shelf.copies[id]
		return copy.get("paid", false) or (copy.get("settled", false) and int(copy.get("payout", 0)) == 0))


func clear_dead_tickets(ids: Array) -> String:
	var before := _shelf_rollback(["copies"])
	var current := dead_tickets()
	for id in ids:
		if current.has(id): ticket_shelf().copies.erase(id)
	if save() != OK:
		_replace_store(before.duplicate(true))
		return "Couldn’t save. No tickets cleared."
	return "Cleared finished tickets. Your discoveries are safe."


func change_binder_slot(series: String, edition: String, foil: bool, title: String, id: String, removing: bool, expected_replacement := "", from_hand := false) -> String:
	var shelf := ticket_shelf()
	var titles := TicketCollection.Series.titles(series)
	if not TicketCollection.Series.SETS.has(series) or not titles.has(title):
		return "That page is unavailable."
	if not Collectibles.EDITIONS.has(TicketCollection.Edition.canonical(edition)):
		return "Unknown edition."
	var slot := TicketCollection.slot_key(title, edition, foil)
	var copy: Dictionary = shelf.copies.get(id, {})
	if copy.is_empty() or TicketCollection.Trade.variant_key(copy) != slot or shelf.leases.has(id):
		return "That copy is unavailable at home."
	var placed := str(shelf.binder_slots.get(slot, ""))
	if removing:
		if placed != id: return "That slot has changed."
	elif placed != expected_replacement:
		return "That slot has changed."
	elif not placed.is_empty() and (not TicketCollection.marked(shelf.copies[placed]) or TicketCollection.marked(copy)):
		return "Only an unscratched match can replace a scratched copy."
	elif from_hand and (not shelf.hand_tickets.has(id) or not TicketCollection.available_for_home_hand(shelf,id)):
		return "That copy is no longer in your hand."
	elif not from_hand and (shelf.hand_tickets.has(id) or shelf.packed.has(id) or shelf.frames.has(id)):
		return "Choose an available shelf copy."
	var before := _ticket_rollback()
	var reward := 0
	if not placed.is_empty() and TicketCollection.marked(shelf.copies[placed]):
		shelf.copies.erase(placed)
	if removing:
		shelf.binder_slots.erase(slot)
	else:
		if from_hand: shelf.hand_tickets.erase(id)
		shelf.binder_slots[slot] = id
		var page := TicketCollection.page_key(series, edition, foil)
		if not shelf.claimed_pages.has(page):
			var complete := titles.all(func(t): return shelf.binder_slots.has(TicketCollection.slot_key(t, edition, foil)))
			if complete:
				reward = TicketCollection.page_bonus(foil)
				shelf.claimed_pages[page] = true
				_set_gold_balance(int(_store.gold_balance) + reward, "Completed binder page", false)
		_award_set(series)
	if save() != OK:
		_replace_store(before.duplicate(true))
		return "Could not save the binder. Please try again."
	if reward > 0:
		gold_delta_applied.emit(reward)
		return "Page complete! +%d gold." % reward
	if removing: return "Scratched copy discarded." if TicketCollection.marked(copy) else "Returned to the Ticket Shelf."
	return "Filed in the master set."


func redeem_ticket_gold(offers: Dictionary) -> Dictionary:
	var shelf := ticket_shelf()
	var current := TicketCollection.gold_claims(shelf)
	var total := 0
	for id: String in offers:
		if not current.has(id) or current[id] != offers[id]:
			return {"ok": false, "message": "Those tickets are no longer available for that amount."}
		total += int(current[id])
	if total == 0:
		return {"ok": false, "message": "No unpaid winners to redeem."}
	var previous_balance := int(_store.gold_balance)
	var unpaid := {}
	for id: String in offers:
		unpaid[id] = shelf.copies[id]
		var receipt: Dictionary = shelf.copies[id].duplicate(false)
		receipt.merge({"paid": true, "redeemed_by": "sal", "redeemed_gold": current[id]}, true)
		shelf.copies[id] = receipt
	var previous_history: Array = _store.gold_history.duplicate()
	_set_gold_balance(previous_balance + total, "Winning tickets", false)
	if save() != OK:
		ticket_shelf().copies.merge(unpaid, true)
		_store.gold_history = previous_history
		_store.gold_balance = previous_balance
		return {"ok": false, "message": "Could not save the gold payout. Your tickets are still unpaid."}
	gold_delta_applied.emit(total)
	return {"ok": true, "gold": total, "message": "Paid %d gold · Balance %d gold" % [total, _store.gold_balance]}


func sal_machine_window() -> int:
	return SalPrints.machine_window(int(Time.get_unix_time_from_system()), ticket_shelf().profile_namespace)


func sal_machine_state() -> Dictionary:
	var shelf := ticket_shelf()
	var previous: Dictionary = shelf.get(SalPrints.MACHINE, {})
	var machine := SalPrints.advance_machine(shelf, sal_machine_window())
	if is_same(machine, previous): return previous
	shelf[SalPrints.MACHINE] = machine
	if save() != OK:
		ticket_shelf()[SalPrints.MACHINE] = previous
		return {}
	return ticket_shelf()[SalPrints.MACHINE]


func _vend_sal_stock(id: String) -> Dictionary:
	var machine := sal_machine_state()
	var shelf := ticket_shelf()
	for index in machine.get("stock", []).size():
		var row: Dictionary = machine.stock[index]
		if int(row.remaining) < 1: continue
		var offer := SalPrints.machine_offer(shelf, row, index)
		if offer.id != id: continue
		if int(_store.gold_balance) < int(offer.gold):
			return {"ok":false, "message":"You need %d gold." % offer.gold}
		if not row.has("product") and TicketCollection.loose_count(shelf) >= ticket_capacity():
			return {"ok":false, "message":"Your ticket box is full."}
		var before := _ticket_rollback()
		var item: Dictionary
		var where: String
		if row.has("product"):
			var bag := SalPrints.Cabinet.wrapper(row, id, SalPrints.LABELS[SalPrints.MACHINE])
			bag.purchase_gold = offer.gold
			item = grant_bag(bag.bagdef_id, id, bag)
			where = "Bag Shelf"
		else:
			item = SalPrints.mint(offer, SalPrints.MACHINE)
			TicketCollection.remember(shelf, id, item)
			row.next_serial = int(row.next_serial) + 1
			where = "ticket box"
		row.remaining = int(row.remaining) - 1
		_set_gold_balance(int(_store.gold_balance) - int(offer.gold), "Ticket machine", false)
		if save() != OK:
			_replace_store(before.duplicate(true))
			return {"ok":false, "message":"Could not save your purchase."}
		gold_delta_applied.emit(-int(offer.gold))
		return {"ok":true, "item":item, "message":"%s filed in your %s." % [item.display_name, where]}
	return {"ok":false, "message":"That copy is no longer in the machine."}


func sal_print_offers(shop: String) -> Array[Dictionary]:
	if shop == SalPrints.MACHINE:
		var offers: Array[Dictionary] = []
		var stock: Array = sal_machine_state().get("stock", [])
		for i in stock.size():
			if stock[i].remaining > 0:
				offers.append(SalPrints.machine_offer(ticket_shelf(), stock[i], i))
		return offers
	return SalPrints.offers(ticket_shelf(), shop, SalPrints.today())


func take_sal_print(shop: String, offer_id: String, trade_id := "") -> Dictionary:
	if shop == SalPrints.MACHINE: return _vend_sal_stock(offer_id) if trade_id.is_empty() else {"ok":false, "message":"The machine takes gold."}
	var shelf := ticket_shelf()
	var offer := {}
	for row in sal_print_offers(shop):
		if row.id == offer_id:
			offer = row
			break
	if offer.is_empty(): return {"ok": false, "message": "That ticket is gone. Check the current stock."}
	if not SalPrints.tradeable(shelf, trade_id, offer.face_price):
		return {"ok": false, "message": "Choose an untouched ticket in your hand with enough face value."}
	var before := _ticket_rollback()
	var ticket := SalPrints.mint(offer, shop)
	shelf.hand_tickets.erase(trade_id)
	shelf.copies.erase(trade_id)
	var ledger: Dictionary = shelf.get(shop, {})
	if int(ledger.get("period", -1)) != offer.period:
		ledger = {"period": offer.period, "taken": []}
	ledger.taken.append(str(offer.slot))
	shelf[shop] = ledger
	TicketCollection.remember(shelf, offer_id, ticket)
	if save() != OK:
		_replace_store(before.duplicate(true))
		return {"ok": false, "message": "Could not save. Your gold, tickets and Sal's stock are unchanged."}
	return {"ok": true, "message": "%s is in your home ticket box." % TicketCollection.Trade.label(ticket)}


func buy_ticket_product(product: String, series: String = "roadside") -> String:
	var shelf := ticket_shelf()
	var sku := series + "/" + product
	if not TicketCollection.Series.SETS.has(series) or not TicketCollection.PRODUCTS.has(product) or int(shelf.sal.get(sku, 0)) < 1:
		return "Sold out."
	var price := TicketCollection.product_price(product, series)
	if int(_store.gold_balance) < price:
		return "Not enough gold."
	var wrapper := _grant_ticket_product(product, series, "Sal", "sal/%d" % int(_store.next_instance_id), price)
	if wrapper.is_empty():
		return "Sal has no stock."
	shelf.sal[sku] = int(shelf.sal[sku]) - 1
	add_gold(-price, "Ticket supplies")
	return "%s added to your Bag Shelf." % wrapper.display_name


func grant_developer_booster(series: String) -> Dictionary:
	if PersistencePathsScript.distribution_build():
		return {"ok": false, "message": "Developer grants are disabled in this build."}
	if not TicketCollection.Series.SETS.has(series):
		return {"ok": false, "message": "Choose a ticket collection."}
	var before := snapshot()
	var box := _grant_ticket_product("booster", series, "Developer Settings", "developer/booster/%d" % int(_store.next_instance_id))
	if box.is_empty():
		return {"ok": false, "message": "The booster box catalog is unavailable."}
	if save() != OK:
		_replace_store(before)
		return {"ok": false, "message": "Could not save the booster box. Try again."}
	return {"ok": true, "message": "%s (#%d) added to your home shelf." % [box.display_name, box.instance_id]}


func _grant_ticket_product(product: String, series: String, source: String, seed_key: String, paid_gold := -1) -> Dictionary:
	var options := _collection_resolver().bag_item_definitions("", "blue")
	if options.is_empty():
		return {}
	var wrapper := TicketCollection.metadata(product, seed_key, "", series)
	wrapper["source"] = source
	if paid_gold >= 0: wrapper.purchase_gold = paid_gold
	return grant_bag(int(options[0].itemdef_id), seed_key, wrapper)


func open_bag(instance_id: int) -> Dictionary:
	_ensure_store_ready()
	if ticket_shelf().container_leases.has(str(instance_id)) or ticket_shelf().container_packed.has(str(instance_id)):
		return {"ok": false, "message": "Unpack this container at home before opening it."}
	var bags := JsonCoerceScript._copy_array(_store.get("unopened_bags", []))
	var bag_index := -1
	var bag: Dictionary = {}
	for index in range(bags.size()):
		var candidate: Dictionary = bags[index] if bags[index] is Dictionary else {}
		if int(candidate.get("instance_id", -1)) == instance_id:
			bag_index = index
			bag = candidate
			break
	if bag_index < 0:
		return {"ok": false, "message": "That bag is no longer unopened."}
	var product := str(bag.get("product", ""))
	var shelf := ticket_shelf()
	if bag.has("product") and not TicketCollection.PRODUCTS.has(product):
		return {"ok": false, "message": "This sealed product needs a newer catalog."}
	if product == "pack":
		var prints := TicketCollection.mint_pack(bag)
		if prints.size() != TicketCollection.Series.PACK_SIZE:
			return {"ok": false, "message": "The ticket edition is unavailable."}
		var names: Array[String] = []
		var discoveries: Array = []
		for ticket: Dictionary in prints:
			if not shelf.discoveries.get(TicketCollection.Trade.variant_key(ticket), false):
				discoveries.append(ticket)
			TicketCollection.remember(shelf, ticket.copy_id, ticket)
			if shelf.hand_wrappers.has(str(instance_id)): shelf.hand_tickets[ticket.copy_id] = true
			names.append(TicketCollection.Trade.label(ticket))
		shelf.hand_wrappers.erase(str(instance_id))
		bags.remove_at(bag_index)
		_store.unopened_bags = bags
		_rebuild_owned_instance_index()
		return {"ok": true, "bag": bag, "tickets": prints, "discoveries": discoveries, "definition": {"display_name": TicketCollection.wrapper_name(bag), "tier": "blue"}, "message": "\n".join(names)}
	var child_count := int(TicketCollection.PRODUCTS.get(product, {}).get("packs", 0))
	if not can_accept_owned_instance():
		return {"ok": false, "message": "No room at Home."}
	var resolver := _collection_resolver()
	var rng := _meta_rng()
	var contents := TicketCollection.roll_contents(bag,resolver,rng)
	if contents.is_empty(): return {"ok":false,"message":"That bag definition has no item options."}
	var definition: Dictionary = contents.definition
	bags.remove_at(bag_index)
	_store["unopened_bags"] = bags
	if child_count == 0: _store["meta_rng"] = rng.snapshot()
	var granted := grant_instance(contents.item)
	var children := []
	for wrapper: Dictionary in contents.packs:
		var child := _append_bag(bags, int(bag.bagdef_id), wrapper.rng_seed, wrapper)
		children.append(child)
		if shelf.hand_wrappers.has(str(instance_id)): shelf.hand_wrappers[str(child.instance_id)] = true
	shelf.hand_wrappers.erase(str(instance_id))
	var run_item: Dictionary = resolver.resolve_run_item(granted)
	var reveal := {
		"bag": bag.duplicate(true),
		"item": granted.duplicate(true),
		"definition": definition,
		"run_item": run_item,
		"condition_band": JsonCoerceScript._copy_dict(run_item.get("meta_collection", {})).get("condition_band", ""),
	}
	return {
		"ok": true,
		"message": "%s and %d sealed %s packs." % [definition.display_name, child_count, TicketCollection.Edition.of(bag)] if child_count > 0 else "Opened %s." % str(bag.get("display_name", "bag")),
		"packs": children,
		"definition": definition,
		"bag": bag.duplicate(true),
		"item": granted.duplicate(true),
		"run_item": run_item,
		"reveal": reveal,
	}


func open_shelf_ticket_product(id: int) -> Dictionary:
	if not ticket_shelf().hand_wrappers.has(str(id)) or not TicketCollection.PRODUCTS.has(sealed_container(id).get("product","")):
		return {"ok":false,"message":"That wrapper is unavailable."}
	# open_bag replaces the bag and item arrays. Only these shelf maps
	# change in place, including when a carton grants child packs and gear.
	var before := _shelf_rollback(["copies", "discoveries", "hand_tickets", "hand_wrappers", "discovered_assets"])
	var result := open_bag(id)
	if not result.ok: return result
	if save() != OK:
		_replace_store(before.duplicate(true))
		return {"ok":false,"message":"Could not save the opening. The wrapper is still sealed."}
	return result


func housing_tier() -> String:
	_ensure_store_ready()
	return str(_store.get("housing_tier", HOUSING_BACK_ALLEY))


func housing_definition(tier: String = "") -> Dictionary:
	var config := _meta_home_config()
	var housing := JsonCoerceScript._copy_dict(config.get("housing", {}))
	var clean_tier := tier.strip_edges()
	if clean_tier.is_empty():
		clean_tier = housing_tier()
	return JsonCoerceScript._copy_dict(housing.get(clean_tier, {}))


func next_housing_upgrade() -> Dictionary:
	_ensure_store_ready()
	var order := _housing_order()
	var current := housing_tier()
	var current_index := order.find(current)
	if current_index < 0 or current_index >= order.size() - 1:
		return {}
	var next_tier := str(order[current_index + 1])
	var definition := housing_definition(next_tier)
	definition["tier"] = next_tier
	definition["price"] = maxi(0, int(definition.get("upgrade_price", 0)))
	definition["affordable"] = int(_store.get("gold_balance", 0)) >= int(definition.get("price", 0))
	return definition


func purchase_housing_upgrade() -> Dictionary:
	_ensure_store_ready()
	var upgrade := next_housing_upgrade()
	if upgrade.is_empty():
		return {"ok": false, "message": "No further home upgrade is available."}
	var price := maxi(0, int(upgrade.get("price", 0)))
	var gold := int(_store.get("gold_balance", 0))
	if gold < price:
		return {"ok": false, "message": "Not enough gold for that home upgrade."}
	var tier := str(upgrade.get("tier", ""))
	_set_gold_balance(gold - price, "Moved to " + str(upgrade.display_name))
	_store["housing_tier"] = tier
	var home := JsonCoerceScript._copy_dict(_store.get("meta_home", {}))
	home["current_location"] = "home"
	home["housing_tier"] = tier
	_store["meta_home"] = home
	_store["loadout"] = _filtered_packed_ids(_store)
	return {
		"ok": true,
		"message": "Home upgraded to %s." % str(upgrade.get("display_name", tier.capitalize())),
		"housing_tier": tier,
		"gold_balance": int(_store.get("gold_balance", 0)),
	}


func containers() -> Array:
	var rows: Array = _store.owned_containers.duplicate(true)
	var chosen := int(_store.chosen_container)
	rows.sort_custom(func(a, b):
		if int(a.instance_id) == chosen: return int(b.instance_id) != chosen
		return int(b.instance_id) != chosen and a.capacity > b.capacity)
	return rows


func choose_container(id: int) -> Dictionary:
	var rows := containers()
	for row in rows:
		if int(row.instance_id) != id: continue
		if carried_count() > int(Carry.config().pockets) + int(row.capacity):
			return {"ok": false, "message": "Put something away first."}
		if stored_count() > storage_slots() + int(rows[0].capacity) - int(row.capacity):
			return {"ok": false, "message": "Take something out of storage first."}
		_store.chosen_container = id
		_state_revision += 1
		return {"ok": true, "message": "Using the %s." % str(row.item_id).capitalize()}
	return {"ok": false, "message": "That container is no longer here."}


func storage_slots() -> int:
	var total := int(housing_definition().storage_slots)
	for row in containers().slice(1):
		total += int(row.capacity)
	return total


func carry_capacity() -> int:
	return int(Carry.config().pockets) + int(containers()[0].capacity)


func carried_count(include_tickets := true) -> int:
	var used := 0
	for id in carried_instance_ids():
		used += _space(_owned_instance_view(int(id)))
	if include_tickets:
		used += ticket_shelf().packed.size() + ticket_shelf().container_packed.size()
	return used


func _space(instance: Dictionary) -> int:
	return Carry.space(_collection_resolver().definition_item_id(instance))


func stored_count() -> int:
	var packed := carried_instance_ids()
	var used := 0
	for instance in _store.owned_instances:
		if not packed.has(int(instance.instance_id)): used += _space(instance)
	return used


func total_owned_capacity() -> int:
	return storage_slots() + carry_capacity()


func can_accept_owned_instance() -> bool:
	return stored_count() < storage_slots()


func trade_up_unlocked() -> bool:
	var definition := housing_definition()
	return bool(definition.get("trade_up", false))


func terminal_container_claim(run_receipt: String) -> Dictionary:
	var claims: Dictionary = _store.get("terminal_container_claims", {})
	return JsonCoerceScript._copy_dict(claims.get(run_receipt, {}))


func commit_terminal_container_claim(run_receipt: String, item_id: String, loaded_items: Array = []) -> Dictionary:
	if run_receipt.is_empty():
		return {"ok": false, "message": "The completed run's reward receipt is unavailable."}
	if not terminal_bag_claim(run_receipt).is_empty():
		return {"ok": false, "message": "Your sealed reward is already stored at home."}
	var existing := terminal_container_claim(run_receipt)
	if not existing.is_empty():
		return {"ok": true, "container": existing}
	var before := _ticket_rollback()
	var container := grant_container(item_id)
	if container.is_empty():
		CollectionItemResolverScript.prepare_keepsakes(loaded_items)
		var definition_id := CollectionItemResolverScript.keepsake_itemdef_id(item_id)
		var definition: Dictionary = _collection_resolver().item_definition(definition_id)
		if definition.get("id", "") != item_id or item_id.is_empty():
			return {"ok": false, "message": "That item cannot be brought home."}
		container = grant_instance({"itemdef_id": definition_id, "condition": 1.0, "usage": 1.0})
		container["item_id"] = item_id
	var claims: Dictionary = _store["terminal_container_claims"]
	claims[run_receipt] = container
	if save() != OK:
		_replace_store(before.duplicate(true))
		return {"ok": false, "message": "Your item could not be saved. Choose it again to retry."}
	return {"ok": true, "container": container}


func grant_container(item_id: String) -> Dictionary:
	_ensure_store_ready()
	var clean_id := item_id.strip_edges()
	var capacity := Carry.size_of(clean_id)
	if clean_id.is_empty() or capacity <= 0:
		return {}
	var container := {
		"item_id": clean_id,
		"instance_id": _take_next_instance_id(),
		"capacity": capacity,
	}
	var containers := JsonCoerceScript._copy_array(_store.get("owned_containers", []))
	containers.append(container)
	_store["owned_containers"] = containers
	return container.duplicate(true)


func pack_instance(instance_id: int) -> Dictionary:
	if item_leases.has(instance_id):
		return {"ok": false, "message": AWAY_MESSAGE}
	_ensure_store_ready()
	if instance_id <= 0 or not _owned_instance_index.has(instance_id):
		return {"ok": false, "message": "That item is not owned."}
	var resolver: Variant = _collection_resolver()
	if not resolver.is_loadout_eligible(_owned_instance(instance_id)):
		return {"ok": false, "message": "Grand Casino Chips stay in meta storage until Sal fences them."}
	var loadout := _filtered_packed_ids(_store)
	if loadout.has(instance_id):
		return {"ok": true, "message": "Item is already packed.", "packed_instance_ids": loadout}
	if carried_count() + _space(_owned_instance(instance_id)) > carry_capacity():
		return {"ok": false, "message": "No room. You’re carrying %d of %d." % [carried_count(), carry_capacity()]}
	_clear_display(instance_id)
	loadout.append(instance_id)
	_store["loadout"] = loadout
	return {"ok": true, "message": "Item packed.", "packed_instance_ids": loadout}


func unpack_instance(instance_id: int) -> Dictionary:
	if item_leases.has(instance_id):
		return {"ok": false, "message": AWAY_MESSAGE}
	_ensure_store_ready()
	var loadout := _filtered_packed_ids(_store)
	if loadout.has(instance_id) and stored_count() + _space(_owned_instance(instance_id)) > storage_slots():
		return {"ok": false, "message": "No room at Home."}
	loadout.erase(instance_id)
	_store["loadout"] = loadout
	return {"ok": true, "message": "Item unpacked.", "packed_instance_ids": loadout}


func carried_instance_ids() -> Array:
	_ensure_store_ready()
	return _filtered_packed_ids(_store)


func _carried_run_items(carried_ids: Array, prestige_card_ids: Array) -> Array:
	var carried_lookup := {}
	for carried_id in carried_ids:
		carried_lookup[int(carried_id)] = true
	var resolver: Variant = _collection_resolver()
	var run_items: Array = []
	_ensure_store_ready()
	# Preserve collection order. The resolver detaches each selected item.
	var owned: Array = _store.owned_instances if _store.get("owned_instances") is Array else []
	for instance in owned:
		if instance is not Dictionary or not carried_lookup.has(int(instance.get("instance_id", 0))):
			continue
		if resolver.is_players_card_instance(instance):
			prestige_card_ids.append(int(instance.get("instance_id", 0)))
		var run_item: Dictionary = resolver.resolve_run_item(instance)
		if not run_item.is_empty():
			run_items.append(run_item)
	return run_items


func normal_run_start_modifiers() -> Dictionary:
	var carried_ids := carried_instance_ids().filter(func(id): return not item_leases.has(int(id)))
	var prestige_card_ids: Array = []
	var run_items := _carried_run_items(carried_ids, prestige_card_ids)
	var result := {
		"home_archetype_id": str(housing_definition().get("archetype_id", HOUSING_BACK_ALLEY)),
		"meta_collection_enabled": true,
		"home_cash": int(_meta_home_config().get("starting_cash", 100)),
		"meta_collection_carried_instance_ids": carried_ids,
		"meta_collection_loadout": run_items,
		"meta_collection_containers": _container_rows_for(run_items),
		"chosen_container": _store.chosen_container,
		"home_waiting": int(housing_definition().waiting_items),
	}
	if not prestige_card_ids.is_empty():
		var prestige := _collection_resolver().prestige_config()
		result["grand_casino_prestige"] = true
		result["grand_casino_prestige_card_instance_ids"] = prestige_card_ids
		result["grand_casino_prestige_recognition_heat_delta"] = mini(0, int(prestige.get("recognition_heat_delta", PRESTIGE_RECOGNITION_HEAT_DELTA)))
		result["grand_casino_prestige_clean_heat_ceiling_delta"] = mini(0, int(prestige.get("clean_heat_ceiling_delta", PRESTIGE_CLEAN_HEAT_CEILING_DELTA)))
		result["meta_collection_drop_tier_bonus_steps"] = maxi(0, int(prestige.get("drop_tier_bonus_steps", PRESTIGE_DROP_TIER_BONUS_STEPS)))
	return result


func carried_container_rows() -> Array:
	return _container_rows_for(_carried_run_items(carried_instance_ids(), []))


func _container_rows_for(packed_items: Array) -> Array:
	var rows: Array = []
	var packed_index := 0
	var container_index := 0
	for container_value in containers():
		var container := JsonCoerceScript._copy_dict(container_value)
		var item_id := str(container.get("item_id", "bag")).strip_edges()
		var capacity := maxi(0, int(container.get("capacity", Carry.size_of(item_id))))
		if item_id.is_empty() or capacity <= 0:
			continue
		container_index += 1
		var item_ids: Array = []
		var item_definitions := {}
		while container_index == 1 and packed_index < packed_items.size() and item_ids.size() < capacity + int(Carry.config().pockets):
			var packed_item: Dictionary = JsonCoerceScript._copy_dict(packed_items[packed_index])
			packed_index += 1
			var packed_item_id := str(packed_item.get("id", "")).strip_edges()
			if packed_item_id.is_empty():
				continue
			item_ids.append(packed_item_id)
			item_definitions[packed_item_id] = packed_item
		rows.append({
			"id": "meta_%s_%02d" % [item_id, int(container.instance_id) + 1],
			"item_id": item_id,
			"capacity": capacity,
			"items": item_ids,
			"item_definitions": item_definitions,
			"meta_loadout": true,
			"meta_container_instance_id": maxi(0, int(container.get("instance_id", 0))),
		})
	return rows


func apply_failure_decay(carried_ids: Array, rng_seed: String) -> Array:
	_ensure_store_ready()
	var wanted_ids := {}
	for id_value in carried_ids:
		var instance_id := int(id_value)
		if instance_id > 0:
			wanted_ids[instance_id] = true
	if wanted_ids.is_empty():
		return []
	var bounds: Array = _meta_home_config().get("wear_per_loss", [0.02, 0.075])
	var next_instances: Array = []
	var decayed: Array = []
	var deleted_ids: Array = []
	var resolver: Variant = _collection_resolver()
	for instance_value in JsonCoerceScript._copy_array(_store.get("owned_instances", [])):
		var instance := JsonCoerceScript._copy_dict(instance_value)
		var instance_id := int(instance.get("instance_id", 0))
		if wanted_ids.has(instance_id):
			var after: Dictionary = resolver.normalize_instance_for_definition(instance)
			if resolver.is_players_card_instance(after):
				after["deleted"] = true
				after["destroyed_forever"] = true
				after["failure_rng_seed"] = "%s|%d" % [rng_seed, instance_id]
				deleted_ids.append(instance_id)
				decayed.append(after.duplicate(true))
				continue
			var roll := RandomNumberGenerator.new()
			after["failure_rng_seed"] = "%s|%d" % [rng_seed, instance_id]
			roll.seed = str(after.failure_rng_seed).hash()
			var loss := roll.randf_range(float(bounds[0]), float(bounds[1]))
			after.usage = maxf(0.0, float(after.usage) - loss)
			after["failure_durability_loss"] = loss
			next_instances.append(after)
			decayed.append(after.duplicate(true))
		else:
			next_instances.append(instance)
	_store["owned_instances"] = next_instances
	_rebuild_owned_instance_index()
	if not deleted_ids.is_empty():
		var loadout := _filtered_packed_ids(_store)
		for deleted_id in deleted_ids:
			loadout.erase(int(deleted_id))
		_store["loadout"] = loadout
	return decayed


func sale_quote(kind: String, instance_id: int) -> Dictionary:
	_ensure_store_ready()
	var clean_kind := kind.strip_edges().to_lower()
	if clean_kind == "container": return _container_quote(instance_id)
	if clean_kind == SALE_KIND_BAG:
		return _bag_sale_quote(instance_id)
	return _item_sale_quote(instance_id)


func _tier_sale_price(kind: String, tier: String) -> int:
	var prices: Variant = _meta_home_config().get("sale_prices")
	if prices is not Dictionary:
		return 1
	var tiers: Variant = prices.get(kind)
	return maxi(1, int(tiers.get(tier, 1))) if tiers is Dictionary else 1


func ordinary_collection_price_breakdown(instance: Dictionary, listing_mode: String = LISTING_MODE_PAWN) -> Dictionary:
	var definition := _collection_resolver()._item_definition_view(int(instance.get("itemdef_id", -1)))
	return _collection_price(instance, definition, listing_mode)


# Ordinary collectibles only need the four clamped rolls and the instance ID.
func _collection_price(instance: Dictionary, definition: Dictionary, listing_mode: String) -> Dictionary:
	if definition.is_empty() or str(definition.get("item_class", CollectionItemResolverScript.ITEM_CLASS_COLLECTION)) != CollectionItemResolverScript.ITEM_CLASS_COLLECTION:
		return {"ok": false, "message": "That item does not use Sal's collection price curve."}
	var floats := {
		"potency": clampf(float(instance.get("potency", 0.0)), 0.0, 1.0),
		"condition": clampf(float(instance.get("condition", 0.0)), 0.0, 1.0),
		"resonance": clampf(float(instance.get("resonance", 0.0)), 0.0, 1.0),
		"usage": clampf(float(instance.get("usage", 0.0)), 0.0, 1.0),
	}
	var potency_score := snappedf(pow(absf(2.0 * float(floats.get("potency", 0.0)) - 1.0), 4.0), 0.000000000001)
	var resonance_score := snappedf(pow(absf(2.0 * float(floats.get("resonance", 0.0)) - 1.0), 4.0), 0.000000000001)
	var usage_score := float(floats.usage)
	var condition_score := snappedf(pow(float(floats.get("condition", 0.0)), 4.0), 0.000000000001)
	var scores := {
		"potency": potency_score,
		"condition": condition_score,
		"resonance": resonance_score,
		"usage": usage_score,
	}
	var contributions := {
		"potency": snappedf(0.5 * potency_score, 0.000000000001),
		"condition": snappedf(0.5 * condition_score, 0.000000000001),
		"resonance": snappedf(0.5 * resonance_score, 0.000000000001),
		"usage": snappedf(0.5 * usage_score, 0.000000000001),
	}
	var rarity_multiplier := snappedf(clampf(
		1.0
		+ float(contributions.get("potency", 0.0))
		+ float(contributions.get("condition", 0.0))
		+ float(contributions.get("resonance", 0.0))
		+ float(contributions.get("usage", 0.0)),
		1.0,
		3.0
	), 0.000000000001)
	var tier := str(definition.get("tier", "blue"))
	var tier_base := _tier_sale_price("items", tier)
	var pawn_quote := maxi(1, int(round(float(tier_base) * rarity_multiplier * usage_score)))
	var mode := listing_mode.strip_edges().to_lower()
	if not [LISTING_MODE_PAWN, LISTING_MODE_NORMAL, LISTING_MODE_STARTER_DISCOUNT, LISTING_MODE_STARTER_BUYBACK, LISTING_MODE_MOCKING_RELIST].has(mode):
		mode = LISTING_MODE_PAWN
	var listing_multiplier := 1.0
	var final_price := pawn_quote
	match mode:
		LISTING_MODE_NORMAL:
			listing_multiplier = 1.5
			final_price = maxi(pawn_quote + 1, int(ceil(float(pawn_quote) * listing_multiplier)))
		LISTING_MODE_STARTER_DISCOUNT:
			listing_multiplier = 0.75
			final_price = maxi(1, int(round(float(pawn_quote) * listing_multiplier)))
		LISTING_MODE_STARTER_BUYBACK:
			listing_multiplier = 1.25
			final_price = maxi(1, int(ceil(float(pawn_quote) * listing_multiplier)))
		LISTING_MODE_MOCKING_RELIST:
			listing_multiplier = 10.0
			final_price = maxi(1, int(ceil(float(pawn_quote) * listing_multiplier)))
	return {
		"ok": true,
		"itemdef_id": int(instance.get("itemdef_id", -1)),
		"instance_id": maxi(0, int(instance.get("instance_id", 0))),
		"display_name": str(definition.get("display_name", "Collection Item")),
		"collection_id": str(definition.get("collection_id", "")),
		"tier": tier,
		"tier_base": tier_base,
		"clamped_floats": floats,
		"rarity_scores": scores,
		"rarity_contributions": contributions,
		"rarity_multiplier": rarity_multiplier,
		"pawn_quote": pawn_quote,
		"listing_mode": mode,
		"listing_multiplier": listing_multiplier,
		"final_price": final_price,
		"price": final_price,
	}


func _sal_shelf_slots() -> Array:
	var resale: Variant = _store.get("sal_resale")
	var slots: Variant = resale.get("slots") if resale is Dictionary else null
	return slots if slots is Array else []


# Each row belongs to the caller. Keep the rest of the resale history in the store.
func sal_shelf_rows() -> Array:
	var result: Array = []
	for slot_value in _sal_shelf_slots():
		var slot := JsonCoerceScript._copy_dict(slot_value)
		if bool(slot.get("occupied", false)):
			var mode := str(slot.get("listing_mode", LISTING_MODE_NORMAL))
			var item: Variant = slot.get("item")
			var breakdown := ordinary_collection_price_breakdown(item if item is Dictionary else {}, mode)
			slot["quote_basis"] = breakdown
			slot["asking_price"] = int(breakdown.get("final_price", slot.get("asking_price", 0)))
		result.append(slot)
	return result


func allocate_terminal_special_receipt() -> String:
	var next_id := maxi(1, int(_store.get("next_terminal_special_receipt_id", 1)))
	_store["next_terminal_special_receipt_id"] = next_id + 1
	_state_revision += 1
	return "terminal-outcome:%d" % next_id


func commit_terminal_special_outcome(receipt: String, intent_json: String) -> Dictionary:
	var suffix := receipt.trim_prefix("terminal-outcome:")
	if not receipt.begins_with("terminal-outcome:") or not suffix.is_valid_int() or int(suffix) < 1 or str(int(suffix)) != suffix:
		return {"ok": false, "message": PlayerTextScript.support_message("The terminal collection receipt is invalid.")}
	var plan_value: Variant = JSON.parse_string(intent_json)
	if typeof(plan_value) != TYPE_DICTIONARY or int(plan_value.get("schema_version", 0)) != 1:
		return {"ok": false, "message": PlayerTextScript.support_message("The terminal collection intent is invalid.")}
	var plan: Dictionary = plan_value
	if typeof(plan.get("failed")) != TYPE_BOOL or typeof(plan.get("skip_failure_decay")) != TYPE_BOOL or typeof(plan.get("carried_ids")) != TYPE_ARRAY or typeof(plan.get("card_stamp")) != TYPE_DICTIONARY or typeof(plan.get("chip_stamp")) != TYPE_DICTIONARY or typeof(plan.get("prestige_result")) != TYPE_DICTIONARY or typeof(plan.get("prestige")) != TYPE_BOOL:
		return {"ok": false, "message": PlayerTextScript.support_message("The terminal collection intent is incomplete.")}
	return _commit_terminal_prize(receipt, intent_json, plan, int(suffix))


func commit_missing_victory_prize(run_receipt: String, prize: Dictionary) -> Dictionary:
	if run_receipt.is_empty():
		return {"ok": false}
	return _commit_terminal_prize("victory-prize:" + run_receipt, JSON.stringify(prize), prize, 0)


func _commit_terminal_prize(receipt: String, intent_json: String, plan: Dictionary, sequence: int) -> Dictionary:
	var history: Variant = _store.get("terminal_special_outcomes")
	var receipts: Dictionary = history if history is Dictionary else {}
	if receipts.has(receipt):
		var recorded := JsonCoerceScript._copy_dict(receipts[receipt])
		if str(recorded.get("intent_json", "")) != intent_json or typeof(recorded.get("result")) != TYPE_DICTIONARY or not bool(recorded["result"].get("ok", false)):
			return {"ok": false, "message": PlayerTextScript.support_message("The terminal collection receipt does not match its outcome.")}
		var reused := _terminal_special_result(recorded["result"])
		reused["reused"] = true
		return reused
	# Only the new entry changes. Save detaches all records from old views.
	receipts = receipts.duplicate(false)
	var before := _ticket_rollback()
	_store["next_terminal_special_receipt_id"] = maxi(int(_store.get("next_terminal_special_receipt_id", 1)), sequence + 1)
	var result := _terminal_special_result(stage_terminal_special_outcome(plan))
	receipts[receipt] = {"intent_json": intent_json, "result": result.duplicate(true)}
	_store["terminal_special_outcomes"] = receipts
	var save_error := save()
	if save_error != OK:
		_replace_store(before.duplicate(true))
		return {"ok": false, "save_error": save_error, "message": "Collection changes could not be saved. Choose Save to retry."}
	return result


func stage_terminal_special_outcome(plan: Dictionary) -> Dictionary:
	var result := {"ok": true, "mutated": false, "card_reward": {}, "chips_reward": {}, "destroyed_cards": []}
	var prestige := bool(plan.get("prestige", false))
	if bool(plan.get("failed", false)):
		if bool(plan.get("skip_failure_decay", false)):
			return result
		var carried_ids := JsonCoerceScript._copy_array(plan.get("carried_ids", []))
		var consequences: Array = apply_failure_decay(carried_ids, str(plan.get("failure_seed", "")))
		var destroyed_cards: Array = []
		for consequence_value in consequences:
			var consequence := JsonCoerceScript._copy_dict(consequence_value)
			if str(consequence.get("item_class", "")) != CollectionItemResolverScript.ITEM_CLASS_PLAYERS_CARD or not bool(consequence.get("destroyed_forever", false)):
				continue
			var stamp := JsonCoerceScript._copy_dict(consequence.get("instance_data", {}))
			destroyed_cards.append({
				"instance_id": int(consequence.get("instance_id", 0)),
				"display_name": "Grand Casino Players Card",
				"earned_route": str(stamp.get("route", "")),
			})
		result["destroyed_cards"] = destroyed_cards
		result["mutated"] = not consequences.is_empty()
	else:
		var gold := maxi(0, int(plan.get("heist_gold", 0)))
		if gold > 0:
			add_gold(gold, "Heist")
			result["heist_gold"] = gold
			result["mutated"] = true
		if not JsonCoerceScript._copy_dict(plan.get("card_stamp", {})).is_empty():
			var stamp := _terminal_special_stamp(JsonCoerceScript._copy_dict(plan.get("card_stamp", {})))
			var card: Dictionary = mint_players_card(stamp)
			if not card.is_empty():
				var reward := {
					"instance_id": int(card.get("instance_id", 0)),
					"itemdef_id": int(card.get("itemdef_id", -1)),
					"item_class": str(card.get("item_class", "")),
					"display_name": "Grand Casino Players Card",
					"condition": float(card.get("condition", 0.0)),
					"instance_data": stamp,
				}
				result["card_reward"] = reward
				result["mutated"] = true
		if int(plan.get("chip_amount", 0)) > 0:
			var chip_amount := maxi(0, int(plan.get("chip_amount", 0)))
			var chip_stamp := _terminal_special_stamp(JsonCoerceScript._copy_dict(plan.get("chip_stamp", {})))
			var chip_stack: Dictionary = mint_grand_casino_chip_stack(chip_amount, chip_stamp)
			if not chip_stack.is_empty():
				var quote: Dictionary = sale_quote(SALE_KIND_ITEM, int(chip_stack.get("instance_id", 0)))
				var chip_reward := {
					"instance_id": int(chip_stack.get("instance_id", 0)),
					"itemdef_id": int(chip_stack.get("itemdef_id", -1)),
					"item_class": str(chip_stack.get("item_class", "")),
					"display_name": "Grand Casino Chips",
					"stack_amount": chip_amount,
					"face_value": chip_amount,
					"fenced_gold_value": maxi(0, int(quote.get("price", 0))),
					"fenced_gold_rate": float(quote.get("gold_rate", 0.0)),
					"instance_data": chip_stamp,
				}
				result["chips_reward"] = chip_reward
				result["mutated"] = true
		if prestige:
			result["prestige_result"] = JsonCoerceScript._copy_dict(plan.get("prestige_result", {}))
	result["prestige"] = prestige
	return result


func _terminal_special_stamp(stamp: Dictionary) -> Dictionary:
	for key in ["final_score", "days_survived", "chip_amount"]:
		if stamp.has(key):
			stamp[key] = int(stamp[key])
	if stamp.has("tier_timeline"):
		var timeline := JsonCoerceScript._copy_array(stamp["tier_timeline"])
		for index in range(timeline.size()):
			var entry := JsonCoerceScript._copy_dict(timeline[index])
			entry["games_played"] = int(entry.get("games_played", 0))
			entry["net_winnings"] = int(entry.get("net_winnings", 0))
			timeline[index] = entry
		stamp["tier_timeline"] = timeline
	return stamp


func _terminal_special_result(result: Dictionary) -> Dictionary:
	for key in ["card_reward", "chips_reward", "prestige_result"]:
		var reward := JsonCoerceScript._copy_dict(result.get(key, {}))
		for integer_key in ["instance_id", "itemdef_id", "stack_amount", "face_value", "fenced_gold_value", "card_count", "drop_tier_bonus_steps"]:
			if reward.has(integer_key):
				reward[integer_key] = int(reward[integer_key])
		if reward.has("instance_data"):
			reward["instance_data"] = _terminal_special_stamp(JsonCoerceScript._copy_dict(reward["instance_data"]))
		if result.has(key):
			result[key] = reward
	var destroyed := JsonCoerceScript._copy_array(result.get("destroyed_cards", []))
	for index in range(destroyed.size()):
		var card := JsonCoerceScript._copy_dict(destroyed[index])
		card["instance_id"] = int(card.get("instance_id", 0))
		destroyed[index] = card
	result["destroyed_cards"] = destroyed
	return result


func allocate_sal_run_receipt(seed_text: String) -> String:
	_ensure_store_ready()
	var resale := JsonCoerceScript._copy_dict(_store.get("sal_resale", {}))
	var next_id := maxi(1, int(resale.get("next_run_receipt_id", 1)))
	resale["next_run_receipt_id"] = next_id + 1
	_store["sal_resale"] = resale
	return "sal-run:%d:%s" % [next_id, seed_text.strip_edges()]


func sal_run_receipt_processed(receipt: String) -> bool:
	var clean := receipt.strip_edges()
	var resale: Variant = _store.get("sal_resale")
	var receipts: Variant = resale.get("processed_run_receipts") if resale is Dictionary else null
	return not clean.is_empty() and receipts is Array and receipts.has(clean)


func generate_and_insert_sal_stock(run_receipt: String) -> Dictionary:
	_ensure_store_ready()
	var receipt := run_receipt.strip_edges()
	if receipt.is_empty():
		return {"ok": false, "stocked": false, "message": PlayerTextScript.support_message("Sal stock needs a run receipt.")}
	if sal_run_receipt_processed(receipt):
		return {"ok": true, "stocked": false, "receipt": receipt, "message": "Sal already stocked this run."}
	var resale := JsonCoerceScript._copy_dict(_store.get("sal_resale", {}))
	var streams := JsonCoerceScript._copy_dict(resale.get("rng_streams", {}))
	var stock_rng := _rng_from_snapshot(JsonCoerceScript._copy_dict(streams.get("sal_resale_stock", {})))
	var resolver: Variant = _collection_resolver()
	var rolled: Dictionary = resolver.roll_virtual_bag_item(stock_rng, "sal_resale_stock|%s" % receipt)
	if rolled.is_empty():
		return {"ok": false, "stocked": false, "receipt": receipt, "message": "Sal could not generate stock."}
	streams["sal_resale_stock"] = stock_rng.snapshot()
	var item: Dictionary = resolver.normalize_instance_for_definition(JsonCoerceScript._copy_dict(rolled.get("item", {})))
	item["schema_version"] = SCHEMA_VERSION
	item["instance_id"] = _take_next_instance_id()
	item["source"] = "sal_run_stock"
	item["source_id"] = receipt
	item["generation_seed"] = str(rolled.get("generation_seed", ""))
	var provenance := _sal_roll_provenance(rolled, "sal_run_stock", receipt)
	var listing := _sal_listing_from_item(item, LISTING_MODE_NORMAL, provenance)
	var slots := JsonCoerceScript._copy_array(resale.get("slots", []))
	var slot_index := -1
	for index in range(slots.size()):
		if not bool(JsonCoerceScript._copy_dict(slots[index]).get("occupied", false)):
			slot_index = index
			break
	var replaced: Dictionary = {}
	if slot_index < 0:
		var eligible: Array = []
		for index in range(slots.size()):
			var candidate := JsonCoerceScript._copy_dict(slots[index])
			if bool(candidate.get("occupied", false)) and not bool(candidate.get("protected", false)):
				eligible.append(index)
		if eligible.is_empty():
			return {"ok": false, "stocked": false, "receipt": receipt, "message": "No eligible Sal shelf slot can be replaced."}
		var replacement_rng := _rng_from_snapshot(JsonCoerceScript._copy_dict(streams.get("sal_resale_replacement", {})))
		slot_index = int(eligible[replacement_rng.randi_range(0, eligible.size() - 1)])
		streams["sal_resale_replacement"] = replacement_rng.snapshot()
		replaced = JsonCoerceScript._copy_dict(slots[slot_index])
	var sealed_stock: Dictionary = ticket_shelf().sal
	var listings := sealed_stock.keys()
	var restock: String = listings[RunState.text_to_seed(receipt) % listings.size()]
	sealed_stock[restock] = mini(3, int(sealed_stock.get(restock, 0)) + 1)
	listing["slot_index"] = slot_index
	slots[slot_index] = listing
	resale["slots"] = slots
	resale["rng_streams"] = streams
	var receipts := JsonCoerceScript._copy_array(resale.get("processed_run_receipts", []))
	receipts.append(receipt)
	resale["processed_run_receipts"] = _bounded_array(receipts, SAL_RECEIPT_LIMIT)
	var history := JsonCoerceScript._copy_array(resale.get("stock_history", []))
	history.append({
		"receipt": receipt,
		"slot_index": slot_index,
		"instance_id": int(item.get("instance_id", 0)),
		"itemdef_id": int(item.get("itemdef_id", -1)),
		"virtual_bagdef_id": int(provenance.get("virtual_bagdef_id", -1)),
		"collection_id": str(provenance.get("collection_id", "")),
		"tier": str(provenance.get("tier", "")),
		"generation_seed": str(provenance.get("generation_seed", "")),
		"replaced_instance_id": int(JsonCoerceScript._copy_dict(replaced.get("item", {})).get("instance_id", 0)),
	})
	resale["stock_history"] = _bounded_array(history, SAL_HISTORY_LIMIT)
	resale["revision"] = maxi(0, int(resale.get("revision", 0))) + 1
	_store["sal_resale"] = resale
	return {
		"ok": true,
		"stocked": true,
		"receipt": receipt,
		"slot_index": slot_index,
		"listing": listing.duplicate(true),
		"replaced": replaced,
		"summary_line": "Sal stocked something new.",
	}


func arm_sal_shelf_purchase(slot_index: int) -> Dictionary:
	_ensure_store_ready()
	var quote := _authoritative_sal_slot_quote(slot_index)
	if not bool(quote.get("ok", false)):
		return quote
	if not can_accept_owned_instance():
		return {"ok": false, "message": "No room at Home."}
	var price := int(quote.get("asking_price", 0))
	if int(_store.get("gold_balance", 0)) < price:
		return {"ok": false, "message": "Not enough gold for that shelf item.", "asking_price": price}
	var resale := JsonCoerceScript._copy_dict(_store.get("sal_resale", {}))
	var token := "sal-buy:%d:%d:%s:%d:%d" % [
		slot_index,
		int(quote.get("instance_id", 0)),
		str(quote.get("listing_mode", "")),
		price,
		int(resale.get("revision", 0)),
	]
	var pending := quote.duplicate(true)
	pending["token"] = token
	resale["pending_purchase"] = pending
	_store["sal_resale"] = resale
	return pending


func confirm_sal_shelf_purchase(token: String) -> Dictionary:
	_ensure_store_ready()
	var resale := JsonCoerceScript._copy_dict(_store.get("sal_resale", {}))
	var pending := JsonCoerceScript._copy_dict(resale.get("pending_purchase", {}))
	if token.strip_edges().is_empty() or str(pending.get("token", "")) != token:
		return {"ok": false, "message": "Shelf purchase confirmation expired."}
	var slot_index := int(pending.get("slot_index", -1))
	var quote := _authoritative_sal_slot_quote(slot_index)
	if not bool(quote.get("ok", false)) \
		or int(quote.get("instance_id", 0)) != int(pending.get("instance_id", -1)) \
		or str(quote.get("listing_mode", "")) != str(pending.get("listing_mode", "")) \
		or int(quote.get("asking_price", 0)) != int(pending.get("asking_price", -1)):
		resale["pending_purchase"] = {}
		_store["sal_resale"] = resale
		return {"ok": false, "message": "That shelf listing changed before confirmation."}
	if not can_accept_owned_instance():
		return {"ok": false, "message": "No room at Home."}
	var price := int(quote.get("asking_price", 0))
	var gold := int(_store.get("gold_balance", 0))
	if gold < price:
		return {"ok": false, "message": "Not enough gold for that shelf item."}
	var slots := JsonCoerceScript._copy_array(resale.get("slots", []))
	var listing := JsonCoerceScript._copy_dict(slots[slot_index])
	var item := JsonCoerceScript._copy_dict(listing.get("item", {}))
	_set_gold_balance(gold - price, "Bought " + str(quote.get("display_name", "an item")))
	var owned := JsonCoerceScript._copy_array(_store.get("owned_instances", []))
	owned.append(item.duplicate(true))
	ticket_shelf().discovered_assets[str(item.itemdef_id)] = true
	_store["owned_instances"] = owned
	slots[slot_index] = _empty_sal_slot(slot_index)
	resale["slots"] = slots
	var history := JsonCoerceScript._copy_array(resale.get("purchase_history", []))
	var purchase_record := {
		"slot_index": slot_index,
		"instance_id": int(item.get("instance_id", 0)),
		"itemdef_id": int(item.get("itemdef_id", -1)),
		"listing_mode": str(listing.get("listing_mode", "")),
		"pawn_quote": int(quote.get("pawn_quote", 0)),
		"price": price,
		"gold_balance": int(_store.get("gold_balance", 0)),
	}
	history.append(purchase_record)
	resale["purchase_history"] = _bounded_array(history, SAL_HISTORY_LIMIT)
	var starter_offer := {}
	if str(listing.get("listing_mode", "")) == LISTING_MODE_STARTER_DISCOUNT \
		and bool(listing.get("starter_tutorial_eligible", false)) \
		and not bool(resale.get("starter_first_purchased", false)) \
		and not bool(resale.get("starter_tutorial_resolved", false)):
		var offer_breakdown := ordinary_collection_price_breakdown(item, LISTING_MODE_STARTER_BUYBACK)
		starter_offer = {
			"instance_id": int(item.get("instance_id", 0)),
			"itemdef_id": int(item.get("itemdef_id", -1)),
			"item": item.duplicate(true),
			"provenance": JsonCoerceScript._copy_dict(listing.get("provenance", {})),
			"original_slot_index": slot_index,
			"rare_channel": str(listing.get("starter_rare_channel", "")),
			"rare_value": float(listing.get("starter_rare_value", 0.0)),
			"pawn_quote": int(offer_breakdown.get("pawn_quote", 0)),
			"offer_price": int(offer_breakdown.get("final_price", 0)),
			"resolved": false,
		}
		resale["pending_starter_buyback"] = starter_offer
		resale["starter_first_purchased"] = true
	resale["pending_purchase"] = {}
	resale["revision"] = maxi(0, int(resale.get("revision", 0))) + 1
	_store["sal_resale"] = resale
	return {
		"ok": true,
		"message": "Bought %s for %d gold." % [str(quote.get("display_name", "collection item")), price],
		"slot_index": slot_index,
		"item": item.duplicate(true),
		"price": price,
		"gold_balance": int(_store.get("gold_balance", 0)),
		"pawn_quote": int(quote.get("pawn_quote", 0)),
		"listing_mode": str(listing.get("listing_mode", "")),
		"starter_offer": starter_offer,
	}


func pending_starter_buyback() -> Dictionary:
	return JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(_store.get("sal_resale", {})).get("pending_starter_buyback", {}))


func resolve_starter_buyback(choice: String) -> Dictionary:
	_ensure_store_ready()
	var resale := JsonCoerceScript._copy_dict(_store.get("sal_resale", {}))
	var pending := JsonCoerceScript._copy_dict(resale.get("pending_starter_buyback", {}))
	if pending.is_empty() or bool(pending.get("resolved", false)) or bool(resale.get("starter_tutorial_resolved", false)):
		return {"ok": false, "message": "Sal's special offer is already resolved."}
	var clean_choice := choice.strip_edges().to_lower()
	if clean_choice == "keep":
		resale["pending_starter_buyback"] = {}
		resale["starter_tutorial_resolved"] = true
		resale["revision"] = maxi(0, int(resale.get("revision", 0))) + 1
		_store["sal_resale"] = resale
		return {"ok": true, "choice": "keep", "message": "You kept the item."}
	if clean_choice != "sell_back":
		return {"ok": false, "message": "Choose whether to keep it or sell it back."}
	var instance_id := int(pending.get("instance_id", 0))
	if item_leases.has(instance_id):
		return {"ok": false, "message": AWAY_MESSAGE}
	var owned_item := _owned_instance(instance_id)
	if owned_item.is_empty() or not _same_sal_instance_identity(owned_item, JsonCoerceScript._copy_dict(pending.get("item", {}))):
		return {"ok": false, "message": "The exact starter item is no longer available for Sal's offer."}
	var slot_index := int(pending.get("original_slot_index", -1))
	var slots := JsonCoerceScript._copy_array(resale.get("slots", []))
	if slot_index < 0 or slot_index >= slots.size() or bool(JsonCoerceScript._copy_dict(slots[slot_index]).get("occupied", false)):
		return {"ok": false, "message": "The original shelf slot is no longer empty."}
	var offer_breakdown := ordinary_collection_price_breakdown(owned_item, LISTING_MODE_STARTER_BUYBACK)
	var pawn_quote := int(offer_breakdown.get("pawn_quote", 0))
	var offer_price := int(offer_breakdown.get("final_price", 0))
	if pawn_quote != int(pending.get("pawn_quote", -1)) or offer_price != int(pending.get("offer_price", -1)):
		return {"ok": false, "message": "Sal's saved offer no longer matches the item."}
	if not remove_instance(instance_id):
		return {"ok": false, "message": "The starter item could not be transferred."}
	var loadout := _filtered_packed_ids(_store)
	loadout.erase(instance_id)
	_store["loadout"] = loadout
	_set_gold_balance(int(_store.get("gold_balance", 0)) + offer_price, "Sal bought back an item")
	var provenance := JsonCoerceScript._copy_dict(pending.get("provenance", {}))
	if provenance.is_empty():
		provenance = {"source": "sal_starter_buyback", "source_id": "starter"}
	var relisted := _sal_listing_from_item(owned_item, LISTING_MODE_MOCKING_RELIST, provenance)
	relisted["slot_index"] = slot_index
	relisted["starter_rare_channel"] = str(pending.get("rare_channel", ""))
	relisted["starter_rare_value"] = float(pending.get("rare_value", 0.0))
	slots[slot_index] = relisted
	resale["slots"] = slots
	resale["pending_starter_buyback"] = {}
	resale["starter_tutorial_resolved"] = true
	var history := JsonCoerceScript._copy_array(resale.get("purchase_history", []))
	history.append({
		"kind": "starter_buyback",
		"instance_id": instance_id,
		"slot_index": slot_index,
		"pawn_quote": pawn_quote,
		"offer_price": offer_price,
		"relist_price": int(relisted.get("asking_price", 0)),
		"gold_balance": int(_store.get("gold_balance", 0)),
	})
	resale["purchase_history"] = _bounded_array(history, SAL_HISTORY_LIMIT)
	resale["revision"] = maxi(0, int(resale.get("revision", 0))) + 1
	_store["sal_resale"] = resale
	return {
		"ok": true,
		"choice": "sell_back",
		"message": "Sal bought it back for %d gold." % offer_price,
		"pawn_quote": pawn_quote,
		"offer_price": offer_price,
		"relist_price": int(relisted.get("asking_price", 0)),
		"gold_balance": int(_store.get("gold_balance", 0)),
		"listing": relisted,
	}


func _authoritative_sal_slot_quote(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= SAL_SHELF_SLOT_COUNT:
		return {"ok": false, "message": "That shelf slot does not exist."}
	var slots := _sal_shelf_slots()
	if slot_index >= slots.size():
		return {"ok": false, "message": "That shelf slot does not exist."}
	var listing: Variant = slots[slot_index]
	if listing is not Dictionary or not bool(listing.get("occupied", false)):
		return {"ok": false, "message": "That shelf slot is empty."}
	var item: Dictionary = listing.item if listing.get("item") is Dictionary else {}
	var mode := str(listing.get("listing_mode", LISTING_MODE_NORMAL))
	var breakdown := ordinary_collection_price_breakdown(item, mode)
	if not bool(breakdown.get("ok", false)):
		return breakdown
	breakdown["slot_index"] = slot_index
	breakdown["instance_id"] = int(item.get("instance_id", 0))
	breakdown["asking_price"] = int(breakdown.get("final_price", 0))
	return breakdown


func _same_sal_instance_identity(left: Dictionary, right: Dictionary) -> bool:
	for key in ["instance_id", "itemdef_id", "potency", "condition", "resonance", "usage"]:
		if left.get(key) != right.get(key):
			return false
	return true


func arm_sale(kind: String, instance_id: int) -> Dictionary:
	var quote := sale_quote(kind, instance_id)
	if not bool(quote.get("ok", false)):
		return quote
	var token := "sale:%s:%d:%d" % [str(quote.get("kind", "")), int(quote.get("instance_id", 0)), Time.get_ticks_msec()]
	quote["token"] = token
	_store["pending_sale"] = quote.duplicate(true)
	return quote


func confirm_sale(token: String) -> Dictionary:
	_ensure_store_ready()
	var pending := JsonCoerceScript._copy_dict(_store.get("pending_sale", {}))
	if token.strip_edges().is_empty() or str(pending.get("token", "")) != token:
		return {"ok": false, "message": "Sale confirmation expired."}
	var kind := str(pending.get("kind", ""))
	var instance_id := int(pending.get("instance_id", 0))
	var authoritative := sale_quote(kind, instance_id)
	if not bool(authoritative.get("ok", false)) \
		or str(authoritative.get("kind", "")) != kind \
		or int(authoritative.get("instance_id", 0)) != instance_id \
		or int(authoritative.get("price", -1)) != int(pending.get("price", -2)):
		_store["pending_sale"] = {}
		return {"ok": false, "message": "That sale quote changed before confirmation."}
	var removed := false
	if kind == "container":
		var rows := containers()
		_store.owned_containers = rows.filter(func(row): return int(row.instance_id) != instance_id)
		_store.chosen_container = int(_store.owned_containers[0].instance_id)
		removed = true
	elif kind == SALE_KIND_BAG:
		removed = _remove_bags({instance_id: true})
	else:
		removed = remove_instance(instance_id)
		var loadout := _filtered_packed_ids(_store)
		loadout.erase(instance_id)
		_store["loadout"] = loadout
	if not removed:
		_store["pending_sale"] = {}
		return {"ok": false, "message": "That item is no longer available to sell."}
	var price := maxi(0, int(authoritative.get("price", 0)))
	_set_gold_balance(int(_store.get("gold_balance", 0)) + price, "Sold " + str(authoritative.display_name))
	var history := JsonCoerceScript._copy_array(_store.get("sale_history", []))
	var record := pending.duplicate(true)
	record["gold_balance"] = int(_store.get("gold_balance", 0))
	history.append(record)
	_store["sale_history"] = _bounded_array(history, META_TRANSACTION_HISTORY_LIMIT)
	_store["pending_sale"] = {}
	return {
		"ok": true,
		"message": "Sold for %d gold." % price,
		"kind": kind,
		"instance_id": instance_id,
		"display_name": str(authoritative.get("display_name", "Item")),
		"price": price,
		"gold_balance": int(_store.get("gold_balance", 0)),
	}


func arm_trade_up(instance_ids: Array) -> Dictionary:
	_ensure_store_ready()
	if not can_accept_owned_instance(): return {"ok": false, "message": "No room at Home."}
	if not trade_up_unlocked():
		return {"ok": false, "message": "Trade-ups unlock with an apartment or house."}
	var ids: Array = []
	for id_value in instance_ids:
		var id := int(id_value)
		if id > 0 and not ids.has(id):
			ids.append(id)
	if ids.size() != 5:
		return {"ok": false, "message": "Trade-up requires five matching items."}
	var resolver: Variant = _collection_resolver()
	var instances: Array = []
	var collection_id := ""
	var tier := ""
	for id in ids:
		if _store.shown.values().has(id): return {"ok": false, "message": "Put that display item away first."}
		if item_leases.has(id):
			return {"ok": false, "message": AWAY_MESSAGE}
		var instance := _owned_instance(id)
		var definition: Dictionary = resolver.item_definition(int(instance.get("itemdef_id", -1)))
		if instance.is_empty() or definition.is_empty():
			return {"ok": false, "message": "Trade-up item is missing."}
		var item_collection_id := str(definition.get("collection_id", ""))
		var item_tier := str(definition.get("tier", ""))
		if collection_id.is_empty():
			collection_id = item_collection_id
			tier = item_tier
		elif collection_id != item_collection_id or tier != item_tier:
			return {"ok": false, "message": "Trade-up items must match collection and tier."}
		instances.append(instance)
	var next_tier := _next_collection_tier(tier)
	if next_tier.is_empty():
		return {"ok": false, "message": "Gold-tier items cannot trade up."}
	var token := "trade:%s:%s:%d" % [collection_id, tier, Time.get_ticks_msec()]
	var pending := {
		"ok": true,
		"token": token,
		"collection_id": collection_id,
		"tier": tier,
		"next_tier": next_tier,
		"instance_ids": ids,
		"message": "Trade five %s items for one %s item." % [tier.capitalize(), next_tier.capitalize()],
	}
	_store["pending_trade_up"] = pending.duplicate(true)
	return pending


func confirm_trade_up(token: String) -> Dictionary:
	_ensure_store_ready()
	var pending := JsonCoerceScript._copy_dict(_store.get("pending_trade_up", {}))
	if token.strip_edges().is_empty() or str(pending.get("token", "")) != token:
		return {"ok": false, "message": "Trade-up confirmation expired."}
	if not trade_up_unlocked():
		_store["pending_trade_up"] = {}
		return {"ok": false, "message": "Trade-ups unlock with an apartment or house."}
	var ids := JsonCoerceScript._copy_array(pending.get("instance_ids", []))
	var resolver: Variant = _collection_resolver()
	var inputs: Array = []
	for id_value in ids:
		if _store.shown.values().has(int(id_value)) or not can_accept_owned_instance(): return {"ok": false, "message": "Check storage before trading."}
		if item_leases.has(int(id_value)):
			_store["pending_trade_up"] = {}
			return {"ok": false, "message": AWAY_MESSAGE}
		var instance := _owned_instance(int(id_value))
		if instance.is_empty():
			_store["pending_trade_up"] = {}
			return {"ok": false, "message": "A trade-up item is no longer owned."}
		inputs.append(instance)
	var options: Array = resolver.item_definitions_for_collection_tier(str(pending.get("collection_id", "")), str(pending.get("next_tier", "")))
	if options.is_empty():
		_store["pending_trade_up"] = {}
		return {"ok": false, "message": "No trade-up output exists."}
	var rng := _meta_rng()
	var output_def := JsonCoerceScript._copy_dict(options[rng.randi_range(0, options.size() - 1)])
	var output := _mean_trade_up_instance(int(output_def.get("itemdef_id", -1)), inputs)
	var consumed := {}
	for id_value in ids:
		var id := int(id_value)
		_clear_display(id)
		consumed[id] = true
	_remove_inventory_entries("owned_instances", consumed, -1)
	_rebuild_owned_instance_index()
	var granted := grant_instance(output)
	_store["meta_rng"] = rng.snapshot()
	var history := JsonCoerceScript._copy_array(_store.get("trade_up_history", []))
	var record := pending.duplicate(true)
	record["output_instance_id"] = int(granted.get("instance_id", 0))
	record["output_itemdef_id"] = int(granted.get("itemdef_id", -1))
	history.append(record)
	_store["trade_up_history"] = _bounded_array(history, META_TRANSACTION_HISTORY_LIMIT)
	_store["pending_trade_up"] = {}
	return {"ok": true, "message": "Trade-up complete.", "item": granted}


func unopened_bags(limit: int = -1) -> Array:
	_ensure_store_ready()
	var value: Variant = _store.get("unopened_bags", [])
	if typeof(value) != TYPE_ARRAY:
		return []
	var bags: Array = value
	if limit >= 0 and bags.size() > limit:
		return bags.slice(0, limit).duplicate(true)
	return bags.duplicate(true)


func unopened_bag_count() -> int:
	_ensure_store_ready()
	var value: Variant = _store.get("unopened_bags", [])
	return (value as Array).size() if typeof(value) == TYPE_ARRAY else 0


func owned_instances() -> Array:
	_ensure_store_ready()
	return JsonCoerceScript._copy_array(_store.get("owned_instances", []))


func remove_instance(instance_id: int) -> bool:
	_clear_display(instance_id)
	_ensure_store_ready()
	var removed := _remove_inventory_entries("owned_instances", {instance_id: true}, -1)
	_rebuild_owned_instance_index()
	return removed


func _remove_inventory_entries(field: String, ids: Dictionary, missing_id: int) -> bool:
	var entries := JsonCoerceScript._copy_array(_store.get(field, []))
	var kept: Array = []
	for value in entries:
		var entry: Dictionary = value if value is Dictionary else {}
		if not ids.has(int(entry.get("instance_id", missing_id))):
			kept.append(entry)
	_store[field] = kept
	return kept.size() != entries.size()


func add_gold(amount: int, reason := "Night reward") -> int:
	_ensure_store_ready()
	_set_gold_balance(int(_store.get("gold_balance", 0)) + amount, reason)
	return int(_store.get("gold_balance", 0))


func dive_bar_bottles_dropped() -> int:
	_ensure_store_ready()
	return int(_store.get("dive_bar_bottles_dropped", 0))


func dive_bar_change_cents() -> int:
	_ensure_store_ready()
	return int(_store.get("dive_bar_change_cents", 0))


func record_dive_bar_bottles(count: int) -> Dictionary:
	var first := dive_bar_bottles_dropped()
	if count <= 0:
		return {"ok": true, "count": first, "rewards": []}
	var before := _ticket_rollback()
	var profile: String = ticket_shelf().profile_namespace
	var rewards: Array[Dictionary] = []
	var gold := 0
	var added_collectible := false
	for offset in range(count):
		var key := "%s/dive-bar/%d" % [profile, first + offset + 1]
		var seed_value := RngStreamScript.derive_seed(1, 1, key)
		var roll := RandomNumberGenerator.new()
		roll.seed = seed_value
		var reward := _dive_bar_reward(roll, key, seed_value)
		if not reward.is_empty():
			reward["drop_offset"] = offset
			rewards.append(reward)
			gold += int(reward.get("gold_awarded", 0))
			added_collectible = added_collectible or reward.kind == "item" or reward.kind == "ticket"
	_store["dive_bar_bottles_dropped"] = first + count
	_set_gold_balance(int(_store.gold_balance) + gold, "Bar bottles", false)
	# Count and currency finds leave the loaded collection's structure intact.
	var error := save() if added_collectible else _write_current_store()
	if error != OK:
		_replace_store(before.duplicate(true))
		return {"ok": false, "count": first, "rewards": []}
	if not added_collectible:
		_state_revision += 1
	if gold > 0:
		gold_delta_applied.emit(gold)
	return {"ok": true, "count": first + count, "rewards": rewards}


func _dive_bar_reward(roll: RandomNumberGenerator, key: String, seed_value: int) -> Dictionary:
	var outcome := roll.randi_range(0, DIVE_BAR_REWARD_SLOTS - 1)
	if outcome >= DIVE_BAR_RARE_SLOTS and outcome < DIVE_BAR_RARE_SLOTS + DIVE_BAR_CHANGE_SLOTS:
		var cents: int = DIVE_BAR_DENOMINATIONS[roll.randi_range(0, DIVE_BAR_DENOMINATIONS.size() - 1)]
		var total := dive_bar_change_cents() + cents
		var remainder := total % DIVE_BAR_CHANGE_TARGET
		_store["dive_bar_change_cents"] = remainder
		return {"kind": "change", "cents": cents, "change_cents": remainder,
			"gold_awarded": int(total >= DIVE_BAR_CHANGE_TARGET)}
	match outcome:
		0:
			return {"kind": "gold", "title": "1 Gold", "destination": "Home treasury", "gold_awarded": 1}
		1:
			var rng := RngStreamScript.new()
			rng.configure(seed_value)
			var rolled := _collection_resolver().roll_virtual_bag_item(rng, key)
			if rolled.is_empty():
				return {}
			var item: Dictionary = rolled.item
			item["source"] = "Dive Bar"
			item["generation_seed"] = rolled.generation_seed
			var granted := grant_instance(item)
			var definition: Dictionary = rolled.definition
			var icon := str(definition.get("icon_key", definition.get("id", "bag")))
			var art: String = definition.get("asset_path", "res://assets/art/items/%s.png" % icon)
			return {"kind": "item", "title": definition.display_name, "asset_path": art,
				"item_id": definition.get("id", ""), "instance_id": granted.instance_id, "destination": "Home collection"}
		2:
			var products := TicketCollection.PRODUCTS.keys()
			var series := TicketCollection.Series.SETS.keys()
			var product: String = products[roll.randi_range(0, products.size() - 1)]
			var wrapper := _grant_ticket_product(product, series[roll.randi_range(0, series.size() - 1)], "Dive Bar", key)
			if wrapper.is_empty():
				return {}
			return {"kind": "ticket", "title": TicketCollection.wrapper_name(wrapper), "product": product,
				"instance_id": wrapper.instance_id, "destination": "Home Bag Shelf"}
	return {}


# Emit currency changes only for actual mutations.
func _set_gold_balance(value: int, reason: String, notify := true) -> void:
	var amount := maxi(0, value) - int(_store.get("gold_balance", 0))
	_store["gold_balance"] = maxi(0, value)
	if amount != 0:
		_store.gold_history.push_front({"amount": amount, "reason": reason, "balance": _store.gold_balance})
		if _store.gold_history.size() > 100: _store.gold_history.resize(100)
		if notify: gold_delta_applied.emit(amount)


func snapshot() -> Dictionary:
	_ensure_store_ready()
	return _store.duplicate(true)


func presentation_snapshot() -> Dictionary:
	_ensure_store_ready()
	return _store.duplicate(false)


# A constant-time invalidation token for UI caches.
func state_revision() -> int:
	_ensure_store_ready()
	return _state_revision


static func store_path() -> String:
	var override := "" if FirstNightDemo.enabled() else OS.get_environment(STORE_PATH_ENV).strip_edges()
	if not override.is_empty():
		return override
	return PersistencePathsScript.file_path(STORE_PATH, "meta_collection.json")


func _take_next_instance_id() -> int:
	var next_id := maxi(FIRST_INSTANCE_ID, int(_store.get("next_instance_id", FIRST_INSTANCE_ID)))
	_store["next_instance_id"] = next_id + 1
	return next_id


func _ensure_store_ready() -> void:
	if int(_store.get("schema_version", 0)) != SCHEMA_VERSION:
		_replace_store(_normalize_store(_store))
		return
	var instances_value: Variant = _store.get("owned_instances", [])
	var source_count := (instances_value as Array).size() if typeof(instances_value) == TYPE_ARRAY else 0
	var bags_value: Variant = _store.get("unopened_bags", [])
	var bag_source_count := (bags_value as Array).size() if typeof(bags_value) == TYPE_ARRAY else 0
	if source_count != _owned_instance_index_source_count or bag_source_count != _unopened_bag_index_source_count:
		_rebuild_owned_instance_index()


func _rebuild_owned_instance_index() -> void:
	_owned_instance_index_source_count = _index_instances(_store.get("owned_instances", []), _owned_instance_index)
	_unopened_bag_index_source_count = _index_instances(_store.get("unopened_bags", []), _unopened_bag_index)


func _index_instances(value: Variant, lookup: Dictionary) -> int:
	lookup.clear()
	if typeof(value) != TYPE_ARRAY:
		return 0
	for entry in value:
		if typeof(entry) == TYPE_DICTIONARY:
			var id := int(entry.get("instance_id", 0))
			if id > 0:
				lookup[id] = entry
	return value.size()


func _normalize_store(data: Dictionary, owns_records := false) -> Dictionary:
	# Keep the source keys for legacy packing rules even when we own the records.
	var normalized := data.duplicate(not owns_records)
	normalized["ticket_shelf"] = TicketCollection.normalized(normalized.get("ticket_shelf", {}))
	normalized["schema_version"] = SCHEMA_VERSION
	normalized["owned_instances"] = _normalized_instances(normalized.get("owned_instances", []))
	normalized["unopened_bags"] = _normalized_bags(normalized.get("unopened_bags", []))
	var shelf: Dictionary = normalized.ticket_shelf
	var held_wrappers := {}
	for bag: Dictionary in normalized.unopened_bags:
		TicketCollection.refresh_legacy(bag)
		if shelf.broken_seals.has(TicketCollection.wrapper_key(bag)): bag.seal_broken = true
		var id := str(bag.instance_id)
		if shelf.hand_wrappers.has(id) and not shelf.container_leases.has(id) and id not in shelf.container_packed and TicketCollection.PRODUCTS.has(bag.get("product","")):
			held_wrappers[id] = true
	shelf.hand_wrappers = held_wrappers
	var album: Dictionary = normalized.ticket_shelf.discovered_assets
	for item: Dictionary in normalized.owned_instances:
		album[str(item.itemdef_id)] = true
	for bag: Dictionary in normalized.unopened_bags:
		var definition := Collectibles.wrapper_definition(bag)
		if definition > 0:
			album[str(definition)] = true
	normalized.gold_history = JsonCoerceScript._copy_array(normalized.get("gold_history", [])).slice(0, 100)
	normalized["gold_balance"] = maxi(0, int(normalized.get("gold_balance", 0)))
	normalized["dive_bar_bottles_dropped"] = maxi(0, int(normalized.get("dive_bar_bottles_dropped", 0)))
	normalized["dive_bar_change_cents"] = clampi(int(normalized.get("dive_bar_change_cents", 0)), 0, DIVE_BAR_CHANGE_TARGET - 1)
	normalized["housing_tier"] = _normalize_housing_tier(str(normalized.get("housing_tier", JsonCoerceScript._copy_dict(normalized.get("meta_home", {})).get("housing_tier", HOUSING_BACK_ALLEY))))
	normalized["owned_containers"] = _normalized_containers(normalized.get("owned_containers", []))
	normalized.shown = JsonCoerceScript._copy_dict(normalized.get("shown", {}))
	var best: Dictionary = normalized.owned_containers[0]
	var chosen := int(normalized.get("chosen_container", -1))
	var valid := false
	for row in normalized.owned_containers:
		if int(row.instance_id) == chosen: valid = true
		if row.capacity > best.capacity: best = row
	normalized.chosen_container = chosen if valid else int(best.instance_id)
	if not valid:
		if normalized.housing_tier == HOUSING_BACK_ALLEY and not data.has("chosen_container"):
			normalized.loadout = _eligible_loadout_ids(normalized.owned_instances).keys()
	var starter_granted := bool(normalized.get("starter_card_home_grant_applied", false))
	var starter_card_id := 0 if starter_granted else _starter_card_instance_id(normalized.owned_instances)
	var limit := int(Carry.config().pockets)
	for row in normalized.owned_containers:
		if int(row.instance_id) == int(normalized.chosen_container): limit += int(row.capacity)
	# Loose tickets and sealed wrappers keep their identities on the shelf.
	# Trimming only the packing lists never modifies their ownership or leases.
	for entries in [shelf.packed, shelf.container_packed]:
		if entries.size() > limit:
			entries.resize(limit)
			normalized.packing_notice = true
		limit -= entries.size()
	var original: Array = JsonCoerceScript._copy_array(normalized.get("loadout", []))
	normalized["loadout"] = _filtered_packed_ids(normalized, starter_card_id)
	if original.size() > normalized.loadout.size():
		normalized.packing_notice = true
	normalized["starter_card_home_grant_applied"] = starter_granted or starter_card_id > 0
	normalized["meta_home"] = _normalize_meta_home(normalized.get("meta_home", {}), str(normalized.get("housing_tier", HOUSING_BACK_ALLEY)))
	normalized["trade_up_history"] = _bounded_array(normalized.get("trade_up_history"), META_TRANSACTION_HISTORY_LIMIT)
	normalized["sale_history"] = _bounded_array(normalized.get("sale_history"), META_TRANSACTION_HISTORY_LIMIT)
	for key in ["pending_sale", "pending_trade_up", "terminal_bag_claims", "terminal_container_claims", "terminal_special_outcomes"]:
		if normalized.get(key) is not Dictionary:
			normalized[key] = {}
	var next_receipt_id := maxi(1, int(normalized.get("next_terminal_special_receipt_id", 1)))
	for receipt_value in normalized["terminal_special_outcomes"]:
		var receipt := str(receipt_value)
		if receipt.begins_with("terminal-outcome:"):
			var suffix := receipt.trim_prefix("terminal-outcome:")
			if suffix.is_valid_int():
				next_receipt_id = maxi(next_receipt_id, int(suffix) + 1)
	normalized["next_terminal_special_receipt_id"] = next_receipt_id
	normalized["meta_rng"] = _normalize_meta_rng(normalized.get("meta_rng", {}))
	normalized["next_instance_id"] = maxi(
		maxi(FIRST_INSTANCE_ID, int(normalized.get("next_instance_id", FIRST_INSTANCE_ID))),
		_max_recorded_instance_id(normalized) + 1
	)
	normalized["sal_resale"] = _normalize_sal_resale(normalized.get("sal_resale", {}), normalized)
	normalized["next_instance_id"] = maxi(
		maxi(FIRST_INSTANCE_ID, int(normalized.get("next_instance_id", FIRST_INSTANCE_ID))),
		_max_recorded_instance_id(normalized) + 1
	)
	return normalized


func _normalize_sal_resale(value: Variant, root: Dictionary) -> Dictionary:
	# The parent store already owns these records.
	var resale: Dictionary = value if value is Dictionary else {}
	var initialized := bool(resale.get("initialized", false))
	resale["schema_version"] = SAL_RESALE_SCHEMA_VERSION
	resale["initialized"] = true
	resale["rng_streams"] = _normalized_sal_rng_streams(resale.get("rng_streams", {}))
	var source_slots: Variant = resale.get("slots")
	var slots: Array = []
	for index in range(SAL_SHELF_SLOT_COUNT):
		slots.append(_empty_sal_slot(index))
	for source in source_slots if source_slots is Array else []:
		if source is not Dictionary:
			continue
		var index := int(source.get("slot_index", -1))
		if index < 0 or index >= SAL_SHELF_SLOT_COUNT:
			continue
		slots[index] = _normalize_sal_slot(source, index)
	resale["slots"] = slots
	resale["starter_seeded"] = bool(resale.get("starter_seeded", initialized))
	resale["starter_first_purchased"] = bool(resale.get("starter_first_purchased", false))
	resale["starter_tutorial_resolved"] = bool(resale.get("starter_tutorial_resolved", false))
	resale["pending_starter_buyback"] = _normalize_pending_starter_buyback(resale.get("pending_starter_buyback", {}))
	resale["pending_purchase"] = _normalize_pending_sal_purchase(resale.get("pending_purchase", {}))
	resale["stock_history"] = _bounded_array(resale.get("stock_history"), SAL_HISTORY_LIMIT)
	resale["purchase_history"] = _bounded_array(resale.get("purchase_history"), SAL_HISTORY_LIMIT)
	resale["processed_run_receipts"] = _bounded_unique_strings(JsonCoerceScript._copy_array(resale.get("processed_run_receipts", [])), SAL_RECEIPT_LIMIT)
	resale["next_run_receipt_id"] = maxi(1, int(resale.get("next_run_receipt_id", 1)))
	resale["dialogue_counts"] = JsonCoerceScript._copy_dict(resale.get("dialogue_counts", {}))
	resale["revision"] = maxi(0, int(resale.get("revision", 0)))
	if not initialized:
		var starter := _seed_sal_starter_listing(resale, root)
		if not starter.is_empty():
			starter["slot_index"] = 0
			slots[0] = starter
			resale["slots"] = slots
			resale["starter_seeded"] = true
			resale["revision"] = maxi(1, int(resale.get("revision", 0)) + 1)
	return resale


func _normalize_pending_starter_buyback(value: Variant) -> Dictionary:
	var pending := JsonCoerceScript._copy_dict(value)
	if pending.is_empty():
		return {}
	var resolver: Variant = _collection_resolver()
	pending["instance_id"] = int(pending.get("instance_id", 0))
	pending["itemdef_id"] = int(pending.get("itemdef_id", -1))
	var item: Dictionary = resolver.normalize_instance_for_definition(JsonCoerceScript._copy_dict(pending.get("item", {})))
	item["provenance"] = _normalize_sal_provenance(item.get("provenance", pending.get("provenance", {})))
	pending["item"] = item
	pending["original_slot_index"] = int(pending.get("original_slot_index", -1))
	pending["rare_channel"] = str(pending.get("rare_channel", ""))
	pending["rare_value"] = clampf(float(pending.get("rare_value", 0.0)), 0.0, 1.0)
	pending["pawn_quote"] = maxi(0, int(pending.get("pawn_quote", 0)))
	pending["offer_price"] = maxi(0, int(pending.get("offer_price", 0)))
	pending["provenance"] = _normalize_sal_provenance(pending.get("provenance", {}))
	pending["resolved"] = bool(pending.get("resolved", false))
	return pending


func _normalize_pending_sal_purchase(value: Variant) -> Dictionary:
	var pending := JsonCoerceScript._copy_dict(value)
	if pending.is_empty():
		return {}
	for key in ["slot_index", "instance_id", "itemdef_id", "tier_base", "pawn_quote", "final_price", "price", "asking_price"]:
		if pending.has(key):
			pending[key] = int(pending.get(key, 0))
	pending["token"] = str(pending.get("token", ""))
	pending["listing_mode"] = str(pending.get("listing_mode", ""))
	return pending


func _normalize_sal_provenance(value: Variant) -> Dictionary:
	var provenance := JsonCoerceScript._copy_dict(value)
	provenance["virtual_bagdef_id"] = int(provenance.get("virtual_bagdef_id", -1))
	return provenance


func _normalize_sal_slot(slot: Dictionary, slot_index: int) -> Dictionary:
	slot["slot_index"] = slot_index
	var item := JsonCoerceScript._copy_dict(slot.get("item", {}))
	var resolver: Variant = _collection_resolver()
	item = resolver.normalize_instance_for_definition(item)
	var definition: Dictionary = resolver.item_definition(int(item.get("itemdef_id", -1)))
	if item.is_empty() or definition.is_empty() or str(definition.get("item_class", CollectionItemResolverScript.ITEM_CLASS_COLLECTION)) != CollectionItemResolverScript.ITEM_CLASS_COLLECTION:
		return _empty_sal_slot(slot_index)
	slot["occupied"] = true
	var mode := str(slot.get("listing_mode", LISTING_MODE_NORMAL)).strip_edges().to_lower()
	if not [LISTING_MODE_NORMAL, LISTING_MODE_STARTER_DISCOUNT, LISTING_MODE_MOCKING_RELIST].has(mode):
		mode = LISTING_MODE_NORMAL
	slot["listing_mode"] = mode
	var normalized_provenance := _normalize_sal_provenance(slot.get("provenance", {}))
	slot["provenance"] = normalized_provenance
	item["provenance"] = normalized_provenance.duplicate(true)
	slot["item"] = item
	slot["protected"] = bool(slot.get("protected", mode == LISTING_MODE_STARTER_DISCOUNT))
	slot["starter_tutorial_eligible"] = bool(slot.get("starter_tutorial_eligible", mode == LISTING_MODE_STARTER_DISCOUNT))
	slot["starter_rare_channel"] = str(slot.get("starter_rare_channel", ""))
	slot["starter_rare_value"] = clampf(float(slot.get("starter_rare_value", item.get(str(slot.get("starter_rare_channel", "")), 0.0))), 0.0, 1.0)
	slot["virtual_bagdef_id"] = int(slot.get("virtual_bagdef_id", normalized_provenance.get("virtual_bagdef_id", -1)))
	var breakdown := ordinary_collection_price_breakdown(item, mode)
	slot["quote_basis"] = breakdown
	slot["asking_price"] = int(breakdown.get("final_price", slot.get("asking_price", 0)))
	return slot


func _seed_sal_starter_listing(resale: Dictionary, root: Dictionary) -> Dictionary:
	var streams := JsonCoerceScript._copy_dict(resale.get("rng_streams", {}))
	var rng := _rng_from_snapshot(JsonCoerceScript._copy_dict(streams.get("sal_starter_item", {})))
	var resolver: Variant = _collection_resolver()
	var rolled: Dictionary = resolver.roll_virtual_bag_item(rng, "sal_starter_item")
	if rolled.is_empty():
		return {}
	var rare_channels := ["potency", "resonance", "usage"]
	var rare_channel := str(rare_channels[rng.randi_range(0, rare_channels.size() - 1)])
	streams["sal_starter_item"] = rng.snapshot()
	resale["rng_streams"] = streams
	var item: Dictionary = resolver.normalize_instance_for_definition(JsonCoerceScript._copy_dict(rolled.get("item", {})))
	var instance_id := maxi(FIRST_INSTANCE_ID, int(root.get("next_instance_id", FIRST_INSTANCE_ID)))
	root["next_instance_id"] = instance_id + 1
	item["schema_version"] = SCHEMA_VERSION
	item["instance_id"] = instance_id
	item["condition"] = SAL_STARTER_CONDITION
	item[rare_channel] = SAL_STARTER_RARE_VALUE
	item["source"] = "sal_starter_stock"
	item["source_id"] = "starter"
	item["generation_seed"] = str(rolled.get("generation_seed", ""))
	var provenance := _sal_roll_provenance(rolled, "sal_starter_stock", "starter")
	var listing := _sal_listing_from_item(item, LISTING_MODE_STARTER_DISCOUNT, provenance)
	listing["protected"] = true
	listing["starter_tutorial_eligible"] = true
	listing["starter_rare_channel"] = rare_channel
	listing["starter_rare_value"] = SAL_STARTER_RARE_VALUE
	return listing


func _sal_listing_from_item(item: Dictionary, listing_mode: String, provenance: Dictionary) -> Dictionary:
	var stored_item := item.duplicate(true)
	stored_item["provenance"] = provenance.duplicate(true)
	var breakdown := ordinary_collection_price_breakdown(stored_item, listing_mode)
	return {
		"slot_index": -1,
		"occupied": true,
		"item": stored_item,
		"provenance": provenance.duplicate(true),
		"listing_mode": listing_mode,
		"quote_basis": breakdown,
		"asking_price": int(breakdown.get("final_price", 0)),
		"protected": false,
		"starter_tutorial_eligible": false,
		"starter_rare_channel": "",
		"starter_rare_value": 0.0,
		"virtual_bagdef_id": int(provenance.get("virtual_bagdef_id", -1)),
	}


func _sal_roll_provenance(rolled: Dictionary, source: String, source_id: String) -> Dictionary:
	var collection := JsonCoerceScript._copy_dict(rolled.get("collection", {}))
	var bag := JsonCoerceScript._copy_dict(rolled.get("virtual_bag", {}))
	return {
		"source": source,
		"source_id": source_id,
		"run_receipt": source_id if source == "sal_run_stock" else "",
		"virtual_bagdef_id": int(bag.get("itemdef_id", -1)),
		"virtual_bag_id": str(bag.get("id", "")),
		"collection_id": str(collection.get("id", bag.get("collection_id", ""))),
		"tier": str(rolled.get("tier", bag.get("tier", ""))),
		"generation_seed": str(rolled.get("generation_seed", "")),
	}


func _empty_sal_slot(slot_index: int) -> Dictionary:
	return {
		"slot_index": slot_index,
		"occupied": false,
		"item": {},
		"provenance": {},
		"listing_mode": "",
		"quote_basis": {},
		"asking_price": 0,
		"protected": false,
		"starter_tutorial_eligible": false,
		"starter_rare_channel": "",
		"starter_rare_value": 0.0,
		"virtual_bagdef_id": -1,
	}


func _normalized_sal_rng_streams(value: Variant) -> Dictionary:
	var streams := JsonCoerceScript._copy_dict(value)
	for key in ["sal_resale_stock", "sal_resale_replacement", "sal_starter_item"]:
		var fallback_seed := RngStreamScript.derive_seed(904613, 904613, key)
		var source := JsonCoerceScript._copy_dict(streams.get(key, {}))
		var rng := RngStreamScript.new()
		rng.configure(int(source.get("seed", fallback_seed)), int(source.get("state", source.get("seed", fallback_seed))))
		streams[key] = rng.snapshot()
	return streams


func _rng_from_snapshot(snapshot_value: Dictionary) -> RngStream:
	var rng: RngStream = RngStreamScript.new()
	rng.restore(snapshot_value)
	return rng


# Callers own the history records before trimming the list.
func _bounded_array(values: Variant, limit: int) -> Array:
	if values is not Array:
		return []
	return values.slice(maxi(0, values.size() - maxi(0, limit)))


func _bounded_unique_strings(values: Array, limit: int) -> Array:
	var unique := {}
	for value in values:
		var clean := str(value).strip_edges()
		if not clean.is_empty():
			unique[clean] = true
	return _bounded_array(unique.keys(), limit)


# The caller transfers a freshly normalized store, separate from the load result.
func _migrate_fixture_pollution(next: Dictionary) -> Dictionary:
	var quarantined_bags: Array = []
	var kept_bags: Array = []
	for bag: Dictionary in next.unopened_bags:
		if _record_has_fixture_provenance(bag):
			quarantined_bags.append(bag)
		else:
			kept_bags.append(bag)
	var fixture_pollution_found := not quarantined_bags.is_empty()
	var quarantined_instances: Array = []
	var kept_instances: Array = []
	for instance: Dictionary in next.owned_instances:
		if _record_has_fixture_provenance(instance) or (fixture_pollution_found and not _record_has_earned_provenance(instance)):
			quarantined_instances.append(instance)
		else:
			kept_instances.append(instance)
	if quarantined_bags.is_empty() and quarantined_instances.is_empty():
		return {"store": next, "migrated": false}
	next["unopened_bags"] = kept_bags
	next["owned_instances"] = kept_instances
	var quarantine := JsonCoerceScript._copy_dict(next.get("quarantined_records", {}))
	quarantine["fixture_bags"] = JsonCoerceScript._copy_array(quarantine.get("fixture_bags", [])) + quarantined_bags
	quarantine["fixture_instances"] = JsonCoerceScript._copy_array(quarantine.get("fixture_instances", [])) + quarantined_instances
	quarantine["migration"] = FIXTURE_POLLUTION_MIGRATION_FLAG
	next["quarantined_records"] = quarantine
	if kept_bags.is_empty() and kept_instances.is_empty():
		next["loadout"] = []
		next["pending_sale"] = {}
		next["pending_trade_up"] = {}
		next["sale_history"] = []
		next["gold_balance"] = 0
	next[FIXTURE_POLLUTION_MIGRATION_FLAG] = true
	next["next_instance_id"] = maxi(FIRST_INSTANCE_ID, _max_recorded_instance_id(next) + 1)
	return {"store": _normalize_store(next), "migrated": true}


func _record_has_earned_provenance(record: Dictionary) -> bool:
	var source := str(record.get("source", "")).strip_edges()
	var rng_seed := str(record.get("rng_seed", record.get("source_rng_seed", ""))).strip_edges()
	if source.is_empty() and rng_seed.is_empty():
		return false
	return not _record_has_fixture_provenance(record)


func _record_has_fixture_provenance(record: Dictionary) -> bool:
	for field in ["source", "source_id", "rng_seed", "source_rng_seed", "marker_id"]:
		var text := str(record.get(field, "")).strip_edges().to_lower()
		if text.is_empty():
			continue
		for token in FIXTURE_PROVENANCE_TOKENS:
			if text.contains(str(token)):
				return true
	return false


func _normalize_housing_tier(value: String) -> String:
	var clean := value.strip_edges()
	if _housing_order().has(clean):
		return clean
	return HOUSING_BACK_ALLEY


func _normalize_meta_home(value: Variant, tier: String) -> Dictionary:
	var home := JsonCoerceScript._copy_dict(value)
	home["housing_tier"] = _normalize_housing_tier(tier)
	home["current_location"] = str(home.get("current_location", "home")).strip_edges()
	if str(home.get("current_location", "")).is_empty():
		home["current_location"] = "home"
	return home


# These inventory helpers work on private records owned by _normalize_store.
func _normalized_containers(value: Variant) -> Array:
	var containers: Array = []
	for container in value if value is Array else []:
		if container is not Dictionary:
			continue
		var item_id := str(container.get("item_id", "")).strip_edges()
		var capacity := Carry.size_of(item_id)
		if item_id.is_empty() or capacity <= 0:
			continue
		container["item_id"] = item_id
		container["instance_id"] = maxi(0, int(container.get("instance_id", 0)))
		container["capacity"] = capacity
		containers.append(container)
	if containers.is_empty():
		var starter_id := str(_meta_home_config().get("starter_container_id", "bag"))
		containers.append({"item_id": starter_id, "instance_id": 0, "capacity": Carry.size_of(starter_id)})
	return containers


func _normalized_instances(value: Variant) -> Array:
	var normalized: Array = []
	var resolver: Variant = _collection_resolver()
	for instance_value in value if value is Array else []:
		if instance_value is not Dictionary:
			continue
		var instance: Dictionary = resolver.normalize_instance_for_definition(instance_value)
		if int(instance.get("itemdef_id", -1)) < 0:
			continue
		normalized.append(instance)
	return normalized


func _normalized_bags(value: Variant) -> Array:
	var normalized: Array = []
	for bag in value if value is Array else []:
		if bag is not Dictionary:
			continue
		var bagdef_id := int(bag.get("bagdef_id", -1))
		if bagdef_id < 0:
			continue
		bag["schema_version"] = int(bag.get("schema_version", SCHEMA_VERSION))
		bag["instance_id"] = maxi(0, int(bag.get("instance_id", 0)))
		bag["bagdef_id"] = bagdef_id
		bag["rng_seed"] = str(bag.get("rng_seed", ""))
		if not bag.has("source"):
			bag["source"] = "grant"
		if not bag.has("source_id"):
			bag["source_id"] = ""
		normalized.append(bag)
	return normalized


func _normalize_meta_rng(value: Variant) -> Dictionary:
	var source := JsonCoerceScript._copy_dict(value)
	var seed := int(source.get("seed", 904613))
	var state := int(source.get("state", seed))
	var rng := RngStreamScript.new()
	rng.configure(seed, state)
	return rng.snapshot()


func _meta_rng() -> RngStream:
	var rng: RngStream = RngStreamScript.new()
	rng.restore(JsonCoerceScript._copy_dict(_store.get("meta_rng", {})))
	return rng


func _meta_home_config() -> Dictionary:
	# Readers here share one private copy of the fixed Home rules.
	if _home_config.is_empty():
		_home_config = _collection_resolver().meta_home_config()
	if _home_config.is_empty():
		return {
			"housing_order": [HOUSING_BACK_ALLEY, HOUSING_MOTEL_ROOM, HOUSING_APARTMENT, HOUSING_HOUSE],
			"starter_container_id": "bag",
			"housing": {
				"back_alley": {"display_name": "Back Alley", "archetype_id": HOUSING_BACK_ALLEY, "storage_slots": 0, "upgrade_price": 0, "trade_up": false},
				"motel_room": {"display_name": "Motel Room", "archetype_id": HOUSING_MOTEL_ROOM, "storage_slots": 8, "upgrade_price": 60, "trade_up": false},
				"apartment": {"display_name": "Apartment", "archetype_id": HOUSING_APARTMENT, "storage_slots": 16, "upgrade_price": 250, "trade_up": true},
				"house": {"display_name": "House", "archetype_id": HOUSING_HOUSE, "storage_slots": 32, "upgrade_price": 600, "trade_up": true},
			},
			"sale_prices": {
				"bags": {"blue": 6, "purple": 12, "pink": 24, "red": 48, "gold": 96},
				"items": {"blue": 10, "purple": 22, "pink": 48, "red": 100, "gold": 220},
			},
		}
	return _home_config


func _housing_order() -> Array:
	var order := JsonCoerceScript._copy_array(_meta_home_config().get("housing_order", []))
	if order.is_empty():
		return [HOUSING_BACK_ALLEY, HOUSING_MOTEL_ROOM, HOUSING_APARTMENT, HOUSING_HOUSE]
	return order


func _eligible_loadout_ids(owned_instances: Array) -> Dictionary:
	var owned_lookup := {}
	var resolver: Variant = _collection_resolver()
	for instance in owned_instances:
		if instance is not Dictionary:
			continue
		var instance_id := int(instance.get("instance_id", 0))
		if instance_id > 0 and resolver.is_loadout_eligible(instance):
			owned_lookup[instance_id] = true
	return owned_lookup


func _filtered_packed_ids(store: Dictionary, starter_card_id := 0) -> Array:
	var values: Array = store.loadout if store.get("loadout") is Array else []
	if values.is_empty() and starter_card_id <= 0:
		return []
	var owned: Array = store.owned_instances if store.get("owned_instances") is Array else []
	# Live loadouts usually refer to just a few of the items at Home.
	# During restore or with duplicate IDs, check all records as before.
	var candidates := owned
	if is_same(store, _store) and _owned_instance_index.size() == owned.size() and values.size() < owned.size():
		candidates = []
		for value in values:
			candidates.append(_owned_instance_index.get(int(value)))
	var remaining := _eligible_loadout_ids(candidates)
	var result: Array = []
	for value in values:
		var id := int(value)
		if remaining.erase(id):
			result.append(id)
	var capacity := int(Carry.config().pockets)
	for row in store.owned_containers:
		if int(row.instance_id) == int(store.chosen_container): capacity += int(row.capacity)
	if starter_card_id > 0:
		result.erase(starter_card_id)
		result.push_front(starter_card_id)
	if result.size() + store.ticket_shelf.packed.size() + store.ticket_shelf.container_packed.size() <= capacity:
		return result
	var lookup := {}
	for instance in owned: lookup[int(instance.instance_id)] = instance
	var free := maxi(0, capacity - store.ticket_shelf.packed.size() - store.ticket_shelf.container_packed.size())
	var kept: Array = []
	for id in result:
		var cost := _space(lookup[id])
		if cost <= free:
			kept.append(id)
			free -= cost
	return kept


func _clear_display(id: int) -> void:
	for slot in _store.shown.keys():
		if int(_store.shown[slot]) == id: _store.shown.erase(slot)


func put_on_show(slot: int, id: int) -> Dictionary:
	if slot < 0 or slot >= int(housing_definition().display_slots):
		return {"ok": false, "message": "No display space here."}
	if id != 0:
		if item_leases.has(id): return {"ok": false, "message": AWAY_MESSAGE}
		if _owned_instance(id).is_empty(): return {"ok": false, "message": "Choose an item you own."}
		if carried_instance_ids().has(id):
			var move := unpack_instance(id)
			if not move.ok: return move
		_clear_display(id)
		_store.shown[str(slot)] = id
	else:
		_store.shown.erase(str(slot))
	_state_revision += 1
	return {"ok": true, "message": "On show." if id != 0 else "Put away."}


func _starter_card_instance_id(owned_instances: Array) -> int:
	for instance_value in owned_instances:
		var instance := JsonCoerceScript._copy_dict(instance_value)
		if int(instance.get("itemdef_id", -1)) != PLAYERS_CARD_ITEMDEF_ID:
			continue
		if bool(JsonCoerceScript._copy_dict(instance.get("instance_data", {})).get("starter_card", false)):
			return int(instance.get("instance_id", 0))
	return 0


func _owned_instance(instance_id: int) -> Dictionary:
	return _owned_instance_view(instance_id).duplicate(true)


func _owned_instance_view(instance_id: int) -> Dictionary:
	_ensure_store_ready()
	var value: Variant = _owned_instance_index.get(instance_id, {})
	return value if value is Dictionary else {}


func _remove_bags(ids: Dictionary) -> bool:
	var removed := _remove_inventory_entries("unopened_bags", ids, 0)
	for id in ids:
		_store.ticket_shelf.hand_wrappers.erase(str(id))
	_unopened_bag_index_source_count = _index_instances(_store.unopened_bags, _unopened_bag_index)
	return removed


func buy_container(id: String) -> Dictionary:
	var price := int(Carry.config().container_prices.get(id, 0))
	if price <= 0 or int(_store.gold_balance) < price:
		return {"ok": false, "message": "Not enough gold."}
	var granted := grant_container(id)
	if granted.is_empty(): return {"ok": false, "message": "That container is unavailable."}
	_set_gold_balance(int(_store.gold_balance) - price, "Bought " + id.capitalize())
	return {"ok": true, "message": "Your new %s is at Home." % id.capitalize(), "item": granted}


func _container_quote(id: int) -> Dictionary:
	var rows := containers()
	if rows.size() < 2: return {"ok": false, "message": "Keep your last container."}
	var row := {}
	for candidate in rows:
		if int(candidate.instance_id) == id: row = candidate
	if row.is_empty(): return {"ok": false, "message": "That container is gone."}
	if id == away_container: return {"ok": false, "message": AWAY_MESSAGE}
	var next: Dictionary = rows[1] if id == int(rows[0].instance_id) else rows[0]
	if carried_count() > int(next.capacity) + int(Carry.config().pockets) or stored_count() > total_owned_capacity() - int(row.capacity) - int(next.capacity) - int(Carry.config().pockets):
		return {"ok": false, "message": "Make room for your things first."}
	var price := floori(float(Carry.config().container_prices[row.item_id]) / 2.0)
	return {"ok": true, "kind": "container", "instance_id": id, "display_name": str(row.item_id).capitalize(),
		"price": price, "reason": "Half the price of a new one."}


func repair(id: int) -> Dictionary:
	var quote := _item_sale_quote(id)
	if not quote.ok: return quote
	var cost := int(quote.get("repair", 0))
	if cost <= 0: return {"ok": false, "message": "No repair needed."}
	if cost > int(_store.gold_balance): return {"ok": false, "message": "Not enough gold."}
	for item in _store.owned_instances:
		if int(item.instance_id) != id: continue
		item.usage = 1.0
		_rebuild_owned_instance_index()
		_set_gold_balance(int(_store.gold_balance) - cost, "Repaired " + str(quote.display_name))
		return {"ok": true, "message": "%s is good as new." % quote.display_name}
	return {"ok": false, "message": "That item is gone."}


func _item_sale_quote(instance_id: int) -> Dictionary:
	if item_leases.has(instance_id):
		return {"ok": false, "message": AWAY_MESSAGE}
	# Read the current rolls and catalog in place. Only the new breakdown
	# and its scalar values leave this call, including for repair quotes.
	var instance := _owned_instance_view(instance_id)
	if instance.is_empty():
		return {"ok": false, "message": "That item is not owned."}
	var resolver := _collection_resolver()
	var definition := resolver._item_definition_view(int(instance.get("itemdef_id", -1)))
	if definition.is_empty():
		return {"ok": false, "message": "That item cannot be sold."}
	if resolver.is_chip_stack_instance(instance):
		var face_value := maxi(0, int(instance.get("face_value", instance.get("stack_amount", 0))))
		var policy := JsonCoerceScript._copy_dict(definition.get("sale_policy", {}))
		var gold_rate := clampf(float(policy.get("gold_rate", 0.6)), 0.0, 1.0)
		var fenced_price := maxi(1, int(round(float(face_value) * gold_rate))) if face_value > 0 else 0
		return {
			"ok": fenced_price > 0,
			"kind": SALE_KIND_ITEM,
			"instance_id": instance_id,
			"price": fenced_price,
			"display_name": str(definition.get("display_name", "Grand Casino Chips")),
			"tier": str(definition.get("tier", "gold")),
			"reason": "Sal keeps a cut for cashing out casino chips.",
			"face_value": face_value,
			"gold_rate": gold_rate,
		}
	var breakdown: Dictionary
	var restored: int
	var worn := float(instance.usage) < 1.0
	if definition.get("item_class") == CollectionItemResolver.ITEM_CLASS_KEEPSAKE:
		var policy: Dictionary = Carry.config().souvenir_price
		var shop := (float(definition.get("price_min", 0)) + float(definition.get("price_max", 0))) * 0.5
		restored = clampi(roundi(shop * float(policy.rate)), int(policy.min), int(policy.max))
		breakdown = {"ok": true, "instance_id": instance_id, "display_name": definition.display_name,
			"price": maxi(1, roundi(restored * float(instance.usage))), "reason": "A souvenir from a night out."}
	else:
		breakdown = _collection_price(instance, definition, LISTING_MODE_PAWN)
		if not breakdown.get("ok", false): return {"ok": false, "message": "Keep your Players Card."}
		if worn:
			restored = int(_collection_price(instance.merged({"usage": 1.0}, true), definition, LISTING_MODE_PAWN).price)
		breakdown.reason = "%s tier, like new." % str(definition.tier).capitalize()
	if worn:
		breakdown.repair = maxi(1, ceili(float(Carry.config().repair_multiplier) * (restored - int(breakdown.price))))
		breakdown.reason = "Worn. Would be %d gold repaired." % restored
	breakdown["kind"] = SALE_KIND_ITEM
	return breakdown


func _bag_sale_quote(instance_id: int) -> Dictionary:
	var shelf: Dictionary = _store.ticket_shelf
	var id := str(instance_id)
	if shelf.container_leases.has(id) or shelf.container_packed.has(id):
		return {"ok": false, "message": "Unpack this container at home before selling it."}
	var bag: Dictionary = _unopened_bag_index.get(instance_id, {})
	if bag.is_empty():
		return {"ok": false, "message": "That bag is not unopened."}
	if bag.get("seal_broken",false) or shelf.broken_seals.has(TicketCollection.wrapper_key(bag)):
		return {"ok":false,"message":TicketCollection.seal_condition(bag,true) + ". Finish opening it on the scratch mat."}
	var resolver: Variant = _collection_resolver()
	var definition: Dictionary = resolver.bag_definition(int(bag.get("bagdef_id", -1)))
	var tier := str(definition.get("tier", bag.get("tier", "blue")))
	var price: int
	if TicketCollection.PRODUCTS.has(bag.get("product", "")):
		price = TicketCollection.product_price(bag.product, bag.get("series", TicketCollection.Series.LEGACY)) / 2
	else:
		price = _tier_sale_price("bags", tier)
	return {
		"ok": true,
		"kind": SALE_KIND_BAG,
		"reason": "Still sealed.",
		"instance_id": instance_id,
		"price": price,
		"display_name": str(bag.get("display_name", definition.get("display_name", "Collection Bag"))),
		"tier": tier,
	}


func _next_collection_tier(tier: String) -> String:
	var index := CollectionItemResolverScript.TIERS.find(tier)
	if index < 0 or index >= CollectionItemResolverScript.TIERS.size() - 1:
		return ""
	return str(CollectionItemResolverScript.TIERS[index + 1])


func _mean_trade_up_instance(itemdef_id: int, instances: Array) -> Dictionary:
	var result := {
		"itemdef_id": itemdef_id,
		"potency": 0.0,
		"condition": 0.0,
		"resonance": 0.0,
		"usage": 0.0,
	}
	if instances.is_empty():
		return result
	for float_key in CollectionItemResolverScript.FLOAT_KEYS:
		var total := 0.0
		for instance_value in instances:
			var instance := JsonCoerceScript._copy_dict(instance_value)
			total += clampf(float(instance.get(float_key, 0.0)), 0.0, 1.0)
		result[float_key] = clampf(total / float(instances.size()), 0.0, 1.0)
	return result


func _max_recorded_instance_id(data: Dictionary) -> int:
	var max_id := 0
	# Owned items and bags are normalized before the first scan. Sal's
	# listings can still come from an older save until his stock is seeded.
	for entries in [data.owned_instances, data.unopened_bags]:
		for entry: Dictionary in entries:
			max_id = maxi(max_id, int(entry.get("instance_id", 0)))
	var resale: Variant = data.get("sal_resale")
	if resale is Dictionary:
		var slots: Variant = resale.get("slots")
		if slots is Array:
			for slot in slots:
				max_id = maxi(max_id, _sal_instance_id(slot))
		max_id = maxi(max_id, _sal_instance_id(resale.get("pending_starter_buyback")))
	return max_id


func _sal_instance_id(listing: Variant) -> int:
	var item: Variant = listing.get("item") if listing is Dictionary else null
	return int(item.get("instance_id", 0)) if item is Dictionary else 0


func _default_store() -> Dictionary:
	return _normalize_store({
		"schema_version": SCHEMA_VERSION,
		"owned_instances": [],
		"unopened_bags": [],
		"gold_balance": 0,
		"housing_tier": HOUSING_BACK_ALLEY,
		"owned_containers": [{"item_id": "bag", "instance_id": 0, "capacity": 3}],
		"loadout": [],
		"starter_card_home_grant_applied": false,
		"meta_home": {"housing_tier": HOUSING_BACK_ALLEY, "current_location": "home"},
		"trade_up_history": [],
		"sale_history": [],
		"pending_sale": {},
		"pending_trade_up": {},
		"meta_rng": {
			"seed": 904613,
			"state": 904613,
		},
		"next_instance_id": FIRST_INSTANCE_ID,
	})


func _collection_resolver() -> CollectionItemResolver:
	if _shared_collection_resolver == null:
		_shared_collection_resolver = CollectionItemResolverScript.new()
	return _shared_collection_resolver
