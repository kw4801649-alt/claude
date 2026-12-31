class_name Content
extends RefCounted
## Loads JSON content. Whole numbers become ints so state never holds floats.

static func load_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed is Dictionary, "bad content file: " + path)
	return _ints(parsed)

static func _ints(value: Variant) -> Variant:
	if value is float:
		return int(value)
	if value is Array:
		return value.map(_ints)
	if value is Dictionary:
		var out: Dictionary = {}
		for key: String in value:
			out[key] = _ints(value[key])
		return out
	return value
