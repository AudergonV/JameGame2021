class_name LevelSequence
extends Resource
## The levels, in the order the player goes through them.
##
## A teleporter sends the player to the next level of the sequence, or to the level it names.

const PATH := "res://levels/level_sequence.tres"
## Metadata of a level node: its identifier in the sequence. [LevelBuilder] gives it to the
## levels it builds, and [code]SceneRouter[/code] to the levels it loads.
const LEVEL_ID_META := &"level_id"

@export var levels: Array[LevelEntry] = []


## The identifier of the first level.
func first_id() -> StringName:
	return levels[0].id if not levels.is_empty() else &""


func has_level(id: StringName) -> bool:
	return _index_of(id) >= 0


## A new instance of the level [param id], or null if the sequence has no such level.
func instantiate(id: StringName) -> Node:
	var index := _index_of(id)
	return levels[index].instantiate() if index >= 0 else null


## The lasers that the level [param id] gives from its start.
func get_lasers(id: StringName) -> Array[PaintTiles.PaintColor]:
	var index := _index_of(id)
	return levels[index].lasers if index >= 0 else []


## The identifier of the level after [param id], or an empty one after the last level.
func next_id(id: StringName) -> StringName:
	var index := _index_of(id)
	if index < 0 or index + 1 >= levels.size():
		return &""
	return levels[index + 1].id


## The identifier of the level whose scene is the file [param path], or an empty one.
func find_id(path: String) -> StringName:
	for entry in levels:
		if entry and entry.scene and entry.scene.resource_path == path:
			return entry.id
	return &""


## Describes what is wrong in the sequence: empty entries, missing or repeated identifiers,
## entries without a level file or a scene, or with both, missing level files.
func get_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen: Dictionary[StringName, bool] = {}
	for i in levels.size():
		var entry := levels[i]
		if entry == null:
			problems.append("entry %d is empty" % i)
			continue
		if entry.id.is_empty():
			problems.append("entry %d has no identifier" % i)
		elif seen.has(entry.id):
			problems.append("identifier %s is repeated" % entry.id)
		seen[entry.id] = true
		if entry.data_file.is_empty() == (entry.scene == null):
			problems.append("entry %d needs a level file or a scene" % i)
		elif not entry.data_file.is_empty() and not FileAccess.file_exists(entry.data_file):
			problems.append("entry %d: no level file %s" % [i, entry.data_file])
	return problems


func _index_of(id: StringName) -> int:
	for i in levels.size():
		if levels[i] and levels[i].id == id:
			return i
	return -1
