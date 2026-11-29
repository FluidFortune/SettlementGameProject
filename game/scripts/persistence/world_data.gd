extends RefCounted
## Reads world records (JSON) from disk. World state lives in data,
## not in Godot scenes, so it can outlive the engine.


static func load_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open %s" % path)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON in %s" % path)
		return {}
	return parsed


static func vec3(d: Dictionary) -> Vector3:
	return Vector3(float(d.get("x", 0)), float(d.get("y", 0)), float(d.get("z", 0)))
