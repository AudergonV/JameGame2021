extends SceneTree
## Gives a [code]uid://[/code] to every scene (.tscn) and resource (.tres) of the project, and
## writes the uid of each dependency next to its path. A file moved outside the editor is then
## still found by the files that use it.
##
## Godot only writes these uids when the editor saves a file, so this tool edits the files as
## text: it only adds [code]uid="..."[/code] attributes and changes nothing else. Run it
## headless from the project folder, then let the editor import the project again:
## [codeblock]
## godot --headless --path . --script tools/add_uids.gd
## godot --headless --path . --import
## [/codeblock]
## Folders holding a .gdignore file are skipped.

var _header := RegEx.create_from_string("^\\[(gd_scene|gd_resource)( [^\\]]*)?\\]")
var _reference := RegEx.create_from_string(
	"^\\[ext_resource type=\"[^\"]+\" (path=\"([^\"]+)\"[^\\]]*)\\]$"
)
## Uids given by this run, by path: Godot does not read them back from the files until the next
## run.
var _new_uids := {}


func _initialize() -> void:
	var paths := _find_resources("res://")
	# First the files get their own uid, so that the references to them can be completed.
	var headers := 0
	for path in paths:
		if _add_header_uid(path):
			headers += 1
	var references := 0
	for path in paths:
		references += _add_reference_uids(path)
	print("uids added: %d files, %d references." % [headers, references])
	quit()


## Returns [code]true[/code] if the file at [param path] had no uid and got one.
func _add_header_uid(path: String) -> bool:
	var lines := FileAccess.get_file_as_string(path).split("\n")
	if _header.search(lines[0]) == null:
		push_error("%s: unexpected first line %s" % [path, lines[0]])
		return false
	if lines[0].contains(" uid=\""):
		return false
	# Keep the uid the editor may already know for this path.
	var id := ResourceLoader.get_resource_uid(path)
	if id == ResourceUID.INVALID_ID:
		id = ResourceUID.create_id()
	_new_uids[path] = id
	lines[0] = lines[0].trim_suffix("]") + " uid=\"%s\"]" % ResourceUID.id_to_text(id)
	_write(path, lines)
	return true


## Returns the number of references completed in the file at [param path].
func _add_reference_uids(path: String) -> int:
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var added := 0
	for i in lines.size():
		var reference := _reference.search(lines[i])
		if reference == null:
			continue
		var target := reference.get_string(2)
		var id: int = _new_uids.get(target, ResourceLoader.get_resource_uid(target))
		if id == ResourceUID.INVALID_ID:
			push_warning("%s: no uid for %s" % [path, target])
			continue
		var attributes := reference.get_string(1)
		var uid := "uid=\"%s\" " % ResourceUID.id_to_text(id)
		lines[i] = lines[i].replace(attributes, uid + attributes)
		added += 1
	if added > 0:
		_write(path, lines)
	return added


func _write(path: String, lines: PackedStringArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(lines))
	file.close()


## Returns the scene and resource files under [param dir], subfolders included.
func _find_resources(dir: String) -> Array[String]:
	var found: Array[String] = []
	if FileAccess.file_exists(dir.path_join(".gdignore")):
		return found
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() in ["tscn", "tres"]:
			found.append(dir.path_join(file))
	for subdir in DirAccess.get_directories_at(dir):
		if not subdir.begins_with("."):
			found.append_array(_find_resources(dir.path_join(subdir)))
	return found
