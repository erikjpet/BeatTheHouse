extends RefCounted

static var _names_by_script: Dictionary = {}


static func _property_names(script: Script) -> Array[String]:
	var script_id := script.get_instance_id()
	if not _names_by_script.has(script_id):
		var names: Array[String] = []
		for property: Dictionary in script.get_script_property_list():
			names.append(str(property["name"]))
		_names_by_script[script_id] = names
	return _names_by_script[script_id]


static func capture(working: Object) -> Dictionary:
	var memory := {}
	for key: String in _property_names(working.get_script()):
		var value: Variant = working.get(key)
		match typeof(value):
			TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
				memory[key] = value
			TYPE_ARRAY, TYPE_DICTIONARY:
				memory[key] = value.duplicate(true)
			TYPE_OBJECT:
				if value != null and value.get_script() is GDScript:
					memory[key] = capture(value)
	return memory


static func restore(working: Object, memory: Dictionary) -> void:
	if memory.is_empty():
		return
	for key: String in _property_names(working.get_script()):
		if not memory.has(key):
			continue
		var current: Variant = working.get(key)
		var saved: Variant = memory[key]
		match typeof(current):
			TYPE_INT:
				working.set(key, int(saved))
			TYPE_ARRAY:
				if saved is Array:
					current.assign(saved.duplicate(true))
			TYPE_DICTIONARY:
				if saved is Dictionary:
					working.set(key, saved.duplicate(true))
			TYPE_OBJECT:
				if saved is Dictionary and current != null and current.get_script() is GDScript:
					restore(current, saved)
			_:
				if typeof(saved) == typeof(current):
					working.set(key, saved)
