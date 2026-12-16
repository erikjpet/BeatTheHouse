extends RefCounted

static var _properties_by_script: Dictionary = {}


static func _properties(script: Script) -> Dictionary:
	var script_id := script.get_instance_id()
	if not _properties_by_script.has(script_id):
		var properties := {}
		for property: Dictionary in script.get_script_property_list():
			properties[property["name"]] = int(property["type"])
		_properties_by_script[script_id] = properties
	return _properties_by_script[script_id]


static func capture(working: Object) -> Dictionary:
	var memory := {}
	for key: String in _properties(working.get_script()):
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
	var properties := _properties(working.get_script())
	for key: Variant in memory:
		var property_type := int(properties.get(key, -1))
		if property_type < 0:
			continue
		var saved: Variant = memory[key]
		# Untyped properties may still carry scalar or nested policy state.
		if property_type == TYPE_NIL:
			property_type = typeof(working.get(key))
		match property_type:
			TYPE_INT:
				working.set(key, int(saved))
			TYPE_ARRAY:
				if saved is Array:
					var current: Array = working.get(key)
					current.assign(saved.duplicate(true))
			TYPE_DICTIONARY:
				if saved is Dictionary:
					working.set(key, saved.duplicate(true))
			TYPE_OBJECT:
				var current: Variant = working.get(key)
				if saved is Dictionary and current != null and current.get_script() is GDScript:
					restore(current, saved)
			_:
				if typeof(saved) == property_type:
					working.set(key, saved)
