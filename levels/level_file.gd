class_name LevelFile
## Reads and writes the level files described in docs/LEVEL_FORMAT.md.
##
## A file is written the same way each time, so that its changes read well in git: two spaces of
## indentation, and an array or an object on one line when it fits in [constant LINE_WIDTH]
## characters, as each cell does.

## Version of the format this game writes and reads.
const FORMAT_VERSION := 4
const LINE_WIDTH := 100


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


## Writes [param data] to the level file at [param path].
static func write(data: Dictionary, path: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(to_text(data))
	return file.get_error()


## The text of the level file holding [param data].
static func to_text(data: Dictionary) -> String:
	return _format(data, "", 0, true) + "\n"


## [param value] as JSON, on one line if it fits after [param indent] and [param used]
## characters, unless [param expand].
static func _format(value: Variant, indent: String, used: int, expand := false) -> String:
	var line := _compact(value)
	if value is not Dictionary and value is not Array:
		return line
	if (
		value.is_empty()
		or (not expand and indent.length() + used + line.length() + 1 <= LINE_WIDTH)
	):
		return line
	var inner := indent + "  "
	var lines := PackedStringArray()
	if value is Dictionary:
		for key in value:
			var prefix := JSON.stringify(String(key)) + ": "
			lines.append(inner + prefix + _format(value[key], inner, prefix.length()))
		return "{\n%s\n%s}" % [",\n".join(lines), indent]
	for item in value:
		lines.append(inner + _format(item, inner, 0))
	return "[\n%s\n%s]" % [",\n".join(lines), indent]


## [param value] as JSON on one line, numbers written as in a level file.
static func to_json(value: Variant) -> String:
	return _compact(value)


static func _compact(value: Variant) -> String:
	if value is Dictionary:
		var parts := PackedStringArray()
		for key in value:
			parts.append("%s: %s" % [JSON.stringify(String(key)), _compact(value[key])])
		return "{%s}" % ", ".join(parts)
	if value is Array:
		var items := PackedStringArray()
		for item in value:
			items.append(_compact(item))
		return "[%s]" % ", ".join(items)
	if value is float:
		return _number(value)
	return JSON.stringify(value)


## The shortest decimal writing of [param value] that reads back as the same number.
static func _number(value: float) -> String:
	if value == floorf(value) and absf(value) < 1e15:
		return str(int(value))
	for decimals in range(1, 18):
		var text := String.num(value, decimals)
		if text.to_float() == value:
			return text
	return String.num_scientific(value)
