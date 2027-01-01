extends RefCounted

const STORE_SAVE_PENDING_MESSAGE := "Not saved yet. Keep this game open; saving will retry."
const META_STORE_RETRY_SECONDS := 3.0


# Failed collection changes retry in the live session. Profile and settings writes
# retry on their next change and only log once per failure.
signal collection_saved

var _app: FoundationMain
var _pending: Dictionary[Object, String] = {}
var _retry_scheduled := false


func _init(scene: FoundationMain) -> void:
	_app = scene


func ensure_profile_inventory() -> void:
	if _app.profile_inventory == null:
		initialize_profile_inventory()


func initialize_profile_inventory() -> void:
	_app.profile_inventory = ProfileInventory.new()
	_app.profile_inventory.load()


func complete_tutorial_profile(error_message: String = "Could not save lesson completion.") -> bool:
	if _app._crt_practice_active():
		return true
	ensure_profile_inventory()
	if _app.profile_inventory.tutorial_completed:
		return true
	_app.profile_inventory.tutorial_completed = true
	var error := _app.profile_inventory.save()
	if error == OK:
		return true
	_app.profile_inventory.tutorial_completed = false
	_app._show_message(error_message)
	return false


func ensure_meta_collection(require_drop_service := false) -> void:
	if _app.meta_collection_service != null and (not require_drop_service or _app.collection_drop_service != null):
		return
	_app.meta_collection_service = FoundationMain.MetaCollectionServiceScript.new()
	# The menu only shows whether the collection was recovered.
	_app.meta_collection_service.load(true)
	_app.meta_collection_service.gold_delta_applied.connect(_app.status_hud.on_meta_gold_delta_applied)
	surface_durable_load_outcome("Collection progress", _app.meta_collection_service.last_load_result())
	_app.meta_session_controller = MetaSessionController.new()
	_app.meta_session()
	_app.collection_drop_service = FoundationMain.CollectionDropServiceScript.new()


func save(store: Object, context: String, player_warning: bool = false) -> bool:
	if store == null or (_app._crt_practice_active() and (store == _app.profile_inventory or store == _app.meta_collection_service)):
		return false
	var error := int(store.call("save"))
	if error == OK:
		if _pending.erase(store) and store == _app.meta_collection_service:
			collection_saved.emit()
		return true
	if not _pending.has(store):
		print("BTH support: %s save failed (%d); retry pending." % [context, error])
		if player_warning:
			_app._show_message(STORE_SAVE_PENDING_MESSAGE)
	_pending[store] = context
	if player_warning:
		schedule_collection_retry()
	return false


func save_collection_or_reload() -> bool:
	if _app.meta_collection_service.save() == OK:
		return true
	_app.meta_collection_service.load()
	return false


func collection_pending() -> bool:
	return _app.meta_collection_service != null and _pending.has(_app.meta_collection_service)


func schedule_collection_retry() -> void:
	if _retry_scheduled or not collection_pending() or not _app.is_inside_tree():
		return
	_retry_scheduled = true
	_app.get_tree().create_timer(META_STORE_RETRY_SECONDS, true, false, true).timeout.connect(_retry_collection)


func _retry_collection() -> void:
	_retry_scheduled = false
	if _app._crt_practice_active() or not collection_pending() or _app.is_queued_for_deletion():
		return
	if not _app._event_response_transaction.is_empty() or not _app._rourke_resolution.is_empty():
		schedule_collection_retry()
		return
	save(_app.meta_collection_service, _pending[_app.meta_collection_service], true)


func surface_durable_load_outcome(store_label: String, outcome: Dictionary) -> void:
	if str(outcome.get("outcome", "")) == "loaded-backup":
		_app._show_message("%s was recovered from the last good backup." % store_label)
