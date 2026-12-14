class_name LevelFile
## Reads the level files described in docs/LEVEL_FORMAT.md.

## Version of the format this game writes and reads.
const FORMAT_VERSION := 1


## The content of the level file at [param path], or an empty dictionary if it cannot be read.
static func read(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty() and FileAccess.get_open_error() != OK:
		push_error("Cannot read %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return {}
	var json := JSON.new()
	if json.parse(text) != OK:
		push_error("%s:%d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	if json.data is not Dictionary:
		push_error("%s: a level file holds an object" % path)
		return {}
	return json.data
